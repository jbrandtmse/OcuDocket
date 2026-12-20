import { existsSync } from 'node:fs';
import { join } from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { Detail, Envelope, Figure, Job, LIST, Pressed, PILL, Row, apartFromDrops, approve, expectedFigures, fill, openHome, post, PRESS_LIMIT_MS, read, resetDir, runReset, setGuide, strings } from './guide-route';
import { wordsOnTwoLines } from '../components/stub';
import { pdfPages, squash } from './pdf-text';
import { quote, session, stackName, user } from './stack';

// Step 3 as a whole, on a stack started with `--env 'OCUDOCKET_STEPS=1 2a 3'` (the install tier's --log mode starts it): the full
// five-decision list and the strip, Sam's Monday journey (UJ-1) with the real short today pack list and a reset after it, the guide's
// order with step 3 on, and a press of an option the item no longer offers. It runs only when OCD_SCREEN_STACK names the stack and
// OCD_SCREEN_RESET_DIR names the stack's folder that holds reset.sh; OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD (never
// printed) name the screen and the account. Every figure is read from expected/ by the as-of date the stack serves (AD-21), and the
// list's order is worked here by FR-4's rule (workedOrder) from the figures of each kind's file, never read from a file that states
// it. Only wording marked Fixed (UX-DR154: "5 decisions" and the as-of line) is typed here and pinned word for word (AD-22); every
// other text a test compares is the catalog's (ci/catalogs.py dump) rendered with served values, or the served text itself.
// Each test starts on a fresh list (it runs reset.sh first only when the log holds an entry, or a decision, job or warning is not
// open) and every test that changes anything ends with reset.sh in a finally, so the six pass in either order. The run prints
// full_plan_seconds= with the time the tests took.
//   1. FRESH LIST and FRESH STRIP: GET /v1/decisions and /v1/strip, then the home view, with the as-of line, the count and the
//      groups, rows and strip rows in the worked order.
//   2. UJ-1 at 1024 x 768 with the guide off, ending with the reset: short today without a dialog, its pack list from the log (the
//      served heads, every line once, the stacked layout without an empty value, the printed table), stop buying, the shipping rule,
//      Confirm of "Remove expired stock" and the log; then order short parts and the chase job through the API, and reset.sh: no
//      created order, no log entry, no chased mark, the installer's figure comparison passing, and the fresh list and strip again.
//   2b. VALUE ON ORDER (U-275): at 1024 x 768 with the guide on, the first fact of stop buying: its figure is the file's value on order
//      for the covered parts, and the figure and the "Value on order ..." sentence that follows it directly are both in view with no
//      scroll. It changes nothing, so it needs no reset.
//   2c. ISSUE LINE: at 390 px, the page of each listed decision (one of each of the five kinds) shows the open sentence that names
//      its issue, with the issueUid GET /v1/decisions/<uid> serves, in whole words and inside the window. It changes nothing.
//   3. GUIDE ORDER: the guide names each next item as the one before it is settled through the API, and never the pack-first list.
//   4. GONE OPTION: a decision screen opened before the cautious option is left out presses it and says it could not do that.

const SCREEN = 'ocudocket/api/v1';
const STRIP = `${SCREEN}/strip`;
const LOG = `${SCREEN}/log`;
const SAMPLE_JOBS = ['remove-expired-stock', 'pack-first-list', 'chase-overdue-shipments'];
/** The kinds of the guide's order (Part 1), settled one after the other by the third test. */
const GUIDE_KINDS = ['stop-buying', 'short-today', 'order-short-parts', 'move-suppliers', 'remove-expired-stock', 'chase-overdue-shipments', 'shipping-rule'];
/** The as-of date at which no order placed that day covers a short day through the month's end: the cautious option is left out. */
const LATE_AS_OF = '2026-12-21';
/** The words that are Fixed (AD-22), pinned word for word for the supplied dataset's snapshot date and its five decisions. */
const FIXED_COUNT = '5 decisions';
const FIXED_AS_OF = 'Data as of Friday, December 11, 2026';
const PACK_COLUMNS = ['store', 'basket', 'quantity', 'requestedShipDate', 'units', 'revenue', 'revenuePerUnit'] as const;
/** U-275: the height of the window in which the first fact of stop buying and its sentence must be in view with no scroll. */
const WINDOW_HEIGHT = 768;
const PRINT_WIDTH = 768;
const WIDE_WIDTH = 1600;
const PAGE_HEIGHT = '4in';

interface Worked {
  uid: string;
  kind: string;
  group: 'today' | 'this-week';
  deadline: string;
  money: string;
}
interface Listed extends Row {
  deadline: string;
  moneyAtRisk: Figure;
}
interface ListAnswer extends Envelope<{ count: Figure; groups: Array<{ id: string; name: string; decisions: Listed[] }> }> {}
interface StripJob extends Job {
  kind: string;
  issueUid: string;
}
interface StripAnswer extends Envelope<{ jobs: StripJob[]; warnings: Array<Row & { kind: string; source: string }> }> {}
interface PackLine {
  group: 'ship' | 'wait';
  store: string;
  basket: string;
  quantity: { text: string; value: number };
  requestedShipDate: { text: string; value: string };
  units: { text: string; value: number };
  revenue: Figure;
  revenuePerUnit: Figure;
}
interface PackList {
  columns: Record<(typeof PACK_COLUMNS)[number], string>;
  groups: Record<'ship' | 'wait', { name: string; count: { text: string; value: number }; revenue: Figure }>;
  lines: PackLine[];
}
interface LogEntry {
  id: string;
  title: string;
  choice: string;
  byLine: string;
  decision: string | null;
  record?: { packList?: PackList };
}
interface Status {
  asOf: string;
  asOfText: string;
  dataset: string;
}

const cents = (value: string): bigint => BigInt(value.replace('.', ''));
const dayCount = (from: string, to: string): number => Math.round((Date.parse(`${to}T00:00:00Z`) - Date.parse(`${from}T00:00:00Z`)) / 86_400_000);
const kindOf = (uid: string): string => (uid.includes('__') ? uid.slice(0, uid.indexOf('__')) : uid);
const countText = (count: number): string => `${count} ${strings[count === 1 ? 'decisions.count.one' : 'decisions.count.many']}`;
const cellsOf = (line: PackLine): string[] => [line.store, line.basket, line.quantity.text, line.requestedShipDate.text, line.units.text, line.revenue.text, line.revenuePerUnit.text];

/** The long date of a YYYY-MM-DD, as the screen writes it ("Friday, December 11, 2026"). */
const longDate = (date: string): string => new Date(`${date}T00:00:00Z`).toLocaleDateString('en-US', { weekday: 'long', year: 'numeric', month: 'long', day: 'numeric', timeZone: 'UTC' });

