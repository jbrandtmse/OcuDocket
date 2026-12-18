import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

import { expect, test } from '@playwright/test';

// Two visitors on one decision, in Chromium. Two browser contexts each pass the gate, press "Enter the demo", open "Stop buying parts
// that are already covered" and press Approve, so that each shows the large-amount step. Then both press Agree at the same moment.
// Exactly one press is applied (the notice that says Done.) and the other is refused with the one refusal message, the warning notice
// whose sentence is common.error.not-open; the decision log, read with a tab's own token (GET /ocudocket/api/v1/log), holds one entry,
// for stop-buying. Nothing may be due and the log must be empty when it starts: it fails at once when they are not. The demo starts
// fresh again some minutes after the press (on a local stack, run ./reset.sh).
// The guide's naming of the next open item for the losing browser is checked by its own test, which looks at the page the race left
// (the strip's "Next:" label, the one marker "Next step" on the row of the first open item of the guide's order, worked out from the
// served answers, and stop-buying gone from the list) and runs on every run (DW-527): the demo ships the guide.
// It reads OCD_DEMO_PROXY_URL (the proxy's address, with no trailing slash), DEMO_GATE_PASSWORD (never printed) and OCD_DEMO_ROOT (the
// repository, for the catalogs' texts). OCD_DEMO_BODIES names a file that gets the number of POSTs the two tabs made to the API and the size
// in bytes of the largest body among them; when OCD_DEMO_CAP_BYTES names the proxy's cap for the API, the run fails unless that largest body
// is a quarter of the cap or less.
const origin = (process.env.OCD_DEMO_PROXY_URL ?? '').replace(/\/$/, '');
const password = process.env.DEMO_GATE_PASSWORD ?? '';
const repository = process.env.OCD_DEMO_ROOT ?? '';
const bodies = process.env.OCD_DEMO_BODIES ?? '';
const capBytes = Number(process.env.OCD_DEMO_CAP_BYTES ?? 0);
const SESSION_KEY = 'ocudocket.session';
const UID = 'stop-buying__all';
const AS_OF = 'ocu-app-header .group.start .readout';
const API = '/ocudocket/api/v1';

test.describe.configure({ mode: 'serial' });
test.setTimeout(300_000);
test.beforeAll(() => {
  if (!origin || !password || !repository) throw new Error('OCD_DEMO_PROXY_URL, DEMO_GATE_PASSWORD and OCD_DEMO_ROOT are required');
  if (!fs.existsSync(path.join(repository, 'ci', 'catalogs.py'))) throw new Error('OCD_DEMO_ROOT does not hold ci/catalogs.py');
});

const strings = () => JSON.parse(execFileSync('python3', ['-I', path.join(repository, 'ci', 'catalogs.py'), 'dump', repository], { encoding: 'utf8' }));

const tokens = (page) =>
  page.evaluate((key) => {
    const held = JSON.parse(sessionStorage.getItem(key) ?? 'null');
    return held?.access ?? '';
  }, SESSION_KEY);

async function read(page, route) {
  const answer = await page.context().request.get(`${origin}${API}${route}`, { headers: { Authorization: `Bearer ${await tokens(page)}` }, failOnStatusCode: false });
  if (answer.status() !== 200) throw new Error(`GET ${route} answered ${answer.status()}`);
  return answer.json();
}

// The guide's order, read from web/src/app/guide/part1-order.ts (NAMED_ITEM_ORDER), so that the test keeps no copy of it.
function namedOrder() {
  const source = fs.readFileSync(path.join(repository, 'web', 'src', 'app', 'guide', 'part1-order.ts'), 'utf8');
  const list = /NAMED_ITEM_ORDER[^=]*=\s*\[([^\]]*)\]/.exec(source);
  if (!list) throw new Error('part1-order.ts: NAMED_ITEM_ORDER not found');
  return [...list[1].matchAll(/'([a-z-]+)'/g)].map((match) => match[1]);
}

// The item the guide names, by the rule of part1-order.ts (namedItem), from the answers the screen reads: the first kind of the order that
// the status lists and that has an open decision row, else an open job that asks to be confirmed and is not the pack-first list. The
// test cannot import the app's TypeScript, so it states the rule here and reads the order from the file.
async function nextItem(page) {
  const features = (await read(page, '/status')).data.features;
  const rows = (await read(page, '/decisions')).data.groups.flatMap((group) => group.decisions).filter((row) => row.state === 'open');
  const jobs = (await read(page, '/strip')).data.jobs.filter((job) => job.state === 'open' && job.confirm === true && job.list !== true);
  for (const kind of namedOrder()) {
    if (!features.includes(kind)) continue;
    const row = rows.find((candidate) => candidate.uid.split('__')[0] === kind);
    if (row) return { job: false, title: row.title };
    const job = jobs.find((candidate) => candidate.kind === kind);
    if (job) return { job: true, title: job.title };
  }
  return null;
}

// What the race left, for the guide's test: the two contexts and which tab lost.
const held = { contexts: [], loser: null, text: null };
const sent = [];

test.afterAll(async () => {
  for (const context of held.contexts) await context.close().catch(() => undefined);
});

