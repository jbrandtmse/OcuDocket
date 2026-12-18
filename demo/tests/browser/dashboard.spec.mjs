import { writeFileSync } from 'node:fs';

import { expect, test } from '@playwright/test';

// The dashboard through the demo's proxy, in Chromium: the gate, "Enter the demo", the screen's "Dashboards" entry (a new tab), and
// then, in that tab, no sign-in form, the six widget titles, the six charts whose values equal the tiles of GET /v1/kpis read with
// the tab's token, and every request of the tab answered 2xx or 304 with no X-OcuDocket-Proxy header (nothing refused by the
// allow-list; the one file that the platform has no copy of is the exception named in NO_SUCH_FILE). It reads OCD_DEMO_PROXY_URL
// (the proxy's address) and DEMO_GATE_PASSWORD (never printed); the instance must have the demo setting on, step 1 on and the gate on. OCD_DEMO_OUTCOME names a file that gets one line for each kind of request the tab
// made: "<method> <path> <status> <count>", the path with digits and the query left out. The chart reading and the comparison with the
// tiles follow web/browser/dashboards.spec.ts. OCD_DEMO_BODIES names a file that gets the number of POSTs the tab made to the viewer's broker
// and the size in bytes of the largest body among them; when OCD_DEMO_CAP_BYTES names the proxy's cap for the broker, the run fails unless
// that largest body is a quarter of the cap or less; the demo's specs run from a scratch copy of this folder, which holds no other file.
// After the charts are read, the run clicks in each widget (the charts and the tables) and waits until every broker POST of the tab has
// its answer: the proxy's rule on the broker must pass every body that the viewer sends for those clicks too, and the run fails unless
// every broker POST carries no query string and the content type application/x-www-form-urlencoded and every query text that a body
// holds is a whole element set apart by %01.
const origin = (process.env.OCD_DEMO_PROXY_URL ?? '').replace(/\/$/, '');
const password = process.env.DEMO_GATE_PASSWORD ?? '';
const outcome = process.env.OCD_DEMO_OUTCOME ?? '';
const bodies = process.env.OCD_DEMO_BODIES ?? '';
const capBytes = Number(process.env.OCD_DEMO_CAP_BYTES ?? 0);
const BROKER = '/csp/sc/%CSP.Broker.cls';
const SESSION_KEY = 'ocudocket.session';
const ENTRY = 'Dashboards';
// The one file the viewer asks for that the platform does not have either (its own answer is 404, measured on the instance's own
// port): it is neither a 2xx nor a refusal worth a wider allow-list, and it is the only request allowed to fail.
const NO_SUCH_FILE = '/csp/sc/none';
const TITLES = [
  'Stock expiring within 3 weeks',
  'Expired stock',
  'Late sales orders',
  'Overdue shipments',
  'Revenue by basket',
  'On-time share by supplier',
];

test.setTimeout(420_000);

const count = (text) => Number((text ?? '').replace(/,/g, ''));

/** What one widget's chart draws: its series' names, its categories' labels and each series' values. */
async function chartsOf(tab) {
  return tab.evaluate(() => {
    const found = [];
    const walk = (node) => {
      if (!node) return;
      if (typeof node.getSeriesCount === 'function') {
        const labels = [];
        const label = node.chartPivot && node.getYLabelText ? node.getYLabelText.bind(node) : node.getXLabelText.bind(node);
        for (let at = 0; at < node.getSeriesSize(); at++) labels.push(label(at));
        const values = [];
        for (let series = 0; series < node.getSeriesCount(); series++) values.push(Array.from(node.getSeriesData(series)));
        found.push({ names: node.getSeriesNames(), labels, values });
        return;
      }
      (node.children ?? []).forEach(walk);
    };
    walk(window.zenPage);
    return found;
  });
}

const placeOf = (chart, label) =>
  chart.labels.findIndex((candidate) => typeof candidate === 'string' && (candidate === label || (candidate.endsWith('...') && label.startsWith(candidate.slice(0, -3)))));

function drawn(charts, label, name) {
  const found = [];
  for (const chart of charts) {
    const series = chart.names.indexOf(name);
    const at = placeOf(chart, label);
    if (series >= 0 && at >= 0) found.push(chart.values[series][at]);
  }
  expect(found.length, `a chart draws "${label}" with ${name}`).toBeGreaterThan(0);
  return found;
}

function expectDrawn(charts, label, name, want) {
  expect(drawn(charts, label, name), `the charts draw "${label}" with ${name} as ${want}`).toEqual(drawn(charts, label, name).map(() => want));
}

