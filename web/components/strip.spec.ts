import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { confirmAnswers, decisionLists, pressAnswers, readContract, rowsAnswers, stripAnswers } from '../tools/contract-examples.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { humidityAnswers } from './answers';
import { Instance, box, contrastOf, designTokens, newInstance, noSideways, style, stubInstance, watchProblems, wordsOnTwoLines } from './stub';

// "To do and watch" in Chromium at 1024 by 768, in light and in dark, on the decisions harness of the gallery build (dist-gallery/,
// address `?decisions`): the real root component with the decision count, the decision list and the strip. The API is stubbed through
// page.route: the decision list is the must-ship example, and the strip and its rows answer the fixtures of
// web/tools/contract-examples.mjs, the contract's own examples and the spreads of them. It checks the place of the strip under the
// list, its container, the three column widths, the colors of every pill, the 44 px of the action line, the link and Confirm, the
// opening of a job's rows by the link and by the row (bare, under the action line), every state of the rows, the width sweep with the
// guide hidden, and the contrast of every text. Confirm is checked from its step to its result, on the same page: the step's order,
// focus and 44 px buttons, the progress line in the action line's box and its one reword, the notice above the action line and the
// confirmed pill, the notice alone in the place of a job that left, the failed, refused and no-answer states, and the narrow widths. Colors and sizes come from the DESIGN.md front matter; the catalog's words are read
// from the generated strings and the API's texts are pinned as served. A page error or a console error fails the test.
const { colors, px } = designTokens();
const ZONE = 'America/New_York';
const strips = stripAnswers(readContract('strip'));
const rows = rowsAnswers(readContract('decisions'), readContract('strip'));
const lists = decisionLists(readContract('decisions'));
const confirms = confirmAnswers(readContract('strip'));
const presses = pressAnswers(readContract('decisions'));
type StripName = keyof typeof strips;

const JOB = 'remove-expired-stock__all';
const LIST = 'pack-first-list__all';
const FEATURES = ['status', 'decisions', 'strip', 'kpis', 'lots/next-expiring', 'humidity'];
const FIGURES_COLUMN = 372;
const RELATIVE = /\b(today|tomorrow|now)\b/i;
const SAMPLE = 'This warning comes from a recorded sample and shows how a storm warning reads, not a storm ahead.';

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
  calls: { strip: number; rows: string[]; confirm: unknown[]; humidity: number };
}

interface Options {
  /** The uid the "Next step" marker names; the default names none. */
  next?: string | null;
  /** The strip call answers with a server error. */
  stripFails?: boolean;
  /** The rows call answers with a server error. */
  rowsFail?: boolean;
  changesStopped?: boolean;
  guide?: boolean;
  /** The strip call answers only when this settles; the strip's rows are not waited for. */
  hold?: Promise<void>;
  /** The features the status lists; the default is FEATURES. Without `strip` the strip is not waited for. */
  features?: string[];
}

/** Opens the decisions harness with the API answering `served` for the strip, and waits for the strip to be drawn. */
async function open(page: Page, served: unknown = strips.mustShip, options: Options = {}): Promise<Opened> {
  const features = options.features ?? FEATURES;
  const instance = newInstance({ features, changesStopped: options.changesStopped ?? false });
  const calls = { strip: 0, rows: [] as string[], confirm: [] as unknown[], humidity: 0 };
  const seen: Opened = { problems: watchProblems(page), instance, calls };
  await stubInstance(page, instance);
  await page.route('**/ocudocket/api/v1/decisions', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify(lists.mustShip) }));
  await page.route('**/ocudocket/api/v1/strip', async (route) => {
    calls.strip += 1;
    await options.hold;
    if (options.stripFails === true) return route.fulfill({ status: 500, contentType: 'application/json', body: JSON.stringify({ code: 'internal', message: 'x' }) });
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify(served) });
  });
  // The strip asks for no humidity; a call here is counted, and answers a live reading with no live warning.
  await page.route('**/ocudocket/api/v1/humidity', (route) => {
    calls.humidity += 1;
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify({ asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: instance.stateVersion, data: humidityAnswers.live }) });
  });
  await page.route('**/ocudocket/api/v1/strip/*/rows', (route) => {
    calls.rows.push(decodeURIComponent(new URL(route.request().url()).pathname.split('/').at(-2) ?? ''));
    if (options.rowsFail === true) return route.fulfill({ status: 500, contentType: 'application/json', body: JSON.stringify({ code: 'internal', message: 'x' }) });
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify(rows.jobRows) });
  });
  await page.goto(`${server.url}?decisions#/`);
  await page.locator('ocu-decision-count h1').waitFor();
  if (features.includes('strip')) await page.locator('ocu-todo-strip h2').waitFor();
  else await page.locator('ocu-decision-list .list').waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  const next = options.next === undefined ? null : options.next;
  await page.evaluate(([uid, on]) => {
    const hooks = window as unknown as { ocuNextStep: (uid: string | null) => void; ocuGuide: (on: boolean) => void };
    hooks.ocuNextStep(uid as string | null);
    hooks.ocuGuide(on as boolean);
  }, [next, options.guide ?? true] as const);
  if (options.stripFails !== true && options.hold === undefined && features.includes('strip')) await page.locator('ocu-todo-strip .rows > :not(ocu-status)').first().waitFor();
  await drawn(page);
  return seen;
}

/** Waits until the page has drawn what the last change did. */
const drawn = (page: Page): Promise<unknown> => page.evaluate(() => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))));

const jobRow = (page: Page, uid: string): Locator => page.locator('ocu-job-row').filter({ has: page.locator(`[aria-controls="job-rows-${uid}"]`) });
const link = (row: Locator): Locator => row.locator('ocu-figure-link button');
const confirmButton = (row: Locator): Locator => row.locator('ocu-button-secondary.side button');
/** The job's row by its title: unlike `jobRow` it stands while the progress line replaces the action line, and after the job failed. */
const confirmRow = (page: Page): Locator => page.locator('ocu-job-row').filter({ hasText: 'Remove expired stock' });
const stepOf = (page: Page): Locator => page.locator('ocu-large-amount-step dialog');
const FEATURES_WITH_LOG = [...FEATURES, 'log'];

/** The Confirm call answers `body` with `status` once `hold` settles, and the bodies it was sent are recorded. */
async function answerConfirm(page: Page, seen: Opened, body: unknown, status = 200, hold?: Promise<void>): Promise<void> {
  await page.route('**/ocudocket/api/v1/strip/*/confirm', async (route) => {
    seen.calls.confirm.push(route.request().postDataJSON());
    await hold;
    return route.fulfill({ status, contentType: 'application/json', body: JSON.stringify(body) });
  });
}

/** From now on the strip call answers `name`, and the next status answer carries `version`. */
async function serveStrip(page: Page, seen: Opened, name: StripName, version: string): Promise<void> {
  await page.route('**/ocudocket/api/v1/strip', (route) => {
    seen.calls.strip += 1;
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify(strips[name]) });
  });
  seen.instance.stateVersion = version;
}

/** Presses Confirm on the job and agrees in the step. */
async function confirmAndAgree(page: Page): Promise<void> {
  await confirmButton(confirmRow(page)).click();
  await stepOf(page).locator('ocu-button-primary button').click();
}

