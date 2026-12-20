import { execFile } from 'node:child_process';
import { existsSync } from 'node:fs';
import { join } from 'node:path';

import { APIRequestContext, APIResponse, Page, expect, request, test } from '@playwright/test';

import { runCi } from '../tools/common.mjs';
import { pdfPages, squash } from './pdf-text';
import { address, password, readSteps, restoreSteps, root, session, signIn, stackName, user, writeSteps } from './stack';
import { waysShown } from './task-steps';
import { watchProblems } from './watch';

// The decision log and the printed decision list on the production build a ci/stack.sh stack serves, reading the real API (Story 17.1).
// It runs only when OCD_SCREEN_STACK names the stack of the install tier's --log case: step 2a on, and ApproveFlowTest.Stage(3, 1) run,
// so that the test decisions zz-test-decision (all, zz-t02, zz-t03, zz-follow1) and the test job zz-test-job (all, zz-follow1) wait
// to be decided and the log is empty. The first tests build on each other: the empty log; Approve of the option half on
// zz-t02 with the progress line watched on every frame (DW-419, printed as approve_press_ms= and approve_frames=); the notice's link
// into the log; Confirm of the test job; the minimum days changed from 14 (what the stage holds them at) to 7 on the Settings screen, which is the newest entry of
// the log and has no link to a decision (DW-493); the three entries as GET /v1/log serves them (the decision entry with the line that names its issue, the other two without), in light and dark; the figure lines (a decision entry shows them, on a routed answer; the Confirm
// and the minimum-days change, though served figures, show none), in light and dark; the minimum days
// put back to 14 through the API (a test.afterAll puts them back too when the file stops early); the "Decision log" entry under
// "Other views", guide on and off; and the home view printed, in light and dark, as computed styles and as the text of each page of the
// PDF. After those, the last two tests each settle a test decision of their own, which no other test approves, and read what the log
// then holds from the API. The settled decision opened read-only from its log entry (light and dark; zz-t03 and zz-follow1 settled on
// the screen, the answer of the Approve dropped on the way back so that its press stays carried): the settled copy as
// GET /v1/decisions/<uid> serves it (figures, facts, notes, options and their effects and reasons, and the line that names its issue), with no carried press, and with
// the way back to the log where it was left by the back link and by the browser's Back. The reset is last: zz-test-decision__all is
// settled through the API, and after a real ./reset.sh (OCD_SCREEN_RESET_DIR names the stack's folder) the step list is put back as
// found and the stack is staged again (printed as restage_seconds=), before the page signs in again; its address reloaded then
// opens the home view with banner 3, and the four staged decisions are listed open with the log empty.
// It reads the API with the page's request context and never imports web/src/generated/. OCD_SCREEN_URL has its trailing slash;
// the account is in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed.
/** The catalogs' words, read from the catalog classes, so that the spec runs in a checkout where the generators have not run. */
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;
const DECISION = 'zz-test-decision__zz-t02';
// The decisions the later tests settle: the read-only test settles OWN_LIGHT in light mode and OWN_DARK in dark mode on the screen, the reset test settles RESET_DECISION through the API.
const OWN_LIGHT = 'zz-test-decision__zz-t03';
const OWN_DARK = 'zz-test-decision__zz-follow1';
const RESET_DECISION = 'zz-test-decision__all';
const STAGED = [DECISION, OWN_LIGHT, OWN_DARK, RESET_DECISION];
// A leave-as-is option: it changes no rows and never asks first.
const KEEP = 'keep';
const JOB = 'zz-test-job__all';
const PRESS_LIMIT_MS = 65_000;
const resetDir = process.env['OCD_SCREEN_RESET_DIR'] ?? '';
const BANNER_GONE = 'That page is not available now. This is the decision list.';

interface Entry {
  id: string;
  at: string;
  asOfText: string;
  result: string;
  title: string;
  choice: string;
  effect: string;
  figures: Array<{ name: string; before: { text: string }; after: { text: string } }>;
  byLine: string;
  decision: string | null;
  issueUid: string | null;
}
interface Listed {
  title: string;
  uid: string;
}
interface Copy {
  state: string;
  uid: string;
  title: string;
  approvedBy: string;
  approvedAt: string;
  chosenOption: string;
  logEntry: string;
  issueUid: string | null;
  moneyAtRisk: { text: string };
  deadlineText: string;
  facts: Array<{ figure?: { text: string }; sentence: string; notes: string[] }>;
  options: Array<{
    id: string;
    name: string;
    notes: string[];
    reason?: string | null;
    effect: Array<{ name: string; before: { text: string }; after: { text: string } }>;
  }>;
}

const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

/** The answer of a GET on the stack's API, signed in as the account, or its status when that is not 200. */
async function readStatus<T>(page: Page, path: string): Promise<T | number> {
  const response: APIResponse = await page.request.get(new URL(path.replace(/^\//, ''), new URL(address).origin + '/').toString(), {
    headers: { authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}` },
  });
  return response.status() === 200 ? ((await response.json()) as T) : response.status();
}

/** The answer of a GET on the stack's API, signed in as the account. */
async function read<T>(page: Page, path: string): Promise<T> {
  const answer = await readStatus<T>(page, path);
  expect(typeof answer === 'number' ? answer : 200, path).toBe(200);
  return answer as T;
}

/** Approves `optionId` of the open decision `uid` through the API, as the account, and requires the answer 200 `applied`. */
async function approveThroughApi(page: Page, uid: string, optionId: string): Promise<void> {
  const response: APIResponse = await page.request.post(new URL(`ocudocket/api/v1/decisions/${uid}/approve`, new URL(address).origin + '/').toString(), {
    headers: { authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}`, 'content-type': 'application/json' },
    data: { optionId, amountShown: null },
    timeout: PRESS_LIMIT_MS,
  });
  expect(response.status(), `the Approve of ${uid}`).toBe(200);
  expect(((await response.json()) as { data: { outcome: string } }).data.outcome, `the Approve of ${uid} is applied`).toBe('applied');
}

const MINIMUM_DAYS = 'ocudocket/api/v1/settings/minimum-days';
/**
 * The minimum days the stage holds them at (the test fixture of the staged decisions), and the other of the Settings screen's values
 * the test changes them to: not the default 21, at which the real shipping-rule decision would be raised beside the test decisions
 * (CandidateKpiFixture.HeldMinimum).
 */
const STAGED_DAYS = 14;
const CHANGED_DAYS = 7;

