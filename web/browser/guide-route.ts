import { execFile } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { APIResponse, Locator, Page, expect } from '@playwright/test';

import { runCi } from '../tools/common.mjs';
import { address, password, quote, readSteps, root, session, signIn, user } from './stack';
import { Check, counts, stepDone } from './task-steps';
import { watchProblems } from './watch';

// What Epic 19's browser specs share when they follow the guide on a served instance (a ci/stack.sh stack started with
// `--env 'OCUDOCKET_STEPS=1 2a'`): the stack's API read and written as the account (a session apart from the page's tokens), the
// stack's reset.sh, the fresh list, the figures of expected/, the hidden-guide scan, Part 2's four task checks opened from the
// strip, the finish and the route's clock. The account is in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed.
// The words come from the catalog classes (ci/catalogs.py dump), so the specs run in a checkout where the generators have not run.
// It also holds what the route specs that restore the stack share: the guide's own press helpers (openMarked, expectStepTwoLine, approve),
// the settling of every open item, a second session's press, the product's state read in one session, and the reset with the page open.

export const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

/** The uid of the decision the guide names on a fresh list. */
export const NAMED = 'stop-buying__all';
/** The one marker of the guide on a decision row or a job row. */
export const PILL = 'ocu-decision-row ocu-status-pill[data-tone="guide"], ocu-job-row ocu-status-pill[data-tone="guide"]';
export const PRESS_LIMIT_MS = 65_000;
/**
 * The bound on an Approve's result notice, from agreeing: NFR-8 / FR-10, the result within 10 s of agreeing in 9 of 10 presses.
 * It holds for every decision but the largest one (LARGEST_APPROVE_NOTICE_MS).
 */
export const APPROVE_NOTICE_MS = 10_000;
/**
 * The bound on the notice of the largest Approve, stop buying all lines (NAMED, 172 lines), from agreeing: NFR-8 as amended by
 * owner decision U-245 (2026-12-13). Basis, Story 3.5's rule: at 0.33 CPU, 10 runs on c9b14232, the slowest 15.436 s and the median
 * 13.70 s; 15.436 s x 1.25 rounded up to the next 5 s is 20 s, which leaves 29.6% headroom over the slowest run.
 */
export const LARGEST_APPROVE_NOTICE_MS = 20_000;
/**
 * The bound on the result notice, from agreeing, of the Approve of the decision with this uid. approve() holds each press to it; for
 * APPROVE_NOTICE_MS that is stricter than NFR-8's 9 of 10.
 */
export function approveNoticeMs(uid: string): number {
  return uid === NAMED ? LARGEST_APPROVE_NOTICE_MS : APPROVE_NOTICE_MS;
}
export const LIST = 'ocudocket/api/v1/decisions';
export const resetDir = process.env['OCD_SCREEN_RESET_DIR'] ?? '';

/** The features a stack must list for the route: the area prefixes and the kind and job ids the route walks. */
const REQUIRED_FEATURES = ['decisions', 'strip', 'log', 'stop-buying', 'remove-expired-stock', 'kpis', 'lots/next-expiring', 'humidity'];
const STEPS_HINT = "start the stack with --env 'OCUDOCKET_STEPS=1 2a'";

export interface Figure {
  text: string;
  value: string;
}
export interface Effect {
  name: string;
  before: Figure;
  after: Figure;
}
/** The answer of a press that was applied. */
export interface Pressed {
  outcome: string;
  sentence: string;
  effect: Effect[];
}
export interface Envelope<T> {
  asOf: string;
  asOfText: string;
  dataset: string;
  data: T;
}
export interface Option {
  id: string;
  labels: string[];
  name: string;
  amount: Figure | null;
  agreeLabel: string;
  notes: string[];
}
export interface Detail {
  uid: string;
  title: string;
  facts: Array<{ notes: string[] }>;
  options: Option[];
}
export interface Row {
  uid: string;
  title: string;
  state: string;
}
export interface Job extends Row {
  kind: string;
  confirm?: boolean;
  list?: boolean;
  amount: Figure | null;
  agreeLabel: string | null;
}
export interface Entry {
  title: string;
  decision: string | null;
}
/** A task check as the API serves it: the rows carry what was checked and the mark. */
export interface Served extends Check {
  rows: Array<{ checked: string; mark?: string }>;
}

export const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

/** The catalog text of a key with each `{name}` replaced by the value given for it. */
export const fill = (key: string, values: Record<string, string | number>): string =>
  strings[key].replace(/\{([^{}]+)\}/g, (whole, name: string) => (name in values ? String(values[name]) : whole));

