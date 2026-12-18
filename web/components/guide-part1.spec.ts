import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { formatInstant } from '../src/app/shell/clock-time';
import { fill } from '../src/app/shell/text.pipe';
import { StringKey, strings } from '../src/generated/strings';
import { confirmAnswers, decisionLists, pressAnswers, readContract, rowsAnswers, stripAnswers } from '../tools/contract-examples.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { box, boxesOf, newInstance, stubInstance, watchProblems } from './stub';

// Part 1's words in Chromium, on the guide harness of the gallery build (dist-gallery/, address `?guide`). The harness has its own
// test steps, so the real Part 1 line is measured by putting its text into the strip's "Next" words: every one-line text takes one
// line and keeps the strip's measured one-line height at 1024, the first line takes two, and the strip fits a 320 and a 375 px page
// at step 1, at step 4 and at the finish (DW-346). The printed page leaves off the guide's "Next step" pill (DW-492). The words come
// from the generated strings, never typed. The widths the limits were measured at (a line of 394 px against the 408 px "Next" line, a
// 671 px header at 320 px) are those of exact glyph widths: in Chromium the root's `text-rendering: geometricPrecision` gives them on
// Linux as well (form controls keep the browser's own `auto`; none of these texts is in one).

let server: { url: string; close: () => Promise<void> };

test.beforeAll(async () => {
  const folder = path.resolve('dist-gallery');
  if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `npm run gallery`, which builds it first');
  server = await serveDist(folder);
});

test.afterAll(async () => {
  await server?.close();
});

/** The four labels of Part 1, in step order. */
const LABELS: readonly StringKey[] = ['guide-part-one.open.label', 'guide-part-one.read.label', 'guide-part-one.approve.label', 'guide-part-one.log.label'];
/** The one-line "Next" texts of Part 1; the first line takes two lines at 1024. */
const ONE_LINE: readonly StringKey[] = ['guide-part-one.read.notes', 'guide-part-one.read.reason', 'guide-part-one.read.job', 'guide-part-one.approve.approve', 'guide-part-one.approve.confirm', 'guide-part-one.log.next'];
const FIRST: StringKey = 'guide-part-one.open.first';

async function open(page: Page): Promise<string[]> {
  const instance = newInstance({ features: ['status'] });
  const problems = watchProblems(page);
  await stubInstance(page, instance);
  await page.goto(`${server.url}?guide#/`);
  await page.locator('ocu-app-header .readout').first().waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return problems;
}

const strip = (page: Page): Locator => page.locator('ocu-guide-strip');
const words = (page: Page): Locator => page.locator('ocu-guide-strip .next-words');

/** Puts Part 1's text in the "Next" words, as the strip would show it for that step. */
const say = (page: Page, key: StringKey): Promise<void> => words(page).evaluate((node, text) => void (node.textContent = text), strings[key]);

/** Puts Part 1's four labels on the first part's four steps, as the strip would show them. */
const label = (page: Page): Promise<void> =>
  page.locator('ocu-guide-strip .part').first().locator('li.step').evaluateAll(
    (items, texts) =>
      items.forEach((item, at) => {
        const words = item.querySelector('a') ?? item.querySelector('span:not(.disc):not(.state-words)');
        if (words !== null) words.textContent = texts[at];
      }),
    LABELS.map((key) => strings[key]),
  );

/** Presses the probe buttons of the harness's view, one for each event named. */
async function press(page: Page, ...events: string[]): Promise<void> {
  if (!page.url().endsWith('#/zz-guide')) {
    await page.evaluate(() => {
      window.location.hash = '#/zz-guide';
    });
    await page.locator('ocu-zz-guide-view').waitFor();
  }
  for (const event of events) await page.locator(`[data-probe="report-${event}"] button`).click();
}

/** The time the demo's "List starts fresh" field shows, from the screen's own formatter in the tests' time zone. */
const FRESH_TIME = formatInstant('2026-12-11T15:19:00Z', 'time', 'America/New_York') ?? 'no time';

