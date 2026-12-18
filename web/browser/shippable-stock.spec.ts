import fs from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { cells } from '../components/stub';
import { GRID_COLUMNS, gridSpans } from '../src/app/kpi/grid-spans';
import { runCi } from '../tools/common.mjs';
import { address, password, root, signIn, stackName, user } from './stack';
import { watchProblems } from './watch';

// The eighth KPI tile, shippable stock (Story 16.1), on a served instance in Chromium at 1024 by 768, in light and in dark. It runs
// only when OCD_SCREEN_STACK names a ci/stack.sh stack that was installed with OCUDOCKET_STEPS="1 2a" and has had nothing run after
// the install (or only a reset): the minimum days are 21, the as-of date is the install's own, and the cubes were built by the
// install's own recompute. It changes nothing on the stack. It signs in, opens the home view and asserts, from the page's own
// GET /v1/kpis answer: there are 8 tiles and the 8th is "Shippable stock" with the figure from expected/ beside "units" (the figure is the
// API's, which the tier 2 script ci/tier2/shippable-stock.test.sh checks against expected/), the muted line "Minimum days: 21" and
// the "Definition" control, whose press opens the three catalog terms; and every row of the grid is full (the spans follow the span
// rule and add up to the three columns on every row), so that no cell is empty. It reads OCD_SCREEN_URL (with its trailing slash)
// and the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed. The catalogs' texts come from the catalog
// classes (ci/catalogs.py dump), because the install tier runs this file in a checkout where the generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

const ID = 'OcuShippableUnits';

/** The engine's shippable units at 21 days on the default as-of date, from the reference file, as the tile writes them. */
const units = (JSON.parse(fs.readFileSync(path.join(root, 'expected', 'supplied', '2026-12-11', 'step-1-engine.json'), 'utf8')) as { figures: Record<string, number> }).figures['stock.shippable.21.units'];
const figure = units.toLocaleString('en-US');

interface Kpi {
  id: string;
  name: string;
  figure: { text: string; value: string };
  units: string;
  setting?: string;
  rows?: unknown[];
  definition: { counted: string; against: string; leftOut: string };
}

const HUMIDITY = 'OcuHumidity';
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

/** Opens the home view signed in and answers the `data` of the page's own GET /v1/kpis answer and the problems the page showed. */
async function openHome(page: Page): Promise<{ data: Kpi[]; problems: string[] }> {
  if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
  const problems: string[] = [];
  await watchProblems(page, problems, true);
  const answered = page.waitForResponse((response) => new URL(response.url()).pathname.endsWith('/v1/kpis') && response.request().method() === 'GET' && response.status() === 200);
  await page.goto(`${address}#/`);
  await signIn(page);
  const data = ((await (await answered).json()) as { data: Kpi[] }).data;
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  await page.locator('.grid > ocu-kpi-tile').first().waitFor();
  return { data, problems };
}

test.describe('the shippable stock tile on a stack installed with steps 1 and 2a', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 120_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  for (const scheme of ['light', 'dark'] as const) {
    test(`the 8th tile reads its name, figure, muted line and definition, and no cell of the grid is empty, in ${scheme} mode`, async ({ page }) => {
      await page.emulateMedia({ colorScheme: scheme });
      const { data, problems } = await openHome(page);
      expect(data).toHaveLength(8);
      expect(data[7].id).toBe(ID);
      const tiles = page.locator('.grid > ocu-kpi-tile');
      await expect(tiles).toHaveCount(8);
      const tile = tiles.nth(7);
      await expect(tile.locator(':scope > .name')).toHaveText(strings['shippable.kpi.name']);
      await expect(tile.locator(':scope > .name')).toHaveText('Shippable stock');
      const kpi = data[7];
      expect(kpi.figure).toEqual({ text: figure, value: String(units) });
      expect(kpi.units).toBe(strings['shippable.kpi.units']);
      await expect(tile.locator('.figure-line')).toHaveText(`${kpi.figure.text} ${kpi.units}`, { useInnerText: true });
      await expect(tile.locator(':scope > .setting')).toHaveText('Minimum days: 21');
      const button = tile.locator('ocu-in-place button');
      await expect(button).toHaveText(strings['kpis.tile.definition']);
      await button.click();
      const open = tile.locator('ocu-kpi-definition');
      await expect(open).toHaveCount(1);
      await expect(open.locator('dt')).toHaveText([strings['kpis.definition.counted'], strings['kpis.definition.against'], strings['kpis.definition.left-out']]);
      await expect(open.locator('dd')).toHaveText([strings['shippable.kpi.counted'], strings['shippable.kpi.against'], strings['shippable.kpi.left-out']]);
      expect(words(await tile.textContent())).not.toContain('%');
      // The spans follow the rule, and every row of the grid is full: no cell is empty (checked from the laid-out boxes).
      const places = await cells(page);
      expect(places.map((place) => place.span)).toEqual(
        gridSpans(
          data.map((item) => item.rows !== undefined),
          data.map((item) => item.id === HUMIDITY),
        ),
      );
      const filled = new Map<number, number>();
      for (const place of places) filled.set(place.top, (filled.get(place.top) ?? 0) + place.span);
      expect([...filled.values()].every((total) => total === GRID_COLUMNS)).toBe(true);
      expect(problems).toEqual([]);
    });
  }
});