const status = (page: Page): Promise<Status> => read<Status>(page, `${SCREEN}/status`);
const listAnswer = (page: Page): Promise<ListAnswer> => read<ListAnswer>(page, LIST);
const stripAnswer = (page: Page): Promise<StripAnswer> => read<StripAnswer>(page, STRIP);
const logAnswer = async (page: Page): Promise<LogEntry[]> => (await read<Envelope<LogEntry[]>>(page, LOG)).data;

/**
 * The five decisions in the order FR-4 gives: a decision whose deadline is on or before the as-of date is in today, one 1 to 7 days
 * after it is in this week; inside a group the larger money at risk comes first, then the earlier deadline. The deadline and the money
 * at risk of each kind come from its own expected/ file: short today's part (step-3-engine's short-today.parts) from short-today.json,
 * stop buying's value that can still be stopped, order short parts and move suppliers by their own figures, and the shipping rule's
 * deadline from its file and its money at risk (the most it saves) from the step 2a engine's file.
 */
async function workedOrder(page: Page): Promise<Worked[]> {
  const { asOf } = await status(page);
  const files = {
    engine: await expectedFigures(page, 'step-3-engine'),
    shortToday: await expectedFigures(page, 'short-today'),
    stopBuying: await expectedFigures(page, 'stop-buying'),
    orderShortParts: await expectedFigures(page, 'order-short-parts'),
    moveSuppliers: await expectedFigures(page, 'move-suppliers'),
    shippingRule: await expectedFigures(page, 'shipping-rule'),
    twoA: await expectedFigures(page, 'step-2a-engine'),
  };
  const found: Array<Omit<Worked, 'group'>> = [];
  for (const part of String(files.engine['short-today.parts']).split(/\s+/).filter((name) => name !== '')) {
    const key = `short-today.${part.toLowerCase()}`;
    found.push({ uid: `short-today__${part}`, kind: 'short-today', deadline: String(files.shortToday[`${key}.deadline`]), money: String(files.shortToday[`${key}.money-at-risk`]) });
  }
  found.push({ uid: 'stop-buying__all', kind: 'stop-buying', deadline: String(files.stopBuying['stop-buying.deadline']), money: String(files.stopBuying['stop-buying.stoppable.value']) });
  for (const [kind, file] of [['order-short-parts', files.orderShortParts], ['move-suppliers', files.moveSuppliers]] as const) {
    found.push({ uid: `${kind}__all`, kind, deadline: String(file[`${kind}.deadline`]), money: String(file[`${kind}.money-at-risk`]) });
  }
  found.push({ uid: 'shipping-rule__all', kind: 'shipping-rule', deadline: String(files.shippingRule['shipping-rule.deadline']), money: String(files.twoA['supply.saves.0.value']) });
  const worked: Worked[] = found.map((item) => {
    const away = dayCount(asOf, item.deadline);
    if (away > 7) throw new Error(`${item.uid} is due ${away} days after the as-of date, beyond the list's two groups`);
    return { ...item, group: away <= 0 ? 'today' : 'this-week' };
  });
  const groupRank = (group: string): number => (group === 'today' ? 0 : 1);
  return worked.sort((a, b) => groupRank(a.group) - groupRank(b.group) || (cents(a.money) === cents(b.money) ? 0 : cents(a.money) > cents(b.money) ? -1 : 1) || a.deadline.localeCompare(b.deadline));
}

/** Whether the stack is as an install leaves it: the log empty, every decision of the plan, every job and the one warning open. */
async function isFresh(page: Page): Promise<boolean> {
  try {
    const plan = await workedOrder(page);
    const list = await listAnswer(page);
    const strip = await stripAnswer(page);
    const rows = list.data.groups.flatMap((group) => group.decisions);
    return (
      (await logAnswer(page)).length === 0 &&
      rows.length === plan.length &&
      rows.every((row) => row.state === 'open') &&
      strip.data.jobs.length === SAMPLE_JOBS.length &&
      strip.data.jobs.every((job) => job.state === 'open') &&
      strip.data.warnings.length === 1 &&
      strip.data.warnings.every((warning) => warning.state === 'open')
    );
  } catch {
    return false;
  }
}

/** Runs reset.sh and waits until the stack is fresh again, at most 240 s. */
async function freshFull(page: Page): Promise<void> {
  await runReset();
  const until = Date.now() + 240_000;
  while (!(await isFresh(page))) {
    if (Date.now() > until) throw new Error('after reset.sh the stack did not list the full plan, its jobs and its warning open within 240 seconds');
    await new Promise((done) => setTimeout(done, 3000));
  }
}

/**
 * A test on a fresh stack: reset.sh runs first only when the stack is not fresh, `run` follows, and, when `changes` is true, reset.sh
 * runs again afterward, also when `run` fails, unless `run` answers true (it ended with a reset of its own). A failure of the closing
 * reset is reported only when `run` passed.
 */
async function onFresh(page: Page, changes: boolean, run: () => Promise<boolean | void>): Promise<void> {
  if (!(await isFresh(page))) await freshFull(page);
  let first: unknown;
  let left = false;
  try {
    left = (await run()) === true;
  } catch (error) {
    first = error;
    throw error;
  } finally {
    if (changes && !left) {
      try {
        await freshFull(page);
      } catch (error) {
        if (first === undefined) throw error;
        console.log(`the closing reset failed as well: ${error instanceof Error ? error.message : String(error)}`);
      }
    }
  }
}

/** The full name of the account, as the product writes it into the by-line of the log. */
async function fullName(): Promise<string> {
  const [name] = await session([`Write !,"RES ",##class(OcuDocket.Core.Config).FullName(${quote(user)})`]);
  if (!name) throw new Error(`the full name of ${user} could not be read`);
  return name;
}

/** The decisions and the plan's figures as the list serves them, against the worked order and the expected/ files. */
async function expectFreshList(page: Page): Promise<Worked[]> {
  const plan = await workedOrder(page);
  const list = await listAnswer(page);
  expect(list.asOfText, 'the as-of text is the long date of the as-of date').toBe(longDate(list.asOf));
  expect(list.data.count.text).toBe(countText(plan.length));
  expect(list.data.count.text, 'the Fixed count line').toBe(FIXED_COUNT);
  expect(Number(list.data.count.value)).toBe(plan.length);
  expect(list.data.groups.map((group) => [group.id, group.name])).toEqual([['today', strings['decisions.group.today']], ['this-week', strings['decisions.group.this-week']]]);
  const served = list.data.groups.flatMap((group) => group.decisions.map((row) => ({ group: group.id, row })));
  expect(served.map((item) => item.row.uid), 'the decisions in the worked order').toEqual(plan.map((item) => item.uid));
  expect(served.map((item) => item.group), 'each in its group').toEqual(plan.map((item) => item.group));
  for (const [place, item] of served.entries()) {
    expect(item.row.state, `${item.row.uid} is open`).toBe('open');
    expect(item.row.moneyAtRisk.value, `${item.row.uid}: the money at risk is the file's figure`).toBe(plan[place].money);
    expect(item.row.deadline, `${item.row.uid}: the deadline is the file's figure`).toBe(plan[place].deadline);
  }
  return plan;
}

