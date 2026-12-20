import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { gridSpans } from '../src/app/kpi/grid-spans';
import { strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { KpiStub, plan, tile } from './answers';
import { Cell, Instance, box, boxesOf, cells, contrastOf, designTokens, newInstance, noSideways, style, stubInstance, watchProblems, wordsOnTwoLines } from './stub';

// The KPI tiles in Chromium, in light and in dark, on the KPI harness of the gallery build (dist-gallery/, address `?kpi`): the real
// root component with the KPI area in the home view's slot, the API stubbed through page.route. It checks the span rule on the
// plans of seven and eight tiles, a definition that grows its row and stacks its terms in a one-column tile, a clock-time part that
// wraps, the changed look and its fade, the colors, the contrast of every text, the touch size of "Definition", and that the page
// raises no error. Colors and sizes come from the DESIGN.md front matter.
const { colors, px } = designTokens();

let server: { url: string; close: () => Promise<void> };

test.beforeAll(async () => {
  const folder = path.resolve('dist-gallery');
  if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `npm run gallery`, which builds it first');
  server = await serveDist(folder);
});

test.afterAll(async () => {
  await server?.close();
});

const T = true;
const F = false;
const PLAN_8 = [F, F, F, F, F, T, F, F];
const PLAN_7 = [F, F, F, F, T, F, F];

interface Opened {
  problems: string[];
  instance: Instance;
  calls: { kpis: number };
}

async function open(page: Page, kpis: KpiStub[]): Promise<Opened> {
  const instance = newInstance({ features: ['kpis'] });
  const calls = { kpis: 0 };
  const seen: Opened = { problems: watchProblems(page), instance, calls };
  await stubInstance(page, instance);
  await page.route('**/ocudocket/api/v1/kpis', (route) => {
    calls.kpis += 1;
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify({ asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: instance.stateVersion, data: kpis }) });
  });
  await page.goto(`${server.url}?kpi#/`);
  await page.locator('ocu-kpi-tile').first().waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return seen;
}

/** The grid follows the span rule: starts and spans as the rule gives them, no empty cell, equal heights in a row, rows one under the other. */
function expectLaidOut(found: Cell[], wide: boolean[]): void {
  const spans = gridSpans(wide);
  expect(found.map((cell) => cell.span)).toEqual(spans);
  let used = 0;
  spans.forEach((span, at) => {
    expect(found[at].start, `tile ${at + 1} starts`).toBe(used);
    used = (used + span) % 3;
  });
  expect(used, 'the last row is full').toBe(0);
  const rows = new Map<number, Cell[]>();
  for (const cell of found) rows.set(cell.top, [...(rows.get(cell.top) ?? []), cell]);
  let nextTop: number | null = null;
  for (const [top, row] of [...rows.entries()].sort((a, b) => a[0] - b[0])) {
    expect(row.reduce((sum, cell) => sum + cell.span, 0), `the row at ${top} is full`).toBe(3);
    for (const cell of row) expect(Math.abs(cell.height - row[0].height), `the row at ${top} is as tall as its tallest tile`).toBeLessThan(1);
    if (nextTop !== null) expect(Math.abs(top - nextTop)).toBeLessThanOrEqual(1);
    nextTop = Math.round(top + row[0].height + px('hairline'));
  }
}

/** The box of the text itself, not of the element that holds it. */
const textBox = (locator: Locator): Promise<{ left: number; top: number }> =>
  locator.evaluate((element) => {
    const range = document.createRange();
    range.selectNodeContents(element);
    const rect = range.getBoundingClientRect();
    return { left: rect.left, top: rect.top };
  });