/** The "nothing open" texts as the strip shows them: the local line, the line of an install with no saved copy, and the demo's line with its field's label and time. */
const NOTHING: readonly { readonly name: string; readonly text: string }[] = [
  { name: 'local', text: strings['guide-part-one.nothing.local'] },
  { name: 'local, no saved copy', text: strings['guide-part-one.nothing.local-no-reset'] },
  { name: 'demo', text: `${strings['guide-part-one.nothing.demo']} ${strings['shell.header.starts-fresh']} ${FRESH_TIME}` },
];

/**
 * The longest finish paragraphs Part 1 can give, built from the catalog and the contract's fixtures, each with the decision list's
 * first title (longer than the job's): an approved figure, a confirmed figure and the result's own sentence, each with the
 * fresh-list sentence (longer than either log sentence), then the longest task-checks line (some checks with no data), the rules
 * sentence and the pointer.
 */
const approvedData = pressAnswers(readContract('decisions')).applied.data;
const confirmedData = confirmAnswers(readContract('strip')).withMoved.data;
const approvedTitle = decisionLists(readContract('decisions')).mustShip.data.groups.flatMap((group: { decisions: { title: string }[] }) => group.decisions)[0].title as string;
const effectOf = (data: { effect: { name: string; before: { text: string }; after: { text: string } }[] }): Record<string, string> => ({
  figure: data.effect[0].name,
  before: data.effect[0].before.text,
  after: data.effect[0].after.text,
});
const fillIn = (key: StringKey, params: Record<string, string | number>): string => fill(strings[key], params);
const TAIL = [fillIn('guide.finish.checks-no-data', { n: 3, total: 4, none: 1 }), strings['guide.finish.rules'], strings['guide.finish.more']];
const FRESH = strings['guide-part-one.finish.fresh'];
const FINISHES: readonly { readonly name: string; readonly text: string }[] = [
  {
    name: 'an approved figure and the fresh-list sentence',
    text: [fillIn('guide-part-one.finish.approved', { title: approvedTitle, ...effectOf(approvedData) }), FRESH, ...TAIL].join(' '),
  },
  {
    name: 'a confirmed figure and the fresh-list sentence',
    text: [fillIn('guide-part-one.finish.confirmed', { title: approvedTitle, ...effectOf(confirmedData) }), FRESH, ...TAIL].join(' '),
  },
  {
    name: 'no figure and the fresh-list sentence',
    text: [fillIn('guide-part-one.finish.approved-said', { title: approvedTitle, sentence: approvedData.sentence }), FRESH, ...TAIL].join(' '),
  },
];

