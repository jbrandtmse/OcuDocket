import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { exampleOf, readContract } from '../tools/contract-examples.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { Instance, box, boxesOf, contrastOf, designTokens, newInstance, style, stubInstance, watchProblems } from './stub';

// The health view in Chromium, in light and in dark, on the feeds harness of the gallery build (dist-gallery/, address `?feeds`): the
// real root component with the feeds area's real route and the home view's "Other views" slot holding the warehouse's and the feeds
// area's real entries. The API is stubbed through page.route and answers the contract's own examples of contract/feeds.json (no
// attempt, no error, with errors) and a 500. It checks the sizes (values from 18 px, labels from 16 px, the title in display-lg, the
// name in body-strong, the empty line muted), the contrast of every text, the wrap of the readings at 600 px and at text of 200% with
// nothing cut or outside its container or the window, the entry last under "Other views" with the guide on and off and absent without
// the `feeds` feature, and the failure notice with its "Try again". Colors and sizes come from the DESIGN.md front matter; the catalog's
// words are read from the generated strings and the API's texts are pinned as served. A page error or a console error fails the test.
const { colors, typography } = designTokens();
const contract = readContract('feeds');
const served = (name: string): unknown => exampleOf(contract, 'getFeeds', name);
const STATES = ['no-attempt', 'no-error', 'with-errors'] as const;
type State = (typeof STATES)[number];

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
  calls: { feeds: number };
}

/** Stubs the instance with `features` and the feeds call with `answer(call)`, opens `address` of the feeds harness and waits for the fonts. */
async function open(page: Page, address: string, answer: (call: number) => { status: number; body: unknown }, features = ['status', 'kpis', 'feeds']): Promise<Opened> {
  const instance = newInstance({ features });
  const seen: Opened = { problems: watchProblems(page), instance, calls: { feeds: 0 } };
  await stubInstance(page, instance);
  await page.route('**/ocudocket/api/v1/feeds', (route) => {
    seen.calls.feeds += 1;
    const { status, body } = answer(seen.calls.feeds);
    return route.fulfill({ status, contentType: 'application/json', body: JSON.stringify(body) });
  });
  await page.goto(`${server.url}?feeds${address}`);
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return seen;
}

const ok = (state: State) => () => ({ status: 200, body: served(state) });
const data = (state: State): { name: string; countingSince: string; attempts: { text: string }; errors: { text: string }; types: Array<{ name: string; count: { text: string } }>; emptyLine: string | null } =>
  (served(state) as { data: never }).data;

const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();
const ROW = 'ocu-health-view .row';
const readingsOf = async (page: Page): Promise<string[][]> =>
  page.locator('ocu-health-view .reading').evaluateAll((nodes) => nodes.map((node) => Array.from(node.querySelectorAll('span')).map((span) => (span.textContent ?? '').replace(/\s+/g, ' ').trim())));

