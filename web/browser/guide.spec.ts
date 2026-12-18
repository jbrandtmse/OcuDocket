import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { serveDist } from '../tools/serve-dist.mjs';
import { runCi } from '../tools/common.mjs';
import { address, fixturePresent, loadFixture, password, readSteps, restoreSteps, root, signIn, stackName, unloadFixture, user, writeSteps } from './stack';
import { watchProblems } from './watch';

// The guide on a served instance, in Chromium at 1024 by 768. It runs only when OCD_SCREEN_STACK names a ci/stack.sh stack, the stack
// that OCD_SCREEN_URL points at. So that the steps it walks are its own, the spec serves the guide harness of the gallery
// build (dist-gallery/, which `ng build --configuration gallery` writes; with a stack named, a missing build is a failure) and
// forwards every call of the page to the stack: the page is the real root component with the guide, four test steps of Part 1 that
// a test view completes, and the four test tasks of Part 2, whose checks read the stack's own task-check answers through the
// reader a task area uses. The spec makes its own state and puts it back, also after a failure, then reads it back: the step list
// ("0 1") and the test KPIs of OcuDocket.Test.Product.KpiFixture (loaded afresh). The guide changes nothing on the instance, so
// nothing else is touched. The page signs in through its real form. The introduction line carries the as-of text of the page's own
// status answer; each Part 2 step reads done once the page's own task-check answer is in; the finish counts the matching checks from
// the marks the stack served; and with a check open the header switch gives the home view with none of the words of the tasks.
// It reads OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never
// printed. The catalogs' texts come from the catalog classes (ci/catalogs.py dump): the install tier runs this file in a checkout
// where the generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

type Mark = 'matches' | 'changed' | 'differs';

interface TaskCheck {
  task: number;
  compared: boolean;
  rows: Array<{ mark?: Mark }>;
}

/** The four test tasks of the harness, in step order: the area's feature, the task number the step's event names, and the label key. */
const TASKS = [
  { feature: 'kpis', task: 901, label: 'kpis.definition.counted' },
  { feature: 'kpis', task: 902, label: 'kpis.definition.against' },
  { feature: 'lots/next-expiring', task: 2, label: 'kpis.definition.left-out' },
  { feature: 'humidity', task: 3, label: 'shell.header.not-due' },
] as const;

const DECISION_TITLE = 'A test decision';

const fill = (key: string, parameters: Record<string, string | number>): string =>
  strings[key].replace(/\{([^{}]+)\}/g, (whole, name: string) => (name in parameters ? String(parameters[name]) : whole));

let server: { url: string; close: () => Promise<void> };
let stepsBefore: [string, string] | null = null;
let fixtureBefore = false;