test.describe('at 1024 by 768', () => {
  test.use({ colorScheme: 'light', viewport: { width: 1024, height: 768 }, timezoneId: 'America/New_York', locale: 'en-US' });

  test('the root and the measured "Next" words lay out text with exact glyph widths', async ({ page }) => {
    const problems = await open(page);
    const rendering = (selector: string): Promise<string> => page.locator(selector).first().evaluate((node) => getComputedStyle(node).textRendering);
    expect(await rendering('html')).toBe('geometricprecision');
    expect(await rendering('ocu-guide-strip .next-words')).toBe('geometricprecision');
    expect(problems).toEqual([]);
  });

  test('each one-line text of Part 1 is one line and keeps the strip\'s one-line height; the first line takes two', async ({ page }) => {
    const problems = await open(page);
    await say(page, FIRST);
    expect((await box(words(page))).height).toBeCloseTo(52, 0);
    // The four real labels take the place of the harness's own and leave the strip's height as it was.
    const withHarnessLabels = (await box(strip(page))).height;
    await label(page);
    expect((await box(strip(page))).height).toBeCloseTo(withHarnessLabels, 0);
    // Without Part 2 the strip is shorter than the measured 271, so each text is measured against the strip with the first line: one
    // line less is 26 px less, the 245 of a one-line strip against the 271 of guide.spec.ts.
    const twoLines = (await box(strip(page))).height;
    for (const key of ONE_LINE) {
      await say(page, key);
      expect((await box(words(page))).height, key).toBeCloseTo(26, 0);
      expect(Math.abs(twoLines - (await box(strip(page))).height - 26), key).toBeLessThanOrEqual(1);
    }
    expect(problems).toEqual([]);
  });

  test('each "nothing open" text, with "Open it" shown, is at most two lines and leaves the strip no taller than the first line does', async ({ page }) => {
    const problems = await open(page);
    await press(page, 'decision-open', 'approve-pressed', 'approve-applied');
    await expect(page.locator('ocu-guide-strip ocu-button-primary button')).toHaveText(strings['guide.strip.open']);
    await say(page, FIRST);
    const withFirst = (await box(strip(page))).height;
    for (const { name, text } of NOTHING) {
      await words(page).evaluate((node, shown) => void (node.textContent = shown), text);
      expect((await box(words(page))).height, name).toBeLessThanOrEqual(52 + 1);
      expect((await box(strip(page))).height, name).toBeLessThanOrEqual(withFirst + 1);
    }
    expect(problems).toEqual([]);
  });

  test('the longest finish paragraphs keep the finish\'s height of four lines', async ({ page }) => {
    const problems = await open(page);
    await press(page, 'decision-open', 'approve-pressed', 'approve-applied', 'log-open');
    const summary = page.locator('ocu-guide-strip .summary');
    await expect(summary).toHaveCount(1);
    // The measured finish is 185 high with four lines (guide.spec.ts); the harness without Part 2 shows three, so the strip's chrome is
    // what is left over once the paragraph's own lines are taken out.
    const chrome = (await box(strip(page))).height - (await box(summary)).height;
    for (const { name, text } of FINISHES) {
      await summary.evaluate((node, shown) => void (node.textContent = shown), text);
      expect((await box(summary)).height, name).toBeLessThanOrEqual(4 * 26 + 1);
      expect((await box(strip(page))).height, name).toBeLessThanOrEqual(chrome + 4 * 26 + 1);
    }
    expect(chrome + 4 * 26).toBeCloseTo(185, 0);
    expect(problems).toEqual([]);
  });
});

for (const width of [320, 375]) {
  test.describe(`at ${width} px wide (DW-346)`, () => {
    test.use({ colorScheme: 'light', viewport: { width, height: 700 }, timezoneId: 'America/New_York', locale: 'en-US' });

    /** The page does not scroll sideways, and nothing in the strip ends past the page's width. */
    async function fits(page: Page, where: string): Promise<void> {
      const sizes = await page.evaluate(() => ({ scroll: document.documentElement.scrollWidth, client: document.documentElement.clientWidth }));
      expect(sizes.scroll, `${where}: scrollWidth`).toBeLessThanOrEqual(sizes.client);
      const ends = (await boxesOf(page.locator('ocu-guide-strip, ocu-guide-strip *'))).map((found) => found.right);
      expect(Math.max(...ends), `${where}: the widest right edge`).toBeLessThanOrEqual(width + 0.5);
    }

    test('the strip fits at step 1, at step 4 with "Open it", and at the finish', async ({ page }) => {
      const problems = await open(page);
      await label(page);
      await say(page, FIRST);
      await fits(page, 'step 1');
      await press(page, 'decision-open', 'approve-pressed', 'approve-applied');
      await expect(page.locator('ocu-guide-strip ocu-button-primary button')).toHaveText(strings['guide.strip.open']);
      await label(page);
      await say(page, 'guide-part-one.log.next');
      await fits(page, 'step 4');
      await press(page, 'log-open');
      await expect(page.locator('ocu-guide-strip .summary')).toHaveCount(1);
      await fits(page, 'the finish');
      expect(problems).toEqual([]);
    });

    test('the strip fits with each "nothing open" text and with each longest finish paragraph', async ({ page }) => {
      const problems = await open(page);
      await press(page, 'decision-open', 'approve-pressed', 'approve-applied');
      await expect(page.locator('ocu-guide-strip ocu-button-primary button')).toHaveText(strings['guide.strip.open']);
      await label(page);
      for (const { name, text } of NOTHING) {
        await words(page).evaluate((node, shown) => void (node.textContent = shown), text);
        await fits(page, `nothing open, ${name}`);
      }
      await press(page, 'log-open');
      const summary = page.locator('ocu-guide-strip .summary');
      await expect(summary).toHaveCount(1);
      for (const { name, text } of FINISHES) {
        await summary.evaluate((node, shown) => void (node.textContent = shown), text);
        await fits(page, `the finish, ${name}`);
      }
      expect(problems).toEqual([]);
    });
  });
}

