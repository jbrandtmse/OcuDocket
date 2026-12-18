import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { repositoryRoot, runCi } from '../tools/common.mjs';
import { watchProblems } from './watch';
import { DESIGN_PATH, cssRgb as rgb, modeColors, parseFrontMatter } from '../tools/gen-tokens.mjs';

// The app frame on a served instance, in Chromium: the header with the as-of readout, the first view at 1024 by 768 with and without
// banner 2, the keyboard, an address that leads nowhere, and the status polling. Each test opens its own page and signs in itself;
// no password or token is printed. It reads OCD_SCREEN_URL (the printed address with its trailing slash), the account in
// OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, and optionally OCD_SCREEN_AS_OF_TEXT (the as-of text the instance was installed with;
// "Friday, December 11, 2026" when it is not set). One test (DW-696) checks that each banner is announced: the frame's region
// (`ocu-root > ocu-status`, the node that stood from the frame's first render) holds the banner's words as a hidden twin and the
// banner stands in no live region.
const address = process.env['OCD_SCREEN_URL'] ?? '';
const user = process.env['OCD_SCREEN_USER'] ?? '';
const password = process.env['OCD_SCREEN_PASSWORD'] ?? '';
const asOfText = process.env['OCD_SCREEN_AS_OF_TEXT'] ?? 'Friday, December 11, 2026';
const SESSION_KEY = 'ocudocket.session';

const root = repositoryRoot(process.cwd());
// The catalogs' texts from the catalog classes (ci/catalogs.py dump): the install tier runs this file in a checkout where the generators
// have not run, so src/generated/ is not there.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;
const groups = parseFrontMatter(fs.readFileSync(path.join(root, DESIGN_PATH), 'utf8'));
const colors = modeColors(groups.colors);
const spacing = Object.fromEntries(groups.spacing as Array<[string, string]>);
const typography = Object.fromEntries(groups.typography as Array<[string, Record<string, string>]>);
const px = (token: string): number => Number.parseFloat(spacing[token]);

interface Watched {
  problems: string[];
  statusReads: number[];
  statusTexts: string[];
  /** Answers to sign-in.json: one for the sign-in screen, then one for the frame's demo flag. */
  signInFiles: number;
}

function requireEnvironment(): void {
  if (!address) throw new Error('OCD_SCREEN_URL is required: the address the install printed');
  if (!user || !password) throw new Error('OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required: the account to sign in with');
}

/** Listens to a page: page errors, console errors and warnings, security policy violations, and every status read with its time. */
async function watch(page: Page): Promise<Watched> {
  const seen: Watched = { problems: [], statusReads: [], statusTexts: [], signInFiles: 0 };
  await watchProblems(page, seen.problems, true);
  page.on('request', (request) => {
    if (new URL(request.url()).pathname.endsWith('/v1/status')) seen.statusReads.push(Date.now());
  });
  page.on('response', async (response) => {
    if (new URL(response.url()).pathname.endsWith('/sign-in.json')) seen.signInFiles += 1;
    if (new URL(response.url()).pathname.endsWith('/v1/status') && response.status() === 200) {
      const body = (await response.json().catch(() => null)) as { asOfText?: string } | null;
      if (typeof body?.asOfText === 'string') seen.statusTexts.push(body.asOfText);
    }
  });
  return seen;
}

/** Opens the address and signs in; the header's readout is the sign that the first status answer is in. */
async function openSignedIn(page: Page, hash = '#/', viewport = { width: 1024, height: 768 }): Promise<Watched> {
  requireEnvironment();
  await page.setViewportSize(viewport);
  const seen = await watch(page);
  await page.goto(`${address}${hash}`);
  await page.locator('ocu-sign-in form').waitFor();
  await page.locator('#ocu-sign-in-name').fill(user);
  await page.locator('#ocu-sign-in-password').fill(password);
  await page.locator('ocu-sign-in ocu-button-primary button').click();
  await page.locator('ocu-app-header .readout').waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return seen;
}

async function style(locator: Locator, ...properties: string[]): Promise<string[]> {
  return locator.evaluate((element, names) => {
    const computed = getComputedStyle(element);
    return names.map((name) => computed.getPropertyValue(name));
  }, properties);
}

