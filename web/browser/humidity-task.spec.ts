import { readFileSync } from 'node:fs';
import path from 'node:path';

import { Page, Response, expect, test } from '@playwright/test';

import { formatInstant } from '../src/app/shell/clock-time';
import { runCi } from '../tools/common.mjs';
import { address, password, root, session, signIn, stackName, user } from './stack';
import { stepDone, throttleCpu, waysShown } from './task-steps';
import { apartFromRefusals, watchProblems } from './watch';

// Task check 3 and step 7 on a fresh step 1 install whose outbound network is cut (ci/install-tier.sh --offline), in Chromium at 1024
// by 768, on the production build the instance serves; the install tier runs it on the fresh install and again after a reset. It runs
// only when OCD_SCREEN_STACK names a ci/stack.sh stack that was installed with step 1 on (OCUDOCKET_STEPS=1). It changes nothing on
// the stack: it reads the install's dataset and as-of date through `ci/stack.sh session`, reads the figures of
// expected/<dataset>/<as-of>/humidity.json, signs in and opens the home view. First test: the way "Humidity alerts" under "The four
// tasks" and strip step 7 show on the home view (steps 5 and 6 are done first, by opening task check 1 and running task check 2, and
// then step 7 is the current step with its Next line), and "Open it" opens "#/humidity-alerts". Second test: task check 3 shows its
// title and its line, the "recorded" pill, "Recorded sample" and the time the sample was recorded above three rows (start, length and
// highest humidity) that equal the page's own GET /v1/humidity/task-check answer and humidity.json, each reading "Matches the README",
// and under them the rule line filled with the answer's figures, "Raised" over the time the page's own humidity call gives, no link to
// "To do and watch" (no strip on this install), and the line that the weather source has not answered; step 7 reads done. Third test:
// with the two humidity calls answered from the real answers with no row and no recorded warning (page.route), the view says that no
// recorded storm warning is listed; with the recorded warning failed, it also shows the failed sentence and the next step (the stack has
// a saved copy). Fourth test: with the guide turned off the way, the strip and the view are gone, "Humidity alerts" shows nowhere on the page, and the address of
// the view falls to the home view. Each test: no console error, warning or policy violation, no response of status 400 or more after
// the sign-in, and no request to another origin. It reads OCD_SCREEN_URL (with its trailing slash) and the account in
// OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed, and OCD_SCREEN_CPU_RATE, which slows the browser's CPU when it
// is a number above 1 (throttleCpu, off by default). The catalogs' texts come from the catalog classes
// (ci/catalogs.py dump): the install tier runs this file in a checkout where the generators have not run.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

const fill = (key: string, parameters: Record<string, string>): string => strings[key].replace(/\{([^{}]+)\}/g, (whole, name: string) => (name in parameters ? parameters[name] : whole));
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();
/** A value as a number when it is a plain number ("<n>" equals "<n>.0"), else as its text. */
const plain = (value: string): number | string => (/^-?\d+(\.\d+)?$/.test(value) ? Number(value) : value);

interface Figure {
  text: string;
  value: string;
}

interface Row {
  checked: string;
  now: Figure | string;
  expected?: Figure | string;
  mark?: string;
}

interface TaskAnswer {
  check: { task: number; compared: boolean; notCompared?: string; rows: Row[] };
  live: unknown;
  rule: { threshold: Figure; hours: Figure; lookAhead: Figure };
}

interface Warning {
  source: string;
  state: string;
  listedAt: string | null;
  dataTime: string;
}

interface Install {
  dataset: string;
  asOf: string;
  figures: Record<string, string | number>;
}

/** The install's dataset and as-of date, and the Humidity area's file of that dataset and date. */
async function readInstall(): Promise<Install> {
  const lines = await session(['Write !,"RES install ",##class(OcuDocket.Core.Config).Dataset(),"|",##class(OcuDocket.Core.Config).AsOf()']);
  const install = lines.find((line) => line.startsWith('install '))?.slice('install '.length) ?? '';
  const [dataset, asOf] = install.split('|');
  expect(dataset).toBeTruthy();
  expect(asOf).toMatch(/^\d{4}-\d{2}-\d{2}$/);
  const figures = (JSON.parse(readFileSync(path.join(root, 'expected', dataset, asOf, 'humidity.json'), 'utf8')) as { figures: Record<string, string | number> }).figures;
  return { dataset, asOf, figures };
}