const origin = (): string => new URL(address).origin + '/';
const authorization = (): string => `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}`;
const url = (path: string): string => new URL(path.replace(/^\//, ''), origin()).toString();

/**
 * A call to the stack's API. A call that gets no answer (a refused connection, the time limit) fails with the first line of its error
 * only: the rest is Playwright's call log, which lists the request's headers, the account's authorization among them.
 */
async function send(path: string, call: () => Promise<APIResponse>): Promise<APIResponse> {
  try {
    return await call();
  } catch (error) {
    throw new Error(`${path}: ${error instanceof Error ? error.message.split('\n')[0] : String(error)}`);
  }
}

/** The answer of a GET on the stack's API, signed in as the account. */
export async function read<T>(page: Page, path: string): Promise<T> {
  const response = await send(path, () => page.request.get(url(path), { headers: { authorization: authorization() } }));
  expect(response.status(), path).toBe(200);
  return (await response.json()) as T;
}

/** A POST to the stack's API as the account; the answer's outcome must be `applied`. Returns the answer's data. */
export async function post(page: Page, path: string, data: unknown): Promise<Pressed> {
  const response = await send(path, () =>
    page.request.post(url(path), {
      headers: { authorization: authorization(), 'content-type': 'application/json' },
      data,
      timeout: PRESS_LIMIT_MS,
    }),
  );
  expect(response.status(), path).toBe(200);
  const pressed = ((await response.json()) as { data: Pressed }).data;
  expect(pressed.outcome, `${path} is applied`).toBe('applied');
  return pressed;
}

/** Runs the stack's reset.sh. */
export const runReset = (): Promise<void> =>
  new Promise<void>((resolve, reject) => {
    execFile('bash', ['./reset.sh'], { cwd: resetDir, timeout: 300_000, maxBuffer: 64 * 1024 * 1024 }, (error, stdout, stderr) => (error ? reject(new Error(`${error.message}\n${stdout}\n${stderr}`)) : resolve()));
  });

/** Waits until the API lists the named decision open and the status lists the features of the route. */
async function listedOpen(page: Page): Promise<void> {
  const until = Date.now() + 180_000;
  let found = `GET /v1/decisions does not list ${NAMED} open`;
  for (;;) {
    try {
      const list = await read<Envelope<{ groups: Array<{ decisions: Row[] }> }>>(page, 'ocudocket/api/v1/decisions');
      if (list.data.groups.flatMap((group) => group.decisions).some((row) => row.uid === NAMED && row.state === 'open')) {
        const features = (await read<Envelope<{ features: string[] }>>(page, 'ocudocket/api/v1/status')).data.features;
        const missing = REQUIRED_FEATURES.filter((feature) => !features.includes(feature));
        if (missing.length === 0) return;
        found = `GET /v1/status does not list ${missing.join(', ')}`;
      }
    } catch (error) {
      found = `the instance did not answer: ${error instanceof Error ? error.message.split('\n')[0] : String(error)}`;
    }
    if (Date.now() > until) throw new Error(`after reset.sh, ${found}: ${STEPS_HINT}`);
    await new Promise((done) => setTimeout(done, 2000));
  }
}

/** Restores the stack with its reset.sh and waits until its API lists the named decision open: the list is fresh. */
export async function freshList(page: Page): Promise<void> {
  await runReset();
  await listedOpen(page);
}

/**
 * Runs a route on a fresh list: the stack is restored before `run` and again after it, also when it fails, and the step list is read back as
 * found. A failure of the closing restore is reported only when `run` passed.
 */
export async function onFreshList(page: Page, run: () => Promise<void>): Promise<void> {
  const found = await readSteps();
  let first: unknown;
  try {
    await freshList(page);
    await run();
  } catch (error) {
    first = error;
    throw error;
  } finally {
    try {
      await freshList(page);
      expect(await readSteps(), 'the step list is as the test found it').toEqual(found);
    } catch (error) {
      if (first === undefined) throw error;
      console.log(`the closing reset failed as well: ${error instanceof Error ? error.message : String(error)}`);
    }
  }
}

/** The figures of expected/<dataset>/<as-of>/<owner>.json, by the dataset and the as-of date the stack's status serves. */
export async function expectedFigures(page: Page, owner: string): Promise<Record<string, string | number>> {
  const status = await read<Envelope<unknown>>(page, 'ocudocket/api/v1/status');
  return (JSON.parse(readFileSync(join(root, 'expected', status.dataset, status.asOf, `${owner}.json`), 'utf8')) as { figures: Record<string, string | number> }).figures;
}

/** The problems of the page apart from the calls the platform refused (401, 403, 404) or the network dropped, and, when `conflict` is true, another session's change refused (409). */
export const apartFromDrops = (problems: string[], conflict = false): string[] =>
  problems.filter((problem) => !(conflict ? /Failed to load resource: (net::ERR_\w+|the server responded with a status of (40[1349]|50\d))/ : /Failed to load resource: (net::ERR_\w+|the server responded with a status of (40[134]|50\d))/).test(problem));

/** Opens the home view through the sign-in form, with the guide on, and waits for the guide strip and, unless `rows` is false (nothing is open), the first decision row. */
export async function openHome(page: Page, problems: string[], rows = true): Promise<void> {
  if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
  await watchProblems(page, problems, true);
  await page.goto(`${address}#/`);
  await signIn(page);
  await page.locator('ocu-guide-strip').waitFor();
  if (rows) await page.locator('ocu-decision-row').first().waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
}

export const guideSwitch = (page: Page): Locator => page.locator('ocu-app-header ocu-guide-switch button');

/** Presses the header switch and waits for it to say the state asked for. */
export async function setGuide(page: Page, on: boolean): Promise<void> {
  await expect(guideSwitch(page)).toHaveAttribute('aria-checked', on ? 'false' : 'true');
  await guideSwitch(page).click();
  await expect(guideSwitch(page)).toHaveAttribute('aria-checked', on ? 'true' : 'false');
}

/** The strip's "Open it" button: waits for exactly one to show with its words, so a strip without it fails at once, then presses it. */
export async function pressOpenIt(page: Page): Promise<void> {
  const button = page.locator('ocu-guide-strip .band > .row ocu-button-primary button');
  await expect(button).toHaveCount(1);
  await expect(button).toHaveText(strings['guide.strip.open']);
  await button.click();
}

/** The steps of one part of the strip: 0 for Part 1, 1 for Part 2. */
export const partSteps = (page: Page, part: number): Locator => page.locator('ocu-guide-strip .part').nth(part).locator('li.step');

/** The words the guide uses (the stated list), as the page's text would hold them: a template by its text before the first `{`. Never empty. */
export function guideTerms(): string[] {
  const listed = (key: string): boolean =>
    (key.startsWith('guide.') && !key.startsWith('guide.switch.') && !key.startsWith('guide.state.') && key !== 'guide.strip.next') ||
    (key.startsWith('guide-part-one.') && !key.startsWith('guide-part-one.finish.')) ||
    /^(ontime|lots|humidity|warehouse)\.guide\./.test(key) ||
    key === 'checks.ways.heading' ||
    key === 'decision-list.pill.next-step';
  const terms = Object.entries(strings)
    .filter(([key]) => listed(key))
    .map(([, text]) => words(text.split('{')[0]).toLowerCase())
    .filter((text) => text !== '');
  if (terms.length === 0) throw new Error('the list of the guide\'s words built from the catalog is empty');
  return [...new Set(terms)];
}

/** The catalog keys of the four issue sentences: a decision's page open, settled and failed, and a decision's log entry. */
const ISSUE_KEYS = ['decision-detail.issue.open', 'decision-detail.issue.settled', 'decision-detail.issue.failed', 'log.entry.issue'];
/** The product's own phrase that ends the issue sentences that hold it, with the period that closes the sentence. */
const PRODUCT_PHRASE = 'workflow task.';

/** A line that is one of the four issue sentences with an id of one word (not empty, no space): lower case, as the scan reads the page. */
const issueSentence = (line: string): boolean =>
  ISSUE_KEYS.some((key) => {
    const [before, after] = strings[key].toLowerCase().split('{issue}');
    return line.length > before.length + after.length && line.startsWith(before) && line.endsWith(after) && !/\s/.test(line.slice(before.length, line.length - after.length));
  });

/**
 * The words of the guide and the contest that a page's text holds, lower case: the contest's three and the guide's `terms`. `text` is the
 * page's text with its whitespace collapsed, lower case; `issueLines` are the texts of its `p.issue` lines in the same form. The product's
 * phrase "workflow task." is read out of a p.issue line only when that line is one of the four issue sentences, so the sentence's "task"
 * is not the contest's, once for each such line. Anywhere else, and every other word of such a line, it counts as it did before.
 */
export function wordsOnPage(text: string, issueLines: string[], terms: string[]): string[] {
  let rest = text;
  // One p.issue line frees one occurrence of its sentence: the same sentence anywhere else on the page keeps its "task".
  for (const line of issueLines) {
    const at = issueSentence(line) ? rest.indexOf(line) : -1;
    if (at >= 0) rest = rest.slice(0, at) + line.split(PRODUCT_PHRASE).join('') + rest.slice(at + line.length);
  }
  return [...['contest', 'readme', 'task'], ...terms].filter((word) => rest.includes(word));
}

/**
 * The words of the guide and the contest that the page's text holds now, lower case: the contest's three and the guide's, from the catalog.
 * It reads the page's text and its `p.issue` lines; the product's phrase "workflow task." in an issue sentence is not read (wordsOnPage).
 */
export async function guideWords(page: Page): Promise<string[]> {
  const read = await page.evaluate(() => {
    const normal = (text: string): string => text.replace(/\s+/g, ' ').trim().toLowerCase();
    return {
      text: document.body.innerText.replace(/\s+/g, ' ').toLowerCase(),
      issueLines: Array.from(document.querySelectorAll<HTMLElement>('p.issue'), (line) => normal(line.innerText)),
    };
  });
  return wordsOnPage(read.text, read.issueLines, guideTerms());
}

/**
 * While the guide is hidden: no strip, no task ways and no guide marker, and none of the guide's or the contest's words on the page
 * (guideWords, which does not read the product's phrase "workflow task." in an issue sentence).
 */
export async function expectHidden(page: Page): Promise<void> {
  await expect(page.locator('ocu-guide-strip')).toHaveCount(0);
  await expect(page.locator('ocu-task-ways')).toHaveCount(0);
  await expect(page.locator('ocu-status-pill[data-tone="guide"]')).toHaveCount(0);
  expect(await guideWords(page), 'the words of the guide and the contest on the page while the guide is hidden').toEqual([]);
}

interface TaskView {
  task: number;
  label: string;
  next: string;
  hash: string;
  view: string;
  call: string;
  pick: (body: unknown) => Served;
}

const fromList =
  (task: number) =>
  (body: unknown): Served =>
    (body as { data: Served[] }).data.find((found) => found.task === task) as Served;

/** Part 2 in order: the four task checks, each opened by the strip's "Open it". */
const PART_TWO: TaskView[] = [
  { task: 1, label: 'ontime.guide.label', next: 'ontime.guide.next', hash: '#/supplier-kpi', view: 'ocu-on-time-check', call: '/v1/kpis/task-checks', pick: fromList(1) },
  { task: 2, label: 'lots.guide.label', next: 'lots.guide.next', hash: '#/next-expiring-lot', view: 'ocu-next-expiring-check', call: '/v1/lots/next-expiring/task-check', pick: (body) => (body as { data: Served }).data },
  { task: 3, label: 'humidity.guide.label', next: 'humidity.guide.next', hash: '#/humidity-alerts', view: 'ocu-humidity-check', call: '/v1/humidity/task-check', pick: (body) => (body as { data: { check: Served } }).data.check },
  { task: 4, label: 'warehouse.guide.label', next: 'warehouse.guide.next', hash: '#/warehouse-dashboard', view: 'ocu-warehouse-check', call: '/v1/kpis/task-checks', pick: fromList(4) },
];

/**
 * Steps 5 to 8 from the home view, each by the strip's "Open it": the strip names the step, the button opens its view, step 6 presses
 * the example's run, the view's marks read as the check served them, and the step reads done. `marks` gives the marks a served row may
 * carry. `line` is the text the strip is expected to show on the home view before each "Open it" (each step's own line by default).
 * Returns the four served checks in order.
 */
export async function partTwo(page: Page, marks: (task: number, row: { checked: string }) => string[], line?: string): Promise<Served[]> {
  const served: Served[] = [];
  for (const step of PART_TWO) {
    await page.evaluate(() => {
      location.hash = '#/';
    });
    await page.locator('ocu-home').waitFor();
    await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(line ?? strings[step.next]);
    const answered = page.waitForResponse((response) => response.url().endsWith(step.call) && response.request().method() === 'GET', { timeout: PRESS_LIMIT_MS });
    answered.catch(() => undefined);
    await pressOpenIt(page);
    await expect.poll(() => page.evaluate(() => location.hash)).toBe(step.hash);
    await expect(page.locator(step.view)).toHaveCount(1);
    if (step.task === 2) await page.locator(`${step.view} ocu-button-primary button`, { hasText: strings['lots.task.run'] }).click();
    const check = step.pick(await (await answered).json());
    await expect(page.locator(`${step.view} ocu-task-check-table`)).toBeVisible({ timeout: 30_000 });
    expect(check.compared, `task ${step.task} compared`).toBe(true);
    expect(check.rows.length, `task ${step.task} has rows`).toBeGreaterThan(0);
    for (const row of check.rows) expect(marks(step.task, row), `task ${step.task}: "${row.checked}" is marked ${row.mark}`).toContain(row.mark);
    await expect(page.locator(`${step.view} ocu-task-check-table .check .mark ocu-status-pill`)).toHaveText(check.rows.map((row) => strings[`checks.mark.${row.mark}`]));
    await stepDone(page, step.label);
    served.push(check);
  }
  await page.evaluate(() => {
    location.hash = '#/';
  });
  await page.locator('ocu-home').waitFor();
  return served;
}

/** The finish: Part 1's lines, the checks line counted from the served marks, the rules statement once and the pointer to more. */
export async function expectFinish(page: Page, partOne: string[], checks: Served[]): Promise<void> {
  const n = checks.filter((check) => counts(check)).length;
  const expected = [...partOne, fill('guide.finish.checks', { n, total: checks.length }), strings['guide.finish.rules'], strings['guide.finish.more']].join(' ');
  const summary = page.locator('ocu-guide-strip .summary');
  await expect(summary).toBeVisible();
  await expect(summary).toHaveText(expected);
}

/** Prints the route's duration: the seconds from `from` (the first view after sign-in) to now, as guide_route_<label>_seconds=<n>. */
export function recordDuration(label: 'clean' | 'used', from: number): void {
  console.log(`guide_route_${label}_seconds=${((Date.now() - from) / 1000).toFixed(1)}`);
}

const SESSION_KEY = 'ocudocket.session';

/** The access token the tab holds, empty when it holds none. */
export const accessToken = (page: Page): Promise<string> =>
  page.evaluate((key) => {
    const held = JSON.parse(sessionStorage.getItem(key) ?? 'null') as { access?: string } | null;
    return held?.access ?? '';
  }, SESSION_KEY);

/** Notes whether the sign-in was ever on the page, from the next page load on: a sign-in that shows for an instant is one the visitor saw. */
export async function watchSignIn(page: Page): Promise<void> {
  await page.addInitScript(() => {
    (window as unknown as { sawSignIn: boolean }).sawSignIn = false;
    new MutationObserver(() => {
      if (document.querySelector('ocu-sign-in form')) (window as unknown as { sawSignIn: boolean }).sawSignIn = true;
    }).observe(document, { childList: true, subtree: true });
  });
}

export interface Opened {
  detail: Detail;
}

/** Opens the row the guide marks and returns the decision the API serves for it. */
export async function openMarked(page: Page): Promise<Opened> {
  const detail = (await read<Envelope<Detail>>(page, `${LIST}/${NAMED}`)).data;
  const marked = page.locator('ocu-decision-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') });
  await expect(marked, 'the guide marks one row').toHaveCount(1);
  await marked.locator('button.row').click();
  await page.locator('ocu-decision-view').waitFor();
  await expect(page.locator('ocu-decision-view h1, ocu-decision-view h2').first()).toContainText(detail.title);
  return { detail };
}

