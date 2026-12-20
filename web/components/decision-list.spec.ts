import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { decisionAnswers, decisionLists, readContract } from '../tools/contract-examples.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { Instance, box, contrastOf, designTokens, newInstance, noSideways, style, stubInstance, watchProblems, wordsOnTwoLines } from './stub';

// The decision count and the decision list in Chromium at 1024 by 768, in light and in dark, on the decisions harness of the gallery
// build (dist-gallery/, address `?decisions`): the real root component with the two slots and the guide, with test steps that make
// the strip 271 px high at step 1. The API is stubbed through page.route and answers the lists of web/tools/contract-examples.mjs, the
// contract's own examples and the spreads of them. It checks every visual state (the display-lg count, the colors of the clock, the
// bar and the pills with the gap before the title, a line two that wraps and is never cut), the contrast of every text, the 44 px of
// a row, Enter, Space and a click, and the first view in all eight cases of the acceptance criterion. Colors and sizes come from the
// DESIGN.md front matter; the measured first-view windows are DESIGN's. The catalog's words are read from the generated strings, and the
// API's texts are pinned as served. A page error or a console error fails the test.
const { colors, px } = designTokens();
const ZONE = 'America/New_York';
const lists = decisionLists(readContract('decisions'));
const answers = decisionAnswers(readContract('decisions'));
type ListName = keyof typeof lists;

let server: { url: string; close: () => Promise<void> };

test.beforeAll(async () => {
  const folder = path.resolve('dist-gallery');
  if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `npm run gallery`, which builds it first');
  server = await serveDist(folder);
});

test.afterAll(async () => {
  await server?.close();
});

/** The features the harness needs: the guide's steps are listed by theirs, and the lists by `decisions`. */
const FEATURES = ['status', 'decisions', 'kpis', 'lots/next-expiring', 'humidity'];
const NEXT_UID = 'stop-buying__all';
const NEXT_TITLE = 'Stop buying parts that are already covered';

interface Opened {
  problems: string[];
  instance: Instance;
  calls: { list: number };
}

interface Options {
  demo?: boolean;
  /** The uid the "Next step" marker names; the default names the first decision of the must-ship list. */
  next?: string | null;
  /** False for an install with no saved copy (an IPM install): the status serves no capture time. A saved copy is the default. */
  savedCopy?: boolean;
}

/** Opens the decisions harness with the API answering `served` for the list, and waits for the list to be drawn. */
async function open(page: Page, served: unknown, options: Options = {}): Promise<Opened> {
  const instance = newInstance({ features: FEATURES, capturedAt: options.savedCopy === false ? null : '2026-12-11T14:00:00Z' });
  const calls = { list: 0 };
  const seen: Opened = { problems: watchProblems(page), instance, calls };
  await stubInstance(page, instance);
  if (options.demo === true) {
    await page.route('**/ocudocket/sign-in.json', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify({ demo: true, name: 'Demo visitor', password: 'x' }) }));
  }
  await page.route('**/ocudocket/api/v1/decisions', (route) => {
    calls.list += 1;
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify(served) });
  });
  await page.route('**/ocudocket/api/v1/decisions/*', (route) => {
    const uid = decodeURIComponent(new URL(route.request().url()).pathname.split('/').pop() ?? '');
    const answer = uid === answers.settled.data.uid ? answers.settled : answers.open;
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify(answer) });
  });
  await page.goto(`${server.url}?decisions#/`);
  await page.locator('ocu-decision-count h1').waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  const next = options.next === undefined ? NEXT_UID : options.next;
  await page.evaluate((uid) => (window as unknown as { ocuNextStep: (uid: string | null) => void }).ocuNextStep(uid), next);
  await drawn(page);
  return seen;
}

/** Waits until the page has drawn what the last change did. */
const drawn = (page: Page): Promise<unknown> => page.evaluate(() => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))));

