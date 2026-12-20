import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

import { expect, test } from '@playwright/test';

// The juror's route on the online demo, in Chromium, from the gate to a reset with the tab open. One browser context passes the gate and
// presses "Enter the demo". The header shows "Demo resets" over "10 minutes after a change" with the guide on, and the list holds as many rows as
// demo/expected-count.py gives for the dataset, the as-of date and the features of the status call (the kinds whose expected file
// holds a deadline: AD-21). The test opens "Stop buying parts that are already covered", approves its recommended option and agrees in
// the large-amount step. Then: the home view shows the notice, the row has left the list, the count is marked "Changed", the header
// shows a time with its zone (no date, no countdown), and the newest entry of the decision log (GET /ocudocket/api/v1/log, newest
// first, with the tab's own token: the screen has no log view yet) has the by-line of log.by.screen for "Demo visitor" (catalog keys)
// for that decision. The tab stays open while the host check restores the list. Once those checks of the press have passed, the test
// samples the screen's address and the status call through the proxy every 250 ms; at the first sample that is the short "starting fresh" page, the tab reloads and must get that page at
// the same address (503, X-OcuDocket-Proxy: fresh, no-store); then the tab returns by itself, signed in, on the same view, with banner 2
// once, the header says "10 minutes after a change", and the rows again equal what the expected files give and include stop-buying; a later reload shows
// no banner. A run with no `fresh` sample before the screen returns is a failure. One line of seconds goes to OCD_DEMO_TIMELINE: the
// seconds from the press to the first `fresh` sample, and from there to the tab's return.
// The guide's marker on stop-buying's row (decision-list.pill.next-step) is checked by its own test, which runs on every run
// (DW-527): the demo ships the guide.
// It reads OCD_DEMO_PROXY_URL (the proxy's address, with no trailing slash), DEMO_GATE_PASSWORD (never printed), OCD_DEMO_ROOT (the
// repository, for the catalogs and expected files) and OCD_DEMO_TIMELINE (an output path). OCD_DEMO_BODIES names a file that gets the number
// of POSTs the tab made to the API and the size in bytes of the largest body among them; when OCD_DEMO_CAP_BYTES names the proxy's cap for
// the API, the run fails unless that largest body is a quarter of the cap or less. It presses once on the demo it meets, so
// nothing may be due when it starts: it fails at once when something is.
const origin = (process.env.OCD_DEMO_PROXY_URL ?? '').replace(/\/$/, '');
const password = process.env.DEMO_GATE_PASSWORD ?? '';
const timelineFile = process.env.OCD_DEMO_TIMELINE ?? '';
const repository = process.env.OCD_DEMO_ROOT ?? '';
const bodies = process.env.OCD_DEMO_BODIES ?? '';
const capBytes = Number(process.env.OCD_DEMO_CAP_BYTES ?? 0);
const SESSION_KEY = 'ocudocket.session';
const TITLE = 'stop-buying__all';
const HEADER = 'ocu-app-header ocu-demo-reset-info';
// The header's as-of readout shows only once the screen's status call has answered, and banner 2 comes with that same answer.
const AS_OF = 'ocu-app-header .group.start .readout';
const API = '/ocudocket/api/v1';

test.describe.configure({ mode: 'serial' });
test.setTimeout(600_000);
test.beforeAll(() => {
  if (!origin || !password || !timelineFile || !repository) {
    throw new Error('OCD_DEMO_PROXY_URL, DEMO_GATE_PASSWORD, OCD_DEMO_TIMELINE and OCD_DEMO_ROOT are required');
  }
  if (!fs.existsSync(path.join(repository, 'demo', 'expected-count.py'))) throw new Error('OCD_DEMO_ROOT does not hold demo/expected-count.py');
});

const strings = () => JSON.parse(execFileSync('python3', ['-I', path.join(repository, 'ci', 'catalogs.py'), 'dump', repository], { encoding: 'utf8' }));

const tokens = (page) =>
  page.evaluate((key) => {
    const held = JSON.parse(sessionStorage.getItem(key) ?? 'null');
    return held?.access ?? '';
  }, SESSION_KEY);

async function enterTheDemo(page, text) {
  await page.goto(`${origin}/ocudocket/#/`);
  await page.locator('ocu-sign-in form').waitFor();
  await expect(page.locator('ocu-sign-in ocu-button-primary button').first()).toHaveText(text['shell.sign-in.enter-demo']);
  await page.locator('ocu-sign-in ocu-button-primary button').first().click();
  await page.locator(AS_OF).waitFor();
  await page.locator('ocu-root ocu-home').waitFor({ state: 'attached' });
}

/** A read of the API with the tab's own token: the envelope, or the status code when it is not 200. */
async function read(page, route) {
  const token = await tokens(page);
  const answer = await page.context().request.get(`${origin}${API}${route}`, { headers: { Authorization: `Bearer ${token}` }, failOnStatusCode: false });
  if (answer.status() !== 200) throw new Error(`GET ${route} answered ${answer.status()}`);
  return answer.json();
}