/** The line step 2 shows, chosen by whether the served decision has notes. */
export async function expectStepTwoLine(page: Page, detail: Detail): Promise<void> {
  const hasNotes = detail.facts.some((fact) => fact.notes.length > 0) || detail.options.some((option) => option.notes.length > 0);
  const items = partSteps(page, 0);
  await expect(items.nth(0)).toHaveClass(/done/);
  await expect(items.nth(1)).toHaveAttribute('aria-current', 'step');
  await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings[hasNotes ? 'guide-part-one.read.notes' : 'guide-part-one.read.reason']);
}

/**
 * Approves the named decision (stop buying, NAMED), opened, in its recommended option, agreeing to the large amount, and checks Part 1's
 * Approve against what the API served and the stop buying figures of expected/: the dialog, the progress line within 1 s, the home
 * view with the notice within approveNoticeMs of agreeing (20 s for this 172-line decision, NFR-8 as amended by U-245), and the
 * "Changed" count. With `hidden`, the guide's words are scanned for on the decision view and on the home view with the notice.
 */
export async function approve(page: Page, detail: Detail, hidden: boolean): Promise<Pressed> {
  const buying = await expectedFigures(page, 'stop-buying');
  const engine = await expectedFigures(page, 'step-2a-engine');
  const option = detail.options.find((candidate) => candidate.labels.includes('recommended'));
  if (option === undefined || option.amount === null) throw new Error('the served decision has no recommended option with an amount');
  expect(option.amount.value, 'the served amount is the one expected/ holds').toBe(buying['stop-buying.stoppable.value']);
  expect(option.agreeLabel, 'the served agree label carries the served amount').toContain(option.amount.text);
  await expect(page.locator(`ocu-option-block input[type="radio"][value="${option.id}"]`)).toBeChecked();
  if (hidden) await expectHidden(page);

  const approveButton = page.locator('ocu-option-block ocu-button-primary button');
  await expect(approveButton).toHaveCount(1);
  await approveButton.click();
  const dialog = page.locator('ocu-large-amount-step dialog');
  await expect(dialog).toBeVisible();
  await expect(dialog.locator('button')).toHaveText([strings['press.step.back'], option.agreeLabel]);
  await expect(dialog.locator('.amount')).toHaveText(option.amount.text);

  const answered = page.waitForResponse((response) => response.url().endsWith(`/v1/decisions/${NAMED}/approve`) && response.request().method() === 'POST', { timeout: PRESS_LIMIT_MS });
  answered.catch(() => undefined);
  const limit = approveNoticeMs(detail.uid);
  const agreed = Date.now();
  await dialog.locator('ocu-button-primary button').click();
  await expect(page.locator('ocu-progress-line').first()).toBeVisible({ timeout: 1000 });
  const notice = page.locator('ocu-approve-notice ocu-result-notice');
  // The bound of approveNoticeMs (20 s for the 172-line stop buying all lines, NFR-8 as amended by U-245) runs from agreeing;
  // a timeout of 0 would mean no limit. The time prints on a pass and on a failed wait.
  try {
    await expect(notice).toBeVisible({ timeout: Math.max(1, limit - (Date.now() - agreed)) });
  } finally {
    console.log(`guide_route_approve_seconds=${((Date.now() - agreed) / 1000).toFixed(1)}`);
  }
  const response = await answered;
  expect(response.status()).toBe(200);
  const pressed = ((await response.json()) as { data: Pressed }).data;
  expect(pressed.outcome).toBe('applied');

  await expect(page.locator('ocu-home')).toHaveCount(1);
  await expect(notice.locator('.lead')).toHaveText(strings['press.notice.done']);
  const sentence = notice.locator('.sentence').first();
  await expect(sentence).toHaveText(pressed.sentence);
  expect(pressed.sentence, 'the served sentence holds the number of lines').toContain(String(buying['stop-buying.stoppable.lines']));
  const [effect] = pressed.effect;
  expect(effect.before.value, 'the effect starts from the value expected/ holds').toBe(engine['supply.covered.on-order.value']);
  expect(effect.after.value, 'the effect ends at the value expected/ holds').toBe(buying['stop-buying.after.value']);
  await expect(notice.locator('.shown').first()).toHaveText(fill('press.notice.effect', { name: effect.name, before: effect.before.text, after: effect.after.text }));
  await expect(page.locator('ocu-decision-count ocu-status-pill')).toHaveText(strings['kpis.tile.changed']);
  if (hidden) await expectHidden(page);
  return pressed;
}

