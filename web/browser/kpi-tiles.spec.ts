import { Page, expect, test } from '@playwright/test';

import { box, cells, contrastOf } from '../components/stub';
import { GRID_COLUMNS, gridSpans } from '../src/app/kpi/grid-spans';
import { runCi } from '../tools/common.mjs';
import { acknowledged, address, fixturePresent, loadFixture, password, readSteps, root, restoreSteps, signIn, stackName, unloadFixture, user, writeSteps } from './stack';
import { watchProblems } from './watch';

// The KPI tiles on a served instance, in Chromium at 1024 by 768. It runs only when OCD_SCREEN_STACK names a ci/stack.sh stack, the
// stack that OCD_SCREEN_URL points at, and each test makes its own state: it sets the step list, loads the test KPIs of
// OcuDocket.Test.Product.KpiFixture through `ci/stack.sh session`, and puts the step list and the fixture back as it found them,
// also after a failure, then reads both back. Then, in order: step 1 off leaves no KPI slot; with step 1 on the tiles are the page's
// own GET /v1/kpis answer, text for text, laid out by the span rule (the humidity tile, which step 1 always serves, on a row of its
// own; the real on-time tile is always beside the test KPIs, so their spans alone, 3, 2 and 1, are the rule's unit test's); the
// on-time tile (OcuOnTime) reads its Fixed name and muted line with six supplier rows equal to the API's, its definition
// terms are the catalog's, it spans at least two columns and never says "unreliable"; one press on "Definition" opens its three texts and a second
// closes them; every text has its contrast in light and in dark; a pending call shows one progress line, a failed one the failure
// notice whose "Try again" sends one more call and nothing else; and a state change makes one more call (and the humidity tile one more of its own) and moves neither the
// reader nor an open definition. It reads OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER and
// OCD_SCREEN_PASSWORD, which are never printed.
// The catalogs' texts from the catalog classes (ci/catalogs.py dump): the install tier runs this file in a checkout where the
// generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

interface Kpi {
  id: string;
  name: string;
  figure: { text: string; value: string };
  units: string;
  setting?: string;
  rows?: Array<{ name: string; value: { text: string }; counts?: { count: { text: string }; total: { text: string } } }>;
  definition: { counted: string; against: string; leftOut: string };
}

let fixtureLoaded = false;

/** Makes the state a test asserts on: step 1 on and the test KPIs loaded (once; the loaded KPIs stay between tests). */
async function prepare(): Promise<void> {
  await writeSteps('0 1');
  if (fixtureLoaded) return;
  // The load compiles classes and builds a cube, so the test that loads gets the session's own time and more.
  test.setTimeout(300_000);
  expect(await loadFixture()).toBe('ok');
  fixtureLoaded = true;
}

let original: [string, string] | null = null;
let presentBefore = false;

/** The id of the humidity KPI, whose tile shows its own body (the humidity tile) and takes a row of its own. */
const HUMIDITY = 'OcuHumidity';

interface Seen {
  problems: string[];
  kpiReads: number;
  /** The humidity tile's GET /v1/humidity calls. */
  humidityReads: number;
  other: string[];
  /** The `data` of each GET /v1/kpis answer the page received, in order. */
  answers: Kpi[][];
}

/** Opens the home view signed in, watching the page: its problems, its GET /v1/kpis calls and its other calls apart from status polls. */
async function openHome(page: Page): Promise<Seen> {
  if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
  const seen: Seen = { problems: [], kpiReads: 0, humidityReads: 0, other: [], answers: [] };
  await watchProblems(page, seen.problems, true);
  page.on('response', async (response) => {
    if (new URL(response.url()).pathname.endsWith('/v1/kpis') && response.request().method() === 'GET' && response.status() === 200) {
      try {
        seen.answers.push(((await response.json()) as { data: Kpi[] }).data);
      } catch {
        // A reload drops the body of an answer that was still being read; the page's next answer is the one that counts.
      }
    }
  });
  page.on('request', (request) => {
    const pathname = new URL(request.url()).pathname;
    if (!pathname.includes('/api/')) return;
    if (pathname.endsWith('/v1/kpis')) seen.kpiReads += 1;
    else if (pathname.endsWith('/v1/humidity')) seen.humidityReads += 1;
    else if (!pathname.endsWith('/v1/status')) seen.other.push(`${request.method()} ${pathname}`);
  });
  await page.goto(`${address}#/`);
  await signIn(page);
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return seen;
}