function expectFiguresOfTiles(charts, tiles) {
  expect(charts, 'the viewer holds one chart for each widget').toHaveLength(TITLES.length);
  const [, within, onHand] = /^([\d,]+) of ([\d,]+) units/.exec(tiles.OcuExpiringUnits.setting ?? '') ?? [];
  expect(within, 'the expiring tile names its two counts').toBeTruthy();
  expectDrawn(charts, 'Within21', 'Units', count(within));
  expectDrawn(charts, 'All stock', 'Units', count(onHand));
  const expired = tiles.OcuExpiredUnits;
  const [, lots] = /^([\d,]+) lots?\b/.exec(expired.figure.text) ?? [];
  expect(lots, 'the expired tile names its lots').toBeTruthy();
  expectDrawn(charts, 'Expired', 'Units', Number(expired.figure.value));
  expectDrawn(charts, 'Expired', 'Lots', count(lots));
  expectDrawn(charts, 'Late', 'Orders', Number(tiles.OcuLateSalesOrders.figure.value));
  expectDrawn(charts, 'Overdue', 'Shipments', Number(tiles.OcuOverdueShipments.figure.value));
  const revenue = tiles.OcuOrderedRevenue;
  expectDrawn(charts, 'All baskets', 'Revenue', Number(revenue.figure.value));
  const baskets = (revenue.definition?.counted ?? '').split('\n').slice(1);
  expect(baskets.length, 'the revenue tile lists its baskets').toBeGreaterThan(0);
  for (const line of baskets) {
    const at = line.lastIndexOf(': $');
    expectDrawn(charts, line.slice(0, at), 'Revenue', count(line.slice(at + 3)));
  }
  const suppliers = tiles.OcuOnTime.rows ?? [];
  expect(suppliers.length, 'the on-time tile lists its suppliers').toBeGreaterThan(0);
  const chart = charts.find((candidate) => candidate.names.length === 2 && candidate.names.every((name) => name.startsWith('Shipments/')));
  expect(chart, 'one chart draws the on-time and the delivered shipments of each supplier').toBeDefined();
  const pairs = suppliers.map((supplier) => {
    const at = placeOf(chart, supplier.name);
    return `${supplier.name}: ${at < 0 ? 'no bar' : `${chart.values[0][at]}/${chart.values[1][at]}`}`;
  });
  expect(chart.labels, 'the supplier chart has one category for each supplier of the tile').toHaveLength(suppliers.length);
  expect(pairs, "each supplier's bars are its tile row's on-time and delivered counts").toEqual(
    suppliers.map((supplier) => `${supplier.name}: ${supplier.counts.count.value}/${supplier.counts.total.value}`),
  );
}

