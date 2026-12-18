import { existsSync } from 'node:fs';
import { join } from 'node:path';

import { expect, test } from '@playwright/test';

import {
  Envelope,
  Figure,
  LIST,
  NAMED,
  PILL,
  Job,
  Row,
  apartFromDrops,
  approve,
  approveAsOther,
  expectFinish,
  expectResetUnderPage,
  expectStepTwoLine,
  fill,
  onFreshList,
  openHome,
  openMarked,
  partSteps,
  partTwo,
  pressOpenIt,
  read,
  resetDir,
  resetNumber,
  strings,
} from './guide-route';
import { stackName } from './stack';

// The guide's route across a reset with the page open, in Chromium at 1024 by 768, on the production build a ci/stack.sh stack serves:
// a local install (the sign-in shows after the restore: ruling U-22, addendum E-114). It runs only when OCD_SCREEN_STACK names a stack
// installed with steps 1 and 2a on (`ci/stack.sh up --env 'OCUDOCKET_STEPS=1 2a'`) and OCD_SCREEN_RESET_DIR names the stack's folder that
// holds reset.sh. Each test starts with the stack's reset.sh and ends with it, also on failure. The first test resets after the route's
// Approve, then has one status read answered 200 with no body (the page keeps its view, is not loaded again and logs no error), and
// follows the guide to its finish; the second resets in the opened decision and presses Approve after it; the third has another session
// approve the named decision while the page is on it. The figures and titles are the served ones.

const STRIP = 'ocudocket/api/v1/strip';
const STATUS = 'ocudocket/api/v1/status';
const VIEWPORT = { width: 1024, height: 768 };

