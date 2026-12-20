import { existsSync } from 'node:fs';
import { join } from 'node:path';

import { Page, expect, test } from '@playwright/test';

import {
  Entry,
  Envelope,
  NAMED,
  PILL,
  Row,
  apartFromDrops,
  approve,
  expectFinish,
  expectResetUnderPage,
  expectStepTwoLine,
  fill,
  onFreshList,
  openMarked,
  partSteps,
  partTwo,
  pressOpenIt,
  read,
  resetDir,
  settleAll,
  strings,
  watchSignIn,
} from './guide-route';
import { address, stackName } from './stack';
import { watchProblems } from './watch';

// The guide's route on the demo setting, in Chromium at 1024 by 768, on the production build of a ci/stack.sh stack started with the demo
// setting and steps 1 and 2a on (`ci/stack.sh up --env OCUDOCKET_DEMO=1 --env 'OCUDOCKET_STEPS=1 2a'`). It runs only when OCD_SCREEN_DEMO is
// 1, OCD_SCREEN_STACK names the stack and OCD_SCREEN_RESET_DIR names its folder that holds reset.sh. OCD_SCREEN_USER and
// OCD_SCREEN_PASSWORD are the shared account `demo` and the password of the stack's sign-in.json, which are never printed, and the page
// signs in only by "Enter the demo". Each test starts with the stack's reset.sh and ends with it, also on failure. The first follows the
// route's Approve and the log, and settles the rest; the second presses nothing and reads the header's words, the recorded warning's
// last sentence and, at 1366 px, stop buying's opened lines; the third resets after the Approve with the page open and goes on to the
// finish.

const ROOM = /\d{1,2}:\d{2}/;
/** The rows of the To do and watch strip: with nothing open it still lists the confirmed jobs and the warnings. */
const STRIP_ROWS = 'ocu-todo-strip ocu-job-row, ocu-todo-strip ocu-warning-row';
const escaped = (text: string): string => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

/** Opens the screen with no token, presses "Enter the demo" and waits for the guide strip and, unless `rows` is false, the first decision row. */
async function enterTheDemo(page: Page, problems: string[], rows = true): Promise<void> {
  if (!address) throw new Error('OCD_SCREEN_URL is required: the address the stack printed');
  await watchProblems(page, problems, true);
  await watchSignIn(page);
  await page.goto(`${address}#/`);
  await page.locator('ocu-sign-in form').waitFor();
  const enter = page.locator('ocu-sign-in ocu-button-primary button').first();
  await expect(enter).toHaveText(strings['shell.sign-in.enter-demo']);
  await enter.click();
  await page.locator('ocu-guide-strip').waitFor();
  if (rows) await page.locator('ocu-decision-row').first().waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
}

const info = (page: Page) => page.locator('ocu-app-header ocu-demo-reset-info');