/** The open decisions and the confirmable jobs the order can name, as the API serves them now. */
export async function openItems(page: Page): Promise<{ rows: Row[]; jobs: Job[] }> {
  const list = await read<Envelope<{ groups: Array<{ decisions: Row[] }> }>>(page, LIST);
  const strip = await read<Envelope<{ jobs: Job[] }>>(page, 'ocudocket/api/v1/strip');
  return {
    rows: list.data.groups.flatMap((group) => group.decisions).filter((row) => row.state === 'open'),
    jobs: strip.data.jobs.filter((job) => job.state === 'open' && job.confirm === true && job.list !== true),
  };
}

/** Settles every open item of the order through the API, a decision by its leave-as-is option (or its first), a job by Confirm. */
export async function settleAll(page: Page): Promise<void> {
  for (let pass = 0; pass < 4; pass += 1) {
    const { rows, jobs } = await openItems(page);
    if (rows.length === 0 && jobs.length === 0) return;
    for (const row of rows) {
      const { options } = (await read<Envelope<Detail>>(page, `${LIST}/${encodeURIComponent(row.uid)}`)).data;
      const option = options.find((candidate) => candidate.labels.includes('leave-as-is')) ?? options[0];
      await post(page, `${LIST}/${encodeURIComponent(row.uid)}/approve`, { optionId: option.id, amountShown: option.amount?.value ?? null });
    }
    for (const job of jobs) await post(page, `ocudocket/api/v1/strip/${encodeURIComponent(job.uid)}/confirm`, { amountShown: job.amount?.value ?? null });
  }
  const left = await openItems(page);
  expect(left, 'nothing in the order is left open').toEqual({ rows: [], jobs: [] });
}

