import { existsSync } from 'node:fs';
import { join } from 'node:path';

import { expect, test } from '@playwright/test';

import {
  Envelope,
  Job,
  NAMED,
  apartFromDrops,
  approveAsOther,
  expectResetUnderPage,
  listed,
  onFreshList,
  openHome,
  post,
  pressRecorded,
  productState,
  read,
  resetDir,
  resetNumber,
  rowsOf,
  sendApproveUnawaited,
  strings,
} from './guide-route';
import { quote, session, stackName } from './stack';

// What a reset leaves in the product, on a stack served with steps 1 and 2a on (`ci/stack.sh up --env 'OCUDOCKET_STEPS=1 2a'`), in
// Chromium at 1024 by 768. The test reads the product's state right after its own reset (issues, analyses, scenarios, the workflow
// tasks and the product's analyses that wait, the candidates and the recorded storm warning), then approves stop buying, confirms the
// job, has the product close the issue of the storm warning so that a reconcile fails it (cause product), and sends an Approve of the
// shipping rule that it does not wait for, once its press record is there without an outcome. It then runs reset.sh with the home view
// open and, after a new sign-in, reads the state again: it equals the first, every decision, job and warning is listed open with its
// capture-time issue, the warning is not failed and no Failed pill shows, the log is empty and the reset number moved by one. It prints
// how the Approve in flight ended, as in_flight_answer=<status> <outcome>, or in_flight_answer=dropped when it got no answer. It runs
// only when OCD_SCREEN_STACK names the stack and OCD_SCREEN_RESET_DIR names its folder that holds reset.sh. The decision's and the job's
// failed or withdrawn states need the test plug-ins that this stack lacks: ci/tier3/settled-reset.test.sh pins them.

const STRIP = 'ocudocket/api/v1/strip';
const IN_FLIGHT = 'shipping-rule__all';

test.describe('what a reset leaves in the product, on a stack', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.skip(resetDir === '' || !existsSync(join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
  test.use({ viewport: { width: 1024, height: 768 } });

  test('after a reset with the page open, the product holds what it held at the capture: a settled decision, a confirmed job, a failed warning and an Approve in flight are gone', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      // What the capture holds, read right after this test's own reset.
      const first = await productState();
      expect(rowsOf(first, 0), 'the product holds issues').toBeGreaterThan(0);
      expect(rowsOf(first, 5), 'the product holds candidates').toBeGreaterThan(0);
      expect(first.storm.state, 'the recorded storm warning is open at the capture').toBe('open');
      const before = await listed(page);
      const numberBefore = await resetNumber(page);
      expect((await read<Envelope<unknown[]>>(page, 'ocudocket/api/v1/log')).data, 'the log is empty at the capture').toEqual([]);

      // An approved decision and a confirmed job, through the API as the account.
      await approveAsOther(page, NAMED);
      const job = (await read<Envelope<{ jobs: Job[] }>>(page, STRIP)).data.jobs.find((candidate) => candidate.kind === 'remove-expired-stock' && candidate.state === 'open');
      if (job === undefined) throw new Error('GET /v1/strip does not list remove-expired-stock open after stop buying was approved');
      await post(page, `${STRIP}/${encodeURIComponent(job.uid)}/confirm`, { amountShown: job.amount?.value ?? null });
      expect((await read<Envelope<unknown[]>>(page, 'ocudocket/api/v1/log')).data.length, 'the log holds the decision and the job before the reset').toBeGreaterThan(0);

      // A storm warning the product no longer counts: its issue is closed, and the reconcile fails the record with the cause product.
      const [closed, sent] = await session([
        `Write !,"RES closed|",$System.Status.IsOK(##class(OcuDocket.Product.Issues).Close([(${quote(first.storm.issueUid)})]))`,
        'Set sc=##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Reconcile).%New(), .outcome, 120) Write !,"RES sent|",$Select($System.Status.IsOK(sc)&&$IsObject($Get(outcome)): outcome.Outcome, 1: "error")',
      ]);
      expect(closed, 'the product closed the storm warning\'s issue').toBe('closed|1');
      expect(sent, 'the reconcile was applied').toBe('sent|applied');
      const failed = (await read<Envelope<{ warnings: Array<{ uid: string; state: string; cause: string | null }> }>>(page, STRIP)).data.warnings.find((warning) => warning.uid === first.storm.uid);
      expect(failed?.state, 'the storm warning is failed').toBe('failed');
      expect(failed?.cause, 'the cause is the product').toBe('product');

      // The home view shows the Failed row, and an Approve is sent that nobody waits for.
      await openHome(page, problems);
      await expect(page.locator('ocu-warning-row ocu-status-pill', { hasText: strings['decision-list.pill.failed'] })).toHaveCount(1, { timeout: 60_000 });
      const inFlight = await sendApproveUnawaited(page, IN_FLIGHT);
      expect(await pressRecorded(IN_FLIGHT, 30), `the press of ${IN_FLIGHT} has no outcome yet when reset.sh starts`).toBe('');

      // The restart waits for the Approve in flight, so the outage the page sees can be shorter than the two reads the failure notice needs.
      await expectResetUnderPage(page, 'local', false);
      console.log(`in_flight_answer=${await inFlight.answered}`);

      // The product holds what it held at the capture.
      await expect.poll(async () => (await productState()).lines, { timeout: 120_000, intervals: [5000], message: 'the product\'s state after the reset equals the capture\'s' }).toEqual(first.lines);
      expect(await listed(page), 'every decision, job and warning is listed as at the capture, with its issue').toEqual(before);
      await expect(page.locator('ocu-warning-row').first()).toBeVisible({ timeout: 60_000 });
      await expect(page.locator('ocu-status-pill', { hasText: strings['decision-list.pill.failed'] })).toHaveCount(0);
      expect((await read<Envelope<unknown[]>>(page, 'ocudocket/api/v1/log')).data, 'the log is empty after the reset').toEqual([]);
      await page.evaluate(() => {
        location.hash = '#/log';
      });
      await expect(page.locator('ocu-decision-log ocu-empty-state')).toHaveText(strings['log.view.empty']);
      await expect(page.locator('ocu-log-entry')).toHaveCount(0);
      expect(await resetNumber(page), 'the reset number moved by one').toBe(numberBefore + 1);
      expect(apartFromDrops(problems)).toEqual([]);
    });
  });
});
