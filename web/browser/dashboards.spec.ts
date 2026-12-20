import { APIRequestContext, Page, expect, test } from '@playwright/test';

import { runCi } from '../tools/common.mjs';
import { address, password, root, session, signIn, stackName, user } from './stack';
import { apartFromRefusals, watchProblems } from './watch';

// The "Dashboards" entry of the home view and the dashboard it opens, on a fresh step 1 install, in Chromium at 1024 by 768, on the
// production build the instance serves. It runs only when OCD_SCREEN_STACK names a ci/stack.sh stack that was installed with step 1
// on (OCUDOCKET_STEPS=1) and has had nothing run after the install (or only a reset). It changes nothing on the stack. It reads
// OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed.
// First test: with the guide on and then hidden, "Dashboards" stands in Other views with the words about the new tab and the
// external-link icon, with nothing under it. Second test: the entry opens a new tab at the viewer with the dashboard that the
// catalog names, the tab asks for no sign-in, every widget's title shows and the viewer's chart components hold the values of seven
// charts (the categories and the values the bars are drawn from; the page's own svg elements are hidden watermarks, not charts);
// the license units and holders of the instance are read, settled, before the tab, with it open, and after each of two calls of
// the same account from the same address (DW-55): a Bearer GET of /v1/status with the tab's token, then one with HTTP Basic.
// After each call the tab is reloaded and must render again in the same way. The units and the holders are printed as
// dashboard_units_before=, _open=, _after_bearer= and _after_basic= and dashboard_holders_<state>=. Last, the figures the charts
// held when the tab opened and after each reload are compared with the tiles of GET /v1/kpis read with the same token (the
// pivots' cells are read by the tier 2 checks, not here); and the tab's own session,
// the one the screen's token sign-in made, is refused the Analyzer, the Architect, the production configuration and the system
// pages with 403 (the tier 2 script checks the same list on a portal-form session). The catalogs' texts come from the catalog classes (ci/catalogs.py dump): the install
// tier runs this file in a checkout where the generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

const SESSION_KEY = 'ocudocket.session';
const TITLES = ['warehouse.expiring.name', 'warehouse.expired.lots-chart', 'warehouse.expired.units-chart', 'warehouse.late.name', 'warehouse.overdue.name', 'warehouse.revenue.name', 'ontime.kpi.name'].map((key) => strings[key]);
const REFUSED_PAGES = ['/csp/sc/_DeepSee.UI.Analyzer.zen?CUBE=OcuDocketInventory.cube', '/csp/sc/_DeepSee.UI.Architect.zen', '/csp/sc/EnsPortal.ProductionConfig.zen', '/csp/sys/sec/_CSP.UI.Portal.Users.zen', '/csp/sys/sec/_CSP.UI.Portal.Roles.zen'];
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

interface Sample {
  units: string;
  holders: string[];
}

/** The license units the instance has consumed now and who holds them, as "<user id> <units>" lines. */
async function sample(): Promise<Sample> {
  const lines = await session([
    'Write !,"RES lu ",$SYSTEM.License.LUConsumed()',
    'Set r = ##class(%ResultSet).%New("%SYSTEM.License:UserList") If $SYSTEM.Status.IsOK(r.Execute()) { While r.Next() { Write !,"RES holder ",r.Get("UserId")," ",r.Get("LU") } }',
  ]);
  return { units: lines.find((line) => line.startsWith('lu '))?.slice(3) ?? '', holders: lines.filter((line) => line.startsWith('holder ')).map((line) => line.slice(7)) };
}

/** The sample once three readings of the units, 2 s apart, are equal (for up to 60 s). */
async function settled(): Promise<Sample> {
  let last: Sample = { units: '', holders: [] };
  let equal = 0;
  for (let tries = 0; tries < 30; tries++) {
    const now = await sample();
    equal = /^\d+$/.test(now.units) && now.units === last.units ? equal + 1 : 1;
    last = now;
    if (equal >= 3) return now;
    await new Promise((done) => setTimeout(done, 2000));
  }
  throw new Error(`the license units did not settle: ${last.units} held by ${last.holders.join(';')}`);
}

function record(state: string, found: Sample): void {
  console.log(`dashboard_units_${state}=${found.units}`);
  console.log(`dashboard_holders_${state}=${found.holders.join(';')}`);
}

async function openHome(page: Page, problems: string[]): Promise<void> {
  if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
  await watchProblems(page, problems, true);
  await page.goto(`${address}#/`);
  await signIn(page);
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
}