/** The strip as it serves the fresh install: the three jobs in their fixed order, the one storm warning of the recorded sample. */
async function expectFreshStrip(page: Page): Promise<StripAnswer> {
  const strip = await stripAnswer(page);
  expect(strip.data.jobs.map((job) => job.kind)).toEqual(SAMPLE_JOBS);
  expect(strip.data.jobs.every((job) => job.state === 'open')).toBe(true);
  expect(strip.data.warnings.map((warning) => [warning.kind, warning.source, warning.state])).toEqual([['storm-warning', 'recorded-sample', 'open']]);
  return strip;
}

/** The header's as-of line: "Data as of" and the long date, each as the catalog and the status write them. */
async function expectAsOf(page: Page, asOfText: string): Promise<void> {
  await expect(page.locator('ocu-app-header .readout .label')).toHaveText(strings['shell.header.as-of'].replace('{date}', '').trim());
  await expect(page.locator('ocu-app-header .readout .type-body-strong')).toHaveText(asOfText);
}

/** Opens the decision of a titled row on the home view and waits for its title. */
async function openRow(page: Page, title: string): Promise<void> {
  await page.locator('ocu-decision-row', { hasText: title }).locator('button.row').click();
  await page.locator('ocu-decision-view').waitFor();
  await expect(page.locator('ocu-decision-view h1, ocu-decision-view h2').first()).toContainText(title);
}

/**
 * Presses the one Approve of the opened decision, in the option given, and presses nothing else: a dialog would hold the request, so
 * the answer comes only when no dialog stands in the way. Returns the notice and the answer.
 */
async function approvePlain(page: Page, uid: string, optionId: string): Promise<{ notice: Locator; pressed: Pressed }> {
  const approveButton = page.locator('ocu-option-block ocu-button-primary button');
  await expect(page.locator(`ocu-option-block input[type="radio"][value="${optionId}"]`)).toBeChecked();
  await expect(approveButton).toHaveCount(1);
  const answered = page.waitForResponse((response) => response.url().endsWith(`/v1/decisions/${uid}/approve`) && response.request().method() === 'POST', { timeout: PRESS_LIMIT_MS });
  answered.catch(() => undefined);
  await approveButton.click();
  const notice = page.locator('ocu-approve-notice ocu-result-notice');
  await expect(notice).toBeVisible({ timeout: PRESS_LIMIT_MS });
  const response = await answered;
  expect(response.status()).toBe(200);
  const pressed = ((await response.json()) as { data: Pressed }).data;
  expect(pressed.outcome).toBe('applied');
  await expect(page.locator('ocu-home')).toHaveCount(1);
  await expect(notice.locator('.sentence').first()).toHaveText(pressed.sentence);
  return { notice, pressed };
}

/** Confirms the job from its row, agreeing to its amount; returns the answer. */
async function confirmJob(page: Page, job: Job): Promise<Pressed> {
  if (job.amount === null || job.agreeLabel === null) throw new Error(`${job.uid} has no amount to agree to`);
  const row = page.locator('ocu-job-row', { hasText: job.title });
  const confirmButton = row.locator('ocu-button-secondary.side button');
  await expect(confirmButton).toHaveText(strings['strip.job.confirm']);
  await confirmButton.click();
  const dialog = page.locator('ocu-large-amount-step dialog');
  await expect(dialog).toBeVisible();
  await expect(dialog.locator('.amount')).toHaveText(job.amount.text);
  const answered = page.waitForResponse((response) => response.url().endsWith(`/v1/strip/${job.uid}/confirm`) && response.request().method() === 'POST', { timeout: PRESS_LIMIT_MS });
  answered.catch(() => undefined);
  await dialog.locator('ocu-button-primary button').click();
  const notice = row.locator('ocu-confirm-notice ocu-result-notice');
  await expect(notice).toBeVisible({ timeout: PRESS_LIMIT_MS });
  const response = await answered;
  expect(response.status()).toBe(200);
  const pressed = ((await response.json()) as { data: Pressed }).data;
  expect(pressed.outcome).toBe('applied');
  await expect(notice.locator('.lead')).toHaveText(strings['press.notice.done']);
  await expect(notice.locator('.sentence').first()).toHaveText(pressed.sentence);
  const [effect] = pressed.effect;
  await expect(notice.locator('.shown').first()).toHaveText(fill('press.notice.effect', { name: effect.name, before: effect.before.text, after: effect.after.text }));
  return pressed;
}

/** The pack list served on the log entry of the decision, and the entry. */
async function packListOf(page: Page, uid: string): Promise<{ entry: LogEntry; list: PackList }> {
  const entry = (await logAnswer(page)).find((found) => found.decision === uid);
  if (entry?.record?.packList === undefined) throw new Error(`GET /v1/log serves no pack list for ${uid}`);
  return { entry, list: entry.record.packList };
}

/**
 * The real short today pack list opened from the log: the heads are the served columns (the part's own headings for the units and the
 * revenue per unit), both groups' heading rows, every served line once in served order, the 0-unit lines among them; in the stacked
 * form a cell with an empty value draws neither its label nor its value; printed, the table keeps the cell blank and has its head row
 * on every page that holds a line and every line once.
 */