/** The number of lines the readings stand on: the distinct tops of their boxes. */
const linesOf = async (locator: Locator): Promise<number> => new Set((await boxesOf(locator)).map((one) => Math.round(one.top))).size;

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 }, timezoneId: 'America/New_York', locale: 'en-US' });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    for (const state of STATES) {
      test(`${state}: the title in display-lg, the name in body-strong, labels from 16 px over values from 18 px, one row in one container on the surface, and every text has its contrast`, async ({ page }) => {
        const seen = await open(page, '#/feeds', ok(state));
        await page.locator(ROW).waitFor();
        const answer = data(state);
        const title = page.locator('ocu-health-view h1');
        await expect(title).toHaveText(strings['feeds.view.title']);
        expect(await style(title, 'font-size', 'font-weight', 'line-height', 'color')).toEqual([typography['display-lg'].fontSize, typography['display-lg'].fontWeight, typography['display-lg'].lineHeight, color('ink')]);
        await expect(page.locator('ocu-health-view ocu-back-link')).toContainText(strings['shell.view.home']);
        await expect(page.locator('ocu-health-view .box')).toHaveCount(1);
        await expect(page.locator(ROW)).toHaveCount(1);
        const name = page.locator('ocu-health-view .name');
        await expect(name).toHaveText(answer.name);
        expect(await style(name, 'font-size', 'font-weight', 'line-height', 'color')).toEqual([typography['body-strong'].fontSize, typography['body-strong'].fontWeight, typography['body-strong'].lineHeight, color('ink')]);
        const readings = await readingsOf(page);
        expect(readings.slice(0, 3).map((reading) => reading[0])).toEqual([strings['feeds.view.counting-since'], strings['feeds.view.attempts'], strings['feeds.view.errors']]);
        expect(readings[0][1]).toMatch(/^\w+day, \w+ \d+, \d{4}, \d{1,2}:\d{2} (AM|PM) \w+$/);
        expect([readings[1][1], readings[2][1]]).toEqual([answer.attempts.text, answer.errors.text]);
        expect(readings.slice(3)).toEqual(answer.types.map((type) => [type.name, type.count.text]));
        for (const value of await page.locator('ocu-health-view .value').all()) {
          expect(Number.parseFloat((await style(value, 'font-size'))[0])).toBeGreaterThanOrEqual(18);
          expect(await style(value, 'color', 'font-weight', 'font-variant-numeric')).toEqual([color('ink'), typography['body'].fontWeight, 'tabular-nums']);
        }
        for (const label of await page.locator('ocu-health-view .label').all()) {
          expect(Number.parseFloat((await style(label, 'font-size'))[0])).toBeGreaterThanOrEqual(16);
          expect(await style(label, 'color')).toEqual([color('ink-muted')]);
        }
        const empty = page.locator('ocu-health-view ocu-empty-state');
        if (answer.emptyLine === null) {
          await expect(empty).toHaveCount(0);
        } else {
          await expect(empty).toHaveCount(1);
          await expect(empty).toHaveText(answer.emptyLine);
          expect(await style(empty.locator('p'), 'color', 'font-size', 'font-weight')).toEqual([color('ink-muted'), typography['body'].fontSize, typography['body'].fontWeight]);
          await expect(page.locator('ocu-health-view table, ocu-health-view ul, ocu-health-view ol')).toHaveCount(0);
        }
        expect(await style(page.locator('ocu-health-view .box'), 'background-color', 'border-top-color')).toEqual([color('surface'), color('line')]);
        for (const found of await contrastOf(page, 'ocu-health-view')) expect(found.ratio, found.text).toBeGreaterThanOrEqual(found.floor);
        expect(seen.problems).toEqual([]);
      });
    }

    for (const [name, apply] of [
      ['600 px wide', async (page: Page) => page.setViewportSize({ width: 600, height: 768 })],
      ['text at 200%', async (page: Page) => page.addStyleTag({ content: 'html { font-size: 200%; }' })],
    ] as const) {
      test(`at ${name} the readings wrap onto more lines and no text is cut, outside its container or outside the window`, async ({ page }) => {
        const seen = await open(page, '#/feeds', ok('with-errors'));
        await page.locator(ROW).waitFor();
        const readings = page.locator('ocu-health-view .reading');
        const before = await linesOf(readings);
        await apply(page);
        await expect.poll(() => linesOf(readings), { message: 'the readings wrap' }).toBeGreaterThan(before);
        const container = await box(page.locator('ocu-health-view .box'));
        const width = await page.evaluate(() => document.documentElement.clientWidth);
        for (const selector of ['.name', '.reading', '.reading .label', '.reading .value']) {
          for (const one of await boxesOf(page.locator(`ocu-health-view ${selector}`))) {
            expect(one.left, selector).toBeGreaterThanOrEqual(container.left - 0.5);
            expect(one.right, selector).toBeLessThanOrEqual(container.right + 0.5);
            expect(one.right, selector).toBeLessThanOrEqual(width + 0.5);
          }
        }
        expect(container.right).toBeLessThanOrEqual(width + 0.5);
        expect(await page.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth)).toBe(true);
        expect(await page.locator('ocu-health-view .row').evaluate((row) => row.scrollWidth <= row.clientWidth + 1)).toBe(true);
        for (const found of await contrastOf(page, 'ocu-health-view')) expect(found.ratio, found.text).toBeGreaterThanOrEqual(found.floor);
        expect(seen.problems).toEqual([]);
      });
    }

    test('a failed first call shows the failure notice and no row, and "Try again" calls once more and shows the row', async ({ page }) => {
      const seen = await open(page, '#/feeds', (call) => (call === 1 ? { status: 500, body: { code: 'internal', message: 'The call failed.' } } : { status: 200, body: served('with-errors') }));
      const notice = page.locator('ocu-health-view ocu-failure-notice');
      await notice.waitFor();
      await expect(page.locator(ROW)).toHaveCount(0);
      await expect(page.locator('ocu-health-view ocu-progress-line')).toHaveCount(0);
      expect(seen.calls.feeds).toBe(1);
      await notice.getByRole('button', { name: strings['shell.failure.try-again'] }).click();
      await page.locator(ROW).waitFor();
      expect(seen.calls.feeds).toBe(2);
      await expect(notice).toHaveCount(0);
      expect((await readingsOf(page)).slice(3)).toEqual(data('with-errors').types.map((type) => [type.name, type.count.text]));
      expect(seen.problems.filter((problem) => !problem.includes('status of 500'))).toEqual([]);
    });

    test('a pending call stands one progress line where the container will be', async ({ page }) => {
      const instance = newInstance({ features: ['status', 'kpis', 'feeds'] });
      const problems = watchProblems(page);
      await stubInstance(page, instance);
      await page.route('**/ocudocket/api/v1/feeds', () => undefined);
      await page.goto(`${server.url}?feeds#/feeds`);
      await expect(page.locator('ocu-health-view ocu-progress-line')).toHaveText(strings['feeds.view.loading']);
      await expect(page.locator('ocu-health-view .box')).toHaveCount(0);
      expect(problems).toEqual([]);
    });

    for (const guide of [true, false]) {
      test(`"Data feed health" is the last entry under "Other views", after "Dashboards", with the guide ${guide ? 'on' : 'off'}, and its link opens the view`, async ({ page }) => {
        const seen = await open(page, '#/', ok('with-errors'));
        await page.locator('ocu-view-entries a').first().waitFor();
        await page.evaluate((on) => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(on), guide);
        await expect(page.locator('ocu-view-entries h2')).toHaveText(strings['views.list.heading']);
        const links = page.locator('ocu-view-entries a');
        expect((await links.allTextContents()).map(words)).toEqual([`${strings['warehouse.dashboards.entry']} ${strings['views.entry.new-tab']}`, strings['feeds.view.title']]);
        const [dashboards, feeds] = await boxesOf(links);
        expect(feeds.top).toBeGreaterThanOrEqual(dashboards.top);
        await links.last().click();
        await page.locator(ROW).waitFor();
        expect(new URL(page.url()).hash).toBe('#/feeds');
        await expect(page.locator('ocu-health-view h1')).toHaveText(strings['feeds.view.title']);
        expect(seen.problems).toEqual([]);
      });
    }

    test('without the feeds feature there is no entry, no disabled control and no empty cell, and the address falls to the home view with banner 3', async ({ page }) => {
      const seen = await open(page, '#/', ok('with-errors'), ['status', 'kpis']);
      await page.locator('ocu-view-entries a').first().waitFor();
      await expect(page.locator('ocu-view-entries h2')).toHaveText(strings['views.list.heading']);
      const links = page.locator('ocu-view-entries a');
      expect((await links.allTextContents()).map(words)).toEqual([`${strings['warehouse.dashboards.entry']} ${strings['views.entry.new-tab']}`]);
      await expect(page.locator('ocu-view-entries .cell')).toHaveCount(1);
      await expect(page.locator('ocu-view-entries [disabled], ocu-view-entries [aria-disabled="true"]')).toHaveCount(0);
      const [cell, list] = [await box(page.locator('ocu-view-entries .cell')), await box(page.locator('ocu-view-entries .list'))];
      expect(list.height).toBeLessThanOrEqual(cell.height + 0.5);
      await page.goto(`${server.url}?feeds#/feeds`);
      await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.not-available']);
      await page.locator('ocu-home').waitFor({ state: 'attached' });
      expect(new URL(page.url()).hash).toBe('#/');
      await expect(page.locator('ocu-health-view')).toHaveCount(0);
      expect(seen.calls.feeds).toBe(0);
      expect(seen.problems).toEqual([]);
    });
  });
}
