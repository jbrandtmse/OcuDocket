import { existsSync } from 'node:fs';
import { join } from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { stackName } from './stack';
import {
  Detail,
  Entry,
  Envelope,
  Job,
  NAMED,
  PILL,
  PRESS_LIMIT_MS,
  Pressed,
  apartFromDrops,
  expectFinish,
  expectHidden,
  expectedFigures,
  fill,
  guideSwitch,
  guideWords,
  onFreshList,
  openHome,
  partSteps,
  partTwo,
  post,
  pressOpenIt,
  read,
  recordDuration,
  resetDir,
  setGuide,
  strings,
} from './guide-route';

// The guide's whole route on a used list, in Chromium at 1024 by 768, on the production build a ci/stack.sh stack serves: the list is
// made by the test itself, which approves stop buying through the API as the account after its own reset, so the guide names the next
// open item, the job "Remove expired stock". Part 1's Confirm (with the large-amount step), the decision log, the four task checks
// (task check 4 reads the expired-stock row changed) and the finish; and the same Confirm with the guide hidden. It runs only when
// OCD_SCREEN_STACK names a stack installed with steps 1 and 2a on (`ci/stack.sh up --env 'OCUDOCKET_STEPS=1 2a'`) and
// OCD_SCREEN_RESET_DIR names the stack's folder that holds reset.sh. Each test starts with the stack's reset.sh and ends with it, also
// on failure. The figures are the served ones, and the served raw values are held against expected/ (the remove expired stock file of
// the stack's dataset and as-of date); no figure is typed here.

/** Approves stop buying through the API with its recommended option, and returns the job the guide names next, as the strip serves it. */
async function useTheList(page: Page): Promise<Job> {
  const detail = (await read<Envelope<Detail>>(page, `ocudocket/api/v1/decisions/${NAMED}`)).data;
  const option = detail.options.find((candidate) => candidate.labels.includes('recommended'));
  if (option === undefined) throw new Error(`${NAMED} has no recommended option`);
  await post(page, `ocudocket/api/v1/decisions/${NAMED}/approve`, { optionId: option.id, amountShown: option.amount?.value ?? null });
  const jobs = (await read<Envelope<{ jobs: Job[] }>>(page, 'ocudocket/api/v1/strip')).data.jobs;
  const job = jobs.find((candidate) => candidate.kind === 'remove-expired-stock' && candidate.state === 'open');
  if (job === undefined) throw new Error('GET /v1/strip does not list remove-expired-stock open after stop buying was approved');
  return job;
}

const jobRow = (page: Page): Locator => page.locator('ocu-job-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') });

/** Checks step 1 on the used list: the line names the served job, and the one marker is on that job's row. */
async function expectStepOne(page: Page, job: Job): Promise<void> {
  await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(fill('guide-part-one.open.job', { title: job.title }));
  await expect(page.locator(PILL)).toHaveCount(1);
  await expect(jobRow(page)).toHaveCount(1);
  await expect(jobRow(page).locator('.title')).toContainText(job.title);
  await expect(partSteps(page, 0).nth(0)).toHaveAttribute('aria-current', 'step');
}

/**
 * Confirms the named job with its rows closed, agreeing to the amount, and checks it against what the API served: the dialog, and the
 * row's notice with the effect filled from the served values. With `hidden`, the guide's words are scanned for before the press and
 * once the notice shows.
 */