async function expectRealPackList(page: Page, uid: string, part: string, shipLines: number, waitLines: number): Promise<void> {
  const { entry, list } = await packListOf(page, uid);
  const heads = [strings['pack-list.column.store'], strings['pack-list.column.basket'], strings['pack-list.column.quantity'], strings['pack-list.column.requested-ship-date'], strings[`short-today.${part}.needed`], strings['pack-list.column.revenue'], strings[`short-today.${part}.per-unit`]];
  expect(PACK_COLUMNS.map((key) => list.columns[key]), 'the served heads are the catalog\'s, with the part\'s own').toEqual(heads);
  expect(list.lines.filter((line) => line.group === 'ship').length, 'the lines that ship, as the file holds them').toBe(shipLines);
  expect(list.lines.filter((line) => line.group === 'wait').length, 'the lines that wait, as the file holds them').toBe(waitLines);
  expect(list.groups.ship.count.value).toBe(shipLines);
  expect(list.groups.wait.count.value).toBe(waitLines);
  const zeroUnits = list.lines.filter((line) => line.units.value === 0);
  expect(zeroUnits.length, 'the list holds lines of 0 units').toBeGreaterThan(0);
  expect(zeroUnits.every((line) => line.revenuePerUnit.text === ''), 'a 0-unit line serves no revenue per unit text').toBe(true);

  const row = page.locator(`ocu-log-entry[data-entry="${entry.id}"]`);
  await expect(row).toHaveCount(1);
  await row.locator('ocu-pack-list button').click();
  await expect(row.locator('ocu-pack-list tbody')).toHaveCount(2);
  const ordered = [...list.lines.filter((line) => line.group === 'ship'), ...list.lines.filter((line) => line.group === 'wait')];
  await expect(row.locator('ocu-pack-list tr.line'), 'every served line is drawn once').toHaveCount(list.lines.length);
  const drawn = await row.locator('ocu-pack-list tr.line').evaluateAll((rows) =>
    rows.map((line) =>
      Array.from(line.querySelectorAll('td')).map((cell) => {
        const label = cell.querySelector('.label') as HTMLElement;
        const value = cell.querySelector('.value') as HTMLElement;
        return { text: (value.textContent ?? '').replace(/\s+/g, ' ').trim(), empty: cell.classList.contains('empty'), cell: cell.checkVisibility(), label: label.checkVisibility(), value: value.checkVisibility() };
      }),
    ),
  );
  expect(drawn.map((cells) => cells.map((cell) => cell.text)), 'the served cells in served order').toEqual(ordered.map(cellsOf));
  expect(await row.locator('ocu-pack-list thead').evaluate((node) => node.checkVisibility()), 'the container is narrow: the head row is not drawn and each line stacks').toBe(false);
  let blank = 0;
  for (const cells of drawn) {
    expect(cells).toHaveLength(PACK_COLUMNS.length);
    for (const [place, cell] of cells.entries()) {
      if (cell.text === '') {
        blank += 1;
        expect(cell, 'a cell with an empty value is marked empty and draws neither its label nor its value').toEqual({ text: '', empty: true, cell: false, label: false, value: false });
      } else {
        expect(cell.empty).toBe(false);
        expect(cell.value, `"${cell.text}" is drawn`).toBe(true);
        expect(cell.label, `the label of "${cell.text}" is drawn, apart from the store's`).toBe(place > 0);
      }
    }
  }
  expect(blank, 'every 0-unit line has its empty cell').toBeGreaterThanOrEqual(zeroUnits.length);

  await page.setViewportSize({ width: WIDE_WIDTH, height: 900 });
  const host = row.locator('ocu-pack-list');
  await host.evaluate((node) => {
    (node as HTMLElement).style.width = '90rem';
    (node as HTMLElement).style.maxWidth = 'none';
  });
  try {
    await expect(row.locator('ocu-pack-list thead'), 'wide enough, the head row is drawn').toBeVisible();
    const emptied = await row.locator('ocu-pack-list tr.line td.empty').evaluateAll((cells) => cells.map((cell) => ({ display: getComputedStyle(cell).display, cell: cell.checkVisibility() })));
    expect(emptied.length, 'the empty cells are the same ones in the table form').toBe(blank);
    expect(emptied.every((cell) => cell.display === 'table-cell' && cell.cell), 'in the table form an empty cell stays a blank cell of its row').toBe(true);
  } finally {
    await host.evaluate((node) => {
      (node as HTMLElement).style.removeProperty('width');
      (node as HTMLElement).style.removeProperty('max-width');
    });
    await page.setViewportSize({ width: 1024, height: 768 });
  }

  const listed = await status(page);
  await page.setViewportSize({ width: PRINT_WIDTH, height: 768 });
  await page.emulateMedia({ media: 'print', colorScheme: 'light' });
  try {
    const cellsDisplay = await row.locator('ocu-pack-list tr.line td').evaluateAll((cells) => cells.map((cell) => getComputedStyle(cell).display));
    expect(cellsDisplay.length, 'seven cells for each line, the empty ones as blank cells').toBe(PACK_COLUMNS.length * list.lines.length);
    expect(cellsDisplay.every((display) => display === 'table-cell')).toBe(true);
    const pages = pdfPages(await page.pdf({ width: '8.5in', height: PAGE_HEIGHT }));
    expect(pages.length, 'a page height that forces two or more pages').toBeGreaterThanOrEqual(2);
    const head = squash(heads.join(' '));
    const texts = ordered.map((line) => squash(cellsOf(line).join(' ')));
    const wanted = new Map<string, number>();
    for (const text of texts) wanted.set(text, (wanted.get(text) ?? 0) + 1);
    const seen = new Map<string, number>();
    let withLines = 0;
    for (const [at, text] of pages.entries()) {
      const flat = squash(text);
      expect(flat, `page ${at + 1} has the as-of text`).toContain(squash(listed.asOfText));
      let here = 0;
      for (const line of wanted.keys()) {
        const found = flat.split(line).length - 1;
        here += found;
        if (found > 0) seen.set(line, (seen.get(line) ?? 0) + found);
      }
      if (here > 0) {
        withLines += 1;
        expect(flat, `page ${at + 1} holds lines and has the head row`).toContain(head);
      }
    }
    expect(withLines, 'the lines are on two or more pages').toBeGreaterThanOrEqual(2);
    for (const [line, times] of wanted) expect(seen.get(line) ?? 0, `the line "${line}" is printed ${times} time(s), whole`).toBe(times);
    const all = squash(pages.join('\n'));
    for (const group of ['ship', 'wait'] as const) expect(all, `the heading of the ${group} group`).toContain(squash(`${list.groups[group].name}: ${list.groups[group].count.text} ${list.groups[group].revenue.text}`));
  } finally {
    await page.emulateMedia({ media: 'screen', colorScheme: 'light' });
    await page.setViewportSize({ width: 1024, height: 768 });
  }
}