/** The option an Approve of the decision presses by default: the recommended one. */
async function recommended(page: Page, uid: string): Promise<Option> {
  const detail = (await read<Envelope<Detail>>(page, `${LIST}/${encodeURIComponent(uid)}`)).data;
  const option = detail.options.find((candidate) => candidate.labels.includes('recommended'));
  if (option === undefined) throw new Error(`${uid} has no recommended option`);
  return option;
}

/** Approves the decision in its recommended option through the API as the account: a session apart from the page's tokens. */
export async function approveAsOther(page: Page, uid: string): Promise<Pressed> {
  const option = await recommended(page, uid);
  return post(page, `${LIST}/${encodeURIComponent(uid)}/approve`, { optionId: option.id, amountShown: option.amount?.value ?? null });
}

/**
 * Sends the Approve of the decision in its recommended option as the account and does not wait for the answer. `answered` settles
 * with how the call ended and never rejects: `<status> <outcome>` for an answer (no outcome when its body holds none), or `dropped`
 * when the instance gave no answer.
 */
export async function sendApproveUnawaited(page: Page, uid: string): Promise<{ answered: Promise<string> }> {
  const option = await recommended(page, uid);
  const call = page.request.post(url(`${LIST}/${encodeURIComponent(uid)}/approve`), {
    headers: { authorization: authorization(), 'content-type': 'application/json' },
    data: { optionId: option.id, amountShown: option.amount?.value ?? null },
    timeout: PRESS_LIMIT_MS,
  });
  const outcome = async (response: APIResponse): Promise<string> => {
    const body = (await response.json().catch(() => null)) as { data?: { outcome?: string } } | null;
    return `${response.status()} ${body?.data?.outcome ?? ''}`.trim();
  };
  return { answered: call.then(outcome, () => 'dropped') };
}