const tileAt = (page: Page, at: number) => page.locator('.grid > ocu-kpi-tile').nth(at);

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 } });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    for (const [name, wide] of [
      ['eight', PLAN_8],
      ['seven', PLAN_7],
    ] as const) {
      test(`the plan of ${name} tiles follows the span rule: starts and spans, no empty cell, every row as tall as its tallest tile, also with a definition open`, async ({ page }) => {
        const seen = await open(page, plan([...wide]));
        expectLaidOut(await cells(page), [...wide]);
        await tileAt(page, 0).locator('ocu-in-place button').click();
        await expect(page.locator('ocu-kpi-definition')).toHaveCount(1);
        expectLaidOut(await cells(page), [...wide]);
        expect(seen.problems).toEqual([]);
      });
    }

    test('a definition opened in a one-column tile grows its row, its neighbors grow with it, and its terms stand above their texts; in a wide tile they stand beside them', async ({ page }) => {
      const seen = await open(page, plan(PLAN_8));
      const before = await cells(page);
      const button = tileAt(page, 0).locator('ocu-in-place button');
      await expect(button).toHaveAttribute('aria-expanded', 'false');
      await button.click();
      await expect(button).toHaveAttribute('aria-expanded', 'true');
      const after = await cells(page);
      expect(after[0].height).toBeGreaterThan(before[0].height + 40);
      expect(after[1].height).toBeCloseTo(after[0].height, 0);
      expect(after[2].height).toBeCloseTo(after[0].height, 0);
      expect(after[3].top).toBeGreaterThan(before[3].top);
      const definitionBox = await box(tileAt(page, 0).locator('ocu-kpi-definition'));
      const tileBox = await box(tileAt(page, 0));
      expect(definitionBox.top).toBeGreaterThan((await box(button)).bottom - 1);
      expect(definitionBox.left).toBeGreaterThanOrEqual(tileBox.left);
      expect(definitionBox.right).toBeLessThanOrEqual(tileBox.right);
      const narrow = tileAt(page, 0).locator('ocu-kpi-definition');
      for (let at = 0; at < 3; at += 1) {
        const term = await box(narrow.locator('dt').nth(at));
        const text = await box(narrow.locator('dd').nth(at));
        expect(text.top, 'a stacked term stands above its text').toBeGreaterThanOrEqual(term.bottom - 1);
        expect(text.left).toBeCloseTo(term.left, 0);
      }
      expect(await narrow.locator('dt').allTextContents()).toEqual([strings['kpis.definition.counted'], strings['kpis.definition.against'], strings['kpis.definition.left-out']]);
      expect(await narrow.locator('dd').allTextContents()).toEqual(['K1: what is counted', 'K1: the date it is read against', 'K1: what is left out']);
      expect(await narrow.locator('.name').textContent()).toBe('Tile K1');

      await tileAt(page, 5).locator('ocu-in-place button').click();
      const wideBox = tileAt(page, 5).locator('ocu-kpi-definition');
      for (let at = 0; at < 3; at += 1) {
        const term = await box(wideBox.locator('dt').nth(at));
        const text = await box(wideBox.locator('dd').nth(at));
        expect(text.left, 'a term stands beside its text').toBeGreaterThan(term.right - 1);
        expect(Math.abs(text.top - term.top)).toBeLessThan(8);
      }
      expectLaidOut(await cells(page), PLAN_8);
      await button.click();
      await expect(page.locator('ocu-kpi-definition')).toHaveCount(1);
      expect(seen.problems).toEqual([]);
    });

    test('a clock-time part in a one-column tile wraps onto more than one line, and its row is as tall as that tile', async ({ page }) => {
      const seen = await open(page, plan(PLAN_8, { 1: { id: 'OcuZzClock', name: 'Clock tile' } }));
      const clock = tileAt(page, 1).locator('ocu-clock-time');
      await expect(clock).toHaveCount(1);
      const value = await box(clock.locator('.value'));
      const lineHeight = Number.parseFloat((await style(clock.locator('.value'), 'line-height'))[0]);
      expect(value.height).toBeGreaterThan(lineHeight * 1.5);
      const clockTile = await box(tileAt(page, 1));
      await expect(clock.locator('.value')).toBeVisible();
      expect(value.bottom).toBeLessThanOrEqual(clockTile.bottom);
      const found = await cells(page);
      expectLaidOut(found, PLAN_8);
      expect(found[0].height).toBeCloseTo(found[1].height, 0);
      expect(found[2].height).toBeCloseTo(found[1].height, 0);
      await tileAt(page, 1).locator('ocu-in-place button').click();
      expectLaidOut(await cells(page), PLAN_8);
      expect(seen.problems).toEqual([]);
    });

    test('the changed look is the highlight at once and none after 2.5 s, with the neutral Changed pill after the units and the text unmoved', async ({ page }) => {
      const seen = await open(page, plan(PLAN_8));
      const figure = tileAt(page, 0).locator('.figure-line .type-figure');
      const units = tileAt(page, 0).locator('.figure-line .type-body');
      const unitsBefore = await box(units);
      const textBefore = await textBox(figure);
      await page.evaluate(() => (window as unknown as { ocuKpiChanged: (ids: string[]) => void }).ocuKpiChanged(['K1', 'K6']));
      await expect(tileAt(page, 0).locator('ocu-status-pill')).toHaveText(strings['kpis.tile.changed']);
      const fill = await figure.evaluate((element) => getComputedStyle(element).backgroundColor);
      const wanted = color('highlight').match(/\d+/g)?.map(Number) ?? [];
      const seenFill = fill.match(/[\d.]+/g)?.map(Number) ?? [];
      expect(seenFill.slice(0, 3)).toEqual(wanted.slice(0, 3));
      expect(seenFill[3] ?? 1).toBeGreaterThan(0.5);
      expect(await style(figure, 'border-top-left-radius')).toEqual([`${px('6')}px`]);
      expect((await style(figure, 'padding-left', 'padding-top')).map(Number.parseFloat)).toEqual([px('6'), px('2')]);
      expect(Math.abs((await box(units)).left - unitsBefore.left)).toBeLessThan(0.5);
      const textAfter = await textBox(figure);
      expect(Math.abs(textAfter.top - textBefore.top) + Math.abs(textAfter.left - textBefore.left)).toBeLessThan(0.5);
      const pill = tileAt(page, 0).locator('ocu-status-pill');
      expect(await style(pill, 'background-color')).toEqual([color('neutral-soft')]);
      await expect(pill).toHaveAttribute('data-tone', 'neutral');
      const [pillBox, unitsBox] = [await box(pill), await box(units)];
      expect(pillBox.left >= unitsBox.right - 0.5 || pillBox.top >= unitsBox.bottom - 1, 'the pill follows the units, on their line or the next').toBe(true);
      await expect(tileAt(page, 5).locator('.row .kpi-tile-changed')).toHaveCount(6);
      await page.waitForTimeout(2500);
      expect(await style(figure, 'background-color')).toEqual(['rgba(0, 0, 0, 0)']);
      await expect(pill).toBeVisible();
      await page.evaluate(() => (window as unknown as { ocuKpiChanged: (ids: string[]) => void }).ocuKpiChanged([]));
      await expect(page.locator('ocu-status-pill')).toHaveCount(0);
      await expect(page.locator('.kpi-tile-changed')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('with reduced motion the changed figure has no fill at all and the pill stays', async ({ page }) => {
      await page.emulateMedia({ reducedMotion: 'reduce' });
      const seen = await open(page, plan(PLAN_8));
      await page.evaluate(() => (window as unknown as { ocuKpiChanged: (ids: string[]) => void }).ocuKpiChanged(['K1']));
      const figure = tileAt(page, 0).locator('.figure-line .type-figure');
      await expect(tileAt(page, 0).locator('ocu-status-pill')).toHaveText(strings['kpis.tile.changed']);
      expect(await style(figure, 'background-color')).toEqual(['rgba(0, 0, 0, 0)']);
      expect(seen.problems).toEqual([]);
    });

    test('the computed colors are the tokens: tile surface, grid lines, muted name, ink figure and units, action-ink link, canvas definition with a line border', async ({ page }) => {
      const seen = await open(page, plan(PLAN_7, { 0: { setting: 'The test minimum is 21 days.' } }));
      await tileAt(page, 0).locator('ocu-in-place button').click();
      const grid = page.locator('.grid');
      expect(await style(grid, 'background-color', 'border-top-color', 'border-top-width', 'border-top-left-radius', 'column-gap', 'row-gap', 'grid-template-columns')).toEqual([
        color('line'),
        color('line'),
        `${px('hairline')}px`,
        `${px('12')}px`,
        `${px('hairline')}px`,
        `${px('hairline')}px`,
        expect.stringMatching(/^[\d.]+px [\d.]+px [\d.]+px$/),
      ]);
      const first = tileAt(page, 0);
      expect(await style(first, 'background-color')).toEqual([color('surface')]);
      expect((await style(first, 'padding-top', 'padding-left', 'padding-bottom')).map(Number.parseFloat)).toEqual([px('16'), px('20'), px('4')]);
      expect(await style(first.locator(':scope > .name'), 'color')).toEqual([color('ink-muted')]);
      expect(await style(first.locator(':scope > .setting'), 'color')).toEqual([color('ink-muted')]);
      expect(await style(first.locator('.type-figure'), 'color')).toEqual([color('ink')]);
      expect(await style(first.locator('.figure-line .type-body'), 'color')).toEqual([color('ink')]);
      expect(await style(first.locator('ocu-in-place button'), 'color')).toEqual([color('action-ink')]);
      const box_ = first.locator('ocu-kpi-definition .box');
      expect(await style(box_, 'background-color', 'border-top-color', 'border-left-color', 'border-left-width', 'border-top-left-radius')).toEqual([color('canvas'), color('line'), color('line'), `${px('hairline')}px`, `${px('6')}px`]);
      expect(await style(page.locator('h2'), 'color', 'font-size')).toEqual([color('ink'), '24px']);
      expect(seen.problems).toEqual([]);
    });

    test('every text of the grid has the contrast its size needs, with definitions open and with the changed look', async ({ page }) => {
      const seen = await open(page, plan(PLAN_8, { 0: { setting: 'The test minimum is 21 days.' } }));
      const buttons = page.locator('.grid ocu-in-place button');
      for (let at = 0; at < (await buttons.count()); at += 1) await buttons.nth(at).click();
      await page.evaluate(() => (window as unknown as { ocuKpiChanged: (ids: string[]) => void }).ocuKpiChanged(['K1']));
      await page.waitForTimeout(2500);
      const found = await contrastOf(page, '.grid');
      expect(found.length).toBeGreaterThan(50);
      for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect(seen.problems).toEqual([]);
    });

    test('every "Definition" control is at least 44 by 44, shows its word at the label size and has focus ring on the keyboard', async ({ page }) => {
      const seen = await open(page, plan(PLAN_8));
      const buttons = page.locator('.grid ocu-in-place button');
      expect(await buttons.count()).toBe(8);
      for (let at = 0; at < 8; at += 1) {
        const size = await box(buttons.nth(at));
        expect(size.height).toBeGreaterThanOrEqual(px('touch-min'));
        expect(size.width).toBeGreaterThanOrEqual(px('touch-min'));
        await expect(buttons.nth(at)).toHaveText(strings['kpis.tile.definition']);
      }
      expect((await style(buttons.first(), 'font-size', 'font-weight')).map(Number.parseFloat)).toEqual([16, 600]);
      const last = buttons.last();
      await page.keyboard.press('Tab');
      await last.focus();
      const ring = (await style(last, 'outline-width', 'outline-offset', 'outline-style')).map((value) => (value === 'solid' ? 0 : Number.parseFloat(value)));
      const gridBox = await box(page.locator('.grid'));
      const lastBox = await box(last);
      expect(ring[0] + ring[1], 'the focus ring has its size').toBe(px('focus-ring') + px('focus-offset'));
      expect(lastBox.bottom + ring[0] + ring[1], 'the ring of the last row is not cut by the grid').toBeLessThanOrEqual(gridBox.bottom - px('hairline') + 0.5);
      await buttons.first().focus();
      await page.keyboard.press('Enter');
      await expect(page.locator('ocu-kpi-definition')).toHaveCount(1);
      await page.keyboard.press('Space');
      await expect(page.locator('ocu-kpi-definition')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('the figure and its unit words stand on one line, the words after the figure', async ({ page }) => {
      const seen = await open(page, plan(PLAN_7));
      const figure = await box(tileAt(page, 0).locator('.figure-line .type-figure'));
      const units = await box(tileAt(page, 0).locator('.figure-line .type-body'));
      expect(units.left, 'the unit words follow the figure').toBeGreaterThan(figure.right - 0.5);
      expect(units.top < figure.bottom && units.bottom > figure.top, 'the figure and its unit words share one line').toBe(true);
      expect(seen.problems).toEqual([]);
    });

    test('a tile with no value shows its text alone', async ({ page }) => {
      const noValue = tile('K1', false, { figure: { text: strings['kpis.share.no-value'], value: '' } });
      const seen = await open(page, [noValue]);
      await expect(page.locator('.figure-line .type-figure')).toHaveCount(0);
      await expect(tileAt(page, 0).locator('.figure-line')).toHaveText(strings['kpis.share.no-value']);
      expectLaidOut(await cells(page), [F]);
      expect(seen.problems).toEqual([]);
    });

    test('the heading stands one section gap below the content above and 12 above the grid', async ({ page }) => {
      const seen = await open(page, plan(PLAN_7));
      const heading = page.locator('h2');
      await expect(heading).toHaveText(strings['kpis.grid.heading']);
      await expect(heading).toHaveClass(/type-display/);
      expect(await style(heading, 'font-family')).toEqual([expect.stringContaining('Montserrat')]);
      expect((await style(page.locator('.kpis'), 'margin-top'))[0]).toBe(`${px('section-gap')}px`);
      expect((await box(page.locator('.grid'))).top - (await box(heading)).bottom).toBeCloseTo(px('12'), 0);
      expect(seen.problems).toEqual([]);
    });
  });
}

// The grid at phone width: below 48rem it is one tile across, in served order, and a definition's terms stand above their texts; from
// 768 px it is three tracks with the span rule, and a wide tile's terms stand beside their texts.
const PHONE_WIDTHS = [390, 600];

test.describe('the KPI grid at phone width', () => {
  test.use({ viewport: { width: 1024, height: 900 } });

  for (const width of PHONE_WIDTHS) {
    test(`phone width ${width}: one tile per row, each as wide as the grid and in served order, no word broken, every figure on one line, every definition's terms above their texts`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      const seen = await open(page, plan([...PLAN_8]));
      const grid = page.locator('.grid');
      const buttons = page.locator('ocu-kpi-tile ocu-in-place button');
      for (let at = 0; at < 8; at += 1) await buttons.nth(at).click();
      await expect(page.locator('ocu-kpi-definition')).toHaveCount(8);
      const gridWidth = await grid.evaluate((element) => element.clientWidth);
      const tiles = await boxesOf(page.locator('.grid > ocu-kpi-tile'));
      expect(tiles).toHaveLength(8);
      tiles.forEach((one, at) => {
        expect.soft(Math.abs(one.width - gridWidth), `tile ${at + 1} is as wide as the grid`).toBeLessThanOrEqual(1);
        if (at > 0) expect.soft(one.top, `tile ${at + 1} stands under tile ${at}`).toBeGreaterThanOrEqual(tiles[at - 1].bottom - 1);
      });
      expect.soft(await wordsOnTwoLines(page.locator('ocu-kpi-grid')), 'no word of the KPI area on two lines').toEqual([]);
      const figures = await page.locator('.grid .type-figure').evaluateAll((nodes) =>
        nodes.map((node) => ({ text: node.textContent ?? '', height: node.getBoundingClientRect().height, line: Number.parseFloat(getComputedStyle(node).lineHeight) })),
      );
      expect(figures.length).toBeGreaterThan(0);
      for (const figure of figures) expect.soft(figure.height, `the figure "${figure.text}" is on one line`).toBeLessThanOrEqual(figure.line * 1.5);
      const definitions = page.locator('ocu-kpi-definition');
      let checked = 0;
      for (let at = 0; at < 8; at += 1) {
        const terms = definitions.nth(at).locator('.term');
        for (let term = 0; term < (await terms.count()); term += 1) {
          checked += 1;
          const [name, text] = [await box(terms.nth(term).locator('dt')), await box(terms.nth(term).locator('dd'))];
          expect.soft(text.top, `definition ${at + 1}, term ${term + 1}: the text stands under its term`).toBeGreaterThanOrEqual(name.bottom - 1);
        }
      }
      expect(checked, 'some term is checked').toBeGreaterThanOrEqual(8);
      expect(await noSideways(page)).toBe(true);
      expect(seen.problems).toEqual([]);
    });
  }

  for (const width of [768, 1366]) {
    test(`phone width pin ${width}: the grid keeps three tracks and the span rule, and a wide tile's terms stand beside their texts`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      const seen = await open(page, plan([...PLAN_8]));
      expect((await style(page.locator('.grid'), 'grid-template-columns'))[0].split(' ')).toHaveLength(3);
      expectLaidOut(await cells(page), [...PLAN_8]);
      await tileAt(page, 5).locator('ocu-in-place button').click();
      const definition = tileAt(page, 5).locator('ocu-kpi-definition');
      await expect(definition.locator('dt')).toHaveCount(3);
      for (let at = 0; at < 3; at += 1) {
        const [term, text] = [await box(definition.locator('dt').nth(at)), await box(definition.locator('dd').nth(at))];
        expect(text.left, `term ${at + 1} stands beside its text`).toBeGreaterThan(term.right - 1);
      }
      expect(seen.problems).toEqual([]);
    });
  }
});
