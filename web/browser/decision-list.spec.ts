import fs from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { box, contrastOf, designTokens, style } from '../components/stub';
import { runCi } from '../tools/common.mjs';
import { confirmAnswers, decisionAnswers, decisionLists, pressAnswers, readContract, rowsAnswers, stripAnswers } from '../tools/contract-examples.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { address, password, root, signIn, stackName, user } from './stack';
import { watchProblems } from './watch';

// The decision list on a served instance, in Chromium at 1024 by 768, in light and in dark. It runs only when OCD_SCREEN_STACK names a
// ci/stack.sh stack, the stack that OCD_SCREEN_URL points at. The spec serves the decisions harness of the gallery build (dist-gallery/,
// which `ng build --configuration gallery` writes; with a stack named, a missing build is a failure) and forwards the page's calls to
// the stack: the sign-in and the status come from the stack, the status with the harness's features added to its own (`decisions`
// and `strip`, which the server's own stories serve, so the stack may not list them yet, and those of the guide's test steps, which
// make the guide's strip 271 px at step 1), and GET /v1/decisions is answered from the contract's must-ship example, GET
// /v1/decisions/<uid> from its getDecision examples (the open decision for the first row, the settled one for the second), and GET
// /v1/strip and GET /v1/strip/<uid>/rows from the strip contract's fresh-must-ship example and its job's rows, which
// web/tools/contract-examples.mjs reads. The spec changes nothing on the stack. The page signs in through its real form. It
// checks the first view of the must-ship list with the guide on at step 1, with no banner and with the banner that says the list has
// started fresh (the status's reset number is raised in the answer the page receives), the contrast of every text, and the 44 px of
// each row, and that a row opens its decision: the title with the focus, the options, the contrast of every text of the decision
// and the 44 px of each block, of Approve and of the back link. It checks that "To do and watch" stands under the list with its job,
// list and warning rows, that "See the lots" opens the job's rows with one rows call, and the contrast of every text of the strip and
// the 44 px of its link and of Confirm. Confirm opens the step with the job's words and "Go back" sends nothing, and agreeing sends the strip contract's request once and shows the notice in the row with the confirmed pill, from the `withMoved` answer of confirmAnswers. The decision list, a decision and its rows are answered from the
// contract's examples, and so is Approve, from the `applied` example: the spec checks that "Go back" sends nothing, that agreeing sends the request the contract's example shows,
// once, and that the home view then shows the notice above the count with the "Changed" pill, with every text's contrast and the 44 px
// of the step's buttons. One more test (outside the light and dark loop) checks the announcement of a Confirm result for a job that
// has left the strip (U-192, DW-547): the Confirm is held, the strip then serves the job as gone (its answer and the status's state
// version are moved by the spec), and the answer, once released, is found in the strip's container region, the `role="status"` node that
// was the first child of `.rows` before the press, and in no other live region; the alone notice carries no role. Another such
// test (DW-40) checks the home notice that an Approve leaves: the root's main region (`main#ocu-main > ocu-status`), captured before
// the press, holds its words (the sentence, the spoken effect lines and the decisions left) after the Approve, the count slot's notice
// stands in no live region, and one live region holds the sentence. It reads OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are
// never printed. The catalogs' texts come from the catalog classes (ci/catalogs.py dump): the install tier runs this file in a checkout
// where the generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;
const lists = decisionLists(readContract('decisions'));
const answers = decisionAnswers(readContract('decisions'));
const rows = rowsAnswers(readContract('decisions'), readContract('strip'));
const presses = pressAnswers(readContract('decisions'));
const strips = stripAnswers(readContract('strip'));
const confirms = confirmAnswers(readContract('strip'));
const { px } = designTokens();

/** The features the harness needs listed: `decisions` and `strip` for the three slots, and the others for the guide's test steps. */
const FEATURES = ['status', 'decisions', 'strip', 'kpis', 'lots/next-expiring', 'humidity'];
const NEXT_UID = 'stop-buying__all';