const rows = (page: Page): Locator => page.locator('ocu-decision-row .row');
const titles = (page: Page): Promise<string[]> => page.locator('ocu-decision-row .title .text').allInnerTexts();
const guideSwitch = (page: Page): Locator => page.locator('ocu-app-header ocu-guide-switch button');
const strip = (page: Page): Locator => page.locator('ocu-guide-strip');

/** The gap, in pixels, between the right edge of the pill before the title and the first letter of the title. */
const gapAfterPill = (row: Locator): Promise<number> =>
  row.locator('.title').evaluate((title) => {
    const pill = title.querySelector('ocu-status-pill:last-of-type') as HTMLElement;
    const text = title.querySelector('.text') as HTMLElement;
    const node = text.firstChild as Text;
    const range = document.createRange();
    range.setStart(node, 0);
    range.setEnd(node, 1);
    return range.getBoundingClientRect().left - pill.getBoundingClientRect().right;
  });

/**
 * Where the title's text sits on its lines, against the title's own box: the left edge of the title, the right edge of its
 * column, and the box of each line the text takes (the first line starts after the pill and its gap).
 */
const titleLines = (row: Locator): Promise<{ left: number; right: number; lines: { left: number; right: number }[] }> =>
  row.locator('.title').evaluate((title) => {
    const text = title.querySelector('.text') as HTMLElement;
    const range = document.createRange();
    range.selectNodeContents(text);
    const lines = Array.from(range.getClientRects()).map((rect) => ({ left: rect.left, right: rect.right }));
    const edges = title.getBoundingClientRect();
    return { left: edges.left, right: edges.right, lines };
  });

/** The row's own element, whose box holds the line under the row: DESIGN's 93 and 121 count it. */
const withLine = (row: Locator): Locator => row.locator('xpath=..');

