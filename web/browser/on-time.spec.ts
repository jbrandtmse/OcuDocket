import { readFileSync } from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { runCi } from '../tools/common.mjs';
import { address, password, root, session, signIn, stackName, user } from './stack';
import { apartFromRefusals, watchProblems } from './watch';

// The on-time tile and task check 1 on a fresh step 1 install, in Chromium at 1024 by 768, on the production build the instance
// serves. It runs only when OCD_SCREEN_STACK names a ci/stack.sh stack that was installed with step 1 on (OCUDOCKET_STEPS=1) and has
// had nothing run after the install (or only a reset): the cube OcuDocketOnTime was built by the install's own recompute. It
// changes nothing on the stack: it reads the install's dataset and as-of date and the suppliers in uid order through
// `ci/stack.sh session`, loads the engine owner's file expected/<dataset>/<as-of>/step-1-engine.json, signs in and opens the home
// view. First test: the grid tile named "On-time share by supplier" shows the muted line "Delivered shipments only, against the
// requested delivery date." and its six rows, in uid order, read "<name> <share>% <the counts text of the catalog filled with the
// on-time and the delivered count>" from that file; at the default as-of date one of them is "Golden Oven Bakery 63.7% (186 of
// 292)". Second test: the way "Supplier performance KPI" under "The four tasks" and strip step 5 with its Next line show on the
// home view, and "Open it" opens "#/supplier-kpi". Third test: task check 1 shows its title, its line and the heading of its table,
// then six rows that equal the page's own GET /v1/kpis/task-checks answer and the engine owner's file (at 2026-12-11 each row reads
// "<share>% <counts>" in both columns and "Matches the README"; on other data the other-data line, empty README cells and no pill),
// then the definition, open, with the KPI's name and the catalog's three terms; step 5 reads done. Fourth test: with the guide
// turned off the way, the strip and the view are gone and the tile stays. The page raises no error, warning or policy violation. It
// reads OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed.
// The catalogs' texts from the catalog classes (ci/catalogs.py dump): the install tier runs this file in a checkout where the
// generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

const fill = (template: string, count: string, total: string): string => template.replace('{count}', count).replace('{total}', total);
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

interface Install {
  dataset: string;
  asOf: string;
  /** [uid, name] in uid order. */
  suppliers: string[][];
  figures: Record<string, string | number>;
}

/** The install's dataset, as-of date and suppliers, and the engine owner's file of that dataset and date. */
async function readInstall(): Promise<Install> {
  const lines = await session([
    'Write !,"RES install ",##class(OcuDocket.Core.Config).Dataset(),"|",##class(OcuDocket.Core.Config).AsOf()',
    'Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, name FROM SC_Data.Supplier ORDER BY uid")',
    'While result.%Next() { Write !,"RES supplier ",result.%Get("uid"),"|",result.%Get("name") }',
  ]);
  const install = lines.find((line) => line.startsWith('install '))?.slice('install '.length) ?? '';
  const [dataset, asOf] = install.split('|');
  expect(dataset).toBeTruthy();
  expect(asOf).toMatch(/^\d{4}-\d{2}-\d{2}$/);
  const suppliers = lines.filter((line) => line.startsWith('supplier ')).map((line) => line.slice('supplier '.length).split('|'));
  expect(suppliers).toHaveLength(6);
  const figures = (JSON.parse(readFileSync(path.join(root, 'expected', dataset, asOf, 'step-1-engine.json'), 'utf8')) as { figures: Record<string, string | number> }).figures;
  return { dataset, asOf, suppliers, figures };
}

/** The text of a supplier's figures as the file gives them: "<share>% (<on time> of <delivered>)". */
function figureText(install: Install, uid: string): string {
  const key = `on-time.${uid.toLowerCase()}`;
  expect(install.figures[`${key}.share`], `${uid} has a share in the file`).toBeDefined();
  return `${String(install.figures[`${key}.share`])}% ${fill(strings['kpis.tile.counts'], String(install.figures[`${key}.on-time`]), String(install.figures[`${key}.delivered`]))}`;
}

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

const way = (page: Page) => page.locator('ocu-task-ways a', { hasText: strings['ontime.guide.label'] });
const stepFive = (page: Page) => page.locator('ocu-guide-strip li.step', { hasText: strings['ontime.guide.label'] });
const view = (page: Page) => page.locator('ocu-on-time-check');
const CHECKS = (response: { url(): string; request(): { method(): string } }): boolean => response.url().endsWith('/v1/kpis/task-checks') && response.request().method() === 'GET';

