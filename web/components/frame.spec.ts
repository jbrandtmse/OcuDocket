import fs from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { AS_OF_TEXT, Box, Instance, box, designTokens, newInstance, style, stubInstance, watchProblems } from './stub';

// The app frame in Chromium, in light and in dark, on the frame harness of the gallery build (dist-gallery/, address `?frame`): the
// real root component on a test area, with the API stubbed through page.route. It checks the frame's order and look, the header at
// 1024 and wrapped, the header's position and its groups' wrapping on either side of 600 px wide (static with groups that wrap
// below, sticky at top 0 with groups that do not from 600), the narrow line, the keyboard, a view and the way back from it, a
// reload, a state version that moves, and an address that leads nowhere. Colors and sizes come from the DESIGN.md front matter
// through the tokens generator. A page error, a console error or a refused response fails the test.
const { colors, typography, px } = designTokens();

let server: { url: string; close: () => Promise<void> };

test.beforeAll(async () => {
  const folder = path.resolve('dist-gallery');
  if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `npm run gallery`, which builds it first');
  server = await serveDist(folder);
});

test.afterAll(async () => {
  await server?.close();
});

interface Opened {
  problems: string[];
  instance: Instance;
}

async function open(page: Page, hash = '#/', overrides: Partial<Instance> = {}): Promise<Opened> {
  const instance = newInstance({ features: ['harness'], ...overrides });
  const seen: Opened = { problems: watchProblems(page), instance };
  await stubInstance(page, instance);
  await page.goto(`${server.url}?frame${hash}`);
  await page.locator('ocu-app-header .readout').waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return seen;
}

async function ready(page: Page): Promise<void> {
  await page.locator('[data-probe="tall-slot"]').waitFor();
}

const scrollY = (page: Page): Promise<number> => page.evaluate(() => window.scrollY);

/** Lets the shell finish placing a page that has just opened: it scrolls once the view has rendered, a frame or two later. */
async function placed(page: Page): Promise<void> {
  await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
  await page.evaluate(() => new Promise<void>((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve()))));
}

async function scrollTo(page: Page, y: number): Promise<number> {
  await placed(page);
  await page.evaluate((to) => window.scrollTo(0, to), y);
  await expect.poll(() => scrollY(page)).toBe(y);
  return y;
}

