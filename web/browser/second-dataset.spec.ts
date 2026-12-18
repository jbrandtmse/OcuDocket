import { APIResponse, Page, Response, expect, test } from '@playwright/test';

import { runCi } from '../tools/common.mjs';
import { address, password, root, signIn, user } from './stack';
import { apartFromRefusals, watchProblems } from './watch';

// The second dataset after an install with OCUDOCKET_DATASET=second (the install tier's --second case), in Chromium at 1024 by 768 on
// the production build the instance serves. It runs only when OCD_SCREEN_DATASET is `second`; the default run of the install tier
// skips it. It changes nothing on the instance. It reads OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER
// and OCD_SCREEN_PASSWORD, which are never printed. First test: signed in as the account, the header shows "Data as of", Friday,
// December 11, 2026 and the dataset `second`, and the decision list shows at least one decision, each with the title the API serves.
// Second test: with the guide on, each of the four task checks (the supplier performance KPI, the next-expiring lot, the humidity
// alerts and the warehouse dashboard) shows its figures, no mark, and the line of the other data verbatim (UX-DR95). Every response
// of both tests is below 500, and the page raises no error or policy violation. The catalogs' texts come from the catalog classes
// (ci/catalogs.py dump): the install tier runs this file in a checkout where the generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

/** UX-DR95, word for word: the line of a task check on other data. */
const OTHER_DATA = "The README's answers are for the supplied dataset as of Friday, December 11, 2026. This screen is on other data, so nothing is compared.";
const AS_OF_TEXT = 'Friday, December 11, 2026';

const CHECKS = [
  { name: 'task check 1', label: 'ontime.guide.label', view: 'ocu-on-time-check' },
  { name: 'task check 2', label: 'lots.guide.label', view: 'ocu-next-expiring-check' },
  { name: 'task check 3', label: 'humidity.guide.label', view: 'ocu-humidity-check' },
  { name: 'task check 4', label: 'warehouse.guide.label', view: 'ocu-warehouse-check' },
] as const;

interface Row {
  title: string;
}

/** The answer of a GET on the instance's API, signed in as the account. */
async function read<T>(page: Page, path: string): Promise<{ status: number; body: T }> {
  const response: APIResponse = await page.request.get(new URL(path.replace(/^\//, ''), new URL(address).origin + '/').toString(), {
    headers: { authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}` },
  });
  return { status: response.status(), body: (await response.json()) as T };
}

/** Opens the home view signed in, watching the page's problems and the status of every response. */
async function openHome(page: Page, problems: string[], statuses: number[]): Promise<void> {
  if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
  await watchProblems(page, problems, true);
  page.on('response', (response: Response) => statuses.push(response.status()));
  await page.goto(`${address}#/`);
  await signIn(page);
}

test.describe('the second dataset after an install with OCUDOCKET_DATASET=second', () => {
  test.skip(process.env['OCD_SCREEN_DATASET'] !== 'second', 'OCD_SCREEN_DATASET is not second');
  test.use({ viewport: { width: 1024, height: 768 } });

  test('the header shows the as-of date and the dataset second, and the decision list shows the served decisions', async ({ page }) => {
    test.setTimeout(180_000);
    const problems: string[] = [];
    const statuses: number[] = [];
    await openHome(page, problems, statuses);
    const readout = page.locator('ocu-app-header .readout');
    await expect(readout.locator('.label')).toHaveText('Data as of');
    await expect(readout.locator('.type-body-strong')).toHaveText(AS_OF_TEXT);
    await expect(readout.locator('.dataset')).toHaveText('second');

    const list = (await read<{ data: { groups: Array<{ decisions: Row[] }> } }>(page, 'ocudocket/api/v1/decisions')).body.data;
    const titles = list.groups.flatMap((group) => group.decisions.map((row) => row.title));
    expect(titles.length, 'the API lists at least one decision').toBeGreaterThan(0);
    for (const title of titles) expect(title.trim(), 'a served title').not.toBe('');
    await expect(page.locator('ocu-decision-row').first()).toBeVisible({ timeout: 30_000 });
    await expect(page.locator('ocu-decision-row .title .text')).toHaveText(titles);
    expect(statuses.filter((status) => status >= 500)).toEqual([]);
    expect(apartFromRefusals(problems)).toEqual([]);
  });

  test('each of the four task checks shows its figures, no mark and the other-data line verbatim', async ({ page }) => {
    test.setTimeout(240_000);
    const problems: string[] = [];
    const statuses: number[] = [];
    await openHome(page, problems, statuses);
    expect(strings['checks.task.other-data'].replace('{date}', AS_OF_TEXT), 'the catalog line is UX-DR95').toBe(OTHER_DATA);
    for (const check of CHECKS) {
      await expect(page.locator('ocu-task-ways a').first()).toBeVisible();
      const way = page.locator('ocu-task-ways a', { hasText: strings[check.label] });
      await expect(way, `${check.name}: the way is on the home view`).toHaveCount(1);
      await way.click();
      const view = page.locator(check.view);
      await expect(view).toHaveCount(1);
      // Task check 2 holds its table back until its example call has run.
      if (check.view === 'ocu-next-expiring-check') await view.locator('ocu-button-primary button').click();
      const table = view.locator('ocu-task-check-table');
      await expect(table.locator('.check').first(), `${check.name}: a row`).toBeVisible({ timeout: 30_000 });
      const rows = table.locator('.check');
      const count = await rows.count();
      for (let at = 0; at < count; at++) {
        await expect(rows.nth(at).locator('.checked'), `${check.name}: row ${at} names what it checks`).not.toHaveText('');
        await expect(rows.nth(at).locator('.answer').nth(1), `${check.name}: row ${at} shows its figure`).not.toHaveText('');
        await expect(rows.nth(at).locator('.answer').nth(0), `${check.name}: row ${at} has no README figure`).toHaveText('');
      }
      await expect(table.locator('ocu-status-pill'), `${check.name}: no mark`).toHaveCount(0);
      await expect(table.locator('.other').first(), `${check.name}: the other-data line`).toHaveText(OTHER_DATA);
      if (check.view === 'ocu-warehouse-check') {
        await expect(view.locator('p.line'), `${check.name}: the dashboard line, without the sentence that says this screen compares`).toHaveText(strings['warehouse.task.dashboard-line']);
      }
      await page.evaluate(() => {
        location.hash = '#/';
      });
      await expect(page.locator('ocu-home')).toHaveCount(1);
    }
    expect(statuses.filter((status) => status >= 500)).toEqual([]);
    expect(apartFromRefusals(problems)).toEqual([]);
  });
});