test('the Dashboards entry renders the dashboard through the proxy: no sign-in form, six titles, six charts equal to the tiles, every request 2xx or 304', async ({ browser }) => {
  if (!origin || !password) throw new Error('OCD_DEMO_PROXY_URL and DEMO_GATE_PASSWORD are required');
  const context = await browser.newContext({ ignoreHTTPSErrors: true, viewport: { width: 1024, height: 768 } });
  try {
    const page = await context.newPage();
    await page.goto(`${origin}/ocudocket/`);
    await page.locator('#gate-password').fill(password);
    await page.locator('#gate-form button').click();
    await page.locator('ocu-sign-in form').waitFor();
    await page.locator('ocu-sign-in ocu-button-primary button').first().click();
    await page.locator('ocu-root ocu-home').waitFor({ state: 'attached' });
    const entry = page.locator('ocu-view-entries a.way', { hasText: ENTRY });
    await expect(entry).toHaveCount(1, { timeout: 60_000 });

    const seen = [];
    const sent = [];
    const shapes = [];
    const [tab] = await Promise.all([
      context.waitForEvent('page'),
      (async () => {
        context.on('page', (opened) => {
          opened.on('response', (response) =>
            seen.push({ method: response.request().method(), url: response.url(), status: response.status(), proxy: response.headers()['x-ocudocket-proxy'] ?? '' }),
          );
          opened.on('request', (request) => {
            if (request.method() === 'POST' && decodeURIComponent(new URL(request.url()).pathname) === BROKER) {
              sent.push(request.postDataBuffer()?.length ?? 0);
              shapes.push({ search: new URL(request.url()).search, type: request.headers()['content-type'] ?? '', body: request.postData() ?? '' });
            }
          });
        });
        await entry.click();
      })(),
    ]);
    await expect(tab).toHaveURL(/DashboardViewer\.zen\?.*DASHBOARD=/);
    await expect(tab.locator('input[name="IRISPassword"]')).toHaveCount(0);
    for (const title of TITLES) {
      await expect(tab.getByText(title, { exact: true }).first(), `the widget "${title}" shows`).toBeVisible({ timeout: 90_000 });
    }
    const holding = async () => (await chartsOf(tab).catch(() => [])).filter((chart) => chart.labels.length > 0 && chart.values.some((series) => series.length > 0)).length;
    await expect.poll(holding, { message: "the viewer's chart components hold the values of six charts", timeout: 90_000 }).toBe(TITLES.length);
    await tab.waitForLoadState('networkidle');
    await tab.waitForTimeout(1500);
    await expect(tab.locator('input[name="IRISPassword"]')).toHaveCount(0);

    const token = await page.evaluate((key) => JSON.parse(sessionStorage.getItem(key) ?? 'null')?.access ?? '', SESSION_KEY);
    expect(token).not.toBe('');
    const answer = await context.request.get(`${origin}/ocudocket/api/v1/kpis`, { headers: { Authorization: `Bearer ${token}` } });
    expect(answer.status()).toBe(200);
    const tiles = Object.fromEntries(((await answer.json()).data ?? []).map((tile) => [tile.id, tile]));
    expectFiguresOfTiles(await chartsOf(tab), tiles);

    // Clicks in every widget: a few points of each widget's area, scrolled into view first.
    const beforeClicks = sent.length;
    const perWidget = [];
    for (const title of TITLES) {
      const sentBefore = sent.length;
      const heading = tab.getByText(title, { exact: true }).first();
      await heading.scrollIntoViewIfNeeded();
      const box = await heading.boundingBox();
      expect(box, `the widget "${title}" has a place on the page`).not.toBeNull();
      for (let across = 0; across < 4; across++) {
        for (let down = 1; down < 4; down++) {
          await tab.mouse.click(box.x + 30 + across * 70, box.y + 30 + down * 40);
          await tab.waitForTimeout(500);
        }
      }
      await tab.waitForTimeout(1000);
      perWidget.push(sent.length - sentBefore);
    }
    const brokerAnswers = () => seen.filter((r) => r.method === 'POST' && decodeURIComponent(new URL(r.url).pathname) === BROKER).length;
    await expect.poll(brokerAnswers, { message: 'every broker POST of the tab has its answer', timeout: 30_000 }).toBe(sent.length);
    console.log(`broker posts after the clicks, per widget: ${perWidget.join(' ')}`);
    expect(sent.length, 'the clicks in the widgets made the viewer post to its broker').toBeGreaterThan(beforeClicks);

    const kinds = new Map();
    for (const r of seen) {
      const key = `${r.method} ${new URL(r.url).pathname.replace(/[0-9]+/g, 'N')} ${r.status}`;
      kinds.set(key, (kinds.get(key) ?? 0) + 1);
    }
    if (outcome) writeFileSync(outcome, [...kinds].map(([key, n]) => `${key} ${n}`).sort().join('\n') + '\n');
    if (bodies) writeFileSync(bodies, `${sent.length} ${Math.max(0, ...sent)}\n`);
    expect(sent.length, 'the tab posted to the viewer\'s broker').toBeGreaterThan(0);
    expect(shapes.filter((s) => s.search !== '' || s.type !== 'application/x-www-form-urlencoded').length, 'every broker POST has no query string and the form content type').toBe(0);
    // Where the query texts sit: each one a whole element of a body, set apart by %01 on both sides.
    let texts = 0;
    let set = 0;
    for (const { body } of shapes) {
      for (const hit of body.matchAll(/select%20/gi)) {
        texts++;
        const end = body.indexOf('%01', hit.index);
        const closed = end > 0 && !/[&]/.test(body.slice(hit.index, end));
        if (body.slice(hit.index - 3, hit.index) === '%01' && closed) set++;
      }
    }
    console.log(`broker posts ${shapes.length}, after the clicks ${shapes.length - beforeClicks}, query texts ${texts}, set apart by %01 ${set}`);
    expect(texts, 'the dashboard\'s broker bodies hold query texts').toBeGreaterThan(0);
    expect(set, 'every query text in a broker body is a whole element set apart by %01').toBe(texts);
    if (capBytes > 0) expect(Math.max(0, ...sent) * 4, 'the largest broker body is a quarter of the proxy cap or less').toBeLessThanOrEqual(capBytes);
    expect(seen.length, 'the tab made requests').toBeGreaterThan(5);
    expect(seen.filter((r) => !r.url.startsWith(origin + '/')).map((r) => r.method), 'nothing is requested from another origin').toEqual([]);
    const absent = (r) => r.method === 'GET' && new URL(r.url).pathname === NO_SUCH_FILE;
    const bad = seen.filter((r) => !absent(r) && (!((r.status >= 200 && r.status < 300) || r.status === 304) || r.proxy !== ''));
    expect(
      bad.map((r) => `${r.method} ${new URL(r.url).pathname} ${r.status} ${r.proxy}`),
      'every request of the tab is answered 2xx or 304, none by the proxy',
    ).toEqual([]);
  } finally {
    await context.close();
  }
});
