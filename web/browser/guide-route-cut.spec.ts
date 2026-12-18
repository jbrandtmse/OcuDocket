import { execFile } from 'node:child_process';
import { existsSync } from 'node:fs';
import { join } from 'node:path';

import { expect, test } from '@playwright/test';

import { apartFromDrops, onFreshList, openHome, resetDir, words } from './guide-route';
import { acknowledged, failedReads, root, session, stackName, waitForFailedReads } from './stack';

// The home view across a failed weather attempt, in Chromium at 1024 by 768, on a stack served with steps 1 and 2a on (`ci/stack.sh up
// --env 'OCUDOCKET_STEPS=1 2a'`) whose outbound network the test cuts (`ci/stack.sh cut`). It runs only when OCD_SCREEN_STACK names the
// stack and OCD_SCREEN_RESET_DIR names its folder that holds reset.sh, and it runs last on the stack: only a restart ends the cut, and the
// reset that closes the test is one. With the home view open the test sets the weather read to every minute, waits for one more failed
// read and for the strip's next answer after it, and checks that the To do and watch strip keeps its text and its rows, the guide's line
// stays and no failure notice shows. The closing reset puts the network and the setting back, and the test reads the setting as it found it.

const STRIP_CALL = '/v1/strip';

/** Cuts the stack's outbound network and requires the stack's own proof of it. */
function cutNetwork(): Promise<void> {
  return new Promise<void>((resolve, reject) => {
    execFile('bash', [join(root, 'ci', 'stack.sh'), 'cut', '--name', stackName], { timeout: 180_000, maxBuffer: 16 * 1024 * 1024 }, (error, stdout, stderr) => {
      if (error) reject(new Error(`the network could not be cut: ${error.message.split('\n')[0]}\n${stdout}\n${stderr}`));
      else if (!/^cut=1$/m.test(stdout)) reject(new Error(`the cut was not proven: ${stdout}`));
      else resolve();
    });
  });
}

/** The stack's weather read interval as the global holds it ('unset' when it holds none). */
async function minutesSet(): Promise<string> {
  const [line] = await session(['Write !,"RES minutes|",$Get(^OcuDocket.Config("weatherMinutes"),"unset")']);
  if (line === undefined || !/^minutes\|.+$/.test(line)) throw new Error('the weather read interval could not be read');
  return line;
}

test.describe('the home view across a failed weather attempt, on a stack with its network cut', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.skip(resetDir === '' || !existsSync(join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
  test.use({ viewport: { width: 1024, height: 768 } });

  test('keeps the strip, the guide\'s line and the page whole after one more failed read of the weather source', async ({ page }) => {
    test.setTimeout(900_000);
    const problems: string[] = [];
    let found = '';
    await onFreshList(page, async () => {
      found = await minutesSet();
      await openHome(page, problems);
      const strip = page.locator('ocu-todo-strip');
      const rows = page.locator('ocu-todo-strip ocu-job-row, ocu-todo-strip ocu-warning-row');
      const line = page.locator('ocu-guide-strip .next-words');
      await expect(strip).toHaveCount(1);
      await expect(rows.first()).toBeVisible();
      const stripBefore = words(await strip.textContent());
      const rowsBefore = await rows.count();
      const lineBefore = words(await line.textContent());
      expect(rowsBefore, 'the strip lists rows').toBeGreaterThan(0);

      await cutNetwork();
      await acknowledged(['Set ^OcuDocket.Config("weatherMinutes") = 1', 'Write !,"RES set"'], 'set');

      // One more failed attempt, and the strip's next answer after it.
      const failedBefore = await failedReads();
      await waitForFailedReads(failedBefore + 1, 180);
      await page.waitForResponse((response) => response.url().endsWith(STRIP_CALL) && response.request().method() === 'GET' && response.status() === 200, { timeout: 240_000 });
      await page.evaluate(() => new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done))));

      expect(words(await strip.textContent()), 'To do and watch is unchanged').toBe(stripBefore);
      expect(await rows.count(), 'the strip lists the same rows').toBe(rowsBefore);
      expect(words(await line.textContent()), 'the guide\'s line is unchanged').toBe(lineBefore);
      await expect(page.locator('ocu-failure-notice')).toHaveCount(0);
      expect(apartFromDrops(problems)).toEqual([]);
    });
    expect(await minutesSet(), 'the weather read interval is as the test found it').toBe(found);
  });
});