const motion = (page: Page): Promise<void> => page.emulateMedia({ reducedMotion: 'reduce' });

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 }, timezoneId: ZONE, locale: 'en-US' });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('the must-ship list: the count in display-lg with its line on the baseline, Today with a muted clock and its line, This week in served order, the labels on every heading', async ({ page }) => {
      const seen = await open(page, lists.mustShip);
      const count = page.locator('ocu-decision-count h1');
      await expect(count).toHaveText('2 decisions');
      expect(await style(count, 'font-size', 'font-weight', 'line-height', 'color')).toEqual(['32px', '700', '40px', color('ink')]);
      const line = page.locator('ocu-decision-count p');
      await expect(line).toHaveText(strings['decision-list.count.line']);
      expect(await style(line, 'color', 'font-size')).toEqual([color('ink-muted'), '18px']);
      expect(await style(page.locator('ocu-decision-count .count'), 'align-items')).toEqual(['baseline']);
      const [countBox, lineBox] = [await box(count), await box(line)];
      expect(lineBox.left).toBeGreaterThan(countBox.right);
      expect(lineBox.top).toBeGreaterThanOrEqual(countBox.top);
      expect(lineBox.bottom).toBeLessThanOrEqual(countBox.bottom + 0.5);
      expect((await box(page.locator('ocu-decision-count .count'))).height).toBeCloseTo(40, 0);

      const names = page.locator('ocu-deadline-group h2');
      await expect(names).toHaveText(['Today', 'This week']);
      expect(await style(names.first(), 'font-size', 'font-weight')).toEqual(['18px', '600']);
      expect(await style(page.locator('ocu-deadline-group .heading ocu-icon'), 'color')).toEqual([color('ink-muted')]);
      await expect(page.locator('ocu-deadline-group ocu-icon.clock')).toHaveCount(1);
      const empty = page.locator('ocu-deadline-group ocu-empty-state');
      await expect(empty).toHaveText('Nothing is due today. 2 decisions are due this week.');
      expect(await style(empty.locator('p'), 'color')).toEqual([color('ink-muted')]);
      const headings = page.locator('ocu-deadline-group .heading');
      expect(await headings.count()).toBe(2);
      for (let at = 0; at < 2; at += 1) {
        const heading = headings.nth(at);
        expect((await box(heading)).height).toBeCloseTo(px('row-height'), 0);
        expect(await style(heading, 'background-color', 'border-bottom-color')).toEqual([color('canvas'), color('line')]);
        await expect(heading.locator('.column')).toHaveText([strings['decision-list.column.deadline'], strings['decision-list.column.money']]);
        expect(await style(heading.locator('.column').first(), 'color', 'font-size', 'font-weight')).toEqual([color('ink-muted'), '16px', '600']);
      }

      // The served order, not the order of the dates: December 13 stands above December 12.
      expect(await titles(page)).toEqual([NEXT_TITLE, 'Keep or relax the 3-week shipping rule']);
      await expect(page.locator('ocu-decision-row .deadline')).toHaveText(['Sunday, December 13', 'Saturday, December 12']);
      const tops = (await rows(page).evaluateAll((elements) => elements.map((element) => element.getBoundingClientRect().top))) as number[];
      expect(tops[0]).toBeLessThan(tops[1]);
      const container = page.locator('ocu-decision-list .list');
      expect(await style(container, 'background-color', 'border-top-color', 'border-top-width')).toEqual([color('surface'), color('line'), `${px('hairline')}px`]);
      expect((await style(page.locator('ocu-decision-row').last(), 'border-bottom-width'))[0]).toBe('0px');
      expect((await style(page.locator('ocu-decision-row').first(), 'border-bottom-width'))[0]).toBe(`${px('hairline')}px`);
      expect(seen.calls.list).toBe(1);
      expect(seen.problems).toEqual([]);
    });

    test('in a window narrower than the count and its whole line, the line wraps under the count instead of beside it', async ({ page }) => {
      const seen = await open(page, lists.mustShip);
      await page.setViewportSize({ width: 560, height: 768 });
      await drawn(page);
      const [countBox, lineBox] = [await box(page.locator('ocu-decision-count h1')), await box(page.locator('ocu-decision-count p'))];
      expect(lineBox.top).toBeGreaterThanOrEqual(countBox.bottom - 0.5);
      expect(Math.abs(lineBox.left - countBox.left)).toBeLessThanOrEqual(1);
      expect(seen.problems).toEqual([]);
    });

    test('the full plan: "5 decisions", the orange clock, the 4 px orange bar and the orange-ink deadline of the row due today, and a plain row beside it', async ({ page }) => {
      const seen = await open(page, lists.fullPlan);
      await expect(page.locator('ocu-decision-count h1')).toHaveText('5 decisions');
      expect(await style(page.locator('ocu-deadline-group .heading ocu-icon'), 'color')).toEqual([color('orange')]);
      await expect(page.locator('ocu-deadline-group ocu-empty-state')).toHaveCount(0);
      const today = rows(page).first();
      const bar = await today.evaluate((element) => {
        const computed = getComputedStyle(element, '::before');
        return [computed.width, computed.backgroundColor, computed.left];
      });
      expect(bar).toEqual([`${px('state-bar')}px`, color('orange'), '0px']);
      const deadline = today.locator('.deadline');
      await expect(deadline).toHaveText('Today, December 11');
      expect(await style(deadline, 'color', 'font-weight', 'font-size')).toEqual([color('orange-ink'), '600', '18px']);
      const plain = rows(page).nth(2);
      expect(await plain.evaluate((element) => getComputedStyle(element, '::before').content)).toBe('none');
      expect(await style(plain.locator('.deadline'), 'color', 'font-weight')).toEqual([color('ink'), '400']);
      expect(await style(plain.locator('.title'), 'font-size', 'font-weight', 'color')).toEqual(['20px', '600', color('ink')]);
      expect(await style(plain.locator('.money'), 'font-size', 'font-weight', 'text-align')).toEqual(['20px', '600', 'right']);
      expect(await style(plain.locator('.option-label'), 'color', 'font-size')).toEqual([color('ink-muted'), '16px']);
      expect(await style(plain.locator('ocu-icon.chevron'), 'color')).toEqual([color('action-ink')]);
      const rowBox = await box(plain);
      const chevron = await box(plain.locator('ocu-icon.chevron'));
      expect(chevron.top + chevron.height / 2).toBeCloseTo(rowBox.top + rowBox.height / 2, 0);
      await expect(page.locator('ocu-decision-row .money')).toHaveText(['$499.90', '$343,457.50', '$145,311.08', '$131,166.50', '$96,135.00']);
      expect(seen.problems).toEqual([]);
    });

    test('a failed row the marker names: the "Next step" pill, then the "Failed" pill in the warning tone with its triangle 8 px before the title, and a row taller than a plain one', async ({ page }) => {
      const seen = await open(page, lists.withFailed, { next: NEXT_UID });
      const failedRow = rows(page).first();
      const pills = failedRow.locator('ocu-status-pill');
      await expect(pills).toHaveText([strings['decision-list.pill.next-step'], strings['decision-list.pill.failed']]);
      expect(await style(pills.nth(1), 'background-color', 'color')).toEqual([color('warning-soft'), color('warning-ink')]);
      await expect(pills.nth(1).locator('ocu-icon')).toHaveCount(1);
      expect(await style(pills.nth(0), 'background-color', 'color')).toEqual([color('action'), color('on-action')]);
      expect(await gapAfterPill(failedRow)).toBeCloseTo(px('8'), 0);
      const plainRow = rows(page).nth(1);
      await expect(plainRow.locator('ocu-status-pill')).toHaveCount(0);
      // The last row of the list has no line under it, so it is 92; every other plain row is 93.
      expect((await box(withLine(plainRow))).height).toBeCloseTo(92, 0);
      expect((await box(withLine(failedRow))).height).toBeGreaterThan(93);
      expect(seen.problems).toEqual([]);
    });

    test('the marker on the first row of the must-ship list: the pill and its gap take the rendered pill width plus the 8 px gap, the title takes the rest of the line and wraps to two lines, and the row is 121 px high; without the marker it is 93', async ({ page }) => {
      const seen = await open(page, lists.mustShip);
      const first = rows(page).first();
      const pill = first.locator('ocu-status-pill');
      await expect(pill).toHaveText(strings['decision-list.pill.next-step']);
      expect(await gapAfterPill(first)).toBeCloseTo(px('8'), 0);
      // DESIGN's 106 px is worked out from the font, so the pill and its gap are measured as they render (DW-369): the text
      // starts that far into the title's column, the title has the rest of the first line, and its second line has the whole.
      const pillBox = await box(pill);
      const placed = await titleLines(first);
      expect(pillBox.left).toBeCloseTo(placed.left, 0);
      expect(placed.lines).toHaveLength(2);
      expect(placed.lines[0].left - placed.left).toBeCloseTo(pillBox.width + px('8'), 0);
      expect(placed.lines[0].right).toBeLessThanOrEqual(placed.right + 0.5);
      expect(placed.lines[1].left).toBeCloseTo(placed.left, 0);
      expect((await box(withLine(first))).height).toBeCloseTo(121, 0);
      expect((await box(first.locator('.title'))).height).toBeCloseTo(2 * 28, 0);
      await page.evaluate(() => (window as unknown as { ocuNextStep: (uid: string | null) => void }).ocuNextStep(null));
      await drawn(page);
      await expect(page.locator('ocu-decision-row ocu-status-pill')).toHaveCount(0);
      expect((await box(withLine(first))).height).toBeCloseTo(93, 0);
      expect((await box(first.locator('.title'))).height).toBeCloseTo(28, 0);
      expect(seen.problems).toEqual([]);
    });

    test('line two wraps and is never cut: a long recommended option stays whole inside its row, which grows with it', async ({ page }) => {
      const long = structuredClone(lists.fullPlan);
      const sentence = 'Pack first the orders that earn the most per candy cane, then the orders that ship to the nearest customers, then the rest. ';
      long.data.groups[1].decisions[0].recommended = sentence.repeat(3).trim();
      const seen = await open(page, long);
      const row = rows(page).nth(1);
      const option = row.locator('.option > span.type-body');
      await expect(option).toHaveText(sentence.repeat(3).trim());
      const [optionBox, rowBox, labelBox] = [await box(option), await box(row), await box(row.locator('.option-label'))];
      expect(optionBox.height).toBeGreaterThanOrEqual(2 * 26 - 1);
      expect(optionBox.right).toBeLessThanOrEqual(rowBox.right - px('12') - px('28'));
      expect(optionBox.left).toBeGreaterThan(labelBox.right);
      expect(rowBox.height).toBeGreaterThan(92 + 26);
      expect(await style(option, 'text-overflow', 'overflow-x', 'overflow-y', '-webkit-line-clamp')).toEqual(['clip', 'visible', 'visible', 'none']);
      const clipped = await option.evaluate((element) => element.scrollHeight > element.clientHeight + 1 || element.scrollWidth > element.clientWidth + 1);
      expect(clipped).toBe(false);
      expect(seen.problems).toEqual([]);
    });

    test('a Later group stands after This week, with the served name, the count and its one row', async ({ page }) => {
      const seen = await open(page, lists.withLater);
      await expect(page.locator('ocu-deadline-group h2')).toHaveText(['Today', 'This week', 'Later']);
      await expect(page.locator('ocu-decision-count h1')).toHaveText('3 decisions');
      const later = page.locator('ocu-deadline-group').nth(2);
      await expect(later.locator('.heading .column')).toHaveText([strings['decision-list.column.deadline'], strings['decision-list.column.money']]);
      await expect(later.locator('ocu-decision-row')).toHaveCount(1);
      expect(seen.problems).toEqual([]);
    });

    test('the none-left message: the local one with the guide on, without its last sentence with the guide hidden, and the demo one in both; the count reads "No decisions"', async ({ page }) => {
      const seen = await open(page, lists.noneLeft);
      await expect(page.locator('ocu-decision-count h1')).toHaveText('No decisions');
      await expect(page.locator('ocu-deadline-group')).toHaveCount(0);
      const message = page.locator('ocu-decision-list ocu-empty-state');
      await expect(message).toHaveText(strings['decision-list.none-left.local']);
      expect(await style(message.locator('p'), 'color')).toEqual([color('ink-muted')]);
      await page.evaluate(() => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(false));
      await expect(message).toHaveText(strings['decision-list.none-left.local-hidden']);
      await page.evaluate(() => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(true));
      await expect(message).toHaveText(strings['decision-list.none-left.local']);
      expect(seen.problems).toEqual([]);
    });

    test('the none-left message of an install with no saved copy names no reset, with the guide on and hidden', async ({ page }) => {
      const seen = await open(page, lists.noneLeft, { savedCopy: false });
      await expect(page.locator('ocu-decision-count h1')).toHaveText('No decisions');
      const message = page.locator('ocu-decision-list ocu-empty-state');
      await expect(message).toHaveText(strings['decision-list.none-left.local-hidden']);
      expect(await style(message.locator('p'), 'color')).toEqual([color('ink-muted')]);
      await page.evaluate(() => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(false));
      await expect(message).toHaveText(strings['decision-list.none-left.local-hidden']);
      await page.evaluate(() => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(true));
      await expect(message).toHaveText(strings['decision-list.none-left.local-hidden']);
      expect(seen.problems).toEqual([]);
    });

    test('the none-left message on the online demo is the demo one, with the guide on and hidden', async ({ page }) => {
      const seen = await open(page, lists.noneLeft, { demo: true });
      const message = page.locator('ocu-decision-list ocu-empty-state');
      await expect(message).toHaveText(strings['decision-list.none-left.demo']);
      await guideSwitch(page).click();
      await expect(strip(page)).toHaveCount(0);
      await expect(message).toHaveText(strings['decision-list.none-left.demo']);
      expect(seen.problems).toEqual([]);
    });

    for (const name of ['fullPlan', 'mustShip', 'withFailed', 'withLater', 'noneLeft'] as ListName[]) {
      test(`every text of the count and the list has the contrast its size needs: ${name}, with the pills, and in the full plan with the due-today row and a plain row hovered`, async ({ page }) => {
        const seen = await open(page, lists[name], { next: NEXT_UID });
        for (const hovered of name === 'fullPlan' ? [0, 1] : [null]) {
          if (hovered !== null) await rows(page).nth(hovered).hover();
          for (const selector of ['ocu-decision-count', 'ocu-decision-list']) {
            const found = await contrastOf(page, selector);
            expect(found.length, selector).toBeGreaterThan(0);
            for (const item of found) expect(item.ratio, `"${item.text}", row ${hovered} hovered`).toBeGreaterThanOrEqual(item.floor);
          }
        }
        expect(seen.problems).toEqual([]);
      });
    }

    test('a row is one native button of at least 44 px, from edge to edge of the list, whose hover fills it with action-soft and whose focus ring stands inside it', async ({ page }) => {
      const seen = await open(page, lists.fullPlan);
      const buttons = rows(page);
      expect(await buttons.count()).toBe(5);
      const listBox = await box(page.locator('ocu-decision-list .list'));
      for (let at = 0; at < 5; at += 1) {
        const button = buttons.nth(at);
        expect(await button.evaluate((element) => element.tagName)).toBe('BUTTON');
        const size = await box(button);
        expect(size.height).toBeGreaterThanOrEqual(px('touch-min'));
        expect(await style(button, 'min-height')).toEqual([`${px('touch-min')}px`]);
        expect(size.width).toBeGreaterThanOrEqual(listBox.width - 2 * px('hairline') - 1);
      }
      await buttons.nth(2).hover();
      expect(await style(buttons.nth(2), 'background-color')).toEqual([color('action-soft')]);
      await page.mouse.move(0, 0);
      await page.keyboard.press('Tab');
      await buttons.nth(2).focus();
      const ring = await style(buttons.nth(2), 'outline-width', 'outline-style', 'outline-color', 'outline-offset');
      expect(ring[0]).toBe(`${px('focus-ring')}px`);
      expect(ring[1]).toBe('solid');
      expect(ring[2]).toBe(color('focus'));
      // Drawn inward by at least its own width, the ring stays inside the row, where the list's clipping edge cannot cut it.
      expect(Number.parseFloat(ring[3])).toBeLessThanOrEqual(-px('focus-ring'));
      expect(seen.problems).toEqual([]);
    });

    for (const key of ['Enter', 'Space'] as const) {
      test(`${key} on a focused row opens the decision at #/decisions/<uid>, and so does a click`, async ({ page }) => {
        const seen = await open(page, lists.mustShip);
        const second = rows(page).nth(1);
        await second.focus();
        await page.keyboard.press(key);
        await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/decisions/shipping-rule__all');
        await expect(page.locator('ocu-decision-view h1')).toHaveText('Keep or relax the 3-week shipping rule');
        await page.evaluate(() => {
          window.location.hash = '#/';
        });
        await rows(page).first().waitFor();
        if (key === 'Enter') {
          await rows(page).first().click();
          await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/decisions/stop-buying__all');
          await expect(page.locator('ocu-decision-view h1')).toHaveText('Stop buying parts that are already covered');
        }
        expect(seen.problems).toEqual([]);
      });
    }

    test('a failed row still opens', async ({ page }) => {
      const seen = await open(page, lists.withFailed);
      await rows(page).first().click();
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/decisions/stop-buying__all');
      expect(seen.problems).toEqual([]);
    });

    test('the list has no animation or transition of its own, so reduced motion moves nothing in it', async ({ page }) => {
      const seen = await open(page, lists.fullPlan);
      await expect(rows(page)).toHaveCount(5);
      for (let at = 0; at < 5; at += 1) expect(await style(rows(page).nth(at), 'animation-name', 'transition-duration')).toEqual(['none', '0s']);
      const places = (): Promise<unknown> => rows(page).evaluateAll((elements) => elements.map((element) => element.getBoundingClientRect().toJSON()));
      const before = await places();
      await motion(page);
      await drawn(page);
      expect(await places()).toEqual(before);
      expect(seen.problems).toEqual([]);
    });

    // The first view: the as-of date, the count and the whole first row are in the window with no scrolling, with the guide on at
    // step 1 or hidden, and with no banner or the banner that says the list has started fresh (banner 2). With the guide on at
    // step 1 the first row ends in DESIGN's measured window; with the guide hidden only "visible without scrolling" applies.
    for (const [name, window_] of [
      ['mustShip', [696, 747]],
      ['fullPlan', [561, 612]],
    ] as const) {
      for (const guide of ['on at step 1', 'hidden'] as const) {
        for (const banner of ['no banner', 'banner 2'] as const) {
          test(`the first view of the ${name} list, guide ${guide}, ${banner}`, async ({ page }) => {
            const seen = await open(page, lists[name]);
            if (guide === 'hidden') {
              await guideSwitch(page).click();
              await expect(strip(page)).toHaveCount(0);
            } else {
              expect((await box(strip(page))).height).toBeCloseTo(271, 0);
            }
            if (banner === 'banner 2') {
              seen.instance.resetNumber += 1;
              await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.fresh']);
            } else {
              await expect(page.locator('ocu-banner')).toHaveCount(0);
            }
            await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
            await drawn(page);
            const first = page.locator('ocu-decision-row').first();
            await expect(page.locator('ocu-app-header .readout .type-body-strong')).toBeInViewport({ ratio: 1 });
            await expect(page.locator('ocu-decision-count h1')).toBeInViewport({ ratio: 1 });
            await expect(first).toBeInViewport({ ratio: 1 });
            expect(await page.evaluate(() => window.scrollY)).toBe(0);
            const bottom = (await box(first)).bottom;
            if (guide === 'on at step 1') {
              expect(bottom, `the first row ends at ${bottom}`).toBeGreaterThanOrEqual(window_[0] - 1);
              expect(bottom, `the first row ends at ${bottom}`).toBeLessThanOrEqual(window_[1] + 1);
              if (banner === 'no banner') expect(Math.abs(bottom - window_[0]), 'DESIGN measures it with no banner').toBeLessThanOrEqual(1);
            }
            expect(seen.problems).toEqual([]);
          });
        }
      }
    }
  });
}

