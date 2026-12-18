import { readFileSync } from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { runCi } from '../tools/common.mjs';
import { address, password, root, session, signIn, stackName, user } from './stack';
import { completeStepSeven, stepDone, throttleCpu, waysShown } from './task-steps';
import { apartFromRefusals, watchProblems } from './watch';

// Task check 4 and step 8 on a fresh step 1 install, in Chromium at 1024 by 768, on the production build the instance serves. It
// runs only when OCD_SCREEN_STACK names a ci/stack.sh stack that was installed with step 1 on (OCUDOCKET_STEPS=1) and has had nothing
// run after the install (or only a reset): the cubes were built by the install's own recompute. It changes nothing on the stack: it
// reads the install's dataset and as-of date through `ci/stack.sh session`, loads the engine owner's file
// expected/<dataset>/<as-of>/step-1-engine.json, signs in and opens the home view. First test: the way "Warehouse dashboard" under
// "The four tasks" and strip step 8 with its Next line show on the home view (steps 5, 6 and 7 are done first, by opening task check 1,
// running task check 2 and opening task check 3, and then step 8 is the current step), and "Open it" opens "#/warehouse-dashboard". Second test: task check 4 shows its title and its line, then five rows that
// equal the page's own GET /v1/kpis/task-checks answer and the engine owner's file (at 2026-12-11 each row reads the same text in
// both columns and "Matches the README"; on other data the other-data line, empty README cells and no pill), each with a
// "Definition" link, the late sales orders' open on arrival and no other; step 8 reads done. Third test: the revenue definition's
// counted term has one line for the catalog's sentence and one for each basket of the file (DW-178). Fourth test: under the rows
// stand the link "Open the dashboard "OcuDocket KPIs"" (the viewer's address, a new tab, a box at least 44 px high) and the muted
// line, and nothing after it. Fifth test: with the guide turned off the way, the strip and the view are gone, the route falls to
// the home view, and the tiles, their Definitions and the "Dashboards" entry stay. The page raises no error, warning or policy
// violation. It reads OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which
// are never printed, and OCD_SCREEN_CPU_RATE, which slows the browser's CPU when it is a number above 1 (throttleCpu, off by
// default). The catalogs' texts come from the catalog classes (ci/catalogs.py dump): the install tier runs this file in a
// checkout where the generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();
const NAMES = ['warehouse.expiring.name', 'warehouse.expired.name', 'warehouse.late.name', 'warehouse.overdue.name', 'warehouse.revenue.name'].map((key) => strings[key]);
const VIEWER = strings['warehouse.dashboards.viewer'].replace('{name}', encodeURIComponent(strings['calls.dashboard.name']));
const FILE_FIGURES = ['stock.expiring.21.share', 'stock.expired.lots|stock.expired.units', 'sales.late-orders', 'shipments.overdue.shipments', 'sales.revenue.ordered'];

interface Install {
  dataset: string;
  asOf: string;
  figures: Record<string, string | number>;
}

/** The install's dataset and as-of date, and the engine owner's file of that dataset and date. */
async function readInstall(): Promise<Install> {
  const lines = await session(['Write !,"RES install ",##class(OcuDocket.Core.Config).Dataset(),"|",##class(OcuDocket.Core.Config).AsOf()']);
  const install = lines.find((line) => line.startsWith('install '))?.slice('install '.length) ?? '';
  const [dataset, asOf] = install.split('|');
  expect(dataset).toBeTruthy();
  expect(asOf).toMatch(/^\d{4}-\d{2}-\d{2}$/);
  const figures = (JSON.parse(readFileSync(path.join(root, 'expected', dataset, asOf, 'step-1-engine.json'), 'utf8')) as { figures: Record<string, string | number> }).figures;
  return { dataset, asOf, figures };
}

/** The values of the file that the five rows are checked against, in grid order: the share, "<lots>|<units>", and three plain values. */
function fileValues(install: Install): string[] {
  return FILE_FIGURES.map((name) => name.split('|').map((part) => String(install.figures[part])).join('|'));
}