test.describe('step 3 as a whole, on a stack', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.skip(resetDir === '' || !existsSync(join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
  test.describe.configure({ mode: 'serial', timeout: 900_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  const started = Date.now();
  test.afterAll(() => {
    console.log(`full_plan_seconds=${Math.round((Date.now() - started) / 1000)}`);
  });

  test('FRESH LIST and FRESH STRIP: five decisions in the worked order, three jobs and one warning, as the API serves them and the screen draws them', async ({ page }) => {
    await onFresh(page, false, async () => {
      const problems: string[] = [];
      const plan = await expectFreshList(page);
      const strip = await expectFreshStrip(page);
      const served = await status(page);

      await openHome(page, problems);
      await expectAsOf(page, served.asOfText);
      await expect(page.locator('ocu-decision-count h1')).toHaveText(FIXED_COUNT);
      await expect(page.locator('ocu-deadline-group h2')).toHaveText([strings['decisions.group.today'], strings['decisions.group.this-week']]);
      const rows = page.locator('ocu-decision-row');
      await expect(rows).toHaveCount(plan.length);
      const list = await listAnswer(page);
      const listed = list.data.groups.flatMap((group) => group.decisions);
      for (const [place, item] of plan.entries()) {
        await expect(rows.nth(place).locator('.title .text'), `row ${place + 1}`).toHaveText(listed[place].title);
        await expect(rows.nth(place).locator('.money')).toHaveText(listed[place].moneyAtRisk.text);
        expect(listed[place].uid).toBe(item.uid);
      }
      for (const [group, name] of [['today', strings['decisions.group.today']], ['this-week', strings['decisions.group.this-week']]] as const) {
        const inGroup = list.data.groups.find((found) => found.id === group)?.decisions.map((row) => row.title) ?? [];
        await expect(page.locator('ocu-deadline-group', { has: page.locator('h2', { hasText: name }) }).locator('ocu-decision-row .title .text')).toHaveText(inGroup);
      }
      const drawn = page.locator('ocu-todo-strip ocu-job-row .title, ocu-todo-strip ocu-warning-row .title');
      const titles = [...strip.data.jobs.map((job) => job.title), ...(await stripAnswer(page)).data.warnings.map((warning) => warning.title)];
      await expect(drawn).toHaveCount(titles.length);
      for (const [place, title] of titles.entries()) await expect(drawn.nth(place)).toContainText(title);
      expect(apartFromDrops(problems)).toEqual([]);
    });
  });

  test('UJ-1: Sam\'s Monday with the guide off, the real short today pack list, and a reset after the whole journey', async ({ page }) => {
    test.setTimeout(1_500_000);
    await onFresh(page, true, async () => {
      const problems: string[] = [];
      const plan = await workedOrder(page);
      const who = await fullName();
      const by = fill('log.by.screen', { who });
      expect(by, 'the by-line of Sam\'s screen names the account\'s full name').toContain(who);
      const shortToday = plan.find((item) => item.kind === 'short-today');
      if (shortToday === undefined) throw new Error('the plan holds no short today decision');
      const part = shortToday.uid.slice('short-today__'.length).toLowerCase();
      const titles = new Map((await listAnswer(page)).data.groups.flatMap((group) => group.decisions).map((row) => [row.uid, row.title]));
      const title = (uid: string): string => titles.get(uid) ?? uid;
      const stripBefore = await expectFreshStrip(page);
      const jobTitle = (kind: string): string => stripBefore.data.jobs.find((job) => job.kind === kind)?.title ?? kind;

      // Sign in, guide off: the as-of line and the count are in view with no scroll.
      await openHome(page, problems);
      await setGuide(page, false);
      await expect(page.locator('ocu-guide-strip')).toHaveCount(0);
      const served = await status(page);
      expect(served.asOfText).toBe(longDate(served.asOf));
      await expectAsOf(page, served.asOfText);
      await expect(page.locator('ocu-app-header .readout')).toContainText(FIXED_AS_OF);
      await expect(page.locator('ocu-app-header .readout .type-body-strong')).toBeInViewport({ ratio: 1 });
      await expect(page.locator('ocu-decision-count h1')).toBeInViewport({ ratio: 1 });
      await expect(page.locator('ocu-decision-count h1')).toHaveText(FIXED_COUNT);
      expect(await page.evaluate(() => window.scrollY)).toBe(0);

      // Short today: Approve with no dialog; 4 left and "Changed".
      await openRow(page, title(shortToday.uid));
      const shortDetail = (await read<Envelope<Detail>>(page, `${LIST}/${shortToday.uid}`)).data;
      const byRevenue = shortDetail.options.find((option) => option.labels.includes('recommended'));
      if (byRevenue === undefined || byRevenue.amount !== null) throw new Error('short today has no recommended option without an amount');
      const { notice } = await approvePlain(page, shortToday.uid, byRevenue.id);
      await expect(notice.locator('.lead')).toHaveText(strings['press.notice.done']);
      await expect(page.locator('ocu-decision-count h1')).toHaveText(countText(plan.length - 1));
      await expect(page.locator('ocu-decision-count ocu-status-pill')).toHaveText(strings['kpis.tile.changed']);

      // Its pack list from the log.
      await page.locator('ocu-approve-notice a.link', { hasText: strings['press.notice.log'] }).click();
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
      const shortFigures = await expectedFigures(page, 'short-today');
      await expectRealPackList(page, shortToday.uid, part, Number(shortFigures[`short-today.${part}.by-revenue.ship`]), Number(shortFigures[`short-today.${part}.by-revenue.wait`]));
      await page.locator('ocu-app-header a.home').click();
      await page.locator('ocu-decision-count h1').waitFor();

      // Stop buying: its lines and value from the file, Approve and agree; 3 left and "Changed".
      const buying = await expectedFigures(page, 'stop-buying');
      await openRow(page, title('stop-buying__all'));
      const buyingDetail = (await read<Envelope<Detail>>(page, `${LIST}/stop-buying__all`)).data;
      await page.locator('ocu-decision-view ocu-figure-link button').click();
      const lines = page.locator('ocu-decision-view ocu-figure-rows tbody tr:not(.note-row)');
      await expect(lines, 'the total row and one row for each line that can be stopped').toHaveCount(Number(buying['stop-buying.stoppable.lines']) + 1);
      const rowsServed = (await read<Envelope<{ rows: Array<{ kind: string; cells: Figure[] }> }>>(page, `${LIST}/stop-buying__all/rows`)).data.rows;
      expect(rowsServed[0].kind).toBe('total');
      expect(rowsServed[0].cells[0].value, 'the total row holds the lines of the file').toBe(String(buying['stop-buying.stoppable.lines']));
      expect(rowsServed[0].cells[rowsServed[0].cells.length - 1].value, 'and the value of the file').toBe(String(buying['stop-buying.stoppable.value']));
      await expect(page.locator('ocu-decision-view ocu-figure-rows tr.total td').last()).toHaveText(rowsServed[0].cells[rowsServed[0].cells.length - 1].text);
      await approve(page, buyingDetail, false);
      await expect(page.locator('ocu-decision-count h1')).toHaveText(countText(plan.length - 2));

      // The shipping rule, kept at 21 days: "Recorded."; 2 left and "Changed".
      const rule = plan.find((item) => item.kind === 'shipping-rule');
      if (rule === undefined) throw new Error('the plan holds no shipping rule');
      await openRow(page, title(rule.uid));
      const ruleDetail = (await read<Envelope<Detail>>(page, `${LIST}/${rule.uid}`)).data;
      const keep = ruleDetail.options.find((option) => option.labels.includes('leave-as-is'));
      if (keep === undefined) throw new Error('the shipping rule has no leave-as-is option');
      await page.locator(`ocu-option-block input[type="radio"][value="${keep.id}"]`).check();
      const kept = await approvePlain(page, rule.uid, keep.id);
      await expect(kept.notice.locator('.lead')).toHaveText(strings['press.notice.recorded']);
      await expect(page.locator('ocu-decision-count h1')).toHaveText(countText(plan.length - 3));
      await expect(page.locator('ocu-decision-count ocu-status-pill')).toHaveText(strings['kpis.tile.changed']);

      // Confirm "Remove expired stock": the units of the file.
      const removal = await expectedFigures(page, 'remove-expired-stock');
      const job = (await stripAnswer(page)).data.jobs.find((found) => found.kind === 'remove-expired-stock');
      if (job === undefined) throw new Error('the strip lists no remove expired stock job');
      expect(job.amount?.value, 'the job\'s amount is the file\'s').toBe(String(removal['removed.value']));
      const confirmed = await confirmJob(page, job);
      expect(Number(confirmed.effect[0].before.value), 'the effect starts from the units of the file').toBe(Number(removal['listed.units']));
      expect(Number(confirmed.effect[0].after.value), 'and ends at the units the file leaves').toBe(Number(removal['left-out.units']));
      expect((await stripAnswer(page)).data.jobs.find((found) => found.kind === 'remove-expired-stock')?.state).toBe('confirmed');

      // The log: four entries, newest first, each by the account's full name from Sam's screen.
      await page.locator('ocu-app-header a.home').click();
      await page.evaluate(() => {
        location.hash = '#/log';
      });
      const order = [jobTitle('remove-expired-stock'), title(rule.uid), title('stop-buying__all'), title(shortToday.uid)];
      await expect(page.locator('ocu-log-entry')).toHaveCount(order.length);
      await expect(page.locator('ocu-log-entry .head .title')).toHaveText(order);
      await expect(page.locator('ocu-log-entry .by')).toHaveText(order.map(() => by));
      const logged = await logAnswer(page);
      expect(logged.map((entry) => entry.title)).toEqual(order);
      await expect(page.locator('ocu-log-entry .choice'), 'each entry draws the choice as served').toHaveText(logged.map((entry) => entry.choice));
      const pressedNames = [keep.name, buyingDetail.options.find((option) => option.labels.includes('recommended'))?.name, byRevenue.name];
      expect(logged.slice(1).map((entry) => entry.choice), 'each decision entry names the option pressed').toEqual(pressedNames);
      expect(apartFromDrops(problems)).toEqual([]);

      // The rest of the full journey through the API: order short parts (recommended, the served amount) and the chase job.
      const ordering = await expectedFigures(page, 'order-short-parts');
      const orderDetail = (await read<Envelope<Detail>>(page, `${LIST}/order-short-parts__all`)).data;
      const full = orderDetail.options.find((option) => option.labels.includes('recommended'));
      if (full === undefined || full.amount === null) throw new Error('order short parts has no recommended option with an amount');
      expect(full.amount.value, 'the served amount is the file\'s').toBe(String(ordering['order-short-parts.full.cost']));
      await post(page, `${LIST}/order-short-parts__all/approve`, { optionId: full.id, amountShown: full.amount.value });
      const chase = (await stripAnswer(page)).data.jobs.find((found) => found.kind === 'chase-overdue-shipments');
      if (chase === undefined) throw new Error('the strip lists no chase overdue shipments job');
      await post(page, `${STRIP}/${chase.uid}/confirm`, { amountShown: chase.amount?.value ?? null });
      const chasing = await expectedFigures(page, 'chase-overdue-shipments');

      const before = await productState();
      expect(before.orders, 'the order created purchase orders').toBeGreaterThan(0);
      expect(before.marks, 'short today and the chase marked every shipment the chase file lists').toBe(Number(chasing['listed.shipments']));
      expect(before.compare, 'the figures no longer match the install\'s').toBe('fail');
      expect((await logAnswer(page)).find((entry) => entry.decision === shortToday.uid)?.record?.packList, 'the short today entry holds its pack list').toBeDefined();

      await freshFull(page);
      const after = await productState();
      expect(after).toEqual({ orders: 0, marks: 0, compare: 'ok' });
      expect(await logAnswer(page)).toEqual([]);
      expect((await expectFreshList(page)).map((item) => item.uid)).toEqual(plan.map((item) => item.uid));
      await expectFreshStrip(page);
      return true;
    });
  });

  test('VALUE ON ORDER: at 1024 x 768 with the guide on, the first fact of stop buying shows its figure and its "Value on order" sentence in view, the sentence directly after the figure', async ({ page }) => {
    await onFresh(page, false, async () => {
      const problems: string[] = [];
      await page.setViewportSize({ width: 1024, height: WINDOW_HEIGHT });
      await openHome(page, problems);
      await expect(page.locator('ocu-guide-strip')).toHaveCount(1);
      const uid = 'stop-buying__all';
      const served = (await read<Envelope<{ facts: Array<{ figure: Figure | null; sentence: string }> }>>(page, `${LIST}/${uid}`)).data;
      const fact = served.facts[0];
      if (fact === undefined || fact.figure === null) throw new Error('the first fact of stop buying has no figure');
      const covered = await expectedFigures(page, 'step-2a-engine');
      expect(fact.figure.value, 'the first fact\'s figure is the value on order of the covered parts of the file').toBe(String(covered['supply.covered.on-order.value']));
      expect(fact.sentence.startsWith('Value on order'), 'the first fact\'s sentence is the "Value on order" sentence').toBe(true);

      await page.evaluate((hash) => {
        location.hash = hash;
      }, `#/decisions/${uid}`);
      await page.locator('ocu-decision-view').waitFor();
      const figure = page.locator('ocu-decision-view .fact').first().locator('.figure');
      const sentence = page.locator('ocu-decision-view .fact').first().locator('p.type-body').first();
      await expect(figure).toHaveText(fact.figure.text);
      await expect(sentence).toHaveText(fact.sentence);
      const next = await figure.evaluate((node) => node.nextElementSibling?.className ?? '');
      expect(next.split(' '), 'the sentence is the figure\'s next element').toContain('type-body');
      expect(await figure.evaluate((node) => node.nextElementSibling?.textContent?.trim().startsWith('Value on order') ?? false), 'and it starts "Value on order"').toBe(true);
      const where = async (place: Locator): Promise<{ top: number; bottom: number }> => {
        const box = await place.boundingBox();
        if (box === null) throw new Error('the fact has no box on the page');
        return { top: box.y, bottom: box.y + box.height };
      };
      const [figureBox, sentenceBox] = [await where(figure), await where(sentence)];
      expect(figureBox.top, 'the figure starts inside the window').toBeGreaterThanOrEqual(0);
      expect(figureBox.bottom, 'and ends inside it, with no scroll').toBeLessThanOrEqual(WINDOW_HEIGHT);
      expect(sentenceBox.top, 'the sentence starts inside the window').toBeGreaterThanOrEqual(0);
      expect(sentenceBox.bottom, 'and ends inside it, with no scroll').toBeLessThanOrEqual(WINDOW_HEIGHT);
      expect(sentenceBox.top, 'the sentence stands under the figure').toBeGreaterThanOrEqual(figureBox.bottom - 1);
      expect(apartFromDrops(problems, true)).toEqual([]);
    });
  });

  test('ISSUE LINE: at 390 px, the page of each of the five decisions shows the open line that names its issue, with the id GET /v1/decisions/<uid> serves, in whole words', async ({ page }) => {
    await onFresh(page, false, async () => {
      const problems: string[] = [];
      await openHome(page, problems);
      await page.setViewportSize({ width: 390, height: WINDOW_HEIGHT });
      const listed = (await listAnswer(page)).data.groups.flatMap((group) => group.decisions);
      const kinds: string[] = [];
      for (const row of listed) {
        const served = (await read<Envelope<{ kind: string; state: string; issueUid: string | null }>>(page, `${LIST}/${row.uid}`)).data;
        kinds.push(served.kind);
        expect(served.state, `${row.uid} is open`).toBe('open');
        expect(typeof served.issueUid === 'string' && served.issueUid !== '', `${row.uid} is served with the uid of its issue`).toBe(true);
        await page.evaluate((hash) => {
          location.hash = hash;
        }, `#/decisions/${row.uid}`);
        const line = page.locator('ocu-decision-detail section.panel > .issue');
        await expect(line, row.uid).toHaveCount(1);
        await expect(line, row.uid).toHaveText(fill('decision-detail.issue.open', { issue: served.issueUid as string }));
        expect(await wordsOnTwoLines(line), `${row.uid}: the line keeps whole words`).toEqual([]);
        expect(await line.evaluate((node) => node.getBoundingClientRect().right <= document.documentElement.clientWidth), `${row.uid}: the line ends inside the window`).toBe(true);
      }
      expect([...kinds].sort(), 'one page of each of the five decision kinds').toEqual(['move-suppliers', 'order-short-parts', 'shipping-rule', 'short-today', 'stop-buying']);
      expect(apartFromDrops(problems, true)).toEqual([]);
    });
  });

  test('GUIDE ORDER: the guide names stop buying, then each next item as the one before it is settled, and never the pack-first list', async ({ page }) => {
    await onFresh(page, true, async () => {
      const problems: string[] = [];
      await openHome(page, problems);
      const pack = (await stripAnswer(page)).data.jobs.find((job) => job.kind === 'pack-first-list');
      if (pack === undefined) throw new Error('the strip lists no pack-first list');
      const line = page.locator('ocu-guide-strip .next-words');
      for (const [place, kind] of GUIDE_KINDS.entries()) {
        const rows = (await listAnswer(page)).data.groups.flatMap((group) => group.decisions).filter((row) => row.state === 'open');
        const jobs = (await stripAnswer(page)).data.jobs.filter((job) => job.state === 'open' && job.confirm === true && job.list !== true);
        const row = rows.find((found) => kindOf(found.uid) === kind);
        const job = jobs.find((found) => found.kind === kind);
        const item = row ?? job;
        if (item === undefined) throw new Error(`${kind} is not open when the guide should name it`);
        if (place > 0) {
          await page.reload();
          await page.locator('ocu-guide-strip').waitFor();
        }
        const named = place === 0 ? strings['guide-part-one.open.first'] : fill(job !== undefined ? 'guide-part-one.open.job' : 'guide-part-one.open.decision', { title: item.title });
        await expect(line, `the guide names ${kind}`).toHaveText(named, { timeout: 60_000 });
        await expect(page.locator(PILL)).toHaveCount(1);
        await expect(page.locator(PILL).locator('xpath=ancestor::*[self::ocu-decision-row or self::ocu-job-row][1]')).toContainText(item.title);
        if (row !== undefined) {
          const { options } = (await read<Envelope<Detail>>(page, `${LIST}/${encodeURIComponent(row.uid)}`)).data;
          const option = options.find((candidate) => candidate.labels.includes('leave-as-is'));
          if (option === undefined) throw new Error(`${row.uid} offers no leave-as-is option to settle it by`);
          await post(page, `${LIST}/${encodeURIComponent(row.uid)}/approve`, { optionId: option.id, amountShown: option.amount?.value ?? null });
        } else if (job !== undefined) {
          await post(page, `${STRIP}/${encodeURIComponent(job.uid)}/confirm`, { amountShown: job.amount?.value ?? null });
        }
      }
      await page.reload();
      await page.locator('ocu-guide-strip').waitFor();
      await expect(line).toHaveText(strings['guide-part-one.nothing.local'], { timeout: 60_000 });
      await expect(page.locator(PILL)).toHaveCount(0);
      expect((await stripAnswer(page)).data.jobs.find((job) => job.kind === 'pack-first-list')?.state, 'the pack-first list was never settled').toBe('open');
      expect(apartFromDrops(problems, true)).toEqual([]);
    });
  });

  test('GONE OPTION: pressing an option the item no longer offers, from a screen opened before, says it could not do that and offers Try again', async ({ page }) => {
    await onFresh(page, true, async () => {
      const problems: string[] = [];
      const uid = 'order-short-parts__all';
      const originalAsOf = (await status(page)).asOf;
      await openHome(page, problems);
      const detail = (await read<Envelope<Detail>>(page, `${LIST}/${uid}`)).data;
      const cautious = detail.options.find((option) => option.labels.includes('cautious'));
      if (cautious === undefined) throw new Error('order short parts offers no cautious option on the fresh list');
      await openRow(page, detail.title);
      await expect(page.locator('ocu-option-block')).toHaveCount(detail.options.length);

      // The screen learns nothing while its status reads are held; then the cautious option is left out and the decision stays open.
      const held: Array<() => Promise<void>> = [];
      await page.route('**/ocudocket/api/v1/status', (route) => {
        held.push(() => route.continue());
        return Promise.resolve();
      });
      // Stops holding the status reads, then lets the held ones through: the screen's status read under way gets its answer.
      const releaseStatus = async (): Promise<void> => {
        await page.unroute('**/ocudocket/api/v1/status').catch(() => undefined);
        for (const release of held.splice(0)) await release().catch(() => undefined);
      };
      try {
        const sent = await session([
          `Set ^OcuDocket.Config("asOf") = ${quote(LATE_AS_OF)}`,
          'Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120) Write !,"RES recompute ",$Select($System.Status.IsOK(sc)&&$IsObject($Get(outcome)): outcome.Outcome, 1: "error")',
          'Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Reconcile).%New(), .outcome, 120) Write !,"RES reconcile ",$Select($System.Status.IsOK(sc)&&$IsObject($Get(outcome)): outcome.Outcome, 1: "error")',
        ]);
        expect(sent, 'the recompute and the reconcile through the gate are applied').toEqual(['recompute applied', 'reconcile applied']);
        expect((await status(page)).asOf).toBe(LATE_AS_OF);
        const until = Date.now() + 180_000;
        let served = (await read<Envelope<Detail & { state: string }>>(page, `${LIST}/${uid}`)).data;
        while (served.options.some((option) => option.id === cautious.id) || served.state !== 'open') {
          if (Date.now() > until) throw new Error('the cautious option was not left out of the open decision within 180 seconds');
          await new Promise((done) => setTimeout(done, 3000));
          served = (await read<Envelope<Detail & { state: string }>>(page, `${LIST}/${uid}`)).data;
        }
        const offered = served.options.map((option) => option.id);
        const pressesBefore = (await productPresses());
        const logBefore = (await logAnswer(page)).length;

        // The old screen presses the option that is gone.
        const block = page.locator('ocu-option-block').filter({ hasText: cautious.name });
        await block.locator('input.radio').check();
        const answered = page.waitForResponse((response) => response.url().endsWith(`/v1/decisions/${uid}/approve`) && response.request().method() === 'POST', { timeout: PRESS_LIMIT_MS });
        answered.catch(() => undefined);
        await block.locator('ocu-button-primary button').click();
        const response = await answered;
        expect(response.status()).toBe(400);
        expect(((await response.json()) as { code: string }).code).toBe('invalid-request');
        const notice = page.locator('ocu-option-block ocu-failure-notice');
        await expect(notice, 'the screen says it could not do that').toHaveCount(1, { timeout: 30_000 });
        await expect(notice.locator('.sentence')).toHaveText([strings['shell.failure.message'], strings['shell.failure.no-answer']]);
        await expect(notice.locator('ocu-button-secondary button')).toHaveText(strings['shell.failure.try-again']);
        await expect(page.locator('ocu-option-block ocu-button-primary button'), 'no Approve stands in any block').toHaveCount(0);
        await expect(page.locator('ocu-approve-notice ocu-result-notice')).toHaveCount(0);
        expect(await productPresses(), 'no press record was written').toBe(pressesBefore);
        expect((await logAnswer(page)).length, 'no log entry was written').toBe(logBefore);
        expect((await productState()).orders, 'no order was created').toBe(0);
        expect((await read<Envelope<Detail & { state: string }>>(page, `${LIST}/${uid}`)).data.state, 'the decision is still open').toBe('open');

        // The reads are released after Try again, never before it (owner ruling U-256): released first, both notices clear by themselves
        // and the test could no longer show that Try again re-reads the decision.
        // Try again, pressed while the status reads are still held, is the only thing that can take the block's notice away and bring
        // the decision's options and its Approve back: the screen has learnt nothing else (before it, the blocks are the first read's,
        // one more than `offered`, and no block offers Approve). The shell's own notice (no answer to the status) may stand beside the
        // block's while the reads are held, so only the option area is counted until a status read is answered; then no failure notice
        // stands on the screen at all.
        await notice.locator('ocu-button-secondary button').click();
        await expect(page.locator('ocu-option-block ocu-failure-notice'), 'Try again leaves no failure notice in the decision\'s option area').toHaveCount(0, { timeout: 30_000 });
        await expect(page.locator('ocu-option-block')).toHaveCount(offered.length, { timeout: 30_000 });
        await expect(page.locator('ocu-option-block input.radio')).toHaveCount(offered.length, { timeout: 30_000 });
        await expect(page.locator('ocu-option-block .name')).toHaveText(served.options.map((option) => option.name), { timeout: 30_000 });
        await expect(page.locator('ocu-option-block ocu-button-primary button'), 'Try again drops the press: Approve stands in the selected block').toHaveCount(1, { timeout: 30_000 });
        const statusAnswered = page.waitForResponse((response) => response.url().endsWith('/ocudocket/api/v1/status') && response.status() === 200, { timeout: 30_000 });
        statusAnswered.catch(() => undefined);
        await releaseStatus();
        await statusAnswered;
        await expect(page.locator('ocu-failure-notice'), 'with the status answering, no failure notice stands on the screen').toHaveCount(0, { timeout: 30_000 });
        const left = detail.options.filter((option) => option.id !== cautious.id).map((option) => option.id);
        expect([...offered].sort(), 'what is left is every option of the first read but the cautious one').toEqual([...left].sort());
      } finally {
        await releaseStatus();
      }
      expect(apartFromDrops(problems, true).filter((problem) => !/status of 400\b/.test(problem))).toEqual([]);
      await freshFull(page);
      expect((await status(page)).asOf, 'reset.sh put the as-of date back').toBe(originalAsOf);
      return true;
    });
  });
});

/** What a session reads of the product: the created orders, the shipments marked chased and whether the install's figure comparison passes. */
async function productState(): Promise<{ orders: number; marks: number; compare: string }> {
  const lines = await session([
    'Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.PurchaseOrder WHERE uid %STARTSWITH ?","order-short-parts__all__") Do r.%Next() Write !,"RES orders|",r.%Get("n")',
    'Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.SupplyShipment WHERE ocuChasedTime IS NOT NULL") Do r.%Next() Write !,"RES marks|",r.%Get("n")',
    'Set sc=##class(OcuDocket.Ops.Figures).CompareFigures() Write !,"RES compare|",$Select($System.Status.IsOK(sc): "ok", 1: "fail")',
  ]);
  const read = (key: string): string => lines.find((line) => line.startsWith(`${key}|`))?.slice(key.length + 1) ?? '';
  const state = { orders: Number(read('orders')), marks: Number(read('marks')), compare: read('compare') };
  if (!/^\d+$/.test(read('orders')) || !/^\d+$/.test(read('marks')) || state.compare === '') throw new Error(`the product's state could not be read: ${lines.join(' / ')}`);
  return state;
}

/** How many press records the product holds. */
async function productPresses(): Promise<number> {
  const [line] = await session(['Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM OcuDocket_Store.Press") Do r.%Next() Write !,"RES ",r.%Get("n")']);
  if (line === undefined || !/^\d+$/.test(line)) throw new Error('the press records could not be counted');
  return Number(line);
}