/** The minimum days the stack holds now, as GET /v1/settings serves them to the account through the request context. */
async function minimumDays(context: APIRequestContext): Promise<number | undefined> {
  const answer = await context.get(new URL('ocudocket/api/v1/settings', new URL(address).origin + '/').toString(), {
    headers: { authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}` },
  });
  expect(answer.status(), 'GET /v1/settings').toBe(200);
  const settings = ((await answer.json()) as { data: Array<{ id: string; choices?: Array<{ days: number; current: boolean }> }> }).data;
  return settings.find((setting) => setting.id === 'minimum-days')?.choices?.find((one) => one.current)?.days;
}

/** Changes the minimum days from `from` to `to` through the API, as the account, and requires the answer 200 `applied`. */
async function changeMinimumDaysThroughApi(context: APIRequestContext, from: number, to: number): Promise<void> {
  const response: APIResponse = await context.put(new URL(MINIMUM_DAYS, new URL(address).origin + '/').toString(), {
    headers: { authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}`, 'content-type': 'application/json' },
    data: { oldValue: from, newValue: to },
    timeout: PRESS_LIMIT_MS,
  });
  expect(response.status(), `the change of the minimum days from ${from} to ${to}`).toBe(200);
  expect(((await response.json()) as { data: { outcome: string } }).data.outcome, `the change from ${from} to ${to} is applied`).toBe('applied');
}

/** The date and time of an instant as the screen's one helper writes it, in this process's time zone and the page's. */
function dateTime(instant: string): string {
  const part: Record<string, string> = {};
  const format = new Intl.DateTimeFormat('en-US', { weekday: 'long', month: 'long', day: 'numeric', year: 'numeric', hour: 'numeric', minute: '2-digit', hourCycle: 'h12', timeZoneName: 'short' });
  for (const { type, value } of format.formatToParts(new Date(instant))) part[type] = value;
  return `${part['weekday']}, ${part['month']} ${part['day']}, ${part['year']}, ${part['hour']}:${part['minute']} ${part['dayPeriod']} ${part['timeZoneName']}`;
}

async function open(page: Page, hash: string, problems: string[]): Promise<void> {
  if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
  await watchProblems(page, problems, true);
  await page.goto(`${address}#/`);
  await signIn(page);
  await page.evaluate((to) => {
    window.location.hash = to;
  }, hash);
}