test.describe('the guide\'s route on the demo setting, on a stack', () => {
  test.skip(process.env['OCD_SCREEN_DEMO'] !== '1', 'OCD_SCREEN_DEMO is not 1');
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.skip(resetDir === '' || !existsSync(join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
  test.use({ viewport: { width: 1024, height: 768 } });

  test('Enter the demo, the route\'s Approve and the decision log by the shared account, and the line when everything is decided', async ({ page, browser }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      const list = (await read<Envelope<{ groups: Array<{ decisions: Row[] }> }>>(page, 'ocudocket/api/v1/decisions')).data;
      const named = list.groups.flatMap((group) => group.decisions).find((row) => row.uid === NAMED);
      if (named === undefined) throw new Error(`GET /v1/decisions does not list ${NAMED}`);
      await enterTheDemo(page, problems);

      // Fresh: the header's field, step 1 with its line and the one marker.
      await expect(info(page)).toHaveText(`${strings['shell.header.starts-fresh']} ${strings['shell.header.not-due']}`);
      await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['guide-part-one.open.first']);
      await expect(page.locator(PILL)).toHaveCount(1);
      await expect(page.locator('ocu-decision-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') }).locator('.title .text')).toHaveText(named.title);

      // The route's Approve: the field gives a clock time instead of "10 minutes after a change".
      const { detail } = await openMarked(page);
      await expectStepTwoLine(page, detail);
      await approve(page, detail, false);
      await expect(info(page)).toContainText(ROOM, { timeout: 30_000 });
      await expect(info(page)).not.toContainText(strings['shell.header.not-due']);

      // The decision log: the entry says who pressed and from where.
      await pressOpenIt(page);
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
      const log = (await read<Envelope<Entry[]>>(page, 'ocudocket/api/v1/log')).data;
      expect(log.length, 'the log holds the one entry').toBe(1);
      await expect(page.locator('ocu-log-entry').first()).toContainText(fill('log.by.screen', { who: strings['shell.demo.visitor-name'] }));

      // Everything decided: a new tab, whose guide starts at step 1, shows the demo's line with the "Demo resets" field. The first
      // tab has finished Part 1, so its line is Part 2's.
      await settleAll(page);
      const second = await browser.newPage({ viewport: { width: 1024, height: 768 } });
      const secondProblems: string[] = [];
      try {
        await enterTheDemo(second, secondProblems, false);
        await expect(second.locator('ocu-guide-strip .next-words')).toHaveText(new RegExp(`^${escaped(strings['guide-part-one.nothing.demo'])} ${escaped(strings['shell.header.starts-fresh'])} ${ROOM.source}`), { timeout: 60_000 });
        await expect(second.locator(STRIP_ROWS).first()).toBeVisible({ timeout: 60_000 });
        await expect(second.locator(PILL)).toHaveCount(0);
      } finally {
        await second.close();
      }
      expect(apartFromDrops(problems)).toEqual([]);
      expect(apartFromDrops(secondProblems), 'the second tab').toEqual([]);
    });
  });

  test('the header says Demo resets over 10 minutes after a change, the recorded warning ends with the one sentence that says it is a sample, and stop buying\'s opened lines keep every amount on one line at 1366 px', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      await enterTheDemo(page, problems);

      // The header, with nothing changed since the reset.
      await expect(info(page).locator('.label')).toHaveText('Demo resets');
      await expect(info(page).locator('.type-body-strong')).toHaveText('10 minutes after a change');

      // The recorded warning ends with the one catalog sentence that says it is a sample, whatever the live forecast holds.
      const expected = strings['strip.warning.sample'];
      const recorded = page.locator('ocu-todo-strip ocu-warning-row', { has: page.locator('.source') });
      await expect(recorded).toHaveCount(1);
      await expect(recorded.locator('.body > p.sample')).toHaveText(expected);
      expect(await recorded.locator('.body').evaluate((body) => (body.lastElementChild as Element).classList.contains('sample')), 'the sentence stands last in the body').toBe(true);
      await expect(page.locator('ocu-todo-strip .sample')).toHaveCount(1);

      // Stop buying's opened lines at 1366 px: every amount and count on one line, the table inside its box, no sideways scroll. Nothing is pressed.
      await page.setViewportSize({ width: 1366, height: 768 });
      await openMarked(page);
      await page.locator('ocu-decision-detail .rows-line button').first().click();
      const table = page.locator('ocu-decision-detail .rows-line table');
      await expect(table).toBeVisible();
      await expect(table.locator('tbody td.num .words').first()).toBeVisible();
      const numbers = await table.locator('tbody td.num .words').evaluateAll((all) =>
        all.map((words) => ({ text: (words.textContent ?? '').trim(), nowrap: getComputedStyle(words).whiteSpace, height: words.getBoundingClientRect().height, line: Number.parseFloat(getComputedStyle(words).lineHeight) })),
      );
      expect(numbers.length, 'the lines have numbers').toBeGreaterThan(0);
      for (const number of numbers) {
        expect(number.nowrap, `${number.text}: a number is not allowed to wrap`).toBe('nowrap');
        expect(number.height, `${number.text}: a number stands on one line`).toBeLessThanOrEqual(number.line * 1.5);
      }
      const fit = await table.evaluate((element) => {
        const box = element.closest('.box') as HTMLElement;
        return { overhang: element.getBoundingClientRect().right - box.getBoundingClientRect().right, clipped: box.scrollWidth - box.clientWidth };
      });
      expect(fit.overhang, 'the table ends inside its box').toBeLessThanOrEqual(0.5);
      expect(fit.clipped, 'nothing of the table is clipped').toBeLessThanOrEqual(0);
      expect(await page.evaluate(() => (document.scrollingElement?.scrollWidth ?? 0) <= document.documentElement.clientWidth), 'no sideways scroll').toBe(true);
      expect(apartFromDrops(problems)).toEqual([]);
    });
  });

  test('a reset after the Approve with the page open leaves the tab signed in, on the same view, with banner 2, and the finish says the list started fresh', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      await enterTheDemo(page, problems);
      const { detail } = await openMarked(page);
      await expectStepTwoLine(page, detail);
      const pressed = await approve(page, detail, false);

      await expectResetUnderPage(page, 'demo');

      // The same view, loaded again: stop buying is open again and the Approve's notice is gone. The steps are kept; the log is empty;
      // the finish reads the fresh list.
      await page.locator('ocu-home').waitFor();
      const again = (await read<Envelope<{ groups: Array<{ decisions: Row[] }> }>>(page, 'ocudocket/api/v1/decisions')).data;
      expect(again.groups.flatMap((group) => group.decisions).find((row) => row.uid === NAMED)?.state, 'the served list has the named decision open again').toBe('open');
      await expect(page.locator('ocu-approve-notice')).toHaveCount(0);
      const items = partSteps(page, 0);
      for (let at = 0; at < 3; at += 1) await expect(items.nth(at)).toHaveClass(/done/);
      await expect(items.nth(3)).toHaveAttribute('aria-current', 'step');
      await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['guide-part-one.log.next']);
      await pressOpenIt(page);
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
      await expect(page.locator('ocu-decision-log ocu-empty-state')).toHaveText(strings['log.view.empty']);
      await expect(page.locator('ocu-log-entry')).toHaveCount(0);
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
});