/** The outcomes of the press records of an Approve of the decision, newest first, one per record: '' for a record that has none yet. */
export async function pressOutcomes(uid: string): Promise<string[]> {
  const lines = await session([
    `Set r=##class(%SQL.Statement).%ExecDirect(,${quote("SELECT Outcome FROM OcuDocket_Store.Press WHERE Command = ? AND RestsOn LIKE ? ESCAPE '\\' ORDER BY %ID DESC")},${quote('OcuDocket.Flow.Approve')},${quote(`%"uid":"${uid.replace(/[\\_%]/g, '\\$&')}"%`)}) Write !,"RES sqlcode|",r.%SQLCODE While r.%Next() { Write !,"RES press|",r.%Get("Outcome") }`,
  ]);
  if (lines[0] !== 'sqlcode|0') throw new Error(`the press records could not be read: ${lines[0] ?? 'no answer'}`);
  return lines.slice(1).map((line) => line.replace(/^press\|/, ''));
}

/** Waits until a press record of an Approve of the decision is there and returns the newest record's outcome ('' while it has none). */
export async function pressRecorded(uid: string, seconds: number): Promise<string> {
  const until = Date.now() + seconds * 1000;
  for (;;) {
    const outcomes = await pressOutcomes(uid);
    if (outcomes.length > 0) return outcomes[0];
    if (Date.now() > until) throw new Error(`no press record of an Approve of ${uid} after ${seconds} seconds`);
    await new Promise((resolve) => setTimeout(resolve, 500));
  }
}