/** Opens the home view signed in, watching the page's problems, its failed responses and its requests. */
async function openHome(page: Page, problems: string[], failures: string[], requests: string[]): Promise<void> {
  if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
  let signedIn = false;
  await watchProblems(page, problems, true);
  page.on('request', (request) => requests.push(request.url()));
  page.on('response', (response) => {
    if (signedIn && response.status() >= 400) failures.push(`${response.status()} ${response.url()}`);
  });
  await page.goto(`${address}#/`);
  await signIn(page);
  signedIn = true;
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
}

/** What every test requires of the page: no problem, no response of 400 or more after the sign-in, and no request to another origin. */
function expectQuiet(problems: string[], failures: string[], requests: string[]): void {
  const origin = new URL(address).origin;
  expect(apartFromRefusals(problems)).toEqual([]);
  expect(failures).toEqual([]);
  expect(requests.filter((url) => !url.startsWith('data:') && !url.startsWith('blob:') && new URL(url).origin !== origin)).toEqual([]);
}

const way = (page: Page) => page.locator('ocu-task-ways a', { hasText: strings['humidity.guide.label'] });
const stepSeven = (page: Page) => page.locator('ocu-guide-strip li.step', { hasText: strings['humidity.guide.label'] });
const view = (page: Page) => page.locator('ocu-humidity-check');
const path_of = (response: Response): string => new URL(response.url()).pathname;
const isCheck = (response: Response): boolean => path_of(response).endsWith('/v1/humidity/task-check') && response.request().method() === 'GET';
const isHumidity = (response: Response): boolean => path_of(response).endsWith('/v1/humidity') && response.request().method() === 'GET';

/** Opens task check 3 from its way and answers the page's own task-check and humidity answers. */
async function openCheck(page: Page): Promise<{ answer: TaskAnswer; warnings: Warning[] }> {
  const checked = page.waitForResponse(isCheck);
  const humidity = page.waitForResponse(isHumidity);
  await way(page).click();
  const answer = ((await (await checked).json()) as { data: TaskAnswer }).data;
  const warnings = ((await (await humidity).json()) as { data: { warnings: Warning[] } }).data.warnings;
  await expect(view(page)).toHaveCount(1);
  await expect(view(page).locator('ocu-task-check-table .check')).toHaveCount(answer.check.rows.length, { timeout: 30_000 });
  return { answer, warnings };
}

