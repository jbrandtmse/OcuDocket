import { expect, test } from '@playwright/test';

// The supplier report of Story 8.6, as a viewer with no account sees it, in Chromium at its configured size, on a ci/stack.sh stack that was
// started with --bi and step 1 (ci/install-tier/bi.sh runs it). It runs only when OCD_BI_URL names Superset's address (with its trailing
// slash); the case also gives OCD_BI_SUPPLIER, the supplier with the most late shipments, OCD_BI_LATE, its late count, and OCD_BI_SUPPLIERS,
// the number of suppliers with a late shipment, all read from expected/ and the instance, never typed here. It changes nothing. It pins that:
//  - the dashboard opens at /superset/dashboard/late-shipments/ with no sign-in form, shows its title, the filter Supplier and the three
//    chart titles, offers no way to edit, and no request of the page is answered with an error (so the anonymous role holds what the
//    page reads);
//  - the ranked chart drew one bar for each supplier, and picking the supplier in the filter and applying it narrows the weekly chart and
//    the table (both ask again, with the filter) and leaves the ranked chart alone (it asks nothing more, so all suppliers stay in it);
//  - the table then lists that many late shipments (OCD_BI_LATE), every row of that supplier, with the requested delivery date and the
//    delivery date written YYYY-MM-DD.

const base = process.env['OCD_BI_URL'] ?? '';
const supplier = process.env['OCD_BI_SUPPLIER'] ?? '';
const late = Number(process.env['OCD_BI_LATE'] ?? '');
const suppliers = Number(process.env['OCD_BI_SUPPLIERS'] ?? '');

const TITLES = ['Late shipments by supplier', 'Late shipments by week of delivery', 'Late shipments'];

interface Answer {
  slice: number;
  rows: number;
}

test.describe('the supplier report', () => {
  test.skip(!base, 'OCD_BI_URL is not set: the report is checked on a stack started with --bi');

  test('opens with no sign-in, read-only, and a picked supplier narrows the weekly chart and the table but not the ranked chart', async ({ page, request }) => {
    expect(supplier, 'OCD_BI_SUPPLIER').not.toBe('');
    expect(late, 'OCD_BI_LATE').toBeGreaterThan(0);
    expect(suppliers, 'OCD_BI_SUPPLIERS').toBeGreaterThan(1);

    const refused: string[] = [];
    const answers: Answer[] = [];
    const pending: Promise<void>[] = [];
    page.on('response', (response) => {
      if (response.status() >= 400) refused.push(`${response.status()} ${new URL(response.url()).pathname}`);
      const url = new URL(response.url());
      const form = url.pathname === '/api/v1/chart/data' ? url.searchParams.get('form_data') : null;
      if (form !== null) {
        pending.push(
          response.json().then((body: { result?: { data?: unknown[] }[] }) => {
            answers.push({ slice: (JSON.parse(form) as { slice_id: number }).slice_id, rows: body.result?.[0]?.data?.length ?? -1 });
          }),
        );
      }
    });

    // The charts' ids, by title, as the viewer with no account reads them.
    const listed = await request.get(`${base}api/v1/dashboard/late-shipments/charts`);
    expect(listed.status()).toBe(200);
    const charts = ((await listed.json()) as { result: { id: number; slice_name: string }[] }).result;
    const idOf = (title: string): number => {
      const found = charts.find((chart) => chart.slice_name === title);
      if (!found) throw new Error(`the dashboard has no chart titled "${title}"`);
      return found.id;
    };
    const ranked = idOf(TITLES[0]);
    const weekly = idOf(TITLES[1]);
    const table = idOf(TITLES[2]);

    await page.goto(`${base}superset/dashboard/late-shipments/`, { waitUntil: 'networkidle' });
    await expect(page.locator('input[type="password"], input[name="username"]')).toHaveCount(0);
    await expect(page).toHaveTitle('Late supplier shipments');
    await expect(page.getByText('Late supplier shipments', { exact: true })).toBeVisible();
    await expect(page.locator('[data-test="slice-header"]')).toHaveText(TITLES);
    const bar = page.locator('[data-test="filter-bar"]');
    await expect(bar.getByText('Supplier', { exact: true })).toBeVisible();
    await expect(page.getByRole('button', { name: /edit dashboard/i })).toHaveCount(0);
    await expect(page.locator('[data-test="edit-dashboard-button"]')).toHaveCount(0);
    await expect(page.locator('table tbody tr').first()).toBeVisible();

    const first = (slice: number): Answer[] => answers.filter((answer) => answer.slice === slice);
    await expect
      .poll(async () => {
        await Promise.all(pending);
        return [first(ranked).length, first(weekly).length, first(table).length];
      }, { message: 'each chart answered once' })
      .toEqual([1, 1, 1]);
    expect(first(ranked).map((answer) => answer.rows), 'the ranked chart drew one bar for each supplier').toEqual([suppliers]);
    const before = answers.length;

    // Pick the supplier and apply the filter.
    await bar.locator('.ant-select').first().click();
    await page.locator('.ant-select-item-option', { hasText: supplier }).first().click();
    await page.keyboard.press('Escape');
    await bar.locator('[data-test="filter-bar__apply-button"]').click();
    await expect.poll(async () => {
      await Promise.all(pending);
      return answers.slice(before).map((answer) => answer.slice).sort();
    }).toEqual([weekly, table].sort());
    await page.waitForTimeout(1500);
    await Promise.all(pending);
    expect(answers.slice(before).filter((answer) => answer.slice === ranked), 'the ranked chart asks nothing more: all suppliers stay in it').toEqual([]);
    expect(first(ranked).map((answer) => answer.rows)).toEqual([suppliers]);

    // The table: every late shipment of the supplier, and no other. Show all rows at once.
    await page.locator('div.ant-select[aria-label="Show entries per page"]').click();
    await page.locator('.ant-select-item-option', { hasText: /^All$/ }).click();
    const rows = page.locator('table tbody tr');
    await expect(rows).toHaveCount(late);
    const names = new Set((await page.locator('table tbody tr td:first-child').allInnerTexts()).map((text) => text.trim()));
    expect([...names]).toEqual([supplier]);
    const dates = (await page.locator('table tbody tr td:nth-child(3), table tbody tr td:nth-child(4)').allInnerTexts()).map((text) => text.trim());
    expect(dates.length, 'two dates in each row').toBe(2 * late);
    expect(dates.filter((text) => !/^\d{4}-\d{2}-\d{2}$/.test(text)), 'the requested delivery date and the delivery date read YYYY-MM-DD').toEqual([]);
    expect(refused, 'requests the page made that were answered with an error').toEqual([]);
  });
});