/** The product's state as text lines, one section per query, each in the order the query gives: what the restore must give back. */
const SNAPSHOT: Array<{ sql: string; args: string[] }> = [
  { sql: 'SELECT uid, status FROM SC_Data.Issue ORDER BY uid', args: [] },
  { sql: 'SELECT status, COUNT(*) AS n FROM SC_Core_Data_Internal.IssueAnalysis GROUP BY status ORDER BY status', args: [] },
  { sql: 'SELECT COUNT(*) AS n FROM SC_Core_Data_Internal.ActionScenario', args: [] },
  { sql: 'SELECT COUNT(*) AS n FROM EnsLib_Workflow.TaskResponse WHERE TaskStatus_IsComplete = 0', args: [] },
  { sql: 'SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0', args: [] },
  { sql: 'SELECT uid, state, issueUid, listedAt FROM SC_Data.OcuCandidate ORDER BY uid', args: [] },
  { sql: 'SELECT uid, state, issueUid, listedAt FROM SC_Data.OcuHumidPeriod WHERE kind = ? AND source = ?', args: ['storm-warning', 'recorded-sample'] },
];

export interface ProductState {
  /** Every line of every section, `q<n>|<columns>`, then the section's `q<n>|end|<rows>`. */
  lines: string[];
  /** The uid, the state and the issue of the recorded storm warning. */
  storm: { uid: string; state: string; issueUid: string };
}

/** Reads the product's state in one session: issues, analyses, scenarios, waiting tasks and product analyses, candidates and the storm record. */
export async function productState(): Promise<ProductState> {
  const lines = await session(
    SNAPSHOT.map(
      ({ sql, args }, at) =>
        `Set r=##class(%SQL.Statement).%ExecDirect(,${quote(sql)}${args.map((arg) => `,${quote(arg)}`).join('')}) Set n=0 If r.%SQLCODE<0 { Write !,"RES q${at}|error|",r.%SQLCODE,"|",r.%Message } Else { While r.%Next() { Set n=n+1 Write !,"RES q${at}" For c=1:1:r.%ResultColumnCount { Write "|",r.%GetData(c) } } Write !,"RES q${at}|end|",n }`,
    ),
  );
  const errors = lines.filter((line) => /^q\d+\|error\|/.test(line));
  if (errors.length > 0) throw new Error(`the product's state could not be read: ${errors[0]}`);
  const ends = lines.filter((line) => /^q\d+\|end\|/.test(line));
  expect(ends.length, 'every query of the product\'s state answered').toBe(SNAPSHOT.length);
  const storm = lines.filter((line) => /^q6\|(?!end\|)/.test(line)).map((line) => line.split('|'));
  expect(storm.length, 'the instance holds one recorded storm warning').toBe(1);
  return { lines, storm: { uid: storm[0][1], state: storm[0][2], issueUid: storm[0][3] } };
}

