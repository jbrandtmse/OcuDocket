import fs from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { readExample } from '../tools/contract-examples.mjs';
import { SHIP_LINES, WAIT_LINES, packList, packListAnswer } from '../tools/pack-list-fixture.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { box, boxesOf, contrastOf, designTokens, newInstance, style, stubInstance, watchProblems, wordsOnTwoLines } from './stub';

// The pack list in Chromium, in light and in dark, on the log harness of the gallery build (dist-gallery/, address `?log`): the real
// root component with the log area's real routes and one test route that holds an open pack list in a container of 64 rem. The API is
// stubbed through page.route and answers the log with the 131/8 fixture (tools/pack-list-fixture.mjs). At 1024 x 768, where the log's
// column is too narrow for seven columns, it checks the stacked layout (no head row, the first cell in body-strong, each other cell
// after its heading as a label, money and counts at the line's right end in tabular numerals), no horizontal overflow, the contrast of
// every text, both group heading rows in the same colors with different words, the control at 44 px or more, and the entry a
// navigation carries (`packList` in the history state) scrolled to just below the sticky header; on the wide host the table layout with its seven column heads, the sizes of
// sentences, figures and labels, and that no cell wraps at the width the container query names. A page error or a console error
// fails the test. Colors and sizes come from the DESIGN.md front matter; the catalog's words are read from the generated strings.
const { colors, typography } = designTokens();
const answer = packListAnswer();
const list = packList();

/** The width in rem below which the container query stacks the lines: the fixture's seven columns need 47 rem with no cell wrapped (pack-list.component.css). */
const TABLE_FROM_REM = 52;

let server: { url: string; close: () => Promise<void> };

test.beforeAll(async () => {
  const folder = path.resolve('dist-gallery');
  if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `npm run gallery`, which builds it first');
  server = await serveDist(folder);
});

test.afterAll(async () => {
  await server?.close();
});

/** Stubs the instance with the `log` feature and the log call with the fixture, and opens `address` of the log harness. */
async function open(page: Page, address: string, served: unknown = answer): Promise<string[]> {
  const problems = watchProblems(page);
  await stubInstance(page, newInstance({ features: ['status', 'log'] }));
  await page.route('**/ocudocket/api/v1/log', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify(served) }));
  await page.goto(`${server.url}?log${address}`);
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return problems;
}