const box = (locator: Locator): Promise<{ left: number; top: number; right: number; bottom: number; width: number; height: number }> =>
  locator.evaluate((element) => {
    const rect = element.getBoundingClientRect();
    return { left: rect.left, top: rect.top, right: rect.right, bottom: rect.bottom, width: rect.width, height: rect.height };
  });

/** Plants a last reset number in the tab's storage before the page loads, as a tab that saw the screen before a reset holds it. */
async function plantResetNumber(page: Page, resetNumber: number): Promise<void> {
  await page.addInitScript(
    ({ key, number }) => {
      if (sessionStorage.getItem(key) === null) sessionStorage.setItem(key, JSON.stringify({ resetNumber: number }));
    },
    { key: SESSION_KEY, number: resetNumber },
  );
}

test('the header shows the instance\'s as-of text under "Data as of", from the status envelope (as-of)', async ({ page }) => {
  const seen = await openSignedIn(page);
  await expect(page.locator('ocu-app-header .readout .label')).toHaveText('Data as of');
  await expect(page.locator('ocu-app-header .readout .type-body-strong')).toHaveText(asOfText);
  expect(await page.locator('ocu-app-header .readout').evaluate((element) => (element as HTMLElement).innerText.replace(/\s+/g, ' ').trim())).toBe(`Data as of ${asOfText}`);
  await expect.poll(() => seen.statusTexts.length).toBeGreaterThan(0);
  expect(seen.statusTexts.every((text) => text === asOfText), 'every status answer carries the text the header shows').toBe(true);
  expect(seen.problems).toEqual([]);
});

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`header at 1024 in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('the header is one sticky row with a line below and no shadow, the home link and readout left, Sign out last, and no demo line on a local install', async ({ page }) => {
      const seen = await openSignedIn(page);
      const host = page.locator('ocu-app-header');
      expect(await style(host, 'position', 'top', 'background-color', 'border-bottom-width', 'border-bottom-style', 'border-bottom-color', 'box-shadow')).toEqual([
        'sticky',
        '0px',
        color('header'),
        '1px',
        'solid',
        color('line'),
        'none',
      ]);
      const header = await box(host);
      expect(header.height).toBeGreaterThanOrEqual(px('header-height'));
      const home = await box(page.locator('ocu-app-header a.home'));
      const readout = await box(page.locator('ocu-app-header .readout'));
      const signOutButton = page.locator('ocu-app-header button.link-standalone');
      const signOut = await box(signOutButton);
      const middle = (part: { top: number; bottom: number }): number => (part.top + part.bottom) / 2;
      expect(Math.abs(middle(readout) - middle(home)), 'one row').toBeLessThan(2);
      expect(Math.abs(middle(signOut) - middle(home)), 'one row').toBeLessThan(2);
      expect(home.right).toBeLessThan(readout.left);
      expect(readout.right).toBeLessThan(signOut.left);
      expect(signOut.right).toBeLessThanOrEqual(1024 - px('gutter') + 1);
      expect(signOut.height).toBeGreaterThanOrEqual(px('touch-min'));
      await expect(signOutButton).toHaveText(strings['shell.sign-out.link']);
      expect(await style(signOutButton, 'font-weight', 'color')).toEqual([typography['body-strong']['fontWeight'], color('action-ink')]);
      expect(await style(page.locator('ocu-app-header .readout .label'), 'color', 'font-size')).toEqual([color('ink-muted'), typography['label']['fontSize']]);
      await expect(page.locator('ocu-app-header a.home')).toHaveAttribute('aria-label', strings['shell.header.home']);
      await expect.poll(() => seen.signInFiles, { message: 'the frame has read sign-in.json for its demo flag' }).toBeGreaterThanOrEqual(2);
      await expect(page.locator('ocu-demo-reset-info')).toHaveCount(0);
      // One divider between the home link and the readout; the guide's switch, on an install with a guide step, brings its own.
      await expect(page.locator('ocu-app-header .group.start .divider')).toHaveCount(1);
      const switches = await page.locator('ocu-app-header .group.end ocu-guide-switch').count();
      await expect(page.locator('ocu-app-header .group.end .divider')).toHaveCount(switches);
      expect(seen.problems).toEqual([]);
    });
  });
}

for (const [name, planted] of [
  ['with no banner', null],
  ['with banner 2, as a tab that saw the screen before a reset holds it', 999999],
] as const) {
  test(`first view at 1024 by 768 ${name}: the header's date lies inside the window without scrolling`, async ({ page }) => {
    requireEnvironment();
    if (planted !== null) await plantResetNumber(page, planted);
    const seen = await openSignedIn(page);
    const banner = page.locator('ocu-banner');
    if (planted === null) {
      await expect(banner).toHaveCount(0);
    } else {
      await expect(banner).toHaveCount(1);
      await expect(banner).toContainText(strings['shell.banner.fresh']);
      await expect(banner.locator('button')).toHaveCount(0);
      expect((await box(banner)).height, 'the banner is one line').toBeLessThanOrEqual(px('row-height') + px('row-height') / 2);
    }
    const value = await box(page.locator('ocu-app-header .readout .type-body-strong'));
    expect(value.top).toBeGreaterThanOrEqual(0);
    expect(value.bottom).toBeLessThanOrEqual(768);
    expect(value.left).toBeGreaterThanOrEqual(0);
    expect(value.right).toBeLessThanOrEqual(1024);
    expect(await page.evaluate(() => window.scrollY)).toBe(0);
    expect(seen.problems).toEqual([]);
  });
}