// The list at phone width: below 48rem a row and a heading take more lines instead of more columns (the title, then the deadline
// and the money, then the recommended option), and from 768 px, and in print, a row and a heading have four tracks: the title, the
// deadline, the money and the chevron.
const hideGuide = (page: Page): Promise<void> => page.evaluate(() => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(false));

test.describe('the list at phone width', () => {
  test.use({ viewport: { width: 1024, height: 900 }, timezoneId: ZONE, locale: 'en-US' });

  for (const width of [390, 600]) {
    test(`phone width ${width}: every row stacks (title, then deadline and money, then the option), no title word breaks, money and chevron stay inside the window`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      const seen = await open(page, lists.fullPlan);
      await hideGuide(page);
      await drawn(page);
      const all = rows(page);
      await expect(all).toHaveCount(5);
      for (let at = 0; at < 5; at += 1) {
        const row = all.nth(at);
        const [rowBox, title, deadline, money, option, chevron] = await Promise.all(['', '.title', '.deadline', '.money', '.option', '.chevron'].map((part) => box(part === '' ? row : row.locator(part))));
        const label = `row ${at} at ${width} px`;
        expect.soft(title.width, `${label}: the title takes at least half the row`).toBeGreaterThanOrEqual(rowBox.width / 2);
        expect.soft(await wordsOnTwoLines(row.locator('.title')), `${label}: no title word on two lines`).toEqual([]);
        expect.soft(deadline.top, `${label}: the deadline is under the title`).toBeGreaterThanOrEqual(title.bottom - 1);
        expect.soft(Math.abs(deadline.left - title.left), `${label}: the deadline starts where the title does`).toBeLessThanOrEqual(1);
        expect.soft(money.top, `${label}: the money is under the title`).toBeGreaterThanOrEqual(title.bottom - 1);
        expect.soft(Math.abs(money.top + money.height / 2 - (deadline.top + deadline.height / 2)), `${label}: the money is on the deadline's line`).toBeLessThanOrEqual(deadline.height / 2);
        expect.soft(money.height, `${label}: the money is on one line`).toBeLessThan(40);
        expect.soft(money.left, `${label}: the money is right of the deadline`).toBeGreaterThanOrEqual(deadline.right - 1);
        expect.soft(option.top, `${label}: the option is under the deadline and the money`).toBeGreaterThanOrEqual(Math.max(deadline.bottom, money.bottom) - 1);
        expect.soft(money.right, `${label}: the money ends inside the window`).toBeLessThanOrEqual(width);
        expect.soft(money.right, `${label}: the money ends before the chevron`).toBeLessThanOrEqual(chevron.left + 1);
        expect.soft(chevron.right, `${label}: the chevron ends inside the window`).toBeLessThanOrEqual(width);
        expect.soft(money.right, `${label}: the money ends inside the row, which the list clips`).toBeLessThanOrEqual(rowBox.right);
        expect.soft(chevron.right, `${label}: the chevron ends inside the row, which the list clips`).toBeLessThanOrEqual(rowBox.right);
        expect.soft(Math.abs(chevron.top + chevron.height / 2 - (rowBox.top + rowBox.height / 2)), `${label}: the chevron is centered down the row`).toBeLessThanOrEqual(2);
        expect.soft(await wordsOnTwoLines(row), `${label}: no word of the row on two lines`).toEqual([]);
      }
      const money = await box(all.first().locator('.money'));
      const headings = page.locator('ocu-deadline-group .heading');
      await expect(headings).toHaveCount(2);
      for (let at = 0; at < 2; at += 1) {
        const heading = headings.nth(at);
        const [name, deadline, label] = await Promise.all(['.name', '.column:not(.money)', '.column.money'].map((part) => box(heading.locator(part))));
        expect(await wordsOnTwoLines(heading.locator('.name')), `heading ${at}`).toEqual([]);
        expect(name.height, `heading ${at}: the name is on one line`).toBeLessThan(40);
        expect(deadline.top, `heading ${at}: "Deadline" is under the name`).toBeGreaterThanOrEqual(name.bottom - 1);
        expect(label.top, `heading ${at}: "Money at risk" is under the name`).toBeGreaterThanOrEqual(name.bottom - 1);
        expect(Math.abs(label.top - deadline.top), `heading ${at}: both labels share a line`).toBeLessThanOrEqual(4);
        expect(Math.abs(label.right - money.right), `heading ${at}: the money label ends where the row money does`).toBeLessThanOrEqual(1);
      }
      expect(await noSideways(page)).toBe(true);
      expect(seen.problems).toEqual([]);
    });
  }

  for (const [width, literal] of [
    [768, '202px 264px 144px 28px'],
    [1366, '554px 264px 144px 28px'],
  ] as const) {
    test(`phone width pin ${width}: the row and the heading keep their four tracks and the deadline stands beside the title`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      const seen = await open(page, lists.fullPlan);
      await hideGuide(page);
      await drawn(page);
      expect(await style(rows(page).first(), 'grid-template-columns')).toEqual([literal]);
      expect(await style(page.locator('ocu-deadline-group .heading').first(), 'grid-template-columns')).toEqual([literal]);
      const [title, deadline] = [await box(rows(page).first().locator('.title')), await box(rows(page).first().locator('.deadline'))];
      expect(deadline.left).toBeGreaterThanOrEqual(title.right);
      expect(seen.problems).toEqual([]);
    });
  }

  test('phone width print: a list printed from a 600 px window keeps its four tracks', async ({ page }) => {
    await page.setViewportSize({ width: 600, height: 900 });
    const seen = await open(page, lists.fullPlan);
    await page.emulateMedia({ media: 'print' });
    await drawn(page);
    for (const selector of ['ocu-decision-row .row', 'ocu-deadline-group .heading']) {
      const columns = await page.locator(selector).first().evaluate((element) => getComputedStyle(element).gridTemplateColumns.split(' ').length);
      expect(columns, selector).toBe(4);
    }
    expect(seen.problems).toEqual([]);
  });
});
