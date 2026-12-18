import fs from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { cells } from '../components/stub';
import { GRID_COLUMNS } from '../src/app/kpi/grid-spans';
import { formatInstant } from '../src/app/shell/clock-time';
import { runCi } from '../tools/common.mjs';
import { address, password, root, session, signIn, stackName, user, waitForFailedReads } from './stack';
import { watchProblems } from './watch';

// The humidity tile on an instance whose outbound network is cut (ci/install-tier.sh --offline: step 1 on, the weather source at an
// address that never resolves, one minute between reads, and ci/stack.sh cut). It runs only when OCD_SCREEN_STACK names that stack,
// the stack OCD_SCREEN_URL points at. It records every request of the page, waits up to 120 s for the weather item's failed read (the
// feed event with an outcome other than good), asserts that the install holds as many rows of the source recorded-sample as the
// committed recorded sample (data/weather-sample-readings.json) has, waits
// for GET /v1/humidity to hold the recorded reading (the recompute that follows each failed read builds the humidity cube), signs
// in, and asserts: the humidity tile is the last tile of the KPI grid and
// spans all three columns on a row of its own; it shows the no-reading sentence, the sample's figure and the time it was recorded,
// text for text with the API's answer, with no "now"; the API's recorded figure and time are those of the sample's current row, the
// figure rounded down to a whole percent (89.58 reads 89%, DW-390);
// no failure notice shows anywhere on the home view; no console error, no response of status 400 or more after the sign-in, and no
// request to another origin. It writes nothing. It reads the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD,
// which are never printed. The catalogs' texts come from the catalog classes (ci/catalogs.py dump), because the install tier runs
// this file in a checkout where the generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

interface SampleRow {
  uid: string;
  source: string;
  readingHour: string;
  humidity: number;
  readingType: string;
  dataTime: string;
}

const sample = JSON.parse(fs.readFileSync(path.join(root, 'data', 'weather-sample-readings.json'), 'utf8')) as SampleRow[];
const committedCurrent = sample.find((row) => row.readingType === 'current');

interface Reading {
  humidity: { text: string; value: string };
  at: string;
  dataTime: string;
  source: string;
}

interface Answer {
  live: Reading | null;
  peak: Reading | null;
  recorded: Reading | null;
  stale: boolean;
  warnings: unknown[];
}

/** How many rows of the recorded sample the readings hold. */
async function sampleRows(): Promise<number> {
  const [line] = await session(['Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = ?", "recorded-sample")', 'Do result.%Next()', 'Write !,"RES ",+result.n']);
  if (line === undefined || !/^\d+$/.test(line)) throw new Error('the stack\'s readings could not be counted');
  return Number(line);
}

/** The humidity call as the page's own session reads it, once the page holds one. */
async function humidityOf(page: Page): Promise<Answer | null> {
  return page.evaluate(async () => {
    const stored = JSON.parse(sessionStorage.getItem('ocudocket.session') ?? 'null') as { access?: string } | null;
    const reply = await fetch('/ocudocket/api/v1/humidity', { headers: { Authorization: `Bearer ${stored?.access ?? ''}` } });
    if (!reply.ok) return null;
    return ((await reply.json()) as { data: Answer }).data;
  });
}

const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