test('a different last reset number shows banner 2 once, and a reload shows none', async ({ page }) => {
  requireEnvironment();
  await plantResetNumber(page, 999999);
  const seen = await openSignedIn(page);
  await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.fresh']);
  await page.reload();
  await page.locator('ocu-app-header .readout').waitFor();
  await expect(page.locator('ocu-banner')).toHaveCount(0);
  expect(seen.problems).toEqual([]);
});

test('Tab from the top stops at the skip link first, which moves the focus to the main column; then the header controls follow, in reading order', async ({ page }) => {
  const seen = await openSignedIn(page);
  await page.reload();
  await page.locator('ocu-app-header .readout').waitFor();
  expect(await page.evaluate(() => [document.documentElement.lang, document.querySelectorAll('header').length, document.querySelectorAll('main#ocu-main').length])).toEqual(['en', 1, 1]);
  const hash = await page.evaluate(() => location.hash);
  await page.keyboard.press('Tab');
  const skip = page.locator('a.skip');
  await expect(skip).toBeFocused();
  await expect(skip).toHaveText(strings['shell.frame.skip']);
  const shown = await box(skip);
  const header = await box(page.locator('ocu-app-header'));
  expect(shown.width).toBeGreaterThan(0);
  expect(shown.top).toBeGreaterThanOrEqual(header.top);
  expect(shown.bottom).toBeLessThanOrEqual(header.bottom + 1);
  await page.keyboard.press('Tab');
  await expect(page.locator('ocu-app-header a.home')).toBeFocused();
  // On an install with a guide step, the guide's switch stands between the home link and Sign out.
  const guideSwitch = page.locator('ocu-app-header ocu-guide-switch button');
  if ((await guideSwitch.count()) > 0) {
    await page.keyboard.press('Tab');
    await expect(guideSwitch).toBeFocused();
  }
  await page.keyboard.press('Tab');
  await expect(page.locator('ocu-app-header button.link-standalone')).toBeFocused();
  await page.locator('a.skip').focus();
  await page.keyboard.press('Enter');
  await expect(page.locator('main#ocu-main')).toBeFocused();
  expect(await page.evaluate(() => location.hash)).toBe(hash);
  expect(seen.problems).toEqual([]);
});

test('an address that leads nowhere opens the home view with banner 3, from a link and from a fresh load, with no console error (DW-41)', async ({ page }) => {
  const seen = await openSignedIn(page);
  await page.evaluate(() => {
    location.hash = '#/nowhere';
  });
  const banner = page.locator('ocu-banner');
  await expect(banner).toContainText(strings['shell.banner.not-available']);
  await expect(page.locator('ocu-root ocu-home')).toHaveCount(1);
  await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/');
  await banner.locator('button').click();
  await expect(banner).toHaveCount(0);

  await page.goto('about:blank');
  await page.goto(`${address}#/nowhere`);
  await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.not-available']);
  await expect(page.locator('ocu-root ocu-home')).toHaveCount(1);
  await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/');
  expect(seen.problems).toEqual([]);
});

