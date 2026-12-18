import { Page, expect, test } from '@playwright/test';

import { runCi } from '../tools/common.mjs';
import { exampleParts } from '../tools/gen-examples.mjs';
import { acknowledged, address, password, readSteps, restoreSteps, root, signIn, stackName, user, writeSteps } from './stack';
import { completeStepEight, completeStepFive, completeStepSeven, throttleCpu } from './task-steps';
import { apartFromRefusals, watchProblems } from './watch';

// Task check 2 on a served instance, in Chromium at 1024 by 768, on the production build the instance serves. Its stack tests run only
// when OCD_SCREEN_STACK names a ci/stack.sh stack, the stack that OCD_SCREEN_URL points at; the step helpers' tests at the end of the
// file need no stack and run either way. It sets the step list ("0 1") and puts it
// back, also after a failure, then reads it back. Then, in order: the way "Next-expiring lot API" and the strip's step 6 show, "Open it"
// opens the view, and the Next line asks for the run; the view's lines stand in order, the box holds the address with the example's
// part and no link, and "Copy the address" puts exactly that address on the clipboard; the box is code text on the sunken ground
// with a line border, wraps without scrolling, and has the copy control beside it; with the call held 1.5 s the progress line shows
// within 1,000 ms; the shown sentence is the call's own, the row's texts are the check's own, its mark reads "Matches the README", step 6
// is done, the finish's checks line counts this check as one match of the present task steps (and task check 1 as one more when its
// answer matched, and task checks 3 and 4 as one more each when they matched: the run completes steps 7 and 8 too, which stand after step 6), and the full
// response holds the lot's uid; an aborted call shows the failure notice, keeps the button and leaves
// step 6 not done; the online demo's
// sign-in.json brings the full command, with the shared account "demo", in a box at least 7rem high that does not scroll; and turning the guide off closes the view
// and takes the way and the strip away. The example's part and the lot's uid are read from expected/ by the examples generator's
// reader, the words from the catalog classes (ci/catalogs.py dump): the install tier runs this file in a checkout where the
// generators have not run. Step 5 (task check 1, the supplier performance KPI) comes before step 6 in the strip, so the tests that
// read step 6 as the current step (the strip's Next line with "Open it", and the finish after the run) first complete step 5 with
// browser/task-steps.ts (task check 1 opened from its way, its table, the strip showing the step done): step 6 is then current (the shared surface of the two tasks). Those two
// tests first apply the loaded declarations and build their cubes (OcuDocket.Test.Product.KpiFixture.Declared, as KpiFixture.Load does
// for the other KPI specs), so that task check 1 answers on a stack whose install ran no step 1 work; the definitions and the built
// cubes stay on the stack. It reads OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER and
// OCD_SCREEN_PASSWORD, which are never printed. OCD_SCREEN_CPU_RATE, a number above 1, slows the browser's CPU by that factor
// (Chromium's CPU throttling, through the DevTools protocol) for every stack test; it is off by default, and it is how the run test is
// held under the slow runner it was seen failing on.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

/** The found case of the recorded engine answers, read by the examples generator's own reader (web/tools/gen-examples.mjs). */
function foundCase(): { part: string; uid: string } {
  const found = exampleParts(root) as Array<{ part: string; figures: Record<string, string> }>;
  if (found.length !== 1) throw new Error(`expected/ holds ${found.length} found cases, and the spec needs one`);
  return { part: found[0].part, uid: found[0].figures['next-expiring.found.uid'] };
}

const { part, uid } = foundCase();
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

/**
 * The strip's checks line as a pattern: the plain line (groups 1 and 2: the matches and the total of tasks) or the line that also
 * counts the checks with no data (groups 3 and 4, then the count of checks with no data).
 */
function checksLinePattern(): RegExp {
  const escape = (text: string): string => text.replace(/[.*+?^$()|[\]\\]/g, '\\$&');
  const plain = escape(strings['guide.finish.checks']).replace('{n}', '(\\d+)').replace('{total}', '(\\d+)');
  const withNone = escape(strings['guide.finish.checks-no-data']).replace('{n}', '(\\d+)').replace('{total}', '(\\d+)').replace('{none}', '\\d+');
  return new RegExp(`${plain}|${withNone}`);
}

const CALL = /\/ocudocket\/api\/v1\/lots\/next-expiring\?part=/;
const CHECK = '**/ocudocket/api/v1/lots/next-expiring/task-check';

let original: [string, string] | null = null;

interface Seen {
  problems: string[];
}

