import fs from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { gridSpans } from '../src/app/kpi/grid-spans';
import { strings } from '../src/generated/strings';
import { fill } from '../src/app/shell/text.pipe';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { HumidityState, KpiStub, HUMIDITY_KPI, humidityAnswers, humidityPlan } from './answers';
import { Instance, box, boxesOf, cells, contrastOf, designTokens, newInstance, style, stubInstance, watchProblems } from './stub';

// The humidity tile in Chromium, in light and in dark, on the KPI harness of the gallery build (dist-gallery/, address `?kpi`), which
// provides the tile's body: the API is stubbed through page.route (the KPI list of the seven step 1 tiles with the humidity tile
// last, and /v1/humidity for each state). It checks, for the live, the stale, the recorded-sample and the nothing states, the lines,
// pills (tone and colors) and fields each shows and the words that must not show (no "now" for stale or recorded data), that the tile
// takes a row of its own across the three columns, the contrast of its texts, the three terms of its definition, and the failure notice.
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

interface Opened {
  problems: string[];
  instance: Instance;
}

async function open(page: Page, state: HumidityState | 'failing', kpis: KpiStub[] = humidityPlan()): Promise<Opened> {
  const instance = newInstance({ features: ['kpis', 'humidity'] });
  const seen: Opened = { problems: watchProblems(page), instance };
  await stubInstance(page, instance);
  await page.route('**/ocudocket/api/v1/kpis', (route) =>
    route.fulfill({ contentType: 'application/json', body: JSON.stringify({ asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: instance.stateVersion, data: kpis }) }),
  );
  await page.route('**/ocudocket/api/v1/humidity', (route) => {
    if (state === 'failing') return route.fulfill({ status: 500, contentType: 'application/json', body: JSON.stringify({ code: 'internal', message: 'The call failed.' }) });
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify({ asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: instance.stateVersion, data: humidityAnswers[state] }) });
  });
  await page.goto(`${server.url}?kpi#/`);
  await page.locator('ocu-kpi-tile').first().waitFor();
  await page.locator('ocu-humidity-tile').waitFor();
  await expect(page.locator('ocu-humidity-tile .figure-line, ocu-humidity-tile .no-live, ocu-humidity-tile ocu-failure-notice').first()).toBeVisible();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return seen;
}

