import fs from 'node:fs';
import path from 'node:path';

import { expect, test } from '@playwright/test';

// The proxy's pages in Chromium, against the stand-in instance of demo/tests/proxy.test.sh. For the short form, the long form, the
// dashboards-busy page and the gate page, in light and in dark, it checks the status and headers, the address, the colors, the mark,
// the column, the heading and the sentences, and that nothing is requested from another origin. Then it checks the return: a page
// open at an address with a hash and a planted session, the instance stops answering, and when it answers again the page loads the
// same address by itself and the tab's storage is as it was. It reads OCD_DEMO_PROXY_URL (the proxy's https address),
// DEMO_GATE_PASSWORD, OCD_DEMO_STATE_DIR (the folder the proxy mounts as its marker folder), OCD_DEMO_STUB_DIR (the stand-in's folder:
// a file named down there makes it answer 503 to everything) and OCD_DEMO_MINUTES (the DEMO_INSTALL_MINUTES the proxy holds).
const origin = (process.env.OCD_DEMO_PROXY_URL ?? '').replace(/\/$/, '');
const password = process.env.DEMO_GATE_PASSWORD ?? '';
const stateDir = process.env.OCD_DEMO_STATE_DIR ?? '';
const stubDir = process.env.OCD_DEMO_STUB_DIR ?? '';
const minutes = process.env.OCD_DEMO_MINUTES ?? '';
const marker = path.join(stateDir, 'daily-install');
const down = path.join(stubDir, 'down');
const SESSION_KEY = 'ocudocket.session';

test.setTimeout(120_000);
test.beforeAll(() => {
  if (!origin || !password || !stateDir || !stubDir || !minutes) {
    throw new Error('OCD_DEMO_PROXY_URL, DEMO_GATE_PASSWORD, OCD_DEMO_STATE_DIR, OCD_DEMO_STUB_DIR and OCD_DEMO_MINUTES are required');
  }
  fs.rmSync(marker, { force: true });
  fs.rmSync(down, { force: true });
});
test.afterAll(() => {
  fs.rmSync(marker, { force: true });
  fs.rmSync(down, { force: true });
});

// A file created or removed on the host shows in the proxy's or the stand-in's mounted folder a moment later. This waits until the
// address answers with the given X-OcuDocket-Proxy value ('' for none) before the test acts on it.
const settle = (context, route, form) =>
  expect
    .poll(async () => (await context.request.get(`${origin}${route}`, { maxRedirects: 0, failOnStatusCode: false })).headers()['x-ocudocket-proxy'] ?? '', {
      timeout: 10_000,
      message: `${route} answers with X-OcuDocket-Proxy '${form}'`,
    })
    .toBe(form);

const modes = {
  light: { canvas: 'rgb(243, 246, 249)', mark: 'OcuDocket-Mark-light.png' },
  dark: { canvas: 'rgb(13, 32, 51)', mark: 'OcuDocket-Mark-dark.png' },
};

// Each state: how the stand-in or the marker is put into it, the address asked for, and what the proxy answers.
const states = [
  { name: 'the short form', form: 'fresh', status: 503, cache: 'no-store', path: '/ocudocket/zz-look#/view', gated: true, on: () => fs.writeFileSync(down, ''), off: () => fs.rmSync(down, { force: true }) },
  { name: 'the long form', form: 'install', status: 503, cache: 'no-store', path: '/ocudocket/zz-look#/view', gated: true, on: () => fs.writeFileSync(marker, ''), off: () => fs.rmSync(marker, { force: true }) },
  { name: 'the dashboards-busy page', form: 'busy', status: 503, cache: 'no-store', path: '/csp/sc/_DeepSee.UserPortal.Home.zen?zz=busy', gated: true, on: () => {}, off: () => {} },
  { name: 'the gate page', form: 'gate', status: 200, cache: 'no-cache', path: '/ocudocket/zz-look', gated: false, on: () => {}, off: () => {} },
];