test.describe('the guide\'s route across a reset with the page open, on a stack', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.skip(resetDir === '' || !existsSync(join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
  test.use({ viewport: VIEWPORT });

  test('a reset after the Approve keeps the guide on its step, opens the decision again and says on the finish that the list started fresh', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      await openHome(page, problems);
      const { detail } = await openMarked(page);
      await expectStepTwoLine(page, detail);
      const pressed = await approve(page, detail, false);
      const items = partSteps(page, 0);
      for (let at = 0; at < 3; at += 1) await expect(items.nth(at)).toHaveClass(/done/);
      await expect(items.nth(3)).toHaveAttribute('aria-current', 'step');
      const line = page.locator('ocu-guide-strip .next-words');
      await expect(line).toHaveText(strings['guide-part-one.log.next']);
      const numberBefore = await resetNumber(page);

      await expectResetUnderPage(page, 'local');

      // The same view, loaded again: the decision is open and the Approve's notice is gone.
      await page.locator('ocu-home').waitFor();
      const list = (await read<Envelope<{ count: Figure; groups: Array<{ decisions: Row[] }> }>>(page, LIST)).data;
      const named = list.groups.flatMap((group) => group.decisions).find((row) => row.uid === NAMED);
      expect(named?.state, 'the served list has the named decision open again').toBe('open');
      await expect(page.locator('ocu-decision-count h1')).toHaveText(list.count.text);
      await expect(page.locator('ocu-decision-row', { has: page.locator('.title .text', { hasText: named!.title }) })).toHaveCount(1);
      await expect(page.locator('ocu-approve-notice')).toHaveCount(0);
      expect(await resetNumber(page), 'the reset number moved by one').toBe(numberBefore + 1);

      // A status read answered 200 with no body, as a restart can answer one: the page is not loaded again, logs no error, keeps the
      // view and takes the next good answer.
      await page.evaluate(() => {
        (window as unknown as { notReloaded: boolean }).notReloaded = true;
      });
      let emptied = 0;
      const good = page.waitForResponse(async (response) => emptied > 0 && response.url().endsWith(STATUS) && response.status() === 200 && (await response.text()) !== '', { timeout: 60_000 });
      good.catch(() => undefined);
      await page.route(`**/${STATUS}`, (route) => {
        if (emptied > 0) return route.continue();
        emptied += 1;
        return route.fulfill({ status: 200, contentType: 'application/json', body: '' });
      });
      try {
        await good;
      } finally {
        await page.unroute(`**/${STATUS}`);
      }
      expect(emptied, 'one status read was answered with no body').toBe(1);
      expect(await page.evaluate(() => (window as unknown as { notReloaded?: boolean }).notReloaded), 'the page was not loaded again').toBe(true);
      await expect(page.locator('ocu-home')).toHaveCount(1);
      await expect(page.locator('ocu-failure-notice')).toHaveCount(0);
      expect(apartFromDrops(problems), 'no error after the status answer with no body').toEqual([]);

      // The guide keeps its step and its done steps.
      for (let at = 0; at < 3; at += 1) await expect(items.nth(at)).toHaveClass(/done/);
      await expect(items.nth(3)).toHaveAttribute('aria-current', 'step');
      await expect(line).toHaveText(strings['guide-part-one.log.next']);
      await pressOpenIt(page);
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
      await expect(page.locator('ocu-decision-log ocu-empty-state')).toHaveText(strings['log.view.empty']);
      await expect(page.locator('ocu-log-entry')).toHaveCount(0);
      await expect(items.nth(3)).toHaveClass(/done/);

      const checks = await partTwo(page, () => ['matches']);
      const [effect] = pressed.effect;
      await expectFinish(
        page,
        [fill('guide-part-one.finish.approved', { title: detail.title, figure: effect.name, before: effect.before.text, after: effect.after.text }), strings['guide-part-one.finish.fresh']],
        checks,
      );
      expect(apartFromDrops(problems)).toEqual([]);
    });
  });

  test('a reset in the opened decision names it again at step 2, and banner 2 goes at the next press', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      await openHome(page, problems);
      const { detail } = await openMarked(page);
      await expectStepTwoLine(page, detail);

      await expectResetUnderPage(page, 'local');

      // The same decision address, loaded again, with step 2 and its recorded line.
      await page.locator('ocu-decision-view').waitFor();
      await expect(page.locator('ocu-decision-view h1, ocu-decision-view h2').first()).toContainText(detail.title);
      await expectStepTwoLine(page, detail);
      await page.evaluate(() => {
        location.hash = '#/';
      });
      await page.locator('ocu-home').waitFor();
      await expect(page.locator(PILL)).toHaveCount(1);
      await expect(page.locator('ocu-decision-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') }).locator('.title .text')).toHaveText(detail.title);
      await expect(page.locator('ocu-banner')).toHaveCount(1);

      // Banner 2 stays while the reader looks, and goes with the next press.
      await openMarked(page);
      await expect(page.locator('ocu-banner')).toHaveCount(1);
      await approve(page, detail, false);
      await expect(page.locator('ocu-banner')).toHaveCount(0);
      await expect(partSteps(page, 0).nth(2)).toHaveClass(/done/);
      expect(apartFromDrops(problems)).toEqual([]);
    });
  });

  test('another session\'s Approve of the named decision gives the refusal on the home view and the guide names the next open item', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      await openHome(page, problems);
      const { detail } = await openMarked(page);
      await expectStepTwoLine(page, detail);

      // The screen learns nothing of the other session's press while its status reads are held.
      const held: Array<() => Promise<void>> = [];
      await page.route('**/ocudocket/api/v1/status', (route) => {
        held.push(() => route.continue());
        return Promise.resolve();
      });
      try {
        await approveAsOther(page, NAMED);
        const block = page.locator('ocu-option-block');
        await block.locator('input[type="radio"]:checked').waitFor();
        await block.locator('ocu-button-primary button').click();
        const dialog = page.locator('ocu-large-amount-step dialog');
        const notice = page.locator('ocu-approve-notice ocu-result-notice');
        await expect(notice.or(dialog)).toBeVisible();
        if (await dialog.isVisible()) await dialog.locator('ocu-button-primary button').click();
        await expect(notice).toHaveCount(1);
        await expect(notice).toHaveText(strings['common.error.not-open']);
        await expect(page.locator('ocu-home')).toHaveCount(1);
      } finally {
        await page.unroute('**/ocudocket/api/v1/status');
        for (const release of held) await release().catch(() => undefined);
      }

      // Step 2 is done and step 3 is current with its line as it was; the marker is on the next open item.
      const job = (await read<Envelope<{ jobs: Job[] }>>(page, STRIP)).data.jobs.find((candidate) => candidate.kind === 'remove-expired-stock' && candidate.state === 'open');
      if (job === undefined) throw new Error('GET /v1/strip does not list remove-expired-stock open after stop buying was approved');
      const items = partSteps(page, 0);
      await expect(items.nth(1)).toHaveClass(/done/);
      await expect(items.nth(2)).toHaveAttribute('aria-current', 'step');
      await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['guide-part-one.approve.approve']);
      await expect(page.locator(PILL)).toHaveCount(1, { timeout: 30_000 });
      const row = page.locator('ocu-job-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') });
      await expect(row).toHaveCount(1);
      await expect(row.locator('.title')).toContainText(job.title);
      expect(apartFromDrops(problems, true)).toEqual([]);
    });
  });
});
