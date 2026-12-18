import { APIResponse, Page, expect, test } from '@playwright/test';

import { address, password, stackName, user } from './stack';
import { watchProblems } from './watch';

// Epic 11's decision list, opened decision, rows and "To do and watch" strip on the production build the stack serves, reading the real
// decisions and strip API (Story 10.4) and nothing answered from the contract's examples. It runs only when OCD_SCREEN_STACK names a
// ci/stack.sh stack that holds the test decisions and job of the install tier's --decisions case (kinds zz-test-decision and
// zz-test-job, listed, with their plug-ins planted). The spec changes nothing on the stack. It reads OCD_SCREEN_URL (with its trailing
// slash) and the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed. The page signs in through its real form.
// It checks, against what the spec itself reads from GET /v1/decisions, GET /v1/strip and the rows paths they carry: the home view's
// count and every decision row's title; that the list is visible within 3,000 ms of the navigation to the home view (printed as
// decision_list_visible_ms=); that a row opens its decision with the served title and options; that "See the lines" has the served
// words, opens the served rows with their total first and then shows the served hide words; and that "To do and watch" shows the
// test job, whose link opens the served job rows with their served hide words.
const TEST_JOB = 'zz-test-job__all';
const BUDGET_MS = 3000;

interface Figure {
  text: string;
  value: string;
}
interface Link {
  label: string;
  hideLabel?: string;
  path: string;
}
interface Row {
  uid: string;
  title: string;
}
interface RowsAnswer {
  data: { asOfText: string; columns: string[]; rows: Array<{ kind: string; cells: Figure[]; note?: string }> };
}

const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