test('each banner is announced by the frame region that stood before it, and the banner stands in no live region (DW-696)', async ({ page }) => {
  requireEnvironment();
  const status = { raise: 0, stopped: false };
  await page.route('**/v1/status', async (route) => {
    const response = await route.fetch();
    if (response.status() !== 200) return route.fulfill({ response });
    const body = (await response.json()) as { data: { resetNumber?: number; changesStopped?: boolean } };
    if (typeof body.data.resetNumber === 'number') body.data.resetNumber += status.raise;
    if (status.stopped) body.data.changesStopped = true;
    return route.fulfill({ response, json: body });
  });
  const seen = await openSignedIn(page);
  const region = page.locator('ocu-root > ocu-status');
  const handle = await region.elementHandle();
  if (handle === null) throw new Error('no frame region');
  expect(await handle.evaluate((element) => [element.getAttribute('role'), element.getAttribute('aria-live'), (element.textContent ?? '').trim()])).toEqual(['status', 'polite', '']);
  const banner = page.locator('ocu-banner');
  const wordsOf = (): Promise<string> => handle.evaluate((element) => (element.textContent ?? '').replace(/\s+/g, ' ').trim());
  /** The banner's visible text without its Close button, whitespace normalized. */
  const shownOf = (): Promise<string> =>
    banner.evaluate((element) => {
      const copy = element.cloneNode(true) as Element;
      copy.querySelectorAll('button, ocu-icon').forEach((part) => part.remove());
      return (copy.textContent ?? '').replace(/\s+/g, ' ').trim();
    });
  const expectSpoken = async (sentence: string): Promise<void> => {
    await expect(banner).toContainText(sentence, { timeout: 15_000 });
    await expect.poll(wordsOf).toBe(await shownOf());
    expect(await wordsOf()).toContain(sentence);
    expect((await box(region.locator('.spoken'))).width).toBeLessThanOrEqual(2);
    expect(await handle.evaluate((element) => [element.isConnected, element.getAttribute('role')])).toEqual([true, 'status']);
    expect(await banner.evaluate((element) => element.closest('[role="status"], [aria-live]') === null)).toBe(true);
    expect(await page.evaluate((text) => Array.from(document.querySelectorAll('[role="status"], [aria-live]')).filter((live) => (live.textContent ?? '').includes(text)).length, sentence)).toBe(1);
  };
  // Banner 3: an address that leads nowhere, then Close.
  await page.evaluate(() => {
    location.hash = '#/nowhere';
  });
  await expectSpoken(strings['shell.banner.not-available']);
  await banner.locator('button').click();
  await expect(banner).toHaveCount(0);
  await expect.poll(wordsOf).toBe('');
  // Banner 2: the status carries a different reset number.
  status.raise = 1;
  await expectSpoken(strings['shell.banner.fresh']);
  // Banner 1: the status says changes stopped; it takes banner 2's place.
  status.stopped = true;
  await expectSpoken(strings['shell.banner.stopped']);
  expect(await wordsOf()).toContain(strings['shell.banner.stopped-lead']);
  expect(await handle.evaluate((element) => element.isConnected)).toBe(true);
  expect(seen.problems).toEqual([]);
});

test('the status is read at least every 5 s, and a planted different reset number shows banner 2 (integration of the header and the banner with the frame)', async ({ page }) => {
  requireEnvironment();
  await plantResetNumber(page, 999999);
  const seen = await openSignedIn(page);
  await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.fresh']);
  await expect(page.locator('ocu-app-header .readout .type-body-strong')).toHaveText(asOfText);
  const first = seen.statusReads.length;
  await page.waitForTimeout(12000);
  const reads = seen.statusReads.slice(Math.max(0, first - 1));
  expect(reads.length, 'status reads in 12 s').toBeGreaterThanOrEqual(3);
  const gaps = reads.slice(1).map((at, index) => at - reads[index]);
  expect(Math.max(...gaps)).toBeLessThanOrEqual(5500);
  expect(seen.problems).toEqual([]);
});