/** Opens the home view signed in, watching the page's problems. */
async function openHome(page: Page): Promise<Seen> {
  if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
  const seen: Seen = { problems: [] };
  await watchProblems(page, seen.problems, true);
  await page.goto(`${address}#/`);
  await signIn(page);
  return seen;
}

/** Applies the loaded declarations and builds their cubes on the stack, as the other KPI specs do, so that task check 1 can answer. */
async function declared(): Promise<void> {
  await acknowledged(
    ['Set sc = ##class(OcuDocket.Test.Product.KpiFixture).Declared()', 'Write !,"RES ",$Select(sc: "declared", 1: $SYSTEM.Status.GetErrorText(sc))'],
    'declared',
  );
}

/** Opens the home view, then task check 2 from the way, and waits for the view. */
async function openView(page: Page): Promise<Seen> {
  await writeSteps('0 1');
  const seen = await openHome(page);
  await page.locator('ocu-task-ways a', { hasText: strings['lots.guide.label'] }).click();
  await expect(page.locator('ocu-next-expiring-check')).toHaveCount(1);
  return seen;
}

const view = (page: Page) => page.locator('ocu-next-expiring-check');
const stepSix = (page: Page) => page.locator('ocu-guide-strip li.step', { hasText: strings['lots.guide.label'] });

