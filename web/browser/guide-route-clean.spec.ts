import { existsSync } from 'node:fs';
import { join } from 'node:path';

import { expect, test } from '@playwright/test';

import { stackName } from './stack';
import {
  Entry,
  Envelope,
  Figure,
  LIST,
  NAMED,
  PILL,
  apartFromDrops,
  approve,
  expectFinish,
  expectHidden,
  expectStepTwoLine,
  expectedFigures,
  fill,
  guideSwitch,
  guideWords,
  onFreshList,
  openHome,
  openMarked,
  partSteps,
  partTwo,
  pressOpenIt,
  read,
  recordDuration,
  resetDir,
  setGuide,
  strings,
} from './guide-route';

// The guide's whole route on a fresh list, in Chromium at 1024 by 768, on the production build a ci/stack.sh stack serves: Part 1's
// Approve (with the large-amount step), the decision log, the four task checks from the strip's "Open it", and the finish; and the
// same Approve with the guide hidden. It runs only when OCD_SCREEN_STACK names a stack installed with steps 1 and 2a on (`ci/stack.sh
// up --env 'OCUDOCKET_STEPS=1 2a'`, or a README tree installed with steps 1, 2a and more, with OCD_SCREEN_KINDS=all) and OCD_SCREEN_RESET_DIR names the stack's folder that holds reset.sh. Each test starts with the
// stack's reset.sh and ends with it, also on failure. The figures are the served ones, and the served raw values are held against
// expected/ (the stop buying and step 2a files of the stack's dataset and as-of date); no figure is typed here.

test.describe('the guide\'s route from a fresh list, on a stack', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.skip(resetDir === '' || !existsSync(join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
  test.use({ viewport: { width: 1024, height: 768 } });

  test('the whole route: Approve, the decision log, the four task checks and the finish', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      const status = await read<Envelope<{ features?: string[] }>>(page, 'ocudocket/api/v1/status');
      const list = (await read<Envelope<{ count: Figure; groups: Array<{ decisions: Array<{ uid: string; title: string }> }> }>>(page, LIST)).data;
      const engine = await expectedFigures(page, 'step-2a-engine');
      // On a README tree installed with more steps than 1 and 2a (OCD_SCREEN_KINDS=all, the README rehearsal) the count is the kinds of
      // the dataset's decision order that the status call lists; otherwise it is the kinds step 2a lists.
      const features = status.data.features ?? [];
      const kinds =
        process.env['OCD_SCREEN_KINDS'] === 'all'
          ? Object.keys(engine).filter((name) => /^decision-order\.[0-9]+$/.test(name) && features.includes(String(engine[name])))
          : String(engine['decision-order.step-2a.kinds']).split(' ');
      const named = list.groups.flatMap((group) => group.decisions).find((row) => row.uid === NAMED);
      if (named === undefined) throw new Error(`GET /v1/decisions does not list ${NAMED}`);

      await openHome(page, problems);
      const started = Date.now();

      // Clean arrival.
      await expect(page.locator('ocu-app-header .readout .type-body-strong').first()).toHaveText(status.asOfText);
      await expect(page.locator('ocu-decision-count h1')).toHaveText(list.count.text);
      expect(Number(list.count.value), 'the served count is the number of kinds expected/ lists').toBe(kinds.length);
      await page.locator('ocu-decision-row').first().waitFor();
      const first = await page.locator('ocu-decision-row').first().boundingBox();
      expect(first, 'the first row has a box').not.toBeNull();
      expect(first!.y + first!.height, 'the first row ends inside the viewport').toBeLessThanOrEqual(768);
      expect(await page.evaluate(() => window.scrollY)).toBe(0);
      const line = page.locator('ocu-guide-strip .next-words');
      await expect(line).toHaveText(strings['guide-part-one.open.first']);
      expect(strings['guide-part-one.open.first'], 'the Fixed line names the served title').toContain(named.title);
      await expect(page.locator(PILL)).toHaveCount(1);
      const marked = page.locator('ocu-decision-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') });
      await expect(marked.locator('.title .text')).toHaveText(named.title);

      // Part 1.
      const { detail } = await openMarked(page);
      await expectStepTwoLine(page, detail);
      const pressed = await approve(page, detail, false);
      const items = partSteps(page, 0);
      for (let at = 0; at < 3; at += 1) await expect(items.nth(at)).toHaveClass(/done/);
      await expect(items.nth(3)).toHaveAttribute('aria-current', 'step');
      await expect(line).toHaveText(strings['guide-part-one.log.next']);
      await pressOpenIt(page);
      await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/log');
      const log = (await read<Envelope<Entry[]>>(page, 'ocudocket/api/v1/log')).data;
      expect(log.length, 'the log holds the one entry').toBe(1);
      expect(log[0].decision, 'the first entry of the log is the approved decision').toBe(NAMED);
      await expect(page.locator('ocu-log-entry').first().locator('.head .title')).toHaveText(log[0].title);

      // Part 2 and the finish.
      const checks = await partTwo(page, () => ['matches']);
      const [effect] = pressed.effect;
      await expectFinish(
        page,
        [fill('guide-part-one.finish.approved', { title: detail.title, figure: effect.name, before: effect.before.text, after: effect.after.text }), strings['guide-part-one.finish.log-choice']],
        checks,
      );
      recordDuration('clean', started);
      expect(apartFromDrops(problems)).toEqual([]);
    });
  });

  test('with the guide hidden for Approve, nothing of the guide shows, and shown again it goes on from the decision log', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    await onFreshList(page, async () => {
      await openHome(page, problems);
      const { detail } = await openMarked(page);
      await expectStepTwoLine(page, detail);

      expect((await guideWords(page)).length, 'the scan finds words while the guide is on').toBeGreaterThan(0);
      await setGuide(page, false);
      await expectHidden(page);
      await expect(page.locator('ocu-decision-view')).toHaveCount(1);
      await approve(page, detail, true);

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