/** The number demo/expected-count.py gives for the status call's dataset, as-of date and features. */
async function expectedOpen(page) {
  const status = await read(page, '/status');
  const features = status.data.features.filter((feature) => /^[a-z0-9]+(-[a-z0-9]+)*$/.test(feature));
  const out = execFileSync('python3', ['-I', path.join(repository, 'demo', 'expected-count.py'), status.dataset, status.asOf, ...features], { encoding: 'utf8' });
  return { count: Number(out.trim()), status };
}

async function openedGate(browser) {
  const context = await browser.newContext({ ignoreHTTPSErrors: true });
  const opened = await context.request.post(`${origin}/_demo/gate`, { headers: { 'X-OcuDocket-Gate': password } });
  expect(opened.status()).toBe(204);
  return context;
}

const clockPattern = /^\d{1,2}:\d{2} (AM|PM) \S+$/;
const count = (page) => page.locator('ocu-decision-row').count();

test('the guide marks stop-buying as the next step', async ({ browser }) => {
  const text = strings();
  const context = await openedGate(browser);
  const page = await context.newPage();
  await enterTheDemo(page, text);
  const marker = page.locator('ocu-decision-row').first().locator('.title ocu-status-pill.pill');
  await expect(page.locator('ocu-decision-row').first().locator('.title .text')).toHaveText(text['stop-buying.decision.title']);
  await expect(marker).toHaveText(text['decision-list.pill.next-step']);
  await expect(page.locator('ocu-decision-row .title ocu-status-pill.pill')).toHaveCount(1);
  await context.close();
});

