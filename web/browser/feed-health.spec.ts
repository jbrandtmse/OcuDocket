import { Page, expect, test } from '@playwright/test';

import { formatInstant } from '../src/app/shell/clock-time';
import { runCi } from '../tools/common.mjs';
import { address, failedReads, password, root, session, signIn, stackName, user, waitForFailedReads } from './stack';
import { apartFromRefusals, watchProblems } from './watch';

// The health view on an instance whose outbound network is cut (ci/install-tier.sh --offline: steps 1 and health-view on, the weather
// source at an address that never resolves, one minute between reads, and ci/stack.sh cut): UJ-2's failure path. It runs only when
// OCD_SCREEN_STACK names that stack, the stack OCD_SCREEN_URL points at. It waits for two failed attempts, signs in, and records the
// text of "To do and watch" (when the build has it) and of the humidity tile; it waits for one more failed attempt and for the home
// view's refetch that follows, and asserts both texts are unchanged and no failure notice shows. It then opens "Data feed health" from
// "Other views" and asserts that the view shows the catalog's labels and name, since when it counts, the attempts (at least 2), the
// errors (equal to the attempts, because every attempt fails here) and exactly the types of the failed outcomes the stack's feed events
// hold, each by its catalog name, text for text with the page's own GET /v1/feeds answer; that one more attempt updates the attempts in
// place (the same row, no new document load, no progress line); that values are at least 18 px and labels at least 16 px in light and
// dark with nothing wider than the window; and that no console error shows, no response of status 400 or more comes after the sign-in
// and no request goes to another origin (a 401 for an expired token, which the shell refreshes and repeats, is none of these). It writes nothing. It reads the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are
// never printed. The catalogs' texts come from the catalog classes (ci/catalogs.py dump), because the install tier runs this file in a
// checkout where the generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

/** The failed outcomes in the order the API serves them (OcuDocket.Flow.Feed's Outcomes without good). */
const FAILED_ORDER = ['no-answer', 'refused-connection', 'unreadable-answer'];

interface Figure {
  text: string;
  value: string;
}

interface FeedHealth {
  name: string;
  countingSince: string;
  attempts: Figure;
  errors: Figure;
  types: Array<{ type: string; name: string; count: Figure }>;
  emptyLine: string | null;
}

/** The distinct outcomes other than good that the stack's feed events hold, in the order the API serves types. */
async function failedOutcomes(): Promise<string[]> {
  const found = await session(['Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT DISTINCT %EXACT(outcome) AS outcome FROM SC_Data.OcuFeedEvent WHERE outcome <> ?", "good")', 'While result.%Next() { Write !,"RES ",result.outcome }']);
  const stored = found.map((outcome) => outcome.toLowerCase());
  return FAILED_ORDER.filter((outcome) => stored.includes(outcome));
}

/** The humidity call as the page's own session reads it. */
async function recordedReading(page: Page): Promise<unknown> {
  return page.evaluate(async () => {
    const stored = JSON.parse(sessionStorage.getItem('ocudocket.session') ?? 'null') as { access?: string } | null;
    const reply = await fetch('/ocudocket/api/v1/humidity', { headers: { Authorization: `Bearer ${stored?.access ?? ''}` } });
    if (!reply.ok) return null;
    return ((await reply.json()) as { data: { recorded: unknown } }).data.recorded;
  });
}

const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();
const isCall = (path: string) => (response: { url: () => string; request: () => { method: () => string } }): boolean => new URL(response.url()).pathname.endsWith(path) && response.request().method() === 'GET';