/** The answer of a GET on the stack's API, signed in as the account. */
async function read<T>(page: Page, path: string): Promise<{ status: number; body: T }> {
  const response: APIResponse = await page.request.get(new URL(path.replace(/^\//, ''), new URL(address).origin + '/').toString(), {
    headers: { authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}` },
  });
  return { status: response.status(), body: (await response.json()) as T };
}

test.describe('Epic 11 screens on the real decisions API', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 120_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  /** Opens the home view through the sign-in form, and answers the milliseconds from the press that signs in (the navigation to the home view) to the first decision row. */
  async function openHome(page: Page, problems: string[]): Promise<number> {
    if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
    await watchProblems(page, problems, true);
    await page.goto(`${address}#/`);
    await page.locator('ocu-sign-in form').waitFor();
    await page.locator('#ocu-sign-in-name').fill(user);
    await page.locator('#ocu-sign-in-password').fill(password);
    const started = Date.now();
    await page.locator('ocu-sign-in ocu-button-primary button').click();
    await page.locator('ocu-decision-row').first().waitFor({ timeout: BUDGET_MS });
    return Date.now() - started;
  }

  test('the home view shows the served count and the served decisions, and the list is visible within 3 s', async ({ page }) => {
    const problems: string[] = [];
    const list = (await read<{ data: { count: Figure; groups: Array<{ id: string; decisions: Row[] }> } }>(page, 'ocudocket/api/v1/decisions')).body.data;
    const elapsed = await openHome(page, problems);
    console.log(`decision_list_visible_ms=${elapsed}`);
    expect(elapsed, `the list was visible ${elapsed} ms after the sign-in`).toBeLessThanOrEqual(BUDGET_MS);
    await expect(page.locator('ocu-decision-count h1')).toHaveText(list.count.text);
    const titles = list.groups.flatMap((group) => group.decisions.map((row) => row.title));
    expect(titles.length).toBeGreaterThan(0);
    await expect(page.locator('ocu-decision-row .title .text')).toHaveText(titles);
    expect(problems).toEqual([]);
  });

  test('a row opens its decision with the served title and options, and its rows open with the served hide words', async ({ page }) => {
    const problems: string[] = [];
    const list = (await read<{ data: { groups: Array<{ decisions: Array<Row & { state: string }> }> } }>(page, 'ocudocket/api/v1/decisions')).body.data;
    const rows = list.groups.flatMap((group) => group.decisions);
    const first = rows.find((row) => row.uid.startsWith('zz-test-decision__') && row.state === 'open');
    if (!first) throw new Error('the list holds no open zz-test-decision');
    const place = rows.indexOf(first);
    const decision = (await read<{ data: { title: string; options: Array<{ name: string }>; rows: Link; weeks: { label: string; hideLabel?: string } } }>(page, `ocudocket/api/v1/decisions/${encodeURIComponent(first.uid)}`)).body.data;
    expect(decision.rows.hideLabel, 'the kind has the hide key').toBeTruthy();
    const served = (await read<RowsAnswer>(page, decision.rows.path)).body.data;
    expect(served.rows[0].kind).toBe('total');
    await openHome(page, problems);
    await page.locator('ocu-decision-row').nth(place).locator('button').first().click();
    await expect.poll(() => page.evaluate(() => location.hash)).toBe(`#/decisions/${encodeURIComponent(first.uid)}`);
    await expect(page.locator('ocu-decision-view h1')).toHaveText(decision.title);
    await expect(page.locator('ocu-option-block .name')).toHaveText(decision.options.map((option) => option.name));
    const link = page.locator('ocu-decision-detail .rows-line button').first();
    await expect(link).toHaveText(decision.rows.label);
    await link.click();
    await expect(link).toHaveText(decision.rows.hideLabel ?? '');
    const table = page.locator('ocu-decision-detail .rows-line table');
    await expect(table).toBeVisible();
    await expect(table.locator('thead th')).toHaveText(served.columns);
    expect(await table.locator('tbody tr').count(), 'a row for each served row, and the left-out row\'s note beside it').toBeGreaterThanOrEqual(served.rows.length);
    await expect(table.locator('tbody tr').first().locator('th, td')).toHaveText(served.rows[0].cells.map((cell) => cell.text));
    await expect(table.locator('tbody tr').nth(1).locator('th, td')).toHaveText(served.rows[1].cells.map((cell) => cell.text));
    await expect(page.locator('ocu-decision-detail .rows-line .as-of')).toHaveText(`Data as of ${served.asOfText}`);
    expect(words(await table.locator('tbody tr').last().innerText())).toContain(words(served.rows[served.rows.length - 1].note ?? ''));
    const weeks = page.locator('ocu-decision-detail .rows-line button').nth(1);
    expect(decision.weeks.hideLabel, 'the kind has the weeks hide key').toBeTruthy();
    await expect(weeks).toHaveText(decision.weeks.label);
    await weeks.click();
    await expect(weeks).toHaveText(decision.weeks.hideLabel ?? '');
    expect(problems).toEqual([]);
  });

  test('"To do and watch" shows the test job, and its link opens the served job rows with the served hide words', async ({ page }) => {
    const problems: string[] = [];
    const strip = (await read<{ data: { jobs: Array<{ uid: string; title: string; rows: Link | null }> } }>(page, 'ocudocket/api/v1/strip')).body.data;
    const job = strip.jobs.find((one) => one.uid === TEST_JOB);
    expect(job, `the strip holds ${TEST_JOB}`).toBeTruthy();
    expect(job?.rows?.hideLabel, 'the job has the hide key').toBeTruthy();
    const served = (await read<RowsAnswer>(page, job?.rows?.path ?? '')).body.data;
    expect(served.rows[0].kind).toBe('total');
    await openHome(page, problems);
    await expect(page.locator('ocu-todo-strip h2')).toBeVisible();
    // The row is found by the job's uid, through the rows region id its figure link names in aria-controls: another job may carry the same title.
    const row = page.locator('ocu-job-row').filter({ has: page.locator(`ocu-figure-link button[aria-controls="job-rows-${TEST_JOB}"]`) });
    await expect(row).toHaveCount(1);
    await expect(row).toBeVisible();
    await expect(row.locator('.title > span')).toHaveText(job?.title ?? '');
    const link = row.locator('ocu-figure-link button');
    await expect(link).toHaveText(job?.rows?.label ?? '');
    await link.click();
    await expect(link).toHaveText(job?.rows?.hideLabel ?? '');
    await expect(row.locator('table')).toBeVisible();
    expect(await row.locator('tbody tr').count(), 'a row for each served row').toBeGreaterThanOrEqual(served.rows.length);
    await expect(row.locator('tbody tr').first().locator('th, td')).toHaveText(served.rows[0].cells.map((cell) => cell.text));
    expect(problems).toEqual([]);
  });
});
