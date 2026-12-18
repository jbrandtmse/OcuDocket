import { writeFileSync } from 'node:fs';

import { expect, test } from '@playwright/test';

// The Superset report through the demo's proxy, as a visitor with the gate cookie and no account sees it, in Chromium: the report opens
// with no sign-in form and no way to edit, shows its title, the Supplier filter and the three chart titles, the ranked chart draws one
// bar for each supplier, and picking a supplier narrows the weekly chart and the table (and not the ranked chart) to that supplier's
// late shipments. Every request of the page to the proxy is answered 2xx or 304 with no X-OcuDocket-Proxy header (nothing refused by the
// allow-list); the one exception is NO_SUCH_CALL, Superset's own event log, which Superset itself sends a visitor with no account to
// the sign-in page for and which the proxy does not pass. The requests that go to another site (Superset's usage counter) never reach
// the proxy and are not read. It reads OCD_DEMO_PROXY_URL (the proxy's https address) and DEMO_GATE_PASSWORD (never printed), and writes,
// to the file that OCD_DEMO_OUTCOME names, a line "<method> <path> <status> <proxy header or ->" for each kind of request made to the proxy,
// to the file that OCD_DEMO_BODIES names, the number of chart-data calls the page made and the size in bytes of the largest body among them,
// to the file that OCD_DEMO_REQUESTS names, a JSON list with one entry ({path, body}: the address with its query and the body as sent) for
// each distinct chart-data call, and to the file that OCD_DEMO_STATICS names, one path for each static file the page asked for. When
// OCD_DEMO_CAP_BYTES names the proxy's cap for chart data, the run fails unless its largest body is a quarter of the cap or less.
// After everything above is written and asserted, the run clicks Refresh dashboard and opens the dashboard's menu and each chart's menu.
// Their requests are counted apart (they are not part of the recorded route): Refresh makes at least one request and the run waits for
// the answer of each of them (not for the network to go idle), the menus make none and are refused nothing, every file the refresh asks for is
// one the page already loaded, and a request that the proxy refuses is one of three kinds only (chart data, a chart read by its number,
// the event log). The counts are printed, and written to the file that OCD_DEMO_REFRESH names.
// The logic copies web/browser/supplier-report.spec.ts, which runs on Superset's own port and takes its figures from expected/; here the
// figures are read from the report's own answers, because the demo's data is whatever its install loaded. The demo's specs run from a
// scratch copy of this folder, which holds no other file.
const origin = (process.env.OCD_DEMO_PROXY_URL ?? '').replace(/\/$/, '');
const password = process.env.DEMO_GATE_PASSWORD ?? '';
const outcome = process.env.OCD_DEMO_OUTCOME ?? '';
const bodies = process.env.OCD_DEMO_BODIES ?? '';
const requests = process.env.OCD_DEMO_REQUESTS ?? '';
const statics = process.env.OCD_DEMO_STATICS ?? '';
const capBytes = Number(process.env.OCD_DEMO_CAP_BYTES ?? 0);
const TITLES = ['Late shipments by supplier', 'Late shipments by week of delivery', 'Late shipments'];
const NO_SUCH_CALL = 'POST /superset/log/';

test.setTimeout(240_000);