/** A value as a number when it is a plain number ("<n>" equals "<n>.0"), else as its text ("<lots>|<units>"). */
const plain = (value: string): number | string => (/^-?\d+(\.\d+)?$/.test(value) ? Number(value) : value);

/** Opens the home view signed in, watching the page's problems. */
async function openHome(page: Page, problems: string[]): Promise<void> {
  if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
  await watchProblems(page, problems, true);
  await page.goto(`${address}#/`);
  await signIn(page);
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
}

const way = (page: Page) => page.locator('ocu-task-ways a', { hasText: strings['warehouse.guide.label'] });
const stepEight = (page: Page) => page.locator('ocu-guide-strip li.step', { hasText: strings['warehouse.guide.label'] });
const view = (page: Page) => page.locator('ocu-warehouse-check');
const CHECKS = (response: { url(): string; request(): { method(): string } }): boolean => response.url().endsWith('/v1/kpis/task-checks') && response.request().method() === 'GET';

interface Served {
  data: Array<{ task: number; compared: boolean; notCompared?: string; rows: Array<{ checked: string; now: { text: string; value: string }; expected?: { text: string; value: string }; mark?: string }> }>;
}

/** Opens task check 4 from its way and answers the page's own task-checks answer. */
async function openCheck(page: Page): Promise<Served['data'][number]> {
  const answered = page.waitForResponse(CHECKS);
  await way(page).click();
  const body = (await (await answered).json()) as Served;
  const check = body.data.find((found) => found.task === 4);
  expect(check, 'the API holds task check 4').toBeDefined();
  await expect(view(page)).toHaveCount(1);
  await expect(view(page).locator('ocu-task-check-table .check')).toHaveCount(5, { timeout: 30_000 });
  return check!;
}