const tileOf = (page: Page) => page.locator('.grid > ocu-kpi-tile').last();
const bodyOf = (page: Page) => page.locator('ocu-humidity-tile');
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();
const TIME = /\d{1,2}:\d{2} (AM|PM)/;

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 } });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('a live reading shows the figure with "now", the forecast peak, and the Peak and Weather data from fields, with no pill', async ({ page }) => {
      const seen = await open(page, 'live');
      const body = bodyOf(page);
      expect(await body.locator('.figure-line').first().locator('span').allTextContents()).toEqual(['87%', strings['humidity.tile.now']]);
      expect(words(await body.locator('.peak-line').textContent())).toBe(fill(strings['humidity.tile.forecast-peak'], { value: '92%' }));
      const labels = await body.locator('ocu-clock-time .label').allTextContents();
      expect(labels).toEqual([strings['humidity.tile.peak'], strings['humidity.tile.data-from']]);
      for (const value of await body.locator('ocu-clock-time .value').allTextContents()) expect(value).toMatch(TIME);
      await expect(body.locator('ocu-status-pill')).toHaveCount(0);
      await expect(body.locator('.no-live')).toHaveCount(0);
      expect(await style(body.locator('.live-figure'), 'color')).toEqual([color('ink')]);
      expect(seen.problems).toEqual([]);
    });

    test('a stale reading shows the last reading with a warning pill and the Weather data from field, and never "now" or a peak', async ({ page }) => {
      const seen = await open(page, 'stale');
      const body = bodyOf(page);
      expect(words(await body.locator('.last-reading').textContent())).toBe(fill(strings['humidity.tile.last-reading'], { value: '87%' }));
      const pill = body.locator('ocu-status-pill');
      await expect(pill).toHaveCount(1);
      await expect(pill).toHaveAttribute('data-tone', 'warning');
      expect(words(await pill.textContent())).toBe(strings['humidity.tile.stale']);
      expect(await style(pill, 'background-color', 'color')).toEqual([color('warning-soft'), color('warning-ink')]);
      expect(await body.locator('ocu-clock-time .label').allTextContents()).toEqual([strings['humidity.tile.data-from']]);
      expect(words(await body.textContent())).not.toContain(strings['humidity.tile.now']);
      await expect(body.locator('.peak-line')).toHaveCount(0);
      await expect(body.locator('.live-now')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('the recorded sample alone shows the no-reading sentence, the sample with a neutral pill and the Weather data from field, and never "now"', async ({ page }) => {
      const seen = await open(page, 'recorded');
      const body = bodyOf(page);
      expect(words(await body.locator('.no-live').textContent())).toBe(strings['humidity.tile.no-live']);
      expect(await style(body.locator('.no-live'), 'color')).toEqual([color('ink-muted')]);
      expect(words(await body.locator('.recorded-sample').textContent())).toBe(fill(strings['humidity.tile.recorded-sample'], { value: '64%' }));
      const pill = body.locator('ocu-status-pill');
      await expect(pill).toHaveCount(1);
      await expect(pill).toHaveAttribute('data-tone', 'neutral');
      expect(words(await pill.textContent())).toBe(strings['humidity.tile.recorded']);
      expect(await style(pill, 'background-color')).toEqual([color('neutral-soft')]);
      expect(await body.locator('ocu-clock-time .label').allTextContents()).toEqual([strings['humidity.tile.data-from']]);
      expect(words(await body.textContent())).not.toContain(strings['humidity.tile.now']);
      await expect(body.locator('.peak-line')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('with the live feed switched off the tile says so in the muted color, and still shows the recorded sample with its neutral pill', async ({ page }) => {
      const seen = await open(page, 'recorded-off');
      const body = bodyOf(page);
      expect(words(await body.locator('.no-live').textContent())).toBe(strings['humidity.tile.no-live-off']);
      expect(words(await body.textContent())).not.toContain(strings['humidity.tile.no-live']);
      expect(await style(body.locator('.no-live'), 'color')).toEqual([color('ink-muted')]);
      expect(words(await body.locator('.recorded-sample').textContent())).toBe(fill(strings['humidity.tile.recorded-sample'], { value: '64%' }));
      const pill = body.locator('ocu-status-pill');
      await expect(pill).toHaveCount(1);
      await expect(pill).toHaveAttribute('data-tone', 'neutral');
      expect(await body.locator('ocu-clock-time .label').allTextContents()).toEqual([strings['humidity.tile.data-from']]);
      expect(seen.problems).toEqual([]);
    });

    test('with no reading at all the tile shows only the no-reading sentence', async ({ page }) => {
      const seen = await open(page, 'nothing');
      expect(words(await bodyOf(page).textContent())).toBe(strings['humidity.tile.no-live']);
      await expect(bodyOf(page).locator('ocu-status-pill')).toHaveCount(0);
      await expect(bodyOf(page).locator('ocu-clock-time')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('the humidity tile is last, on a row of its own across the three columns, with the other tiles as the span rule gives them', async ({ page }) => {
      const seen = await open(page, 'live');
      const found = await cells(page);
      expect(found).toHaveLength(7);
      expect(found.map((cell) => cell.span)).toEqual(gridSpans([false, false, false, false, true, false, false], [false, false, false, false, false, false, true]));
      expect(found.map((cell) => cell.span)).toEqual([1, 1, 1, 1, 2, 3, 3]);
      const last = found[6];
      expect(last.start).toBe(0);
      expect(found.filter((cell) => cell.top === last.top)).toHaveLength(1);
      expect(last.top).toBeGreaterThan(found[5].top);
      const grid = await box(page.locator('.grid'));
      const tile = await box(tileOf(page));
      expect(tile.width).toBeGreaterThan(grid.width - 2 * px('hairline') - 2);
      const names = await page.locator('.grid > ocu-kpi-tile .name').allTextContents();
      expect(names[6]).toBe(HUMIDITY_KPI.name);
      expect(seen.problems).toEqual([]);
    });

    test('the tile keeps its name, its figure body and its Definition, and the body sits between the name and the Definition', async ({ page }) => {
      const seen = await open(page, 'live');
      const name = await box(tileOf(page).locator(':scope > .name'));
      const body = await box(bodyOf(page));
      const definition = await box(tileOf(page).locator('ocu-in-place button'));
      expect(body.top).toBeGreaterThanOrEqual(name.bottom - 1);
      expect(definition.top).toBeGreaterThanOrEqual(body.bottom - 1);
      await expect(tileOf(page).locator('.figure-line').first()).toBeVisible();
      await expect(tileOf(page).locator(':scope > .figure-line')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('opening the Definition shows the three terms of the humidity KPI beside their texts', async ({ page }) => {
      const seen = await open(page, 'live');
      await tileOf(page).locator('ocu-in-place button').click();
      const definition = tileOf(page).locator('ocu-kpi-definition');
      await expect(definition).toHaveCount(1);
      expect(await definition.locator('dt').allTextContents()).toEqual([strings['kpis.definition.counted'], strings['kpis.definition.against'], strings['kpis.definition.left-out']]);
      expect(await definition.locator('dd').allTextContents()).toEqual([HUMIDITY_KPI.definition.counted, HUMIDITY_KPI.definition.against, HUMIDITY_KPI.definition.leftOut]);
      const term = await box(definition.locator('dt').first());
      const text = await box(definition.locator('dd').first());
      expect(text.left, 'a term stands beside its text in a full-row tile').toBeGreaterThan(term.right - 1);
      expect(seen.problems).toEqual([]);
    });

    for (const state of ['live', 'stale', 'recorded', 'recorded-off', 'nothing'] as const) {
      test(`every text of the ${state} tile has the contrast its size needs`, async ({ page }) => {
        const seen = await open(page, state);
        const found = await contrastOf(page, '.grid > ocu-kpi-tile:last-child');
        expect(found.length).toBeGreaterThan(2);
        for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        expect(seen.problems).toEqual([]);
      });
    }

    test('a failed humidity call shows the failure notice in the tile and nothing of the figure', async ({ page }) => {
      await open(page, 'failing');
      await page.locator('ocu-humidity-tile ocu-failure-notice').waitFor();
      await expect(bodyOf(page).locator('.figure-line')).toHaveCount(0);
      expect((await boxesOf(bodyOf(page).locator('ocu-failure-notice'))).length).toBe(1);
    });
  });
}