test.describe('the humidity tile on an instance with no outbound network', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 600_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  test('the tile is last on a row of its own and shows the no-reading state with the sample\'s figure and time, and nothing fails', async ({ page }) => {
    if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
    expect(committedCurrent, 'the committed sample holds a current row').toBeDefined();
    const sampleCurrent = committedCurrent as SampleRow;

    // The weather item's read fails on this network (the address never resolves), and each failed read recomputes and so builds the cube.
    await waitForFailedReads(1, 120);
    expect(await sampleRows(), 'the install holds the seed\'s rows of the recorded sample').toBe(sample.length);

    const problems: string[] = [];
    const requests: string[] = [];
    const failures: string[] = [];
    let signedIn = false;
    await watchProblems(page, problems, false);
    page.on('request', (request) => requests.push(request.url()));
    page.on('response', (response) => {
      if (signedIn && response.status() >= 400) failures.push(`${response.status()} ${response.url()}`);
    });

    await page.goto(`${address}#/`);
    await signIn(page);
    signedIn = true;

    // The cube is built by a recompute; the call holds the recorded reading once it is.
    await expect.poll(async () => (await humidityOf(page))?.recorded ?? null, { timeout: 120_000, intervals: [3000] }).not.toBeNull();
    // The tile's own read after the reload is the answer its text is compared with (the poll's reads came before it).
    const tileRead = page.waitForResponse((response) => new URL(response.url()).pathname.endsWith('/v1/humidity') && response.request().method() === 'GET', { timeout: 60_000 });
    await page.reload();
    await page.locator('.grid > ocu-kpi-tile').first().waitFor({ timeout: 60_000 });
    await page.locator('ocu-humidity-tile .recorded-sample').waitFor({ timeout: 60_000 });
    await page.evaluate(async () => {
      await document.fonts.ready;
    });

    const tileResponse = await tileRead;
    expect(tileResponse.status(), 'the tile read the humidity call after the reload').toBe(200);
    const answer = ((await tileResponse.json()) as { data: Answer }).data;
    expect(answer.live, 'no live reading on a stack with no network').toBeNull();
    expect(answer.stale).toBe(false);
    const recorded = answer.recorded as Reading;
    expect(Number(recorded.humidity.value)).toBeCloseTo(sampleCurrent.humidity, 2);
    expect(recorded.dataTime).toBe(sampleCurrent.dataTime);
    expect(recorded.source).toBe('recorded-sample');
    // The figure stands beside task 3's "or more" rule, so it is rounded down: a fraction of .5 or more would read higher half up.
    expect(sampleCurrent.humidity % 1, 'the sample\'s current reading has a fraction of .5 or more').toBeGreaterThanOrEqual(0.5);
    expect(recorded.humidity.text).toBe(`${Math.floor(sampleCurrent.humidity)}%`);

    // The tile is the last tile of the grid and spans the three columns on a row of its own.
    const tiles = page.locator('.grid > ocu-kpi-tile');
    const count = await tiles.count();
    await expect(tiles.nth(count - 1).locator(':scope > .name')).toHaveText('Humidity');
    await expect(tiles.nth(count - 1).locator('ocu-humidity-tile')).toHaveCount(1);
    const places = await cells(page);
    const last = places[places.length - 1];
    expect(last.span).toBe(GRID_COLUMNS);
    expect(last.start).toBe(0);
    expect(places.filter((place) => place.top === last.top)).toHaveLength(1);

    // The no-reading state, text for text with the API's answer, and never "now".
    const body = page.locator('ocu-humidity-tile');
    expect(words(await body.locator('.no-live').textContent())).toBe(strings['humidity.tile.no-live']);
    expect(words(await body.locator('.recorded-sample').textContent())).toBe(strings['humidity.tile.recorded-sample'].replace('{value}', recorded.humidity.text));
    expect(words(await body.locator('.recorded-sample').textContent())).toBe(strings['humidity.tile.recorded-sample'].replace('{value}', '89%'));
    expect(words(await body.locator('ocu-status-pill').textContent())).toBe(strings['humidity.tile.recorded']);
    expect(await body.locator('ocu-clock-time .label').allTextContents()).toEqual([strings['humidity.tile.data-from']]);
    expect(words(await body.locator('ocu-clock-time .value').textContent())).toBe(formatInstant(recorded.dataTime, 'date-time'));
    expect(words(await body.textContent())).not.toContain(strings['humidity.tile.now']);

    // One press on the tile's "Definition" opens the three terms of the humidity KPI, each beside the catalog's text (AC 4).
    const humidityTile = tiles.nth(count - 1);
    await humidityTile.locator('ocu-in-place button').click();
    const definition = humidityTile.locator('ocu-kpi-definition');
    await expect(definition).toHaveCount(1);
    expect((await definition.locator('dt').allTextContents()).map(words)).toEqual([strings['kpis.definition.counted'], strings['kpis.definition.against'], strings['kpis.definition.left-out']]);
    expect((await definition.locator('dd').allTextContents()).map(words)).toEqual([strings['humidity.kpi.counted'], strings['humidity.kpi.against'], strings['humidity.kpi.left-out']].map(words));

    // Nothing fails: no failure notice on the home view, no console error, no response of 400 or more, no other origin.
    await expect(page.locator('ocu-home ocu-failure-notice')).toHaveCount(0);
    await page.waitForLoadState('networkidle');
    const origin = new URL(address).origin;
    expect(requests.filter((url) => !url.startsWith('data:') && !url.startsWith('blob:') && new URL(url).origin !== origin)).toEqual([]);
    expect(failures).toEqual([]);
    expect(problems).toEqual([]);
  });
});