test('the Superset report opens through the gate, read-only, and a picked supplier narrows two of its charts', async ({ browser }) => {
  expect(origin && password, 'OCD_DEMO_PROXY_URL and DEMO_GATE_PASSWORD are required').toBeTruthy();
  const context = await browser.newContext({ ignoreHTTPSErrors: true });
  const opened = await context.request.post(`${origin}/_demo/gate`, { headers: { 'X-OcuDocket-Gate': password } });
  expect(opened.status(), 'the gate opens with the password').toBe(204);
  const page = await context.newPage();

  const seen = new Map();
  const refused = [];
  const answers = [];
  const pending = [];
  const sent = [];
  const calls = new Map();
  const files = new Set();
  let extra = null;
  page.on('request', (request) => {
    const url = new URL(request.url());
    if (extra) {
      if (request.url().startsWith(`${origin}/`)) extra.asked.push(`${request.method()} ${url.pathname}`);
      return;
    }
    if (request.url().startsWith(`${origin}/`) && request.method() === 'GET' && url.pathname.startsWith('/static/')) files.add(url.pathname);
    if (request.method() === 'POST' && url.pathname === '/api/v1/chart/data') {
      sent.push(request.postDataBuffer()?.length ?? 0);
      const body = request.postData() ?? '';
      calls.set(`${url.pathname}${url.search}\n${body}`, { path: `${url.pathname}${url.search}`, body });
    }
  });
  page.on('requestfailed', (request) => {
    if (extra && request.url().startsWith(`${origin}/`)) extra.answered++;
  });
  page.on('response', (response) => {
    if (!response.url().startsWith(`${origin}/`)) return;
    const url = new URL(response.url());
    const method = response.request().method();
    const proxy = response.headers()['x-ocudocket-proxy'] ?? '-';
    if (extra) {
      extra.answered++;
      if (proxy !== '-') extra.refused.push(`${method} ${url.pathname}`);
      return;
    }
    seen.set(`${method} ${url.pathname} ${response.status()} ${proxy}`, true);
    const ok = (response.status() >= 200 && response.status() < 300) || response.status() === 304;
    if ((!ok || proxy !== '-') && `${method} ${url.pathname}` !== NO_SUCH_CALL) refused.push(`${method} ${url.pathname} ${response.status()} ${proxy}`);
    const form = url.pathname === '/api/v1/chart/data' ? url.searchParams.get('form_data') : null;
    if (form !== null) {
      pending.push(
        response.json().then((body) => {
          answers.push({ slice: JSON.parse(form).slice_id, rows: body.result?.[0]?.data ?? [] });
        }),
      );
    }
  });

  const listed = await context.request.get(`${origin}/api/v1/dashboard/late-shipments/charts`);
  expect(listed.status(), 'the chart list by the report\'s name').toBe(200);
  const charts = (await listed.json()).result;
  const idOf = (title) => {
    const found = charts.find((chart) => chart.slice_name === title);
    if (!found) throw new Error(`the dashboard has no chart titled "${title}"`);
    return found.id;
  };
  const [ranked, weekly, table] = TITLES.map(idOf);

  await page.goto(`${origin}/superset/dashboard/late-shipments/`, { waitUntil: 'networkidle' });
  await expect(page.locator('input[type="password"], input[name="username"]')).toHaveCount(0);
  await expect(page).toHaveTitle('Late supplier shipments');
  await expect(page.getByText('Late supplier shipments', { exact: true })).toBeVisible();
  await expect(page.locator('[data-test="slice-header"]')).toHaveText(TITLES);
  const bar = page.locator('[data-test="filter-bar"]');
  await expect(bar.getByText('Supplier', { exact: true })).toBeVisible();
  await expect(page.getByRole('button', { name: /edit dashboard/i })).toHaveCount(0);
  await expect(page.locator('[data-test="edit-dashboard-button"]')).toHaveCount(0);
  await expect(page.locator('table tbody tr').first()).toBeVisible();

  const first = (slice) => answers.filter((answer) => answer.slice === slice);
  await expect
    .poll(async () => {
      await Promise.all(pending);
      return [first(ranked).length, first(weekly).length, first(table).length];
    }, { message: 'each chart answered once' })
    .toEqual([1, 1, 1]);
  const bars = first(ranked)[0].rows;
  expect(bars.length, 'the ranked chart drew a bar for more than one supplier').toBeGreaterThan(1);
  const supplier = bars[0].supplier;
  const late = bars[0]['Late shipments'];
  expect(late, 'the first bar has a late count').toBeGreaterThan(0);
  const before = answers.length;

  // Pick the supplier of the first bar and apply the filter.
  await bar.locator('.ant-select').first().click();
  await page.locator('.ant-select-item-option', { hasText: supplier }).first().click();
  await page.keyboard.press('Escape');
  await bar.locator('[data-test="filter-bar__apply-button"]').click();
  await expect
    .poll(async () => {
      await Promise.all(pending);
      return answers.slice(before).map((answer) => answer.slice).sort();
    })
    .toEqual([weekly, table].sort());
  await page.waitForTimeout(1500);
  await Promise.all(pending);
  expect(answers.slice(before).filter((answer) => answer.slice === ranked), 'the ranked chart asks nothing more: all suppliers stay in it').toEqual([]);

  // The table: every late shipment of the supplier, and no other. Show all rows at once.
  await page.locator('div.ant-select[aria-label="Show entries per page"]').click();
  await page.locator('.ant-select-item-option', { hasText: /^All$/ }).click();
  await expect(page.locator('table tbody tr')).toHaveCount(late);
  const names = new Set((await page.locator('table tbody tr td:first-child').allInnerTexts()).map((text) => text.trim()));
  expect([...names]).toEqual([supplier]);

  if (outcome) writeFileSync(outcome, [...seen.keys()].sort().join('\n') + '\n');
  if (bodies) writeFileSync(bodies, `${sent.length} ${Math.max(0, ...sent)}\n`);
  if (requests) writeFileSync(requests, JSON.stringify([...calls.values()], null, 1) + '\n');
  if (statics) writeFileSync(statics, [...files].sort().join('\n') + '\n');
  expect(sent.length, 'the page posted chart data').toBeGreaterThan(0);
  if (capBytes > 0) expect(Math.max(0, ...sent) * 4, 'the largest chart-data body is a quarter of the proxy cap or less').toBeLessThanOrEqual(capBytes);
  expect(refused, 'requests of the page that the proxy refused or Superset answered with an error').toEqual([]);

  // Refresh dashboard and the menus, counted apart.
  // A request counts as answered when its response arrives or it fails; the run waits until every request that Refresh made has its
  // answer and no new one has come for a second, and fails if Refresh made none.
  const answered = async () => {
    const asked = extra.asked.length;
    await page.waitForTimeout(1000);
    return asked > 0 && extra.asked.length === asked && extra.answered === asked;
  };
  extra = { asked: [], refused: [], answered: 0 };
  await page.locator('[data-test="refresh-button"]').click();
  await expect.poll(answered, { message: 'Refresh dashboard made at least one request and every request has its answer', timeout: 60_000 }).toBe(true);
  const afterRefresh = { asked: extra.asked.length, refused: extra.refused.length };
  const refusedKinds = new Set(extra.refused.map((entry) => entry.replace(/\/api\/v1\/chart\/[0-9]+$/, '/api/v1/chart/N')));
  const newFiles = extra.asked.filter((entry) => entry.startsWith('GET /static/') && !files.has(entry.slice(4)));
  expect(afterRefresh.asked, 'Refresh dashboard made at least one request').toBeGreaterThan(0);
  extra = { asked: [], refused: [], answered: 0 };
  await page.locator('[data-test="actions-trigger"]').click();
  await expect(page.getByText('Refresh dashboard').first()).toBeVisible();
  await page.keyboard.press('Escape');
  const sliceMenus = page.locator('[data-test="slice-header"] [aria-label="More Options"]');
  expect(await sliceMenus.count(), 'each chart has a menu').toBe(TITLES.length);
  for (let at = 0; at < TITLES.length; at++) {
    await sliceMenus.nth(at).click({ force: true });
    await expect(page.getByText('Force refresh').first()).toBeVisible();
    await page.keyboard.press('Escape');
  }
  await page.waitForTimeout(1000);
  const line = `refresh: ${afterRefresh.asked} requests, ${afterRefresh.refused} refused by the proxy, ${newFiles.length} files not loaded before; menus: ${extra.asked.length} requests, ${extra.refused.length} refused`;
  console.log(line);
  if (process.env.OCD_DEMO_REFRESH) writeFileSync(process.env.OCD_DEMO_REFRESH, line + '\n');
  expect(extra.asked, 'opening the dashboard menu and the charts\' menus makes no request').toEqual([]);
  expect(extra.refused, 'opening the dashboard menu and the charts\' menus is refused nothing').toEqual([]);
  expect(newFiles, 'Refresh dashboard asks for no file that the page did not already load').toEqual([]);
  const measuredGap = ['GET /api/v1/chart/N', 'POST /api/v1/chart/data', 'POST /superset/log/'];
  expect(
    [...refusedKinds].filter((kind) => !measuredGap.includes(kind)).sort(),
    'the proxy refuses on Refresh dashboard no kind of request beyond chart data, a chart read by its number and the event log',
  ).toEqual([]);
  await context.close();
});