const entry = (page: Page) => page.locator('ocu-view-entries a.way', { hasText: strings['warehouse.dashboards.entry'] });
const guideSwitch = (page: Page) => page.locator('ocu-app-header ocu-guide-switch button');

/** The viewer's address that the catalogs build: the path of the instance's own web server, as the entry holds it. */
const viewer = (): string => strings['warehouse.dashboards.viewer'].replace('{name}', encodeURIComponent(strings['calls.dashboard.name']));

/** The entry as the home view shows it: its words, its icon and nothing under it. */
async function expectEntry(page: Page): Promise<void> {
  await expect(page.locator('ocu-view-entries h2')).toHaveText(strings['views.list.heading']);
  await expect(entry(page)).toHaveCount(1, { timeout: 30_000 });
  expect(words(await entry(page).textContent())).toBe(`${strings['warehouse.dashboards.entry']} ${strings['views.entry.new-tab']}`);
  await expect(entry(page).locator('ocu-icon[name="external-link"]')).toHaveCount(1);
  await expect(entry(page)).toHaveAttribute('href', viewer());
  await expect(entry(page)).toHaveAttribute('target', '_blank');
  const cell = page.locator('ocu-view-entries .cell').filter({ has: page.locator('a.way', { hasText: strings['warehouse.dashboards.entry'] }) });
  await expect(cell.locator(':scope > *')).toHaveCount(1);
}

/** The tab shows the viewer with no sign-in form and the seven widget titles, and its chart components hold the values of seven charts. */
async function expectRendered(tab: Page): Promise<void> {
  await expect(tab).toHaveURL(/DashboardViewer\.zen\?.*DASHBOARD=/);
  await expect(tab.locator('input[name="IRISPassword"]')).toHaveCount(0);
  for (const title of TITLES) {
    await expect(tab.getByText(title, { exact: true }).first(), `the widget "${title}" shows`).toBeVisible({ timeout: 90_000 });
  }
  const holding = async (): Promise<number> => (await chartsOf(tab).catch((): Chart[] => [])).filter((chart) => chart.labels.length > 0 && chart.values.some((series) => series.length > 0)).length;
  await expect.poll(holding, { message: "the viewer's chart components hold the values of seven charts", timeout: 90_000 }).toBe(TITLES.length);
  await expect(tab.locator('input[name="IRISPassword"]')).toHaveCount(0);
}

/** What one widget's chart draws: its series' names, its categories' labels (from the category axis, which is the y axis of a pivoted bar chart; cut short with "..." when long) and each series' values. */
interface Chart {
  names: string[];
  labels: (string | number)[];
  values: number[][];
}

/** The seven charts of the viewer, read from the chart components that the page holds (they draw the bars from these values). */
async function chartsOf(tab: Page): Promise<Chart[]> {
  return tab.evaluate(() => {
    interface Node {
      children?: Node[];
      getSeriesCount?: () => number;
      getSeriesSize: () => number;
      getXLabelText: (at: number) => string | number;
      getYLabelText?: (at: number) => string | number;
      chartPivot?: boolean;
      getSeriesData: (series: number) => number[];
      getSeriesNames: () => string[];
    }
    const found: Chart[] = [];
    const walk = (node: Node | undefined): void => {
      if (!node) return;
      if (typeof node.getSeriesCount === 'function') {
        const labels: (string | number)[] = [];
        const label = node.chartPivot && node.getYLabelText ? node.getYLabelText.bind(node) : node.getXLabelText.bind(node);
        for (let at = 0; at < node.getSeriesSize(); at++) labels.push(label(at));
        const values: number[][] = [];
        for (let series = 0; series < node.getSeriesCount(); series++) values.push(Array.from(node.getSeriesData(series)));
        found.push({ names: node.getSeriesNames(), labels, values });
        return;
      }
      (node.children ?? []).forEach(walk);
    };
    walk((window as unknown as { zenPage?: Node }).zenPage);
    return found;
  });
}

interface Tile {
  id: string;
  figure: { text: string; value: string };
  setting?: string;
  definition?: { counted: string };
  rows?: { name: string; counts: { share: { value: string }; count: { value: string }; total: { value: string } } }[];
}

/** The tiles of GET /v1/kpis as the token reads them, by id. */
async function tilesOf(request: APIRequestContext, token: string): Promise<Record<string, Tile>> {
  const answer = await request.get(`${address}api/v1/kpis`, { headers: { Authorization: `Bearer ${token}` } });
  expect(answer.status()).toBe(200);
  const body = (await answer.json()) as { data: Tile[] };
  return Object.fromEntries(body.data.map((tile) => [tile.id, tile]));
}