/** The fixtures of the contract's own examples: the decision list and the strip the real rows are drawn from. */
const lists = decisionLists(readContract('decisions'));
const strips = stripAnswers(readContract('strip'));
const rows = rowsAnswers(readContract('decisions'), readContract('strip'));
const DECISION = 'stop-buying__all';
const JOB = 'remove-expired-stock__all';

/** Opens the decisions harness (the real list, strip and rows) with the "Next step" marker on `uid`, and waits for the strip's rows. */
async function openRows(page: Page, uid: string): Promise<string[]> {
  const instance = newInstance({ features: ['status', 'decisions', 'strip', 'kpis', 'lots/next-expiring', 'humidity'] });
  const problems = watchProblems(page);
  await stubInstance(page, instance);
  await page.route('**/ocudocket/api/v1/decisions', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify(lists.mustShip) }));
  await page.route('**/ocudocket/api/v1/strip', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify(strips.mustShip) }));
  await page.route('**/ocudocket/api/v1/strip/*/rows', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify(rows.jobRows) }));
  await page.goto(`${server.url}?decisions#/`);
  await page.locator('ocu-decision-count h1').waitFor();
  await page.locator('ocu-todo-strip .rows > :not(ocu-status)').first().waitFor();
  await page.evaluate(async (next) => {
    await document.fonts.ready;
    const hooks = window as unknown as { ocuNextStep: (uid: string | null) => void; ocuGuide: (on: boolean) => void };
    hooks.ocuNextStep(next);
    hooks.ocuGuide(true);
  }, uid);
  return problems;
}

test.describe('the printed page (DW-492)', () => {
  test.use({ colorScheme: 'light', viewport: { width: 1024, height: 768 } });

  // The real decision row and the real job row, drawn by the decisions harness with the marker named, so a change to the rows'
  // markup that the print selectors no longer match fails here (a hand-built copy of the markup could not). The print rules also
  // hide the whole strip (`ocu-todo-strip`), so the job row's own selector is a second guard: only the decision row's rule is
  // the one that alone leaves the pill off the page.
  for (const [name, uid, row] of [['decision', DECISION, 'ocu-decision-row'], ['job', JOB, 'ocu-job-row']] as const) {
    test(`leaves off the "Next step" pill on a real ${name} row, and shows it on the screen`, async ({ page }) => {
      const problems = await openRows(page, uid);
      const pill = page.locator(`${row} ocu-status-pill[data-tone="guide"]`);
      await expect(pill).toHaveCount(1);
      await expect(pill).toHaveText(strings['decision-list.pill.next-step']);
      await page.emulateMedia({ media: 'screen' });
      await expect(pill).toBeVisible();
      await page.emulateMedia({ media: 'print' });
      await expect(pill).toBeHidden();
      expect(await pill.evaluate((node) => getComputedStyle(node).display)).toBe('none');
      expect(problems).toEqual([]);
    });
  }
});