test.describe('task check 4 and guide step 8 on a fresh step 1 install', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.use({ viewport: { width: 1024, height: 768 } });

  test.beforeEach(async ({ page }) => {
    await throttleCpu(page);
  });

  test('the way and the strip hold "Warehouse dashboard" as step 8, and "Open it" opens the view', async ({ page }) => {
    test.setTimeout(240_000);
    const problems: string[] = [];
    await openHome(page, problems);
    await expect(page.locator('ocu-task-ways h2')).toHaveText(strings['checks.ways.heading']);
    await expect(way(page)).toHaveCount(1);
    await expect(way(page)).toHaveAttribute('href', '#/warehouse-dashboard');
    await expect(stepEight(page)).toHaveCount(1);
    await expect(stepEight(page).locator('.disc')).toHaveText('8');
    // Steps 5, 6 and 7 come first in the strip: open their views, let them load, and the Next line asks for step 8.
    expect(await completeStepSeven(page), 'the way "Humidity alerts" is on the home view').not.toBeNull();
    for (const label of ['ontime.guide.label', 'lots.guide.label']) {
      await waysShown(page);
      const other = page.locator('ocu-task-ways a', { hasText: strings[label] });
      await expect(other, `the way "${strings[label]}" is on the home view`).toHaveCount(1);
      await other.click();
      // Task check 2 holds its table back until its call has run.
      if (label === 'lots.guide.label') await page.locator('ocu-next-expiring-check ocu-button-primary button').click();
      await expect(page.locator('ocu-task-check-table .check').first()).toBeVisible({ timeout: 30_000 });
      await stepDone(page, label);
      await page.evaluate(() => {
        location.hash = '#/';
      });
      await expect(page.locator('ocu-home')).toHaveCount(1);
    }
    await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['warehouse.guide.next'], { timeout: 30_000 });
    await page.locator('ocu-guide-strip ocu-button-primary button', { hasText: strings['guide.strip.open'] }).click();
    await expect(view(page)).toHaveCount(1);
    await expect(page).toHaveURL(/#\/warehouse-dashboard$/);
    expect(apartFromRefusals(problems)).toEqual([]);
  });

  test('task check 4 shows five rows equal to the API\'s answer and the engine owner\'s file, each with a Definition and the late sales orders\' open, and step 8 reads done', async ({ page }) => {
    test.setTimeout(240_000);
    const install = await readInstall();
    const problems: string[] = [];
    await openHome(page, problems);
    const check = await openCheck(page);

    await expect(view(page).locator('h1')).toHaveText(strings['warehouse.task.title']);
    await expect(view(page).locator('.blocks > p').first()).toHaveText(strings['warehouse.task.asks']);
    await expect(view(page).locator('.head [role="columnheader"]')).toHaveText([strings['kpis.grid.heading'], strings['checks.table.readme'], strings['checks.table.now']]);
    const rows = view(page).locator('ocu-task-check-table .check');
    const compares = install.dataset === 'supplied' && install.asOf === '2026-12-11';
    expect(check.compared).toBe(compares);
    expect(check.rows.map((row) => row.checked)).toEqual(NAMES);
    const values = fileValues(install);
    for (let at = 0; at < NAMES.length; at++) {
      const served = check.rows[at];
      await expect(rows.nth(at).locator('.checked')).toHaveText(NAMES[at]);
      await expect(rows.nth(at).locator('.answer').nth(0)).toHaveText(compares ? served.expected!.text : '');
      await expect(rows.nth(at).locator('.answer').nth(1)).toHaveText(served.now.text);
      expect(plain(served.now.value), `the API's row ${at} equals the file`).toEqual(plain(values[at]));
      if (compares) {
        expect(served.expected!.text, `the README's text of row ${at} is the text now`).toBe(served.now.text);
        expect(served.mark).toBe('matches');
      }
    }
    if (compares) {
      await expect(view(page).locator('ocu-task-check-table ocu-status-pill')).toHaveText(Array(5).fill(strings['checks.mark.matches']));
      await expect(view(page).locator('ocu-task-check-table .other')).toHaveCount(0);
    } else {
      expect(check.notCompared, 'the API says nothing is compared').toBeTruthy();
      await expect(view(page).locator('ocu-task-check-table .other')).toHaveText(check.notCompared as string);
      await expect(view(page).locator('ocu-task-check-table ocu-status-pill')).toHaveCount(0);
    }

    const controls = rows.locator('ocu-in-place button[aria-expanded]');
    await expect(controls).toHaveCount(5);
    await expect(controls).toHaveText(Array(5).fill(strings['kpis.tile.definition']));
    const states = await controls.evaluateAll((buttons) => buttons.map((button) => button.getAttribute('aria-expanded')));
    expect(states).toEqual(NAMES.map((name) => (name === strings['warehouse.late.name'] ? 'true' : 'false')));
    const open = view(page).locator('ocu-kpi-definition');
    await expect(open).toHaveCount(1);
    await expect(open.locator('.name')).toHaveText(strings['warehouse.late.name']);
    await expect(open.locator('dd')).toHaveText([strings['warehouse.late.counted'], strings['warehouse.late.against'], strings['warehouse.late.left-out']]);
    await expect(rows.nth(2).locator('ocu-kpi-definition')).toHaveCount(1);

    await expect(stepEight(page)).toHaveClass(/done/);
    await expect(stepEight(page).locator('.state-words')).toHaveText(strings['guide.state.done']);
    expect(apartFromRefusals(problems)).toEqual([]);
  });

  test('the revenue definition\'s counted term has the catalog\'s sentence and then one line for each basket of the file', async ({ page }) => {
    test.setTimeout(240_000);
    const install = await readInstall();
    const baskets = Object.keys(install.figures).filter((name) => /^sales\.revenue\.ordered\.[a-z0-9]+$/.test(name)).length;
    expect(baskets).toBeGreaterThan(1);
    const problems: string[] = [];
    await openHome(page, problems);
    await openCheck(page);
    const row = view(page).locator('ocu-task-check-table .check').nth(4);
    await expect(row.locator('.checked')).toHaveText(strings['warehouse.revenue.name']);
    await row.locator('ocu-in-place button[aria-expanded]').click();
    const counted = row.locator('ocu-kpi-definition dd').first();
    await expect(counted).toBeVisible();
    const text = await counted.evaluate((node) => (node as HTMLElement).innerText);
    const lines = text.split('\n').map((line) => line.trim()).filter((line) => line !== '');
    expect(lines[0]).toBe(strings['warehouse.revenue.counted']);
    expect(lines, 'the sentence and one line for each basket').toHaveLength(1 + baskets);
    for (const line of lines.slice(1)) expect(line).toMatch(/^.+: \$[\d,]+\.\d{2}$/);
    expect(apartFromRefusals(problems)).toEqual([]);
  });

  test('under the rows stand the link to the dashboard, at least 44 px high and opening a new tab, then the muted line and nothing else', async ({ page }) => {
    test.setTimeout(240_000);
    const problems: string[] = [];
    await openHome(page, problems);
    await openCheck(page);
    const link = view(page).locator('a.dashboard');
    await expect(link).toHaveCount(1);
    await expect(link).toHaveText(strings['warehouse.task.dashboard'].replace('{name}', strings['calls.dashboard.name']));
    await expect(link).toHaveAttribute('href', VIEWER);
    await expect(link).toHaveAttribute('target', '_blank');
    await expect(link).toHaveAttribute('rel', 'noopener noreferrer');
    await expect(link.locator('ocu-icon')).toHaveAttribute('name', 'external-link');
    const box = await link.boundingBox();
    expect(box).not.toBeNull();
    expect(box!.height, 'the link is at least 44 px high').toBeGreaterThanOrEqual(44);
    const line = view(page).locator('p.line');
    await expect(line).toHaveText(`${strings['warehouse.task.dashboard-line']} ${strings['warehouse.task.dashboard-compare']}`);
    const table = await view(page).locator('ocu-task-check-table').boundingBox();
    const lineBox = await line.boundingBox();
    expect(table).not.toBeNull();
    expect(lineBox).not.toBeNull();
    expect(box!.y, 'the link stands under the rows').toBeGreaterThanOrEqual(table!.y + table!.height - 1);
    expect(lineBox!.y, 'the muted line stands under the link').toBeGreaterThanOrEqual(box!.y + box!.height - 1);
    const after = await line.evaluate((node) => ({ next: node.nextElementSibling === null, last: node.parentElement?.lastElementChild === node }));
    expect(after, 'nothing follows the muted line').toEqual({ next: true, last: true });
    // No account line and no pre-checked box under the link.
    await expect(view(page).locator('input[type="checkbox"]')).toHaveCount(0);
    expect(apartFromRefusals(problems)).toEqual([]);
  });

  test('with the guide turned off the way, the strip and the view are gone, and the tiles, their Definitions and the Dashboards entry stay', async ({ page }) => {
    test.setTimeout(240_000);
    const problems: string[] = [];
    await openHome(page, problems);
    await way(page).click();
    await expect(view(page)).toHaveCount(1);
    await page.locator('ocu-guide-switch button').click();
    await expect(view(page)).toHaveCount(0);
    await expect(page.locator('ocu-home')).toHaveCount(1);
    await expect(page.locator('ocu-task-ways')).toHaveCount(0);
    await expect(way(page)).toHaveCount(0);
    await expect(page.locator('ocu-guide-strip')).toHaveCount(0);
    await expect(stepEight(page)).toHaveCount(0);
    for (const name of NAMES) {
      const tile = page.locator('.grid > ocu-kpi-tile').filter({ has: page.locator('.name', { hasText: name }) });
      await expect(tile).toHaveCount(1, { timeout: 30_000 });
      await expect(tile.locator('ocu-in-place button[aria-expanded]')).toHaveText(strings['kpis.tile.definition']);
    }
    await expect(page.locator('ocu-view-entries a.way', { hasText: strings['warehouse.dashboards.entry'] })).toHaveCount(1);
    await page.goto(`${address}#/warehouse-dashboard`);
    await expect(page).toHaveURL(/#\/$/);
    await expect(page.locator('ocu-home')).toHaveCount(1);
    await expect(view(page)).toHaveCount(0);
    expect(apartFromRefusals(problems)).toEqual([]);
  });
});