test.describe('task check 3 and guide step 7 on a fresh step 1 install', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.use({ viewport: { width: 1024, height: 768 } });

  test.beforeEach(async ({ page }) => {
    await throttleCpu(page);
  });

  test('the way and the strip hold "Humidity alerts" as step 7, and "Open it" opens the view', async ({ page }) => {
    test.setTimeout(240_000);
    const problems: string[] = [];
    const failures: string[] = [];
    const requests: string[] = [];
    await openHome(page, problems, failures, requests);
    await expect(page.locator('ocu-task-ways h2')).toHaveText(strings['checks.ways.heading']);
    await expect(way(page)).toHaveCount(1);
    await expect(way(page)).toHaveAttribute('href', '#/humidity-alerts');
    await expect(stepSeven(page)).toHaveCount(1);
    await expect(stepSeven(page).locator('.disc')).toHaveText('7');
    // Steps 5 and 6 come first in the strip: open their views and let them load, and the Next line asks for step 7.
    for (const label of ['ontime.guide.label', 'lots.guide.label']) {
      await waysShown(page);
      const other = page.locator('ocu-task-ways a', { hasText: strings[label] });
      await expect(other, `the way "${strings[label]}" is on the home view`).toHaveCount(1);
      await other.click();
      // Task check 2 holds its table back until its call has run.
      if (label === 'lots.guide.label') await page.locator('ocu-next-expiring-check ocu-button-primary button').click();
      await expect(page.locator('ocu-task-check-table .check').first()).toBeVisible({ timeout: 30_000 });
      await stepDone(page, label);
      await page.evaluate(() => {
        location.hash = '#/';
      });
      await expect(page.locator('ocu-home')).toHaveCount(1);
    }
    await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['humidity.guide.next'], { timeout: 30_000 });
    await page.locator('ocu-guide-strip ocu-button-primary button', { hasText: strings['guide.strip.open'] }).click();
    await expect(view(page)).toHaveCount(1);
    await expect(page).toHaveURL(/#\/humidity-alerts$/);
    expectQuiet(problems, failures, requests);
  });

  test('task check 3 shows the recorded storm warning\'s three rows equal to the API\'s answer and humidity.json, each matching, with the rule and the time it was raised, and step 7 reads done', async ({ page }) => {
    test.setTimeout(240_000);
    const install = await readInstall();
    const problems: string[] = [];
    const failures: string[] = [];
    const requests: string[] = [];
    await openHome(page, problems, failures, requests);
    const { answer, warnings } = await openCheck(page);
    const check = answer.check;
    const recorded = warnings.find((warning) => warning.source === 'recorded-sample' && (warning.state === 'open' || warning.state === 'confirmed'));
    expect(recorded, 'the install lists the recorded sample\'s storm warning').toBeDefined();
    const found = install.figures;

    await expect(view(page).locator('h1')).toHaveText(strings['humidity.task.title']);
    await expect(view(page).locator('.blocks > p').first()).toHaveText(strings['humidity.task.asks']);

    // Above the rows: the "recorded" pill, the source's name and the time the sample was recorded.
    const above = view(page).locator('.source');
    await expect(above.locator('ocu-status-pill')).toHaveText(strings['humidity.tile.recorded']);
    await expect(above.locator('.source-name')).toHaveText(strings['storm-warning.source.recorded-sample']);
    await expect(above.locator('ocu-clock-time .label')).toHaveText(strings['humidity.tile.recorded-at']);
    expect(recorded!.dataTime, 'the sample was recorded when humidity.json says').toBe(found['sample.recorded-at']);
    await expect(above.locator('ocu-clock-time .value')).toHaveText(formatInstant(recorded!.dataTime, 'date-time') ?? '');

    // The rows: the page's text is the API's answer, and the API's answer is humidity.json's.
    expect(check.task).toBe(3);
    expect(check.compared).toBe(true);
    expect(check.rows.map((row) => row.checked)).toEqual([strings['storm-warning.start.name'], strings['storm-warning.length.name'], strings['storm-warning.highest.name']]);
    expect(check.rows[0].now).toBe(found['humid-period.start']);
    expect(plain((check.rows[1].now as Figure).value)).toEqual(plain(String(found['humid-period.hours'])));
    expect(plain((check.rows[2].now as Figure).value)).toEqual(plain(String(found['humid-period.highest'])));
    const shown = (value: Figure | string | undefined): string => (typeof value === 'string' ? (formatInstant(value, 'date-time') ?? value) : (value?.text ?? ''));
    const rows = view(page).locator('ocu-task-check-table .check');
    await expect(view(page).locator('.head [role="columnheader"]')).toHaveText([strings['humidity.task.heading'], strings['checks.table.readme'], strings['humidity.tile.recorded-at']]);
    for (let at = 0; at < check.rows.length; at++) {
      await expect(rows.nth(at).locator('.checked')).toHaveText(check.rows[at].checked);
      await expect(rows.nth(at).locator('.answer').nth(0)).toHaveText(shown(check.rows[at].expected));
      await expect(rows.nth(at).locator('.answer').nth(1)).toHaveText(shown(check.rows[at].now));
      expect(check.rows[at].mark).toBe('matches');
    }
    await expect(view(page).locator('ocu-task-check-table ocu-status-pill')).toHaveText(Array(check.rows.length).fill(strings['checks.mark.matches']));

    // Under the rows: the rule, the time it was raised, no link to the strip, and the line for a weather source that has not answered.
    const under = view(page).locator('.under');
    await expect(under.locator('.rule')).toHaveText(fill('humidity.task.rule', { threshold: answer.rule.threshold.text, hours: answer.rule.hours.text }));
    await expect(under.locator('ocu-clock-time .label')).toHaveText(strings['humidity.task.raised']);
    expect(recorded!.listedAt).toBeTruthy();
    await expect(under.locator('ocu-clock-time .value')).toHaveText(formatInstant(recorded!.listedAt as string, 'date-time') ?? '');
    await expect(view(page).locator('a.strip-link')).toHaveCount(0);
    expect(answer.live, 'no live reading on a stack with no network').toBeNull();
    await expect(under.locator('.no-live')).toHaveText(strings['humidity.task.no-live']);
    await expect(view(page).locator('.no-period')).toHaveCount(0);

    await expect(stepSeven(page)).toHaveClass(/done/);
    await expect(stepSeven(page).locator('.state-words')).toHaveText(strings['guide.state.done']);
    expect(words(await view(page).textContent())).not.toMatch(/\b(today|tomorrow)\b/i);
    expectQuiet(problems, failures, requests);
  });

  test('task check 3 says no recorded storm warning is listed when its rows are empty, and a failed one shows its sentence and, with a saved copy, the next step', async ({ page }) => {
    test.setTimeout(240_000);
    const problems: string[] = [];
    const failures: string[] = [];
    const requests: string[] = [];
    // Only the two humidity calls are stubbed, from the real answers: no recorded warning listed (rows and warnings empty), or the
    // recorded warning failed (rows empty, its state failed). The status call is the stack's own: a Docker install has a saved copy.
    let mode: 'none' | 'failed' = 'none';
    await page.route(
      (url) => /\/v1\/humidity(\/task-check)?$/.test(url.pathname),
      async (route) => {
        const real = await route.fetch();
        const body = (await real.json()) as { data: { check?: { rows: Row[] }; warnings?: Warning[] } };
        if (body.data.check) body.data.check.rows = [];
        if (body.data.warnings) {
          const recorded = body.data.warnings.find((warning) => warning.source === 'recorded-sample');
          body.data.warnings = mode === 'failed' && recorded ? [{ ...recorded, state: 'failed', listedAt: null }] : [];
        }
        await route.fulfill({ response: real, json: body });
      },
    );
    await openHome(page, problems, failures, requests);

    await openCheck(page);
    await expect(view(page).locator('.none-listed')).toHaveText(strings['humidity.task.none-listed']);
    await expect(view(page).locator('ocu-task-check-table .check')).toHaveCount(0);
    await expect(view(page).locator('.failed')).toHaveCount(0);
    await expect(view(page).locator('.failed-next')).toHaveCount(0);

    mode = 'failed';
    await page.evaluate(() => {
      location.hash = '#/';
    });
    await expect(page.locator('ocu-home')).toHaveCount(1);
    await openCheck(page);
    await expect(view(page).locator('.none-listed')).toHaveText(strings['humidity.task.none-listed']);
    await expect(view(page).locator('.failed')).toHaveText(strings['storm-warning.warning.failed']);
    await expect(view(page).locator('.failed-next')).toHaveText(strings['humidity.task.failed-next']);
    expectQuiet(problems, failures, requests);
  });

  test('with the guide turned off the way, the strip and the view are gone, "Humidity alerts" shows nowhere, and the address falls to the home view', async ({ page }) => {
    test.setTimeout(240_000);
    const problems: string[] = [];
    const failures: string[] = [];
    const requests: string[] = [];
    await openHome(page, problems, failures, requests);
    await way(page).click();
    await expect(view(page)).toHaveCount(1);
    await page.locator('ocu-guide-switch button').click();
    await expect(view(page)).toHaveCount(0);
    await expect(page.locator('ocu-home')).toHaveCount(1);
    await expect(page.locator('ocu-task-ways')).toHaveCount(0);
    await expect(way(page)).toHaveCount(0);
    await expect(page.locator('ocu-guide-strip')).toHaveCount(0);
    await expect(stepSeven(page)).toHaveCount(0);
    expect(words(await page.locator('body').innerText())).not.toContain(strings['humidity.guide.label']);
    await page.goto(`${address}#/humidity-alerts`);
    await expect(page).toHaveURL(/#\/$/);
    await expect(page.locator('ocu-home')).toHaveCount(1);
    await expect(view(page)).toHaveCount(0);
    expect(words(await page.locator('body').innerText())).not.toContain(strings['humidity.guide.label']);
    expectQuiet(problems, failures, requests);
  });
});
