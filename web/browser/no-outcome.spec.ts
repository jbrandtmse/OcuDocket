import { APIResponse, Page, expect, test } from '@playwright/test';

import { repositoryRoot, runCi } from '../tools/common.mjs';
import { address, password, session, signIn, stackName, user } from './stack';

// A press answered 503 `no-outcome` on the production build a ci/stack.sh stack serves, reading the real API (Story 30.14, DW-757).
// It runs only when OCD_SCREEN_STACK names the stack of the install tier's --log case: step 2a on, and ApproveFlowTest.Stage(3, 1) run,
// so that the test decision zz-test-decision__zz-t02 waits to be decided. Two slow reconciles are queued ahead of the press
// (ApproveFlowTest.QueueSlowReconcile(2)), so that the Approve of the option `keep` is still queued when the press deadline passes.
// The page then shows the warning notice that says the outcome is not known yet, with Approve offered again; and, once the queued
// command has run and the decision reads settled, the approved line with the notice gone. The failure notice and its first sentence
// (shell.failure.message) must never show, from the press to the approved line (a MutationObserver in the page records the first
// time either stands). The API's 503 body names the code no-outcome, its message is the catalog's common.error.no-outcome, and the
// message holds no failure words (shell.failure.message), so that it never reads as failed (DW-805). The spec prints
// no_outcome_seconds= (from the press to the notice) and late_apply_seconds= (from the press to the approved line). It reads the
// API with the page's request context and never imports web/src/generated/: the notice, the failure words and the no-outcome
// message are named by their catalog keys and read from the catalog classes (ci/catalogs.py dump), as the install tier runs this
// file in a checkout where the generators have not run.
// OCD_SCREEN_URL has its trailing slash; the account is in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed.
const DECISION = 'zz-test-decision__zz-t02';
// A leave-as-is option: it changes no rows and never asks first.
const KEEP = 'keep';
const root = repositoryRoot(process.cwd());
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;
// The notice of a press with no known outcome, and the first sentence of the failure notice, as the screen shows them.
const NOTICE = strings['press.notice.no-outcome'];
const FAILURE_WORDS = strings['shell.failure.message'];
// The notice stands about 50 s after the press (the press deadline); the late apply follows once the slow reconciles have run.
const NOTICE_WITHIN_MS = 120_000;
const SETTLE_WITHIN_MS = 120_000;

/** The state of the decision as GET /v1/decisions/<uid> serves it to the account. */
async function stateOf(page: Page, uid: string): Promise<string> {
  const response: APIResponse = await page.request.get(new URL(`ocudocket/api/v1/decisions/${uid}`, new URL(address).origin + '/').toString(), {
    headers: { authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}` },
  });
  expect(response.status(), `GET /v1/decisions/${uid}`).toBe(200);
  return ((await response.json()) as { data: { state: string } }).data.state;
}

test.describe('a press answered 503 no-outcome on the real stack', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 300_000 });
  test.use({ viewport: { width: 1280, height: 900 } });

  test('DW-757: Approve queued behind two slow reconciles shows "not known yet", then the approved line, and never the failure notice', async ({ page }) => {
    if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
    if (!NOTICE || !FAILURE_WORDS || !strings['common.error.no-outcome']) throw new Error('the catalogs hold no press.notice.no-outcome, shell.failure.message or common.error.no-outcome');
    const state = await stateOf(page, DECISION);
    if (state !== 'open') throw new Error(`the decision ${DECISION} reads "${state}", not "open": the stack is not staged as the --log case stages it`);

    await page.goto(`${address}#/`);
    await signIn(page);
    await page.evaluate((to) => {
      window.location.hash = to;
    }, `#/decisions/${DECISION}`);
    await expect(page.locator('ocu-decision-detail')).toBeVisible();
    const block = page.locator('ocu-option-block').filter({ has: page.locator(`input[type="radio"][value="${KEEP}"]`) });
    await block.locator('.name').click();
    const approve = block.locator('ocu-button-primary button');
    await expect(approve).toBeVisible();

    const [...queued] = await session(['Do ##class(OcuDocket.Test.Tier3.Flow.ApproveFlowTest).QueueSlowReconcile(2)']);
    expect(queued.includes('queued ok'), `the slow reconciles were queued ("${queued.at(-1) ?? ''}")`).toBe(true);

    // A recorder in the page: whether the failure notice or its words have stood at any time since now.
    await page.evaluate((words) => {
      const state = { seen: false };
      (window as unknown as { ocuFailureSeen: typeof state }).ocuFailureSeen = state;
      const look = (): void => {
        if (document.querySelector('ocu-failure-notice') !== null || (document.body.textContent ?? '').includes(words)) state.seen = true;
      };
      look();
      new MutationObserver(look).observe(document.body, { subtree: true, childList: true, characterData: true, attributes: true });
    }, FAILURE_WORDS);
    const failureSeen = (): Promise<boolean> => page.evaluate(() => (window as unknown as { ocuFailureSeen: { seen: boolean } }).ocuFailureSeen.seen);

    const answered = page.waitForResponse((response) => response.url().endsWith(`/v1/decisions/${DECISION}/approve`) && response.request().method() === 'POST', { timeout: NOTICE_WITHIN_MS });
    const pressedAt = Date.now();
    await approve.click();

    const notice = block.locator('.actions ocu-result-notice');
    await expect(notice).toContainText(NOTICE, { timeout: NOTICE_WITHIN_MS });
    const noticeSeconds = (Date.now() - pressedAt) / 1000;
    const response = await answered;
    expect(response.status(), 'the Approve was answered 503').toBe(503);
    const body = (await response.json()) as { code: string; message: string };
    expect(body.code, 'the API names the code no-outcome').toBe('no-outcome');
    expect(body.message, "the API's message is the catalog's not-known-yet text").toBe(strings['common.error.no-outcome']);
    expect(body.message, "the API's message is not the failure notice's sentence").not.toContain(FAILURE_WORDS);
    await expect(notice).toHaveAttribute('data-tone', 'warning');
    await expect(page.locator('ocu-failure-notice')).toHaveCount(0);
    await expect(approve, 'Approve is offered again under the notice').toBeVisible();
    expect(await failureSeen(), 'the failure notice or its words showed before the notice').toBe(false);

    await expect(page.locator('ocu-decision-detail .approved-line')).toBeVisible({ timeout: SETTLE_WITHIN_MS });
    const lateSeconds = (Date.now() - pressedAt) / 1000;
    await expect(page.locator('ocu-decision-detail ocu-result-notice, ocu-decision-detail ocu-failure-notice')).toHaveCount(0);
    await expect(page.locator('ocu-decision-detail ocu-option-block ocu-button-primary')).toHaveCount(0);
    expect(await stateOf(page, DECISION), 'the decision reads settled').toBe('settled');
    expect(await failureSeen(), 'the failure notice or its words showed between the press and the approved line').toBe(false);

    console.log(`no_outcome_seconds=${noticeSeconds.toFixed(1)}`);
    console.log(`late_apply_seconds=${lateSeconds.toFixed(1)}`);
  });
});
