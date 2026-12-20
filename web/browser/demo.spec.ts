import { Page, expect, test } from '@playwright/test';

import { repositoryRoot, runCi } from '../tools/common.mjs';
import { readSteps, restoreSteps, stackName, writeSteps } from './stack';
import { apartFromRefusals, watchProblems } from './watch';

// The online demo on an instance whose demo setting is on, in Chromium: "Enter the demo" signs in with the shared account of
// sign-in.json, a press by that account records the full name "Demo visitor" and moves the header's line from "10 minutes after a change" to a clock
// time, task check 2 shows the full command with the shared account "demo" and neither the service account nor the local one (U-63),
// and when the tab's sign-in ends the screen signs in again by itself. It runs only when OCD_SCREEN_DEMO is set, and reads
// OCD_SCREEN_URL (the screen's address with its trailing slash), and, for task check 2, OCD_SCREEN_STACK (the name of the stack). The test-only area zz-press must be on the instance: the install
// tier writes it into the copy it starts the instance from. The tests run in order on an instance that has had no counted press:
// the first reads "10 minutes after a change" and the second makes the first press.
const address = process.env['OCD_SCREEN_URL'] ?? '';
const SESSION_KEY = 'ocudocket.session';
const root = repositoryRoot(process.cwd());
// The catalogs' texts from the catalog classes (ci/catalogs.py dump): the install tier runs this file in a checkout where the
// generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

interface Watched {
  problems: string[];
  dialogs: number;
  responses: Array<{ path: string; status: number }>;
}

/** Listens to a page: its page errors, console errors, security policy violations, dialogs and every answer of the API. */
async function watch(page: Page): Promise<Watched> {
  const seen: Watched = { problems: [], dialogs: 0, responses: [] };
  await watchProblems(page, seen.problems, false);
  page.on('dialog', (dialog) => {
    seen.dialogs += 1;
    void dialog.dismiss();
  });
  page.on('response', (response) => seen.responses.push({ path: new URL(response.url()).pathname, status: response.status() }));
  await page.addInitScript(() => {
    // Whether the sign-in was ever on the page: a sign-in that shows for an instant is a sign-in the visitor saw.
    (window as unknown as { sawSignIn: boolean }).sawSignIn = false;
    new MutationObserver(() => {
      if (document.querySelector('ocu-sign-in form')) (window as unknown as { sawSignIn: boolean }).sawSignIn = true;
    }).observe(document, { childList: true, subtree: true });
  });
  return seen;
}

const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

/** Opens the screen with no token and presses "Enter the demo". */
async function enterTheDemo(page: Page): Promise<void> {
  await page.goto(`${address}#/`);
  await page.locator('ocu-sign-in form').waitFor();
  await expect(page.locator('ocu-sign-in ocu-button-primary button').first()).toHaveText(strings['shell.sign-in.enter-demo']);
  await page.locator('ocu-sign-in ocu-button-primary button').first().click();
  await page.locator('ocu-root ocu-home').waitFor({ state: 'attached' });
}

/** The access token the tab holds. */
const accessToken = (page: Page): Promise<string> =>
  page.evaluate((key) => {
    const held = JSON.parse(sessionStorage.getItem(key) ?? 'null') as { access?: string } | null;
    return held?.access ?? '';
  }, SESSION_KEY);