const LINES = 'ocu-pack-list tr.line';
const noOverflow = (page: Page): Promise<boolean> => page.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth);
const sizeOf = async (page: Page, selector: string): Promise<number[]> => (await page.locator(selector).evaluateAll((nodes) => nodes.map((node) => Number.parseFloat(getComputedStyle(node).fontSize))));

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 }, timezoneId: 'America/New_York', locale: 'en-US' });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('1024: the control stands closed at 44 px or more, and pressing it opens the stacked list: no head row, the first cell in body-strong, each other cell after its label', async ({ page }) => {
      const problems = await open(page, '#/log');
      const control = page.locator('ocu-pack-list button');
      await control.first().waitFor();
      await expect(control).toHaveText(strings['pack-list.link.open']);
      await expect(control).toHaveAttribute('aria-expanded', 'false');
      expect((await box(control)).height).toBeGreaterThanOrEqual(44);
      await control.click();
      await expect(page.locator(LINES)).toHaveCount(SHIP_LINES + WAIT_LINES);
      expect(await style(page.locator('ocu-pack-list thead'), 'display')).toEqual(['none']);
      const first = page.locator(LINES).first();
      const cells = first.locator('td');
      await expect(cells).toHaveCount(7);
      expect(await style(cells.nth(0).locator('.value'), 'font-weight', 'font-size')).toEqual([typography['body-strong'].fontWeight, typography['body-strong'].fontSize]);
      expect(await style(cells.nth(0).locator('.label'), 'display')).toEqual(['none']);
      const labels = [list.columns.store, list.columns.basket, list.columns.quantity, list.columns.requestedShipDate, list.columns.units, list.columns.revenue, list.columns.revenuePerUnit];
      for (let place = 1; place < 7; place += 1) {
        const label = cells.nth(place).locator('.label');
        const value = cells.nth(place).locator('.value');
        await expect(label).toHaveText(labels[place]);
        expect((await style(label, 'display'))[0]).not.toBe('none');
        expect((await style(label, 'color'))[0]).toBe(color('ink-muted'));
        const [labelBox, valueBox] = [await box(label), await box(value)];
        expect(labelBox.left, `${labels[place]} label before its value`).toBeLessThan(valueBox.left);
        expect(Math.abs(labelBox.top - valueBox.top) < 8 || labelBox.bottom <= valueBox.top + 1, `${labels[place]} label on the value's line or above it`).toBe(true);
      }
      for (let place = 0; place < 7; place += 1) {
        const numeric = [2, 4, 5, 6].includes(place);
        const [cellBox, valueBox] = [await box(cells.nth(place)), await box(cells.nth(place).locator('.value'))];
        expect(cellBox.right - valueBox.right < 1, `${labels[place]} value at the line's right end: ${numeric}`).toBe(numeric);
        if (numeric) expect((await style(cells.nth(place).locator('.value'), 'font-variant-numeric'))[0]).toBe('tabular-nums');
      }
      expect(await noOverflow(page)).toBe(true);
      expect(await page.locator('ocu-pack-list').evaluate((host) => host.scrollWidth <= host.clientWidth)).toBe(true);
      for (const one of await boxesOf(page.locator('ocu-pack-list .value, ocu-pack-list .label'))) expect(one.right).toBeLessThanOrEqual(1024);
      expect(problems).toEqual([]);
    });

    test('1024: the two group heading rows have the same colors and different words, the name in body-strong, the count and revenue muted, and every text has its contrast', async ({ page }) => {
      const problems = await open(page, '#/log');
      await page.locator('ocu-pack-list button').click();
      await expect(page.locator(LINES)).toHaveCount(SHIP_LINES + WAIT_LINES);
      const heads = page.locator('ocu-pack-list .group-head th');
      await expect(heads).toHaveCount(2);
      const words = (await heads.allTextContents()).map((text) => text.replace(/\s+/g, ' ').trim());
      expect(words).toEqual(['Ship: 131 lines $6,733.69', 'Wait: 8 lines $279.92']);
      const colorsOf = async (index: number): Promise<string[]> => style(heads.nth(index), 'background-color', 'color', 'border-top-color');
      expect(await colorsOf(0)).toEqual(await colorsOf(1));
      expect((await colorsOf(0)).slice(0, 2)).toEqual([color('canvas'), color('ink')]);
      for (const index of [0, 1]) {
        expect(await style(heads.nth(index).locator('.name'), 'font-weight', 'color')).toEqual([typography['body-strong'].fontWeight, color('ink')]);
        for (const figure of await heads.nth(index).locator('.figure').all()) expect(await style(figure, 'color', 'font-variant-numeric')).toEqual([color('ink-muted'), 'tabular-nums']);
      }
      await expect(page.locator('ocu-pack-list .plan')).toHaveText(strings['pack-list.view.plan']);
      for (const found of await contrastOf(page, 'ocu-pack-list')) expect(found.ratio, found.text).toBeGreaterThanOrEqual(found.floor);
      expect(problems).toEqual([]);
    });

    test('1024: sentences and figures are 18 px or more and the labels shown are 16 px or more', async ({ page }) => {
      const problems = await open(page, '#/log');
      await page.locator('ocu-pack-list button').click();
      await expect(page.locator(LINES)).toHaveCount(SHIP_LINES + WAIT_LINES);
      for (const selector of ['ocu-pack-list .value', 'ocu-pack-list .plan', 'ocu-pack-list .group-head .name', 'ocu-pack-list .group-head .figure']) {
        for (const size of await sizeOf(page, selector)) expect(size, selector).toBeGreaterThanOrEqual(18);
      }
      const shown = await page.locator('ocu-pack-list .label').evaluateAll((nodes) => nodes.filter((node) => getComputedStyle(node).display !== 'none').map((node) => Number.parseFloat(getComputedStyle(node).fontSize)));
      expect(shown.length).toBeGreaterThan(0);
      for (const size of shown) expect(size).toBeGreaterThanOrEqual(16);
      expect(problems).toEqual([]);
    });

    test('1024: the entry a navigation carries opens its list and is scrolled to just below the sticky header, not under it', async ({ page }) => {
      const id = answer.data[0].id;
      await page.addInitScript((carried) => history.replaceState({ packList: carried }, ''), id);
      const problems = await open(page, '#/log');
      await expect(page.locator(LINES)).toHaveCount(SHIP_LINES + WAIT_LINES);
      await page.waitForFunction(() => window.scrollY > 0);
      const [header, entry] = [await box(page.locator('ocu-app-header')), await box(page.locator(`ocu-log-entry[data-entry="${id}"]`))];
      expect(entry.top, 'the carried entry stands below the header').toBeGreaterThanOrEqual(header.bottom);
      expect(entry.top - header.bottom, 'and it is the entry scrolled to').toBeLessThan(32);
      expect(problems).toEqual([]);
    });

    test('wide: the table shows its seven column heads in one head row, money and counts right-aligned in tabular numerals, the cell labels hidden, and nothing overflows', async ({ page }) => {
      await page.setViewportSize({ width: 1280, height: 900 });
      const problems = await open(page, '#/log/pack-list-wide');
      await expect(page.locator(LINES)).toHaveCount(SHIP_LINES + WAIT_LINES);
      const heads = page.locator('ocu-pack-list thead th');
      await expect(heads).toHaveCount(7);
      expect((await heads.allTextContents()).map((text) => text.trim())).toEqual([list.columns.store, list.columns.basket, list.columns.quantity, list.columns.requestedShipDate, list.columns.units, list.columns.revenue, list.columns.revenuePerUnit]);
      expect(await style(page.locator('ocu-pack-list thead'), 'display')).toEqual(['table-header-group']);
      expect(await style(heads.first(), 'background-color', 'color')).toEqual([color('canvas'), color('ink-muted')]);
      expect(new Set((await boxesOf(heads)).map((one) => Math.round(one.top))).size).toBe(1);
      expect(await style(page.locator(LINES).first().locator('td').first().locator('.label'), 'display')).toEqual(['none']);
      const first = page.locator(LINES).first().locator('td');
      for (const place of [2, 4, 5, 6]) expect(await style(first.nth(place), 'text-align', 'font-variant-numeric')).toEqual(['right', 'tabular-nums']);
      for (const place of [0, 1, 3]) expect((await style(first.nth(place), 'text-align'))[0]).not.toBe('right');
      const lines = await boxesOf(page.locator(LINES));
      expect(lines.every((one) => one.height < 80)).toBe(true);
      expect(await noOverflow(page)).toBe(true);
      const host = await box(page.locator('ocu-pack-list'));
      for (const one of await boxesOf(page.locator('ocu-pack-list td, ocu-pack-list th'))) expect(one.right).toBeLessThanOrEqual(host.right + 0.5);
      for (const size of await sizeOf(page, 'ocu-pack-list .value, ocu-pack-list .plan')) expect(size).toBeGreaterThanOrEqual(18);
      for (const size of await sizeOf(page, 'ocu-pack-list thead th')) expect(size).toBeGreaterThanOrEqual(16);
      for (const found of await contrastOf(page, 'ocu-pack-list')) expect(found.ratio, found.text).toBeGreaterThanOrEqual(found.floor);
      expect(problems).toEqual([]);
    });

    test('wide: at the width the container query names the list is a table whose cells each stand on one line, and just below it the lines stack', async ({ page }) => {
      await page.setViewportSize({ width: 1280, height: 900 });
      const problems = await open(page, '#/log/pack-list-wide');
      await expect(page.locator(LINES)).toHaveCount(SHIP_LINES + WAIT_LINES);
      const wideAt = async (rem: number): Promise<void> => {
        await page.locator('.wide').evaluate((node, value) => {
          (node as HTMLElement).style.width = `${value}rem`;
        }, rem);
      };
      await wideAt(TABLE_FROM_REM);
      expect(await style(page.locator('ocu-pack-list thead'), 'display')).toEqual(['table-header-group']);
      const oneLine = await page.locator('ocu-pack-list .value, ocu-pack-list thead th').evaluateAll((nodes) =>
        nodes.every((node) => {
          const computed = getComputedStyle(node);
          const padding = Number.parseFloat(computed.paddingTop) + Number.parseFloat(computed.paddingBottom);
          return (node as HTMLElement).getBoundingClientRect().height - padding <= Number.parseFloat(computed.lineHeight) * 1.5;
        }),
      );
      expect(oneLine).toBe(true);
      expect(await page.locator('ocu-pack-list').evaluate((host) => host.scrollWidth <= host.clientWidth)).toBe(true);
      await wideAt(TABLE_FROM_REM - 0.5);
      expect(await style(page.locator('ocu-pack-list thead'), 'display')).toEqual(['none']);
      expect(problems).toEqual([]);
    });
  });
}