/** What has the focus: its probe name, else its accessible label, else its text; `body` when nothing has. */
const activeProbe = (page: Page): Promise<string> =>
  page.evaluate(() => {
    const element = document.activeElement as HTMLElement | null;
    if (element === null || element === document.body) return 'body';
    return element.dataset['probe'] ?? element.getAttribute('aria-label') ?? (element.textContent ?? '').trim();
  });

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 } });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('the frame holds its order, its landmarks and its look, and the header stays at the top while the page scrolls', async ({ page }) => {
      const seen = await open(page, '#/nowhere');
      await ready(page);
      const order = await page.evaluate(() => {
        const tops = ['a.skip', 'ocu-app-header', 'ocu-banner', 'section.guide', 'main#ocu-main'].map((selector) => {
          const element = document.querySelector(selector);
          return element === null ? null : element.getBoundingClientRect().top + window.scrollY;
        });
        const sequence = ['a.skip', 'ocu-app-header', 'ocu-banner', 'section.guide', 'main#ocu-main'].map((selector) => document.querySelector(selector));
        const following = sequence.slice(1).map((node, index) => ((sequence[index] as Element).compareDocumentPosition(node as Element) & Node.DOCUMENT_POSITION_FOLLOWING) !== 0);
        return { tops, following, lang: document.documentElement.lang };
      });
      expect(order.tops.every((top) => top !== null)).toBe(true);
      expect(order.following).toEqual([true, true, true, true]);
      expect(order.lang).toBe('en');
      await expect(page.locator('header')).toHaveCount(1);
      await expect(page.locator('section.guide')).toHaveAttribute('aria-label', strings['shell.frame.guide']);
      await expect(page.locator('main')).toHaveAttribute('id', 'ocu-main');
      const [position, top, background, borderWidth, borderStyle, borderColor, shadow] = await style(
        page.locator('ocu-app-header'),
        'position',
        'top',
        'background-color',
        'border-bottom-width',
        'border-bottom-style',
        'border-bottom-color',
        'box-shadow',
      );
      expect([position, top, background, borderWidth, borderStyle, borderColor, shadow]).toEqual(['sticky', '0px', color('header'), '1px', 'solid', color('line'), 'none']);
      const [bannerBorder, bannerBackground] = await style(page.locator('ocu-banner'), 'border-bottom-color', 'background-color');
      expect([bannerBorder, bannerBackground]).toEqual([color('line'), color('neutral-soft')]);
      const main = page.locator('main#ocu-main');
      expect(await style(main, 'padding-top', 'padding-bottom')).toEqual([`${px('24')}px`, `${px('32')}px`]);
      const strip = await box(page.locator('section.guide'));
      expect(Math.round(strip.height)).toBeGreaterThan(0);
      for (const y of [300, 900]) {
        await scrollTo(page, y);
        expect((await box(page.locator('ocu-app-header'))).top, `the header at scroll ${y}`).toBe(0);
      }
      expect(seen.problems).toEqual([]);
    });

    test('above 1024 the header content and the main column are at most content-max wide and centered, and the header background runs the full width', async ({ page }) => {
      await page.setViewportSize({ width: 1400, height: 768 });
      const seen = await open(page);
      await ready(page);
      const width = await page.evaluate(() => document.documentElement.clientWidth);
      const host = await box(page.locator('ocu-app-header'));
      const bar = await box(page.locator('ocu-app-header header'));
      const column = await box(page.locator('main#ocu-main'));
      expect(host.width).toBeCloseTo(width, 0);
      for (const part of [bar, column]) {
        expect(part.width).toBeCloseTo(px('content-max'), 0);
        expect(part.left).toBeCloseTo((width - px('content-max')) / 2, 0);
      }
      expect(seen.problems).toEqual([]);
    });

    test('the header at 1024 is one row at least header-height high, with the home link and readout left and the switch and Sign out right', async ({ page }) => {
      const seen = await open(page);
      await ready(page);
      const header = await box(page.locator('ocu-app-header'));
      expect(header.height).toBeGreaterThanOrEqual(px('header-height'));
      const home = await box(page.locator('ocu-app-header a.home'));
      const readout = await box(page.locator('ocu-app-header .readout'));
      const guideSwitch = await box(page.locator('[data-probe="guide-switch"]'));
      const signOutButton = page.locator('ocu-app-header button.link-standalone');
      const signOut = await box(signOutButton);
      const middle = (part: Box): number => (part.top + part.bottom) / 2;
      for (const part of [readout, guideSwitch, signOut]) expect(Math.abs(middle(part) - middle(home)), 'one row').toBeLessThan(2);
      expect(home.left).toBeLessThan(readout.left);
      expect(guideSwitch.right).toBeLessThan(signOut.left);
      expect(readout.right).toBeLessThan(guideSwitch.left);
      expect(signOut.right).toBeLessThanOrEqual(1024 - px('gutter') + 1);
      expect(signOut.height).toBeGreaterThanOrEqual(px('touch-min'));
      const dividers = await page.locator('ocu-app-header .divider').evaluateAll((elements) =>
        elements.map((element) => {
          const rect = element.getBoundingClientRect();
          return [rect.width, rect.height, getComputedStyle(element).backgroundColor];
        }),
      );
      expect(dividers).toEqual([
        [px('hairline'), px('36'), color('line')],
        [px('hairline'), px('36'), color('line')],
      ]);
      const [label, value] = [page.locator('ocu-app-header .readout .label'), page.locator('ocu-app-header .readout .type-body-strong')];
      await expect(label).toHaveText('Data as of');
      await expect(value).toHaveText(AS_OF_TEXT);
      expect(await style(label, 'color', 'font-size', 'font-weight', 'line-height')).toEqual([color('ink-muted'), typography['label']['fontSize'], typography['label']['fontWeight'], typography['label']['lineHeight']]);
      expect(await style(value, 'color', 'font-size', 'font-weight', 'line-height')).toEqual([color('ink'), typography['body-strong']['fontSize'], typography['body-strong']['fontWeight'], typography['body-strong']['lineHeight']]);
      expect(await page.locator('ocu-app-header .readout').evaluate((element) => (element as HTMLElement).innerText.replace(/\s+/g, ' ').trim())).toBe(`Data as of ${AS_OF_TEXT}`);
      await expect(page.locator('ocu-app-header a.home')).toHaveAttribute('aria-label', strings['shell.header.home']);
      expect(await style(signOutButton, 'font-weight', 'color')).toEqual([typography['body-strong']['fontWeight'], color('action-ink')]);
      await expect(page.locator('ocu-demo-reset-info')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    for (const [name, apply] of [
      ['600 wide', async (page: Page) => page.setViewportSize({ width: 600, height: 768 })],
      ['text at 200%', async (page: Page) => page.addStyleTag({ content: 'html { font-size: 200%; }' })],
    ] as const) {
      test(`the header wraps at ${name}: every part stays inside the window, nothing is cut or hidden, and spacing-12 stands under the last line`, async ({ page }) => {
        const seen = await open(page);
        await ready(page);
        const single = (await box(page.locator('ocu-app-header'))).height;
        await apply(page);
        await expect.poll(async () => (await box(page.locator('ocu-app-header'))).height).toBeGreaterThan(single);
        const width = await page.evaluate(() => document.documentElement.clientWidth);
        const underLastLine = async (): Promise<number> => {
          const header = await box(page.locator('ocu-app-header'));
          let lowest = 0;
          for (const selector of ['a.home', '.readout', '[data-probe="guide-switch"]', 'button.link-standalone']) lowest = Math.max(lowest, (await box(page.locator(`ocu-app-header ${selector}`))).bottom);
          return header.bottom - px('hairline') - lowest;
        };
        for (const selector of ['a.home', '.readout', '[data-probe="guide-switch"]', 'button.link-standalone']) {
          const part = await box(page.locator(`ocu-app-header ${selector}`));
          expect(part.left, selector).toBeGreaterThanOrEqual(0);
          expect(part.right, selector).toBeLessThanOrEqual(width + 0.5);
          expect(part.width, selector).toBeGreaterThan(0);
        }
        await expect.poll(underLastLine, { message: 'the space under the last line' }).toBeGreaterThanOrEqual(px('12') - 0.5);
        expect(await page.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth)).toBe(true);
        expect(seen.problems).toEqual([]);
      });
    }

    for (const [width, position, wrap] of [
      [320, 'static', 'wrap'],
      [375, 'static', 'wrap'],
      [599, 'static', 'wrap'],
      [600, 'sticky', 'nowrap'],
      [1023, 'sticky', 'nowrap'],
      [1024, 'sticky', 'nowrap'],
    ] as const) {
      test(`the header is ${position} at ${width} wide, its groups ${wrap}: below 600 it wraps and scrolls with the page, from 600 it stays at the top`, async ({ page }) => {
        await page.setViewportSize({ width, height: 700 });
        const seen = await open(page);
        await ready(page);
        const [actual, top] = await style(page.locator('ocu-app-header'), 'position', 'top');
        expect(actual).toBe(position);
        if (position === 'sticky') expect(top).toBe('0px');
        const groups = [...(await style(page.locator('ocu-app-header .group.start'), 'flex-wrap')), ...(await style(page.locator('ocu-app-header .group.end'), 'flex-wrap'))];
        expect(groups, 'flex-wrap of the start and end groups').toEqual([wrap, wrap]);
        expect(seen.problems).toEqual([]);
      });
    }

    test('under 1024 wide one muted body line above the slots says what the screen is made for, and at 1024 it is absent', async ({ page }) => {
      const seen = await open(page);
      await ready(page);
      const line = page.locator('ocu-home .narrow');
      await expect(line).toBeHidden();
      await page.setViewportSize({ width: 1023, height: 768 });
      await expect(line).toBeVisible();
      await expect(line).toHaveText(strings['shell.frame.narrow']);
      expect(await style(line, 'color', 'font-size', 'font-weight', 'line-height')).toEqual([color('ink-muted'), typography['body']['fontSize'], typography['body']['fontWeight'], typography['body']['lineHeight']]);
      expect((await box(line)).bottom).toBeLessThanOrEqual((await box(page.locator('[data-probe="tall-slot"]'))).top);
      await page.setViewportSize({ width: 1024, height: 768 });
      await expect(line).toBeHidden();
      expect(seen.problems).toEqual([]);
    });

    test('Tab from the top stops at the skip link, then the header controls, the banner Close, the guide strip and the main column, in reading order', async ({ page }) => {
      const seen = await open(page, '#/nowhere');
      await ready(page);
      const stops: string[] = [];
      for (let step = 0; step < 7; step += 1) {
        await page.keyboard.press('Tab');
        stops.push(await activeProbe(page));
      }
      expect(stops).toEqual([strings['shell.frame.skip'], strings['shell.header.home'], 'guide-switch', strings['shell.sign-out.link'], strings['shell.banner.close'], 'guide-strip-button', 'open-view']);
      expect(seen.problems).toEqual([]);
    });

    test('the skip link shows at the header\'s left end while it has the focus, and moves the focus to the main column with no hash change', async ({ page }) => {
      const seen = await open(page);
      await ready(page);
      const hash = await page.evaluate(() => location.hash);
      const skip = page.locator('a.skip');
      await expect(skip).toHaveText(strings['shell.frame.skip']);
      expect((await style(skip, 'clip-path'))[0], 'clipped away until it has the focus').not.toBe('none');
      await page.keyboard.press('Tab');
      await expect(skip).toBeFocused();
      const shown = await box(skip);
      const header = await box(page.locator('ocu-app-header'));
      expect((await style(skip, 'clip-path'))[0]).toBe('none');
      expect(shown.width).toBeGreaterThan(0);
      expect(shown.top).toBeGreaterThanOrEqual(header.top);
      expect(shown.bottom).toBeLessThanOrEqual(header.bottom + 1);
      expect(shown.left).toBeLessThan(header.left + header.width / 2);
      await page.keyboard.press('Enter');
      await expect(page.locator('main#ocu-main')).toBeFocused();
      expect(await page.evaluate(() => location.hash)).toBe(hash);
      expect(seen.problems).toEqual([]);
    });

    test('opening a view starts it at the top, with the way back first and the focus on its title, at its own address', async ({ page }) => {
      const seen = await open(page);
      await ready(page);
      const link = page.locator('[data-probe="open-view"]');
      await link.scrollIntoViewIfNeeded();
      await scrollTo(page, 600);
      await link.click();
      await page.locator('ocu-view').waitFor();
      await expect.poll(() => scrollY(page)).toBe(0);
      expect(await page.evaluate(() => location.hash)).toBe('#/harness-view');
      const view = page.locator('ocu-view');
      expect(await view.evaluate((element) => (element.firstElementChild as HTMLElement).tagName.toLowerCase())).toBe('ocu-back-link');
      await expect(view.locator('ocu-back-link a')).toHaveText(strings['shell.view.home']);
      await expect(view.locator('ocu-back-link a')).toHaveAttribute('href', '#/');
      const title = view.locator('h1');
      await expect(title).toHaveCount(1);
      await expect(title).toHaveClass(/type-display-lg/);
      expect(await style(title, 'font-size', 'font-weight', 'line-height')).toEqual([typography['display-lg']['fontSize'], typography['display-lg']['fontWeight'], typography['display-lg']['lineHeight']]);
      await expect(title).toBeFocused();
      await expect(title).toHaveAttribute('tabindex', '-1');
      expect(seen.problems).toEqual([]);
    });

    test('the back link and the browser\'s Back return to home at the reader\'s earlier position and move no focus; the home link returns to the top', async ({ page }) => {
      const seen = await open(page);
      await ready(page);
      await placed(page);
      const link = page.locator('[data-probe="open-view"]');
      await link.scrollIntoViewIfNeeded();
      const before = await scrollY(page);
      expect(before).toBeGreaterThan(100);
      await link.click();
      await page.locator('ocu-view').waitFor();
      await expect.poll(() => scrollY(page)).toBe(0);
      await page.locator('ocu-view ocu-back-link a').click();
      await page.locator('[data-probe="tall-slot"]').waitFor();
      await expect.poll(async () => Math.abs((await scrollY(page)) - before)).toBeLessThanOrEqual(1);
      expect(await activeProbe(page)).toBe('body');
      expect(await page.evaluate(() => location.hash)).toBe('#/');

      await link.click();
      await page.locator('ocu-view').waitFor();
      await expect.poll(() => scrollY(page)).toBe(0);
      await page.goBack();
      await page.locator('[data-probe="tall-slot"]').waitFor();
      await expect.poll(async () => Math.abs((await scrollY(page)) - before)).toBeLessThanOrEqual(1);
      expect(await activeProbe(page)).toBe('body');

      await link.click();
      await page.locator('ocu-view').waitFor();
      await scrollTo(page, 500);
      await page.locator('ocu-app-header a.home').click();
      await page.locator('[data-probe="tall-slot"]').waitFor();
      await expect.poll(() => scrollY(page)).toBe(0);
      expect(await page.evaluate(() => location.hash)).toBe('#/');
      expect(seen.problems).toEqual([]);
    });

    test('the home link from a scrolled home view scrolls to the top', async ({ page }) => {
      const seen = await open(page);
      await ready(page);
      await scrollTo(page, 700);
      await page.locator('ocu-app-header a.home').click();
      await expect.poll(() => scrollY(page)).toBe(0);
      expect(seen.problems).toEqual([]);
    });

    test('a reload on a scrolled view or home keeps the address, the sign-in and the position', async ({ page }) => {
      const seen = await open(page, '#/harness-view');
      await page.locator('ocu-view').waitFor();
      expect(await page.evaluate(() => history.scrollRestoration), 'the shell keeps the position itself').toBe('manual');
      const viewY = await scrollTo(page, 400);
      await page.reload();
      await page.locator('ocu-view').waitFor();
      expect(await page.evaluate(() => location.hash)).toBe('#/harness-view');
      await expect(page.locator('ocu-app-header .readout')).toBeVisible();
      await expect.poll(async () => Math.abs((await scrollY(page)) - viewY)).toBeLessThanOrEqual(1);

      await page.locator('ocu-view ocu-back-link a').click();
      await ready(page);
      const homeY = await scrollTo(page, 800);
      await page.reload();
      await ready(page);
      expect(await page.evaluate(() => location.hash)).toBe('#/');
      await expect.poll(async () => Math.abs((await scrollY(page)) - homeY)).toBeLessThanOrEqual(1);
      expect(seen.problems).toEqual([]);
    });

    test('a state version that moves loads the open view again in place: scroll, focus and open in-place content stay, and nothing else reloads', async ({ page }) => {
      const seen = await open(page, '#/harness-view');
      await page.locator('ocu-view').waitFor();
      await page.locator('[data-probe="view-button"]').focus();
      await page.locator('[data-probe="view-in-place"] button').click();
      await expect(page.locator('[data-probe="in-place-content"]')).toBeVisible();
      const y = await scrollTo(page, 300);
      await page.locator('[data-probe="view-button"]').focus();
      const loads = Number(await page.locator('[data-probe="view-loads"]').textContent());
      const inPlaceLoads = await page.locator('[data-probe="in-place-loads"]').textContent();
      const calls = seen.instance.statusCalls;
      seen.instance.stateVersion = '1-1';
      await expect(page.locator('[data-probe="view-loads"]')).toHaveText(String(loads + 1), { timeout: 8000 });
      expect(seen.instance.statusCalls).toBeGreaterThan(calls);
      expect(await scrollY(page)).toBe(y);
      expect(await activeProbe(page)).toBe('view-button');
      await expect(page.locator('[data-probe="in-place-content"]')).toBeVisible();
      await expect(page.locator('[data-probe="in-place-loads"]')).toHaveText(inPlaceLoads ?? '');
      await expect(page.locator('ocu-banner, ocu-failure-notice, ocu-result-notice')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('two status reads in a row with no answer show the failure notice above the main column, the view and the as-of text stay, and the next answer removes it', async ({ page }) => {
      const seen = await open(page);
      await ready(page);
      seen.instance.failing = true;
      const notice = page.locator('.notice ocu-failure-notice');
      await expect(notice).toBeVisible({ timeout: 8000 });
      expect(await notice.evaluate((element) => (element.compareDocumentPosition(document.querySelector('main#ocu-main') as Element) & Node.DOCUMENT_POSITION_FOLLOWING) !== 0)).toBe(true);
      await expect(page.locator('[data-probe="tall-slot"]')).toHaveCount(1);
      await expect(page.locator('ocu-app-header .readout .type-body-strong')).toHaveText(AS_OF_TEXT);
      seen.instance.failing = false;
      await expect(notice).toHaveCount(0, { timeout: 8000 });
      // A refused connection is the one console line Chromium writes for each failed read.
      expect(seen.problems.filter((problem) => !/^console error: Failed to load resource: net::ERR_CONNECTION_REFUSED$/.test(problem))).toEqual([]);
    });

    test('the status is read again at least every 5 s', async ({ page }) => {
      const seen = await open(page);
      await ready(page);
      const calls = seen.instance.statusCalls;
      await page.waitForTimeout(6500);
      expect(seen.instance.statusCalls - calls).toBeGreaterThanOrEqual(2);
      expect(seen.problems).toEqual([]);
    });

    test('an address that leads nowhere opens the home view with banner 3 and the address #/, with no console error', async ({ page }) => {
      const seen = await open(page, '#/nowhere');
      await ready(page);
      expect(await page.evaluate(() => location.hash)).toBe('#/');
      const banner = page.locator('ocu-banner');
      await expect(banner).toHaveCount(1);
      await expect(banner).toContainText(strings['shell.banner.not-available']);
      await expect(banner.locator('button')).toHaveText(strings['shell.banner.close']);
      expect(await style(banner, 'background-color')).toEqual([color('neutral-soft')]);
      expect(await activeProbe(page)).toBe('body');
      await banner.locator('button').click();
      await expect(banner).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('banner 3 goes at a navigation away from home', async ({ page }) => {
      const seen = await open(page, '#/nowhere');
      await ready(page);
      await expect(page.locator('ocu-banner')).toHaveCount(1);
      await page.locator('[data-probe="open-view"]').click();
      await page.locator('ocu-view').waitFor();
      await expect(page.locator('ocu-banner')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('a slot and a route whose feature the status does not list are absent: no element, and the address opens home with banner 3', async ({ page }) => {
      const seen = await open(page, '#/harness-view', { features: ['status'] });
      await page.locator('ocu-home').waitFor({ state: 'attached' });
      await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.not-available']);
      await placed(page);
      await expect(page.locator('ocu-frame-harness-tall')).toHaveCount(0);
      await expect(page.locator('ocu-home').locator('xpath=./*[not(contains(@class, "narrow"))]')).toHaveCount(0);
      expect(await page.evaluate(() => location.hash)).toBe('#/');
      expect(seen.problems).toEqual([]);
    });

    test('the warning banner has its lead word and no Close while changes are stopped, and goes in front of banner 3', async ({ page }) => {
      const seen = await open(page, '#/nowhere', { changesStopped: true, capturedAt: '2026-12-11T14:00:00Z' });
      await ready(page);
      const banner = page.locator('ocu-banner');
      await expect(banner).toHaveCount(1);
      await expect(banner).toHaveAttribute('data-tone', 'warning');
      await expect(banner.locator('.lead')).toHaveText(strings['shell.banner.stopped-lead']);
      await expect(banner.locator('button')).toHaveCount(0);
      expect(await style(banner, 'background-color')).toEqual([color('warning-soft')]);
      expect(seen.problems).toEqual([]);
    });

    test('the warning banner says a reset starts changes again when the instance has a saved copy', async ({ page }) => {
      const seen = await open(page, '#/', { changesStopped: true, capturedAt: '2026-12-11T14:00:00Z' });
      await ready(page);
      const banner = page.locator('ocu-banner');
      await expect(banner).toContainText(strings['shell.banner.stopped']);
      await expect(banner).not.toContainText(strings['shell.banner.stopped-no-reset']);
      expect(seen.problems).toEqual([]);
    });

    test('the warning banner says to install again on a clean instance, never that a reset starts changes again, when the instance has no saved copy', async ({ page }) => {
      const seen = await open(page, '#/', { changesStopped: true, capturedAt: null });
      await ready(page);
      const banner = page.locator('ocu-banner');
      await expect(banner.locator('.lead')).toHaveText(strings['shell.banner.stopped-lead']);
      await expect(banner).toContainText(strings['shell.banner.stopped-no-reset']);
      await expect(banner).not.toContainText(strings['shell.banner.stopped']);
      await expect(banner).not.toContainText('A reset starts changes again.');
      expect(seen.problems).toEqual([]);
    });

    test('the warning banner with no saved copy is as high as the one with a saved copy at 1024 wide: one line', async ({ page }) => {
      const withCopy = await open(page, '#/', { changesStopped: true, capturedAt: '2026-12-11T14:00:00Z' });
      await ready(page);
      const high = (await box(page.locator('ocu-banner'))).height;
      expect(withCopy.problems).toEqual([]);
      const other = await page.context().newPage();
      const without = await open(other, '#/', { changesStopped: true, capturedAt: null });
      await ready(other);
      await expect(other.locator('ocu-banner')).toContainText(strings['shell.banner.stopped-no-reset']);
      const low = (await box(other.locator('ocu-banner'))).height;
      expect(low, `the banner with no saved copy is ${low} px high, the one with a saved copy ${high} px`).toBeLessThanOrEqual(high);
      expect(without.problems).toEqual([]);
      await other.close();
    });

    test('nothing moves the focus at the first load', async ({ page }) => {
      const seen = await open(page);
      await ready(page);
      expect(await activeProbe(page)).toBe('body');
      expect(seen.problems).toEqual([]);
    });
  });
}