test.describe('the online demo', () => {
  test.describe.configure({ mode: 'serial' });
  test.skip(!process.env['OCD_SCREEN_DEMO'], 'OCD_SCREEN_DEMO is not set');
  test.beforeAll(() => {
    if (!address) throw new Error('OCD_SCREEN_URL is required: the address the stack printed');
  });
  test.setTimeout(120_000);

  test('Enter the demo opens the home view, and the header says the demo resets 10 minutes after a change', async ({ page }) => {
    const seen = await watch(page);
    await enterTheDemo(page);
    expect(new URL(page.url()).hash).toBe('#/');
    await expect(page.locator('ocu-root ocu-home')).toHaveCount(1);
    await expect(page.locator('ocu-app-header ocu-demo-reset-info')).toContainText(strings['shell.header.not-due']);
    expect(await accessToken(page)).not.toBe('');
    expect(seen.dialogs).toBe(0);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });

  test('a press by the visitor records Demo visitor, and the header shows a clock time instead of 10 minutes after a change', async ({ page, request }) => {
    const seen = await watch(page);
    await enterTheDemo(page);
    const info = page.locator('ocu-app-header ocu-demo-reset-info');
    await expect(info).toContainText(strings['shell.header.not-due']);
    const answer = await request.post(`${address}api/v1/zz-press/applied`, {
      headers: { Authorization: `Bearer ${await accessToken(page)}`, 'X-OcuDocket-Channel': 'screen' },
    });
    expect(answer.status()).toBe(200);
    const body = (await answer.json()) as { data: { who: string; outcome: string } };
    expect(body.data.who).toBe(strings['shell.demo.visitor-name']);
    expect(body.data.who).toBe('Demo visitor');
    expect(body.data.outcome).toBe('applied');
    await expect(info).not.toContainText(strings['shell.header.not-due'], { timeout: 10_000 });
    await expect(info).toContainText(/\d{1,2}:\d{2}/);
    expect(seen.dialogs).toBe(0);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });

  test('task check 2 shows the command with the shared account demo, and never the service account or the local account', async ({ page }) => {
    // Task check 2 needs step 1: the test switches it on for this stack, and puts the step list back, also after a failure.
    if (stackName === '') throw new Error('OCD_SCREEN_STACK is required: the name of the stack, to switch step 1 on for task check 2');
    const before = await readSteps();
    try {
      await writeSteps('0 1');
      const seen = await watch(page);
      await enterTheDemo(page);
      const file = page.waitForResponse((response) => response.url().endsWith('/sign-in.json'));
      await page.locator('ocu-task-ways a', { hasText: strings['lots.guide.label'] }).click();
      const served = (await (await file).json()) as { demo: boolean; name: string };
      const box = page.locator('ocu-next-expiring-check ocu-copy-box .code-box');
      await expect(box).toContainText('curl -s -u "demo:');
      const shown = words(await box.textContent());
      expect(served.demo).toBe(true);
      expect(served.name).toBe('demo');
      expect(shown.startsWith(`curl -s -u "${served.name}:`)).toBe(true);
      expect(shown).not.toContain('ocudocket_service');
      // The local account is `sam` (docs/readme/10-install.md), whether or not OCD_SCREEN_USER names an account (the install tier
      // sets none); the account the caller signs in with, when it is another one, is excluded too.
      const locals = new Set(['sam', process.env['OCD_SCREEN_USER'] ?? '']);
      locals.delete('');
      locals.delete(served.name);
      for (const local of locals) expect(shown, `the command shows the local account ${local}`).not.toContain(`"${local}:`);
      // The page's problems are not asserted here: with step 1 on and no declaration applied (a step 0 install), the KPI list answers 500.
      expect(seen.dialogs).toBe(0);
    } finally {
      await restoreSteps(before);
    }
    expect(await readSteps()).toEqual(before);
  });

  test('when the tab\'s sign-in ends, the screen signs in again from sign-in.json and never shows the sign-in', async ({ page, request }) => {
    const seen = await watch(page);
    await enterTheDemo(page);
    await page.evaluate(() => {
      (window as unknown as { sawSignIn: boolean }).sawSignIn = false;
    });
    const first = await accessToken(page);
    const out = await request.post(`${address}api/logout`, { headers: { Authorization: `Bearer ${first}` } });
    expect(out.status()).toBe(200);
    const from = seen.responses.length;
    // The next status read is refused; the shell asks for a new pair, is refused again, signs in with the file's account and
    // repeats the read.
    await expect
      .poll(
        () => {
          const after = seen.responses.slice(from).filter((response) => response.path.endsWith('/v1/status')).map((response) => response.status);
          const refused = after.indexOf(401);
          return refused >= 0 && after.slice(refused + 1).includes(200);
        },
        { timeout: 30_000 },
      )
      .toBe(true);
    await expect.poll(async () => (await accessToken(page)) !== '' && (await accessToken(page)) !== first, { timeout: 30_000 }).toBe(true);
    expect(seen.responses.slice(from).some((response) => response.path.endsWith('/login') && response.status === 200)).toBe(true);
    expect(await page.evaluate(() => (window as unknown as { sawSignIn: boolean }).sawSignIn)).toBe(false);
    await expect(page.locator('ocu-sign-in')).toHaveCount(0);
    await expect(page.locator('ocu-root ocu-home')).toHaveCount(1);
    expect(seen.dialogs).toBe(0);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });
});
