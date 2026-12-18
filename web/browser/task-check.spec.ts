import fs from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { serveDist } from '../tools/serve-dist.mjs';
import { runCi } from '../tools/common.mjs';
import { acknowledged, address, fixturePresent, loadFixture, password, quote, readSteps, restoreSteps, root, session, signIn, stackName, unloadFixture, user, writeSteps } from './stack';
import { watchProblems } from './watch';

// The ways into the tasks and the task-check view on a served instance, in Chromium at 1024 by 768. It runs only when
// OCD_SCREEN_STACK names a ci/stack.sh stack, the stack that OCD_SCREEN_URL points at. So that the task area it opens is its own,
// the spec serves the task harness of the gallery build (dist-gallery/, which `ng build --configuration gallery` writes; with a
// stack named, a missing build is a failure) and forwards every call of the page to the stack: the page is the real root component
// with a test task area whose two checks read the stack's own GET /v1/kpis/task-checks through the same reader that a task area
// uses. The spec makes its own state and puts it back, also after a failure, then reads it back: the step list ("0 1"), the test
// KPIs of OcuDocket.Test.Product.KpiFixture (loaded afresh), the flag that an action was applied, and the change number. Each test
// starts with no action applied. The page signs in through its real form; the way of task 901 opens rows equal to the page's own
// answer for that task, text for text, each with the words and tone of its mark; the way of task 902 shows exactly the marks the
// stack served, one of them differing; and with that check open, an action recorded in the stack makes one more call within 10 s and
// the differing row turns to the changed mark in place. It reads OCD_SCREEN_URL (with its trailing slash) and the account in
// OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed.
// The catalogs' texts come from the catalog classes (ci/catalogs.py dump): the install tier runs this file in a checkout where the
// generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

type Mark = 'matches' | 'changed' | 'differs';

interface Figure {
  text: string;
}

interface Row {
  checked: string;
  expected?: Figure | string;
  now: Figure | string;
  mark?: Mark;
}

interface TaskCheck {
  task: number;
  compared: boolean;
  rows: Row[];
}

/** The tone each mark's pill takes, as the UX gives it. */
const TONES: Record<Mark, string> = { matches: 'success', changed: 'neutral', differs: 'warning' };

/** The two test tasks of the harness: the task number the stack serves and the catalog key of the way that opens it. */
const TASK_901 = { task: 901, label: 'kpis.definition.counted' };
const TASK_902 = { task: 902, label: 'kpis.definition.against' };

let server: { url: string; close: () => Promise<void> };
let stepsBefore: [string, string] | null = null;
let fixtureBefore = false;
/** `$Data` and the value of a node of `^OcuDocket.State`, as the stack held it. */
interface Node {
  data: string;
  value: string;
}

const FLAG = 'actionApplied';
const COUNTER = 'changeNumber';
let flagBefore: Node | null = null;
/** The change number, which `Moved()` only raises; the state version is the second part of it, so it is put back too. */
let counterBefore: Node | null = null;

async function readNode(subscript: string): Promise<Node> {
  const [line] = await session([`Write !,"RES ",$Data(^OcuDocket.State(${quote(subscript)})),"|",$Get(^OcuDocket.State(${quote(subscript)}))`]);
  if (!line || !line.includes('|')) throw new Error(`the stack's ${subscript} could not be read`);
  const at = line.indexOf('|');
  return { data: line.slice(0, at), value: line.slice(at + 1) };
}

async function putNodeBack(subscript: string, found: Node): Promise<void> {
  const lines = found.data === '0' ? [`Kill ^OcuDocket.State(${quote(subscript)})`] : [`Set ^OcuDocket.State(${quote(subscript)}) = ${quote(found.value)}`];
  await acknowledged([...lines, 'Write !,"RES put back"'], 'put back');
}

