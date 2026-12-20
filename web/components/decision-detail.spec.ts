import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { decisionAnswers, decisionLists, pressAnswers, readContract, rowsAnswers } from '../tools/contract-examples.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { Instance, box, contrastOf, designTokens, newInstance, noSideways, style, stubInstance, watchProblems, wordsOnTwoLines } from './stub';

// The opened decision in Chromium at 1024 by 768, in light and in dark, on the decisions harness of the gallery build (dist-gallery/,
// address `?decisions`): the real root component with the real route `#/decisions/<uid>`, the decision list in the home slot and the
// guide with test steps. The API is stubbed through page.route and answers the contract's getDecision examples and the derived
// answers of web/tools/contract-examples.mjs. It checks the look of every state (the figures, the 348 px note column, the borders of
// the selected, read-only and chosen blocks, the orange clock, the left edge of a note), each note's box beside its line, the arrow
// keys, Tab to Approve and a click on a block, opening from a row (focus on the title, the top of the page, the way back and a
// reload), the guide's first step, the contrast of every text, the 44 px of the blocks, Approve and the back link, and a page with no
// console error. Colors and sizes come from the DESIGN.md front matter; the catalog's words are read from the generated strings and
// the API's texts are pinned as served.
const { colors, px, typography } = designTokens();
const ZONE = 'America/New_York';
const answers = decisionAnswers(readContract('decisions'));
const lists = decisionLists(readContract('decisions'));
const rowsFixtures = rowsAnswers(readContract('decisions'), readContract('strip'));
const presses = pressAnswers(readContract('decisions'));
type AnswerName = keyof typeof answers;
type RowsName = keyof typeof rowsFixtures;

let server: { url: string; close: () => Promise<void> };

test.beforeAll(async () => {
  const folder = path.resolve('dist-gallery');
  if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `npm run gallery`, which builds it first');
  server = await serveDist(folder);
});

test.afterAll(async () => {
  await server?.close();
});

const FEATURES = ['status', 'decisions', 'kpis', 'lots/next-expiring', 'humidity'];
const OPEN_UID = 'stop-buying__all';
const OPEN_TITLE = 'Stop buying parts that are already covered';

interface Opened {
  problems: string[];
  instance: Instance;
  /** The answer the next GET /v1/decisions/<uid> gets, how many such calls the page made, and a gate the test holds them at until it opens it. */
  served: { answer: unknown; calls: number; gate: Promise<void> | null; status: number };
  /** The calls of the page to the API other than the status, the list and the decision itself. */
  stray: string[];
  /** The answer the next GET /v1/decisions/<uid>/rows gets, its HTTP status, and how many such calls the page made. */
  rows: { answer: unknown; status: number; calls: number; gate: Promise<void> | null };
  /**
   * The answer of POST /v1/decisions/<uid>/approve, its HTTP status, the bodies the page sent and a gate the test holds the answer at.
   * A press is a stray call unless the test sets `expected`; with `stops` the instance reports changes stopped from the press on.
   */
  approve: { answer: unknown; status: number; bodies: unknown[]; gate: Promise<void> | null; expected: boolean; stops: boolean };
  /** The list the home view's GET /v1/decisions gets, and how many such calls the page made. */
  list: { answer: unknown; calls: number };
}

interface Options {
  /** Where the page starts: the decision's address, or the home view. */
  at?: string;
  changesStopped?: boolean;
  height?: number;
  /** The features the status lists; the default lists `decisions`. */
  features?: string[];
  /** What to wait for before the first view counts as drawn; the default is the opened decision, or the home view's count. */
  ready?: string;
  /** The answer the decision's first GET gets, in place of the example `name`. */
  answer?: unknown;
  /** The HTTP status of the decision's GETs until a test changes it: 404 answers the error shape `not-found`, another status `internal`. */
  status?: number;
  /** The rows fixture the rows call answers, `decisionRows` by default. */
  rows?: RowsName;
}

/** Opens the decisions harness with the API answering `name` for the decision, and waits for the first view to be drawn. */
async function open(page: Page, name: AnswerName, options: Options = {}): Promise<Opened> {
  const instance = newInstance({ features: options.features ?? FEATURES, changesStopped: options.changesStopped ?? false });
  const seen: Opened = { problems: watchProblems(page), instance, served: { answer: options.answer ?? answers[name], calls: 0, gate: null, status: options.status ?? 200 }, stray: [], rows: { answer: rowsFixtures[options.rows ?? 'decisionRows'], status: 200, calls: 0, gate: null }, approve: { answer: presses.applied, status: 200, bodies: [], gate: null, expected: false, stops: false }, list: { answer: lists.mustShip, calls: 0 } };
  await stubInstance(page, instance);
  page.on('request', (request) => {
    const found = new URL(request.url());
    if (request.method() === 'POST' && seen.approve.expected && /\/v1\/decisions\/[^/]+\/approve$/.test(found.pathname)) return;
    if (found.pathname.includes('/api/') && !/\/v1\/(status|decisions)(\/[^/]+)?$/.test(found.pathname)) seen.stray.push(`${request.method()} ${found.pathname}`);
    if (request.method() !== 'GET' && found.pathname.includes('/api/')) seen.stray.push(`${request.method()} ${found.pathname}`);
  });
  await page.route('**/ocudocket/api/v1/decisions', (route) => {
    seen.list.calls += 1;
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify(seen.list.answer) });
  });
  await page.route('**/ocudocket/api/v1/decisions/*/approve', async (route) => {
    seen.approve.bodies.push(route.request().postDataJSON());
    if (seen.approve.stops) seen.instance.changesStopped = true;
    if (seen.approve.gate !== null) await seen.approve.gate;
    return route.fulfill({ status: seen.approve.status, contentType: 'application/json', body: JSON.stringify(seen.approve.answer) });
  });
  await page.route('**/ocudocket/api/v1/decisions/*/rows', async (route) => {
    seen.rows.calls += 1;
    if (seen.rows.gate !== null) await seen.rows.gate;
    if (seen.rows.status !== 200) return route.fulfill({ status: seen.rows.status, contentType: 'application/json', body: JSON.stringify({ code: 'internal' }) });
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify(seen.rows.answer) });
  });
  await page.route('**/ocudocket/api/v1/decisions/*', async (route) => {
    seen.served.calls += 1;
    if (seen.served.gate !== null) await seen.served.gate;
    const status = seen.served.status;
    if (status !== 200) return route.fulfill({ status, contentType: 'application/json', body: JSON.stringify({ code: status === 404 ? 'not-found' : 'internal' }) });
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify(seen.served.answer) });
  });
  const uid = (answers[name].data as { uid: string }).uid;
  await page.goto(`${server.url}?decisions#${options.at ?? `/decisions/${uid}`}`);
  await page.locator(options.ready ?? (options.at === '/' ? 'ocu-decision-count h1' : 'ocu-decision-detail')).waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  await drawn(page);
  return seen;
}

/** Holds the decision's answers back until the returned function is called. */
function hold(seen: Opened): () => void {
  let open!: () => void;
  seen.served.gate = new Promise<void>((done) => {
    open = done;
  });
  return open;
}

/** Waits until the page has drawn what the last change did. */
const drawn = (page: Page): Promise<unknown> => page.evaluate(() => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))));

const blocks = (page: Page): Locator => page.locator('ocu-option-block .block');
const radios = (page: Page): Locator => page.locator('ocu-option-block input[type="radio"]');
const approve = (page: Page): Locator => page.locator('ocu-option-block ocu-button-primary button');
const stepStates = (page: Page): Promise<string[]> =>
  page.locator('ocu-guide-strip li.step').evaluateAll((items) => items.map((item) => (item.classList.contains('done') ? 'done' : item.classList.contains('current') ? 'current' : 'upcoming')));
const checkedIds = (page: Page): Promise<string[]> => radios(page).evaluateAll((inputs) => inputs.filter((input) => (input as HTMLInputElement).checked).map((input) => (input as HTMLInputElement).value));
const scrolled = (page: Page): Promise<number> => page.evaluate(() => window.scrollY);


/** The color of a token with an alpha channel, as Chromium prints it: the dialog's scrim and shadow carry one. */
const rgba = (hex: string): string => {
  const [r, g, b, byte] = [1, 3, 5, 7].map((at) => Number.parseInt(hex.slice(at, at + 2), 16));
  const short = Math.round((byte / 255) * 100) / 100;
  const alpha = Math.round(short * 255) === byte ? short : Math.round((byte / 255) * 1000) / 1000;
  return `rgba(${r}, ${g}, ${b}, ${alpha})`;
};

const step = (page: Page): Locator => page.locator('ocu-large-amount-step dialog');
const noticeOf = (page: Page): Locator => page.locator('ocu-approve-notice ocu-result-notice');
const progressLines = (page: Page): Locator => page.locator('ocu-option-block ocu-progress-line');

/** Holds the answer of the press back until the returned function is called. */
function holdPress(seen: Opened): () => void {
  let release!: () => void;
  seen.approve.gate = new Promise<void>((done) => {
    release = done;
  });
  return release;
}

/** Presses Approve of the selected option as a keyboard reader would, with focus on it first. */
async function pressApprove(page: Page): Promise<void> {
  await approve(page).focus();
  await approve(page).click();
}

/** Opens the step on the recommended option and agrees to it. */
async function agreeTo(page: Page): Promise<void> {
  await pressApprove(page);
  await step(page).locator('ocu-button-primary button').click();
}