test.describe('the guide on a stack that serves the test KPIs', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 120_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  test.beforeAll(async () => {
    test.setTimeout(300_000);
    const folder = path.resolve('dist-gallery');
    if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `node tools/generate.mjs && ng build --configuration gallery`');
    server = await serveDist(folder);
    stepsBefore = await readSteps();
    fixtureBefore = await fixturePresent();
    await writeSteps('0 1');
    // The load takes away what an earlier run left, compiles the classes and builds the cube.
    expect(await loadFixture()).toBe('ok');
  });

  // A call the page still has in flight when a test ends is dropped, not reported as a failure of the route.
  test.afterEach(async ({ page }) => {
    await page.unrouteAll({ behavior: 'ignoreErrors' });
  });

  test.afterAll(async () => {
    test.setTimeout(300_000);
    await server?.close();
    if (stepsBefore === null) return;
    const steps = stepsBefore;
    try {
      if (!fixtureBefore) await unloadFixture();
    } finally {
      await restoreSteps(steps);
    }
    // Read back: the step list and the test KPIs are as the run found them.
    expect(await readSteps()).toEqual(steps);
    expect(await fixturePresent()).toBe(fixtureBefore);
  });

  interface Seen {
    problems: string[];
    /** The `data` of each GET /v1/status answer the page received, in order. */
    statuses: Array<{ asOfText: string; stateVersion: string; features: string[] }>;
    /** The latest check the page received for each task number, whichever call served it. */
    checks: Map<number, TaskCheck>;
    /** How many task-check answers the page has received. */
    answers: { count: number };
    /** The calls of the page that are not reads, as "METHOD /path", apart from signing in. */
    writes: string[];
  }

  /** Opens the guide harness on the stack, signs in through the real form, and watches the page's problems, status and checks. */
  async function openGuide(page: Page): Promise<Seen> {
    if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
    const seen: Seen = { problems: [], statuses: [], checks: new Map(), answers: { count: 0 }, writes: [] };
    await watchProblems(page, seen.problems, true);
    const origin = new URL(address).origin;
    // The page's calls go to the stack: the page is served from the gallery build's folder, the API is the stack's.
    await page.route(/\/ocudocket\/(?:api\/|sign-in\.json)/, async (route) => {
      const wanted = new URL(route.request().url());
      const response = await route.fetch({ url: `${origin}${wanted.pathname}${wanted.search}` });
      await route.fulfill({ response });
    });
    page.on('response', async (response) => {
      const pathname = new URL(response.url()).pathname;
      if (response.request().method() !== 'GET' || response.status() !== 200 || !pathname.includes('/api/')) return;
      try {
        const body = (await response.json()) as { asOfText: string; stateVersion: string; data: unknown };
        if (pathname.endsWith('/v1/status')) {
          seen.statuses.push({ asOfText: body.asOfText, stateVersion: body.stateVersion, features: (body.data as { features: string[] }).features });
        } else if (pathname.endsWith('/v1/kpis/task-checks')) {
          for (const check of body.data as TaskCheck[]) seen.checks.set(check.task, check);
          seen.answers.count += 1;
        } else if (pathname.endsWith('/v1/lots/next-expiring/task-check')) {
          seen.checks.set((body.data as TaskCheck).task, body.data as TaskCheck);
          seen.answers.count += 1;
        } else if (pathname.endsWith('/v1/humidity/task-check')) {
          const check = (body.data as { check: TaskCheck }).check;
          seen.checks.set(check.task, check);
          seen.answers.count += 1;
        }
      } catch {
        // A reload drops the body of an answer that was still being read; the next answer is the one that counts.
      }
    });
    page.on('request', (request) => {
      const pathname = new URL(request.url()).pathname;
      // Signing in and renewing the token are the calls of the page that are not reads and change no data.
      if (pathname.includes('/api/') && request.method() !== 'GET' && !pathname.endsWith('/login') && !pathname.endsWith('/refresh')) seen.writes.push(`${request.method()} ${pathname}`);
    });
    await page.goto(`${server.url}?guide#/`);
    await signIn(page);
    await page.locator('ocu-guide-strip').waitFor();
    await page.evaluate(async () => {
      await document.fonts.ready;
    });
    return seen;
  }

  const stepItems = (page: Page): Locator => page.locator('ocu-guide-strip li.step');
  const stepStates = (page: Page): Promise<string[]> =>
    stepItems(page).evaluateAll((items) => items.map((item) => (item.classList.contains('done') ? 'done' : item.classList.contains('current') ? 'current' : 'upcoming')));
  const guideSwitch = (page: Page): Locator => page.locator('ocu-app-header ocu-guide-switch button');

  /** The test tasks whose area's feature the page's latest status lists: the present task steps. */
  const present = (seen: Seen): typeof TASKS[number][] => {
    const features = seen.statuses[seen.statuses.length - 1]?.features ?? [];
    return TASKS.filter((task) => features.includes(task.feature));
  };

  /** Presses the probes of the test view, one for each event named. */
  async function press(page: Page, ...events: string[]): Promise<void> {
    if (!page.url().endsWith('#/zz-guide')) {
      await page.evaluate(() => {
        window.location.hash = '#/zz-guide';
      });
      await page.locator('ocu-zz-guide-view').waitFor();
    }
    for (const event of events) await page.locator(`[data-probe="report-${event}"] button`).click();
  }

  const home = async (page: Page): Promise<void> => {
    await page.evaluate(() => {
      window.location.hash = '#/';
    });
    await page.locator('ocu-home').waitFor();
  };

  /** The words that name the tasks or the contest, lower case, that the page shows. */
  const scanWords = (page: Page, seen: Seen): Promise<string[]> =>
    page.evaluate(
      ({ names }) => {
        const text = document.body.innerText.toLowerCase();
        return ['task', 'readme', 'contest', ...names].filter((word) => text.includes(word.toLowerCase()));
      },
      { names: present(seen).map((task) => strings[task.label]) },
    );

  /** Does the four steps of Part 1 through the test view, and then each Part 2 step: the first from "Open it", the rest from their links. */
  async function completeRoute(page: Page, seen: Seen): Promise<void> {
    await press(page, 'decision-open', 'approve-pressed', 'approve-applied', 'log-open');
    await home(page);
    const tasks = present(seen);
    expect(tasks.length).toBeGreaterThan(0);
    await expect.poll(async () => (await stepStates(page)).slice(0, 4)).toEqual(['done', 'done', 'done', 'done']);
    for (const [at, task] of tasks.entries()) {
      const answers = seen.answers.count;
      if (at === 0) await page.locator('ocu-guide-strip ocu-button-primary button').click();
      else await page.locator('ocu-guide-strip li.step a', { hasText: strings[task.label] }).click();
      await page.locator('ocu-task-check-table').waitFor();
      await expect.poll(() => seen.answers.count).toBeGreaterThan(answers);
      await home(page);
      // The last step done is the finish: the steps give way to its paragraph.
      if (at === tasks.length - 1) await expect(page.locator('ocu-guide-strip .summary')).toBeVisible();
      else await expect.poll(async () => (await stepStates(page))[4 + at]).toBe('done');
    }
  }

  /**
   * What the finish's checks line says for the served marks: a task matches when it compared, has a row and no row differs; a task
   * that compared and has no rows has no data, and when there is one the line also counts them (guide.finish.checks-no-data).
   */
  function expectedChecksLine(seen: Seen): string {
    const checks = present(seen).map((task) => seen.checks.get(task.task));
    expect(checks.every((check) => check !== undefined)).toBe(true);
    const found = checks as TaskCheck[];
    if (found.every((check) => !check.compared)) return fill('guide.finish.other-data', { total: found.length });
    const n = found.filter((check) => check.compared && check.rows.length > 0 && check.rows.every((row) => row.mark !== 'differs')).length;
    const none = found.filter((check) => check.compared && check.rows.length === 0).length;
    if (none > 0) return fill('guide.finish.checks-no-data', { n, total: found.length, none });
    return fill('guide.finish.checks', { n, total: found.length });
  }

  test('the real sign-in form leads to the guide, and the introduction line carries the as-of text of the page\'s own status answer', async ({ page }) => {
    const seen = await openGuide(page);
    await expect(page.getByRole('region', { name: strings['shell.frame.guide'] })).toHaveCount(1);
    await expect.poll(() => seen.statuses.length).toBeGreaterThan(0);
    const asOfText = seen.statuses[0].asOfText;
    expect(asOfText).not.toBe('');
    await expect(page.locator('ocu-guide-strip .intro')).toHaveText(fill('guide.strip.intro', { date: asOfText }));
    await expect(page.locator('ocu-app-header .readout .type-body-strong').first()).toHaveText(asOfText);
    const steps = await stepItems(page).count();
    expect(await stepStates(page)).toEqual(['current', ...Array<string>(steps - 1).fill('upcoming')]);
    await expect(guideSwitch(page)).toHaveAttribute('aria-checked', 'true');
    expect(seen.writes).toEqual([]);
    expect(seen.problems).toEqual([]);
  });

  test('opening the four checks from the strip reads each step done from the page\'s own answers, and the finish counts the matching checks from the served marks', async ({ page }) => {
    const seen = await openGuide(page);
    // An event that no step names completes nothing.
    await press(page, 'task-two-answered');
    await page.evaluate(() => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))));
    expect((await stepStates(page)).filter((state) => state === 'done')).toEqual([]);
    await completeRoute(page, seen);
    const summary = page.locator('ocu-guide-strip .summary');
    await expect(summary).toBeVisible();
    const tasks = present(seen);
    expect(tasks.map((task) => task.task).slice(0, 2)).toEqual([901, 902]);
    await expect(summary).toHaveText(
      [
        fill('shell.header.as-of', { date: DECISION_TITLE }),
        strings['shell.banner.fresh'],
        strings['shell.banner.stopped'],
        expectedChecksLine(seen),
        strings['guide.finish.rules'],
        strings['guide.finish.more'],
      ].join(' '),
    );
    await expect(page.locator('ocu-guide-strip ocu-status-pill')).toHaveText(strings['guide.state.done']);
    await expect(page.locator('ocu-guide-strip ocu-button-secondary button')).toHaveText([strings['guide.finish.again'], strings['guide.strip.hide']]);
    expect(seen.writes).toEqual([]);
    expect(seen.problems).toEqual([]);
  });

  test('with the 902 check open the header switch gives the home view with no strip and none of the words of the tasks, a reload keeps it off, on again shows the finish, and "Run again" leaves the state version as it was', async ({ page }) => {
    const seen = await openGuide(page);
    await completeRoute(page, seen);
    await page.evaluate(() => {
      window.location.hash = '#/zz-task/902';
    });
    await page.locator('ocu-task-check-table').waitFor();
    expect((await scanWords(page, seen)).length, 'the scan is red while the guide is on and a check is open').toBeGreaterThan(0);
    await guideSwitch(page).click();
    await expect(page.locator('ocu-home')).toHaveCount(1);
    await expect(page.locator('ocu-task-check')).toHaveCount(0);
    await expect(page.locator('ocu-guide-strip, section.guide')).toHaveCount(0);
    expect(await page.evaluate(() => window.location.hash)).toBe('#/');
    await expect(page.locator('ocu-banner')).toHaveCount(0);
    expect(await scanWords(page, seen)).toEqual([]);
    await expect(guideSwitch(page)).toHaveAttribute('aria-checked', 'false');
    await expect(guideSwitch(page).locator('.state')).toHaveText(strings['guide.switch.off']);

    await page.reload();
    await page.locator('ocu-app-header .readout').first().waitFor();
    await expect(page.locator('ocu-guide-strip')).toHaveCount(0);
    await expect(guideSwitch(page)).toHaveAttribute('aria-checked', 'false');

    await guideSwitch(page).click();
    await expect(page.locator('ocu-guide-strip .summary')).toBeVisible();
    await expect(page.locator('ocu-guide-strip .summary')).toContainText(expectedChecksLine(seen));
    const version = seen.statuses[seen.statuses.length - 1].stateVersion;
    await page.locator('ocu-guide-strip ocu-button-secondary button').first().click();
    await expect(page.locator('ocu-guide-strip .intro')).toHaveCount(1);
    await expect.poll(async () => (await stepStates(page))[0]).toBe('current');
    // A read after the press: the status the instance serves is still the version it had.
    const count = seen.statuses.length;
    await expect.poll(() => seen.statuses.length, { timeout: 10_000 }).toBeGreaterThan(count);
    expect(seen.statuses[seen.statuses.length - 1].stateVersion).toBe(version);
    expect(seen.writes).toEqual([]);
    expect(seen.problems).toEqual([]);
  });
});
