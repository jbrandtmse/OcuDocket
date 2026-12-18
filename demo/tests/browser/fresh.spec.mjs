import { execFile, execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

import { expect, test } from '@playwright/test';

// A restart through the demo's proxy on a real instance, in one browser context past the gate. Tab A and tab B each press "Enter the
// demo" and stay on the home view. `./reset.sh` runs in the stack's folder while the test samples, every 250 ms, the screen's address
// and the API's status call (no token) through the proxy. At the first sample that is the short "starting fresh" page, tab B reloads
// and must get that page at the same address. Then: tab A shows the failure notice during the restart; tab B returns by itself,
// signed in, on the same address, with banner 2; tab A ends signed in on the same hash with banner 2; a reload of tab A shows no
// banner. The seconds each status was seen go to OCD_DEMO_TIMELINE as one line. It reads OCD_DEMO_PROXY_URL (the proxy's https
// address), DEMO_GATE_PASSWORD (never printed), OCD_DEMO_RESET_DIR (the stack's folder, which holds reset.sh), OCD_DEMO_TIMELINE (an
// output path) and OCD_DEMO_ROOT (the repository, for the screen's catalog texts). The instance must have the demo setting on.
const origin = (process.env.OCD_DEMO_PROXY_URL ?? '').replace(/\/$/, '');
const password = process.env.DEMO_GATE_PASSWORD ?? '';
const resetDir = process.env.OCD_DEMO_RESET_DIR ?? '';
const timelineFile = process.env.OCD_DEMO_TIMELINE ?? '';
const repository = process.env.OCD_DEMO_ROOT ?? '';
const SESSION_KEY = 'ocudocket.session';
// The header's as-of readout. It shows only once the screen's status call has answered, and banner 2 comes with that same answer.
const AS_OF = 'ocu-app-header .group.start .readout';

test.setTimeout(420_000);
test.beforeAll(() => {
  if (!origin || !password || !resetDir || !timelineFile || !repository) {
    throw new Error('OCD_DEMO_PROXY_URL, DEMO_GATE_PASSWORD, OCD_DEMO_RESET_DIR, OCD_DEMO_TIMELINE and OCD_DEMO_ROOT are required');
  }
  if (!fs.existsSync(path.join(resetDir, 'reset.sh'))) throw new Error('OCD_DEMO_RESET_DIR does not hold reset.sh');
});

const strings = () => JSON.parse(execFileSync('python3', ['-I', path.join(repository, 'ci', 'catalogs.py'), 'dump', repository], { encoding: 'utf8' }));

const tokens = (page) =>
  page.evaluate((key) => {
    const held = JSON.parse(sessionStorage.getItem(key) ?? 'null');
    return held?.access ?? '';
  }, SESSION_KEY);

async function enterTheDemo(page) {
  await page.goto(`${origin}/ocudocket/#/`);
  await page.locator('ocu-sign-in form').waitFor();
  await page.locator('ocu-sign-in ocu-button-primary button').first().click();
  await page.locator(AS_OF).waitFor();
}

test('a restart seen from the proxy and from two tabs: the short page, the failure notice, and a return that is signed in with banner 2', async ({ browser }) => {
  const text = strings();
  const banner = text['shell.banner.fresh'];
  expect(banner).toBeTruthy();
  const context = await browser.newContext({ ignoreHTTPSErrors: true });
  const opened = await context.request.post(`${origin}/_demo/gate`, { headers: { 'X-OcuDocket-Gate': password } });
  expect(opened.status()).toBe(204);

  const tabA = await context.newPage();
  await enterTheDemo(tabA);
  expect(await tokens(tabA)).not.toBe('');
  const hashA = await tabA.evaluate(() => location.hash);
  expect(hashA).toBe('#/');
  const tabB = await context.newPage();
  await enterTheDemo(tabB);
  expect(await tokens(tabB)).not.toBe('');
  const addressB = tabB.url();
  expect(new URL(addressB).hash).toBe('#/');
  await expect(tabA.locator('ocu-banner')).toHaveCount(0);
  await expect(tabB.locator('ocu-banner')).toHaveCount(0);

  const samples = [];
  let started = Date.now();
  const seconds = (at) => Math.max(0, (at - started) / 1000);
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
      const [screen, api] = await Promise.all([look('/ocudocket/'), look('/ocudocket/api/v1/status')]);
      samples.push({ at, screen, api });
      if (screen.proxy === 'fresh') freshSeen(at);
      await new Promise((resolve) => setTimeout(resolve, 250));
    }
  })();

  started = Date.now();
  const reset = new Promise((resolve, reject) => {
    execFile('bash', ['./reset.sh'], { cwd: resetDir, timeout: 300_000, maxBuffer: 64 * 1024 * 1024 }, (error) => (error ? reject(error) : resolve(Date.now())));
  });
  reset.catch(() => undefined);

  const marks = {};
  const noticeA = tabA
    .locator('ocu-failure-notice')
    .waitFor({ state: 'attached', timeout: 240_000 })
    .then(() => {
      marks.noticeA = Date.now();
    });
  const bannerA = tabA
    .locator('ocu-banner')
    .filter({ hasText: banner })
    .waitFor({ state: 'attached', timeout: 240_000 })
    .then(() => {
      marks.bannerA = Date.now();
    });
  noticeA.catch(() => undefined);
  bannerA.catch(() => undefined);

  let failure;
  try {
    const at = await Promise.race([firstFresh, reset.then(() => 0)]);
    expect(at, 'the proxy answered the short page at some sample during the restart').not.toBe(0);
    const navigation = await tabB.reload({ waitUntil: 'commit' });
    expect(navigation.status(), 'tab B reloaded at the first short page: that page, not the screen').toBe(503);
    expect(navigation.headers()['x-ocudocket-proxy']).toBe('fresh');
    expect(navigation.headers()['cache-control']).toBe('no-store');
    expect(tabB.url()).toBe(addressB);
    await expect(tabB.locator('main[data-form="fresh"]')).toBeAttached();

    await noticeA;
    await expect(tabB.locator(AS_OF)).toBeVisible({ timeout: 240_000 });
    marks.returnB = Date.now();
    expect(tabB.url(), 'tab B is on the address it asked for').toBe(addressB);
    expect(await tokens(tabB)).not.toBe('');
    await expect(tabB.locator('ocu-banner').filter({ hasText: banner })).toHaveCount(1);

    await bannerA;
    await expect(tabA.locator(AS_OF)).toBeVisible();
    expect(await tabA.evaluate(() => location.hash)).toBe(hashA);
    expect(await tokens(tabA)).not.toBe('');
    expect(marks.noticeA, 'tab A showed the failure notice before banner 2').toBeLessThan(marks.bannerA);
    await tabA.reload();
    await tabA.locator(AS_OF).waitFor();
    await expect(tabA.locator('ocu-banner')).toHaveCount(0);
  } catch (error) {
    failure = error;
  } finally {
    // A failed wait still lets ./reset.sh finish, so the stack is never left in the middle of a restore.
    const finished = await reset.catch(() => 0);
    await new Promise((resolve) => setTimeout(resolve, 1500));
    sampling = false;
    await sampler;
    const runs = (pick) => {
      const seen = new Map();
      for (const sample of samples) {
        const answer = pick(sample);
        const key = `${answer.status}${answer.proxy ? `/${answer.proxy}` : ''}`;
        const at = seconds(sample.at);
        const held = seen.get(key);
        if (held) held.last = at;
        else seen.set(key, { first: at, last: at });
      }
      return [...seen.entries()].map(([key, span]) => `${key} ${span.first.toFixed(1)}-${span.last.toFixed(1)}`).join(', ');
    };
    const at = (mark) => (mark ? seconds(mark).toFixed(1) : 'none');
    const line = `screen: ${runs((s) => s.screen)}; api: ${runs((s) => s.api)}; reset.sh ended ${at(finished)}; failure notice in tab A ${at(marks.noticeA)}; tab B back ${at(marks.returnB)}; banner 2 in tab A ${at(marks.bannerA)} (seconds from the start of reset.sh)`;
    fs.writeFileSync(timelineFile, `${line}\n`);
    await context.close();
  }
  if (failure) throw failure;
});