const viewportWidthsBelowTheBreakpoint = [320, 375, 480, 640, 767];

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 }, timezoneId: ZONE, locale: 'en-US' });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);
    const noteColumn = px('note-column');

    test('the open decision: the figures, the note column, the fact rows, the options title and the three blocks in served order', async ({ page }) => {
      const seen = await open(page, 'open');
      await expect(page.locator('ocu-decision-view h1')).toHaveText(OPEN_TITLE);
      expect(await style(page.locator('ocu-decision-view h1'), 'font-size', 'font-weight')).toEqual([typography['display-lg']['fontSize'], typography['display-lg']['fontWeight']]);
      const money = page.locator('ocu-decision-detail .money');
      await expect(money).toHaveText('$343,457.50');
      expect(await style(money, 'font-size', 'font-weight', 'line-height', 'color')).toEqual([typography['figure-lg']['fontSize'], typography['figure-lg']['fontWeight'], typography['figure-lg']['lineHeight'], color('ink')]);
      const deadline = page.locator('ocu-decision-detail .deadline');
      await expect(deadline).toHaveText('Sunday, December 13');
      expect(await style(deadline, 'font-size', 'font-weight', 'color')).toEqual([typography['figure']['fontSize'], typography['figure']['fontWeight'], color('ink')]);
      const labels = page.locator('ocu-decision-detail .top .label');
      await expect(labels).toHaveText([strings['decision-list.column.money'], strings['decision-list.column.deadline']]);
      expect(await style(labels.first(), 'color', 'font-size')).toEqual([color('ink-muted'), typography['label']['fontSize']]);
      const fields = page.locator('ocu-decision-detail .top .field');
      const [moneyField, deadlineField, panel] = [await box(fields.nth(0)), await box(fields.nth(1)), await box(page.locator('ocu-decision-detail .panel'))];
      expect(deadlineField.width).toBeCloseTo(noteColumn, 0);
      expect(deadlineField.left).toBeGreaterThan(moneyField.right);
      expect(panel.right - deadlineField.right).toBeCloseTo(px('24') + 1, 0);
      expect(await style(page.locator('ocu-decision-detail .panel'), 'border-top-color', 'border-top-width', 'border-top-left-radius', 'background-color')).toEqual([color('line'), '1px', '12px', color('surface')]);

      const facts = page.locator('ocu-decision-detail .fact');
      await expect(facts).toHaveCount(2);
      const figure = facts.first().locator('.figure');
      await expect(figure).toHaveText('$415,894.50');
      expect(await style(figure, 'font-size', 'font-weight')).toEqual([typography['body-strong']['fontSize'], typography['body-strong']['fontWeight']]);
      expect(await style(facts.first().locator('p').nth(1), 'font-size', 'font-weight')).toEqual([typography['body']['fontSize'], typography['body']['fontWeight']]);
      const link = page.locator('ocu-decision-detail .rows-line button');
      await expect(link).toHaveText('See the lines');
      const [lastFact, linkBox] = [await box(facts.last()), await box(link)];
      expect(linkBox.top).toBeGreaterThanOrEqual(lastFact.bottom);
      const title = page.locator('ocu-decision-detail .options-title h2');
      await expect(title).toHaveText(strings['decision-detail.options.title']);
      expect(await style(title, 'font-size', 'font-weight')).toEqual([typography['display']['fontSize'], typography['display']['fontWeight']]);
      await expect(page.locator('ocu-option-block .name')).toHaveText([
        'Cancel the lines that can still be stopped',
        'Defer the lines to after the horizon, so that they arrive in February',
        'Keep everything on order',
      ]);
      expect(await style(page.locator('ocu-option-block .name').first(), 'font-size', 'font-weight')).toEqual([typography['title']['fontSize'], typography['title']['fontWeight']]);
      expect(seen.stray).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('the selected block has the action border and holds the large Approve; the others have the line-strong border and none', async ({ page }) => {
      const seen = await open(page, 'open');
      const [first, second] = [blocks(page).nth(0), blocks(page).nth(1)];
      expect(await style(first, 'border-top-width', 'border-top-style', 'border-top-color', 'border-top-left-radius')).toEqual(['2px', 'solid', color('action'), '12px']);
      expect(await style(second, 'border-top-width', 'border-top-color', 'background-color')).toEqual(['1px', color('line-strong'), color('surface')]);
      await expect(radios(page).first()).toBeChecked();
      expect(await style(radios(page).first(), 'border-top-color', 'border-top-width')).toEqual([color('action'), '2px']);
      expect(await style(radios(page).nth(1), 'border-top-color', 'border-top-width')).toEqual([color('line-strong'), '2px']);
      await expect(approve(page)).toHaveCount(1);
      await expect(first.locator('ocu-button-primary button')).toHaveText(strings['decision-detail.option.approve']);
      expect(await style(approve(page), 'background-color', 'color', 'min-height')).toEqual([color('action'), color('on-action'), `${px('control-lg')}px`]);
      expect(await approve(page).evaluate((button) => button.closest('.actions') !== null)).toBe(true);
      expect(seen.problems).toEqual([]);
    });

    test('the pills, the effect with its arrow, the reason and the notes of each block, whether it is selected or not', async ({ page }) => {
      const seen = await open(page, 'open');
      const [cancel, defer, keep] = [blocks(page).nth(0), blocks(page).nth(1), blocks(page).nth(2)];
      await expect(cancel.locator('ocu-status-pill')).toHaveText([strings['decision-list.row.recommended']]);
      expect(await style(cancel.locator('ocu-status-pill'), 'background-color', 'color')).toEqual([color('ink'), color('surface')]);
      await expect(defer.locator('ocu-status-pill')).toHaveText([strings['decision-detail.option.cautious']]);
      expect(await style(defer.locator('ocu-status-pill'), 'background-color', 'color')).toEqual([color('neutral-soft'), color('ink')]);
      await expect(keep.locator('ocu-status-pill')).toHaveText([strings['decision-detail.option.leave-as-is']]);
      await expect(cancel.locator('.shown')).toHaveText('Value on order for covered parts: $415,894.50 \u2192 $72,437.00');
      await expect(defer.locator('.shown')).toHaveText('Value on order for covered parts: $415,894.50 \u2192 $72,437.00');
      await expect(keep.locator('.shown')).toHaveCount(0);
      expect(await cancel.locator('.spoken').textContent()).toBe('Value on order for covered parts: from $415,894.50 to $72,437.00');
      expect((await box(cancel.locator('.spoken'))).width).toBeLessThanOrEqual(2);
      await expect(cancel.locator('dt')).toHaveText([strings['decision-detail.option.effect'], strings['decision-detail.option.reason']]);
      expect(await style(cancel.locator('dt').first(), 'color', 'font-size')).toEqual([color('ink-muted'), typography['label']['fontSize']]);
      await expect(cancel.locator('.reason dd')).toHaveText('These parts stay covered even if the demand forecast is too high, because cover is measured against the forecast.');
      await expect(defer.locator('.reason')).toHaveCount(0);
      await expect(keep.locator('ocu-assumption-note p')).toHaveText('$415,894.50 arrives for parts that are already losing stock to expiry.');
      expect(seen.problems).toEqual([]);
    });

    test('every note stands in the note column on the row of its line, with the label, the sunken box and its stronger left edge', async ({ page }) => {
      const seen = await open(page, 'withNotes');
      const factNote = page.locator('ocu-decision-detail .fact ocu-assumption-note');
      await expect(factNote).toHaveCount(1);
      const [note, text, fact] = [await box(factNote), await box(page.locator('ocu-decision-detail .fact .text').first()), await box(page.locator('ocu-decision-detail .fact').first())];
      expect(note.width).toBeCloseTo(noteColumn, 0);
      expect(note.left).toBeGreaterThanOrEqual(text.right);
      expect(Math.abs(note.top - text.top)).toBeLessThanOrEqual(1);
      expect(note.right).toBeCloseTo(fact.right - px('24'), 0);
      expect(await style(factNote, 'background-color', 'border-left-width', 'border-left-color', 'border-top-width', 'border-top-color', 'border-top-left-radius')).toEqual([color('sunken'), '3px', color('line-strong'), '1px', color('line'), '6px']);
      await expect(factNote.locator('.heading')).toHaveText(strings['decision-detail.note.heading']);
      expect(await style(factNote.locator('.heading'), 'color', 'font-size')).toEqual([color('ink-muted'), typography['label']['fontSize']]);
      await expect(factNote.locator('p')).toHaveText('This rests on the demand forecast. Received goods carry no expiry date in the data.');
      expect(await style(factNote.locator('p'), 'font-size', 'color')).toEqual([typography['body']['fontSize'], color('ink')]);
      // The second fact has no note and its text keeps the whole row.
      await expect(page.locator('ocu-decision-detail .fact').nth(1).locator('ocu-assumption-note')).toHaveCount(0);

      for (const at of [0, 1, 2]) {
        const block = blocks(page).nth(at);
        const optionNote = block.locator('ocu-assumption-note');
        await expect(optionNote).toHaveCount(1);
        const [boxOfNote, head, main, whole] = [await box(optionNote), await box(block.locator('.head')), await box(block.locator('.main')), await box(block)];
        expect(boxOfNote.width).toBeCloseTo(noteColumn, 0);
        expect(boxOfNote.left).toBeGreaterThanOrEqual(main.right);
        expect(Math.abs(boxOfNote.top - head.top)).toBeLessThanOrEqual(1);
        expect(boxOfNote.right).toBeLessThanOrEqual(whole.right);
      }
      await expect(page.locator('ocu-option-block ocu-assumption-note p').first()).toHaveText('Nothing in the data says an order can be canceled, or at what cost.');
      expect(seen.problems).toEqual([]);
    });

    test('a decision due today has the orange clock before its deadline in orange-ink', async ({ page }) => {
      const seen = await open(page, 'dueToday');
      const deadline = page.locator('ocu-decision-detail .deadline');
      await expect(deadline).toHaveText('Today, December 11');
      expect(await style(deadline, 'color')).toEqual([color('orange-ink')]);
      const clock = deadline.locator('ocu-icon');
      await expect(clock).toHaveCount(1);
      expect(await style(clock, 'color')).toEqual([color('orange')]);
      expect((await box(clock)).right).toBeLessThanOrEqual((await box(deadline.locator('span'))).left);
      expect(seen.problems).toEqual([]);
    });

    test('the arrow keys move the selection and Approve with it, Tab reaches that Approve, a click on a block selects it, and no request leaves the page', async ({ page }) => {
      const seen = await open(page, 'open');
      expect(seen.served.calls).toBe(1);
      await page.locator('ocu-decision-view h1').focus();
      await page.keyboard.press('Tab');
      await expect(page.locator('ocu-decision-detail .rows-line button')).toBeFocused();
      await page.keyboard.press('Tab');
      await expect(radios(page).nth(0)).toBeFocused();
      expect(await style(radios(page).nth(0), 'outline-style', 'outline-width', 'outline-color')).toEqual(['solid', `${px('focus-ring')}px`, color('focus')]);
      await page.keyboard.press('ArrowDown');
      await expect(radios(page).nth(1)).toBeChecked();
      await expect(radios(page).nth(1)).toBeFocused();
      expect(await checkedIds(page)).toEqual(['defer']);
      await expect(approve(page)).toHaveCount(1);
      await expect(blocks(page).nth(1).locator('ocu-button-primary button')).toBeVisible();
      expect(await style(blocks(page).nth(1), 'border-top-width', 'border-top-color')).toEqual(['2px', color('action')]);
      expect(await style(blocks(page).nth(0), 'border-top-width', 'border-top-color')).toEqual(['1px', color('line-strong')]);
      await page.keyboard.press('Tab');
      await expect(blocks(page).nth(1).locator('ocu-button-primary button')).toBeFocused();
      expect(await style(approve(page), 'outline-style', 'outline-width', 'outline-color')).toEqual(['solid', `${px('focus-ring')}px`, color('focus')]);
      await radios(page).nth(1).focus();
      await page.keyboard.press('ArrowUp');
      await expect.poll(() => checkedIds(page)).toEqual(['cancel']);
      await blocks(page).nth(2).locator('.name').click();
      await expect.poll(() => checkedIds(page)).toEqual(['keep']);
      await expect(blocks(page).nth(2).locator('ocu-button-primary button')).toBeVisible();
      await expect(approve(page)).toHaveCount(1);
      await blocks(page).nth(0).locator('dt').first().click();
      await expect.poll(() => checkedIds(page)).toEqual(['cancel']);
      await drawn(page);
      expect(seen.served.calls).toBe(1);
      expect(seen.stray).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('with changes stopped the radios still select and no block holds Approve', async ({ page }) => {
      const seen = await open(page, 'open', { changesStopped: true });
      await expect(radios(page)).toHaveCount(3);
      await expect(approve(page)).toHaveCount(0);
      await expect(page.locator('ocu-decision-detail .actions')).toHaveCount(0);
      await blocks(page).nth(1).locator('.name').click();
      await expect.poll(() => checkedIds(page)).toEqual(['defer']);
      await expect(approve(page)).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('a settled decision: the approved line and field under the title, no radios, no rows link, the chosen block with the success border', async ({ page }) => {
      const seen = await open(page, 'settled');
      const line = page.locator('ocu-decision-detail .approved-line');
      await expect(line).toHaveText('Approved by Demo visitor: Keep the 3-week rule.');
      expect(await style(line, 'color')).toEqual([color('ink-muted')]);
      const field = page.locator('ocu-decision-detail ocu-clock-time');
      await expect(field.locator('.label')).toHaveText(strings['decision-detail.approved.label']);
      await expect(field.locator('.value')).toHaveText('Friday, December 11, 2026, 10:20 AM EST');
      const [lineBox, fieldBox, titleBox] = [await box(line), await box(field), await box(page.locator('ocu-decision-view h1'))];
      expect(lineBox.top).toBeGreaterThanOrEqual(titleBox.bottom);
      expect(fieldBox.left).toBeGreaterThan(lineBox.right);
      await expect(radios(page)).toHaveCount(0);
      await expect(page.locator('ocu-decision-detail .rows-line')).toHaveCount(0);
      await expect(approve(page)).toHaveCount(0);
      expect(await style(blocks(page).nth(0), 'border-top-width', 'border-top-color')).toEqual(['2px', color('success-ink')]);
      for (const at of [1, 2, 3]) expect(await style(blocks(page).nth(at), 'border-top-width', 'border-top-color')).toEqual(['1px', color('line')]);
      const pills = blocks(page).nth(0).locator('ocu-status-pill');
      await expect(pills).toHaveText([strings['decision-detail.option.chosen'], strings['decision-list.row.recommended'], strings['decision-detail.option.cautious'], strings['decision-detail.option.leave-as-is']]);
      expect(await style(pills.first(), 'background-color', 'color')).toEqual([color('success-soft'), color('success-ink')]);
      await expect(pills.first().locator('ocu-icon')).toHaveCount(1);
      const [chosen, other] = [await box(blocks(page).nth(0).locator('.main')), await box(blocks(page).nth(1).locator('.main'))];
      expect(chosen.left).toBeCloseTo(other.left, 0);
      expect(other.left - (await box(blocks(page).nth(1))).left).toBeCloseTo(px('20') + 1, 0);
      expect(seen.problems).toEqual([]);
    });

    for (const name of ['failed', 'failedProduct'] as const) {
      test(`a ${name} decision: the Failed pill and the served sentence in the muted line's place, the read-only look with no block chosen`, async ({ page }) => {
        const seen = await open(page, name);
        const failed = page.locator('ocu-decision-detail .failed');
        await expect(failed.locator('ocu-status-pill')).toHaveText(strings['decision-list.pill.failed']);
        expect(await style(failed.locator('ocu-status-pill'), 'background-color', 'color')).toEqual([color('warning-soft'), color('warning-ink')]);
        await expect(failed.locator('p')).toHaveText((answers[name].data as { failure: string }).failure);
        expect(await style(failed.locator('p'), 'color', 'font-size')).toEqual([color('ink'), typography['body']['fontSize']]);
        const [pill, sentence] = [await box(failed.locator('ocu-status-pill')), await box(failed.locator('p'))];
        expect(sentence.left).toBeGreaterThanOrEqual(pill.right);
        await expect(radios(page)).toHaveCount(0);
        await expect(page.locator('ocu-decision-detail .rows-line')).toHaveCount(0);
        await expect(approve(page)).toHaveCount(0);
        for (const at of [0, 1, 2]) expect(await style(blocks(page).nth(at), 'border-top-width', 'border-top-color')).toEqual(['1px', color('line')]);
        expect((await box(blocks(page).nth(0).locator('.main'))).left - (await box(blocks(page).nth(0))).left).toBeCloseTo(px('20') + 1, 0);
        await expect(page.locator('ocu-decision-detail ocu-status-pill[data-tone="success"]')).toHaveCount(0);
        expect(seen.problems).toEqual([]);
      });
    }

    for (const name of ['open', 'withNotes', 'dueToday', 'outOfOrder', 'settled', 'failed', 'failedProduct'] as const) {
      test(`every text of the ${name} decision has the contrast its size needs, and each block, Approve and the back link are at least 44 px`, async ({ page }) => {
        const seen = await open(page, name);
        const found = await contrastOf(page, 'ocu-decision-detail');
        expect(found.length).toBeGreaterThan(0);
        for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        for (const selector of ['ocu-decision-view h1', 'ocu-back-link']) {
          const around = await contrastOf(page, selector);
          expect(around.length, selector).toBeGreaterThan(0);
          for (const item of around) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        }
        const count = await blocks(page).count();
        expect(count).toBeGreaterThan(0);
        for (let at = 0; at < count; at += 1) {
          expect((await box(blocks(page).nth(at))).height).toBeGreaterThanOrEqual(px('touch-min'));
          expect(await style(blocks(page).nth(at), 'min-height')).toEqual([`${px('touch-min')}px`]);
        }
        if (name === 'open') {
          expect((await box(approve(page))).height).toBeGreaterThanOrEqual(px('touch-min'));
          expect((await box(page.locator('ocu-decision-detail .rows-line button'))).height).toBeGreaterThanOrEqual(px('touch-min'));
        }
        const back = page.locator('ocu-back-link a');
        expect((await box(back)).height).toBeGreaterThanOrEqual(px('touch-min'));
        expect(await style(back, 'min-height')).toEqual([`${px('touch-min')}px`]);
        expect(seen.problems).toEqual([]);
      });
    }

    test('a row opens the view: the address, the title at once, the focus on it, the top of the page and the guide\'s first step done', async ({ page }) => {
      const seen = await open(page, 'open', { at: '/' });
      expect(await stepStates(page)).toEqual(['current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      const release = hold(seen);
      await page.locator('ocu-decision-row .row').first().click();
      await expect.poll(() => page.evaluate(() => location.hash)).toBe(`#/decisions/${OPEN_UID}`);
      await expect(page.locator('ocu-back-link')).toHaveText(strings['shell.view.home']);
      await expect(page.locator('ocu-decision-view h1')).toHaveText(OPEN_TITLE);
      await expect(page.locator('ocu-decision-view ocu-progress-line')).toContainText(strings['decision-detail.view.loading']);
      await expect(page.locator('ocu-decision-detail')).toHaveCount(0);
      await expect(page.locator('ocu-decision-view h1')).toBeFocused();
      expect(await scrolled(page)).toBe(0);
      release();
      await expect(page.locator('ocu-decision-detail')).toBeVisible();
      await expect(page.locator('ocu-decision-view h1')).toBeFocused();
      expect(await scrolled(page)).toBe(0);
      await expect.poll(() => stepStates(page)).toEqual(['done', 'current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      expect(seen.stray).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test.describe('in a window short enough to scroll', () => {
      test.use({ viewport: { width: 1024, height: 420 } });

      test('the back link and the browser Back return to the home view at the scroll position that was left, and a reload keeps the view with its title at once', async ({ page }) => {
        const seen = await open(page, 'open', { at: '/' });
        await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
        await page.evaluate(() => window.scrollTo(0, 120));
        await page.waitForFunction(() => window.scrollY === 120);
        await page.locator('ocu-decision-row .row').first().evaluate((row) => row.focus({ preventScroll: true }));
        await page.keyboard.press('Enter');
        await expect(page.locator('ocu-decision-detail')).toBeVisible();
        await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
        expect(await scrolled(page)).toBe(0);
        await page.locator('ocu-back-link a').click();
        await page.locator('ocu-decision-count h1').waitFor();
        await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
        expect(await scrolled(page)).toBe(120);

        await page.locator('ocu-decision-row .row').first().evaluate((row) => row.focus({ preventScroll: true }));
        await page.keyboard.press('Enter');
        await expect(page.locator('ocu-decision-detail')).toBeVisible();
        await page.goBack();
        await page.locator('ocu-decision-count h1').waitFor();
        await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
        expect(await scrolled(page)).toBe(120);

        await page.locator('ocu-decision-row .row').first().evaluate((row) => row.focus({ preventScroll: true }));
        await page.keyboard.press('Enter');
        await expect(page.locator('ocu-decision-detail')).toBeVisible();
        const release = hold(seen);
        await page.reload();
        await expect(page.locator('ocu-decision-view h1')).toHaveText(OPEN_TITLE);
        await expect(page.locator('ocu-decision-detail')).toHaveCount(0);
        release();
        await expect(page.locator('ocu-decision-detail')).toBeVisible();
        expect(await page.evaluate(() => location.hash)).toBe(`#/decisions/${OPEN_UID}`);
        expect(seen.problems).toEqual([]);
      });
    });

    const ROWS_CALL = `GET /ocudocket/api/v1/decisions/${OPEN_UID}/rows`;
    const rowsLinks = (page: Page): Locator => page.locator('ocu-decision-detail .rows-line button');
    const rowsBlock = (page: Page, at = 0): Locator => page.locator('ocu-decision-detail .rows-line').nth(at).locator('.region');
    // The options title's distance from the top of the page: a scroll that a click causes does not move it.
    const optionsPageTop = (page: Page): Promise<number> => page.locator('ocu-decision-detail .options-title').evaluate((element) => element.getBoundingClientRect().top + window.scrollY);
    /** The elements under the selector whose computed overflow is auto, scroll or overlay on either axis. */
    const scrollers = (locator: Locator): Promise<number> =>
      locator.evaluate((root) => [root, ...Array.from(root.querySelectorAll('*'))].filter((element) => /auto|scroll|overlay/.test(`${getComputedStyle(element).overflowX} ${getComputedStyle(element).overflowY}`)).length);
    const pageWidth = (page: Page): Promise<number[]> => page.evaluate(() => [(document.scrollingElement as Element).scrollWidth, window.innerWidth]);

    test('the rows of a decision open under the link and push the options down: the look of the head, the total, the figures and the as-of line', async ({ page }) => {
      const seen = await open(page, 'open');
      const link = rowsLinks(page);
      const optionsBefore = await optionsPageTop(page);
      expect(await style(link, 'font-weight', 'font-size')).toEqual([typography['body-strong']['fontWeight'], typography['body-strong']['fontSize']]);
      await link.click();
      await expect(link).toHaveText('Hide the lines');
      await expect(link).toHaveAttribute('aria-expanded', 'true');
      const region = rowsBlock(page);
      await expect(region.locator('table')).toBeVisible();
      expect(seen.rows.calls).toBe(1);
      expect(seen.stray).toEqual([ROWS_CALL]);
      const [linkBox, regionBox, optionsAfter] = [await box(link), await box(region), (await box(page.locator('ocu-decision-detail .options-title'))).top];
      expect(regionBox.top).toBeGreaterThanOrEqual(linkBox.bottom);
      expect(optionsAfter).toBeGreaterThanOrEqual(regionBox.bottom);
      expect(await optionsPageTop(page)).toBeGreaterThan(optionsBefore);
      const asOf = region.locator('.as-of');
      await expect(asOf).toHaveText('Data as of Friday, December 11, 2026');
      expect(await style(asOf, 'color', 'font-size')).toEqual([color('ink-muted'), typography['body']['fontSize']]);
      const heads = region.locator('thead th');
      await expect(heads).toHaveText(['Part', 'Units', 'Value']);
      expect(await style(heads.first(), 'background-color', 'color', 'font-size', 'text-align')).toEqual([color('canvas'), color('ink-muted'), typography['label']['fontSize'], 'left']);
      expect(await style(heads.nth(1), 'text-align')).toEqual(['right']);
      expect(await style(heads.nth(2), 'text-align')).toEqual(['right']);
      expect((await box(heads.first())).height).toBeGreaterThanOrEqual(px('row-height') - 1);
      const lines = region.locator('tbody tr');
      await expect(lines).toHaveCount(3);
      const totals = lines.first().locator('th, td');
      await expect(totals).toHaveText(['172 lines', '48,640 units', '$343,457.50']);
      expect(await style(totals.first(), 'font-weight', 'font-size', 'border-top-color', 'border-top-width')).toEqual([typography['body-strong']['fontWeight'], typography['body-strong']['fontSize'], color('line-strong'), '1px']);
      expect(await style(totals.nth(2), 'font-weight', 'text-align')).toEqual([typography['body-strong']['fontWeight'], 'right']);
      const second = lines.nth(1).locator('th, td');
      await expect(second).toHaveText(['Peppermint Bark', '100 units', '$450.00']);
      expect(await style(second.first(), 'font-weight', 'border-top-color', 'text-align')).toEqual([typography['body']['fontWeight'], color('line'), 'left']);
      expect(await style(second.nth(1), 'text-align')).toEqual(['right']);
      const [unitsCell, unitsWords] = [await box(second.nth(1)), await box(second.nth(1).locator('.words'))];
      expect(Math.abs(unitsWords.right - (unitsCell.right - px('8')))).toBeLessThanOrEqual(1);
      expect((await box(second.first())).height).toBeGreaterThanOrEqual(px('row-height') - 1);
      expect(await style(region.locator('.box'), 'border-top-color', 'border-top-width', 'border-top-left-radius', 'background-color')).toEqual([color('line'), '1px', '12px', color('surface')]);
      expect((await box(second.first().locator('.cell'))).left - (await box(region.locator('.box'))).left).toBeCloseTo(px('20') + 1, 0);
      expect(await scrollers(region)).toBe(0);
      const [wide, inner] = await pageWidth(page);
      expect(wide).toBeLessThanOrEqual(inner);
      expect((await box(link)).height).toBeGreaterThanOrEqual(px('touch-min'));
      for (const item of await contrastOf(page, 'ocu-figure-rows')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect(seen.problems).toEqual([]);
    });

    test('the served rows link without hide words keeps its words and turns only aria-expanded', async ({ page }) => {
      const seen = await open(page, 'withoutHide');
      await rowsLinks(page).click();
      await expect(rowsLinks(page)).toHaveAttribute('aria-expanded', 'true');
      await expect(rowsBlock(page).locator('table')).toBeVisible();
      await expect(rowsLinks(page)).toHaveText('See the lines');
      expect(seen.problems).toEqual([]);
    });

    test('the job rows: the left-out row is last with its neutral pill after its words, and its note stands under it at the right, at the note column\'s width', async ({ page }) => {
      const seen = await open(page, 'open', { rows: 'jobRows' });
      await rowsLinks(page).click();
      const region = rowsBlock(page);
      await expect(region.locator('table')).toBeVisible();
      const lines = region.locator('tbody tr');
      await expect(lines).toHaveCount(10);
      const last = lines.nth(8);
      const first = last.locator('th');
      await expect(first.locator('.words')).toHaveText('Gift Basket & Wrap Set');
      const pill = first.locator('ocu-status-pill');
      await expect(pill).toHaveText(strings['figure-rows.row.left-out']);
      expect(await style(pill, 'background-color', 'color')).toEqual([color('neutral-soft'), color('ink')]);
      expect((await box(pill)).left).toBeGreaterThanOrEqual((await box(first.locator('.words'))).right);
      await expect(lines.locator('ocu-status-pill')).toHaveCount(1);
      const note = lines.nth(9).locator('ocu-assumption-note');
      await expect(note.locator('p')).toHaveText('Packaging with an expiry date may be a data error.');
      const [noteBox, lastBox, tableBox] = [await box(note), await box(last), await box(region.locator('table'))];
      expect(noteBox.width).toBeCloseTo(noteColumn, 0);
      expect(noteBox.right).toBeCloseTo(tableBox.right - px('20'), 0);
      expect(noteBox.top).toBeGreaterThanOrEqual(lastBox.bottom - 1);
      expect(noteBox.top - lastBox.bottom).toBeLessThanOrEqual(px('8') + 1);
      expect(await style(lines.nth(9).locator('td'), 'border-top-width')).toEqual(['0px']);
      const date = lines.nth(1).locator('td').first();
      await expect(date).toHaveText('Saturday, November 21, 2026');
      expect(await style(date, 'text-align')).toEqual(['left']);
      expect(await style(region.locator('thead th').nth(1), 'text-align')).toEqual(['left']);
      const total = lines.first().locator('th, td');
      await expect(total).toHaveText(['7 lots', '', '3,325 units', '$19,302.50']);
      for (const item of await contrastOf(page, 'ocu-figure-rows')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect(await scrollers(region)).toBe(0);
      expect(seen.problems).toEqual([]);
    });

    test('a chased row shows the success pill with its check and the time from the one helper, and a row note stands under its row', async ({ page }) => {
      const seen = await open(page, 'open', { rows: 'chased' });
      await rowsLinks(page).click();
      const region = rowsBlock(page);
      const pill = region.locator('ocu-status-pill[data-tone="success"]');
      await expect(pill).toHaveCount(1);
      await expect(pill).toHaveText(strings['figure-rows.row.chased']);
      await expect(pill.locator('ocu-icon')).toHaveCount(1);
      expect(await style(pill, 'background-color', 'color')).toEqual([color('success-soft'), color('success-ink')]);
      const cell = region.locator('tbody th').filter({ has: page.locator('ocu-status-pill[data-tone="success"]') });
      await expect(cell.locator('.words').last()).toHaveText('Thursday, December 10, 2026, 10:20 AM EST');
      const [pillBox, timeBox] = [await box(pill), await box(cell.locator('.words').last())];
      expect(timeBox.left >= pillBox.right - 1 || timeBox.top >= pillBox.bottom - 1).toBe(true);
      for (const item of await contrastOf(page, 'ocu-figure-rows')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      await rowsLinks(page).click();
      seen.rows.answer = rowsFixtures.rowNote;
      await rowsLinks(page).click();
      const lines = rowsBlock(page).locator('tbody tr');
      await expect(lines).toHaveCount(4);
      await expect(lines.nth(1).locator('th .words')).toHaveText('Peppermint Bark');
      const note = lines.nth(2).locator('ocu-assumption-note');
      await expect(note.locator('p')).toHaveText('The unit count rests on the purchase orders as entered.');
      const [noteBox, rowBox, tableBox] = [await box(note), await box(lines.nth(1)), await box(rowsBlock(page).locator('table'))];
      expect(noteBox.top).toBeGreaterThanOrEqual(rowBox.bottom - 1);
      expect(noteBox.right).toBeCloseTo(tableBox.right - px('20'), 0);
      expect(noteBox.width).toBeCloseTo(noteColumn, 0);
      for (const item of await contrastOf(page, 'ocu-figure-rows')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect(seen.problems).toEqual([]);
    });

    test('a share shows its two counts beside it in the figure type, with no label and no link, and the sentence after', async ({ page }) => {
      const seen = await open(page, 'withShare');
      const fact = page.locator('ocu-decision-detail .fact').nth(2);
      const share = fact.locator('ocu-share-counts');
      await expect(share.locator('.share')).toHaveText('52.6%');
      await expect(share.locator('.counts')).toHaveText('(1,766 of 3,356)');
      expect(await style(share.locator('.share'), 'font-weight', 'font-size')).toEqual([typography['body-strong']['fontWeight'], typography['body-strong']['fontSize']]);
      expect(await style(share.locator('.counts'), 'font-weight', 'font-size')).toEqual([typography['figure']['fontWeight'], typography['figure']['fontSize']]);
      const [shareBox, countsBox, sentence] = [await box(share.locator('.share')), await box(share.locator('.counts')), await box(fact.locator('.text p').last())];
      expect(countsBox.left).toBeGreaterThanOrEqual(shareBox.right);
      expect(countsBox.top).toBeLessThan(shareBox.bottom);
      expect(sentence.top).toBeGreaterThanOrEqual(countsBox.bottom - 1);
      await expect(share.locator('a, button, label')).toHaveCount(0);
      for (const item of await contrastOf(page, 'ocu-decision-detail')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect(seen.problems).toEqual([]);
    });

    test('the week table opens from its own link beside the open rows: both stand at once, each closes only by its own link, and focus stays on the link', async ({ page }) => {
      const seen = await open(page, 'withWeeks');
      const [rowsLink, weeksLink] = [rowsLinks(page).nth(0), rowsLinks(page).nth(1)];
      await expect(weeksLink).toHaveText('See supply against need by week');
      await rowsLink.click();
      await weeksLink.click();
      await expect(weeksLink).toHaveText('Hide supply against need by week');
      await expect(page.locator('ocu-decision-detail .rows-line table')).toHaveCount(2);
      const weeks = rowsBlock(page, 1);
      await expect(weeks.locator('.as-of')).toHaveText('Data as of Friday, December 11, 2026');
      await expect(weeks.locator('thead th, thead td')).toHaveText(['', 'Supply', 'Need', 'Short by']);
      await expect(weeks.locator('tbody tr')).toHaveCount(4);
      await expect(weeks.locator('tbody tr').first().locator('th')).toHaveText('Monday, December 14, 2026');
      expect(await style(weeks.locator('tbody tr').first().locator('td').first(), 'text-align')).toEqual(['right']);
      expect(await style(weeks.locator('tbody tr').nth(1).locator('th'), 'border-top-color', 'border-top-width')).toEqual([color('line'), '1px']);
      expect(await style(weeks.locator('tbody tr').first().locator('th'), 'border-top-width')).toEqual(['0px']);
      expect(await scrollers(weeks)).toBe(0);
      for (const item of await contrastOf(page, 'ocu-decision-detail')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      await weeksLink.click();
      await expect(page.locator('ocu-decision-detail .rows-line table')).toHaveCount(1);
      await expect(rowsLink).toHaveText('Hide the lines');
      await expect(weeksLink).toBeFocused();
      await rowsLink.click();
      await expect(page.locator('ocu-decision-detail .rows-line table')).toHaveCount(0);
      await expect(rowsLink).toBeFocused();
      expect((await box(weeksLink)).height).toBeGreaterThanOrEqual(px('touch-min'));
      expect(seen.problems).toEqual([]);
    });

    for (const width of [1024, 320]) {
      test(`the seven-column rows with long texts wrap at ${width} px: nothing in the block scrolls and the page does not scroll sideways`, async ({ page }) => {
        await page.setViewportSize({ width, height: 768 });
        const seen = await open(page, 'withWeeks', { rows: 'wide' });
        // The page's own width before a block opens: the options below the rows already set it at 320 px, so the check is that no block adds to it.
        const [before, inner] = await pageWidth(page);
        const limit = Math.max(before, inner);
        await rowsLinks(page).first().click();
        const region = rowsBlock(page);
        await expect(region.locator('tbody tr')).toHaveCount(5);
        expect(await scrollers(page.locator('ocu-decision-detail'))).toBe(0);
        expect((await pageWidth(page))[0]).toBeLessThanOrEqual(limit);
        const [table, container] = [await box(region.locator('table')), await box(region.locator('.box'))];
        expect(table.right).toBeLessThanOrEqual(container.right + 1);
        expect(container.right).toBeLessThanOrEqual(inner);
        await rowsLinks(page).nth(1).click();
        await expect(page.locator('ocu-decision-detail .rows-line table')).toHaveCount(2);
        expect((await pageWidth(page))[0]).toBeLessThanOrEqual(limit);
        if (width >= 1024) expect(limit).toBe(inner);
        for (const item of await contrastOf(page, 'ocu-decision-detail')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        expect(seen.problems).toEqual([]);
      });
    }

    test('while the rows are asked for, the link already reads its hide words and "Loading..." stands right under it, pushing the options down; the table replaces it', async ({ page }) => {
      const seen = await open(page, 'open');
      expect(seen.rows.calls).toBe(0);
      await expect(page.locator('ocu-decision-detail .rows-line .region')).toHaveCount(0);
      let release!: () => void;
      seen.rows.gate = new Promise<void>((done) => {
        release = done;
      });
      const link = rowsLinks(page);
      const optionsBefore = await optionsPageTop(page);
      await link.click();
      await expect(link).toHaveText('Hide the lines');
      await expect(link).toHaveAttribute('aria-expanded', 'true');
      const region = rowsBlock(page);
      await expect(region.locator('ocu-progress-line')).toHaveText(strings['shell.in-place.loading']);
      await expect(region.locator('table')).toHaveCount(0);
      const [linkBox, lineBox, optionsLoading] = [await box(link), await box(region.locator('ocu-progress-line')), (await box(page.locator('ocu-decision-detail .options-title'))).top];
      expect(lineBox.top).toBeGreaterThanOrEqual(linkBox.bottom - 1);
      expect(optionsLoading).toBeGreaterThanOrEqual(lineBox.bottom);
      expect(await optionsPageTop(page)).toBeGreaterThan(optionsBefore);
      for (const item of await contrastOf(page, 'ocu-figure-rows')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      release();
      await expect(region.locator('table')).toBeVisible();
      await expect(region.locator('ocu-progress-line')).toHaveCount(0);
      expect(seen.rows.calls).toBe(1);
      expect(seen.problems).toEqual([]);
    });

    test('a failed rows call shows the failure notice in the block and Try again draws the table', async ({ page }) => {
      const seen = await open(page, 'open');
      seen.rows.status = 500;
      await rowsLinks(page).click();
      const region = rowsBlock(page);
      await expect(region.locator('ocu-failure-notice')).toBeVisible();
      await expect(region.locator('table')).toHaveCount(0);
      seen.rows.status = 200;
      await region.locator('ocu-failure-notice button').click();
      await expect(region.locator('table')).toBeVisible();
      await expect(region.locator('ocu-failure-notice')).toHaveCount(0);
      expect(seen.rows.calls).toBe(2);
      expect(seen.problems.filter((problem) => !problem.startsWith('console error: Failed to load resource: the server responded with a status of 500'))).toEqual([]);
    });

    test('a change elsewhere loads the open rows again in place: the table stays until the answer, with no loading line, the focus and the scroll as they were', async ({ page }) => {
      const seen = await open(page, 'open');
      await rowsLinks(page).click();
      await expect(rowsBlock(page).locator('table')).toBeVisible();
      await page.setViewportSize({ width: 1024, height: 420 });
      await rowsLinks(page).evaluate((link) => link.focus({ preventScroll: true }));
      await page.evaluate(() => window.scrollTo(0, 100));
      await page.waitForFunction(() => window.scrollY === 100);
      await page.evaluate(() => {
        (window as unknown as { loadingSeen: boolean }).loadingSeen = false;
        new MutationObserver(() => {
          if (document.querySelector('ocu-decision-detail .region ocu-progress-line')) (window as unknown as { loadingSeen: boolean }).loadingSeen = true;
        }).observe(document.body, { childList: true, subtree: true });
      });
      const changed = structuredClone(rowsFixtures.decisionRows);
      changed.data.rows[0].cells[0].text = '170 lines';
      seen.rows.answer = changed;
      seen.instance.stateVersion = '1-5';
      await expect(rowsBlock(page).locator('tbody tr').first().locator('th')).toHaveText('170 lines', { timeout: 15_000 });
      expect(seen.rows.calls).toBe(2);
      expect(await page.evaluate(() => (window as unknown as { loadingSeen: boolean }).loadingSeen)).toBe(false);
      await expect(rowsLinks(page)).toBeFocused();
      expect(await scrolled(page)).toBe(100);
      expect(seen.problems).toEqual([]);
    });

    test('a change elsewhere loads the open week table again from the refetched decision, beside the open rows, each once and in place with no loading line', async ({ page }) => {
      const seen = await open(page, 'withWeeks');
      const [rowsLink, weeksLink] = [rowsLinks(page).nth(0), rowsLinks(page).nth(1)];
      await rowsLink.click();
      await weeksLink.click();
      const [rowsRegion, weeksRegion] = [rowsBlock(page, 0), rowsBlock(page, 1)];
      await expect(rowsRegion.locator('table')).toBeVisible();
      await expect(weeksRegion.locator('table')).toBeVisible();
      await expect(weeksRegion.locator('tbody tr').nth(1).locator('td').nth(1)).toHaveText('1,400 units');
      await weeksLink.evaluate((link) => (link as HTMLElement).focus({ preventScroll: true }));
      await page.evaluate(() => {
        (window as unknown as { loadingSeen: boolean }).loadingSeen = false;
        new MutationObserver(() => {
          if (document.querySelector('ocu-decision-detail .region ocu-progress-line')) (window as unknown as { loadingSeen: boolean }).loadingSeen = true;
        }).observe(document.body, { childList: true, subtree: true });
      });
      const callsBefore = seen.served.calls;
      const changed = structuredClone(answers.withWeeks);
      const week = changed.data.weeks!.weeks[1];
      week.cells[1] = { text: '1,100 units', value: '1100' };
      week.cells[2] = { text: '200 units', value: '200' };
      seen.served.answer = changed;
      const rowsChanged = structuredClone(rowsFixtures.decisionRows);
      rowsChanged.data.rows[0].cells[0].text = '171 lines';
      seen.rows.answer = rowsChanged;
      seen.instance.stateVersion = '1-7';
      await expect(weeksRegion.locator('tbody tr').nth(1).locator('td').nth(1)).toHaveText('1,100 units', { timeout: 15_000 });
      await expect(weeksRegion.locator('tbody tr').nth(1).locator('td').nth(2)).toHaveText('200 units');
      await expect(rowsRegion.locator('tbody tr').first().locator('th')).toHaveText('171 lines');
      await expect(weeksRegion.locator('tbody tr')).toHaveCount(4);
      await expect(page.locator('ocu-decision-detail .rows-line table')).toHaveCount(2);
      await expect(weeksLink).toHaveText('Hide supply against need by week');
      await expect(weeksLink).toBeFocused();
      expect(await page.evaluate(() => (window as unknown as { loadingSeen: boolean }).loadingSeen)).toBe(false);
      expect(seen.rows.calls).toBe(2);
      expect(seen.served.calls).toBe(callsBefore + 1);
      expect(seen.problems).toEqual([]);
    });

    test('a change elsewhere that settles the decision removes the rows line and its block', async ({ page }) => {
      const seen = await open(page, 'open');
      await rowsLinks(page).click();
      await expect(rowsBlock(page).locator('table')).toBeVisible();
      const settledHere = structuredClone(answers.settled);
      settledHere.data.uid = OPEN_UID;
      settledHere.data.title = OPEN_TITLE;
      seen.served.answer = settledHere;
      seen.instance.stateVersion = '1-6';
      await expect(page.locator('ocu-decision-detail .approved-line')).toBeVisible({ timeout: 15_000 });
      await expect(page.locator('ocu-decision-detail .rows-line, ocu-decision-detail table')).toHaveCount(0);
      expect(seen.rows.calls).toBe(1);
      expect(seen.problems).toEqual([]);
    });

    test('with changes stopped the rows still open and read', async ({ page }) => {
      const seen = await open(page, 'open', { changesStopped: true });
      await rowsLinks(page).click();
      await expect(rowsBlock(page).locator('table')).toBeVisible();
      await expect(approve(page)).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('a change elsewhere reloads the view in place: it turns read-only, with the focus and the scroll where they were', async ({ page }) => {
      const seen = await open(page, 'open');
      await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
      await page.setViewportSize({ width: 1024, height: 420 });
      await page.locator('ocu-decision-view h1').evaluate((title) => title.focus({ preventScroll: true }));
      await page.evaluate(() => window.scrollTo(0, 100));
      await page.waitForFunction(() => window.scrollY === 100);
      const before = await scrolled(page);
      expect(before).toBe(100);
      const settledHere = structuredClone(answers.settled);
      settledHere.data.uid = OPEN_UID;
      settledHere.data.title = OPEN_TITLE;
      seen.served.answer = settledHere;
      seen.instance.stateVersion = '1-3';
      await expect(page.locator('ocu-decision-detail .approved-line')).toBeVisible({ timeout: 15_000 });
      await expect(radios(page)).toHaveCount(0);
      await expect(approve(page)).toHaveCount(0);
      await expect(page.locator('ocu-decision-view h1')).toBeFocused();
      expect(await scrolled(page)).toBe(before);
      seen.served.answer = answers.failed;
      seen.instance.stateVersion = '1-4';
      await expect(page.locator('ocu-decision-detail .failed')).toBeVisible({ timeout: 15_000 });
      await expect(page.locator('ocu-decision-detail .approved-line')).toHaveCount(0);
      await expect(page.locator('ocu-decision-view h1')).toBeFocused();
      expect(await scrolled(page)).toBe(before);
      await expect(page.locator('ocu-failure-notice')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    // QA additions: the real frame's banner 3 in Chromium for a decision that is gone and for a feature that is absent, and the focus
    // ring of the two links of the view. A 404 makes Chromium log one console error for the failed resource, which these tests allow.
    const withoutResource404 = (problems: string[]): string[] =>
      problems.filter((problem) => !problem.startsWith('console error: Failed to load resource: the server responded with a status of 404'));
    const bannerThree = async (page: Page): Promise<void> => {
      await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.not-available']);
      await expect.poll(() => page.evaluate(() => location.hash)).toMatch(/^#?\/?$/);
      await expect(page.locator('ocu-decision-view')).toHaveCount(0);
      await expect(page.locator('ocu-decision-detail')).toHaveCount(0);
      await expect(page.locator('ocu-failure-notice')).toHaveCount(0);
      await expect(page.locator('ocu-decision-count h1')).toBeVisible();
    };

    test('a decision that has left the list: the first load answers not-found and the home view opens with banner 3, with no failure notice', async ({ page }) => {
      const seen = await open(page, 'open', { status: 404, ready: 'ocu-banner' });
      await bannerThree(page);
      expect(seen.served.calls).toBe(1);
      expect(withoutResource404(seen.problems)).toEqual([]);
    });

    test('a decision that leaves the list while it is open: the refetch answers not-found and the home view opens with banner 3', async ({ page }) => {
      const seen = await open(page, 'open');
      await expect(approve(page)).toHaveCount(1);
      seen.served.status = 404;
      seen.instance.stateVersion = '1-3';
      await bannerThree(page);
      expect(withoutResource404(seen.problems)).toEqual([]);
    });

    test('a status without the decisions feature: the decision address opens the home view with banner 3, and the decision is never asked for', async ({ page }) => {
      const seen = await open(page, 'open', { features: ['status', 'kpis'], ready: 'ocu-banner' });
      await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.not-available']);
      await expect.poll(() => page.evaluate(() => location.hash)).toMatch(/^#?\/?$/);
      await expect(page.locator('ocu-decision-view')).toHaveCount(0);
      await expect(page.locator('ocu-home')).toHaveCount(1);
      expect(seen.served.calls).toBe(0);
      expect(seen.problems).toEqual([]);
    });

    test('the back link and the rows link show the focus ring when a key reaches them', async ({ page }) => {
      const seen = await open(page, 'open');
      const ring = ['solid', `${px('focus-ring')}px`, color('focus')];
      await page.locator('ocu-decision-view h1').focus();
      await page.keyboard.press('Shift+Tab');
      await expect(page.locator('ocu-back-link a')).toBeFocused();
      expect(await style(page.locator('ocu-back-link a'), 'outline-style', 'outline-width', 'outline-color')).toEqual(ring);
      await page.keyboard.press('Tab');
      await expect(page.locator('ocu-decision-detail .rows-line button')).toBeFocused();
      expect(await style(page.locator('ocu-decision-detail .rows-line button'), 'outline-style', 'outline-width', 'outline-color')).toEqual(ring);
      expect(seen.problems).toEqual([]);
    });
    // Approve, from the opened decision to the home view. The page's API is the spec's stub; the press is answered from the contract's
    // `applied` example and the derived answers of web/tools/contract-examples.mjs.

    test('Approve on the recommended option opens the step: a modal dialog over the scrim with the pill, the name, the amount, the rule and the two large buttons, focus inside, and no call', async ({ page }) => {
      const seen = await open(page, 'open');
      await pressApprove(page);
      const dialog = step(page);
      await expect(dialog).toBeVisible();
      expect(await dialog.evaluate((element) => element.matches(':modal'))).toBe(true);
      expect(await dialog.evaluate((element) => getComputedStyle(element, '::backdrop').backgroundColor)).toBe(rgba(mode['scrim']));
      expect(await style(dialog, 'background-color', 'border-top-left-radius', 'padding-top', 'padding-left')).toEqual([color('surface'), `${px('16')}px`, `${px('24')}px`, `${px('28')}px`]);
      expect((await style(dialog, 'box-shadow'))[0]).toContain(rgba(mode['shadow']));
      const size = await box(dialog);
      expect(size.width).toBeLessThanOrEqual(px('dialog-width'));
      expect(Math.abs(size.left + size.width / 2 - 512)).toBeLessThanOrEqual(1);
      expect(await dialog.evaluate((element) => Array.from(element.children).map((child) => child.className.split(' ')[0]))).toEqual(['pills', 'name', 'amount', 'rule', 'buttons']);
      await expect(dialog.locator('.pills ocu-status-pill')).toHaveText(strings['decision-list.row.recommended']);
      await expect(dialog.locator('.name')).toHaveText('Cancel the lines that can still be stopped');
      await expect(dialog.locator('.amount')).toHaveText('$343,457.50');
      await expect(dialog.locator('.rule')).toHaveText(strings['press.step.rule']);
      expect(await dialog.evaluate((element) => (element.getAttribute('aria-describedby') ?? '').split(' ').map((id) => document.getElementById(id)?.className.split(' ')[0]))).toEqual(['amount', 'rule']);
      expect(await style(dialog.locator('.name'), 'font-size', 'font-weight')).toEqual([typography['title']['fontSize'], typography['title']['fontWeight']]);
      expect(await style(dialog.locator('.amount'), 'font-size', 'font-weight')).toEqual([typography['figure-lg']['fontSize'], typography['figure-lg']['fontWeight']]);
      expect(await style(dialog.locator('.rule'), 'color')).toEqual([color('ink-muted')]);
      const buttons = dialog.locator('button');
      await expect(buttons).toHaveText([strings['press.step.back'], 'Agree to cancel 172 lines worth $343,457.50']);
      expect(await style(buttons.first(), 'background-color', 'color', 'min-height')).toEqual(['rgba(0, 0, 0, 0)', color('ink'), `${px('control-lg')}px`]);
      expect(await style(buttons.last(), 'background-color', 'color', 'min-height')).toEqual([color('action'), color('on-action'), `${px('control-lg')}px`]);
      for (const at of [0, 1]) expect((await box(buttons.nth(at))).height).toBeGreaterThanOrEqual(px('touch-min'));
      expect(await dialog.evaluate((element) => element.contains(document.activeElement))).toBe(true);
      await expect(buttons.first()).toBeFocused();
      const found = await contrastOf(page, 'ocu-large-amount-step dialog');
      expect(found.length).toBeGreaterThan(0);
      for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect(seen.approve.bodies).toEqual([]);
      expect(seen.stray).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('a click on the backdrop does nothing; Escape and "Go back" close the step with the focus on Approve again, no call and no guide event', async ({ page }) => {
      const seen = await open(page, 'open');
      await pressApprove(page);
      await expect(step(page)).toBeVisible();
      await page.mouse.click(4, 4);
      await expect(step(page)).toBeVisible();
      await page.keyboard.press('Escape');
      await expect(step(page)).toHaveCount(0);
      await expect(approve(page)).toBeFocused();
      await pressApprove(page);
      await expect(step(page)).toBeVisible();
      await step(page).locator('ocu-button-secondary button').click();
      await expect(step(page)).toHaveCount(0);
      await expect(approve(page)).toBeFocused();
      expect((await stepStates(page)).slice(0, 4)).toEqual(['done', 'current', 'upcoming', 'upcoming']);
      expect(seen.approve.bodies).toEqual([]);
      expect(seen.stray).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('the frame is held while the step is open: a state version that moves makes no call for the decision until the step closes, then exactly one', async ({ page }) => {
      const seen = await open(page, 'open');
      await pressApprove(page);
      await expect(step(page)).toBeVisible();
      const [calls, reads] = [seen.served.calls, seen.instance.statusCalls];
      seen.instance.stateVersion = '1-7';
      await expect.poll(() => seen.instance.statusCalls, { timeout: 15_000 }).toBeGreaterThanOrEqual(reads + 2);
      expect(seen.served.calls).toBe(calls);
      await step(page).locator('ocu-button-secondary button').click();
      await expect.poll(() => seen.served.calls, { timeout: 15_000 }).toBe(calls + 1);
      await page.waitForTimeout(500);
      expect(seen.served.calls).toBe(calls + 1);
      expect(seen.problems).toEqual([]);
    });

    test('agreeing sends one press with the option and the amount shown, and the progress line takes the place of Approve at the width of the action row, rewording once after 10 seconds', async ({ page }) => {
      await page.clock.install();
      const seen = await open(page, 'open');
      seen.approve.expected = true;
      const release = holdPress(seen);
      await agreeTo(page);
      await expect(progressLines(page)).toHaveCount(1);
      await expect(progressLines(page)).toHaveText('Canceling 172 purchase order lines\u2026');
      await expect.poll(() => seen.approve.bodies).toEqual([{ optionId: 'cancel', amountShown: '343457.50' }]);
      await expect(approve(page)).toHaveCount(0);
      expect(await progressLines(page).evaluate((line) => line.closest('.actions') !== null && line.closest('ocu-option-block') === document.querySelector('ocu-option-block'))).toBe(true);
      const [line, actions] = [await box(progressLines(page)), await box(blocks(page).first().locator('.actions'))];
      expect(line.width).toBeCloseTo(actions.width, 0);
      expect(await style(progressLines(page), 'background-color', 'border-top-color')).toEqual([color('sunken'), color('line')]);
      await expect(page.locator('ocu-banner')).toHaveCount(0);
      await page.clock.fastForward(10_000);
      await expect(progressLines(page)).toHaveText(strings['press.progress.later']);
      await page.clock.fastForward(30_000);
      await expect(progressLines(page)).toHaveText(strings['press.progress.later']);
      for (const item of await contrastOf(page, 'ocu-option-block ocu-progress-line')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect((await stepStates(page)).slice(0, 4)).toEqual(['done', 'done', 'current', 'upcoming']);
      release();
      await expect(noticeOf(page)).toBeVisible();
      expect(seen.approve.bodies).toHaveLength(1);
      expect(seen.stray).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('an answer that took effect opens the home view at the top with the success notice above the count, the count marked, and the guide steps 2 and 3 done', async ({ page }) => {
      await page.setViewportSize({ width: 1024, height: 420 });
      const seen = await open(page, 'open', { features: [...FEATURES, 'log'] });
      seen.approve.expected = true;
      seen.list.answer = lists.oneDecision;
      const listed = seen.list.calls;
      const release = holdPress(seen);
      await page.evaluate(() => window.scrollTo(0, 100));
      await agreeTo(page);
      await expect(progressLines(page)).toHaveCount(1);
      release();
      const notice = noticeOf(page);
      await expect(notice).toBeVisible();
      await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
      expect(await scrolled(page)).toBe(0);
      await expect.poll(() => page.evaluate(() => location.hash)).toMatch(/^#?\/?$/);
      await expect(notice.locator('.lead')).toHaveText(strings['press.notice.done']);
      await expect(notice.locator('.sentence').first()).toHaveText('You canceled 172 purchase order lines.');
      await expect(notice.locator('.shown')).toHaveText('Value on order for covered parts: $415,894.50 \u2192 $72,437.00.');
      await expect(notice.locator('.sentence').last()).toHaveText('1 decision left.');
      expect(await notice.locator('.spoken').textContent()).toBe('Value on order for covered parts: from $415,894.50 to $72,437.00.');
      expect((await box(notice.locator('.spoken'))).width).toBeLessThanOrEqual(2);
      expect(await style(notice, 'background-color', 'border-left-color', 'border-left-width')).toEqual([color('success-soft'), color('success-ink'), `${px('state-bar')}px`]);
      expect(await style(notice.locator('.lead'), 'color', 'font-weight')).toEqual([color('success-ink'), typography['body-strong']['fontWeight']]);
      await expect(notice.locator('a')).toHaveText(strings['press.notice.log']);
      await expect(notice.locator('a')).toHaveAttribute('href', '#/log');
      const [noticeBox, countBox] = [await box(notice), await box(page.locator('ocu-decision-count h1'))];
      expect(noticeBox.bottom).toBeLessThanOrEqual(countBox.top);
      await expect(page.locator('ocu-decision-count h1')).toHaveText('1 decision');
      expect((await stepStates(page)).slice(0, 4)).toEqual(['done', 'done', 'done', 'current']);
      for (const item of await contrastOf(page, 'ocu-approve-notice')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      await expect(page.locator('ocu-decision-row')).toHaveCount(1);
      expect(seen.approve.bodies).toHaveLength(1);
      expect(seen.list.calls).toBeGreaterThan(listed);
      expect(seen.stray).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('the count carries the changed look after an applied answer: the highlight fill that fades, and the neutral "Changed" pill after it', async ({ page }) => {
      const seen = await open(page, 'open');
      seen.approve.expected = true;
      seen.list.answer = lists.oneDecision;
      await agreeTo(page);
      const figure = page.locator('ocu-decision-count h1');
      await expect(figure).toHaveText('1 decision');
      await expect(figure).toHaveClass(/changed/);
      expect(await style(figure, 'animation-name', 'animation-duration', 'animation-timing-function')).toEqual([expect.stringMatching(/decision-count-fade$/), '2s', 'ease-out']);
      const fill = await figure.evaluate((element) => element.getAnimations().map((animation) => (animation.effect as KeyframeEffect).getKeyframes().map((frame) => frame['backgroundColor'])));
      expect(fill).toEqual([[color('highlight'), 'rgba(0, 0, 0, 0)']]);
      const pill = page.locator('ocu-decision-count ocu-status-pill');
      await expect(pill).toHaveText(strings['kpis.tile.changed']);
      expect(await style(pill, 'background-color', 'color')).toEqual([color('neutral-soft'), color('ink')]);
      const [figureBox, pillBox] = [await box(figure), await box(pill)];
      expect(pillBox.left).toBeGreaterThanOrEqual(figureBox.right);
      expect(Math.round(pillBox.left - (figureBox.right - px('6')))).toBe(px('8'));
      const sentence = await box(page.locator('ocu-decision-count .line'));
      expect(sentence.left).toBeGreaterThan(pillBox.left);
      for (const item of await contrastOf(page, 'ocu-decision-count')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      await expect.poll(() => figure.evaluate((element) => element.getAnimations().length)).toBe(0);
      await expect(pill).toBeVisible();
      expect(seen.problems).toEqual([]);
    });

    test('a second answer that marks the count again while it is still marked fades its fill once more on the count the reader is looking at', async ({ page }) => {
      const seen = await open(page, 'open');
      seen.approve.expected = true;
      seen.list.answer = lists.oneDecision;
      await agreeTo(page);
      const figure = page.locator('ocu-decision-count h1');
      const fades = (): Promise<number> => figure.evaluate((element) => element.getAnimations().length);
      await expect(figure).toHaveClass(/changed/);
      await expect.poll(fades).toBe(0);
      const release = holdPress(seen);
      await page.locator('ocu-decision-row button').first().click();
      await expect(radios(page)).toHaveCount(3);
      await radios(page).nth(2).click();
      await pressApprove(page);
      await expect(progressLines(page)).toHaveCount(1);
      await page.locator('ocu-back-link a').click();
      await expect(figure).toHaveClass(/changed/);
      await expect.poll(fades).toBe(0);
      release();
      await expect.poll(() => seen.approve.bodies.length).toBe(2);
      await expect.poll(fades).toBe(1);
      await expect(figure).toHaveClass(/changed/);
      expect(seen.problems).toEqual([]);
    });

    test('(QA) after an applied answer a state version move loads the list again in place: the count changes, the notice and the mark stay, and the notice never holds focus', async ({ page }) => {
      const seen = await open(page, 'open', { features: [...FEATURES, 'log'] });
      seen.approve.expected = true;
      seen.list.answer = lists.oneDecision;
      await agreeTo(page);
      const notice = noticeOf(page);
      await expect(notice).toBeVisible();
      await expect(page.locator('ocu-decision-count h1')).toHaveText('1 decision');
      await expect(notice.locator('xpath=ancestor::*[@role="status" or @aria-live]')).toHaveCount(0);
      const sentence = (await notice.locator('.sentence').first().textContent()) ?? '';
      expect(sentence).not.toBe('');
      await expect(page.locator('main#ocu-main > ocu-status')).toContainText(sentence);
      expect(await page.evaluate(() => document.activeElement?.closest('ocu-approve-notice') ?? null)).toBeNull();
      expect(await notice.evaluate((element) => element.querySelector('[tabindex]') === null && !element.hasAttribute('tabindex'))).toBe(true);
      seen.list.answer = lists.mustShip;
      const listed = seen.list.calls;
      seen.instance.stateVersion = '1-9';
      await expect.poll(() => seen.list.calls, { timeout: 15_000 }).toBeGreaterThan(listed);
      await expect(page.locator('ocu-decision-count h1')).toHaveText('2 decisions');
      await expect(notice).toBeVisible();
      await expect(page.locator('ocu-decision-count h1')).toHaveClass(/changed/);
      await expect(page.locator('ocu-decision-count ocu-status-pill')).toHaveText(strings['kpis.tile.changed']);
      expect(seen.approve.bodies).toHaveLength(1);
      expect(seen.problems).toEqual([]);
    });

    test('(QA) a count that changes for a version move no press of this screen made is not marked, and no notice stands above it', async ({ page }) => {
      const seen = await open(page, 'open', { at: '/' });
      await expect(page.locator('ocu-decision-count h1')).toHaveText('2 decisions');
      seen.list.answer = lists.oneDecision;
      const listed = seen.list.calls;
      seen.instance.stateVersion = '1-9';
      await expect.poll(() => seen.list.calls, { timeout: 15_000 }).toBeGreaterThan(listed);
      await expect(page.locator('ocu-decision-count h1')).toHaveText('1 decision');
      await expect(page.locator('ocu-decision-count h1')).not.toHaveClass(/changed/);
      await expect(page.locator('ocu-decision-count ocu-status-pill')).toHaveCount(0);
      await expect(page.locator('ocu-approve-notice')).toHaveCount(0);
      expect(await page.locator('ocu-decision-count h1').evaluate((element) => element.getAnimations().length)).toBe(0);
      expect(seen.problems).toEqual([]);
    });

    test('with reduced motion the count shows the pill alone', async ({ page }) => {
      await page.emulateMedia({ reducedMotion: 'reduce' });
      const seen = await open(page, 'open');
      seen.approve.expected = true;
      seen.list.answer = lists.oneDecision;
      await agreeTo(page);
      const figure = page.locator('ocu-decision-count h1');
      await expect(figure).toHaveText('1 decision');
      await expect(page.locator('ocu-decision-count ocu-status-pill')).toHaveText(strings['kpis.tile.changed']);
      expect(await style(figure, 'animation-name')).toEqual(['none']);
      expect(await figure.evaluate((element) => element.getAnimations().length)).toBe(0);
      expect(await style(figure, 'background-color')).toEqual(['rgba(0, 0, 0, 0)']);
      expect(seen.problems).toEqual([]);
    });

    test('a choice that changes nothing is recorded: "Recorded.", the served sentence, and no step before the press', async ({ page }) => {
      const seen = await open(page, 'open');
      seen.approve.expected = true;
      seen.approve.answer = presses.recorded;
      seen.list.answer = lists.oneDecision;
      await radios(page).nth(2).click();
      await pressApprove(page);
      await expect(page.locator('ocu-large-amount-step')).toHaveCount(0);
      await expect(noticeOf(page).locator('.lead')).toHaveText(strings['press.notice.recorded']);
      await expect(noticeOf(page).locator('.sentence')).toHaveText(['You kept the 3-week rule. Nothing was changed.', '1 decision left.']);
      await expect.poll(() => seen.approve.bodies).toEqual([{ optionId: 'keep', amountShown: null }]);
      for (const item of await contrastOf(page, 'ocu-approve-notice')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect(seen.problems).toEqual([]);
    });

    test('a refused press opens the home view at the top with the warning notice above the count and the list loaded again, and marks nothing', async ({ page }) => {
      const seen = await open(page, 'open');
      seen.approve.expected = true;
      seen.approve.status = 409;
      seen.approve.answer = presses.refused;
      const listed = seen.list.calls;
      await agreeTo(page);
      const notice = noticeOf(page);
      await expect(notice).toBeVisible();
      await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
      expect(await scrolled(page)).toBe(0);
      await expect(notice).toHaveText(strings['common.error.not-open']);
      expect(await style(notice, 'background-color', 'border-left-color')).toEqual([color('warning-soft'), color('warning-ink')]);
      await expect(notice.locator('ocu-icon')).toHaveCount(1);
      const [noticeBox, countBox] = [await box(notice), await box(page.locator('ocu-decision-count h1'))];
      expect(noticeBox.bottom).toBeLessThanOrEqual(countBox.top);
      expect(seen.list.calls).toBeGreaterThan(listed);
      await expect(page.locator('ocu-decision-count ocu-status-pill')).toHaveCount(0);
      await expect(page.locator('ocu-decision-count h1')).not.toHaveClass(/changed/);
      for (const item of await contrastOf(page, 'ocu-approve-notice')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect((await stepStates(page)).slice(0, 4)).toEqual(['done', 'done', 'current', 'upcoming']);
      expect(seen.stray).toEqual([]);
      expect(seen.problems.filter((problem) => !problem.includes('409'))).toEqual([]);
    });

    test('a not-ready refusal opens the home view with the warning notice that reads the not-ready message, and marks nothing', async ({ page }) => {
      const seen = await open(page, 'open');
      seen.approve.expected = true;
      seen.approve.status = presses.errorStatus.notReady;
      seen.approve.answer = presses.notReady;
      const listed = seen.list.calls;
      await agreeTo(page);
      const notice = noticeOf(page);
      await expect(notice).toBeVisible();
      await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
      expect(await scrolled(page)).toBe(0);
      await expect(notice).toHaveText(strings['common.error.not-ready']);
      expect(await style(notice, 'background-color', 'border-left-color')).toEqual([color('warning-soft'), color('warning-ink')]);
      expect(seen.list.calls).toBeGreaterThan(listed);
      await expect(page.locator('ocu-decision-count ocu-status-pill')).toHaveCount(0);
      for (const item of await contrastOf(page, 'ocu-approve-notice')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect(seen.stray).toEqual([]);
      expect(seen.problems.filter((problem) => !problem.includes('409'))).toEqual([]);
    });

    test('no outcome (503) shows the warning notice where Approve was and offers Approve again, then the approved line once a refetch reads the decision settled (DW-757)', async ({ page }) => {
      const seen = await open(page, 'open', { features: [...FEATURES, 'log'] });
      seen.approve.expected = true;
      seen.approve.status = 503;
      seen.approve.answer = presses.noOutcome;
      await agreeTo(page);
      const notice = blocks(page).first().locator('.actions ocu-result-notice');
      await expect(notice).toBeVisible();
      await expect(notice).toContainText(strings['press.notice.no-outcome']);
      await expect(notice).toContainText(strings['shell.failure.no-answer']);
      await expect(notice.locator('a')).toHaveText(strings['shell.failure.open-log']);
      await expect(notice.locator('a')).toHaveAttribute('href', '#/log');
      expect(await style(notice, 'background-color', 'border-left-color')).toEqual([color('warning-soft'), color('warning-ink')]);
      await expect(page.locator('ocu-failure-notice')).toHaveCount(0);
      await expect(page.locator('ocu-decision-detail').getByText(strings['shell.failure.message'])).toHaveCount(0);
      await expect(approve(page)).toHaveCount(1);
      await expect(progressLines(page)).toHaveCount(0);
      for (const item of await contrastOf(page, 'ocu-option-block .actions')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      // The decision as it reads once the press applied: the opened decision with the settled example's approval fields, on the option pressed.
      const settledHere = structuredClone({ ...answers.open, data: { ...answers.open.data, ...answers.settled.data, uid: OPEN_UID, title: OPEN_TITLE, options: answers.open.data.options, chosenOption: 'cancel' } });
      seen.served.answer = settledHere;
      seen.instance.stateVersion = '1-6';
      await expect(page.locator('ocu-decision-detail .approved-line')).toBeVisible({ timeout: 15_000 });
      await expect(page.locator('ocu-result-notice, ocu-failure-notice')).toHaveCount(0);
      await expect(approve(page)).toHaveCount(0);
      expect(seen.approve.bodies).toHaveLength(1);
      expect(seen.stray).toEqual([]);
      expect(seen.problems.filter((problem) => !problem.includes('503'))).toEqual([]);
    });

    test('no answer (500 internal) leaves the failure notice where Approve was, with the pointer to the decision log, and "Try again" reads the decision only', async ({ page }) => {
      const seen = await open(page, 'open', { features: [...FEATURES, 'log'] });
      seen.approve.expected = true;
      seen.approve.status = 500;
      seen.approve.answer = { code: 'internal', message: strings['common.error.internal'] };
      await agreeTo(page);
      const notice = blocks(page).first().locator('.actions ocu-failure-notice');
      await expect(notice).toBeVisible();
      await expect(notice).toContainText(strings['shell.failure.no-answer']);
      await expect(notice.locator('a')).toHaveText(strings['shell.failure.open-log']);
      await expect(notice.locator('a')).toHaveAttribute('href', '#/log');
      await expect(approve(page)).toHaveCount(0);
      await expect(progressLines(page)).toHaveCount(0);
      for (const item of await contrastOf(page, 'ocu-option-block .actions')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      const reads = seen.served.calls;
      await notice.locator('button').click();
      await expect(notice).toHaveCount(0);
      await expect(approve(page)).toHaveCount(1);
      expect(seen.served.calls).toBe(reads + 1);
      expect(seen.approve.bodies).toHaveLength(1);
      expect(seen.stray).toEqual([]);
      expect(seen.problems.filter((problem) => !problem.includes('500'))).toEqual([]);
    });

    test('a press while changes are stopped shows no notice, and the banner takes the place of Approve', async ({ page }) => {
      const seen = await open(page, 'open');
      seen.approve.expected = true;
      seen.approve.status = 409;
      seen.approve.answer = presses.stopped;
      seen.approve.stops = true;
      await agreeTo(page);
      await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.stopped-lead']);
      await expect(approve(page)).toHaveCount(0);
      await expect(page.locator('ocu-option-block .actions')).toHaveCount(0);
      await expect(page.locator('ocu-result-notice:not(ocu-banner *)')).toHaveCount(0);
      await expect(radios(page)).toHaveCount(3);
      expect(seen.approve.bodies).toHaveLength(1);
      expect(seen.problems.filter((problem) => !problem.includes('409'))).toEqual([]);
    });

    test('the failed outcome keeps its notice in the pressed block, and the view reads as failed after the refetch', async ({ page }) => {
      const seen = await open(page, 'open');
      seen.approve.expected = true;
      seen.approve.answer = presses.failed;
      await agreeTo(page);
      const notice = blocks(page).first().locator('.actions ocu-failure-notice');
      await expect(notice).toBeVisible();
      await expect(notice).not.toContainText(strings['shell.failure.no-answer']);
      await expect(notice.locator('a')).toHaveCount(0);
      await expect(approve(page)).toHaveCount(0);
      for (const item of await contrastOf(page, 'ocu-option-block .actions')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      const failedHere = structuredClone(answers.failed);
      failedHere.data.uid = OPEN_UID;
      failedHere.data.title = OPEN_TITLE;
      seen.served.answer = failedHere;
      seen.instance.stateVersion = '1-5';
      await expect(page.locator('ocu-decision-detail .failed')).toBeVisible({ timeout: 15_000 });
      await expect(notice).toBeVisible();
      await expect(approve(page)).toHaveCount(0);
      expect(seen.approve.bodies).toHaveLength(1);
      expect(seen.problems).toEqual([]);
    });

    for (const name of ['open', 'withNotes'] as const) {
      test(`DW-337: the ${name} decision and its step never scroll the page sideways below 768 px, notes and the deadline sit under their line, and 1024 keeps the note column`, async ({ page }) => {
        const seen = await open(page, name);
        // The guide strip is Epic 4's and is measured by its own tests; the sweep measures the screen's own views with it hidden.
        await page.evaluate(() => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(false));
        const sideways = (): Promise<string[]> =>
          page.evaluate(() => {
            const width = document.documentElement.clientWidth;
            const wide = Array.from(document.querySelectorAll('body *')).filter((element) => element.getBoundingClientRect().right > width + 0.5);
            return (document.scrollingElement?.scrollWidth ?? 0) <= width ? [] : wide.map((element) => `${element.tagName.toLowerCase()}.${element.className} ${Math.round(element.getBoundingClientRect().right)}`).slice(0, 8);
          });
        for (const width of viewportWidthsBelowTheBreakpoint) {
          await page.setViewportSize({ width, height: 900 });
          await drawn(page);
          expect(await sideways(), `${width} px`).toEqual([]);
          const [money, deadline] = [await box(page.locator('ocu-decision-detail .top .field').nth(0)), await box(page.locator('ocu-decision-detail .top .field').nth(1))];
          expect(deadline.top, `${width} px`).toBeGreaterThanOrEqual(money.bottom);
          const notes = page.locator('ocu-decision-detail ocu-assumption-note');
          for (let at = 0; at < (await notes.count()); at += 1) {
            const note = await box(notes.nth(at));
            expect(note.right, `${width} px, note ${at}`).toBeLessThanOrEqual(width);
            const owner = notes.nth(at).locator('xpath=preceding-sibling::*[1]');
            const above = await box(owner);
            expect(note.top, `${width} px, note ${at}`).toBeGreaterThanOrEqual(above.bottom - 1);
          }
          await pressApprove(page);
          await expect(step(page)).toBeVisible();
          expect(await sideways(), `${width} px with the step`).toEqual([]);
          const shown = await box(step(page));
          expect(shown.left).toBeGreaterThanOrEqual(0);
          expect(shown.right).toBeLessThanOrEqual(width);
          expect(shown.width).toBeLessThanOrEqual(width - 2 * px('16') + 1);
          await step(page).locator('ocu-button-secondary button').click();
          await expect(step(page)).toHaveCount(0);
        }
        await page.setViewportSize({ width: 1024, height: 768 });
        await drawn(page);
        const [money, deadline] = [await box(page.locator('ocu-decision-detail .top .field').nth(0)), await box(page.locator('ocu-decision-detail .top .field').nth(1))];
        expect(deadline.width).toBeCloseTo(noteColumn, 0);
        expect(deadline.left).toBeGreaterThan(money.right);
        if (name === 'withNotes') {
          const note = await box(page.locator('ocu-decision-detail .fact ocu-assumption-note').first());
          expect(note.width).toBeCloseTo(noteColumn, 0);
        }
        expect(seen.stray).toEqual([]);
        expect(seen.problems).toEqual([]);
      });
    }
  });
}

// The lines and week tables of a decision's page and the large-amount step at phone width: below 48rem each line of a table stacks
// with every value after its column heading and no heading over an empty value, and from 768 px, and in print, it is a table with its
// head row.
test.describe('the decision page at phone width', () => {
  test.use({ viewport: { width: 1024, height: 900 }, timezoneId: ZONE, locale: 'en-US' });
  const linkOf = (page: Page): Locator => page.locator('ocu-decision-detail .rows-line button');
  /**
   * The head cells' texts of a lines table, the top rule of its first body line, and for each body line the text, the label and the
   * display of each cell.
   */
  const readTable = (table: Locator) =>
    table.evaluate((element) => {
      const headings = Array.from(element.querySelectorAll('thead tr > *')).map((cell) => (cell.textContent ?? '').trim());
      const lines = Array.from(element.querySelectorAll('tbody tr:not(.note-row)')).map((line) =>
        Array.from(line.children).map((cell, place) => {
          const before = getComputedStyle(cell, '::before');
          const words = cell.querySelector('.words');
          return {
            place,
            heading: headings[place] ?? '',
            text: (cell.textContent ?? '').trim(),
            content: before.content,
            color: before.color,
            numeric: cell.classList.contains('num'),
            nowrap: words === null ? '' : getComputedStyle(words).whiteSpace,
            wordsHeight: words === null ? 0 : words.getBoundingClientRect().height,
            lineHeight: words === null ? 0 : Number.parseFloat(getComputedStyle(words).lineHeight),
          };
        }),
      );
      const first = element.querySelector('tbody tr') as Element;
      return { headings, lines, head: getComputedStyle(element.querySelector('thead') as Element).display, table: getComputedStyle(element).display, firstRule: getComputedStyle(first).borderTopWidth };
    });

  for (const [name, rows] of [
    ['open', 'decisionRows'],
    ['withWeeks', 'wide'],
  ] as const) {
    for (const width of [390, 600]) {
      test(`phone width ${width}: the ${name} decision's opened tables stack each line with every value after its heading, and no word breaks`, async ({ page }) => {
        await page.setViewportSize({ width, height: 900 });
        const seen = await open(page, name, { rows });
        await page.evaluate(() => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(false));
        const links = linkOf(page);
        const count = await links.count();
        for (let at = 0; at < count; at += 1) await links.nth(at).click();
        const tables = page.locator('ocu-decision-detail .rows-line table');
        await expect(tables).toHaveCount(count);
        await drawn(page);
        expect.soft(await wordsOnTwoLines(page.locator('ocu-decision-detail')), 'no word of the page on two lines').toEqual([]);
        expect.soft(await noSideways(page), 'no sideways scroll').toBe(true);
        let labeled = 0;
        let numbers = 0;
        let blanks = 0;
        for (let at = 0; at < count; at += 1) {
          const found = await readTable(tables.nth(at));
          expect(found.head, `table ${at}: the head row is not displayed`).toBe('none');
          expect(found.table, `table ${at}`).toBe('block');
          expect(found.lines.length).toBeGreaterThan(0);
          expect(found.firstRule, `table ${at}: no rule above the first line`).toBe('0px');
          for (const line of found.lines) {
            for (const cell of line.slice(1)) {
              if (cell.text === '') {
                blanks += 1;
                expect(['none', 'normal'], `table ${at}, cell ${cell.place}: an empty value has no label`).toContain(cell.content);
                continue;
              }
              if (cell.heading === '') continue;
              labeled += 1;
              expect(cell.content, `table ${at}, cell ${cell.place}: the heading is its label`).toBe(`"${cell.heading}"`);
              expect(cell.color, `table ${at}, cell ${cell.place}: the label is muted`).toBe(rgb(colors.light['ink-muted']));
              if (cell.numeric) {
                numbers += 1;
                expect(cell.nowrap, `table ${at}, cell ${cell.place}: a number stays on one line`).toBe('nowrap');
                expect(cell.wordsHeight, `table ${at}, cell ${cell.place}: a number stands on one line`).toBeLessThanOrEqual(cell.lineHeight * 1.5);
              }
            }
          }
        }
        expect(labeled, 'some value is labeled').toBeGreaterThan(0);
        expect(numbers, 'some number is checked').toBeGreaterThan(0);
        if (name === 'withWeeks') expect(blanks, 'some empty value is checked').toBeGreaterThan(0);
        if (name === 'open') {
          await pressApprove(page);
          await expect(step(page)).toBeVisible();
          await drawn(page);
          expect(await wordsOnTwoLines(step(page)), 'no word of the step on two lines').toEqual([]);
          expect(await noSideways(page), 'no sideways scroll with the step').toBe(true);
        }
        expect(seen.problems).toEqual([]);
      });
    }
  }

  for (const width of [768, 1366]) {
    test(`phone width pin ${width}: an opened lines table is a table with its head row and no label`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      const seen = await open(page, 'open');
      await linkOf(page).first().click();
      const table = page.locator('ocu-decision-detail .rows-line table');
      await expect(table).toHaveCount(1);
      const found = await readTable(table);
      expect(found.table).toBe('table');
      expect(found.head).toBe('table-header-group');
      expect(found.lines.length).toBeGreaterThan(0);
      for (const line of found.lines) for (const cell of line) expect(['none', 'normal'], `cell ${cell.place} has no label`).toContain(cell.content);
      expect(seen.problems).toEqual([]);
    });
  }

  // From 768 px a number never wraps: each amount and count of an opened lines table stands on one line, the table stays inside its
  // box (which clips) and the page does not scroll sideways. `wide` is the seven-column table of long texts.
  for (const width of [768, 1024, 1366]) {
    for (const rows of ['decisionRows', 'wide'] as const) {
      test(`lines one line ${width}: the ${rows} lines' amounts and counts stand on one line, inside their box, with no sideways scroll`, async ({ page }) => {
        await page.setViewportSize({ width, height: 900 });
        const seen = await open(page, 'open', { rows });
        await page.evaluate(() => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(false));
        await linkOf(page).first().click();
        const table = page.locator('ocu-decision-detail .rows-line table');
        await expect(table).toHaveCount(1);
        await drawn(page);
        const found = await readTable(table);
        expect(found.table).toBe('table');
        let numbers = 0;
        for (const line of found.lines) {
          for (const cell of line) {
            if (!cell.numeric || cell.text === '') continue;
            numbers += 1;
            expect.soft(cell.wordsHeight, `cell ${cell.place} (${cell.text}): a number stands on one line`).toBeLessThanOrEqual(cell.lineHeight * 1.5);
            expect.soft(cell.nowrap, `cell ${cell.place} (${cell.text}): a number is not allowed to wrap`).toBe('nowrap');
          }
        }
        expect(numbers, 'some number is checked').toBeGreaterThan(0);
        const fit = await table.evaluate((element) => {
          const outer = (element.closest('.box') as Element).getBoundingClientRect();
          const inner = element.getBoundingClientRect();
          return { overhang: inner.right - outer.right, clipped: (element.closest('.box') as HTMLElement).scrollWidth - (element.closest('.box') as HTMLElement).clientWidth };
        });
        expect(fit.overhang, 'the table ends inside its box').toBeLessThanOrEqual(0.5);
        expect(fit.clipped, 'nothing of the table is clipped').toBeLessThanOrEqual(0);
        expect(await noSideways(page), 'no sideways scroll').toBe(true);
        expect(seen.problems).toEqual([]);
      });
    }
  }

  // The same for both tables of a decision that has a week table, and for the seven-column table printed on a page about 720 px wide.
  const numbersFit = async (page: Page, count: number): Promise<void> => {
    const tables = page.locator('ocu-decision-detail .rows-line table');
    await expect(tables).toHaveCount(count);
    await drawn(page);
    for (let place = 0; place < count; place += 1) {
      const found = await readTable(tables.nth(place));
      const numbers = found.lines.flat().filter((cell) => cell.numeric && cell.text !== '');
      expect(numbers.length, `table ${place}: some number is checked`).toBeGreaterThan(0);
      for (const cell of numbers) expect.soft(cell.wordsHeight, `table ${place}, cell ${cell.place} (${cell.text}): one line`).toBeLessThanOrEqual(cell.lineHeight * 1.5);
      const fit = await tables.nth(place).evaluate((element) => {
        const outer = element.closest('.box') as HTMLElement;
        return { overhang: element.getBoundingClientRect().right - outer.getBoundingClientRect().right, clipped: outer.scrollWidth - outer.clientWidth };
      });
      expect(fit.overhang, `table ${place} ends inside its box`).toBeLessThanOrEqual(0.5);
      expect(fit.clipped, `nothing of table ${place} is clipped`).toBeLessThanOrEqual(0);
    }
  };
  for (const width of [768, 1024, 1366]) {
    test(`lines one line ${width}: the lines and the week table of a decision with weeks keep each number on one line, inside their boxes`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      const seen = await open(page, 'withWeeks');
      await page.evaluate(() => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(false));
      await linkOf(page).nth(0).click();
      await linkOf(page).nth(1).click();
      await numbersFit(page, 2);
      expect(await noSideways(page), 'no sideways scroll').toBe(true);
      expect(seen.problems).toEqual([]);
    });
  }
  test('lines one line print: the seven-column lines printed on a page about 720 px wide keep each number on one line, inside the box', async ({ page }) => {
    await page.setViewportSize({ width: 720, height: 900 });
    const seen = await open(page, 'open', { rows: 'wide' });
    await linkOf(page).first().click();
    await page.emulateMedia({ media: 'print' });
    await numbersFit(page, 1);
    expect(seen.problems).toEqual([]);
  });

  test('phone width print: an opened lines table printed from a 600 px window is a table with its head row', async ({ page }) => {
    await page.setViewportSize({ width: 600, height: 900 });
    const seen = await open(page, 'open');
    await linkOf(page).first().click();
    const table = page.locator('ocu-decision-detail .rows-line table');
    await expect(table).toHaveCount(1);
    await page.emulateMedia({ media: 'print' });
    await drawn(page);
    const found = await readTable(table);
    expect(found.table).toBe('table');
    expect(found.head).toBe('table-header-group');
    expect(seen.problems).toEqual([]);
  });
});

// The line that names the product's issue, at phone width, with an id of 36 characters in the shape a real instance serves: the
// line is there once, whole words only (a break after a hyphen is a word break), and the page does not scroll sideways.
test.describe('the decision page issue line at phone width', () => {
  test.use({ viewport: { width: 1024, height: 900 }, timezoneId: ZONE, locale: 'en-US' });
  const GUID = 'F83D469A-F507-11F1-97EE-52C4903992DA';
  const keys = { open: 'decision-detail.issue.open', settled: 'decision-detail.issue.settled', failed: 'decision-detail.issue.failed' } as const;

  for (const name of ['open', 'settled', 'failed'] as const) {
    for (const width of [390, 600]) {
      test(`phone width issue ${width}: the ${name} decision's issue line keeps whole words and the page does not scroll sideways`, async ({ page }) => {
        await page.setViewportSize({ width, height: 900 });
        const answer = structuredClone(answers[name]);
        (answer.data as { issueUid: string | null }).issueUid = GUID;
        const seen = await open(page, name, { answer });
        const line = page.locator('ocu-decision-detail section.panel > .issue');
        await expect(line).toHaveCount(1);
        await expect(line).toHaveText(strings[keys[name]].replace('{issue}', GUID));
        expect.soft(await wordsOnTwoLines(page.locator('ocu-decision-detail')), 'no word of the page on two lines').toEqual([]);
        expect.soft(await noSideways(page), 'no sideways scroll').toBe(true);
        const inside = await line.evaluate((element) => {
          const rect = element.getBoundingClientRect();
          return rect.left >= 0 && rect.right <= document.documentElement.clientWidth && element.scrollWidth <= element.clientWidth;
        });
        expect(inside, 'the line stays inside the window').toBe(true);
        expect(seen.problems).toEqual([]);
      });
    }
  }
});