/** How many rows a section of the state holds. */
export function rowsOf(state: ProductState, section: number): number {
  return Number(state.lines.find((line) => line.startsWith(`q${section}|end|`))?.split('|')[2] ?? Number.NaN);
}

export interface Listed {
  decisions: string[];
  jobs: string[];
  warnings: string[];
}

/** What the API lists now: each decision, job and warning as `<uid>:<state>`, jobs and warnings with their issue, in uid order. */
export async function listed(page: Page): Promise<Listed> {
  const list = await read<Envelope<{ groups: Array<{ decisions: Row[] }> }>>(page, LIST);
  const strip = await read<Envelope<{ jobs: Array<Job & { issueUid: string }>; warnings: Array<Row & { issueUid: string }> }>>(page, 'ocudocket/api/v1/strip');
  const sorted = (items: string[]): string[] => [...items].sort();
  return {
    decisions: sorted(list.data.groups.flatMap((group) => group.decisions).map((row) => `${row.uid}:${row.state}`)),
    jobs: sorted(strip.data.jobs.map((job) => `${job.uid}:${job.state}:${job.issueUid}`)),
    warnings: sorted(strip.data.warnings.map((warning) => `${warning.uid}:${warning.state}:${warning.issueUid}`)),
  };
}

/** The reset number the status serves. */
export async function resetNumber(page: Page): Promise<number> {
  return (await read<Envelope<{ resetNumber: number }>>(page, 'ocudocket/api/v1/status')).data.resetNumber;
}

/**
 * Runs the stack's reset.sh with the page open and follows what the screen shows: the frame's failure notice with "Try again" while it runs,
 * then, on a local install, the sign-in with the session-ended notice and a new sign-in, or, on the demo setting, no sign-in at any point
 * and a new token (call `watchSignIn` before the page is opened). Then the same view's address, and banner 2 once. The failure notice
 * needs two failed status reads in a row; a restart that waits for work in flight (the product's Approve) can end the outage sooner, so
 * the caller that has such work in flight passes `failureNotice` false.
 */
export async function expectResetUnderPage(page: Page, mode: 'local' | 'demo', failureNotice = true): Promise<void> {
  const hash = await page.evaluate(() => location.hash);
  const before = await accessToken(page);
  if (mode === 'demo') {
    expect(before, 'the demo tab holds a token before the reset').not.toBe('');
    await page.evaluate(() => {
      (window as unknown as { sawSignIn: boolean }).sawSignIn = false;
    });
  }
  const reset = runReset();
  reset.catch(() => undefined);
  try {
    if (failureNotice) {
      const notice = page.locator('ocu-status .notice ocu-failure-notice');
      await expect(notice).toBeVisible({ timeout: 120_000 });
      await expect(notice.locator('button')).toHaveText(strings['shell.failure.try-again']);
    }
  } catch (error) {
    await reset.catch((failed: unknown) => console.log(`reset.sh failed as well: ${failed instanceof Error ? failed.message.split('\n')[0] : String(failed)}`));
    throw error;
  }
  await reset;

  if (mode === 'local') {
    await expect(page.locator('ocu-sign-in ocu-result-notice')).toHaveText(strings['shell.sign-in.ended'], { timeout: 120_000 });
    expect(await page.evaluate(() => location.hash), 'the sign-in keeps the address').toBe(hash);
    await signIn(page);
  } else {
    await expect.poll(async () => {
      const now = await accessToken(page);
      return now !== '' && now !== before;
    }, { timeout: 120_000 }).toBe(true);
    await page.locator('ocu-app-header .readout').first().waitFor();
    expect(await page.evaluate(() => (window as unknown as { sawSignIn: boolean }).sawSignIn), 'the sign-in showed after the reset').toBe(false);
    await expect(page.locator('ocu-sign-in')).toHaveCount(0);
  }
  expect(await page.evaluate(() => location.hash), 'the same address after the reset').toBe(hash);
  await expect(page.locator('ocu-banner')).toHaveCount(1);
  await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.fresh']);
}