test.describe('the decision log on the real API', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 240_000 });
  test.use({ viewport: { width: 1280, height: 900 } });

  let fullName = '';
  let decisionTitle = '';
  const surfaces: Record<string, string> = {};
  // Whether the minimum-days test changed them to CHANGED_DAYS and they are not yet put back to STAGED_DAYS.
  let minimumChanged = false;

  test.beforeAll(async () => {
    const [name] = await session(['Write !,"RES ",##class(OcuDocket.Core.Config).FullName("sam")']);
    if (!name) throw new Error('the full name of sam could not be read');
    fullName = name;
  });

  // A file that stops after the change leaves the stack at CHANGED_DAYS: put the minimum days back, but only when they still read it.
  test.afterAll(async () => {
    if (!minimumChanged || !address || !user || !password) return;
    const context = await request.newContext();
    try {
      if ((await minimumDays(context)) === CHANGED_DAYS) await changeMinimumDaysThroughApi(context, CHANGED_DAYS, STAGED_DAYS);
    } finally {
      await context.dispose();
    }
  });

  test('the empty log shows the title, the time zone line and the empty sentence in its one container', async ({ page }) => {
    const problems: string[] = [];
    expect((await read<{ data: Entry[] }>(page, 'ocudocket/api/v1/log')).data, 'the stack starts with an empty log').toEqual([]);
    await open(page, '#/log', problems);
    await expect(page.locator('ocu-decision-log h1')).toHaveText('Decision log');
    await expect(page.locator('ocu-decision-log .zone')).toHaveText(/^Times are in your time zone \([^)]+\)\.$/);
    await expect(page.locator('ocu-decision-log .box ocu-empty-state')).toHaveText('Nothing is on record yet. Each decision you approve and each job you confirm is listed here with its date and time.');
    await expect(page.locator('ocu-log-entry')).toHaveCount(0);
    expect(problems).toEqual([]);
  });

  test('DW-419: the progress line is on screen on every frame from the press of Approve to the answer, and the answer comes within 65 s', async ({ page }) => {
    const problems: string[] = [];
    decisionTitle = (await read<{ data: { title: string } }>(page, `ocudocket/api/v1/decisions/${DECISION}`)).data.title;
    await open(page, `#/decisions/${DECISION}`, problems);
    await expect(page.locator('ocu-decision-detail')).toBeVisible();
    const block = page.locator('ocu-option-block').filter({ has: page.locator('input[type="radio"][value="half"]') });
    await block.locator('.name').click();
    const approve = block.locator('ocu-button-primary button');
    await expect(approve).toBeVisible();
    // A recorder in the page: the click of Approve and, on every animation frame after it, whether the option block shows a progress line.
    await page.evaluate(() => {
      const state = { clicked: -1, frames: [] as Array<{ at: number; shown: boolean }>, over: false };
      (window as unknown as { ocuFrames: typeof state }).ocuFrames = state;
      document.addEventListener(
        'click',
        (event) => {
          if (state.clicked < 0 && (event.target as Element | null)?.closest('ocu-option-block ocu-button-primary button')) state.clicked = performance.now();
        },
        true,
      );
      const tick = (): void => {
        const at = performance.now();
        if (state.clicked >= 0 && !state.over) {
          const line = document.querySelector('ocu-option-block ocu-progress-line');
          const box = line?.getBoundingClientRect();
          const shown = line !== null && line !== undefined && box !== undefined && box.width > 0 && box.height > 0 && getComputedStyle(line).visibility === 'visible';
          state.frames.push({ at, shown });
        }
        if (document.querySelector('ocu-approve-notice ocu-result-notice')) state.over = true;
        requestAnimationFrame(tick);
      };
      requestAnimationFrame(tick);
    });
    const answered = page.waitForResponse((response) => response.url().endsWith(`/v1/decisions/${DECISION}/approve`) && response.request().method() === 'POST', { timeout: PRESS_LIMIT_MS });
    await approve.click();
    const response = await answered;
    expect(response.status()).toBe(200);
    expect(((await response.json()) as { data: { outcome: string } }).data.outcome).toBe('applied');
    await expect(page.locator('ocu-approve-notice ocu-result-notice')).toBeVisible();
    const seen = await page.evaluate(() => {
      const state = (window as unknown as { ocuFrames: { clicked: number; frames: Array<{ at: number; shown: boolean }> } }).ocuFrames;
      const call = performance.getEntriesByType('resource').filter((entry) => entry.name.endsWith('/approve')) as PerformanceResourceTiming[];
      return { clicked: state.clicked, frames: state.frames, answeredAt: call.length > 0 ? call[call.length - 1].responseEnd : -1 };
    });
    expect(seen.clicked, 'the recorder saw the click').toBeGreaterThanOrEqual(0);
    expect(seen.answeredAt, 'the page timed the answer').toBeGreaterThan(seen.clicked);
    const pressMs = Math.round(seen.answeredAt - seen.clicked);
    const during = seen.frames.filter((frame) => frame.at <= seen.answeredAt);
    const firstShown = during.findIndex((frame) => frame.shown);
    console.log(`approve_press_ms=${pressMs}`);
    console.log(`approve_frames=${during.length - Math.max(firstShown, 0)}`);
    expect(pressMs, 'the press answered within the 65 s limit').toBeLessThan(PRESS_LIMIT_MS);
    expect(firstShown, 'the line was on screen within two frames of the press').toBeGreaterThanOrEqual(0);
    expect(firstShown, 'the line was on screen within two frames of the press').toBeLessThanOrEqual(1);
    const gaps = during.slice(firstShown).filter((frame) => !frame.shown);
    expect(gaps, 'frames from the press to the answer with no progress line').toEqual([]);
    expect(during.length - firstShown, 'frames recorded from the press to the answer').toBeGreaterThan(10);
    await test.step('the notice\'s "See it in the decision log" opens the log with that entry first', async () => {
      await page.locator('ocu-approve-notice a', { hasText: 'See it in the decision log' }).click();
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
      const entries = (await read<{ data: Entry[] }>(page, 'ocudocket/api/v1/log')).data;
      expect(entries).toHaveLength(1);
      expect(entries[0].decision).toBe(DECISION);
      await expect(page.locator('ocu-log-entry')).toHaveCount(1);
      await expect(page.locator('ocu-log-entry').first().locator('.head .title')).toHaveText(decisionTitle);
    });
    expect(problems).toEqual([]);
  });

  test('Confirm of the test job on the strip is applied', async ({ page }) => {
    const problems: string[] = [];
    await open(page, '#/', problems);
    const row = page.locator('ocu-job-row').filter({ has: page.locator(`ocu-figure-link button[aria-controls="job-rows-${JOB}"]`) });
    await expect(row).toHaveCount(1);
    const notice = row.locator('ocu-confirm-notice ocu-result-notice');
    const step = page.locator('ocu-large-amount-step dialog');
    const answered = page.waitForResponse((response) => response.url().endsWith(`/v1/strip/${JOB}/confirm`) && response.request().method() === 'POST', { timeout: 120_000 });
    await row.locator('ocu-button-secondary.side button').click();
    await expect(notice.or(step)).toBeVisible({ timeout: 90_000 });
    if (await step.isVisible()) await step.locator('ocu-button-primary button').click();
    const response = await answered;
    expect(response.status()).toBe(200);
    expect(((await response.json()) as { data: { outcome: string } }).data.outcome, 'the Confirm is applied').toBe('applied');
    await expect(notice).toBeVisible({ timeout: 90_000 });
    expect(problems).toEqual([]);
  });

  test('the minimum-days change made on the Settings screen is the newest log entry, with no link to a decision', async ({ page }) => {
    const problems: string[] = [];
    const found = await minimumDays(page.request);
    expect(found, `the minimum days read ${found}, not ${STAGED_DAYS}, before the change`).toBe(STAGED_DAYS);
    minimumChanged = true;
    await open(page, '#/settings', problems);
    const rows = page.locator('ocu-settings-panel .box > .row');
    await rows.first().waitFor();
    await expect(rows.first().locator('.value')).toHaveText(`${STAGED_DAYS} days`);
    await page.locator('ocu-settings-panel .segment').filter({ hasText: new RegExp(`^\\s*${CHANGED_DAYS} days`) }).click();
    const button = page.locator('ocu-settings-panel ocu-button-primary button');
    await expect(button).toHaveText(`Change to ${CHANGED_DAYS} days`);
    await expect(button).toBeEnabled();
    const put = page.waitForResponse((response) => new URL(response.url()).pathname.endsWith('/v1/settings/minimum-days') && response.request().method() === 'PUT', { timeout: PRESS_LIMIT_MS });
    await button.click();
    const answer = await put;
    expect(answer.status()).toBe(200);
    expect(answer.request().postDataJSON()).toEqual({ oldValue: STAGED_DAYS, newValue: CHANGED_DAYS });
    expect(((await answer.json()) as { data: { outcome: string } }).data.outcome, 'the change is applied').toBe('applied');
    await expect(rows.first().locator('.value')).toHaveText(`${CHANGED_DAYS} days`);
    const entries = (await read<{ data: Entry[] }>(page, 'ocudocket/api/v1/log')).data;
    expect(entries[0].title).toBe('Minimum days');
    expect(entries[0].choice).toBe(`Change to ${CHANGED_DAYS} days`);
    expect(entries[0].result).toBe('done');
    expect(entries[0].decision).toBeNull();
    expect(entries[0].byLine).toBe(`By ${fullName}. Channel: Sam's screen.`);
    await page.evaluate(() => {
      window.location.hash = '#/log';
    });
    await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
    const first = page.locator('ocu-log-entry').first();
    await expect(first.locator('.head .title')).toHaveText('Minimum days');
    await expect(first.locator('.choice')).toHaveText(`Change to ${CHANGED_DAYS} days`);
    await expect(first.locator('a')).toHaveCount(0);
    expect(problems).toEqual([]);
  });

  for (const scheme of ['light', 'dark'] as const) {
    test(`the log shows the Confirm and then the Approve text for text as the API serves them, in ${scheme} mode`, async ({ page }) => {
      const problems: string[] = [];
      await page.emulateMedia({ colorScheme: scheme });
      const entries = (await read<{ data: Entry[] }>(page, 'ocudocket/api/v1/log')).data;
      expect(entries).toHaveLength(3);
      expect(decisionTitle, 'the Approve test read the decision title').not.toBe('');
      expect(entries[0].title, 'the minimum-days change is newest').toBe('Minimum days');
      expect(entries[0].decision).toBeNull();
      expect(entries[1].title, 'the Confirm follows it').not.toBe(decisionTitle);
      expect(entries[1].decision).toBeNull();
      expect(entries[2].decision).toBe(DECISION);
      await open(page, '#/log', problems);
      await expect(page.locator('ocu-log-entry')).toHaveCount(3);
      const rows = page.locator('ocu-log-entry');
      let lastTop = -1;
      for (const [at, entry] of entries.entries()) {
        const row = rows.nth(at);
        await expect(row.locator('.when .at')).toHaveText(dateTime(entry.at));
        await expect(row.locator('.when .as-of')).toHaveText(`Data as of ${entry.asOfText}`);
        await expect(row.locator('.head ocu-status-pill')).toHaveText('Done');
        await expect(row.locator('.head ocu-status-pill')).toHaveAttribute('data-tone', 'success');
        await expect(row.locator('.head .title')).toHaveText(entry.title);
        await expect(row.locator('.choice')).toHaveText(entry.choice);
        await expect(row.locator('.effect')).toHaveText(entry.effect);
        await expect(row.locator('.by')).toHaveText(entry.byLine);
        expect(entry.byLine).toBe(`By ${fullName}. Channel: Sam's screen.`);
        await expect(row.locator('.pack-list[data-slot="pack-list"]')).toHaveCount(1);
        // Where the parts stand: column one (the time and the data as-of) to the left of column two on the same line, the option, the
        // effect and the by-line one under another, the effect and the by-line muted, and the entries one under another in served order.
        const look = await row.evaluate((node) => {
          const at = (selector: string): DOMRect => (node.querySelector(selector) as HTMLElement).getBoundingClientRect();
          const ink = (selector: string): string => getComputedStyle(node.querySelector(selector) as HTMLElement).color;
          return { when: at('.when'), what: at('.what'), choice: at('.choice'), effect: at('.effect'), by: at('.by'), top: node.getBoundingClientRect().top, ink: { choice: ink('.choice'), effect: ink('.effect'), by: ink('.by'), asOf: ink('.as-of') } };
        });
        expect(look.when.right, 'column one is left of column two').toBeLessThanOrEqual(look.what.left + 1);
        expect(Math.abs(look.when.top - look.what.top), 'the two columns start on one line').toBeLessThan(2);
        expect(look.choice.bottom, 'the option is above the effect').toBeLessThanOrEqual(look.effect.top + 1);
        expect(look.effect.bottom, 'the effect is above the by-line').toBeLessThanOrEqual(look.by.top + 1);
        expect(look.ink.effect, 'the effect is muted').not.toBe(look.ink.choice);
        expect(look.ink.by, 'the by-line is muted').toBe(look.ink.effect);
        expect(look.ink.asOf, 'the data as-of line is muted').toBe(look.ink.effect);
        // The entry that names its decision shows the issue line with the id GET /v1/log serves, right after the by-line; no other entry does.
        const issueLine = row.locator('.what > .issue');
        if (entry.decision === null) {
          expect(entry.issueUid, 'an entry with no decision is served no issue').toBeNull();
          await expect(issueLine).toHaveCount(0);
        } else {
          expect(typeof entry.issueUid === 'string' && entry.issueUid !== '', 'the decision entry is served its issue').toBe(true);
          await expect(issueLine).toHaveCount(1);
          await expect(issueLine).toHaveText(strings['log.entry.issue'].replace('{issue}', entry.issueUid as string));
          expect(await issueLine.evaluate((node) => node.previousElementSibling?.classList.contains('by') ?? false), 'the line stands right after the by-line').toBe(true);
        }
        if (at > 0) expect(look.top, 'entries stand in served order, one under another').toBeGreaterThan(lastTop);
        lastTop = look.top;
        const links = row.locator('a');
        if (entry.decision === null) await expect(links).toHaveCount(0);
        else {
          await expect(links).toHaveText('See the decision');
          await expect(links).toHaveAttribute('href', `#/log/decisions/${encodeURIComponent(entry.decision)}`);
        }
      }
      // Where narrow (under 40rem), an entry falls to one column: column two stands under column one.
      await page.setViewportSize({ width: 600, height: 900 });
      const narrow = await rows.first().evaluate((node) => ({ when: (node.querySelector('.when') as HTMLElement).getBoundingClientRect().bottom, what: (node.querySelector('.what') as HTMLElement).getBoundingClientRect().top }));
      expect(narrow.what, 'where narrow, column two stands under column one').toBeGreaterThanOrEqual(narrow.when - 1);
      await page.setViewportSize({ width: 1280, height: 900 });
      const look = await page.locator('ocu-decision-log .box').evaluate((box) => ({ surface: getComputedStyle(box).backgroundColor, dark: matchMedia('(prefers-color-scheme: dark)').matches }));
      expect(look.dark).toBe(scheme === 'dark');
      surfaces[scheme] = look.surface;
      if (scheme === 'dark') {
        expect(surfaces['light'], 'the light test read the light container').toBeDefined();
        expect(surfaces['dark'], 'the dark container is not the light one').not.toBe(surfaces['light']);
      }
      expect(problems).toEqual([]);
    });
  }

  // Story 30.19, the Planner's ruling B (DW-837), and Story 30.22 (DW-839): a log entry that names its decision shows each of its figures
  // as an option's Effect line does, and says it the same way to a screen reader. A job entry and a minimum-days change name no decision:
  // /v1/log serves them figures all the same, and the log shows them no figure line, their effect sentence carrying the same figures. The
  // jsdom specs apply no component stylesheet, so the muted ink, the hidden twin (spoken.css) and the line's place under the effect are
  // read here, on the production build. The staged test decisions serve no figure (the Approve of zz-t02 only says what it did), so the
  // answer of /v1/log is routed: the page gets the real answer, except that the Approve entry carries the figures of the newest job
  // entry, the Settings change. The other entries, the Confirm and the Settings change among them, reach the page as the real answer served them, and each is checked to show no figure line.
  for (const scheme of ['light', 'dark'] as const) {
    test(`a decision entry shows its figure line "name: before \u2192 after" under the effect, with its screen-reader twin, and a job entry and a minimum-days change, though served figures, show none, in ${scheme} mode`, async ({ page }) => {
      const problems: string[] = [];
      await page.emulateMedia({ colorScheme: scheme });
      const served = (await read<{ data: Entry[] }>(page, 'ocudocket/api/v1/log')).data;
      const jobs = served.filter((entry) => entry.decision === null && entry.figures.length > 0);
      expect(jobs.length, 'the Confirm and the Settings change are served figures and name no decision').toBeGreaterThanOrEqual(2);
      expect(served.find((entry) => entry.decision === DECISION)?.figures, 'the Approve of the test decision serves none').toEqual([]);
      const given = jobs[0].figures;
      const entries = served.map((entry) => (entry.decision === DECISION ? { ...entry, figures: given } : entry));
      await page.route(/\/ocudocket\/api\/v1\/log$/, async (route) => {
        const response = await route.fetch();
        const headers = { ...response.headers() };
        delete headers['content-length'];
        await route.fulfill({ status: response.status(), headers, json: { ...((await response.json()) as object), data: entries } });
      });
      await open(page, '#/log', problems);
      await expect(page.locator('ocu-log-entry')).toHaveCount(entries.length);
      for (const [at, entry] of entries.entries()) {
        const row = page.locator('ocu-log-entry').nth(at);
        // One figure line for each served figure of an entry that names its decision, in served order, as it is written and as it is spoken; none for any other.
        const lines = typeof entry.decision === 'string' ? entry.figures : [];
        await expect(row.locator('.figures .figure .shown')).toHaveText(lines.map((line) => `${line.name}: ${line.before.text} \u2192 ${line.after.text}`));
        await expect(row.locator('.figures .figure .spoken')).toHaveText(lines.map((line) => `${line.name}: from ${line.before.text} to ${line.after.text}`));
        await expect(row.locator('.figures')).toHaveCount(lines.length > 0 ? 1 : 0);
      }
      for (const job of jobs) await expect(page.locator('ocu-log-entry').nth(entries.findIndex((entry) => entry.id === job.id)).locator('.figures'), `${job.title} shows no figure line`).toHaveCount(0);
      const row = page.locator('ocu-log-entry').nth(entries.findIndex((entry) => entry.decision === DECISION));
      const look = await row.evaluate((node) => {
        const box = (selector: string): DOMRect => (node.querySelector(selector) as HTMLElement).getBoundingClientRect();
        const ink = (selector: string): string => getComputedStyle(node.querySelector(selector) as HTMLElement).color;
        return { effect: box('.effect'), figures: box('.figures'), shown: box('.figures .shown'), spoken: box('.figures .spoken'), by: box('.by'), ink: { choice: ink('.choice'), effect: ink('.effect'), figures: ink('.figures'), by: ink('.by') } };
      });
      expect(look.effect.bottom, 'the effect is above the figure lines').toBeLessThanOrEqual(look.figures.top + 1);
      expect(look.figures.bottom, 'the figure lines are above the by-line').toBeLessThanOrEqual(look.by.top + 1);
      expect(look.shown.width, 'the shown line is on screen').toBeGreaterThan(8);
      expect(look.spoken.width, 'the screen-reader twin is out of sight').toBeLessThanOrEqual(2);
      expect(look.ink.figures, 'the figure lines are muted as the effect is').toBe(look.ink.effect);
      expect(look.ink.figures, 'the figure lines are not the ink of the option').not.toBe(look.ink.choice);
      expect(look.ink.by).toBe(look.ink.effect);
      expect(problems).toEqual([]);
    });
  }

  test('the minimum days are put back to 14 through the API', async ({ page }) => {
    if ((await minimumDays(page.request)) === CHANGED_DAYS) await changeMinimumDaysThroughApi(page.request, CHANGED_DAYS, STAGED_DAYS);
    minimumChanged = false;
    expect(await minimumDays(page.request), `the minimum days read ${STAGED_DAYS} again`).toBe(STAGED_DAYS);
  });

  for (const guide of ['on', 'off'] as const) {
    test(`"Decision log" is the first link under "Other views" with the guide ${guide}`, async ({ page }) => {
      const problems: string[] = [];
      await open(page, '#/', problems);
      const toggle = page.locator('ocu-app-header ocu-guide-switch button');
      await expect(toggle).toHaveAttribute('aria-checked', 'true');
      await waysShown(page);
      if (guide === 'off') {
        await toggle.click();
        await expect(toggle).toHaveAttribute('aria-checked', 'false');
        await expect(page.locator('ocu-task-ways')).toHaveCount(0);
      }
      const links = page.locator('ocu-view-entries a.way');
      await expect(links.first()).toHaveText('Decision log');
      await expect(links.first()).toHaveAttribute('href', '#/log');
      await links.first().click();
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
      await expect(page.locator('ocu-decision-log h1')).toHaveText('Decision log');
      expect(problems).toEqual([]);
    });
  }

  test('with step 2a off there is no "Decision log" entry and #/log shows no log view, and the step list is put back', async ({ page }) => {
    const problems: string[] = [];
    const before = await readSteps();
    try {
      await writeSteps('0 1');
      await open(page, '#/', problems);
      await expect(page.locator('ocu-home')).toBeVisible();
      await expect(page.locator('ocu-view-entries a.way').first()).toBeVisible();
      await expect(page.locator('ocu-view-entries a.way', { hasText: 'Decision log' })).toHaveCount(0);
      await page.evaluate(() => {
        window.location.hash = '#/log';
      });
      // The router answers an address that matches no route by going home: wait for that before reading what shows.
      await expect.poll(() => page.evaluate(() => location.hash), { message: 'the address falls back to home' }).toMatch(/^(#\/?)?$/);
      await expect(page.locator('ocu-home')).toBeVisible();
      await expect(page.locator('ocu-decision-log')).toHaveCount(0);
    } finally {
      await restoreSteps(before);
    }
    expect(await readSteps()).toEqual(before);
    const again = await page.context().newPage();
    await open(again, '#/log', problems);
    await expect(again.locator('ocu-decision-log h1')).toHaveText('Decision log');
    expect(problems).toEqual([]);
  });

  /** The elements a printed page leaves off, by selector. `needed` ones must be on this home view, so that the check is not empty; the others are put on the page by the test. */
  const LEFT_OFF: Array<{ selector: string; needed: boolean }> = [
    { selector: 'a.skip', needed: true },
    { selector: 'ocu-app-header .group.end', needed: true },
    { selector: 'ocu-app-header a.home', needed: true },
    { selector: 'ocu-banner', needed: false },
    { selector: 'section.guide', needed: true },
    { selector: 'div.column.notice', needed: false },
    { selector: 'ocu-todo-strip', needed: true },
    { selector: 'ocu-kpi-grid', needed: true },
    { selector: 'ocu-task-ways', needed: true },
    { selector: 'ocu-view-entries', needed: true },
    { selector: 'ocu-home p.narrow', needed: true },
    { selector: 'ocu-approve-notice', needed: false },
    { selector: 'ocu-decision-row ocu-icon.chevron', needed: true },
  ];

  for (const scheme of ['light', 'dark'] as const) {
    test(`the home view prints only the decision count and the decision list, black on white, in ${scheme} mode`, async ({ page }) => {
      const problems: string[] = [];
      await open(page, '#/', problems);
      await expect(page.locator('ocu-decision-row').first()).toBeVisible();
      await waysShown(page);
      const listed = (await read<{ asOfText: string; dataset: string; data: { groups: Array<{ decisions: Listed[] }> } }>(page, 'ocudocket/api/v1/decisions'));
      const rows = listed.data.groups.flatMap((group) => group.decisions);
      expect(rows.length, 'the list holds the staged decisions that are still open').toBeGreaterThanOrEqual(3);
      await page.emulateMedia({ media: 'print', colorScheme: scheme });
      const computed = (selector: string, style: string): Promise<string[]> => page.locator(selector).evaluateAll((nodes, name) => nodes.map((node) => getComputedStyle(node).getPropertyValue(name)), style);
      // A banner and a notice are on the page only after a failure or an Approve: put one of each there, so that the check cannot pass on an empty match.
      await page.evaluate(() => {
        for (const html of ['<ocu-banner>banner</ocu-banner>', '<div class="column notice">notice</div>', '<ocu-approve-notice>approved</ocu-approve-notice>']) document.body.insertAdjacentHTML('beforeend', html);
      });

      await test.step('the controls, notices and other home slots are left off', async () => {
        for (const { selector, needed } of LEFT_OFF) {
          const shown = await computed(selector, 'display');
          expect(shown.length, `${selector} is on the page${needed ? ' (the home view)' : ' (put there by the test)'}`).toBeGreaterThan(0);
          expect(shown.every((display) => display === 'none'), `${selector} is display none in print: ${shown.join(',')}`).toBe(true);
        }
        await expect(page.locator('ocu-decision-count h1')).toBeVisible();
        await expect(page.locator('ocu-decision-list .list')).toBeVisible();
        await expect(page.locator('ocu-app-header .readout .dataset')).toHaveText(listed.dataset);
        expect(await computed('ocu-app-header .readout', 'position')).toEqual(['fixed']);
        // The repeated readout must not cover the first row of a page: the list area keeps its top clear of it, on every page.
        const clearance = await page.evaluate(() => {
          const main = document.querySelector('main') as HTMLElement;
          const readout = document.querySelector('ocu-app-header .readout') as HTMLElement;
          return { padding: parseFloat(getComputedStyle(main).paddingTop), readout: readout.getBoundingClientRect().height, clone: getComputedStyle(main).getPropertyValue('box-decoration-break') };
        });
        expect(clearance.padding, `main's top padding clears the readout (${clearance.readout}px)`).toBeGreaterThanOrEqual(clearance.readout);
        expect(clearance.clone).toBe('clone');
      });

      await test.step('money is right-aligned, a row is not split, and it is black on white', async () => {
        const money = await computed('ocu-decision-row .money', 'text-align');
        expect(money.length).toBe(rows.length);
        expect(money.every((align) => align === 'right')).toBe(true);
        expect((await computed('ocu-decision-row', 'break-inside')).every((value) => value === 'avoid')).toBe(true);
        expect((await computed('ocu-deadline-group .heading', 'break-inside')).every((value) => value === 'avoid')).toBe(true);
        expect(await computed('body', 'background-color')).toEqual(['rgb(255, 255, 255)']);
        for (const selector of ['ocu-decision-count h1', 'ocu-decision-row .title', 'ocu-decision-row .money', 'ocu-deadline-group .name', 'ocu-app-header .readout .label', 'ocu-app-header .readout .dataset']) {
          const colors = await computed(selector, 'color');
          expect(colors.length, selector).toBeGreaterThan(0);
          expect(colors.every((color) => color === 'rgb(0, 0, 0)'), `${selector} is black: ${colors.join(',')}`).toBe(true);
        }
        expect((await computed('ocu-decision-list .list', 'border-top-color'))[0]).toBe('rgb(0, 0, 0)');
        expect((await computed('ocu-decision-list .list', 'background-color'))[0]).toBe('rgba(0, 0, 0, 0)');
      });

      await test.step('every page of the PDF has the as-of text, the dataset and its page number, and every decision title is there', async () => {
        const pages = pdfPages(await page.pdf({ width: '8.5in', height: '5in' }));
        expect(pages.length, 'a page size that forces two or more pages').toBeGreaterThanOrEqual(2);
        const titles = Array.from(new Set(rows.map((row) => row.title)));
        const count = (text: string, part: string): number => text.split(squash(part)).length - 1;
        let counted = 0;
        for (const [at, text] of pages.entries()) {
          const flat = squash(text);
          expect(flat, `page ${at + 1} has the as-of text`).toContain(squash(listed.asOfText));
          expect(flat, `page ${at + 1} has the dataset`).toContain(squash(listed.dataset));
          expect(text.split('\n'), `page ${at + 1} has its page number`).toContain(String(at + 1));
          const here = titles.reduce((sum, title) => sum + count(flat, title), 0);
          expect(here, `page ${at + 1} holds each row's title and its recommended option together`).toBe(count(flat, 'Recommended option'));
          counted += here;
        }
        expect(counted, 'every served row is on exactly one page').toBe(rows.length);
        const all = squash(pages.join('\n'));
        for (const title of titles) expect(all, `the title "${title}"`).toContain(squash(title));
        const served = JSON.stringify(rows);
        for (const left of ['Sign out', 'Other views', 'To do and watch', 'Approve']) {
          if (served.includes(left)) continue;
          expect(all, `"${left}" is not printed`).not.toContain(squash(left));
        }
        expect(words(pages[0])).toContain('decision');
      });
      expect(problems).toEqual([]);
    });
  }

  for (const [scheme, own] of [
    ['light', OWN_LIGHT],
    ['dark', OWN_DARK],
  ] as const) {
    test(`the settled decision opens read-only from its log entry as the API serves it, and the way back returns the log where it was left, in ${scheme} mode`, async ({ page }) => {
      const problems: string[] = [];
      await page.emulateMedia({ colorScheme: scheme });
      expect((await read<{ data: Copy }>(page, `ocudocket/api/v1/decisions/${own}`)).data.state, 'the decision of this test is open before it is approved').toBe('open');

      // The decision is settled on the screen, with its answer dropped on the way back: the server applies the Approve, the page gets no
      // answer, and the press stays carried by the shell with its failure notice.
      let applied: { status: number; outcome: string } | null = null;
      const approveCall = `**/ocudocket/api/v1/decisions/${own}/approve`;
      await page.route(approveCall, async (route) => {
        const response = await route.fetch({ timeout: PRESS_LIMIT_MS });
        applied = { status: response.status(), outcome: ((await response.json()) as { data: { outcome: string } }).data.outcome };
        await route.abort();
      });
      await open(page, `#/decisions/${own}`, problems);
      await expect(page.locator('ocu-decision-detail')).toBeVisible();
      const chosenBlock = page.locator('ocu-option-block').filter({ has: page.locator(`input[type="radio"][value="${KEEP}"]`) });
      await chosenBlock.locator('.name').click();
      await chosenBlock.locator('ocu-button-primary button').click();
      const notice = page.locator('ocu-option-block ocu-failure-notice');
      await expect(notice).toHaveCount(1, { timeout: PRESS_LIMIT_MS + 30_000 });
      expect(applied, 'the server answered the Approve before the answer was dropped').toEqual({ status: 200, outcome: 'applied' });
      await expect(notice.locator('a')).toHaveText('Open the decision log');
      await expect(notice.locator('button')).toHaveText('Try again');
      await page.unroute(approveCall);

      const copy = (await read<{ data: Copy }>(page, `ocudocket/api/v1/decisions/${own}`)).data;
      expect(copy.state, 'the decision is served from its log entry').toBe('settled');
      const entries = (await read<{ data: Entry[] }>(page, 'ocudocket/api/v1/log')).data;
      const entry = entries.find((candidate) => candidate.decision === own);
      expect(entry, 'the log holds the decision\'s entry').toBeDefined();
      expect(copy.logEntry).toBe(entry?.id);
      expect(copy.approvedAt).toBe(entry?.at);
      const listed = (await read<{ data: { groups: Array<{ decisions: Listed[] }> } }>(page, 'ocudocket/api/v1/decisions')).data.groups.flatMap((group) => group.decisions);
      expect(listed.map((row) => row.uid), 'the list has moved on: the decision is no row of it').not.toContain(own);
      const chosen = copy.options.find((option) => option.id === copy.chosenOption);
      expect(chosen, 'the copy names the option chosen').toBeDefined();
      const address = `#/log/decisions/${encodeURIComponent(own)}`;

      // The notice's link is in the app, so the press stays carried to the log and to the read-only view. A viewport where the log
      // scrolls: the log is read down to the entry of the decision.
      await notice.locator('a').click();
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
      await page.setViewportSize({ width: 600, height: 200 });
      await expect(page.locator('ocu-log-entry')).toHaveCount(entries.length);
      expect(await page.evaluate(() => matchMedia('(prefers-color-scheme: dark)').matches), `the page is in ${scheme} mode`).toBe(scheme === 'dark');
      // The shell puts the log at the top one frame after the entries are drawn; the reader scrolls after that.
      await page.evaluate(() => new Promise<void>((done) => requestAnimationFrame(() => requestAnimationFrame(() => done()))));
      const link = page.locator(`ocu-log-entry a[href="${address}"]`);
      await expect(link).toHaveCount(1);
      await expect(link).toHaveText('See the decision');
      await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight));
      await link.scrollIntoViewIfNeeded();
      const y = await page.evaluate(() => window.scrollY);
      expect(y, 'the log is scrolled before the decision is opened').toBeGreaterThan(0);
      // The link is followed from the page: a pointer click may first scroll the link clear of the header, and the log is then left
      // somewhere other than where y was read.
      const follow = (): Promise<void> => link.evaluate((node) => (node as HTMLElement).click());
      const backAt = async (): Promise<void> => {
        await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
        await expect(page.locator('ocu-log-entry')).toHaveCount(entries.length);
        await expect.poll(async () => Math.abs((await page.evaluate(() => window.scrollY)) - y) <= 1, { message: `the log is back at ${y}` }).toBe(true);
        await expect(page.locator('ocu-decision-log h1')).toBeFocused();
      };

      await follow();
      await expect.poll(() => page.evaluate(() => location.hash)).toBe(address);
      const view = page.locator('ocu-decision-view');
      await expect(view.locator('ocu-decision-detail')).toBeVisible();
      await expect.poll(() => page.evaluate(() => window.scrollY), { message: 'the view opens at the top' }).toBe(0);
      await expect(view.locator('h1')).toBeFocused();
      await expect(view.locator('ocu-back-link a')).toHaveText('Decision log');
      await expect(view.locator('ocu-back-link a')).toHaveAttribute('href', '#/log');
      await expect(view.locator('h1')).toHaveText(copy.title);
      await expect(view.locator('.approved-line')).toHaveText(`Approved by ${copy.approvedBy}: ${chosen?.name}.`);
      expect(typeof copy.issueUid === 'string' && copy.issueUid !== '', 'the settled copy is served its issue').toBe(true);
      expect(entry?.issueUid, 'the log serves the id its copy holds').toBe(copy.issueUid);
      await expect(view.locator('section.panel > .issue')).toHaveText(strings['decision-detail.issue.settled'].replace('{issue}', copy.issueUid as string));
      await expect(view.locator('ocu-clock-time.approved-at .label')).toHaveText('Approved');
      await expect(view.locator('ocu-clock-time.approved-at .value')).toHaveText(dateTime(copy.approvedAt));
      await expect(view.locator('.top .money')).toHaveText(copy.moneyAtRisk.text);
      await expect(view.locator('.top .deadline')).toHaveText(copy.deadlineText);
      expect(await view.locator('.fact .text > p').allTextContents(), 'every fact as served').toEqual(copy.facts.flatMap((fact) => [fact.figure?.text, fact.sentence].filter((text): text is string => text !== undefined)));
      const factNotes = await view.locator('.fact').evaluateAll((nodes) => nodes.map((node) => Array.from(node.querySelectorAll('ocu-assumption-note p')).map((note) => (note.textContent ?? '').trim())));
      expect(factNotes, 'every fact note as served').toEqual(copy.facts.map((fact) => fact.notes));
      const blocks = await view.locator('ocu-option-block').evaluateAll((nodes) =>
        nodes.map((node) => ({
          name: (node.querySelector('.name') as HTMLElement).textContent?.trim() ?? '',
          chosen: node.classList.contains('chosen'),
          pill: node.querySelector('ocu-status-pill[data-tone="success"]')?.textContent?.trim() ?? '',
          border: getComputedStyle(node.querySelector('.block') as HTMLElement).borderTopColor,
          notes: Array.from(node.querySelectorAll('ocu-assumption-note p')).map((note) => (note.textContent ?? '').trim()),
          reason: node.querySelector('.terms.reason dd')?.textContent?.trim() ?? null,
          effect: Array.from(node.querySelectorAll('.terms .shown')).map((line) => (line.textContent ?? '').replace(/\s+/g, ' ').trim()),
        })),
      );
      expect(blocks.map((block) => block.name).sort(), 'every option by name').toEqual(copy.options.map((option) => option.name).sort());
      for (const option of copy.options) {
        const block = blocks.find((candidate) => candidate.name === option.name);
        expect(block?.effect, `the effect of "${option.name}" as served`).toEqual(option.effect.map((line) => `${line.name}: ${line.before.text} \u2192 ${line.after.text}`));
        expect(block?.notes, `the notes of "${option.name}" as served`).toEqual(option.notes);
        expect(block?.reason, `the reason of "${option.name}" as served`).toBe(option.reason ?? null);
      }
      expect(blocks.filter((block) => block.chosen).map((block) => block.name), 'exactly one block is chosen: the chosen option').toEqual([chosen?.name]);
      expect(blocks.find((block) => block.chosen)?.pill).toBe('Chosen');
      const chosenBorder = blocks.find((block) => block.chosen)?.border;
      expect(blocks.filter((block) => !block.chosen).map((block) => block.border), `the chosen block's border is its own in ${scheme} mode`).not.toContain(chosenBorder);
      await expect(view.locator('ocu-option-block.chosen')).toHaveCount(1);
      await expect(view.locator('input[type="radio"]')).toHaveCount(0);
      await expect(view.locator('ocu-button-primary')).toHaveCount(0);
      await expect(view.locator('.rows-line')).toHaveCount(0);
      await expect(view.locator('ocu-figure-link')).toHaveCount(0);
      // The press this Approve left is still carried by the shell (the decision list's view shows it again at the end), and the
      // read-only view shows nothing of it (DW-499).
      await expect(view.locator('ocu-failure-notice')).toHaveCount(0);
      await expect(view.getByRole('button', { name: 'Try again' })).toHaveCount(0);
      await expect(view.locator('ocu-progress-line')).toHaveCount(0);

      await view.locator('ocu-back-link a').click();
      await backAt();

      await link.scrollIntoViewIfNeeded();
      await follow();
      await expect.poll(() => page.evaluate(() => location.hash)).toBe(address);
      await expect(view.locator('ocu-decision-detail')).toBeVisible();
      await page.goBack();
      await backAt();

      // The press is still carried: the decision list's view of the decision draws it in the chosen block.
      await page.evaluate((to) => {
        window.location.hash = to;
      }, `#/decisions/${encodeURIComponent(own)}`);
      await expect(view.locator('ocu-option-block.chosen ocu-failure-notice')).toHaveCount(1);
      await expect(view.locator('ocu-option-block ocu-failure-notice')).toHaveCount(1);
      // Chromium's one console line for the call whose answer the test dropped, and nothing else.
      const dropped = /^console error: Failed to load resource: net::ERR_FAILED\b/;
      expect(problems.filter((problem) => dropped.test(problem)), 'Chromium\'s one line for the dropped answer').toHaveLength(1);
      expect(problems.filter((problem) => !dropped.test(problem))).toEqual([]);
    });
  }

  test('after a reset, the read-only address reloaded opens the home view with banner 3, and the stack is staged again', async ({ page }) => {
    test.setTimeout(720_000);
    test.skip(resetDir === '' || !existsSync(join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
    const problems: string[] = [];
    const address = `#/log/decisions/${encodeURIComponent(RESET_DECISION)}`;
    const found = await readSteps();
    expect((await read<{ data: { state: string } }>(page, `ocudocket/api/v1/decisions/${RESET_DECISION}`)).data.state, 'the decision of this test is open before it is approved').toBe('open');
    await approveThroughApi(page, RESET_DECISION, KEEP);
    let reset = false;
    let staged = false;
    // The reset restored the install's copy, taken before the stage: the step list the test found is put back and the stack is staged
    // again, as the --log case staged it. It is done before the page signs in again, because a web job that has answered a signed-in
    // call before the stage keeps what it knew and then answers the decision list with internal; the tab's status reads meanwhile
    // carry the tokens the reset ended, and are refused.
    const stageAgain = async (): Promise<void> => {
      const started = Date.now();
      await restoreSteps(found);
      const [answer] = await session([
        'Set sc = ##class(OcuDocket.Test.Tier3.Flow.ApproveFlowTest).Stage(3, 1)',
        'Write !,"RES staged ",$Select(sc: "ok", 1: $System.Status.GetErrorText(sc))',
      ]);
      console.log(`restage_seconds=${Math.round((Date.now() - started) / 1000)}`);
      expect(answer, 'the stack is staged again').toBe('staged ok');
      staged = true;
    };
    try {
      await open(page, address, problems);
      await expect(page.locator('ocu-decision-view .approved-line')).toBeVisible();

      reset = true;
      await new Promise<void>((resolve, reject) => {
        execFile('bash', ['./reset.sh'], { cwd: resetDir, timeout: 300_000, maxBuffer: 64 * 1024 * 1024 }, (error, stdout, stderr) => (error ? reject(new Error(`${error.message}\n${stdout}\n${stderr}`)) : resolve()));
      });
      await stageAgain();
      // The tab's tokens are refused after the reset: the sign-in shows, and the reader signs in again.
      await expect(page.locator('ocu-sign-in ocu-result-notice')).toBeVisible({ timeout: 120_000 });
      await signIn(page);
      expect(await readSteps(), 'the step list is as the test found it').toEqual(found);
      expect((await read<{ data: Entry[] }>(page, 'ocudocket/api/v1/log')).data, 'the log is empty after the reset and the stage').toEqual([]);

      // The view that was open answers the new sign-in itself and goes home; once it has, the address is put back in the history entry
      // without a navigation (the router does not hear it), so that the reload below is the one that opens it. After the reset the
      // uid names an open decision again, which the read-only address does not show.
      await expect.poll(() => page.evaluate(() => location.hash), { timeout: 30_000 }).toMatch(/^#\/?$/);
      await page.evaluate((to) => {
        window.history.replaceState(window.history.state, '', to);
      }, address);
      // The answer of the decision proves that the view ran (and not the route that matches nothing).
      const answered = page.waitForResponse((response) => response.url().endsWith(`/v1/decisions/${RESET_DECISION}`) && response.request().method() === 'GET');
      await page.reload();
      await answered;
      await expect.poll(() => page.evaluate(() => location.hash)).toMatch(/^#\/?$/);
      await expect(page.locator('ocu-banner')).toContainText(BANNER_GONE);
      await expect(page.locator('ocu-decision-view')).toHaveCount(0);
    } finally {
      if (reset) {
        if (!staged) await stageAgain();
        await expect
          .poll(
            async () => {
              const list = await readStatus<{ data: { groups: Array<{ decisions: Listed[] }> } }>(page, 'ocudocket/api/v1/decisions');
              const log = await readStatus<{ data: Entry[] }>(page, 'ocudocket/api/v1/log');
              if (typeof list === 'number' || typeof log === 'number') return { list: typeof list === 'number' ? list : 200, log: typeof log === 'number' ? log : 200 };
              const listed = list.data.groups.flatMap((group) => group.decisions.map((row) => row.uid));
              return { open: STAGED.filter((uid) => listed.includes(uid)), entries: log.data.length };
            },
            { timeout: 120_000, message: 'the four staged decisions are listed open and the log is empty' },
          )
          .toEqual({ open: STAGED, entries: 0 });
      }
    }
    expect(problems.filter((problem) => !/Failed to load resource: (net::ERR_\w+|the server responded with a status of (40[134]|50\d))/.test(problem))).toEqual([]);
  });
});
