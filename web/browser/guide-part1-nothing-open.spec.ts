import { existsSync } from 'node:fs';
import { join } from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { NAMED, PILL, Row, apartFromDrops, expectFinish, onFreshList, openHome, partTwo, read, resetDir, runReset, settleAll, strings, words } from './guide-route';
import { address, password, readSteps, restoreSteps, signIn, stackName, user } from './stack';
import { watchProblems } from './watch';

// Part 1's "nothing open" state on a served instance, in Chromium, on the production build a ci/stack.sh stack serves. It runs only
// when OCD_SCREEN_STACK names a stack installed with steps 1 and 2a on (`ci/stack.sh up --env 'OCUDOCKET_STEPS=1 2a'`) and
// OCD_SCREEN_RESET_DIR names the stack's folder that holds reset.sh, and OCD_SCREEN_URL points at it. It needs no fresh list: through
// the API, as the account, it settles every decision and every confirmable job that is open (the order's items; the pack-first list
// is not one), so that nothing in the guide's order is open. It then opens the home view and checks, against what the API serves,
// that the local install's line is the "Next" line, that no "Next step" pill shows, that Part 1's four labels are as they were, that
// "Open it" opens task check 1 and completes step 5, and that the page does not scroll sideways at 320 px. It then runs the stack's
// reset.sh with the page still open, signs in again, reads stop buying open on the fresh list, and checks that Part 1 is back at step
// 1 with the Fixed first line and the one pill on the stop buying row, with the guide's progress kept. The reset is also run when the
// test stops early, so that the stack is left fresh. The stack's own settings are untouched and the step list is read back as found.
// The account is in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed. The catalogs' texts come from the helper
// (guide-route.ts), which reads the catalog classes (ci/catalogs.py dump).
// A second test settles every item through the API on a fresh list and follows the guide to its finish: the line says the README resets
// the list, "Open it" opens the first task check not done, and the finish reads that no decision was open to try.

const PART_ONE_LABELS = ['guide-part-one.open.label', 'guide-part-one.read.label', 'guide-part-one.approve.label', 'guide-part-one.log.label'] as const;
const PROGRESS_KEY = 'ocudocket.guide.progress';

async function fits(page: Page, width: number): Promise<void> {
  const sizes = await page.evaluate(() => ({ scroll: document.documentElement.scrollWidth, client: document.documentElement.clientWidth }));
  expect(sizes.scroll, 'scrollWidth').toBeLessThanOrEqual(sizes.client);
  const ends = await page.locator('ocu-guide-strip, ocu-guide-strip *').evaluateAll((nodes) => nodes.map((node) => node.getBoundingClientRect().right));
  expect(Math.max(...ends), 'the widest right edge of the strip').toBeLessThanOrEqual(width + 0.5);
}

test.describe('Part 1 of the guide with nothing open, on a stack', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.skip(resetDir === '' || !existsSync(join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
  test.use({ viewport: { width: 1024, height: 768 } });

  test('says the README line, goes on to task check 1, and resumes at step 1 after a reset with the page open', async ({ page }) => {
    test.setTimeout(900_000);
    if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
    const problems: string[] = [];
    const found = await readSteps();
    let reset = false;
    try {
      await settleAll(page);

      await watchProblems(page, problems, true);
      await page.goto(`${address}#/`);
      await signIn(page);
      await page.evaluate(async () => {
        await document.fonts.ready;
      });
      const strip = page.locator('ocu-guide-strip');
      const line = strip.locator('.next-words');
      await expect(line).toHaveText(strings['guide-part-one.nothing.local'], { timeout: 60_000 });
      await expect(page.locator(PILL)).toHaveCount(0);
      const items = strip.locator('.part').first().locator('li.step');
      await expect(items).toHaveCount(4);
      for (const [at, key] of PART_ONE_LABELS.entries()) await expect(items.nth(at)).toContainText(strings[key]);
      for (let at = 0; at < 4; at += 1) await expect(items.nth(at)).not.toHaveClass(/done/);

      // "Open it" opens task check 1, the first task check not yet done, and the step is done when the check has loaded.
      await expect(strip.locator('.band > .row ocu-button-primary')).toHaveCount(1);
      await strip.locator('.band > .row ocu-button-primary button').click();
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/supplier-kpi');
      await page.locator('ocu-task-check-table').first().waitFor({ timeout: 60_000 });
      await page.evaluate(() => {
        location.hash = '#/';
      });
      await page.locator('ocu-home').waitFor();
      await expect(strip.locator('.next-words')).toHaveText(strings['guide-part-one.nothing.local']);
      const partTwo = strip.locator('.part').nth(1).locator('li.step');
      await expect(partTwo.first()).toHaveClass(/done/);
      const progress = await page.evaluate((key) => sessionStorage.getItem(key), PROGRESS_KEY);
      expect(progress, 'the guide kept the step it completed').not.toBeNull();

      await page.setViewportSize({ width: 320, height: 700 });
      await expect(line).toHaveText(strings['guide-part-one.nothing.local']);
      await fits(page, 320);
      await page.setViewportSize({ width: 1024, height: 768 });

      // A reset with the page open: the tab's tokens end, the sign-in shows, and the same view loads again after it.
      await runReset();
      reset = true;
      await expect(page.locator('ocu-sign-in ocu-result-notice')).toBeVisible({ timeout: 120_000 });
      await signIn(page);
      expect(await readSteps(), 'the step list is as the test found it').toEqual(found);
      const listed = (await read<{ data: { groups: Array<{ decisions: Row[] }> } }>(page, 'ocudocket/api/v1/decisions')).data.groups.flatMap((group) => group.decisions);
      const named = listed.find((row) => row.uid === NAMED && row.state === 'open');
      if (named === undefined) throw new Error(`after reset.sh, GET /v1/decisions does not list ${NAMED} open: start the stack with --env 'OCUDOCKET_STEPS=1 2a'`);
      await expect(line).toHaveText(strings['guide-part-one.open.first'], { timeout: 120_000 });
      await expect(page.locator(PILL)).toHaveCount(1);
      const marked = page.locator('ocu-decision-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') });
      await expect(marked.locator('.title .text')).toHaveText(named.title);
      await expect(items.nth(0)).toHaveAttribute('aria-current', 'step');
      expect(await page.evaluate((key) => sessionStorage.getItem(key), PROGRESS_KEY), 'the reset cleared nothing of the guide').toBe(progress);
      expect(words(await line.textContent())).toBe(strings['guide-part-one.open.first']);
    } finally {
      // The stack is left as it was found: the items settled above are open again after the reset.
      try {
        if (!reset) await runReset();
      } finally {
        await restoreSteps(found);
      }
    }
    expect(apartFromDrops(problems)).toEqual([]);
  });

  test('follows the guide to the finish with nothing open: the README line, the four task checks, and the finish that says no decision was open', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      await settleAll(page);
      await openHome(page, problems, false);
      const line = page.locator('ocu-guide-strip .next-words');
      await expect(line).toHaveText(strings['guide-part-one.nothing.local'], { timeout: 60_000 });
      await expect(page.locator('ocu-todo-strip ocu-job-row, ocu-todo-strip ocu-warning-row').first()).toBeVisible({ timeout: 60_000 });
      await expect(page.locator(PILL)).toHaveCount(0);
      const checks = await partTwo(page, () => ['matches', 'changed'], strings['guide-part-one.nothing.local']);
      await expectFinish(page, [strings['guide.finish.part-two']], checks);
      expect(apartFromDrops(problems)).toEqual([]);
    });
  });
});