test.describe('the on-time tile and task check 1 on a fresh step 1 install', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.use({ viewport: { width: 1024, height: 768 } });

  test('six supplier rows equal the engine owner\'s file of the install\'s as-of date', async ({ page }) => {
    test.setTimeout(180_000);
    const install = await readInstall();
    const expected = install.suppliers.map(([uid, name]) => words(`${name} ${figureText(install, uid)}`));

    const problems: string[] = [];
    await openHome(page, problems);
    const tile = page.locator('.grid > ocu-kpi-tile').filter({ has: page.locator('.name', { hasText: 'On-time share by supplier' }) });
    await expect(tile).toHaveCount(1, { timeout: 30_000 });
    await expect(tile.locator(':scope > .name')).toHaveText('On-time share by supplier');
    await expect(tile.locator(':scope > .setting')).toHaveText('Delivered shipments only, against the requested delivery date.');
    await expect
      .poll(() => tile.locator('.row').evaluateAll((rows) => rows.map((row) => Array.from(row.children).map((cell) => (cell.textContent ?? '').replace(/\s+/g, ' ').trim()).join(' ').replace(/\s+/g, ' ').trim())), { timeout: 30_000 })
      .toEqual(expected);
    if (install.asOf === '2026-12-11') expect(expected).toContain('Golden Oven Bakery 63.7% (186 of 292)');
    expect(problems).toEqual([]);
  });

  test('the way and the strip hold "Supplier performance KPI" as step 5, and "Open it" opens the view', async ({ page }) => {
    test.setTimeout(180_000);
    const problems: string[] = [];
    await openHome(page, problems);
    await expect(page.locator('ocu-task-ways h2')).toHaveText(strings['checks.ways.heading']);
    await expect(way(page)).toHaveCount(1);
    await expect(way(page)).toHaveAttribute('href', '#/supplier-kpi');
    await expect(stepFive(page)).toHaveCount(1);
    await expect(stepFive(page).locator('.disc')).toHaveText('5');
    await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['ontime.guide.next']);
    await page.locator('ocu-guide-strip ocu-button-primary button', { hasText: strings['guide.strip.open'] }).click();
    await expect(view(page)).toHaveCount(1);
    await expect(page).toHaveURL(/#\/supplier-kpi$/);
    expect(apartFromRefusals(problems)).toEqual([]);
  });

  test('task check 1 shows six supplier rows equal to the API\'s answer and the engine owner\'s file, the definition open after them, and step 5 reads done', async ({ page }) => {
    test.setTimeout(180_000);
    const install = await readInstall();
    const problems: string[] = [];
    await openHome(page, problems);
    const answered = page.waitForResponse(CHECKS);
    await way(page).click();
    const body = (await (await answered).json()) as { data: Array<{ task: number; compared: boolean; notCompared?: string; rows: Array<{ checked: string; now: { text: string }; expected?: { text: string }; mark?: string }> }> };
    const check = body.data.find((found) => found.task === 1);
    expect(check, 'the API holds task check 1').toBeDefined();

    await expect(view(page)).toHaveCount(1);
    await expect(view(page).locator('h1')).toHaveText(strings['ontime.task.title']);
    await expect(view(page).locator('.blocks > p').first()).toHaveText(strings['ontime.task.asks']);
    await expect(view(page).locator('.head [role="columnheader"]')).toHaveText([strings['ontime.kpi.name'], strings['checks.table.readme'], strings['checks.table.now']]);
    const rows = view(page).locator('ocu-task-check-table .check');
    await expect(rows).toHaveCount(6, { timeout: 30_000 });
    const compares = install.dataset === 'supplied' && install.asOf === '2026-12-11';
    expect(check!.compared).toBe(compares);
    const want = install.suppliers.map(([uid, name]) => [name, compares ? figureText(install, uid) : '', figureText(install, uid)]);
    for (let at = 0; at < want.length; at++) {
      await expect(rows.nth(at).locator('[role="cell"]:not(.mark)')).toHaveText(want[at]);
      expect([check!.rows[at].checked, check!.rows[at].expected?.text ?? '', check!.rows[at].now.text], `the API's row ${at}`).toEqual(want[at]);
    }
    if (compares) {
      await expect(view(page).locator('ocu-task-check-table ocu-status-pill')).toHaveText(Array(6).fill(strings['checks.mark.matches']));
      await expect(view(page).locator('ocu-task-check-table .other')).toHaveCount(0);
    } else {
      expect(check!.notCompared, 'the API says nothing is compared').toBeTruthy();
      await expect(view(page).locator('ocu-task-check-table .other')).toHaveText(check!.notCompared as string);
      await expect(view(page).locator('ocu-task-check-table ocu-status-pill')).toHaveCount(0);
    }

    const definition = view(page).locator('ocu-kpi-definition');
    await expect(definition).toHaveCount(1);
    await expect(definition.locator('.name')).toHaveText(strings['ontime.kpi.name']);
    await expect(definition.locator('dt')).toHaveText([strings['kpis.definition.counted'], strings['kpis.definition.against'], strings['kpis.definition.left-out']]);
    await expect(definition.locator('dd')).toHaveText([strings['ontime.kpi.counted'], strings['ontime.kpi.against'], strings['ontime.kpi.left-out']]);
    const lastRow = await rows.last().boundingBox();
    const box = await definition.boundingBox();
    expect(lastRow).not.toBeNull();
    expect(box).not.toBeNull();
    expect(box!.y, 'the definition stands after the rows').toBeGreaterThanOrEqual(lastRow!.y + lastRow!.height - 1);
    await expect(definition.locator('dd').first()).toBeVisible();

    await expect(stepFive(page)).toHaveClass(/done/);
    await expect(stepFive(page).locator('.state-words')).toHaveText(strings['guide.state.done']);
    expect(apartFromRefusals(problems)).toEqual([]);
  });

  test('with the guide turned off the way, the strip and the view are gone, and the tile stays', async ({ page }) => {
    test.setTimeout(180_000);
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
    await expect(page.locator('.grid > ocu-kpi-tile').filter({ has: page.locator('.name', { hasText: 'On-time share by supplier' }) })).toHaveCount(1, { timeout: 30_000 });
    await page.goto(`${address}#/supplier-kpi`);
    await expect(page).toHaveURL(/#\/$/);
    await expect(page.locator('ocu-home')).toHaveCount(1);
    await expect(view(page)).toHaveCount(0);
    expect(apartFromRefusals(problems)).toEqual([]);
  });
});