// The decision log at phone width: no entry has a word drawn on two lines, and the page does not scroll sideways (a guard: the log
// stacks below 40rem on its own).
test.describe('the decision log at phone width', () => {
  test.use({ viewport: { width: 1024, height: 900 }, timezoneId: 'America/New_York', locale: 'en-US' });

  for (const width of [390, 600]) {
    test(`phone width ${width}: the log's entries and an opened pack list keep whole words and do not scroll the page sideways`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      const problems = await open(page, '#/log');
      const control = page.locator('ocu-pack-list button');
      await control.first().waitFor();
      await control.click();
      await expect(page.locator(LINES)).toHaveCount(SHIP_LINES + WAIT_LINES);
      const entries = page.locator('ocu-log-entry');
      const count = await entries.count();
      expect(count).toBeGreaterThan(0);
      for (let at = 0; at < count; at += 1) expect(await wordsOnTwoLines(entries.nth(at)), `entry ${at} at ${width} px`).toEqual([]);
      expect(await noOverflow(page)).toBe(true);
      expect(problems).toEqual([]);
    });
  }
});

// The log entry that names the product's issue, at phone width, with an id of 36 characters: the line is there on that entry only,
// whole words only (a break after a hyphen is a word break), and the page does not scroll sideways.
test.describe('the decision log issue line at phone width', () => {
  test.use({ viewport: { width: 1024, height: 900 }, timezoneId: 'America/New_York', locale: 'en-US' });
  const GUID = 'F83D469A-F507-11F1-97EE-52C4903992DA';

  for (const width of [390, 600]) {
    test(`phone width issue ${width}: the log entry's issue line keeps whole words and the page does not scroll sideways`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      const served = readExample('log', 'listLogEntries', 'newest-first') as { data: Array<{ decision: string | null; issueUid: string | null }> };
      const named = served.data.filter((entry) => entry.decision !== null);
      expect(named).toHaveLength(1);
      named[0].issueUid = GUID;
      const problems = await open(page, '#/log', served);
      const lines = page.locator('ocu-log-entry .what > .issue');
      await expect(lines).toHaveCount(1);
      await expect(lines).toHaveText(strings['log.entry.issue'].replace('{issue}', GUID));
      const entries = page.locator('ocu-log-entry');
      const count = await entries.count();
      for (let at = 0; at < count; at += 1) expect(await wordsOnTwoLines(entries.nth(at)), `entry ${at} at ${width} px`).toEqual([]);
      expect(await noOverflow(page)).toBe(true);
      expect(problems).toEqual([]);
    });
  }
});