/** The place of the category in the chart: its label, or a label cut short with "..." that it starts with; -1 when there is none. */
const placeOf = (chart: Chart, label: string): number =>
  chart.labels.findIndex((candidate) => typeof candidate === 'string' && (candidate === label || (candidate.endsWith('...') && label.startsWith(candidate.slice(0, -3)))));

/** The values that the charts draw for this category and this series (one per chart that has both; at least one chart must). */
function drawn(charts: Chart[], label: string, name: string): number[] {
  const found: number[] = [];
  for (const chart of charts) {
    const series = chart.names.indexOf(name);
    const at = placeOf(chart, label);
    if (series >= 0 && at >= 0) found.push(chart.values[series][at]);
  }
  expect(found.length, `a chart draws "${label}" with ${name}`).toBeGreaterThan(0);
  return found;
}

/** Every chart that draws this category with this series draws `want` (the expiring and expired charts both draw the expired units). */
function expectDrawn(charts: Chart[], label: string, name: string, want: number): void {
  expect(drawn(charts, label, name), `the charts draw "${label}" with ${name} as ${want}`).toEqual(drawn(charts, label, name).map(() => want));
}

const count = (text: string | undefined): number => Number((text ?? '').replace(/,/g, ''));

/** The half-up tenth of a share, as tenths: the one rounding of the tiles (the Formatter's share). */
const tenthsOf = (value: number): number => Math.floor(value * 10 + 0.5);

/** The figures the charts draw equal the tiles': the expiring units, the bars adding up to the units on hand, the expired lots and units each in a chart of their own, the late and overdue counts, each basket (adding up to the revenue total), and each supplier's share. No chart draws a total. */
function expectFiguresOfTiles(charts: Chart[], tiles: Record<string, Tile>): void {
  expect(charts, 'the viewer holds one chart for each widget').toHaveLength(TITLES.length);
  const totals = charts.flatMap((chart) => chart.labels.filter((label) => typeof label === 'string' && /^All\b/.test(label)));
  expect(totals, 'no chart draws a total as a bar').toEqual([]);
  const [, within, onHand] = /^([\d,]+) of ([\d,]+) units/.exec(tiles['OcuExpiringUnits'].setting ?? '') ?? [];
  expect(within, 'the expiring tile names its two counts').toBeTruthy();
  expectDrawn(charts, 'Within21', 'Units', count(within));
  const expiring = charts.find((chart) => placeOf(chart, 'Within21') >= 0 && chart.names.includes('Units') && chart.labels.length > 1);
  expect(expiring, 'one chart draws the expiring stock by status').toBeDefined();
  expect(
    expiring!.values[expiring!.names.indexOf('Units')].reduce((sum, value) => sum + value, 0),
    'the expiring bars add up to the units on hand',
  ).toBe(count(onHand));
  const expired = tiles['OcuExpiredUnits'];
  const [, lots] = /^([\d,]+) lots?\b/.exec(expired.figure.text) ?? [];
  expect(lots, 'the expired tile names its lots').toBeTruthy();
  const lotsChart = charts.find((chart) => chart.names.length === 1 && chart.names[0] === 'Lots');
  const unitsChart = charts.find((chart) => chart.names.length === 1 && chart.names[0] === 'Units' && chart.labels.length === 1);
  expect(lotsChart, 'one chart draws the expired lots alone').toBeDefined();
  expect(unitsChart, 'one chart draws the expired units alone').toBeDefined();
  expect([lotsChart!.labels, lotsChart!.values], 'the lots chart draws the one bar of expired lots').toEqual([['Expired'], [[count(lots)]]]);
  expect([unitsChart!.labels, unitsChart!.values], 'the units chart draws the one bar of expired units').toEqual([['Expired'], [[Number(expired.figure.value)]]]);
  expectDrawn(charts, 'Expired', 'Units', Number(expired.figure.value));
  expectDrawn(charts, 'Late', 'Orders', Number(tiles['OcuLateSalesOrders'].figure.value));
  expectDrawn(charts, 'Overdue', 'Shipments', Number(tiles['OcuOverdueShipments'].figure.value));
  const revenue = tiles['OcuOrderedRevenue'];
  const baskets = (revenue.definition?.counted ?? '').split('\n').slice(1);
  expect(baskets.length, 'the revenue tile lists its baskets').toBeGreaterThan(0);
  let drawnSum = 0;
  for (const line of baskets) {
    const at = line.lastIndexOf(': $');
    expectDrawn(charts, line.slice(0, at), 'Revenue', count(line.slice(at + 3)));
    drawnSum += count(line.slice(at + 3));
  }
  const revenueChart = charts.find((chart) => chart.names.includes('Revenue'));
  expect(revenueChart, 'one chart draws the revenue').toBeDefined();
  expect(revenueChart!.labels, 'the revenue chart has one bar for each basket and no more').toHaveLength(baskets.length);
  expect(revenueChart!.values[0].reduce((sum, value) => sum + value, 0), 'the basket bars add up to the revenue total').toBeCloseTo(Number(revenue.figure.value), 2);
  expect(drawnSum, 'the baskets of the tile add up to its total').toBeCloseTo(Number(revenue.figure.value), 0);
  const suppliers = tiles['OcuOnTime'].rows ?? [];
  expect(suppliers.length, 'the on-time tile lists its suppliers').toBeGreaterThan(0);
  const chart = charts.find((candidate) => candidate.names.length === 1 && candidate.names[0] === 'On-time share (%)');
  expect(chart, 'one chart draws the on-time share of each supplier, in one series').toBeDefined();
  expect(chart!.labels, 'the supplier chart has one category for each supplier of the tile').toHaveLength(suppliers.length);
  for (const supplier of suppliers) {
    const at = placeOf(chart!, supplier.name);
    expect(at, `the chart has a bar for ${supplier.name}`).toBeGreaterThanOrEqual(0);
    const bar = chart!.values[0][at];
    const delivered = Number(supplier.counts.total.value);
    expect(Math.abs(bar - (100 * Number(supplier.counts.count.value)) / delivered), `${supplier.name}'s bar is 100 x on-time / delivered`).toBeLessThan(1e-9);
    expect(tenthsOf(bar), `${supplier.name}'s bar shows the tile's share to one decimal`).toBe(Math.round(Number(supplier.counts.share.value) * 10));
  }
}