for (const [scheme, expected] of Object.entries(modes)) {
  for (const state of states) {
    test(`${state.name} in ${scheme} mode`, async ({ browser }) => {
      const context = await browser.newContext({ ignoreHTTPSErrors: true, colorScheme: scheme, viewport: { width: 1280, height: 800 } });
      const problems = [];
      const requests = [];
      try {
        if (state.gated) {
          const opened = await context.request.post(`${origin}/_demo/gate`, { headers: { 'X-OcuDocket-Gate': password }, ignoreHTTPSErrors: true });
          expect(opened.status()).toBe(204);
        }
        state.on();
        await settle(context, state.path.split('#')[0], state.form);
        const page = await context.newPage();
        page.on('request', (request) => requests.push(request.url()));
        page.on('pageerror', (error) => problems.push({ text: error.message, url: '' }));
        page.on('console', (message) => {
          if (message.type() === 'error') problems.push({ text: message.text(), url: message.location().url });
        });
        const answer = await page.goto(`${origin}${state.path}`, { waitUntil: 'networkidle' });
        expect(answer.status()).toBe(state.status);
        const headers = answer.headers();
        expect(headers['x-ocudocket-proxy']).toBe(state.form);
        expect(headers['cache-control']).toBe(state.cache);
        expect(new URL(page.url()).pathname + new URL(page.url()).search + new URL(page.url()).hash).toBe(state.path);

        await page.evaluate(() => document.fonts.ready);
        const look = await page.evaluate(() => {
          const panel = document.querySelector('.panel').getBoundingClientRect();
          const heading = document.querySelector('h1');
          const style = getComputedStyle(heading);
          const text = [...document.querySelectorAll('main p')].map((p) => p.textContent.trim()).join(' ');
          return {
            background: getComputedStyle(document.body).backgroundColor,
            mark: document.querySelector('.mark').currentSrc,
            panelWidth: panel.width,
            panelCenter: panel.left + panel.width / 2,
            viewport: document.documentElement.clientWidth,
            headings: document.querySelectorAll('h1').length,
            headingFont: style.fontFamily,
            headingWeight: style.fontWeight,
            sentences: text.split(/(?<=[.?!])\s+/).filter(Boolean).length,
            paragraphs: document.querySelectorAll('main p').length,
            loadedFaces: [...document.fonts].filter((f) => f.status === 'loaded').map((f) => `${f.family}:${f.weight}`),
          };
        });
        expect(look.background).toBe(expected.canvas);
        expect(look.mark.endsWith(`/_demo/${expected.mark}`)).toBe(true);
        expect(look.panelWidth).toBeLessThanOrEqual(440);
        expect(look.panelWidth).toBeGreaterThan(300);
        expect(Math.abs(look.panelCenter - look.viewport / 2)).toBeLessThan(2);
        expect(look.headings).toBe(1);
        expect(look.headingFont.startsWith('Montserrat')).toBe(true);
        expect(look.headingWeight).toBe('700');
        expect(look.loadedFaces.some((face) => face.startsWith('Montserrat') && face.endsWith('700'))).toBe(true);
        expect(look.paragraphs).toBe(1);
        expect(look.sentences).toBeGreaterThanOrEqual(1);
        expect(look.sentences).toBeLessThanOrEqual(2);
        if (state.form === 'install') {
          const shown = await page.locator('main p').textContent();
          expect(shown).toContain(minutes);
          expect(shown).not.toContain('{{');
        }
        expect(requests.filter((url) => !url.startsWith(`${origin}/`)), 'every request is to the proxy itself').toEqual([]);
        // The page's own 503 is logged by the browser as a failed load of its address; nothing else may be logged.
        const own = `${origin}${state.path.split('#')[0]}`;
        const unexpected = problems.filter((problem) => !/favicon/.test(problem.url) && !(/status of 503/.test(problem.text) && problem.url.split('#')[0] === own));
        expect(unexpected).toEqual([]);
      } finally {
        state.off();
        await context.close();
      }
    });
  }
}