async function confirm(page: Page, job: Job, hidden: boolean): Promise<Pressed> {
  const figures = await expectedFigures(page, 'remove-expired-stock');
  if (job.amount === null || job.agreeLabel === null) throw new Error('the served job has no amount to agree to');
  expect(job.amount.value, 'the served amount is the one expected/ holds').toBe(figures['removed.value']);
  expect(job.agreeLabel, 'the served agree label carries the served amount').toContain(job.amount.text);
  if (hidden) await expectHidden(page);
  const row = page.locator('ocu-job-row', { hasText: job.title });
  const rows = row.locator('ocu-figure-rows.opened-rows');
  await expect(rows, 'the job has rows to open').toHaveCount(1);
  await expect(rows, 'Confirm is pressed with the rows closed').not.toHaveClass(/(^|\s)open(\s|$)/);
  const confirmButton = row.locator('ocu-button-secondary.side button');
  await expect(confirmButton).toHaveText(strings['strip.job.confirm']);
  await confirmButton.click();
  const dialog = page.locator('ocu-large-amount-step dialog');
  await expect(dialog).toBeVisible();
  await expect(dialog.locator('button')).toHaveText([strings['press.step.back'], job.agreeLabel]);
  await expect(dialog.locator('.amount')).toHaveText(job.amount.text);

  const answered = page.waitForResponse((response) => response.url().endsWith(`/v1/strip/${job.uid}/confirm`) && response.request().method() === 'POST', { timeout: PRESS_LIMIT_MS });
  answered.catch(() => undefined);
  await dialog.locator('ocu-button-primary button').click();
  const notice = row.locator('ocu-confirm-notice ocu-result-notice');
  await expect(notice).toBeVisible({ timeout: PRESS_LIMIT_MS });
  const response = await answered;
  expect(response.status()).toBe(200);
  const pressed = ((await response.json()) as { data: Pressed }).data;
  expect(pressed.outcome).toBe('applied');

  await expect(notice.locator('.lead')).toHaveText(strings['press.notice.done']);
  await expect(notice.locator('.sentence').first()).toHaveText(pressed.sentence);
  const [effect] = pressed.effect;
  expect(Number(effect.before.value), 'the effect starts from the units expected/ lists').toBe(Number(figures['listed.units']));
  expect(Number(effect.after.value), 'the effect ends at the units expected/ leaves').toBe(Number(figures['left-out.units']));
  await expect(notice.locator('.shown').first()).toHaveText(fill('press.notice.effect', { name: effect.name, before: effect.before.text, after: effect.after.text }));
  if (hidden) await expectHidden(page);
  return pressed;
}

test.describe('the guide\'s route from a used list, on a stack', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.skip(resetDir === '' || !existsSync(join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
  test.use({ viewport: { width: 1024, height: 768 } });

  test('the whole route: Confirm, the decision log, the four task checks and the finish', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      const job = await useTheList(page);
      await openHome(page, problems);
      const started = Date.now();

      await expectStepOne(page, job);
      const pressed = await confirm(page, job, false);
      const items = partSteps(page, 0);
      for (let at = 0; at < 3; at += 1) await expect(items.nth(at)).toHaveClass(/done/);
      await expect(items.nth(3)).toHaveAttribute('aria-current', 'step');
      await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['guide-part-one.log.next']);
      await pressOpenIt(page);
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
      const log = (await read<Envelope<Entry[]>>(page, 'ocudocket/api/v1/log')).data;
      expect(log.length, 'the log holds the approved decision and the confirmed job').toBe(2);
      expect(log[1].decision, 'the approval made before the job is the older entry: the newest is first').toBe(NAMED);
      await expect(page.locator('ocu-log-entry').first().locator('.head .title')).toHaveText(log[0].title);

      const checks = await partTwo(page, (task, row) => (task === 4 && row.checked === strings['warehouse.expired.name'] ? ['changed'] : ['matches', 'changed']));
      const expired = checks[3].rows.find((row) => row.checked === strings['warehouse.expired.name']);
      expect(expired?.mark, 'task check 4 reads the expired-stock row changed').toBe('changed');
      const [effect] = pressed.effect;
      await expectFinish(
        page,
        [fill('guide-part-one.finish.confirmed', { title: job.title, figure: effect.name, before: effect.before.text, after: effect.after.text }), strings['guide-part-one.finish.log-job']],
        checks,
      );
      recordDuration('used', started);
      expect(apartFromDrops(problems)).toEqual([]);
    });
  });

  test('with the guide hidden for Confirm, nothing of the guide shows, and shown again it goes on from the decision log', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      const job = await useTheList(page);
      await openHome(page, problems);
      await expectStepOne(page, job);

      expect((await guideWords(page)).length, 'the scan finds words while the guide is on').toBeGreaterThan(0);
      await setGuide(page, false);
      await expectHidden(page);
      await confirm(page, job, true);

      await setGuide(page, true);
      await expect(guideSwitch(page)).toHaveAttribute('aria-checked', 'true');
      const items = partSteps(page, 0);
      for (let at = 0; at < 3; at += 1) await expect(items.nth(at)).toHaveClass(/done/);
      await expect(items.nth(3)).toHaveAttribute('aria-current', 'step');
      await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['guide-part-one.log.next']);
      await pressOpenIt(page);
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
      await expect(items.nth(3)).toHaveClass(/done/);
      expect(apartFromDrops(problems)).toEqual([]);
    });
  });
});