test.describe('the health view on an instance with no outbound network', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 900_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  test('after two failed attempts To do and watch and the humidity tile are unchanged by one more, and the view shows the attempts, the errors and the stored types as the API answers, updating in place', async ({ page }) => {
    if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');

    // The weather item's read fails on this network (the address never resolves), once a minute.
    await waitForFailedReads(2, 300);

    const problems: string[] = [];
    const requests: string[] = [];
    const failures: string[] = [];
    const answers: FeedHealth[] = [];
    let signedIn = false;
    let loads = 0;
    await watchProblems(page, problems, false);
    page.on('load', () => (loads += 1));
    page.on('request', (request) => requests.push(request.url()));
    page.on('response', (response) => {
      // A 401 is the platform refusing an expired access token; the shell refreshes once and repeats the call (AD-16), so it is no failure.
      if (signedIn && response.status() >= 400 && response.status() !== 401) failures.push(`${response.status()} ${response.url()}`);
      if (isCall('/v1/feeds')(response) && response.status() === 200) {
        void response.json().then((body: { data: FeedHealth }) => answers.push(body.data), () => undefined);
      }
    });

    await page.goto(`${address}#/`);
    await signIn(page);
    signedIn = true;

    // The recorded reading shows once a recompute has built the humidity cube; the tile's own read after the reload is what it shows.
    await expect.poll(() => recordedReading(page), { timeout: 120_000, intervals: [3000] }).not.toBeNull();
    await page.reload();
    await page.locator('ocu-humidity-tile .recorded-sample').waitFor({ timeout: 60_000 });
    await page.evaluate(async () => {
      await document.fonts.ready;
    });

    const strip = page.locator('ocu-todo-strip');
    const tile = page.locator('ocu-humidity-tile');
    // The strip is on the home view only where the build has it; its presence is part of what must not change, so the count is read with its text.
    const stripText = async (): Promise<string> => `${await strip.count()}:${(await strip.count()) === 0 ? '' : words(await strip.first().textContent())}`;
    const stripBefore = await stripText();
    const tileBefore = words(await tile.textContent());
    expect(tileBefore, 'the humidity tile shows its reading, its source and its time').toContain(strings['humidity.tile.recorded']);

    // One more failed attempt, and the home view's refetch that follows the state version it moves.
    const failedBefore = await failedReads();
    const refetched = page.waitForResponse((response) => isCall('/v1/humidity')(response) && response.status() === 200, { timeout: 240_000 });
    void refetched.catch(() => undefined);
    await waitForFailedReads(failedBefore + 1, 180);
    await refetched;
    await page.evaluate(() => new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done))));
    expect(await stripText(), 'To do and watch is unchanged').toBe(stripBefore);
    expect(words(await tile.textContent()), 'the humidity tile keeps its reading, source and time').toBe(tileBefore);
    await expect(page.locator('ocu-home ocu-failure-notice')).toHaveCount(0);

    // Open the view from "Other views": the last entry.
    const links = page.locator('ocu-view-entries a');
    await expect(links.last()).toContainText(strings['feeds.view.title']);
    const opened = page.waitForResponse((response) => isCall('/v1/feeds')(response) && response.status() === 200, { timeout: 60_000 });
    await links.last().click();
    await opened;
    const row = page.locator('ocu-health-view .row');
    await row.waitFor({ timeout: 60_000 });
    expect(new URL(page.url()).hash).toBe('#/feeds');
    await page.evaluate(async () => {
      await document.fonts.ready;
    });

    const shown = async (): Promise<string[][]> =>
      page.locator('ocu-health-view .reading').evaluateAll((nodes) => nodes.map((node) => Array.from(node.querySelectorAll('span')).map((span) => (span.textContent ?? '').replace(/\s+/g, ' ').trim())));
    const wanted = (data: FeedHealth): string[][] => [
      [strings['feeds.view.counting-since'], formatInstant(data.countingSince, 'date-time') ?? ''],
      [strings['feeds.view.attempts'], data.attempts.text],
      [strings['feeds.view.errors'], data.errors.text],
      ...data.types.map((type) => [type.name, type.count.text]),
    ];
    /** The view's text equals the latest answer the page read, which the page's own refetches keep moving: the loop settles on the pair. */
    const matchesLatest = async (): Promise<boolean> => {
      const latest = answers.at(-1);
      if (latest === undefined) return false;
      const dom = await shown();
      return JSON.stringify(dom) === JSON.stringify(wanted(latest)) && words(await page.locator('ocu-health-view .name').textContent()) === latest.name;
    };
    await expect.poll(matchesLatest, { timeout: 30_000, intervals: [250] }).toBe(true);

    const first = answers.at(-1) as FeedHealth;
    expect(first.name).toBe(strings['feeds.weather.name']);
    expect(Number(first.attempts.value)).toBeGreaterThanOrEqual(2);
    expect(first.errors.value, 'every attempt fails here, so the errors equal the attempts').toBe(first.attempts.value);
    expect(first.emptyLine).toBeNull();
    const outcomes = await failedOutcomes();
    expect(outcomes.length, 'the stack holds failed outcomes').toBeGreaterThan(0);
    expect(first.types.map((type) => type.type)).toEqual(outcomes);
    expect(first.types.map((type) => type.name)).toEqual(outcomes.map((outcome) => strings[`feeds.type.${outcome}`]));
    expect(words(await page.locator('ocu-health-view h1').textContent())).toBe(strings['feeds.view.title']);
    await expect(page.locator('ocu-health-view ocu-failure-notice, ocu-health-view ocu-progress-line, ocu-health-view ocu-empty-state')).toHaveCount(0);

    // Light and dark: values from 18 px, labels from 16 px, nothing wider than the window.
    for (const scheme of ['light', 'dark'] as const) {
      await page.emulateMedia({ colorScheme: scheme });
      for (const size of await page.locator('ocu-health-view .value').evaluateAll((nodes) => nodes.map((node) => Number.parseFloat(getComputedStyle(node).fontSize)))) expect(size, `${scheme} values`).toBeGreaterThanOrEqual(18);
      for (const size of await page.locator('ocu-health-view .label').evaluateAll((nodes) => nodes.map((node) => Number.parseFloat(getComputedStyle(node).fontSize)))) expect(size, `${scheme} labels`).toBeGreaterThanOrEqual(16);
      expect(await page.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth), `${scheme}: no horizontal scroll`).toBe(true);
    }

    // One more failed attempt updates the attempts in place: the same row, no new document and no progress line.
    await row.evaluate((element) => element.setAttribute('data-probe', 'kept'));
    const loadsBefore = loads;
    const attemptsBefore = Number(first.attempts.value);
    const failedNow = await failedReads();
    await waitForFailedReads(failedNow + 1, 180);
    await expect.poll(async () => Number(answers.at(-1)?.attempts.value ?? 0), { timeout: 60_000, intervals: [1000] }).toBeGreaterThan(attemptsBefore);
    await expect.poll(matchesLatest, { timeout: 30_000, intervals: [250] }).toBe(true);
    await expect(page.locator('ocu-health-view .row[data-probe="kept"]')).toHaveCount(1);
    expect(loads, 'no new document load').toBe(loadsBefore);
    await expect(page.locator('ocu-health-view ocu-failure-notice, ocu-health-view ocu-progress-line')).toHaveCount(0);

    // Nothing fails: no console error, no response of 400 or more after the sign-in, no other origin.
    await page.waitForLoadState('networkidle');
    const origin = new URL(address).origin;
    expect(requests.filter((url) => !url.startsWith('data:') && !url.startsWith('blob:') && new URL(url).origin !== origin)).toEqual([]);
    expect(failures).toEqual([]);
    expect(apartFromRefusals(problems)).toEqual([]);
  });
});