test.describe('the ways and the task check on a stack that serves the test KPIs', () => {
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
    flagBefore = await readNode(FLAG);
    counterBefore = await readNode(COUNTER);
    await writeSteps('0 1');
    // The load takes away what an earlier run left, compiles the classes and builds the cube.
    expect(await loadFixture()).toBe('ok');
  });

  // A differing row reads "Differs" only while no action has been applied, whichever test ran before.
  test.beforeEach(async () => {
    await acknowledged(['Kill ^OcuDocket.State("actionApplied")', 'Do ##class(OcuDocket.Store.State).Moved()', 'Write !,"RES clean"'], 'clean');
  });

  test.afterAll(async () => {
    test.setTimeout(300_000);
    await server?.close();
    if (stepsBefore === null || flagBefore === null || counterBefore === null) return;
    const [steps, flag, counter] = [stepsBefore, flagBefore, counterBefore];
    try {
      if (!fixtureBefore) await unloadFixture();
    } finally {
      try {
        await putNodeBack(FLAG, flag);
      } finally {
        try {
          await putNodeBack(COUNTER, counter);
        } finally {
          await restoreSteps(steps);
        }
      }
    }
    // Read back: the step list, the test KPIs, the flag and the change number are as the run found them.
    expect(await readSteps()).toEqual(steps);
    expect(await fixturePresent()).toBe(fixtureBefore);
    expect(await readNode(FLAG)).toEqual(flag);
    expect(await readNode(COUNTER)).toEqual(counter);
  });

  interface Seen {
    problems: string[];
    /** The `data` of each GET /v1/kpis/task-checks answer the page received, in order. */
    answers: TaskCheck[][];
    /** How many GET /v1/kpis/task-checks calls the page has sent. */
    calls: { taskChecks: number };
  }

  /** Opens the task harness on the stack, signs in through the real form, and watches the page's problems and its task-check calls. */
  async function openHome(page: Page): Promise<Seen> {
    if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
    const seen: Seen = { problems: [], answers: [], calls: { taskChecks: 0 } };
    await watchProblems(page, seen.problems, true);
    const origin = new URL(address).origin;
    // The page's calls go to the stack: the page is served from the gallery build's folder, the API is the stack's.
    await page.route(/\/ocudocket\/(?:api\/|sign-in\.json)/, async (route) => {
      const wanted = new URL(route.request().url());
      const response = await route.fetch({ url: `${origin}${wanted.pathname}${wanted.search}` });
      await route.fulfill({ response });
    });
    page.on('response', async (response) => {
      if (new URL(response.url()).pathname.endsWith('/v1/kpis/task-checks') && response.request().method() === 'GET' && response.status() === 200) {
        try {
          seen.answers.push(((await response.json()) as { data: TaskCheck[] }).data);
        } catch {
          // A reload drops the body of an answer that was still being read; the next answer is the one that counts.
        }
      }
    });
    page.on('request', (request) => {
      if (new URL(request.url()).pathname.endsWith('/v1/kpis/task-checks')) seen.calls.taskChecks += 1;
    });
    await page.goto(`${server.url}?task#/`);
    await signIn(page);
    await page.evaluate(async () => {
      await document.fonts.ready;
    });
    return seen;
  }

  const way = (page: Page, label: string) => page.locator('ocu-task-ways a.way', { hasText: strings[label] });

  /** The text of a figure or an instant the screen shows for it: the fixture's rows hold figures alone. */
  const shown = (value: Figure | string | undefined): string => {
    if (typeof value === 'object') return value.text;
    if (value === undefined) return '';
    throw new Error('the test KPIs hold no instant');
  };

  /** The served check of the task in the page's latest answer. */
  function served(seen: Seen, task: number): TaskCheck {
    const latest = seen.answers[seen.answers.length - 1];
    const found = latest?.find((check) => check.task === task);
    if (found === undefined) throw new Error(`the page's answer holds no check for task ${task}`);
    return found;
  }

  /** The rows on the page equal the served rows: what is checked, the two figures, and each mark's words, tone and sentence. */
  async function expectRows(page: Page, check: TaskCheck): Promise<void> {
    const rows = page.locator('.check');
    await expect(rows).toHaveCount(check.rows.length);
    for (const [at, row] of check.rows.entries()) {
      const line = rows.nth(at);
      await expect(line.locator('.checked')).toHaveText(row.checked);
      await expect(line.locator('.answer')).toHaveText([check.compared ? shown(row.expected) : '', shown(row.now)]);
      if (check.compared && row.mark !== undefined) {
        await expect(line.locator('ocu-status-pill')).toHaveText(strings[`checks.mark.${row.mark}`]);
        await expect(line.locator('ocu-status-pill')).toHaveAttribute('data-tone', TONES[row.mark]);
        await expect(line.locator('.sentence')).toHaveText(strings[`checks.mark.${row.mark}-line`]);
      } else {
        await expect(line.locator('ocu-status-pill')).toHaveCount(0);
      }
    }
  }

  test('the real sign-in form leads to the four tasks, and the way of task 901 shows the rows of the page\'s own answer, text for text, each with its mark\'s words and tone', async ({ page }) => {
    const seen = await openHome(page);
    await expect(page.locator('ocu-task-ways h2')).toHaveText(strings['checks.ways.heading']);
    await expect(way(page, TASK_901.label)).toHaveCount(1);
    await expect(way(page, TASK_902.label)).toHaveCount(1);
    await way(page, TASK_901.label).click();
    await page.locator('ocu-task-check-table').waitFor();
    await expect(page.locator('ocu-task-check h1')).toHaveText(strings[TASK_901.label]);
    await expect.poll(() => seen.answers.length).toBeGreaterThan(0);
    const check = served(seen, TASK_901.task);
    expect(check.rows.length).toBeGreaterThan(0);
    expect(check.compared).toBe(true);
    expect(check.rows.filter((row) => row.mark === undefined)).toEqual([]);
    await expectRows(page, check);
    expect(seen.problems).toEqual([]);
  });

  test('the way of task 902 shows exactly the marks the stack served, one of them differing with the warning pill and its sentence', async ({ page }) => {
    const seen = await openHome(page);
    await way(page, TASK_902.label).click();
    await page.locator('ocu-task-check-table').waitFor();
    await expect.poll(() => seen.answers.length).toBeGreaterThan(0);
    const check = served(seen, TASK_902.task);
    await expectRows(page, check);
    const marks = check.rows.map((row) => row.mark);
    expect(marks.filter((mark) => mark === 'differs')).toHaveLength(1);
    const at = marks.indexOf('differs');
    const pill = page.locator('.check').nth(at).locator('ocu-status-pill');
    await expect(pill).toHaveText(strings['checks.mark.differs']);
    await expect(pill).toHaveAttribute('data-tone', 'warning');
    await expect(pill.locator('ocu-icon')).toHaveCount(1);
    await expect(page.locator('.check').nth(at).locator('.sentence')).toHaveText(strings['checks.mark.differs-line']);
    expect(await page.locator('ocu-status-pill').allTextContents()).toEqual(check.rows.map((row) => strings[`checks.mark.${row.mark}`]));
    expect(seen.problems).toEqual([]);
  });

  test('with task 902 open, an action recorded in the stack makes one more call within 10 s, and the differing row turns to the changed mark in place', async ({ page }) => {
    const seen = await openHome(page);
    await way(page, TASK_902.label).click();
    await page.locator('ocu-task-check-table').waitFor();
    await expect.poll(() => seen.answers.length).toBeGreaterThan(0);
    const before = served(seen, TASK_902.task);
    const at = before.rows.findIndex((row) => row.mark === 'differs');
    expect(at).toBeGreaterThanOrEqual(0);
    const row = page.locator('.check').nth(at);
    const element = await row.elementHandle();
    const calls = seen.calls.taskChecks;
    await acknowledged(['Do ##class(OcuDocket.Store.State).RecordActionApplied()', 'Do ##class(OcuDocket.Store.State).Moved()', 'Write !,"RES moved"'], 'moved');
    await expect.poll(() => seen.calls.taskChecks - calls, { timeout: 10_000 }).toBeGreaterThanOrEqual(1);
    await page.waitForTimeout(3000);
    expect(seen.calls.taskChecks - calls).toBe(1);
    const pill = row.locator('ocu-status-pill');
    await expect(pill).toHaveText(strings['checks.mark.changed']);
    await expect(pill).toHaveAttribute('data-tone', 'neutral');
    await expect(pill.locator('ocu-icon')).toHaveCount(0);
    await expect(row.locator('.sentence')).toHaveText(strings['checks.mark.changed-line']);
    expect(await element?.evaluate((node) => node.isConnected)).toBe(true);
    await expect.poll(() => served(seen, TASK_902.task).rows[at].mark).toBe('changed');
    await expectRows(page, served(seen, TASK_902.task));
    expect(seen.problems).toEqual([]);
  });
});