for (const [name, form, on, off] of [
  ['the short form', 'fresh', () => fs.writeFileSync(down, ''), () => fs.rmSync(down, { force: true })],
  ['the long form', 'install', () => fs.writeFileSync(marker, ''), () => fs.rmSync(marker, { force: true })],
]) {
  test(`${name} returns to the asked-for address by itself, with the tab's storage untouched`, async ({ browser }) => {
    const context = await browser.newContext({ ignoreHTTPSErrors: true });
    const asked = '/ocudocket/zz-view#/decisions';
    const planted = JSON.stringify({ access: 'a.b.c', refresh: 'd.e.f', resetNumber: 4 });
    try {
      const opened = await context.request.post(`${origin}/_demo/gate`, { headers: { 'X-OcuDocket-Gate': password }, ignoreHTTPSErrors: true });
      expect(opened.status()).toBe(204);
      const page = await context.newPage();
      const polls = [];
      page.on('request', (request) => {
        if (request.url().startsWith(`${origin}/ocudocket/zz-view`)) polls.push(request.method());
      });
      await settle(context, '/ocudocket/zz-view', '');
      await page.goto(`${origin}${asked}`);
      expect(await page.locator('main[data-form]').count(), 'the instance answers: no page of the proxy').toBe(0);
      await page.evaluate(([key, value]) => sessionStorage.setItem(key, value), [SESSION_KEY, planted]);

      on();
      await settle(context, '/ocudocket/zz-view', form);
      await page.reload();
      await expect(page.locator(`main[data-form="${form}"]`)).toBeVisible();
      expect(new URL(page.url()).pathname + new URL(page.url()).hash).toBe(asked);
      expect(await page.evaluate((key) => sessionStorage.getItem(key), SESSION_KEY)).toBe(planted);
      if (form === 'install') expect(await page.locator('main p').textContent()).toContain(minutes);
      // The page tries again by itself while the state lasts, and stays.
      const before = polls.length;
      await page.waitForTimeout(7000);
      expect(polls.length, 'the page asks again by itself').toBeGreaterThan(before);
      await expect(page.locator(`main[data-form="${form}"]`)).toBeVisible();

      off();
      await page.waitForFunction(() => !document.querySelector('main[data-form]'), null, { timeout: 30_000, polling: 250 });
      expect(new URL(page.url()).pathname + new URL(page.url()).hash).toBe(asked);
      expect(await page.locator('body').textContent()).toContain('/ocudocket/zz-view');
      expect(await page.evaluate((key) => sessionStorage.getItem(key), SESSION_KEY)).toBe(planted);
    } finally {
      off();
      await context.close();
    }
  });
}

test('a failed poll keeps the page polling, and a page that becomes the other form loads again', async ({ browser }) => {
  const context = await browser.newContext({ ignoreHTTPSErrors: true });
  const asked = '/ocudocket/zz-view#/decisions';
  try {
    const opened = await context.request.post(`${origin}/_demo/gate`, { headers: { 'X-OcuDocket-Gate': password }, ignoreHTTPSErrors: true });
    expect(opened.status()).toBe(204);
    const page = await context.newPage();
    let polls = 0;
    let aborted = 0;
    await page.route(`${origin}/ocudocket/zz-view`, async (route) => {
      if (route.request().resourceType() === 'fetch') {
        polls += 1;
        if (aborted < 1) {
          aborted += 1;
          await route.abort();
          return;
        }
      }
      await route.continue();
    });
    fs.writeFileSync(down, '');
    await settle(context, '/ocudocket/zz-view', 'fresh');
    await page.goto(`${origin}${asked}`);
    await expect(page.locator('main[data-form="fresh"]')).toBeVisible();
    await expect.poll(() => aborted, { timeout: 15_000 }).toBe(1);
    const afterFailure = polls;
    await expect.poll(() => polls, { timeout: 15_000, message: 'the page asks again after a poll that failed' }).toBeGreaterThan(afterFailure);
    await expect(page.locator('main[data-form="fresh"]')).toBeVisible();

    fs.writeFileSync(marker, '');
    await expect(page.locator('main[data-form="install"]')).toBeVisible({ timeout: 30_000 });
    expect(new URL(page.url()).pathname + new URL(page.url()).hash).toBe(asked);
  } finally {
    fs.rmSync(down, { force: true });
    fs.rmSync(marker, { force: true });
    await context.close();
  }
});