test('two browsers agree together on one decision: one is applied, the other gets the one refusal message, and the log has one entry', async ({ browser }) => {
  const text = strings();
  held.text = text;
  const pages = [];
  for (let visitor = 0; visitor < 2; visitor += 1) {
    const context = await browser.newContext({ ignoreHTTPSErrors: true });
    held.contexts.push(context);
    context.on('request', (request) => {
      if (request.method() === 'POST' && new URL(request.url()).pathname.startsWith('/ocudocket/api/')) sent.push(request.postDataBuffer()?.length ?? 0);
    });
    const opened = await context.request.post(`${origin}/_demo/gate`, { headers: { 'X-OcuDocket-Gate': password } });
    expect(opened.status()).toBe(204);
    const page = await context.newPage();
    await page.goto(`${origin}/ocudocket/#/`);
    await page.locator('ocu-sign-in form').waitFor();
    await page.locator('ocu-sign-in ocu-button-primary button').first().click();
    await page.locator(AS_OF).waitFor();
    await page.locator('ocu-root ocu-home').waitFor({ state: 'attached' });
    pages.push(page);
  }
  const status = await read(pages[0], '/status');
  expect(status.data.startsFreshAt, 'something is due at the start: wait for the reset, then run again').toBeNull();
  const before = await read(pages[0], '/log');
  expect(before.data, 'the log is not empty at the start: wait for the reset, then run again').toHaveLength(0);

  for (const [at, page] of pages.entries()) {
    const row = page.locator('ocu-decision-row button').filter({ has: page.locator('.title .text', { hasText: text['stop-buying.decision.title'] }) });
    await expect(row, `visitor ${at + 1}: stop-buying is on the list`).toHaveCount(1);
    await row.click();
    await expect.poll(() => page.evaluate(() => location.hash), { message: `visitor ${at + 1}: the row opens the decision` }).toBe(`#/decisions/${UID}`);
    await page.locator('ocu-option-block ocu-button-primary button').click();
    await expect(page.locator('ocu-large-amount-step dialog'), `visitor ${at + 1}: the large-amount step opens`).toBeVisible();
  }

  // Both press Agree together: each click is sent from its own tab in the same turn of the event loop.
  await Promise.all(pages.map((page) => page.locator('ocu-large-amount-step dialog ocu-button-primary button').click({ noWaitAfter: true })));

  const done = pages.map((page) => page.locator('ocu-approve-notice ocu-result-notice[data-tone="success"]'));
  const refused = pages.map((page) => page.locator('ocu-approve-notice ocu-result-notice[data-tone="warning"]'));
  const answered = async () => {
    let total = 0;
    for (const locator of [...done, ...refused]) total += await locator.count();
    return total;
  };
  await expect.poll(answered, { message: 'both presses are answered: a notice in each tab', timeout: 90_000 }).toBe(2);
  const applied = await Promise.all(done.map((notice) => notice.count()));
  const warned = await Promise.all(refused.map((notice) => notice.count()));
  expect(applied.reduce((a, b) => a + b, 0), 'one notice is Done.: exactly one press is applied').toBe(1);
  expect(warned.reduce((a, b) => a + b, 0), 'one notice is the warning: exactly one press is refused').toBe(1);
  const winner = applied.indexOf(1);
  const loser = warned.indexOf(1);
  expect(loser, 'the refused press is the other tab').toBe(1 - winner);
  await expect(done[winner].locator('.lead')).toHaveText(text['press.notice.done']);
  await expect(refused[loser].locator('.sentence'), 'the refusal says the one message').toHaveText(text['common.error.not-open']);
  held.loser = pages[loser];
  const log = await read(pages[winner], '/log');
  expect(log.data, 'the log holds one entry').toHaveLength(1);
  expect(log.data[0].decision, 'the entry is the stop-buying decision').toBe(UID);
  expect(log.data[0].byLine).toBe(text['log.by.screen'].replace('{who}', text['shell.demo.visitor-name']));
  if (bodies) fs.writeFileSync(bodies, `${sent.length} ${Math.max(0, ...sent)}\n`);
  expect(sent.length, 'the tabs posted to the API').toBeGreaterThan(0);
  if (capBytes > 0) expect(Math.max(0, ...sent) * 4, 'the largest API body is a quarter of the proxy cap or less').toBeLessThanOrEqual(capBytes);
});

test('the losing browser\'s guide names the next open item', async () => {
  expect(held.loser, 'the race left a losing tab').not.toBeNull();
  const strip = held.loser.locator('ocu-guide-strip');
  await expect(strip).toHaveCount(1);
  await expect(strip).toContainText(held.text['guide.strip.next']);
  // The refusal opened the home view again, and stop-buying is settled: the "Next step" marker has moved to the first open item of the
  // guide's order, a decision's row or a job's row, and stands on that row alone. The row's wait is up to 30 s: the list is loaded
  // again after the refusal, and the marker is on stop-buying's row until then. The marker's locator inside `has` names only what is
  // under the row.
  const marked = held.text['decision-list.pill.next-step'];
  const markers = held.loser.locator('ocu-decision-row .title ocu-status-pill.pill, ocu-job-row .title ocu-status-pill.next-step').filter({ hasText: marked });
  const stopBuying = held.loser.locator('ocu-decision-row').filter({ has: held.loser.locator('.title .text', { hasText: held.text['stop-buying.decision.title'] }) });
  const next = await nextItem(held.loser);
  expect(next, 'the guide has an open item to name').not.toBeNull();
  const pill = held.loser.locator(next.job ? '.title ocu-status-pill.next-step' : '.title ocu-status-pill.pill').filter({ hasText: marked });
  const row = held.loser.locator(next.job ? 'ocu-job-row' : 'ocu-decision-row').filter({ hasText: next.title }).filter({ has: pill });
  await expect(row, `the marker is on the ${next.job ? 'job' : 'decision'} row "${next.title}", the first open item of the guide's order`).toHaveCount(1, { timeout: 30_000 });
  await expect(stopBuying, 'stop-buying is no longer on the list').toHaveCount(0);
  await expect(markers).toHaveCount(1);
});