/** The contrast of every text under the selector meets its floor. */
async function expectContrast(page: Page, selector: string, label: string): Promise<void> {
  const found = await contrastOf(page, selector);
  expect(found.length, label).toBeGreaterThan(0);
  for (const item of found) expect(item.ratio, `"${item.text}", ${label}`).toBeGreaterThanOrEqual(item.floor);
}
const warnings = (page: Page): Locator => page.locator('ocu-warning-row');
/** The problems that are not the browser's note of the server error a test caused on purpose. */
const unexpected = (problems: string[]): string[] => problems.filter((problem) => !problem.includes('Failed to load resource'));

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 }, timezoneId: ZONE, locale: 'en-US' });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('the strip stands below the list, never beside it: the title one section gap under the list and 12 above the container, which has the surface, a line border, the large radius and a hairline between rows', async ({ page }) => {
      const seen = await open(page);
      const [list, title, container] = [await box(page.locator('ocu-decision-list .list')), await box(page.locator('ocu-todo-strip h2')), await box(page.locator('ocu-todo-strip .rows'))];
      expect(title.top - list.bottom).toBeCloseTo(px('section-gap'), 0);
      expect(title.left).toBeCloseTo(list.left, 0);
      expect(container.left).toBeCloseTo(list.left, 0);
      expect(container.width).toBeCloseTo(list.width, 0);
      expect(container.top - title.bottom).toBeCloseTo(px('12'), 0);
      await expect(page.locator('ocu-todo-strip h2')).toHaveText(strings['strip.todo.title']);
      expect(await style(page.locator('ocu-todo-strip h2'), 'font-size', 'font-weight', 'line-height', 'color')).toEqual(['24px', '700', '32px', color('ink')]);
      expect(await style(page.locator('ocu-todo-strip .rows'), 'background-color', 'border-top-width', 'border-top-color', 'border-top-left-radius')).toEqual([color('surface'), '1px', color('line'), `${px('12')}px`]);
      const children = page.locator('ocu-todo-strip .rows > *');
      await expect(children).toHaveCount(4);
      expect(await children.evaluateAll((elements) => elements.map((element) => element.tagName.toLowerCase()))).toEqual(['ocu-status', 'ocu-job-row', 'ocu-job-row', 'ocu-warning-row']);
      const dividers = await children.evaluateAll((elements) => elements.map((element) => [getComputedStyle(element).borderBottomWidth, getComputedStyle(element).borderBottomColor]));
      expect(dividers.slice(1)).toEqual([['1px', color('line')], ['1px', color('line')], ['0px', dividers[3][1]]]);
      expect(seen.problems).toEqual([]);
    });

    test('the job row, the list row and the warning row hold DESIGN columns: 116 and 372 for a job, 116 and 348 for a warning, and the figures column is 372 wide', async ({ page }) => {
      const seen = await open(page);
      for (const uid of [JOB, LIST]) {
        const columns = await jobRow(page, uid).evaluate((element) => getComputedStyle(element).gridTemplateColumns.split(' ').map(Number.parseFloat));
        expect(columns[0], uid).toBe(px('kind-column'));
        expect(columns[2], uid).toBe(FIGURES_COLUMN);
        expect((await box(jobRow(page, uid).locator('.figures'))).width, uid).toBeCloseTo(FIGURES_COLUMN, 0);
      }
      const warning = await warnings(page).first().evaluate((element) => getComputedStyle(element).gridTemplateColumns.split(' ').map(Number.parseFloat));
      expect([warning[0], warning[2]]).toEqual([px('kind-column'), px('note-column')]);
      expect(seen.problems).toEqual([]);
    });

    test('the closed job row: the Job pill, the title in body-strong, the figures, the muted sentence, the link and Confirm, an action line of at least 44 px, and no chevron', async ({ page }) => {
      const seen = await open(page);
      const row = jobRow(page, JOB);
      const kind = row.locator('.kind ocu-status-pill');
      await expect(kind).toHaveText(strings['strip.pill.job']);
      expect(await style(kind, 'background-color', 'color')).toEqual([color('neutral-soft'), color('ink')]);
      expect(await style(row.locator('.title'), 'font-size', 'font-weight', 'color')).toEqual(['18px', '600', color('ink')]);
      await expect(row.locator('.title')).toHaveText('Remove expired stock');
      await expect(row.locator('.figures')).toHaveText('7 lots \u00b7 3,325 units \u00b7 $19,302.50');
      await expect(row.locator('.sentence')).toHaveText('1 packaging lot is left out.');
      expect(await style(row.locator('.sentence'), 'color')).toEqual([color('ink-muted')]);
      await expect(link(row)).toHaveText('See the lots');
      await expect(link(row)).toHaveAttribute('aria-expanded', 'false');
      await expect(confirmButton(row)).toHaveText(strings['strip.job.confirm']);
      await expect(row.locator('ocu-icon')).toHaveCount(0);
      const action = await box(row.locator('.action-line'));
      expect(action.height).toBeGreaterThanOrEqual(px('touch-min'));
      for (const target of [link(row), confirmButton(row)]) {
        const size = await box(target);
        expect(size.height).toBeGreaterThanOrEqual(px('touch-min'));
        expect(size.width).toBeGreaterThanOrEqual(px('touch-min'));
      }
      const [figures, confirm] = [await box(row.locator('.figures')), await box(confirmButton(row))];
      expect(confirm.right).toBeLessThanOrEqual(figures.right + 0.5);
      // Closed, the row ends 12 px under its action line, then its hairline divider: the closed rows take no grid row of their own.
      expect((await box(row)).bottom - action.bottom).toBeCloseTo(px('12') + px('hairline'), 0);
      expect(await style(row, 'cursor')).toEqual(['pointer']);
      expect(seen.problems).toEqual([]);
    });

    test('the pack-first list: the List pill, its served words, the link, and no Confirm and nothing in its place', async ({ page }) => {
      const seen = await open(page);
      const row = jobRow(page, LIST);
      await expect(row.locator('.kind ocu-status-pill')).toHaveText(strings['strip.pill.list']);
      await expect(row.locator('.title')).toHaveText('Pack these lots first this week');
      await expect(row.locator('.figures')).toHaveText('5 lots \u00b7 4,457 units \u00b7 $28,178.00');
      await expect(row.locator('.sentence')).toHaveText("This week's need is expected to use 308 of these units.");
      await expect(row.locator('ocu-button-secondary, .side')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('a job opens by the link and by a press on the row: one rows call each, the rows bare under the action line across the whole row with a top hairline, and a second press closes them', async ({ page }) => {
      const seen = await open(page);
      const row = jobRow(page, JOB);
      await link(row).click();
      await expect(row.locator('table')).toBeVisible();
      expect(seen.calls.rows).toEqual([JOB]);
      await expect(link(row)).toHaveAttribute('aria-expanded', 'true');
      const region = row.locator('.region');
      await expect(link(row)).toHaveAttribute('aria-controls', (await region.getAttribute('id')) ?? '');
      expect(await style(row.locator('.box'), 'border-top-width', 'border-top-left-radius', 'background-color')).toEqual(['0px', '0px', 'rgba(0, 0, 0, 0)']);
      const [rowBox, rowsBox, action, table] = [await box(row), await box(row.locator('ocu-figure-rows')), await box(row.locator('.action-line')), await box(row.locator('table'))];
      expect(rowsBox.left).toBeCloseTo(rowBox.left, 0);
      expect(rowsBox.right).toBeCloseTo(rowBox.right, 0);
      expect(rowsBox.top).toBeGreaterThanOrEqual(action.bottom);
      // The row's own hairline divider is the only thing under the rows.
      expect(rowBox.bottom - rowsBox.bottom).toBeLessThanOrEqual(px('hairline') + 0.5);
      expect(rowBox.bottom - rowsBox.bottom).toBeGreaterThanOrEqual(0);
      expect(table.width).toBeCloseTo(rowBox.width, 0);
      expect(await style(row.locator('ocu-figure-rows'), 'border-top-width', 'border-top-color')).toEqual(['1px', color('line')]);
      await expect(row.locator('.as-of')).toContainText('Friday, December 11, 2026');
      // The bare as-of line is inset as the table's cells are, and stands 12 px into the block.
      const [asOfLeft, cellLeft] = [await style(row.locator('.as-of'), 'padding-left'), await style(row.locator('table th').first(), 'padding-left')];
      expect(asOfLeft).toEqual(cellLeft);
      expect(await style(row.locator('.as-of'), 'padding-top')).toEqual([`${px('12')}px`]);
      expect(await style(row.locator('ocu-figure-rows'), 'cursor')).toEqual(['auto']);
      expect(await row.locator('tbody tr:not(.note-row) th').allInnerTexts()).toHaveLength(9);
      await link(row).click();
      await expect(row.locator('table')).toHaveCount(0);
      await row.locator('.title').click();
      await expect(row.locator('table')).toBeVisible();
      expect(seen.calls.rows).toEqual([JOB, JOB]);
      await row.locator('.figures').click();
      await expect(row.locator('table')).toHaveCount(0);
      await row.locator('.sentence').click();
      await expect(row.locator('table')).toBeVisible();
      await confirmButton(row).click();
      await expect(stepOf(page)).toBeVisible();
      await page.keyboard.press('Escape');
      await expect(stepOf(page)).toHaveCount(0);
      await row.locator('table th').first().click();
      await expect(link(row)).toHaveAttribute('aria-expanded', 'true');
      expect(seen.calls.rows).toHaveLength(3);
      expect(seen.problems).toEqual([]);
    });

    test('the rows failing show the failure notice in the region, and Try again calls the rows once more and nothing else', async ({ page }) => {
      const seen = await open(page, strips.mustShip, { rowsFail: true });
      const row = jobRow(page, JOB);
      await link(row).click();
      await expect(row.locator('.region ocu-failure-notice')).toBeVisible();
      await row.locator('.region ocu-failure-notice button').click();
      await expect.poll(() => seen.calls.rows.length).toBe(2);
      expect(seen.calls.strip).toBe(1);
      expect(unexpected(seen.problems)).toEqual([]);
    });

    test('a pill of each kind has its tone: Warning in warning-soft with its triangle, recorded in neutral-soft, Next step in action, Failed in warning-soft with its triangle', async ({ page }) => {
      const seen = await open(page, strips.failedWarning, { next: JOB });
      const pills = warnings(page).first().locator('.kind ocu-status-pill');
      await expect(pills).toHaveText([strings['strip.pill.warning'], strings['strip.pill.recorded'], strings['decision-list.pill.failed']]);
      expect(await style(pills.nth(0), 'background-color', 'color')).toEqual([color('warning-soft'), color('warning-ink')]);
      await expect(pills.nth(0).locator('ocu-icon')).toHaveCount(1);
      expect(await style(pills.nth(1), 'background-color', 'color')).toEqual([color('neutral-soft'), color('ink')]);
      await expect(pills.nth(1).locator('ocu-icon')).toHaveCount(0);
      expect(await style(pills.nth(2), 'background-color', 'color')).toEqual([color('warning-soft'), color('warning-ink')]);
      await expect(pills.nth(2).locator('ocu-icon')).toHaveCount(1);
      const stacked = await Promise.all([0, 1, 2].map((at) => box(pills.nth(at))));
      expect(stacked[1].top).toBeGreaterThanOrEqual(stacked[0].bottom);
      expect(stacked[2].top).toBeGreaterThanOrEqual(stacked[1].bottom);
      const marker = jobRow(page, JOB).locator('.title ocu-status-pill');
      await expect(marker).toHaveText(strings['decision-list.pill.next-step']);
      expect(await style(marker, 'background-color', 'color')).toEqual([color('action'), color('on-action')]);
      expect(unexpected(seen.problems)).toEqual([]);
    });

    test('the Next step marker stands after the kind pill and before the title, 8 px from the title; with the guide off, or another uid, there is none', async ({ page }) => {
      const seen = await open(page, strips.mustShip, { next: JOB });
      const row = jobRow(page, JOB);
      const [kind, marker, titleText] = [await box(row.locator('.kind ocu-status-pill')), await box(row.locator('.title ocu-status-pill')), row.locator('.title > span').last()];
      expect(marker.left).toBeGreaterThanOrEqual(kind.right);
      const text = await titleText.evaluate((element) => {
        const range = document.createRange();
        range.setStart(element.firstChild as Text, 0);
        range.setEnd(element.firstChild as Text, 1);
        return range.getBoundingClientRect().left;
      });
      expect(text - marker.right).toBeCloseTo(px('8'), 0);
      await page.evaluate(() => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(false));
      await expect(page.locator('ocu-job-row .title ocu-status-pill')).toHaveCount(0);
      await page.evaluate(() => {
        const hooks = window as unknown as { ocuGuide: (on: boolean) => void; ocuNextStep: (uid: string | null) => void };
        hooks.ocuGuide(true);
        hooks.ocuNextStep('another');
      });
      await expect(page.locator('ocu-job-row .title ocu-status-pill')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('the recorded warning: the start stands at most 8 px under the title, then the sample line and Recorded, the note in its 348 px column, no button, no chevron and no relative word', async ({ page }) => {
      const seen = await open(page);
      const row = warnings(page).first();
      await expect(row.locator('.title')).toHaveText('Storm warning: high humidity for 14 hours, up to 93%.');
      expect(await style(row.locator('.title'), 'font-size', 'font-weight')).toEqual(['18px', '600']);
      const fields = row.locator('ocu-clock-time');
      await expect(fields.locator('.label')).toHaveText([strings['strip.warning.starts'], strings['strip.warning.recorded']]);
      await expect(fields.locator('.value')).toHaveText(['Monday, December 8, 2025, 1:00 AM EST', 'Sunday, December 7, 2025, 1:00 PM EST']);
      expect(await style(row.locator('.source'), 'color')).toEqual([color('ink-muted')]);
      await expect(row.locator('.source')).toHaveText(strings['strip.warning.recorded-sample']);
      const [title, starts] = [await box(row.locator('.title')), await box(fields.first())];
      expect(starts.top - title.bottom).toBeLessThanOrEqual(px('8') + 0.5);
      expect(starts.top - title.bottom).toBeGreaterThanOrEqual(0);
      const note = await box(row.locator('ocu-assumption-note'));
      expect(note.width).toBeLessThanOrEqual(px('note-column') + 0.5);
      await expect(row.locator('ocu-assumption-note')).toContainText('The forecast is for outdoor air.');
      await expect(row.locator('button, a, ocu-icon[name="chevron-right"]')).toHaveCount(0);
      expect(await row.innerText()).not.toMatch(RELATIVE);
      expect(seen.problems).toEqual([]);
    });

    test('the recorded warning ends with the one sentence that explains the sample, whatever the live forecast holds: muted, by word, and no humidity call', async ({ page }) => {
      const seen = await open(page);
      const row = warnings(page).first();
      const sentence = row.locator('.body > p.sample');
      await expect(sentence).toHaveText(SAMPLE);
      await drawn(page);
      expect(await row.locator('.body').evaluate((body) => (body.lastElementChild as Element).classList.contains('sample'))).toBe(true);
      expect(await style(sentence, 'color')).toEqual([color('ink-muted')]);
      expect(await wordsOnTwoLines(row)).toEqual([]);
      expect(await row.innerText()).not.toMatch(RELATIVE);
      expect(await noSideways(page)).toBe(true);
      expect(seen.calls.humidity).toBe(0);
      expect(seen.problems).toEqual([]);
    });

    test('a live warning row has no sentence, and the recorded row beside it has the one sentence', async ({ page }) => {
      const seen = await open(page, strips.withLive);
      await expect(warnings(page).nth(1).locator('.body > p.sample')).toHaveText(SAMPLE);
      await expect(warnings(page).first().locator('.sample')).toHaveCount(0);
      await expect(page.locator('ocu-todo-strip .sample')).toHaveCount(1);
      expect(seen.calls.humidity).toBe(0);
      expect(seen.problems).toEqual([]);
    });

    test('a live warning stands first with no recorded pill and no sample line, its source field is Weather source', async ({ page }) => {
      const seen = await open(page, strips.withLive);
      await expect(page.locator('ocu-todo-strip .rows > :not(ocu-status)')).toHaveCount(4);
      const live = warnings(page).first();
      await expect(live.locator('.title')).toHaveText('Storm warning: high humidity for 15 hours, up to 95%.');
      await expect(live.locator('.kind ocu-status-pill')).toHaveText([strings['strip.pill.warning']]);
      await expect(live.locator('.source')).toHaveCount(0);
      await expect(live.locator('ocu-clock-time .label')).toHaveText([strings['strip.warning.starts'], strings['strip.warning.weather-source']]);
      await expect(live.locator('ocu-clock-time .value')).toHaveText(['Friday, December 11, 2026, 10:00 PM EST', 'Friday, December 11, 2026, 7:00 AM EST']);
      await expect(warnings(page).nth(1).locator('.kind ocu-status-pill')).toHaveText([strings['strip.pill.warning'], strings['strip.pill.recorded']]);
      expect(seen.problems).toEqual([]);
    });

    test('the soft goods block stands after Starts and before the source, as served', async ({ page }) => {
      const seen = await open(page, strips.withSoftGoods);
      const body = warnings(page).first().locator('.body');
      await expect(body.locator('> p.sample')).toHaveText(SAMPLE);
      expect(await body.locator('> *').evaluateAll((elements) => elements.map((element) => (element.tagName === 'P' ? (element as HTMLElement).innerText : element.tagName.toLowerCase())))).toEqual([
        'ocu-clock-time',
        '16,823 units of Cookies and Candy worth $91,446.00 are exposed.',
        'Cookies: 12,783 units, $67,451.00. Candy: 4,040 units, $23,995.00.',
        strings['strip.warning.recorded-sample'],
        'ocu-clock-time',
        SAMPLE,
      ]);
      expect(seen.problems).toEqual([]);
    });

    test('a failed job holds only its served failure in the link place and the Failed pill in Confirm place, and a press on the row opens nothing', async ({ page }) => {
      const seen = await open(page, strips.failedJob);
      const row = confirmRow(page);
      await expect(row.locator('.action-line')).toContainText('This job could not be made ready. It cannot be confirmed before the next reset.');
      await expect(row.locator('ocu-figure-link, ocu-button-secondary, .sentence')).toHaveCount(0);
      const pill = row.locator('.action-line ocu-status-pill');
      await expect(pill).toHaveText(strings['decision-list.pill.failed']);
      expect(await style(pill, 'background-color', 'color')).toEqual([color('warning-soft'), color('warning-ink')]);
      expect(await style(row, 'cursor')).toEqual(['auto']);
      await row.locator('.title').click();
      await row.locator('.action-line').click();
      await drawn(page);
      expect(seen.calls.rows).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('a failed warning adds the Failed pill and its sentence before Starts, and keeps the start, the source and the note', async ({ page }) => {
      const seen = await open(page, strips.failedWarning);
      const body = warnings(page).first().locator('.body');
      await expect(body.locator('> *').first()).toHaveText(strings['strip.warning.failed']);
      await expect(body.locator('ocu-clock-time .label')).toHaveText([strings['strip.warning.starts'], strings['strip.warning.recorded']]);
      await expect(warnings(page).first().locator('ocu-assumption-note')).toHaveCount(1);
      expect(seen.problems).toEqual([]);
    });

    test('the strip failing keeps the title and the container with the failure notice inside, and Try again calls the strip once more', async ({ page }) => {
      const seen = await open(page, strips.mustShip, { stripFails: true });
      await expect(page.locator('ocu-todo-strip h2')).toHaveText(strings['strip.todo.title']);
      await expect(page.locator('ocu-todo-strip .rows ocu-failure-notice')).toBeVisible();
      expect(seen.calls.strip).toBe(1);
      await page.locator('ocu-todo-strip .rows ocu-failure-notice button').click();
      await expect.poll(() => seen.calls.strip).toBe(2);
      expect(seen.calls.rows).toEqual([]);
      expect(unexpected(seen.problems)).toEqual([]);
    });

    test('while changes are stopped no job has Confirm and nothing stands in its place, and the rows still open', async ({ page }) => {
      const seen = await open(page, strips.mustShip, { changesStopped: true });
      await expect(page.locator('ocu-job-row ocu-button-secondary, ocu-job-row .side')).toHaveCount(0);
      await link(jobRow(page, JOB)).click();
      await expect(jobRow(page, JOB).locator('table')).toBeVisible();
      expect(seen.problems).toEqual([]);
    });

    test('a refetch that brings the live warning and takes it away moves no scroll and no focus, and the open job rows stay open and load again in place', async ({ page }) => {
      const seen = await open(page);
      const row = jobRow(page, JOB);
      await link(row).click();
      await expect(row.locator('table')).toBeVisible();
      const y = await page.evaluate(() => {
        window.scrollTo(0, 200);
        return window.scrollY;
      });
      expect(y).toBeGreaterThan(0);
      await link(row).focus();
      const table = await row.locator('table').elementHandle();
      const answer = (name: StripName) => (route: { fulfill: (options: { contentType: string; body: string }) => Promise<void> }) => {
        seen.calls.strip += 1;
        return route.fulfill({ contentType: 'application/json', body: JSON.stringify(strips[name]) });
      };
      const stays = async (): Promise<void> => {
        expect(await page.evaluate(() => window.scrollY)).toBe(y);
        expect(await page.evaluate(() => document.activeElement?.getAttribute('aria-controls') ?? null)).toBe(`job-rows-${JOB}`);
        await expect(link(row)).toHaveAttribute('aria-expanded', 'true');
        await expect(row.locator('table')).toBeVisible();
      };
      await page.route('**/ocudocket/api/v1/strip', answer('withLive'));
      const [stripBefore, rowsBefore] = [seen.calls.strip, seen.calls.rows.length];
      seen.instance.stateVersion = '1-1';
      await expect(warnings(page)).toHaveCount(2, { timeout: 10000 });
      await expect(warnings(page).first()).not.toContainText(strings['strip.pill.recorded']);
      await expect.poll(() => seen.calls.rows.length).toBe(rowsBefore + 1);
      expect(seen.calls.strip).toBe(stripBefore + 1);
      await stays();
      expect(await row.locator('table').elementHandle().then((handle) => handle?.evaluate((node, old) => node === old, table))).toBe(true);
      await page.route('**/ocudocket/api/v1/strip', answer('mustShip'));
      seen.instance.stateVersion = '1-2';
      await expect(warnings(page)).toHaveCount(1, { timeout: 10000 });
      await expect.poll(() => seen.calls.rows.length).toBe(rowsBefore + 2);
      await stays();
      expect(seen.calls.strip).toBe(stripBefore + 2);
      expect(seen.problems).toEqual([]);
    });

    test('while the strip is held the title and the container stand at once with the progress line inside, and the rows replace it when the strip answers', async ({ page }) => {
      let release!: () => void;
      const hold = new Promise<void>((done) => {
        release = done;
      });
      const seen = await open(page, strips.mustShip, { hold });
      await expect(page.locator('ocu-todo-strip h2')).toHaveText(strings['strip.todo.title']);
      await expect(page.locator('ocu-todo-strip .rows ocu-progress-line')).toBeVisible();
      await expect(page.locator('ocu-todo-strip .rows > *')).toHaveCount(1);
      await expect(page.locator('ocu-todo-strip ocu-failure-notice')).toHaveCount(0);
      expect(seen.calls.strip).toBe(1);
      release();
      await expect(page.locator('ocu-todo-strip .rows > :not(ocu-status)')).toHaveCount(3);
      await expect(page.locator('ocu-todo-strip ocu-progress-line')).toHaveCount(0);
      expect(seen.calls.strip).toBe(1);
      expect(seen.problems).toEqual([]);
    });

    test('with strip not listed in the features there is no strip element and no strip call', async ({ page }) => {
      const seen = await open(page, strips.mustShip, { features: FEATURES.filter((feature) => feature !== 'strip') });
      await expect(page.locator('ocu-decision-list .list')).toBeVisible();
      await expect(page.locator('ocu-todo-strip, ocu-job-row, ocu-warning-row')).toHaveCount(0);
      await page.waitForTimeout(2500);
      expect(seen.calls.strip).toBe(0);
      expect(seen.problems).toEqual([]);
    });

    test('the pack-first list with no lot to pack keeps its row with "0 lots", draws no sentence element, keeps the link at 44 px, and still opens', async ({ page }) => {
      const seen = await open(page, strips.emptyList);
      const row = jobRow(page, LIST);
      await expect(row.locator('.figures')).toContainText('0 lots');
      await expect(row.locator('.sentence')).toHaveCount(0);
      await expect(row.locator('ocu-button-secondary')).toHaveCount(0);
      const [action, anchor] = [await box(row.locator('.action-line')), await box(link(row))];
      expect(action.height).toBeGreaterThanOrEqual(px('touch-min') - 0.5);
      expect(anchor.height).toBeGreaterThanOrEqual(px('touch-min') - 0.5);
      expect(anchor.left - (await box(row)).left).toBeLessThan(FIGURES_COLUMN);
      await link(row).click();
      await expect(row.locator('table')).toBeVisible();
      expect(seen.calls.rows).toEqual([LIST]);
      expect(seen.problems).toEqual([]);
    });

    for (const width of [320, 375, 480, 767]) {
      test(`at ${width} px, with the guide hidden, the page does not scroll sideways, each row is one column, and the link and Confirm are at least 44 px`, async ({ page }) => {
        await page.setViewportSize({ width, height: 800 });
        const seen = await open(page, strips.withSoftGoods, { guide: false });
        const wide = async (): Promise<boolean> => page.evaluate(() => (document.scrollingElement?.scrollWidth ?? 0) <= window.innerWidth);
        expect(await wide()).toBe(true);
        for (const row of [jobRow(page, JOB), warnings(page).first()]) {
          const columns = await row.evaluate((element) => getComputedStyle(element).gridTemplateColumns.split(' ').length);
          expect(columns).toBe(1);
        }
        const row = jobRow(page, JOB);
        for (const target of [link(row), confirmButton(row)]) {
          const size = await box(target);
          expect(size.height).toBeGreaterThanOrEqual(px('touch-min'));
          expect(size.width).toBeGreaterThanOrEqual(px('touch-min'));
        }
        await link(row).click();
        await expect(row.locator('table')).toBeVisible();
        expect(await wide()).toBe(true);
        expect(seen.problems).toEqual([]);
      });
    }

    test('Confirm asks first: the Job pill, the title, the amount and the rule line, then Go back and the agree words at 44 px, with focus inside; Escape and Go back give focus back to Confirm and send nothing', async ({ page }) => {
      const seen = await open(page, strips.mustShip, { features: FEATURES_WITH_LOG });
      await answerConfirm(page, seen, confirms.withMoved);
      const confirm = confirmButton(confirmRow(page));
      await confirm.click();
      const step = stepOf(page);
      await expect(step).toBeVisible();
      expect(await step.evaluate((dialog) => Array.from(dialog.children).map((child) => child.className.split(' ')[0]))).toEqual(['pills', 'name', 'amount', 'rule', 'buttons']);
      await expect(step.locator('.pills ocu-status-pill')).toHaveText(strings['strip.pill.job']);
      expect(await style(step.locator('.pills ocu-status-pill'), 'background-color', 'color')).toEqual([color('neutral-soft'), color('ink')]);
      await expect(step.locator('.name')).toHaveText('Remove expired stock');
      await expect(step.locator('.amount')).toHaveText('$19,302.50');
      await expect(step.locator('.rule')).toHaveText(strings['press.step.rule']);
      await expect(step.locator('button')).toHaveText([strings['press.step.back'], 'Agree to remove $19,302.50']);
      expect(await page.evaluate(() => document.activeElement?.closest('dialog') !== null)).toBe(true);
      for (const button of await step.locator('button').all()) expect((await box(button)).height).toBeGreaterThanOrEqual(px('touch-min'));
      await expectContrast(page, 'ocu-todo-strip ocu-large-amount-step', 'the step');
      await page.keyboard.press('Escape');
      await expect(step).toHaveCount(0);
      await expect(confirm).toBeFocused();
      await confirm.click();
      await step.locator('ocu-button-secondary button').click();
      await expect(step).toHaveCount(0);
      await expect(confirm).toBeFocused();
      expect(seen.calls.confirm).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('a version move while the step is open makes no strip call until it closes', async ({ page }) => {
      const seen = await open(page);
      await confirmButton(confirmRow(page)).click();
      await expect(stepOf(page)).toBeVisible();
      const before = seen.calls.strip;
      const polls = seen.instance.statusCalls;
      seen.instance.stateVersion = '1-1';
      await expect.poll(() => seen.instance.statusCalls, { timeout: 10_000 }).toBeGreaterThan(polls + 1);
      expect(seen.calls.strip).toBe(before);
      await page.keyboard.press('Escape');
      await expect.poll(() => seen.calls.strip).toBe(before + 1);
      expect(seen.problems).toEqual([]);
    });

    test('in progress the line takes the action line\'s box, rewords once after ten seconds, and Confirm stands nowhere', async ({ page }) => {
      await page.clock.install();
      let release!: () => void;
      const hold = new Promise<void>((done) => {
        release = done;
      });
      const seen = await open(page);
      await answerConfirm(page, seen, confirms.withMoved, 200, hold);
      const row = confirmRow(page);
      const action = await box(row.locator('.action-line'));
      await confirmAndAgree(page);
      const line = row.locator('ocu-confirm-notice ocu-progress-line');
      await expect(line).toHaveText('Removing 7 lots\u2026');
      await expect(row.locator('.action-line')).toHaveCount(0);
      const shown = await box(row.locator('ocu-confirm-notice'));
      expect(Math.abs(shown.left - action.left)).toBeLessThanOrEqual(1);
      expect(Math.abs(shown.right - action.right)).toBeLessThanOrEqual(1);
      expect(await style(row.locator('ocu-confirm-notice'), 'grid-column-start', 'grid-column-end')).toEqual(['2', '-1']);
      await expect(page.locator('ocu-job-row .side')).toHaveCount(0);
      expect(seen.calls.confirm).toEqual([{ amountShown: '19302.50' }]);
      await expectContrast(page, 'ocu-todo-strip', 'the progress line');
      await page.clock.fastForward(10_000);
      await expect(line).toHaveText(strings['press.progress.later']);
      release();
      await expect(row.locator('ocu-confirm-notice ocu-result-notice')).toBeVisible();
      expect(seen.problems).toEqual([]);
    });

    test('done: the notice stands above the action line and under line one, the confirmed pill stands in Confirm\'s place, and both stay after the strip answers confirmed', async ({ page }) => {
      const seen = await open(page, strips.mustShip, { features: FEATURES_WITH_LOG });
      await answerConfirm(page, seen, confirms.withMoved);
      const row = confirmRow(page);
      await confirmAndAgree(page);
      const notice = row.locator('ocu-confirm-notice ocu-result-notice');
      await expect(notice).toBeVisible();
      await expect(notice.locator('[lead]')).toHaveText(strings['press.notice.done']);
      await expect(notice).toContainText('You confirmed "Remove expired stock".');
      await expect(notice.locator('.shown')).toHaveText('Expired stock: 5,091 units \u2192 1,766 units.');
      await expect(notice.locator('a')).toHaveText(strings['press.notice.log']);
      expect(await style(notice, 'background-color', 'border-left-color')).toEqual([color('success-soft'), color('success-ink')]);
      const [title, figures, noticeBox, action] = [await box(row.locator('.title')), await box(row.locator('.figures')), await box(notice), await box(row.locator('.action-line'))];
      expect(noticeBox.top).toBeGreaterThanOrEqual(Math.max(title.bottom, figures.bottom) - 0.5);
      expect(action.top).toBeGreaterThanOrEqual(noticeBox.bottom - 0.5);
      expect(await style(notice, 'margin-bottom')).toEqual(['0px']);
      const pill = row.locator('.action-line .side');
      await expect(pill).toHaveText(strings['strip.pill.confirmed']);
      expect(await style(pill, 'background-color', 'color')).toEqual([color('success-soft'), color('success-ink')]);
      await expect(pill.locator('ocu-icon')).toHaveCount(1);
      await expect(row.locator('ocu-button-secondary')).toHaveCount(0);
      await expectContrast(page, 'ocu-todo-strip', 'done');
      await serveStrip(page, seen, 'confirmed', '1-1');
      await expect(row.locator('.figures')).toHaveText('0 lots \u00b7 0 units \u00b7 $0.00');
      await expect(notice).toBeVisible();
      await expect(row.locator('.action-line .side')).toHaveText(strings['strip.pill.confirmed']);
      expect(seen.calls.confirm).toEqual([{ amountShown: '19302.50' }]);
      await expectContrast(page, 'ocu-todo-strip', 'done, after the reload');
      expect(seen.problems).toEqual([]);
    });

    test('with the rows open the step, the progress line and the notice leave them open under the action line, and the rows are asked for once (QA)', async ({ page }) => {
      let release!: () => void;
      const hold = new Promise<void>((done) => {
        release = done;
      });
      const seen = await open(page);
      await answerConfirm(page, seen, confirms.withMoved, 200, hold);
      const row = confirmRow(page);
      await link(row).click();
      await expect(row.locator('table')).toBeVisible();
      const action = await box(row.locator('.action-line'));
      const confirm = confirmButton(row);
      await confirm.click();
      await expect(stepOf(page)).toBeVisible();
      await expect(row.locator('table')).toHaveCount(1);
      await page.keyboard.press('Escape');
      await expect(stepOf(page)).toHaveCount(0);
      await expect(confirm).toBeFocused();
      await expect(row.locator('table')).toBeVisible();
      expect(seen.calls.confirm).toEqual([]);
      await confirm.click();
      await stepOf(page).locator('ocu-button-primary button').click();
      const line = row.locator('ocu-confirm-notice');
      await expect(line.locator('ocu-progress-line')).toHaveText('Removing 7 lots\u2026');
      await expect(row.locator('table')).toBeVisible();
      const progress = await box(line);
      expect(Math.abs(progress.left - action.left)).toBeLessThanOrEqual(1);
      expect(Math.abs(progress.right - action.right)).toBeLessThanOrEqual(1);
      expect((await box(row.locator('ocu-figure-rows'))).top).toBeGreaterThanOrEqual(progress.bottom - 0.5);
      release();
      const notice = row.locator('ocu-confirm-notice ocu-result-notice');
      await expect(notice).toBeVisible();
      await expect(row.locator('table')).toBeVisible();
      const [noticeBox, actionNow, rowsBox] = [await box(notice), await box(row.locator('.action-line')), await box(row.locator('ocu-figure-rows'))];
      expect(actionNow.top).toBeGreaterThanOrEqual(noticeBox.bottom - 0.5);
      expect(rowsBox.top).toBeGreaterThanOrEqual(actionNow.bottom - 0.5);
      await expect(row.locator('.action-line .side')).toHaveText(strings['strip.pill.confirmed']);
      expect(seen.calls.rows).toEqual([JOB]);
      expect(seen.calls.confirm).toEqual([{ amountShown: '19302.50' }]);
      await expectContrast(page, 'ocu-todo-strip', 'done with the rows open');
      expect(seen.problems).toEqual([]);
    });

    test('a job that left the strip leaves its notice alone in the row\'s place, before the list row, with a row\'s padding and divider', async ({ page }) => {
      const seen = await open(page);
      await answerConfirm(page, seen, confirms.withMoved);
      await confirmAndAgree(page);
      await expect(page.locator('ocu-confirm-notice ocu-result-notice')).toBeVisible();
      await serveStrip(page, seen, 'jobLeft', '1-1');
      const alone = page.locator('ocu-todo-strip .rows > ocu-confirm-notice.alone');
      await expect(alone).toBeVisible();
      await expect(page.locator('ocu-job-row')).toHaveCount(1);
      expect(await page.locator('ocu-todo-strip .rows > *').evaluateAll((elements) => elements.map((element) => element.tagName.toLowerCase()))).toEqual(['ocu-status', 'ocu-confirm-notice', 'ocu-job-row', 'ocu-warning-row']);
      expect(await style(alone, 'padding-top', 'padding-right', 'padding-bottom', 'padding-left')).toEqual([`${px('12')}px`, `${px('16')}px`, `${px('12')}px`, `${px('20')}px`]);
      expect(await style(alone, 'border-bottom-width', 'border-bottom-color')).toEqual(['1px', color('line')]);
      expect((await box(alone)).bottom).toBeLessThanOrEqual((await box(jobRow(page, LIST))).top + 1);
      await expectContrast(page, 'ocu-todo-strip', 'left the strip');
      expect(seen.problems).toEqual([]);
    });

    test('failed: the failure notice with no log pointer and the Failed pill stand in the row, Confirm never returns, and Try again reads the strip once and never Confirm', async ({ page }) => {
      const seen = await open(page, strips.mustShip, { features: FEATURES_WITH_LOG });
      await answerConfirm(page, seen, confirms.failed);
      const row = confirmRow(page);
      await confirmAndAgree(page);
      const notice = row.locator('ocu-confirm-notice ocu-failure-notice');
      await expect(notice).toBeVisible();
      await expect(notice.locator('a')).toHaveCount(0);
      expect(await style(notice.locator('ocu-result-notice'), 'background-color')).toEqual([color('warning-soft')]);
      const pill = row.locator('.action-line .side');
      await expect(pill).toHaveText(strings['decision-list.pill.failed']);
      expect(await style(pill, 'background-color', 'color')).toEqual([color('warning-soft'), color('warning-ink')]);
      await expect(row.locator('ocu-button-secondary.side')).toHaveCount(0);
      await expectContrast(page, 'ocu-todo-strip', 'failed');
      await serveStrip(page, seen, 'failedConfirm', '1-1');
      await expect(confirmRow(page).locator('.action-line')).toContainText('This job failed when it was confirmed.');
      await expect(notice).toBeVisible();
      const strip = seen.calls.strip;
      await notice.locator('button').click();
      await expect.poll(() => seen.calls.strip).toBe(strip + 1);
      await expect(page.locator('ocu-confirm-notice')).toHaveCount(0);
      await expect(page.locator('ocu-job-row .action-line .side').first()).toHaveText(strings['decision-list.pill.failed']);
      expect(seen.calls.confirm).toHaveLength(1);
      expect(seen.problems).toEqual([]);
    });

    test('no outcome (503): the warning notice with the decision log pointer stands in the row and Confirm is offered again, then the confirmed pill once the strip reads the job confirmed (DW-757)', async ({ page }) => {
      const seen = await open(page, strips.mustShip, { features: FEATURES_WITH_LOG });
      await answerConfirm(page, seen, presses.noOutcome, 503);
      const row = confirmRow(page);
      await confirmAndAgree(page);
      const notice = row.locator('ocu-confirm-notice ocu-result-notice');
      await expect(notice).toBeVisible();
      await expect(notice).toContainText(strings['press.notice.no-outcome']);
      await expect(notice).toContainText(strings['shell.failure.no-answer']);
      await expect(notice.locator('a')).toHaveText(strings['shell.failure.open-log']);
      expect(await notice.evaluate((node) => node.getAttribute('data-tone'))).toBe('warning');
      await expect(row.locator('ocu-failure-notice')).toHaveCount(0);
      await expect(page.getByText(strings['shell.failure.message'])).toHaveCount(0);
      await expect(confirmButton(row)).toHaveCount(1);
      await expectContrast(page, 'ocu-todo-strip', 'no outcome');
      await serveStrip(page, seen, 'confirmed', '1-1');
      await expect(row.locator('.action-line .side')).toHaveText(strings['strip.pill.confirmed'], { timeout: 15_000 });
      await expect(page.locator('ocu-confirm-notice')).toHaveCount(0);
      await expect(row.locator('.figures')).toHaveText('0 lots \u00b7 0 units \u00b7 $0.00');
      expect(seen.calls.confirm).toHaveLength(1);
      expect(unexpected(seen.problems)).toEqual([]);
    });

    test('no answer (500 internal): the failure notice adds the decision log pointer, nothing stands in Confirm\'s place, and Try again reads the strip once and never Confirm', async ({ page }) => {
      const seen = await open(page, strips.mustShip, { features: FEATURES_WITH_LOG });
      await answerConfirm(page, seen, { code: 'internal', message: strings['common.error.internal'] }, 500);
      const row = confirmRow(page);
      await confirmAndAgree(page);
      const notice = row.locator('ocu-confirm-notice ocu-failure-notice');
      await expect(notice).toBeVisible();
      await expect(notice).toContainText(strings['shell.failure.no-answer']);
      await expect(notice.locator('a')).toHaveText(strings['shell.failure.open-log']);
      await expect(row.locator('.side')).toHaveCount(0);
      await expectContrast(page, 'ocu-todo-strip', 'no answer');
      await serveStrip(page, seen, 'confirmed', '1-1');
      await expect(row.locator('.figures')).toHaveText('0 lots \u00b7 0 units \u00b7 $0.00');
      const strip = seen.calls.strip;
      await notice.locator('button').click();
      await expect.poll(() => seen.calls.strip).toBe(strip + 1);
      await expect(page.locator('ocu-confirm-notice')).toHaveCount(0);
      await expect(row.locator('.action-line .side')).toHaveText(strings['strip.pill.confirmed']);
      expect(seen.calls.confirm).toHaveLength(1);
      expect(unexpected(seen.problems)).toEqual([]);
    });

    test('refused: the warning notice with the one refusal message stands in the row, and the row then shows as it stands', async ({ page }) => {
      const seen = await open(page);
      await answerConfirm(page, seen, presses.refused, 409);
      const row = confirmRow(page);
      await confirmAndAgree(page);
      const notice = row.locator('ocu-confirm-notice ocu-result-notice');
      await expect(notice).toHaveText(strings['common.error.not-open']);
      expect(await style(notice, 'background-color', 'border-left-color')).toEqual([color('warning-soft'), color('warning-ink')]);
      await expectContrast(page, 'ocu-todo-strip', 'refused');
      await serveStrip(page, seen, 'confirmed', '1-1');
      await expect(row.locator('.action-line .side')).toHaveText(strings['strip.pill.confirmed']);
      await expect(notice).toBeVisible();
      expect(seen.calls.confirm).toHaveLength(1);
      expect(unexpected(seen.problems)).toEqual([]);
    });

    test('not ready: the warning notice with the not-ready message stands in the row, in the warning colors', async ({ page }) => {
      const seen = await open(page);
      await answerConfirm(page, seen, presses.notReady, presses.errorStatus.notReady);
      const row = confirmRow(page);
      await confirmAndAgree(page);
      const notice = row.locator('ocu-confirm-notice ocu-result-notice');
      await expect(notice).toHaveText(strings['common.error.not-ready']);
      expect(await style(notice, 'background-color', 'border-left-color')).toEqual([color('warning-soft'), color('warning-ink')]);
      await expectContrast(page, 'ocu-todo-strip', 'not ready');
      expect(seen.calls.confirm).toHaveLength(1);
      expect(unexpected(seen.problems)).toEqual([]);
    });

    for (const width of [320, 767]) {
      test(`at ${width} px, with the guide hidden, the done and in-progress states do not scroll the page sideways and the notice and the line take column one`, async ({ page }) => {
        await page.setViewportSize({ width, height: 800 });
        let release!: () => void;
        const hold = new Promise<void>((done) => {
          release = done;
        });
        const seen = await open(page, strips.mustShip, { guide: false });
        await answerConfirm(page, seen, confirms.withMoved, 200, hold);
        const wide = (): Promise<boolean> => page.evaluate(() => (document.scrollingElement?.scrollWidth ?? 0) <= window.innerWidth);
        await confirmButton(confirmRow(page)).click();
        await expect(stepOf(page)).toBeVisible();
        expect(await wide()).toBe(true);
        await stepOf(page).locator('ocu-button-primary button').click();
        const progress = page.locator('ocu-job-row ocu-confirm-notice');
        await expect(progress.locator('ocu-progress-line')).toBeVisible();
        expect(await style(progress, 'grid-column-start', 'grid-column-end')).toEqual(['1', 'auto']);
        expect(await wide()).toBe(true);
        release();
        await expect(progress.locator('ocu-result-notice')).toBeVisible();
        expect(await style(progress, 'grid-column-start', 'grid-column-end')).toEqual(['1', 'auto']);
        expect(await wide()).toBe(true);
        expect(seen.problems).toEqual([]);
      });
    }

    for (const name of ['mustShip', 'withLive', 'withSoftGoods', 'failedJob', 'failedWarning', 'emptyList', 'confirmed', 'jobLeft', 'failedConfirm', 'noAsk'] as StripName[]) {
      test(`every text of the strip has the contrast its size needs: ${name}, with the Next step marker, and with a job's rows open`, async ({ page }) => {
        const seen = await open(page, strips[name], { next: JOB });
        for (const opened of [false, true]) {
          if (opened) {
            const opener = ['failedJob', 'failedConfirm', 'jobLeft'].includes(name) ? link(jobRow(page, LIST)) : link(jobRow(page, JOB));
            await opener.click();
            await page.locator('ocu-todo-strip table').waitFor();
          }
          const found = await contrastOf(page, 'ocu-todo-strip');
          expect(found.length).toBeGreaterThan(0);
          for (const item of found) expect(item.ratio, `"${item.text}", rows open ${opened}`).toBeGreaterThanOrEqual(item.floor);
        }
        expect(seen.problems).toEqual([]);
      });
    }
  });
}

// The decision count, the strip, a job row's opened lines and its Confirm step at phone width: no word of them is drawn on two lines,
// no heading stands over an empty value, and the page does not scroll sideways.
test.describe('the to-do strip at phone width', () => {
  test.use({ viewport: { width: 1024, height: 900 }, timezoneId: 'America/New_York', locale: 'en-US' });

  // From 768 px a job row's opened numbers stand on one line each (the lines are a table there), and the table stays inside its box,
  // which clips.
  for (const width of [768, 1024, 1366]) {
    test(`lines one line ${width}: an opened job row keeps each amount and count on one line, inside its box`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      const seen = await open(page, strips.mustShip, { guide: false });
      const row = jobRow(page, JOB);
      await link(row).click();
      await expect(row.locator('table')).toBeVisible();
      await drawn(page);
      const numbers = await row.locator('tbody td.num .words').evaluateAll((all) =>
        all.map((words) => ({ text: (words.textContent ?? '').trim(), nowrap: getComputedStyle(words).whiteSpace, height: words.getBoundingClientRect().height, line: Number.parseFloat(getComputedStyle(words).lineHeight) })),
      );
      expect(numbers.length, 'some number is checked').toBeGreaterThan(0);
      for (const number of numbers) {
        expect(number.nowrap, `${number.text}: a number is not allowed to wrap`).toBe('nowrap');
        expect(number.height, `${number.text}: a number stands on one line`).toBeLessThanOrEqual(number.line * 1.5);
      }
      const fit = await row.locator('table').evaluate((element) => {
        const outer = element.closest('.box') as HTMLElement;
        return { overhang: element.getBoundingClientRect().right - outer.getBoundingClientRect().right, clipped: outer.scrollWidth - outer.clientWidth };
      });
      expect(fit.overhang, 'the table ends inside its box').toBeLessThanOrEqual(0.5);
      expect(fit.clipped, 'nothing of the table is clipped').toBeLessThanOrEqual(0);
      expect(await noSideways(page), 'no sideways scroll').toBe(true);
      expect(seen.problems).toEqual([]);
    });
  }

  for (const width of [390, 600]) {
    test(`phone width ${width}: the count, the strip, a job row's opened lines and its Confirm step keep whole words and do not scroll the page sideways`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      const seen = await open(page, strips.withSoftGoods, { guide: false });
      await drawn(page);
      expect.soft(await wordsOnTwoLines(page.locator('ocu-decision-count')), 'no word of the decision count on two lines').toEqual([]);
      expect.soft(await wordsOnTwoLines(page.locator('ocu-todo-strip')), 'no word of the strip on two lines').toEqual([]);
      const row = jobRow(page, JOB);
      await link(row).click();
      await expect(row.locator('table')).toBeVisible();
      await drawn(page);
      expect.soft(await wordsOnTwoLines(row), 'no word of the opened row on two lines').toEqual([]);
      expect.soft(await style(row.locator('thead'), 'display'), 'the head row is not displayed').toEqual(['none']);
      const cells = await row.locator('tbody tr:not(.note-row) td').evaluateAll((all) => all.map((cell) => ({ text: (cell.textContent ?? '').trim(), label: getComputedStyle(cell, '::before').content })));
      expect(cells.filter((cell) => cell.text === '').length, 'some value is empty').toBeGreaterThan(0);
      expect.soft(cells.filter((cell) => cell.text === '' && !['none', 'normal'].includes(cell.label)), 'no heading over an empty value').toEqual([]);
      expect.soft(await noSideways(page), 'no sideways scroll with the lines').toBe(true);
      await confirmButton(row).click();
      await expect(stepOf(page)).toBeVisible();
      await drawn(page);
      expect.soft(await wordsOnTwoLines(stepOf(page)), 'no word of the step on two lines').toEqual([]);
      expect.soft(await noSideways(page), 'no sideways scroll with the step').toBe(true);
      expect(seen.problems).toEqual([]);
    });
  }
});
