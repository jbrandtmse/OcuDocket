import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { formatInstant } from '../src/app/shell/clock-time';
import { strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { CHECK_901, CHECK_902, CHECK_HUMIDITY, CHECK_LOTS, INSTANT_EXPECTED, INSTANT_NOW, NOT_COMPARED, changed, differing, figure, matching } from './answers';
import { Instance, box, boxesOf, contrastOf, designTokens, newInstance, style, stubInstance, watchProblems } from './stub';

// The ways into the tasks, the task-check view and "Other views" in Chromium at 1024 by 768, in light and in dark, on the task
// harness of the gallery build (dist-gallery/, address `?task`): the real root component with the two home areas and a test task
// area, the API stubbed through page.route with checks in every mark state, an instant, and an answer that compares nothing. Colors
// and sizes come from the DESIGN.md front matter. The catalog's words are read from the generated strings, never pinned (AD-22), and
// the texts the API serves are compared as served. A page error or a console error fails the test.
const { colors, px } = designTokens();
const ZONE = 'America/New_York';

let server: { url: string; close: () => Promise<void> };

test.beforeAll(async () => {
  const folder = path.resolve('dist-gallery');
  if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `npm run gallery`, which builds it first');
  server = await serveDist(folder);
});

test.afterAll(async () => {
  await server?.close();
});

/** What a test shapes in the stubbed API: how many next task-checks calls fail, and a gate that holds every answer back. */
interface Behavior {
  fail: number;
  gate: Promise<void> | null;
}

interface Opened {
  problems: string[];
  instance: Instance;
  behavior: Behavior;
  /** The API calls the page made apart from status polls, in order, as "METHOD /path". */
  calls: string[];
}

const WAYS = ['kpis.definition.counted', 'kpis.definition.against', 'kpis.definition.left-out', 'shell.header.not-due'] as const;
const ENTRIES = ['kpis.tile.definition', 'kpis.tile.changed'] as const;

/** The time the saved copy was taken, as the status serves it where the install has one (a Docker install); an IPM install serves null. */
const CAPTURED_AT = '2026-12-11T14:00:00Z';

async function open(page: Page, hash = '#/', savedCopy = true): Promise<Opened> {
  const instance = newInstance({ features: ['status', 'kpis', 'lots/next-expiring', 'humidity'], capturedAt: savedCopy ? CAPTURED_AT : null });
  const behavior: Behavior = { fail: 0, gate: null };
  const calls: string[] = [];
  const seen: Opened = { problems: watchProblems(page), instance, behavior, calls };
  await stubInstance(page, instance);
  const envelope = (data: unknown): string => JSON.stringify({ asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: instance.stateVersion, data });
  page.on('request', (request) => {
    const pathname = new URL(request.url()).pathname;
    if (pathname.includes('/api/') && !pathname.endsWith('/v1/status')) calls.push(`${request.method()} ${pathname}`);
  });
  const answer = (data: unknown) => async (route: Parameters<Parameters<Page['route']>[1]>[0]) => {
    if (behavior.gate !== null) await behavior.gate;
    if (behavior.fail > 0) {
      behavior.fail -= 1;
      return route.fulfill({ status: 500, contentType: 'application/json', body: '{"error":"boom"}' });
    }
    return route.fulfill({ contentType: 'application/json', body: envelope(data) });
  };
  await page.route('**/ocudocket/api/v1/kpis/task-checks', answer([CHECK_901, CHECK_902]));
  await page.route('**/ocudocket/api/v1/lots/next-expiring/task-check', answer(CHECK_LOTS));
  await page.route('**/ocudocket/api/v1/humidity/task-check', answer({ check: CHECK_HUMIDITY, live: null, rule: { hours: figure('3'), lookAhead: figure('48'), threshold: figure('80%') } }));
  await page.goto(`${server.url}?task${hash}`);
  await page.locator('ocu-app-header .readout').waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return seen;
}

const setGuide = (page: Page, on: boolean): Promise<void> => page.evaluate((value) => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(value), on);
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();
const way = (page: Page, at: number): Locator => page.locator('ocu-task-ways a.way').nth(at);
const block = (page: Page): Locator => page.locator('ocu-task-harness-block p');

/**
 * Whether a rule of the page's stylesheets that selects `selector` holds `text`. Chromium draws a 1.5 px border as 1 px at a device
 * pixel ratio of 1, so the border's width is checked in the rule, as the shared components' check does.
 */
const ruleHolds = (page: Page, selector: string, text: string): Promise<boolean> =>
  page.evaluate(
    ({ selector: wanted, text: needle }) =>
      Array.from(document.styleSheets).some((sheet) => Array.from(sheet.cssRules).some((rule) => rule instanceof CSSStyleRule && rule.selectorText.split(',').some((part) => part.trim().startsWith(wanted)) && rule.cssText.includes(needle))),
    { selector, text },
  );

/** Opens the check of the way at `at` by pressing it, and waits for its first answer. */
async function openCheck(page: Page, at: number): Promise<void> {
  await way(page, at).click();
  await page.locator('ocu-task-check').waitFor();
  await page.locator('ocu-task-check-table').waitFor();
}

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 }, timezoneId: ZONE, locale: 'en-US' });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('the four ways: the heading, two equal columns in step order, the look of a way, its hover, and the section gaps', async ({ page }) => {
      const seen = await open(page);
      const heading = page.locator('ocu-task-ways h2');
      await expect(heading).toHaveText(strings['checks.ways.heading']);
      await expect(heading).toHaveClass(/type-label/);
      expect(await style(heading, 'color', 'font-size', 'font-weight')).toEqual([color('ink-muted'), '16px', '600']);
      await expect(page.locator('ocu-task-ways nav')).toHaveAttribute('aria-labelledby', (await heading.getAttribute('id')) ?? '');
      const ways = page.locator('ocu-task-ways a.way');
      await expect(ways).toHaveText(WAYS.map((key) => strings[key]));
      const boxes = [] as Awaited<ReturnType<typeof box>>[];
      for (let at = 0; at < 4; at += 1) boxes.push(await box(way(page, at)));
      expect(Math.abs(boxes[0].top - boxes[1].top)).toBeLessThan(1);
      expect(Math.abs(boxes[2].top - boxes[3].top)).toBeLessThan(1);
      expect(Math.abs(boxes[0].left - boxes[2].left)).toBeLessThan(1);
      expect(boxes[1].left - boxes[0].right).toBeCloseTo(px('12'), 0);
      expect(boxes[2].top - boxes[0].bottom).toBeCloseTo(px('12'), 0);
      expect(Math.abs(boxes[0].width - boxes[1].width)).toBeLessThan(1);
      expect(boxes[0].height).toBeCloseTo(px('entry-height'), 0);
      const first = way(page, 0);
      expect(await style(first, 'background-color', 'border-top-color', 'border-top-left-radius', 'color', 'text-decoration-line')).toEqual([color('surface'), color('line-strong'), `${px('8')}px`, color('ink'), 'none']);
      expect(Number.parseFloat((await style(first, 'border-top-width'))[0])).toBeGreaterThanOrEqual(1);
      expect(await ruleHolds(page, '.way', 'border: var(--spacing-control-border) solid var(--color-line-strong)')).toBe(true);
      expect((await style(first, 'padding-left', 'padding-right', 'font-size', 'font-weight')).map(Number.parseFloat)).toEqual([px('20'), px('16'), 18, 600]);
      const chevron = first.locator('ocu-icon');
      expect(await style(chevron, 'color')).toEqual([color('action-ink')]);
      const chevronBox = await box(chevron.locator('svg'));
      expect(chevronBox.width).toBeCloseTo(px('icon-lg'), 0);
      expect(Math.abs(boxes[0].right - chevronBox.right - (px('16') + px('control-border')))).toBeLessThanOrEqual(1);
      await first.hover();
      expect(await style(first, 'background-color')).toEqual([color('action-soft')]);
      await page.mouse.move(0, 0);
      expect(await style(first, 'background-color')).toEqual([color('surface')]);
      const above = await box(block(page));
      const headingBox = await box(heading);
      expect(headingBox.top - above.bottom).toBeCloseTo(px('section-gap'), 0);
      expect((await box(page.locator('ocu-task-ways nav'))).top - headingBox.bottom).toBeCloseTo(px('12'), 0);
      expect(seen.problems).toEqual([]);
    });

    test('one press opens the check: the focused title, the back link, the line, and the table on 1fr, 264 and 264', async ({ page }) => {
      const seen = await open(page);
      await openCheck(page, 0);
      expect(await page.evaluate(() => window.location.hash)).toBe('#/zz-task/901');
      const title = page.locator('ocu-task-check h1');
      await expect(title).toHaveText(strings['kpis.definition.counted']);
      expect(await title.evaluate((element) => element === document.activeElement)).toBe(true);
      expect(await style(title, 'font-size', 'font-weight')).toEqual(['32px', '700']);
      await expect(page.locator('ocu-back-link a')).toHaveText(strings['shell.view.home']);
      await expect(page.locator('ocu-task-check > ocu-view > .blocks > p').first()).toHaveText(strings['kpis.grid.heading']);
      await expect(page.locator('ocu-task-ways')).toHaveCount(0);

      const table = page.locator('.table');
      expect(await style(table, 'background-color', 'border-top-color', 'border-top-width', 'border-top-left-radius')).toEqual([color('surface'), color('line'), `${px('hairline')}px`, `${px('12')}px`]);
      const tableBox = await box(table);
      const heads = page.locator('.head [role="columnheader"]');
      await expect(heads).toHaveText([strings['shell.header.starts-fresh'], strings['checks.table.readme'], strings['checks.table.now']]);
      const headBoxes = [await box(heads.nth(0)), await box(heads.nth(1)), await box(heads.nth(2))];
      expect(headBoxes[1].width).toBeCloseTo(px('deadline-column'), 0);
      expect(headBoxes[2].width).toBeCloseTo(px('deadline-column'), 0);
      expect(headBoxes[1].left - headBoxes[0].right).toBeCloseTo(px('16'), 0);
      expect(headBoxes[2].left - headBoxes[1].right).toBeCloseTo(px('16'), 0);
      expect(headBoxes[0].left - tableBox.left - px('hairline')).toBeCloseTo(px('20'), 0);
      expect(tableBox.right - headBoxes[2].right - px('hairline')).toBeCloseTo(px('20'), 0);
      expect(headBoxes[0].width).toBeCloseTo(tableBox.width - 2 * px('hairline') - 2 * px('20') - 2 * px('16') - 2 * px('deadline-column'), 0);
      expect(await style(page.locator('.head'), 'background-color', 'color', 'font-size', 'font-weight', 'border-bottom-color')).toEqual([color('canvas'), color('ink-muted'), '16px', '600', color('line')]);
      expect((await box(page.locator('.head'))).height).toBeGreaterThanOrEqual(px('row-height'));

      const rows = page.locator('.check');
      await expect(rows).toHaveCount(3);
      for (let at = 0; at < 3; at += 1) {
        const row = rows.nth(at);
        const cellBoxes = [await box(row.locator('.checked')), await box(row.locator('.answer').nth(0)), await box(row.locator('.answer').nth(1))];
        expect(Math.abs(cellBoxes[0].left - headBoxes[0].left)).toBeLessThan(1);
        expect(Math.abs(cellBoxes[1].left - headBoxes[1].left)).toBeLessThan(1);
        expect(Math.abs(cellBoxes[2].left - headBoxes[2].left)).toBeLessThan(1);
        expect(cellBoxes[1].width).toBeCloseTo(px('deadline-column'), 0);
        expect((await style(row.locator('.answer').first(), 'font-size', 'font-weight')).map(Number.parseFloat)).toEqual([18, 600]);
        expect((await style(row, 'padding-top', 'padding-bottom', 'padding-left')).map(Number.parseFloat)).toEqual([px('16'), px('16'), px('20')]);
        const markBox = await box(row.locator('.mark'));
        expect(Math.abs(markBox.left - cellBoxes[0].left)).toBeLessThan(1);
        expect(markBox.top).toBeGreaterThanOrEqual(Math.max(cellBoxes[0].bottom, cellBoxes[1].bottom, cellBoxes[2].bottom) - 1);
        const pillBox = await box(row.locator('ocu-status-pill'));
        const sentenceBox = await box(row.locator('.sentence'));
        expect(sentenceBox.left - pillBox.right).toBeCloseTo(px('8'), 0);
      }
      expect(seen.problems).toEqual([]);
    });

    test('each mark reads its words, tone, icon and sentence, and the rows show the API\'s figure texts', async ({ page }) => {
      const seen = await open(page);
      await openCheck(page, 0);
      const rows = page.locator('.check');
      await expect(rows.nth(0).locator('.checked')).toHaveText(matching.checked);
      await expect(rows.nth(0).locator('.answer')).toHaveText([(matching.expected as { text: string }).text, (matching.now as { text: string }).text]);
      await expect(rows.nth(1).locator('.answer')).toHaveText([(changed.expected as { text: string }).text, (changed.now as { text: string }).text]);
      await expect(rows.nth(2).locator('.answer')).toHaveText([(differing.expected as { text: string }).text, (differing.now as { text: string }).text]);
      const expected = [
        { words: 'checks.mark.matches', line: 'checks.mark.matches-line', tone: 'success', background: 'success-soft', ink: 'success-ink', icons: 1 },
        { words: 'checks.mark.changed', line: 'checks.mark.changed-line', tone: 'neutral', background: 'neutral-soft', ink: 'ink', icons: 0 },
        { words: 'checks.mark.differs', line: 'checks.mark.differs-line', tone: 'warning', background: 'warning-soft', ink: 'warning-ink', icons: 1 },
      ] as const;
      const shapes: string[] = [];
      for (const [at, mark] of expected.entries()) {
        const pill = rows.nth(at).locator('ocu-status-pill');
        await expect(pill).toHaveText(strings[mark.words]);
        await expect(pill).toHaveAttribute('data-tone', mark.tone);
        expect(await style(pill, 'background-color', 'color', 'border-top-left-radius')).toEqual([color(mark.background), color(mark.ink), expect.stringMatching(/^\d+(\.\d+)?px$/)]);
        await expect(pill.locator('ocu-icon')).toHaveCount(mark.icons);
        if (mark.icons > 0) shapes.push(await pill.locator('ocu-icon svg').innerHTML());
        await expect(rows.nth(at).locator('.sentence')).toHaveText(strings[mark.line]);
        expect(await style(rows.nth(at).locator('.sentence'), 'color', 'font-size', 'font-weight')).toEqual([color('ink'), '18px', '400']);
      }
      expect(new Set(shapes).size, 'the check and the triangle are two different icons').toBe(2);
      expect(seen.problems).toEqual([]);
    });

    test('the changed mark of an install with no saved copy reads "since the install", in the same pill, with the sentence as before', async ({ page }) => {
      const seen = await open(page, '#/', false);
      await openCheck(page, 0);
      const rows = page.locator('.check');
      const pill = rows.nth(1).locator('ocu-status-pill');
      await expect(pill).toHaveText(strings['checks.mark.changed-no-reset']);
      await expect(pill).toHaveAttribute('data-tone', 'neutral');
      expect(await style(pill, 'background-color', 'color')).toEqual([color('neutral-soft'), color('ink')]);
      await expect(pill.locator('ocu-icon')).toHaveCount(0);
      await expect(rows.nth(1).locator('.sentence')).toHaveText(strings['checks.mark.changed-line']);
      await expect(rows.nth(0).locator('ocu-status-pill')).toHaveText(strings['checks.mark.matches']);
      await expect(rows.nth(2).locator('ocu-status-pill')).toHaveText(strings['checks.mark.differs']);
      expect(seen.problems).toEqual([]);
    });

    test('a check that compares nothing shows the API\'s one muted line above the table, no pill, no sentence and empty README cells', async ({ page }) => {
      const seen = await open(page);
      await openCheck(page, 1);
      const line = page.locator('.other');
      await expect(line).toHaveText(NOT_COMPARED);
      expect(await style(line, 'color')).toEqual([color('ink-muted')]);
      expect((await box(line)).bottom).toBeLessThanOrEqual((await box(page.locator('.table'))).top);
      await expect(page.locator('ocu-status-pill')).toHaveCount(0);
      await expect(page.locator('.sentence')).toHaveCount(0);
      const rows = page.locator('.check');
      await expect(rows).toHaveCount(2);
      for (let at = 0; at < 2; at += 1) {
        await expect(rows.nth(at).locator('.answer').nth(0)).toHaveText('');
        await expect(rows.nth(at).locator('.answer').nth(1)).not.toHaveText('');
      }
      await expect(rows.nth(0).locator('.answer').nth(1)).toHaveText((CHECK_902.rows[0].now as { text: string }).text);
      await expect(page.locator('.head [role="columnheader"]')).toHaveCount(3);
      expect(seen.problems).toEqual([]);
    });

    test('an instant is shown through the clock formatter, and a task read through another call opens the same view', async ({ page }) => {
      const seen = await open(page);
      await openCheck(page, 2);
      const cells = page.locator('.check .answer');
      await expect(cells.nth(0)).toHaveText(formatInstant(INSTANT_EXPECTED, 'date-time', ZONE) ?? 'no text');
      await expect(cells.nth(1)).toHaveText(formatInstant(INSTANT_NOW, 'date-time', ZONE) ?? 'no text');
      expect(seen.calls).toContain('GET /ocudocket/api/v1/lots/next-expiring/task-check');
      await page.goto(`${server.url}?task#/`);
      await openCheck(page, 3);
      await expect(page.locator('.check')).toHaveCount(1);
      expect(seen.calls).toContain('GET /ocudocket/api/v1/humidity/task-check');
      expect(seen.problems).toEqual([]);
    });

    test('a pending answer shows the loading line in the table\'s place, a failed one the failure notice, and "Try again" sends one call and nothing else', async ({ page }) => {
      const seen = await open(page);
      let release!: () => void;
      seen.behavior.gate = new Promise<void>((resolve) => {
        release = resolve;
      });
      await way(page, 0).click();
      await expect(page.locator('ocu-task-check ocu-progress-line')).toHaveText(strings['checks.view.loading']);
      await expect(page.locator('ocu-task-check h1')).toHaveText(strings['kpis.definition.counted']);
      await expect(page.locator('ocu-task-check-table')).toHaveCount(0);
      seen.behavior.fail = 1;
      release();
      await expect(page.locator('ocu-task-check ocu-failure-notice')).toHaveCount(1);
      await expect(page.locator('ocu-progress-line')).toHaveCount(0);
      expect(await page.locator('ocu-task-check').textContent()).not.toContain('boom');
      seen.behavior.gate = null;
      const before = seen.calls.length;
      await page.locator('ocu-task-check ocu-failure-notice button').click();
      await page.locator('ocu-task-check-table').waitFor();
      await page.waitForTimeout(500);
      expect(seen.calls.slice(before)).toEqual(['GET /ocudocket/api/v1/kpis/task-checks']);
      await expect(page.locator('ocu-failure-notice')).toHaveCount(0);
      expect(seen.problems.filter((problem) => !/Failed to load resource: the server responded with a status of 500/.test(problem))).toEqual([]);
    });

    test('Tab alone reaches every way in order, and Enter opens the one focused', async ({ page }) => {
      const seen = await open(page);
      await way(page, 0).waitFor();
      const reached: string[] = [];
      for (let press = 0; press < 40 && reached.length < 4; press += 1) {
        await page.keyboard.press('Tab');
        const label = await page.evaluate(() => (document.activeElement?.matches('ocu-task-ways a.way') ? (document.activeElement.textContent ?? '') : null));
        if (label !== null) reached.push(words(label));
      }
      expect(reached).toEqual(WAYS.map((key) => strings[key]));
      const ring = await style(way(page, 3), 'outline-width', 'outline-style');
      expect([ring[0], ring[1]]).toEqual([`${px('focus-ring')}px`, 'solid']);
      await page.keyboard.press('Shift+Tab');
      await page.keyboard.press('Shift+Tab');
      await page.keyboard.press('Shift+Tab');
      await page.keyboard.press('Enter');
      await page.locator('ocu-task-check-table').waitFor();
      expect(await page.evaluate(() => window.location.hash)).toBe('#/zz-task/901');
      expect(seen.problems).toEqual([]);
    });

    test('keyboard alone opens each of the four ways in turn, and then reaches both entries of Other views in order', async ({ page }) => {
      const seen = await open(page);
      const hashes = ['#/zz-task/901', '#/zz-task/902', '#/zz-task/lots', '#/zz-task/humidity'];
      /** Presses Tab until the focused link of the home view says `label`; fails when it is not reached. */
      const tabTo = async (selector: string, label: string): Promise<void> => {
        for (let press = 0; press < 40; press += 1) {
          await page.keyboard.press('Tab');
          const focused = await page.evaluate((wanted) => (document.activeElement?.matches(wanted) ? (document.activeElement.textContent ?? '') : null), selector);
          if (focused !== null && words(focused).startsWith(label)) return;
        }
        throw new Error(`Tab never reached "${label}"`);
      };
      for (let at = 0; at < WAYS.length; at += 1) {
        await page.goto(`${server.url}?task#/`);
        await way(page, at).waitFor();
        await tabTo('ocu-task-ways a.way', strings[WAYS[at]]);
        await page.keyboard.press('Enter');
        await page.locator('ocu-task-check-table').waitFor();
        expect(await page.evaluate(() => window.location.hash)).toBe(hashes[at]);
        await expect(page.locator('ocu-task-check h1')).toHaveText(strings[WAYS[at]]);
        await expect(page.locator('.check')).not.toHaveCount(0);
      }
      await page.goto(`${server.url}?task#/`);
      await way(page, 0).waitFor();
      for (const key of ENTRIES) await tabTo('ocu-view-entries a.way', strings[key]);
      await page.keyboard.press('Shift+Tab');
      await page.keyboard.press('Enter');
      await page.locator('ocu-task-check-table').waitFor();
      expect(await page.evaluate(() => window.location.hash)).toBe('#/zz-task/901');
      expect(seen.problems).toEqual([]);
    });

    test('with the guide hidden the label and the ways are gone with their space, and a check address opens home with banner 3 and no contest wording', async ({ page }) => {
      const seen = await open(page);
      const entriesHeading = page.locator('ocu-view-entries h2');
      await expect(page.locator('ocu-task-ways h2')).toBeVisible();
      await expect(entriesHeading).toBeVisible();
      const withGuide = await box(entriesHeading);
      await setGuide(page, false);
      await expect(page.locator('ocu-task-ways')).toHaveCount(0);
      await expect(page.getByText(strings['checks.ways.heading'])).toHaveCount(0);
      await expect(page.locator('a.way').filter({ hasText: strings[WAYS[0]] })).toHaveCount(0);
      const without = await box(entriesHeading);
      expect(without.top).toBeLessThan(withGuide.top);
      expect(without.top - (await box(block(page))).bottom).toBeCloseTo(px('section-gap'), 0);
      await page.evaluate(() => {
        window.location.hash = '#/zz-task/901';
      });
      await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.not-available']);
      await expect(page.locator('ocu-task-check')).toHaveCount(0);
      await expect(page.locator('ocu-home')).toHaveCount(1);
      const text = await page.evaluate(() => document.body.innerText);
      for (const word of ['README', 'Task', 'task', 'contest', 'Contest', ...WAYS.map((key) => strings[key])]) expect(text, `the page holds "${word}"`).not.toContain(word);
      await setGuide(page, true);
      await expect(page.locator('ocu-task-ways h2')).toHaveText(strings['checks.ways.heading']);
      expect(seen.problems).toEqual([]);
    });

    test('Other views stands 36 below the content above, with the guide on or hidden, in two columns, in order, with no cell for an absent entry', async ({ page }) => {
      const seen = await open(page);
      const heading = page.locator('ocu-view-entries h2');
      await expect(heading).toHaveText(strings['views.list.heading']);
      await expect(heading).toHaveClass(/type-label/);
      expect(await style(heading, 'color', 'font-size', 'font-weight')).toEqual([color('ink-muted'), '16px', '600']);
      const cells = page.locator('ocu-view-entries .cell');
      await expect(cells).toHaveCount(2);
      await expect(cells.locator('a.way')).toHaveCount(2);
      await expect(page.locator('ocu-view-entries a.way')).toContainText([strings[ENTRIES[0]], strings[ENTRIES[1]]]);
      await expect(page.getByText(strings['shell.header.starts-fresh'])).toHaveCount(0);
      for (const guide of [true, false]) {
        await setGuide(page, guide);
        await expect(page.locator('ocu-task-ways')).toHaveCount(guide ? 1 : 0);
        const above = guide ? await box(page.locator('ocu-task-ways nav')) : await box(block(page));
        const headingBox = await box(heading);
        expect(headingBox.top - above.bottom).toBeCloseTo(px('section-gap'), 0);
        const [firstBox, secondBox] = [await box(cells.nth(0)), await box(cells.nth(1))];
        expect(Math.abs(firstBox.top - secondBox.top)).toBeLessThan(1);
        expect(secondBox.left - firstBox.right).toBeCloseTo(px('12'), 0);
        expect(Math.abs(firstBox.width - secondBox.width)).toBeLessThan(1);
        expect(firstBox.top - headingBox.bottom).toBeCloseTo(px('12'), 0);
        expect(Math.abs(firstBox.left - (await box(page.locator('main'))).left - px('gutter'))).toBeLessThan(2);
      }
      await setGuide(page, true);
      const link = cells.nth(0).locator('a.way');
      expect(await style(link, 'background-color', 'border-top-color', 'border-top-left-radius', 'color')).toEqual([color('surface'), color('line-strong'), `${px('8')}px`, color('ink')]);
      expect((await box(link)).height).toBeGreaterThanOrEqual(px('entry-height') - 0.5);
      await link.hover();
      expect(await style(link, 'background-color')).toEqual([color('action-soft')]);
      await expect(link.locator('ocu-icon svg')).toHaveCount(1);
      await link.click();
      await page.locator('ocu-task-check-table').waitFor();
      expect(await page.evaluate(() => window.location.hash)).toBe('#/zz-task/901');
      expect(seen.problems).toEqual([]);
    });

    test('a new-tab entry is a link that opens a new tab safely, with the muted words, the external-link icon and its under line in the same cell', async ({ page }) => {
      const seen = await open(page);
      const cell = page.locator('ocu-view-entries .cell').nth(1);
      const link = cell.locator('a.way');
      await expect(link).toHaveAttribute('target', '_blank');
      await expect(link).toHaveAttribute('rel', 'noopener noreferrer');
      await expect(link).toHaveAttribute('href', '/ocudocket/zz-new-tab');
      await expect(link).toHaveText(`${strings[ENTRIES[1]]} ${strings['views.entry.new-tab']}`);
      const note = link.locator('.note');
      await expect(note).toHaveText(strings['views.entry.new-tab']);
      expect(await style(note, 'color', 'font-size', 'font-weight')).toEqual([color('ink-muted'), '18px', '400']);
      expect(await style(link.locator('> span'), 'font-weight')).toEqual(['600']);
      const icon = link.locator('ocu-icon');
      expect(await style(icon, 'color')).toEqual([color('action-ink')]);
      const linkBox = await box(link);
      const iconBox = await box(icon.locator('svg'));
      expect(iconBox.width).toBeCloseTo(px('icon-lg'), 0);
      expect(Math.abs(linkBox.right - iconBox.right - (px('16') + px('control-border')))).toBeLessThanOrEqual(1);
      const under = cell.locator('ocu-task-harness-under .line');
      await expect(under).toHaveText(strings['kpis.share.no-value']);
      expect(await style(under, 'color')).toEqual([color('ink-muted')]);
      expect((await box(under)).top).toBeGreaterThanOrEqual(linkBox.bottom - 1);
      expect((await box(under)).left).toBeGreaterThanOrEqual(linkBox.left - 1);
      await expect(page.locator('ocu-view-entries .cell').nth(0).locator('ocu-task-harness-under')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('every text of the home view and of an open check has the contrast its size needs, every link is at least 44 by 44, and the page raises no error', async ({ page }) => {
      const seen = await open(page);
      /** More than `least` texts in main, each with the contrast its size needs, and every link in main at least 44 by 44. */
      const readable = async (least: number): Promise<void> => {
        const found = await contrastOf(page, 'main');
        expect(found.length).toBeGreaterThan(least);
        for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        const sizes = await boxesOf(page.locator('main a'));
        expect(sizes.length, 'main holds a link').toBeGreaterThan(0);
        for (const size of sizes) {
          expect(size.width).toBeGreaterThanOrEqual(px('touch-min'));
          expect(size.height).toBeGreaterThanOrEqual(px('touch-min'));
        }
      };
      for (const guide of [true, false]) {
        await setGuide(page, guide);
        await expect(page.locator('ocu-task-ways')).toHaveCount(guide ? 1 : 0);
        await readable(guide ? 6 : 3);
      }
      await setGuide(page, true);
      await openCheck(page, 0);
      await readable(15);
      await page.goto(`${server.url}?task#/`);
      await openCheck(page, 1);
      await expect(page.locator('.other')).toHaveCount(1);
      await readable(5);
      expect(seen.problems).toEqual([]);
    });
  });
}