const fill = (template: string, count: string, total: string): string => template.replace('{count}', count).replace('{total}', total);
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

test.describe('the KPI tiles on a stack that serves the test KPIs', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 120_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  test.beforeAll(async () => {
    test.setTimeout(300_000);
    original = await readSteps();
    presentBefore = await fixturePresent();
  });

  test.afterAll(async () => {
    test.setTimeout(300_000);
    if (original === null) return;
    const found = original;
    try {
      if (!presentBefore) await unloadFixture();
    } finally {
      await restoreSteps(found);
    }
    // Read back: the step list and the test KPIs are as the run found them.
    expect(await readSteps()).toEqual(found);
    expect(await fixturePresent()).toBe(presentBefore);
  });

  test('with step 1 off the home view has no KPI slot: no heading and no grid', async ({ page }) => {
    await writeSteps('0');
    const seen = await openHome(page);
    // The home view fetches its slots' code once it shows; with the network settled, a slot the status allowed would stand here.
    await page.waitForLoadState('networkidle');
    await expect(page.locator('ocu-home')).toHaveCount(1);
    await expect(page.locator('ocu-kpi-grid')).toHaveCount(0);
    await expect(page.getByText(strings['kpis.grid.heading'])).toHaveCount(0);
    expect(seen.kpiReads).toBe(0);
    expect(seen.problems).toEqual([]);
  });

  test('with step 1 on the tiles are the page\'s own GET /v1/kpis answer in order, text for text, laid out by the span rule', async ({ page }) => {
    await prepare();
    const seen = await openHome(page);
    await expect.poll(() => seen.answers.length, { timeout: 30_000 }).toBeGreaterThan(0);
    const data = seen.answers[seen.answers.length - 1];
    expect(data.map((kpi) => kpi.id)).toEqual(expect.arrayContaining(['OcuZzKpiShare', 'OcuZzKpiLots', 'OcuZzKpiNone', HUMIDITY]));
    await expect(page.locator('ocu-kpi-grid h2')).toHaveText(strings['kpis.grid.heading']);
    await expect(page.locator('.grid > ocu-kpi-tile')).toHaveCount(data.length);
    const tiles = page.locator('.grid > ocu-kpi-tile');
    for (const [at, kpi] of data.entries()) {
      const tile = tiles.nth(at);
      await expect(tile.locator(':scope > .name')).toHaveText(kpi.name);
      if (kpi.id === HUMIDITY) {
        // The humidity tile's body shows the humidity call's answer in place of the figure line (web/browser/humidity.spec.ts checks it).
        await expect(tile.locator('ocu-humidity-tile')).toHaveCount(1);
        await expect(tile.locator(':scope > .figure-line')).toHaveCount(0);
      } else if (kpi.rows !== undefined) {
        const expected = kpi.rows.map((row) => words(`${row.name} ${row.value.text} ${row.counts ? fill(strings['kpis.tile.counts'], row.counts.count.text, row.counts.total.text) : ''}`));
        expect(await tile.locator('.row').evaluateAll((rows) => rows.map((row) => Array.from(row.children).map((cell) => (cell.textContent ?? '').replace(/\s+/g, ' ').trim()).join(' ').replace(/\s+/g, ' ').trim()))).toEqual(expected);
        await expect(tile.locator('.figure-line')).toHaveCount(0);
      } else {
        const expected = kpi.figure.value === '' ? kpi.figure.text : `${kpi.figure.text} ${kpi.units}`;
        await expect(tile.locator('.figure-line')).toHaveText(expected, { useInnerText: true });
      }
      if (kpi.setting === undefined) await expect(tile.locator(':scope > .setting')).toHaveCount(0);
      else await expect(tile.locator(':scope > .setting')).toHaveText(kpi.setting);
      await expect(tile.locator('ocu-in-place button')).toHaveText(strings['kpis.tile.definition']);
    }
    // The spans are scoped to what the test owns, so a real KPI loaded beside the fixture changes nothing here: the page's own answer
    // fixes which tiles are wide, the whole grid follows the span rule, every row of three cells is full (checked from the laid-out
    // boxes, not from the rule), and a tile with rows takes at least two columns.
    const places = await cells(page);
    const spans = places.map((place) => place.span);
    expect(spans).toEqual(
      gridSpans(
        data.map((kpi) => kpi.rows !== undefined),
        data.map((kpi) => kpi.id === HUMIDITY),
      ),
    );
    expect(spans[data.findIndex((kpi) => kpi.id === HUMIDITY)]).toBe(GRID_COLUMNS);
    const humidityTop = places[data.findIndex((kpi) => kpi.id === HUMIDITY)].top;
    expect(places.filter((place) => place.top === humidityTop)).toHaveLength(1);
    const filled = new Map<number, number>();
    for (const place of places) filled.set(place.top, (filled.get(place.top) ?? 0) + place.span);
    expect([...filled.values()].every((cells) => cells === GRID_COLUMNS)).toBe(true);
    for (const id of ['OcuZzKpiShare', 'OcuZzKpiLots']) expect(spans[data.findIndex((kpi) => kpi.id === id)]).toBeGreaterThanOrEqual(2);
    expect(seen.problems).toEqual([]);
  });

  test('the on-time tile reads its Fixed words with one row for each supplier, is wide and never says unreliable', async ({ page }) => {
    await prepare();
    const seen = await openHome(page);
    await expect.poll(() => seen.answers.length, { timeout: 30_000 }).toBeGreaterThan(0);
    const data = seen.answers[seen.answers.length - 1];
    const at = data.findIndex((kpi) => kpi.id === 'OcuOnTime');
    expect(at).toBeGreaterThanOrEqual(0);
    const kpi = data[at];
    const tile = page.locator('.grid > ocu-kpi-tile').nth(at);
    await expect(tile.locator(':scope > .name')).toHaveText('On-time share by supplier');
    await expect(tile.locator(':scope > .setting')).toHaveText('Delivered shipments only, against the requested delivery date.');
    expect(kpi.rows).toHaveLength(6);
    const expected = (kpi.rows ?? []).map((row) => words(`${row.name} ${row.value.text} ${row.counts ? fill(strings['kpis.tile.counts'], row.counts.count.text, row.counts.total.text) : ''}`));
    expect(await tile.locator('.row').evaluateAll((rows) => rows.map((row) => Array.from(row.children).map((cell) => (cell.textContent ?? '').replace(/\s+/g, ' ').trim()).join(' ').replace(/\s+/g, ' ').trim()))).toEqual(expected);
    expect(expected).toContain('Golden Oven Bakery 63.7% (186 of 292)');
    expect(((await cells(page))[at] ?? { span: 0 }).span).toBeGreaterThanOrEqual(2);
    const button = tile.locator('ocu-in-place button');
    await expect(button).toHaveText('Definition');
    await button.click();
    await expect(tile.locator('ocu-kpi-definition dd')).toHaveText([strings['ontime.kpi.counted'], strings['ontime.kpi.against'], strings['ontime.kpi.left-out']]);
    expect(words(await tile.textContent()).toLowerCase()).not.toContain('unreliable');
    expect(seen.problems).toEqual([]);
  });

  test('one press on "Definition" opens the API\'s three texts, the control is at least 44 by 44, and a second press closes it', async ({ page }) => {
    await prepare();
    const seen = await openHome(page);
    await expect.poll(() => seen.answers.length, { timeout: 30_000 }).toBeGreaterThan(0);
    const first = seen.answers[seen.answers.length - 1][0];
    const tile = page.locator('.grid > ocu-kpi-tile').first();
    await tile.waitFor();
    const button = tile.locator('ocu-in-place button');
    await expect(page.locator('ocu-kpi-definition')).toHaveCount(0);
    const size = await box(button);
    expect(size.width).toBeGreaterThanOrEqual(44);
    expect(size.height).toBeGreaterThanOrEqual(44);
    await button.click();
    await expect(button).toHaveAttribute('aria-expanded', 'true');
    const open = tile.locator('ocu-kpi-definition');
    await expect(open).toHaveCount(1);
    await expect(open.locator('.name')).toHaveText(first.name);
    await expect(open.locator('dt')).toHaveText([strings['kpis.definition.counted'], strings['kpis.definition.against'], strings['kpis.definition.left-out']]);
    await expect(open.locator('dd')).toHaveText([first.definition.counted, first.definition.against, first.definition.leftOut]);
    await button.click();
    await expect(page.locator('ocu-kpi-definition')).toHaveCount(0);
    await expect(button).toHaveAttribute('aria-expanded', 'false');
    expect(seen.problems).toEqual([]);
  });

  for (const scheme of ['light', 'dark'] as const) {
    test(`every text of the grid has contrast 4.5 or more (3 for large text) in ${scheme} mode, a definition open`, async ({ page }) => {
      await page.emulateMedia({ colorScheme: scheme });
      await prepare();
      const seen = await openHome(page);
      const buttons = page.locator('.grid ocu-in-place button');
      await buttons.first().waitFor();
      for (let at = 0; at < (await buttons.count()); at += 1) await buttons.nth(at).click();
      await expect(page.locator('.grid ocu-kpi-definition')).toHaveCount(await buttons.count());
      const found = await contrastOf(page, '.grid');
      expect(found.length).toBeGreaterThan(10);
      for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      expect(seen.problems).toEqual([]);
    });
  }

  test('a pending call shows one progress line and no tile; a failed call shows the failure notice, and "Try again" sends one more call and nothing else', async ({ page }) => {
    await prepare();
    const seen = await openHome(page);
    await page.locator('.grid > ocu-kpi-tile').first().waitFor();
    const pattern = '**/ocudocket/api/v1/kpis';

    let release!: () => void;
    const gate = new Promise<void>((resolve) => {
      release = resolve;
    });
    await page.route(pattern, async (route) => {
      await gate;
      await route.continue();
    });
    await page.reload();
    await expect(page.locator('ocu-kpi-grid ocu-progress-line')).toHaveCount(1);
    await expect(page.locator('ocu-kpi-grid ocu-kpi-tile')).toHaveCount(0);
    await expect(page.locator('ocu-kpi-grid h2')).toHaveText(strings['kpis.grid.heading']);
    release();
    await page.locator('.grid > ocu-kpi-tile').first().waitFor();
    await page.unroute(pattern);

    let refused = false;
    await page.route(pattern, async (route) => {
      if (refused) return route.continue();
      refused = true;
      return route.fulfill({ status: 500, contentType: 'application/json', body: '{"error":"boom"}' });
    });
    await page.reload();
    await expect(page.locator('ocu-kpi-grid ocu-failure-notice')).toHaveCount(1);
    await expect(page.locator('ocu-kpi-grid ocu-kpi-tile')).toHaveCount(0);
    expect(await page.locator('ocu-kpi-grid').textContent()).not.toContain('boom');
    const before = seen.kpiReads;
    seen.other.length = 0;
    await page.locator('ocu-kpi-grid ocu-failure-notice button').click();
    await page.locator('.grid > ocu-kpi-tile').first().waitFor();
    await page.waitForTimeout(1500);
    expect(seen.kpiReads - before).toBe(1);
    expect(seen.other).toEqual([]);
    await page.unroute(pattern);
    expect(seen.problems.filter((problem) => !/Failed to load resource: the server responded with a status of 500/.test(problem))).toEqual([]);
  });

  test('a state change makes one more GET /v1/kpis within 10 s, and the reader\'s position and an open definition stay', async ({ page }) => {
    await prepare();
    const seen = await openHome(page);
    const tile = page.locator('.grid > ocu-kpi-tile').first();
    await tile.waitFor();
    await tile.locator('ocu-in-place button').click();
    await expect(page.locator('ocu-kpi-definition')).toHaveCount(1);
    await page.evaluate(() => {
      document.documentElement.style.minHeight = '300vh';
      window.scrollTo(0, 240);
    });
    await expect.poll(() => page.evaluate(() => window.scrollY)).toBeGreaterThan(100);
    const y = await page.evaluate(() => window.scrollY);
    const element = await tile.elementHandle();
    const before = seen.kpiReads;
    const humidityBefore = seen.humidityReads;
    await acknowledged(['Do ##class(OcuDocket.Store.State).Moved()', 'Write !,"RES moved"'], 'moved');
    await expect.poll(() => seen.kpiReads - before, { timeout: 10_000 }).toBeGreaterThanOrEqual(1);
    await page.waitForTimeout(3000);
    expect(seen.kpiReads - before).toBe(1);
    expect(seen.humidityReads - humidityBefore, 'the humidity tile reads its call once more, and is not made again').toBe(1);
    expect(Math.abs((await page.evaluate(() => window.scrollY)) - y)).toBeLessThanOrEqual(1);
    await expect(page.locator('ocu-kpi-definition')).toHaveCount(1);
    expect(await element?.evaluate((node) => node.isConnected)).toBe(true);
    expect(seen.problems).toEqual([]);
  });
});