test('the route: the gate, Enter the demo, stop buying, Approve and Agree, then a reset with the tab open', async ({ browser }) => {
  const text = strings();
  const context = await openedGate(browser);
  const sent = [];
  context.on('request', (request) => {
    if (request.method() === 'POST' && new URL(request.url()).pathname.startsWith('/ocudocket/api/')) sent.push(request.postDataBuffer()?.length ?? 0);
  });
  const tab = await context.newPage();
  await enterTheDemo(tab, text);
  const hash = await tab.evaluate(() => location.hash);
  expect(hash, 'Enter the demo opens the home view').toBe('#/');
  expect(await tokens(tab), 'the tab holds a token').not.toBe('');

  // Step 1: nothing is due, and the guide is on.
  const header = tab.locator(HEADER);
  await expect(header.locator('.label'), 'step 1: the header names the reset').toHaveText(text['shell.header.starts-fresh']);
  await expect(header.locator('.type-body-strong'), 'step 1: the header says nothing is due, so the run starts on a fresh list').toHaveText(text['shell.header.not-due']);
  await expect(tab.locator('ocu-guide-strip'), 'step 1: the guide is on').toHaveCount(1);
  const { count: expectedAtStart, status: statusAtStart } = await expectedOpen(tab);
  expect(statusAtStart.data.startsFreshAt, 'something is due at the start: wait for the reset, then run again').toBeNull();
  expect(expectedAtStart, 'step 1: expected files name at least stop-buying').toBeGreaterThanOrEqual(1);
  await expect(tab.locator('ocu-decision-row'), 'step 1: the rows equal the expected count').toHaveCount(expectedAtStart);
  await expect(tab.locator('ocu-decision-count h1'), 'step 1: the count reads the same').toContainText(String(expectedAtStart));

  // Step 2: open stop-buying, approve the recommended option, agree in the large-amount step.
  const row = tab.locator('ocu-decision-row button').filter({ has: tab.locator('.title .text', { hasText: text['stop-buying.decision.title'] }) });
  await expect(row, 'step 2: stop-buying is on the list').toHaveCount(1);
  await row.click();
  await expect.poll(() => tab.evaluate(() => location.hash), { message: 'step 2: the row opens #/decisions/stop-buying__all' }).toBe(`#/decisions/${TITLE}`);
  await expect(tab.locator('ocu-decision-view h1'), 'step 2: the decision names itself').toHaveText(text['stop-buying.decision.title']);
  const radios = tab.locator('ocu-option-block input[type="radio"]');
  await expect(radios.first(), 'step 2: the recommended option is the first and is checked').toBeChecked();
  await tab.locator('ocu-option-block ocu-button-primary button').click();
  const dialog = tab.locator('ocu-large-amount-step dialog');
  await expect(dialog, 'step 2: the large-amount step opens').toBeVisible();
  await expect(dialog.locator('.rule'), 'step 2: the step says its rule').toHaveText(text['press.step.rule']);
  const pressed = Date.now();
  await dialog.locator('ocu-button-primary button').click();

  // Step 3: the notice, the row gone, the count marked Changed, the time with its zone, and the log's newest entry.
  const notice = tab.locator('ocu-approve-notice ocu-result-notice');
  await expect(notice, 'step 3: the notice shows').toBeVisible({ timeout: 90_000 });
  await expect(notice.locator('.lead'), 'step 3: the notice says Done.').toHaveText(text['press.notice.done']);
  await expect(tab.locator('ocu-decision-count ocu-status-pill'), 'step 3: the count is marked Changed').toHaveText(text['kpis.tile.changed']);
  await expect(tab.locator('ocu-decision-row'), 'step 3: one row fewer').toHaveCount(expectedAtStart - 1);
  await expect(tab.locator('ocu-decision-row .title .text', { hasText: text['stop-buying.decision.title'] }), 'step 3: stop-buying has left the list').toHaveCount(0);
  const due = header.locator('.type-body-strong');
  await expect(due, 'step 3: the header shows a time with its zone, no date and no countdown').not.toHaveText(text['shell.header.not-due'], { timeout: 30_000 });
  expect((await due.textContent()).trim(), 'step 3: the header time is a clock time and a short zone').toMatch(clockPattern);
  const log = await read(tab, '/log');
  const newest = log.data[0];
  expect(newest.decision, 'step 3: the newest log entry is the stop-buying decision').toBe(TITLE);
  expect(newest.byLine, 'step 3: the newest log entry says who and which channel').toBe(text['log.by.screen'].replace('{who}', text['shell.demo.visitor-name']));

  // Step 4: the host check restores the list while the tab is open.
  const samples = [];
  let sampling = true;
  let freshSeen;
  const firstFresh = new Promise((resolve) => {
    freshSeen = resolve;
  });
  const look = async (route) => {
    try {
      const answer = await context.request.get(`${origin}${route}`, { maxRedirects: 0, failOnStatusCode: false, timeout: 4000 });
      return { status: answer.status(), proxy: answer.headers()['x-ocudocket-proxy'] ?? '' };
    } catch {
      return { status: 0, proxy: '' };
    }
  };
  const sampler = (async () => {
    while (sampling) {
      const at = Date.now();
      const [screen, api] = await Promise.all([look('/ocudocket/'), look(`${API}/status`)]);
      samples.push({ at, screen, api });
      if (screen.proxy === 'fresh') freshSeen(at);
      await new Promise((resolve) => setTimeout(resolve, 250));
    }
  })();
  const marks = {};
  let failure;
  try {
    const timer = new Promise((resolve) => setTimeout(() => resolve(0), 540_000));
    marks.fresh = await Promise.race([firstFresh, timer]);
    expect(marks.fresh, 'step 4: no sample was the short page before the 540 s were up: the host check did not restore').not.toBe(0);
    const navigation = await tab.reload({ waitUntil: 'commit' });
    expect(navigation.status(), 'step 4: the reload at the first short page gets that page, not the screen').toBe(503);
    expect(navigation.headers()['x-ocudocket-proxy']).toBe('fresh');
    expect(navigation.headers()['cache-control']).toBe('no-store');
    expect(tab.url(), 'step 4: the short page is at the address asked for').toBe(`${origin}/ocudocket/#/`);
    await expect(tab.locator('main[data-form="fresh"]')).toBeAttached();
    await expect(tab.locator(AS_OF), 'step 4: the tab returns by itself').toBeVisible({ timeout: 240_000 });
    marks.back = Date.now();
    expect(await tab.evaluate(() => location.hash), 'step 4: it returns to the same view').toBe(hash);
    expect(await tokens(tab), 'step 4: it is still signed in').not.toBe('');
    await expect(tab.locator('ocu-banner').filter({ hasText: text['shell.banner.fresh'] }), 'step 4: banner 2 shows once').toHaveCount(1);
    await expect(tab.locator('ocu-banner')).toHaveCount(1);
    await expect(header.locator('.type-body-strong'), 'step 4: the header says 10 minutes after a change again').toHaveText(text['shell.header.not-due']);
    const after = await expectedOpen(tab);
    expect(after.status.data.startsFreshAt, 'step 4: nothing is due').toBeNull();
    expect(after.count, 'step 4: the expected count is what it was').toBe(expectedAtStart);
    await expect(tab.locator('ocu-decision-row'), 'step 4: the rows equal the expected count again').toHaveCount(after.count);
    await expect(tab.locator('ocu-decision-row .title .text', { hasText: text['stop-buying.decision.title'] }), 'step 4: stop-buying is back').toHaveCount(1);
    await tab.reload();
    await tab.locator(AS_OF).waitFor();
    await expect(tab.locator('ocu-banner'), 'step 4: a reload shows no banner').toHaveCount(0);
  } catch (error) {
    failure = error;
  } finally {
    sampling = false;
    await sampler;
    const seconds = (at) => (at ? ((at - pressed) / 1000).toFixed(1) : 'none');
    const toFresh = marks.fresh ? ((marks.fresh - pressed) / 1000).toFixed(1) : 'none';
    const toBack = marks.fresh && marks.back ? ((marks.back - marks.fresh) / 1000).toFixed(1) : 'none';
    fs.writeFileSync(timelineFile, `press to fresh ${toFresh} s, fresh to return ${toBack} s (press at 0.0; ${seconds(marks.back)} s in all)\n`);
    if (bodies) fs.writeFileSync(bodies, `${sent.length} ${Math.max(0, ...sent)}\n`);
    await context.close();
  }
  if (failure) throw failure;
  expect(sent.length, 'the tab posted to the API').toBeGreaterThan(0);
  if (capBytes > 0) expect(Math.max(0, ...sent) * 4, 'the largest API body is a quarter of the proxy cap or less').toBeLessThanOrEqual(capBytes);
});