test.describe('task check 2 on a stack', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 120_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  test.beforeEach(async ({ page }) => {
    await throttleCpu(page);
  });

  test.beforeAll(async () => {
    test.setTimeout(300_000);
    original = await readSteps();
  });

  test.afterAll(async () => {
    test.setTimeout(300_000);
    if (original === null) return;
    const found = original;
    await restoreSteps(found);
    // Read back: the step list is as the run found it.
    expect(await readSteps()).toEqual(found);
  });

  test('the way and the strip hold "Next-expiring lot API" as step 6, "Open it" opens the view, and the Next line asks for the run', async ({ page }) => {
    await writeSteps('0 1');
    await declared();
    const seen = await openHome(page);
    expect(await completeStepFive(page), `the way "${strings['ontime.guide.label']}" is on the home view`).not.toBeNull();
    const way = page.locator('ocu-task-ways a', { hasText: strings['lots.guide.label'] });
    await expect(way).toHaveCount(1);
    await expect(way).toHaveAttribute('href', '#/next-expiring-lot');
    await expect(stepSix(page)).toHaveCount(1);
    await expect(stepSix(page).locator('.disc')).toHaveText('6');
    await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['lots.guide.next']);
    await page.locator('ocu-guide-strip ocu-button-primary button', { hasText: strings['guide.strip.open'] }).click();
    await expect(view(page)).toHaveCount(1);
    await expect(page).toHaveURL(/#\/next-expiring-lot$/);
    await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['lots.guide.run']);
    await expect(page.locator('ocu-guide-strip ocu-button-primary')).toHaveCount(0);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });

  test('the view\'s lines stand in order, the box holds the address with the part and no link, and "Copy the address" copies exactly that address', async ({ page }) => {
    const seen = await openView(page);
    await page.context().grantPermissions(['clipboard-read', 'clipboard-write'], { origin: new URL(address).origin });
    const expectedAddress = `${new URL(address).origin}${strings['calls.next-expiring.path']}?${strings['calls.next-expiring.part']}=${part}`;
    // Retried until the view's bindings are in: the host element shows before its first change detection.
    await expect(view(page).locator('h1, .blocks > p, ocu-copy-box .code-box, ocu-copy-box button, .call .muted, ocu-button-primary button')).toHaveText([
      strings['lots.task.title'],
      strings['lots.task.contest'],
      strings['lots.task.request'],
      expectedAddress,
      strings['lots.task.copy-address'],
      strings['lots.task.refused'],
      strings['lots.task.run'],
    ]);
    await expect(view(page).locator('ocu-copy-box a')).toHaveCount(0);
    await view(page).locator('ocu-copy-box button').click();
    await expect(view(page).locator('ocu-copy-box button')).toHaveText(strings['lots.task.copied']);
    expect(await page.evaluate(() => navigator.clipboard.readText())).toBe(expectedAddress);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });

  test('(QA) the address box is code text on the sunken ground with a line border, wraps without scrolling, and the copy control sits beside it', async ({ page }) => {
    const seen = await openView(page);
    const box = view(page).locator('ocu-copy-box .code-box');
    await expect(box).toHaveText(`${new URL(address).origin}${strings['calls.next-expiring.path']}?${strings['calls.next-expiring.part']}=${part}`);
    const style = await box.evaluate((node) => {
      const probe = (property: string, token: string): string => {
        const element = document.createElement('div');
        element.style.setProperty(property, `var(${token})`);
        document.body.appendChild(element);
        const value = getComputedStyle(element).getPropertyValue(property);
        element.remove();
        return value;
      };
      const computed = getComputedStyle(node);
      return {
        background: computed.backgroundColor,
        sunken: probe('background-color', '--color-sunken'),
        borderColor: computed.borderTopColor,
        line: probe('border-top-color', '--color-line'),
        borderWidth: computed.borderTopWidth,
        whiteSpace: computed.whiteSpace,
        overflowX: computed.overflowX,
        scrolls: node.scrollWidth > node.clientWidth,
      };
    });
    expect(style.background).toBe(style.sunken);
    expect(style.borderColor).toBe(style.line);
    expect(parseFloat(style.borderWidth)).toBeGreaterThan(0);
    expect(style.whiteSpace).toBe('pre-wrap');
    expect(style.overflowX).toBe('visible');
    expect(style.scrolls).toBe(false);
    const boxBox = await box.boundingBox();
    const buttonBox = await view(page).locator('ocu-copy-box button').boundingBox();
    expect(boxBox).not.toBeNull();
    expect(buttonBox).not.toBeNull();
    // Beside the box: to its right, with the two rows overlapping.
    expect(buttonBox!.x).toBeGreaterThanOrEqual(boxBox!.x + boxBox!.width - 1);
    expect(buttonBox!.y).toBeLessThan(boxBox!.y + boxBox!.height);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });

  test('with the call held for 1.5 s the progress line shows within 1,000 ms of the press', async ({ page }) => {
    const seen = await openView(page);
    await page.route(CALL, async (route) => {
      await new Promise((done) => setTimeout(done, 1500));
      await route.continue();
    });
    await view(page).locator('ocu-button-primary button').click();
    await expect(view(page).locator('ocu-progress-line')).toBeVisible({ timeout: 1000 });
    await expect(view(page).locator('ocu-progress-line')).toHaveText(strings['lots.task.calling']);
    await expect(view(page).locator('.api-sentence')).toBeVisible();
    await page.unroute(CALL);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });

  test('the run shows the call\'s own sentence, the check\'s own row with "Matches the README", the full response with the lot\'s uid, and step 6 reads done', async ({ page }) => {
    await writeSteps('0 1');
    await declared();
    const seen = await openHome(page);
    const stepFiveMatches = await completeStepFive(page);
    expect(stepFiveMatches, `the way "${strings['ontime.guide.label']}" is on the home view`).not.toBeNull();
    const stepSevenMatches = await completeStepSeven(page);
    const stepEightMatches = await completeStepEight(page);
    const lotsWay = page.locator('ocu-task-ways a', { hasText: strings['lots.guide.label'] });
    await expect(lotsWay).toHaveCount(1);
    const tasks = await page.locator('ocu-task-ways a').count();
    await lotsWay.click();
    await expect(view(page)).toHaveCount(1);
    const called = page.waitForResponse((response) => CALL.test(response.url()) && response.request().method() === 'GET');
    const checked = page.waitForResponse((response) => response.url().endsWith('/v1/lots/next-expiring/task-check'));
    await view(page).locator('ocu-button-primary button').click();
    const call = (await (await called).json()) as { data: { sentence: string } };
    const check = (await (await checked).json()) as { data: { rows: Array<{ checked: string; expected: { text: string }; now: { text: string } }> } };
    await expect(view(page).locator('.api-sentence')).toHaveText(call.data.sentence);
    const rows = view(page).locator('ocu-task-check-table .check');
    await expect(rows).toHaveCount(1);
    const [row] = check.data.rows;
    await expect(rows.first().locator('[role="cell"]:not(.mark)')).toHaveText([row.checked, row.expected.text, row.now.text]);
    await expect(rows.first().locator('ocu-status-pill')).toHaveText(strings['checks.mark.matches']);
    // Step 6 is done: with it the last step of the route, the strip is at its finish, and its checks line counts this check as one
    // match of the present task steps (the ways), with task check 1 as one more when its answer matched.
    await expect(page.locator('ocu-guide-strip ocu-status-pill')).toHaveText(strings['guide.state.done']);
    const counted = checksLinePattern();
    await expect(page.locator('ocu-guide-strip .summary')).toHaveText(counted);
    const line = counted.exec(words(await page.locator('ocu-guide-strip .summary').textContent()));
    expect([Number(line?.[1] ?? line?.[3]), Number(line?.[2] ?? line?.[4])]).toEqual([(stepFiveMatches ? 1 : 0) + (stepSevenMatches ? 1 : 0) + 1 + (stepEightMatches ? 1 : 0), tasks]);
    const toggle = view(page).locator('ocu-in-place button');
    await expect(toggle).toHaveText(strings['lots.task.show']);
    await toggle.click();
    await expect(view(page).locator('ocu-in-place pre')).toContainText(uid);
    await expect(toggle).toHaveText(strings['lots.task.hide']);
    await expect(view(page).locator('ocu-button-primary button')).toHaveText(strings['lots.task.run']);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });

  test('a call that is aborted shows the failure notice, keeps the button and shows no answer', async ({ page }) => {
    const seen = await openView(page);
    await page.route(CALL, (route) => route.abort());
    await view(page).locator('ocu-button-primary button').click();
    await expect(view(page).locator('ocu-failure-notice')).toHaveCount(1);
    await expect(view(page).locator('ocu-button-primary button')).toHaveText(strings['lots.task.run']);
    await expect(view(page).locator('.api-sentence')).toHaveCount(0);
    await expect(view(page).locator('ocu-task-check-table')).toHaveCount(0);
    await expect(stepSix(page)).toHaveCount(1);
    await expect(page.locator('ocu-guide-strip ocu-status-pill')).toHaveCount(0);
    // Step 5 is not done here, so the finish cannot show either way: step 6's own state says the aborted call did not complete it.
    await expect(stepSix(page)).not.toHaveClass(/(^|\s)done(\s|$)/);
    await expect(stepSix(page).locator('.state-words')).not.toHaveText(strings['guide.state.done']);
    await page.unroute(CALL);
    expect(apartFromRefusals(seen.problems).filter((problem) => !/net::ERR_FAILED/.test(problem))).toEqual([]);
  });

  test('on the online demo the box holds the full command with the shared account, with "Copy the command" and the demo\'s line', async ({ page }) => {
    await writeSteps('0 1');
    // The file names the stack's own account while the page signs in, and the demo's shared account, "demo", once the home view stands.
    let served = user;
    await page.route('**/sign-in.json', (route) => route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ demo: true, name: served, password }) }));
    const seen: Seen = { problems: [] };
    await watchProblems(page, seen.problems, true);
    await page.goto(`${address}#/`);
    await page.locator('ocu-sign-in ocu-button-primary button', { hasText: strings['shell.sign-in.enter-demo'] }).click();
    await page.locator('ocu-app-header .readout').first().waitFor();
    served = 'demo';
    await page.locator('ocu-task-ways a', { hasText: strings['lots.guide.label'] }).click();
    const expectedAddress = `${new URL(address).origin}${strings['calls.next-expiring.path']}?${strings['calls.next-expiring.part']}=${part}`;
    const command = strings['lots.task.command'].replace('{name}', 'demo').replace('{password}', password).replace('{address}', expectedAddress);
    await expect(view(page).locator('ocu-copy-box .code-box')).toHaveText(command);
    expect(command.startsWith('curl -s -u "demo:')).toBe(true);
    // The demo's box is tall: room for three lines (min-height 7rem), and it wraps without scrolling.
    const rem = await page.evaluate(() => parseFloat(getComputedStyle(document.documentElement).fontSize));
    const demoBox = await view(page).locator('ocu-copy-box .code-box').boundingBox();
    expect(demoBox!.height).toBeGreaterThanOrEqual(7 * rem - 1);
    expect(await view(page).locator('ocu-copy-box .code-box').evaluate((node) => node.scrollWidth > node.clientWidth)).toBe(false);
    await expect(view(page).locator('ocu-copy-box button')).toHaveText(strings['lots.task.copy-command']);
    await expect(view(page).locator('.call .muted')).toHaveText(strings['lots.task.command-line']);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });

  test('turning the guide off closes the view and takes the way and the strip away', async ({ page }) => {
    const seen = await openView(page);
    await page.locator('ocu-guide-switch button').click();
    await expect(view(page)).toHaveCount(0);
    await expect(page.locator('ocu-task-ways')).toHaveCount(0);
    await expect(page.locator('ocu-guide-strip')).toHaveCount(0);
    await expect(page.locator('ocu-home')).toHaveCount(1);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });
});