test.describe('the Dashboards entry and the dashboard on a fresh step 1 install', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.use({ viewport: { width: 1024, height: 768 } });

  test('"Dashboards" stands in Other views with the new-tab words and the icon, and nothing under it, with the guide on and hidden', async ({ page }) => {
    test.setTimeout(180_000);
    const problems: string[] = [];
    await openHome(page, problems);
    await expect(guideSwitch(page)).toHaveAttribute('aria-checked', 'true');
    await expectEntry(page);
    await guideSwitch(page).click();
    await expect(guideSwitch(page)).toHaveAttribute('aria-checked', 'false');
    await expect(page.locator('ocu-guide-strip, section.guide')).toHaveCount(0);
    await expectEntry(page);
    expect(apartFromRefusals(problems)).toEqual([]);
  });

  test('the entry opens the named dashboard in a new tab with no sign-in form, and the tab renders again after a Bearer call and an HTTP Basic call of the same account (DW-55)', async ({ page, context, request }) => {
    test.setTimeout(600_000);
    const problems: string[] = [];
    await openHome(page, problems);
    await expectEntry(page);
    const before = await settled();
    record('before', before);

    const [tab] = await Promise.all([context.waitForEvent('page'), entry(page).click()]);
    await expectRendered(tab);
    const held = [await chartsOf(tab)];
    const open = await settled();
    record('open', open);

    const token = await page.evaluate((key) => (JSON.parse(sessionStorage.getItem(key) ?? 'null') as { access?: string } | null)?.access ?? '', SESSION_KEY);
    expect(token).not.toBe('');
    const bearer = await request.get(`${address}api/v1/status`, { headers: { Authorization: `Bearer ${token}` } });
    expect(bearer.status()).toBe(200);
    const afterBearer = await settled();
    record('after_bearer', afterBearer);
    await tab.reload();
    await expectRendered(tab);
    held.push(await chartsOf(tab));

    const basic = await request.get(`${address}api/v1/status`, { headers: { Authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}` } });
    expect(basic.status()).toBe(200);
    const afterBasic = await settled();
    record('after_basic', afterBasic);
    await tab.reload();
    await expectRendered(tab);
    held.push(await chartsOf(tab));

    const tiles = await tilesOf(request, token);
    for (const charts of held) expectFiguresOfTiles(charts, tiles);

    const origin = new URL(address).origin;
    for (const refused of REFUSED_PAGES) {
      const answer = await context.request.get(`${origin}${refused}`, { maxRedirects: 0 });
      expect(answer.status(), `the tab's own session is refused ${refused}`).toBe(403);
    }
    expect(apartFromRefusals(problems)).toEqual([]);
  });
});
