import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

import { expect, test } from '@playwright/test';

import { repositoryRoot, runCi } from '../tools/common.mjs';

// A local reset under an open screen, in Chromium: with the frame open on a view, `./reset.sh` runs in the stack's folder; during it
// the screen shows the failure notice with "Try again"; afterward the tab's tokens are refused (E-114), so the sign-in shows with the
// session-ended notice; and after the reader signs in again the same address opens, loaded again, with banner 2 once. It runs only
// when OCD_SCREEN_RESET_DIR names a stack's folder that holds reset.sh, and it restores only that folder. It reads OCD_SCREEN_URL
// and the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed.
const address = process.env['OCD_SCREEN_URL'] ?? '';
const user = process.env['OCD_SCREEN_USER'] ?? '';
const password = process.env['OCD_SCREEN_PASSWORD'] ?? '';
const resetDir = process.env['OCD_SCREEN_RESET_DIR'] ?? '';
const root = repositoryRoot(process.cwd());
// The catalogs' texts from the catalog classes (ci/catalogs.py dump): the install tier runs this file in a checkout where the generators
// have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

test.describe('a reset under an open screen', () => {
  test.skip(resetDir === '' || !fs.existsSync(path.join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
  test.setTimeout(240_000);

  test('shows the failure notice during the reset, the sign-in with the session-ended notice after it, and the same address with banner 2 after a new sign-in', async ({ page }) => {
    if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
    const problems: string[] = [];
    page.on('pageerror', (error) => problems.push(`page error: ${error.message}`));
    page.on('console', (message) => {
      if (message.type() === 'error') problems.push(`console error: ${message.text()}`);
    });

    const signIn = async (): Promise<void> => {
      await page.locator('#ocu-sign-in-name').fill(user);
      await page.locator('#ocu-sign-in-password').fill(password);
      await page.locator('ocu-sign-in ocu-button-primary button').click();
      await page.locator('ocu-app-header .readout').waitFor();
    };

    await page.goto(`${address}#/`);
    await page.locator('ocu-sign-in form').waitFor();
    await signIn();
    await expect(page.locator('ocu-banner')).toHaveCount(0);
    const open = await page.evaluate(() => location.hash);

    const reset = new Promise<void>((resolve, reject) => {
      execFile('bash', ['./reset.sh'], { cwd: resetDir, timeout: 200_000, maxBuffer: 64 * 1024 * 1024 }, (error) => (error ? reject(error) : resolve()));
    });
    reset.catch(() => undefined);
    try {
      await expect(page.locator('ocu-failure-notice')).toBeVisible({ timeout: 120_000 });
      await expect(page.locator('ocu-failure-notice button')).toHaveText(strings['shell.failure.try-again']);
    } finally {
      // A failed wait still lets ./reset.sh finish before the test ends, so the stack is never left in the middle of a restore.
      await reset.catch(() => undefined);
    }
    await reset;

    await expect(page.locator('ocu-sign-in ocu-result-notice')).toHaveText(strings['shell.sign-in.ended'], { timeout: 120_000 });
    expect(await page.evaluate(() => location.hash)).toBe(open);
    expect(await page.evaluate((key) => JSON.parse(sessionStorage.getItem(key) ?? 'null') as Record<string, unknown> | null, 'ocudocket.session')).toEqual({ resetNumber: expect.any(Number) });

    await signIn();
    await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.fresh']);
    expect(await page.evaluate(() => location.hash)).toBe(open);
    await expect(page.locator('ocu-root ocu-home')).toHaveCount(1);
    await page.reload();
    await page.locator('ocu-app-header .readout').waitFor();
    await expect(page.locator('ocu-banner')).toHaveCount(0);
    const noise = problems.filter((problem) => !/Failed to load resource: (net::ERR_\w+|the server responded with a status of (40[13]|50\d))/.test(problem));
    expect(noise).toEqual([]);
  });
});