/** The first row's bottom with the guide on at step 1, in the must-ship state (DESIGN's measured window with and without the banner). */
const MUST_SHIP_WINDOW = [696, 747];

let server: { url: string; close: () => Promise<void> };

test.describe('the decision list on a stack', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 120_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  test.beforeAll(async () => {
    test.setTimeout(300_000);
    const folder = path.resolve('dist-gallery');
    if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `node tools/generate.mjs && ng build --configuration gallery`');
    server = await serveDist(folder);
  });

  test.afterAll(async () => {
    await server?.close();
  });

  // A call the page still has in flight when a test ends is dropped, not reported as a failure of the route.
  test.afterEach(async ({ page }) => {
    await page.unrouteAll({ behavior: 'ignoreErrors' });
  });

  interface Seen {
    problems: string[];
    /** How many GET /v1/decisions the page made, and the uids of the GET /v1/decisions/<uid> it made. */
    listCalls: { count: number };
    decisionCalls: string[];
    /** The uids of the GET /v1/decisions/<uid>/rows it made. */
    rowsCalls: string[];
    /** The number of GET /v1/strip it made, and the uids of the GET /v1/strip/<uid>/rows. */
    stripCalls: { count: number };
    jobRowsCalls: string[];
    /** The reset number that the page's status answers add to the stack's own. */
    reset: { added: number };
    /** The bodies of the presses it made, which the spec answers from the contract's example and never forwards. */
    approveBodies: unknown[];
    /** The bodies of the Confirm presses it made, answered the same way. */
    confirmBodies: unknown[];
    /** The list the page's GET /v1/decisions gets. */
    list: { answer: unknown };
    /** The strip the page's GET /v1/strip gets. */
    strip: { answer: unknown };
    /** The text added to the status's state version, which makes the page read the strip again. */
    version: { suffix: string };
    /** While set, the Confirm route waits for it before it answers. */
    gate: { wait: Promise<void> | null };
  }

  /** Opens the decisions harness on the stack, signs in through the real form and waits for the list. */
  async function openList(page: Page): Promise<Seen> {
    if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
    const seen: Seen = { problems: [], listCalls: { count: 0 }, decisionCalls: [], rowsCalls: [], stripCalls: { count: 0 }, jobRowsCalls: [], reset: { added: 0 }, approveBodies: [], confirmBodies: [], list: { answer: lists.mustShip }, strip: { answer: strips.mustShip }, version: { suffix: '' }, gate: { wait: null } };
    await watchProblems(page, seen.problems, true);
    const origin = new URL(address).origin;
    await page.route(/\/ocudocket\/(?:api\/|sign-in\.json)/, async (route) => {
      const wanted = new URL(route.request().url());
      const response = await route.fetch({ url: `${origin}${wanted.pathname}${wanted.search}` });
      await route.fulfill({ response });
    });
    await page.route('**/ocudocket/api/v1/status', async (route) => {
      const wanted = new URL(route.request().url());
      const response = await route.fetch({ url: `${origin}${wanted.pathname}${wanted.search}` });
      if (response.status() !== 200) return route.fulfill({ response });
      const body = (await response.json()) as { stateVersion?: string; data: { features: string[]; resetNumber?: number } };
      body.data.features = [...new Set([...body.data.features, ...FEATURES])];
      if (typeof body.data.resetNumber === 'number') body.data.resetNumber += seen.reset.added;
      if (typeof body.stateVersion === 'string') body.stateVersion += seen.version.suffix;
      return route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify(body) });
    });
    await page.route('**/ocudocket/api/v1/decisions', (route) => {
      seen.listCalls.count += 1;
      return route.fulfill({ contentType: 'application/json', body: JSON.stringify(seen.list.answer) });
    });
    await page.route('**/ocudocket/api/v1/decisions/*', (route) => {
      const uid = decodeURIComponent(new URL(route.request().url()).pathname.split('/').pop() ?? '');
      seen.decisionCalls.push(uid);
      const answer = uid === answers.settled.data.uid ? answers.settled : answers.open;
      return route.fulfill({ contentType: 'application/json', body: JSON.stringify(answer) });
    });
    await page.route('**/ocudocket/api/v1/decisions/*/rows', (route) => {
      seen.rowsCalls.push(decodeURIComponent(new URL(route.request().url()).pathname.split('/').slice(-2)[0]));
      return route.fulfill({ contentType: 'application/json', body: JSON.stringify(rows.decisionRows) });
    });
    await page.route('**/ocudocket/api/v1/strip', (route) => {
      seen.stripCalls.count += 1;
      return route.fulfill({ contentType: 'application/json', body: JSON.stringify(seen.strip.answer) });
    });
    await page.route('**/ocudocket/api/v1/strip/*/rows', (route) => {
      seen.jobRowsCalls.push(decodeURIComponent(new URL(route.request().url()).pathname.split('/').slice(-2)[0]));
      return route.fulfill({ contentType: 'application/json', body: JSON.stringify(rows.jobRows) });
    });
    await page.route('**/ocudocket/api/v1/decisions/*/approve', (route) => {
      seen.approveBodies.push(route.request().postDataJSON());
      return route.fulfill({ contentType: 'application/json', body: JSON.stringify(presses.applied) });
    });
    await page.route('**/ocudocket/api/v1/strip/*/confirm', async (route) => {
      seen.confirmBodies.push(route.request().postDataJSON());
      if (seen.gate.wait) await seen.gate.wait;
      return route.fulfill({ contentType: 'application/json', body: JSON.stringify(confirms.withMoved) });
    });
    await page.goto(`${server.url}?decisions#/`);
    await signIn(page);
    await page.locator('ocu-decision-count h1').waitFor();
    await page.evaluate(async () => {
      await document.fonts.ready;
    });
    await page.evaluate((uid) => (window as unknown as { ocuNextStep: (uid: string | null) => void }).ocuNextStep(uid), NEXT_UID);
    await page.evaluate(() => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))));
    return seen;
  }

  for (const scheme of ['light', 'dark'] as const) {
    test.describe(`in ${scheme} mode`, () => {
      test.use({ colorScheme: scheme });

      test('the first view of the must-ship list, guide on at step 1: the as-of date, the count and the whole first row, with no banner and with banner 2', async ({ page }) => {
        const seen = await openList(page);
        expect(seen.listCalls.count).toBe(1);
        await expect(page.locator('ocu-decision-count h1')).toHaveText(lists.mustShip.data.count.text);
        await expect(page.locator('ocu-decision-count p')).toHaveText(strings['decision-list.count.line']);
        await expect(page.locator('ocu-deadline-group h2')).toHaveText(['Today', 'This week']);
        await expect(page.locator('ocu-deadline-group ocu-empty-state')).toHaveText(lists.mustShip.data.groups[0].empty);
        await expect(page.locator('ocu-decision-row .title .text')).toHaveText(['Stop buying parts that are already covered', 'Keep or relax the 3-week shipping rule']);
        expect((await box(page.locator('ocu-guide-strip'))).height).toBeCloseTo(271, 0);
        await expect(page.locator('ocu-banner')).toHaveCount(0);
        const first = page.locator('ocu-decision-row').first();
        const inView = async (): Promise<void> => {
          await expect(page.locator('ocu-app-header .readout .type-body-strong')).toBeInViewport({ ratio: 1 });
          await expect(page.locator('ocu-decision-count h1')).toBeInViewport({ ratio: 1 });
          await expect(first).toBeInViewport({ ratio: 1 });
          expect(await page.evaluate(() => window.scrollY)).toBe(0);
        };
        await inView();
        const plain = (await box(first)).bottom;
        expect(Math.abs(plain - MUST_SHIP_WINDOW[0]), `the first row ends at ${plain}`).toBeLessThanOrEqual(1);
        seen.reset.added = 1;
        await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.fresh'], { timeout: 15_000 });
        await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
        await inView();
        const withBanner = (await box(first)).bottom;
        expect(withBanner, `the first row ends at ${withBanner}`).toBeGreaterThan(plain);
        expect(withBanner).toBeLessThanOrEqual(MUST_SHIP_WINDOW[1] + 1);
        expect(seen.problems).toEqual([]);
      });

      test('every text of the count and the list has the contrast its size needs', async ({ page }) => {
        const seen = await openList(page);
        for (const selector of ['ocu-decision-count', 'ocu-decision-list']) {
          const found = await contrastOf(page, selector);
          expect(found.length, selector).toBeGreaterThan(0);
          for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        }
        expect(seen.problems).toEqual([]);
      });

      test('each row is a native button of at least 44 px that opens its decision', async ({ page }) => {
        const seen = await openList(page);
        const buttons = page.locator('ocu-decision-row button');
        expect(await buttons.count()).toBe(2);
        for (let at = 0; at < 2; at += 1) {
          expect(await buttons.nth(at).getAttribute('type')).toBe('button');
          expect((await box(buttons.nth(at))).height).toBeGreaterThanOrEqual(px('touch-min'));
          expect(await style(buttons.nth(at), 'min-height')).toEqual([`${px('touch-min')}px`]);
        }
        await buttons.nth(1).focus();
        await page.keyboard.press('Enter');
        await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/decisions/shipping-rule__all');
        await expect(page.locator('ocu-decision-view h1')).toHaveText('Keep or relax the 3-week shipping rule');
        expect(seen.problems).toEqual([]);
      });

      test('a row opens its decision from the contract\'s example: the title with the focus, the options, every text with its contrast and every target at least 44 px', async ({ page }) => {
        const seen = await openList(page);
        await page.locator('ocu-decision-row button').first().click();
        await expect.poll(() => page.evaluate(() => location.hash)).toBe('#/decisions/stop-buying__all');
        await expect(page.locator('ocu-decision-detail')).toBeVisible();
        expect(seen.decisionCalls).toEqual(['stop-buying__all']);
        const title = page.locator('ocu-decision-view h1');
        await expect(title).toHaveText('Stop buying parts that are already covered');
        await expect(title).toBeFocused();
        expect(await page.evaluate(() => window.scrollY)).toBe(0);
        await expect(page.locator('ocu-back-link')).toHaveText(strings['shell.view.home']);
        await expect(page.locator('ocu-decision-detail .money')).toHaveText('$343,457.50');
        await expect(page.locator('ocu-option-block .name')).toHaveText(answers.open.data.options.map((option: { name: string }) => option.name));
        await expect(page.locator('ocu-option-block input[type="radio"]')).toHaveCount(3);
        await expect(page.locator('ocu-option-block input[type="radio"]').first()).toBeChecked();
        await expect(page.locator('ocu-option-block ocu-button-primary button')).toHaveCount(1);
        for (const selector of ['ocu-decision-view h1', 'ocu-back-link', 'ocu-decision-detail']) {
          const found = await contrastOf(page, selector);
          expect(found.length, selector).toBeGreaterThan(0);
          for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        }
        const targets = [page.locator('ocu-back-link a'), page.locator('ocu-option-block ocu-button-primary button'), page.locator('ocu-decision-detail .rows-line button')];
        for (const target of targets) expect((await box(target)).height).toBeGreaterThanOrEqual(px('touch-min'));
        const blocks = page.locator('ocu-option-block .block');
        for (let at = 0; at < 3; at += 1) expect((await box(blocks.nth(at))).height).toBeGreaterThanOrEqual(px('touch-min'));
        expect(seen.problems).toEqual([]);
      });

      test('the rows link opens the contract\'s rows in place: the hide words, the table with its total first, every text with its contrast, the 44 px of the link, and a second press closes it', async ({ page }) => {
        const seen = await openList(page);
        await page.locator('ocu-decision-row button').first().click();
        await expect(page.locator('ocu-decision-detail')).toBeVisible();
        const link = page.locator('ocu-decision-detail .rows-line button');
        await expect(link).toHaveText('See the lines');
        expect(seen.rowsCalls).toEqual([]);
        await link.click();
        await expect(link).toHaveText('Hide the lines');
        await expect(link).toHaveAttribute('aria-expanded', 'true');
        const table = page.locator('ocu-decision-detail .rows-line table');
        await expect(table).toBeVisible();
        expect(seen.rowsCalls).toEqual(['stop-buying__all']);
        await expect(table.locator('thead th')).toHaveText(['Part', 'Units', 'Value']);
        await expect(table.locator('tbody tr').first().locator('th, td')).toHaveText(['172 lines', '48,640 units', '$343,457.50']);
        await expect(table.locator('tbody tr')).toHaveCount(3);
        await expect(page.locator('ocu-decision-detail .rows-line .as-of')).toHaveText(`Data as of ${rows.decisionRows.data.asOfText}`);
        const found = await contrastOf(page, 'ocu-decision-detail .rows-line');
        expect(found.length).toBeGreaterThan(0);
        for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        expect((await box(link)).height).toBeGreaterThanOrEqual(px('touch-min'));
        await link.click();
        await expect(table).toHaveCount(0);
        await expect(link).toHaveText('See the lines');
        await expect(link).toBeFocused();
        expect(seen.rowsCalls).toEqual(['stop-buying__all']);
        expect(seen.problems).toEqual([]);
      });

      test('"To do and watch" stands under the list with its three rows, "See the lots" opens the job\'s rows once, every text has its contrast, and the link and Confirm are at least 44 px', async ({ page }) => {
        const seen = await openList(page);
        await expect(page.locator('ocu-todo-strip h2')).toHaveText(strings['strip.todo.title']);
        const container = page.locator('ocu-todo-strip .rows');
        await expect(container.locator('> :not(ocu-status)')).toHaveCount(3);
        expect(seen.stripCalls.count).toBe(1);
        await expect(page.locator('ocu-job-row .title')).toHaveText(['Remove expired stock', 'Pack these lots first this week']);
        await expect(page.locator('ocu-warning-row .title')).toHaveText('Storm warning: high humidity for 14 hours, up to 93%.');
        expect((await box(page.locator('ocu-todo-strip h2'))).top).toBeGreaterThanOrEqual((await box(page.locator('ocu-decision-list .list'))).bottom);
        const job = page.locator('ocu-job-row').first();
        const link = job.locator('ocu-figure-link button');
        const confirm = job.locator('ocu-button-secondary.side button');
        await expect(link).toHaveText('See the lots');
        await expect(confirm).toHaveText(strings['strip.job.confirm']);
        for (const target of [link, confirm]) {
          const size = await box(target);
          expect(size.height).toBeGreaterThanOrEqual(px('touch-min'));
          expect(size.width).toBeGreaterThanOrEqual(px('touch-min'));
        }
        expect(seen.jobRowsCalls).toEqual([]);
        await link.click();
        await expect(job.locator('table')).toBeVisible();
        await expect(link).toHaveAttribute('aria-expanded', 'true');
        expect(seen.jobRowsCalls).toEqual(['remove-expired-stock__all']);
        await expect(job.locator('tbody tr').first().locator('th, td')).toHaveText(['7 lots', '', '3,325 units', '$19,302.50']);
        const found = await contrastOf(page, 'ocu-todo-strip');
        expect(found.length).toBeGreaterThan(0);
        for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        expect(seen.problems).toEqual([]);
      });

      test('Confirm opens the step with the contract\'s words, and "Go back" sends nothing', async ({ page }) => {
        const seen = await openList(page);
        const confirm = page.locator('ocu-job-row').first().locator('ocu-button-secondary.side button');
        await confirm.focus();
        await confirm.click();
        const dialog = page.locator('ocu-large-amount-step dialog');
        await expect(dialog).toBeVisible();
        expect(await dialog.evaluate((element) => element.matches(':modal'))).toBe(true);
        await expect(dialog.locator('.pills ocu-status-pill')).toHaveText(strings['strip.pill.job']);
        await expect(dialog.locator('.name')).toHaveText('Remove expired stock');
        await expect(dialog.locator('.amount')).toHaveText('$19,302.50');
        await expect(dialog.locator('.rule')).toHaveText(strings['press.step.rule']);
        await expect(dialog.locator('button')).toHaveText([strings['press.step.back'], 'Agree to remove $19,302.50']);
        for (const item of await contrastOf(page, 'ocu-large-amount-step dialog')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        for (let at = 0; at < 2; at += 1) expect((await box(dialog.locator('button').nth(at))).height).toBeGreaterThanOrEqual(px('touch-min'));
        await dialog.locator('ocu-button-secondary button').click();
        await expect(dialog).toHaveCount(0);
        await expect(confirm).toBeFocused();
        expect(seen.confirmBodies).toEqual([]);
        expect(seen.problems).toEqual([]);
      });

      test('agreeing sends the contract\'s Confirm request once, and the row shows the notice and the confirmed pill with every text\'s contrast', async ({ page }) => {
        const seen = await openList(page);
        const job = page.locator('ocu-job-row').first();
        await job.locator('ocu-button-secondary.side button').click();
        await page.locator('ocu-large-amount-step dialog ocu-button-primary button').click();
        const notice = job.locator('ocu-confirm-notice ocu-result-notice');
        await expect(notice).toBeVisible();
        expect(seen.confirmBodies).toEqual([readContract('strip').paths['/v1/strip/{uid}/confirm'].post.requestBody.content['application/json'].examples['expired-stock'].value]);
        await expect(notice.locator('.lead')).toHaveText(strings['press.notice.done']);
        await expect(notice.locator('.sentence').first()).toHaveText(confirms.withMoved.data.sentence);
        await expect(job.locator('.action-line .side')).toHaveText(strings['strip.pill.confirmed']);
        await expect(job.locator('ocu-button-secondary.side')).toHaveCount(0);
        expect((await box(notice)).bottom).toBeLessThanOrEqual((await box(job.locator('.action-line'))).top + 0.5);
        const found = await contrastOf(page, 'ocu-todo-strip');
        expect(found.length).toBeGreaterThan(0);
        for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        expect(seen.confirmBodies).toHaveLength(1);
        expect(seen.problems).toEqual([]);
      });

      test('Approve opens the step over the scrim with the contract\'s words, and "Go back" sends nothing', async ({ page }) => {
        const seen = await openList(page);
        await page.locator('ocu-decision-row button').first().click();
        await expect(page.locator('ocu-decision-detail')).toBeVisible();
        const approve = page.locator('ocu-option-block ocu-button-primary button');
        await approve.focus();
        await approve.click();
        const dialog = page.locator('ocu-large-amount-step dialog');
        await expect(dialog).toBeVisible();
        expect(await dialog.evaluate((element) => element.matches(':modal'))).toBe(true);
        await expect(dialog.locator('.pills ocu-status-pill')).toHaveText(strings['decision-list.row.recommended']);
        await expect(dialog.locator('.name')).toHaveText(answers.open.data.options[0].name);
        await expect(dialog.locator('.amount')).toHaveText('$343,457.50');
        await expect(dialog.locator('.rule')).toHaveText(strings['press.step.rule']);
        await expect(dialog.locator('button')).toHaveText([strings['press.step.back'], answers.open.data.options[0].agreeLabel]);
        for (const item of await contrastOf(page, 'ocu-large-amount-step dialog')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        for (let at = 0; at < 2; at += 1) expect((await box(dialog.locator('button').nth(at))).height).toBeGreaterThanOrEqual(px('touch-min'));
        await dialog.locator('ocu-button-secondary button').click();
        await expect(dialog).toHaveCount(0);
        await expect(approve).toBeFocused();
        expect((await box(approve)).height).toBeGreaterThanOrEqual(px('touch-min'));
        expect(seen.approveBodies).toEqual([]);
        expect(seen.problems).toEqual([]);
      });

      test('agreeing sends the contract\'s request once and opens the home view with the notice above the count and the "Changed" pill', async ({ page }) => {
        const seen = await openList(page);
        seen.list.answer = lists.oneDecision;
        await page.locator('ocu-decision-row button').first().click();
        await expect(page.locator('ocu-decision-detail')).toBeVisible();
        await page.locator('ocu-option-block ocu-button-primary button').click();
        await page.locator('ocu-large-amount-step dialog ocu-button-primary button').click();
        const notice = page.locator('ocu-approve-notice ocu-result-notice');
        await expect(notice).toBeVisible();
        await page.evaluate(() => (window as unknown as { ocuPlaced: () => Promise<void> }).ocuPlaced());
        expect(seen.approveBodies).toEqual([readContract('decisions').paths['/v1/decisions/{uid}/approve'].post.requestBody.content['application/json'].examples.cancel.value]);
        expect(await page.evaluate(() => window.scrollY)).toBe(0);
        await expect(notice.locator('.lead')).toHaveText(strings['press.notice.done']);
        await expect(notice.locator('.sentence').first()).toHaveText(presses.applied.data.sentence);
        await expect(page.locator('ocu-decision-count h1')).toHaveText('1 decision');
        await expect(page.locator('ocu-decision-count ocu-status-pill')).toHaveText(strings['kpis.tile.changed']);
        expect((await box(notice)).bottom).toBeLessThanOrEqual((await box(page.locator('ocu-decision-count h1'))).top);
        for (const selector of ['ocu-approve-notice', 'ocu-decision-count']) {
          const found = await contrastOf(page, selector);
          expect(found.length, selector).toBeGreaterThan(0);
          for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
        }
        await expect(page.locator('ocu-decision-row')).toHaveCount(1);
        expect(seen.problems).toEqual([]);
      });
    });
  }

  test('a Confirm result for a job that left during the call is announced by the container region that stood before the press, and by no other', async ({ page }) => {
    const seen = await openList(page);
    const sentence = confirms.withMoved.data.sentence as string;
    const container = page.locator('ocu-todo-strip .rows > ocu-status');
    const handle = await container.elementHandle();
    if (handle === null) throw new Error('no container region');
    expect(await handle.evaluate((element) => [element.getAttribute('role'), element.getAttribute('aria-live'), element.parentElement?.firstElementChild === element])).toEqual(['status', 'polite', true]);
    let release: () => void = () => undefined;
    seen.gate.wait = new Promise<void>((done) => {
      release = done;
    });
    await page.locator('ocu-job-row').first().locator('ocu-button-secondary.side button').click();
    await page.locator('ocu-large-amount-step dialog ocu-button-primary button').click();
    await expect(page.locator('ocu-job-row').first().locator('ocu-progress-line')).toBeVisible();
    seen.strip.answer = strips.jobLeft;
    seen.version.suffix = '-left';
    const alone = page.locator('ocu-todo-strip .rows > ocu-confirm-notice.alone');
    await expect(alone).toBeVisible({ timeout: 15_000 });
    await expect(page.locator('ocu-job-row')).toHaveCount(1);
    await expect(alone.locator('ocu-progress-line')).toBeVisible();
    expect((await handle.evaluate((element) => element.textContent ?? '')).trim()).toBe('');
    release();
    await expect(alone).toContainText(sentence);
    await expect.poll(() => handle.evaluate((element) => element.textContent ?? '')).toContain(sentence);
    const [moved] = confirms.withMoved.data.effect as { name: string; before: { text: string }; after: { text: string } }[];
    const effect = strings['press.notice.effect-spoken'].replace('{name}', moved.name).replace('{before}', moved.before.text).replace('{after}', moved.after.text);
    expect(await handle.evaluate((element) => element.textContent ?? '')).toContain(effect);
    expect((await box(container.locator('.spoken'))).width).toBeLessThanOrEqual(2);
    expect(await handle.evaluate((element) => [element.isConnected, element.parentElement?.firstElementChild === element, element.getAttribute('role')])).toEqual([true, true, 'status']);
    await expect(alone.locator('[role], [aria-live]')).toHaveCount(0);
    expect(await alone.evaluate((element) => element.hasAttribute('role') || element.hasAttribute('aria-live'))).toBe(false);
    expect(await page.evaluate((text) => Array.from(document.querySelectorAll('[role="status"], [aria-live]')).filter((region) => (region.textContent ?? '').includes(text)).length, sentence)).toBe(1);
    await expect(page.getByRole('status').filter({ hasText: sentence })).toHaveCount(1);
    expect(seen.confirmBodies).toHaveLength(1);
    expect(seen.problems).toEqual([]);
  });

  test('the home notice of an Approve is announced by the root\'s main region that stood before the press, and by no other', async ({ page }) => {
    const seen = await openList(page);
    seen.list.answer = lists.oneDecision;
    const sentence = presses.applied.data.sentence as string;
    const remaining = presses.applied.data.remaining as string;
    const region = page.locator('main#ocu-main > ocu-status');
    const handle = await region.elementHandle();
    if (handle === null) throw new Error('no main region');
    expect(await handle.evaluate((element) => [element.getAttribute('role'), element.getAttribute('aria-live'), (element.textContent ?? '').trim()])).toEqual(['status', 'polite', '']);
    await page.locator('ocu-decision-row button').first().click();
    await expect(page.locator('ocu-decision-detail')).toBeVisible();
    await page.locator('ocu-option-block ocu-button-primary button').click();
    await page.locator('ocu-large-amount-step dialog ocu-button-primary button').click();
    const notice = page.locator('ocu-decision-count ocu-approve-notice');
    await expect(notice).toBeVisible();
    await expect(notice).toContainText(sentence);
    await expect.poll(() => handle.evaluate((element) => element.textContent ?? '')).toContain(sentence);
    const [moved] = presses.applied.data.effect as { name: string; before: { text: string }; after: { text: string } }[];
    const effect = strings['press.notice.effect-spoken'].replace('{name}', moved.name).replace('{before}', moved.before.text).replace('{after}', moved.after.text);
    const spoken = await handle.evaluate((element) => element.querySelector('.spoken')?.textContent ?? '');
    expect(spoken).toContain(effect);
    expect(remaining).not.toBe('');
    expect(spoken).toContain(remaining);
    // The twin's words are the visible notice's text without its hidden lines, links and buttons (the lead included).
    const shown = await notice.evaluate((element) => {
      const copy = element.cloneNode(true) as Element;
      copy.querySelectorAll('[aria-hidden="true"], a, button, ocu-icon').forEach((part) => part.remove());
      return (copy.textContent ?? '').replace(/\s+/g, ' ').trim();
    });
    expect(spoken.replace(/\s+/g, ' ').trim()).toBe(shown);
    expect((await box(region.locator('.spoken'))).width).toBeLessThanOrEqual(2);
    expect(await handle.evaluate((element) => [element.isConnected, element.getAttribute('role')])).toEqual([true, 'status']);
    await expect(page.locator('ocu-decision-count').locator('[role="status"], [aria-live]')).toHaveCount(0);
    expect(await notice.evaluate((element) => element.closest('[role="status"], [aria-live]') === null)).toBe(true);
    expect(await page.evaluate((text) => Array.from(document.querySelectorAll('[role="status"], [aria-live]')).filter((live) => (live.textContent ?? '').includes(text)).length, sentence)).toBe(1);
    await expect(page.getByRole('status').filter({ hasText: sentence })).toHaveCount(1);
    expect(seen.approveBodies).toHaveLength(1);
    expect(seen.problems).toEqual([]);
  });
});