// The waits of browser/task-steps.ts on a page of their own, with no stack: a synthetic home view whose ways render late, absent or never,
// and a strip that shows the step done at once, late, never (another step done instead) or at its finish. They pin what the helpers
// promise the run test: a late way is found and not passed over, an absent way is told from a late one within a bound, a step that never
// reads done fails with its label, and the helper does not go home before the strip shows the step done. No title in this file may
// contain the word "skipped": ci/install-tier/screen.sh fails the file when its output does.
test.describe('the step helpers wait on the state they need', () => {
  test.describe.configure({ timeout: 60_000 });
  const label = strings['humidity.guide.label'];
  const PAGE = `<ocu-home></ocu-home><ocu-guide-strip></ocu-guide-strip><script>
    const q = new URLSearchParams(location.search);
    const label = q.get('label');
    const strip = document.querySelector('ocu-guide-strip');
    const shown = { this: '<a href="#/check">' + label + '</a>', other: '', none: null }[q.get('ways')];
    window.stamps = {};
    strip.innerHTML = '<ol><li class="step">' + label + '</li></ol>';
    setTimeout(() => {
      if (shown === null) return;
      document.querySelector('ocu-home').innerHTML = '<ocu-task-ways><a href="#/elsewhere">Another way</a>' + shown + '</ocu-task-ways>';
    }, Number(q.get('delay')));
    document.addEventListener('click', (event) => {
      if (event.target.getAttribute('href') === '#/check') fetch('/v1/humidity/task-check');
    });
    addEventListener('hashchange', () => {
      if (location.hash === '#/') window.stamps.home = performance.now();
      if (location.hash !== '#/check') return;
      document.body.insertAdjacentHTML('beforeend', '<ocu-humidity-check><ocu-task-check-table>one row</ocu-task-check-table></ocu-humidity-check>');
      setTimeout(() => {
        window.stamps.done = performance.now();
        const mode = q.get('done');
        if (mode === 'pill') strip.innerHTML = '<ocu-status-pill>Done</ocu-status-pill>';
        else if (mode === 'never') strip.innerHTML = '<ol><li class="step done">Another step</li><li class="step">' + label + '</li></ol>';
        else strip.innerHTML = '<ol><li class="step done">' + label + '</li></ol>';
      }, Number(q.get('after')));
    });
  </script>`;

  async function open(page: Page, query: Record<string, string>): Promise<void> {
    await page.route('http://ocd.test/**', (route) => {
      const url = new URL(route.request().url());
      if (url.pathname === '/v1/humidity/task-check') return route.fulfill({ json: { data: { check: { task: 3, compared: true, rows: [{}] } } } });
      return route.fulfill({ contentType: 'text/html', body: PAGE });
    });
    await page.goto(`http://ocd.test/?${new URLSearchParams({ label, ...query })}`);
  }

  test('a way that renders late is found and its step completed, not passed over', async ({ page }) => {
    await open(page, { ways: 'this', delay: '1500', done: 'now', after: '0' });
    expect(await completeStepSeven(page)).toBe(true);
  });

  test('home waits until the strip shows the step done, and a finish with no step listed counts', async ({ page }) => {
    await open(page, { ways: 'this', delay: '0', done: 'now', after: '1500' });
    expect(await completeStepSeven(page)).toBe(true);
    await page.waitForFunction(() => (window as unknown as { stamps: { home?: number } }).stamps.home !== undefined);
    const stamps = await page.evaluate(() => (window as unknown as { stamps: { home: number; done: number } }).stamps);
    expect(stamps.done).toBeLessThanOrEqual(stamps.home);
    await open(page, { ways: 'this', delay: '0', done: 'pill', after: '300' });
    expect(await completeStepSeven(page)).toBe(true);
  });

  test('a way that is not among the rendered ways gives null at once, and a home view with no way fails the wait within its bound', async ({ page }) => {
    await open(page, { ways: 'other', delay: '300', done: 'now', after: '0' });
    const started = Date.now();
    expect(await completeStepSeven(page)).toBeNull();
    expect(Date.now() - started).toBeLessThan(3000);
    await open(page, { ways: 'none', delay: '0', done: 'now', after: '0' });
    const waited = Date.now();
    await expect(completeStepSeven(page)).rejects.toThrow('ocu-task-ways a');
    expect(Date.now() - waited).toBeLessThan(9000);
  });

  test('a step that never reads done fails with its label, even when another step reads done', async ({ page }) => {
    await open(page, { ways: 'this', delay: '0', done: 'never', after: '0' });
    const started = Date.now();
    await expect(completeStepSeven(page)).rejects.toThrow(`the strip shows "${label}" done`);
    expect(Date.now() - started).toBeLessThan(15_000);
  });
});
