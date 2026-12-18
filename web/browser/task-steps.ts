import { Page, Response, expect } from '@playwright/test';

import { runCi } from '../tools/common.mjs';
import { root } from './stack';

// The steps of the guide that a spec completes by opening a task check from its way, on an opened home view: step 5 (task check 1, the
// supplier performance KPI), step 7 (task check 3, the humidity alerts) and step 8 (task check 4, the warehouse dashboard). Each opens the check from its way, waits for its table (the
// check has loaded, which is what completes the step; a check with no row still shows its table), waits until the strip shows the step
// done (or shows its finish), comes back to the home view, and answers whether the check counts as a match in
// the strip's checks line: it compared, has a row and no row differs. Before it judges whether its way exists it waits for the home view's
// ways to render (the view creates its slots only after their components have loaded), so a way that is late is not taken for a way that
// is absent. The words come from the catalog classes (ci/catalogs.py dump): the install tier runs the specs in a checkout where the generators have not run.

const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

export interface Check {
  task: number;
  compared: boolean;
  rows: Array<{ mark?: string }>;
}

/** A compared check with no rows has no data: it is no match here, and the strip's checks line counts it apart (guide.finish.checks-no-data). */
export const counts = (check: Check | undefined): boolean => check !== undefined && check.compared && check.rows.length > 0 && check.rows.every((row) => row.mark !== 'differs');

const get = (page: Page, suffix: string): Promise<Response> => page.waitForResponse((response) => response.url().endsWith(suffix) && response.request().method() === 'GET');

/** Slows the page's CPU by the factor OCD_SCREEN_CPU_RATE names (a number above 1, through the browser's CDP), to show a wait that a fast run hides. Off unless the variable is set. */
export async function throttleCpu(page: Page): Promise<void> {
  const rate = Number(process.env['OCD_SCREEN_CPU_RATE']);
  if (!(rate > 1)) return;
  const session = await page.context().newCDPSession(page);
  await session.send('Emulation.setCPUThrottlingRate', { rate });
}

/** Waits until the home view has rendered its ways: the first way link is visible. A home view with no way at all fails here. */
export async function waysShown(page: Page): Promise<void> {
  await expect(page.locator('ocu-task-ways a').first()).toBeVisible();
}

/** Waits until the guide strip shows the step with that catalog label done, or shows its finish (the strip then lists no steps). */
export async function stepDone(page: Page, label: string): Promise<void> {
  const done = page.locator('ocu-guide-strip li.step.done', { hasText: strings[label] });
  const finished = page.locator('ocu-guide-strip ocu-status-pill');
  await expect(done.or(finished).first(), `the strip shows "${strings[label]}" done`).toBeVisible();
}

/** Opens the way, waits for the view's table and goes home; the check is the one the answered call gives, or null when the rendered ways do not include it. */
async function complete(page: Page, label: string, view: string, suffix: string, pick: (body: unknown) => Check | undefined): Promise<boolean | null> {
  await waysShown(page);
  const way = page.locator('ocu-task-ways a', { hasText: strings[label] });
  if ((await way.count()) === 0) return null;
  const answered = get(page, suffix);
  await way.click();
  const body: unknown = await (await answered).json();
  await expect(page.locator(`${view} ocu-task-check-table`)).toBeVisible({ timeout: 30_000 });
  await stepDone(page, label);
  await page.evaluate(() => {
    location.hash = '#/';
  });
  await expect(page.locator('ocu-home')).toHaveCount(1);
  return counts(pick(body));
}

/** Completes guide step 5 on an opened home view, when the way "Supplier performance KPI" is there; null when it is not. */
export function completeStepFive(page: Page): Promise<boolean | null> {
  return complete(page, 'ontime.guide.label', 'ocu-on-time-check', '/v1/kpis/task-checks', (body) => (body as { data: Check[] }).data.find((found) => found.task === 1));
}

/** Completes guide step 7 on an opened home view, when the way "Humidity alerts" is there; null when it is not. */
export function completeStepSeven(page: Page): Promise<boolean | null> {
  return complete(page, 'humidity.guide.label', 'ocu-humidity-check', '/v1/humidity/task-check', (body) => (body as { data: { check: Check } }).data.check);
}

/** Completes guide step 8 on an opened home view, when the way "Warehouse dashboard" is there; null when it is not. */
export function completeStepEight(page: Page): Promise<boolean | null> {
  return complete(page, 'warehouse.guide.label', 'ocu-warehouse-check', '/v1/kpis/task-checks', (body) => (body as { data: Check[] }).data.find((found) => found.task === 4));
}
