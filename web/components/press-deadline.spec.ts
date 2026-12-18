import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { confirmAnswers, decisionAnswers, decisionLists, pressAnswers, readContract, rowsAnswers, stripAnswers } from '../tools/contract-examples.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { Instance, designTokens, newInstance, style, stubInstance, watchProblems } from './stub';

// DW-370 in Chromium, for an Approve on the opened decision and a Confirm in the strip: a press whose call never answers shows its
// progress line, still shows it at 64 s, and at 66 s (page.clock) lets the lock go, says "No answer from the server yet. Reload to see
// whether this went through." where the outcome notices stand and offers the press again, with exactly one request sent. An answer
// that comes after the limit changes nothing. The Settings press has its own case in settings.spec.ts. The API is stubbed through
// page.route on the decisions harness of the gallery build (dist-gallery/, address `?decisions`), in light and in dark; the stub never
// answers until the test lets it, so the case needs no real wait and the product ships no shorter limit.
const { colors } = designTokens();
const answers = decisionAnswers(readContract('decisions'));
const lists = decisionLists(readContract('decisions'));
const rowsFixtures = rowsAnswers(readContract('decisions'), readContract('strip'));
const presses = pressAnswers(readContract('decisions'));
const strips = stripAnswers(readContract('strip'));
const confirms = confirmAnswers(readContract('strip'));
const FEATURES = ['status', 'decisions', 'strip', 'kpis', 'log'];

let server: { url: string; close: () => Promise<void> };

test.beforeAll(async () => {
  const folder = path.resolve('dist-gallery');
  if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `npm run gallery`, which builds it first');
  server = await serveDist(folder);
});

test.afterAll(async () => {
  await server?.close();
});

interface Opened {
  problems: string[];
  instance: Instance;
  /** The bodies the press sent, and the gate its answer waits at. */
  press: { bodies: unknown[]; release: () => void; answer: unknown };
}

/** Starts a gate: the press's answer waits until `release` is called. */
function gate(): { wait: Promise<void>; release: () => void } {
  let release!: () => void;
  const wait = new Promise<void>((done) => {
    release = done;
  });
  return { wait, release };
}

const drawn = (page: Page): Promise<unknown> => page.evaluate(() => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))));

/** Stubs the status, the list, the opened decision and the strip, and the press at `pattern`, which waits for the gate and then answers `answer`. */
async function open(page: Page, at: string, ready: string, pattern: string, answer: unknown): Promise<Opened> {
  const instance = newInstance({ features: FEATURES });
  const waiting = gate();
  const seen: Opened = { problems: watchProblems(page), instance, press: { bodies: [], release: waiting.release, answer } };
  await stubInstance(page, instance);
  await page.route('**/ocudocket/api/v1/decisions', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify(lists.mustShip) }));
  await page.route('**/ocudocket/api/v1/decisions/*/rows', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify(rowsFixtures.decisionRows) }));
  await page.route('**/ocudocket/api/v1/decisions/*', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify(answers.open) }));
  await page.route('**/ocudocket/api/v1/strip', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify(strips.mustShip) }));
  await page.route('**/ocudocket/api/v1/strip/*/rows', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify(rowsFixtures.jobRows) }));
  await page.route(pattern, async (route) => {
    seen.press.bodies.push(route.request().postDataJSON());
    await waiting.wait;
    return route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify(seen.press.answer) });
  });
  await page.goto(`${server.url}?decisions#${at}`);
  await page.locator(ready).first().waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  await drawn(page);
  return seen;
}

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 }, timezoneId: 'America/New_York', locale: 'en-US' });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('an Approve that never answers: the lock goes at 65 s, the notice stands in the block, Approve is offered again and one request was sent', async ({ page }) => {
      await page.clock.install();
      const uid = (answers.open.data as { uid: string }).uid;
      const seen = await open(page, `/decisions/${uid}`, 'ocu-decision-detail', '**/ocudocket/api/v1/decisions/*/approve', presses.applied);
      const approve = page.locator('ocu-option-block ocu-button-primary button');
      const lines = page.locator('ocu-option-block ocu-progress-line');
      const notice = page.locator('ocu-option-block ocu-result-notice');
      await approve.focus();
      await approve.click();
      await page.locator('ocu-large-amount-step dialog ocu-button-primary button').click();
      await expect(lines).toHaveCount(1);
      await expect.poll(() => seen.press.bodies).toHaveLength(1);
      await expect(approve).toHaveCount(0);
      await page.clock.fastForward(64_000);
      await expect(lines).toHaveCount(1);
      await expect(notice).toHaveCount(0);
      await page.clock.fastForward(2000);
      await expect(notice).toHaveText(strings['press.notice.no-answer-yet']);
      expect(await style(notice, 'border-left-color')).toEqual([color('warning-ink')]);
      await expect(lines).toHaveCount(0);
      await expect(approve).toHaveCount(1);
      await expect(approve).toBeEnabled();
      // The notice stands in a status region.
      expect(await notice.evaluate((node) => node.closest('[role="status"]') !== null)).toBe(true);
      // A late answer changes nothing, and nothing was sent again: the checks run once the page has the answer.
      const late = page.waitForResponse((response) => new URL(response.url()).pathname.endsWith('/approve'));
      seen.press.release();
      await late;
      await drawn(page);
      await expect(notice).toHaveText(strings['press.notice.no-answer-yet']);
      await expect(page.locator('ocu-approve-notice')).toHaveCount(0);
      expect(seen.press.bodies).toHaveLength(1);
      expect(seen.problems).toEqual([]);
    });

    test('a Confirm that never answers: the lock goes at 65 s, the notice stands in the job row, Confirm is offered again and one request was sent', async ({ page }) => {
      await page.clock.install();
      const seen = await open(page, '/', 'ocu-todo-strip .rows > :not(ocu-status)', '**/ocudocket/api/v1/strip/*/confirm', confirms.withMoved);
      const row: Locator = page.locator('ocu-job-row').filter({ hasText: 'Remove expired stock' });
      const confirm = row.locator('ocu-button-secondary.side button');
      const line = row.locator('ocu-confirm-notice ocu-progress-line');
      const notice = row.locator('ocu-confirm-notice ocu-result-notice');
      await confirm.click();
      await page.locator('ocu-large-amount-step dialog ocu-button-primary button').click();
      await expect(line).toHaveCount(1);
      await expect.poll(() => seen.press.bodies).toHaveLength(1);
      await expect(confirm).toHaveCount(0);
      await page.clock.fastForward(64_000);
      await expect(line).toHaveCount(1);
      await expect(notice).toHaveCount(0);
      await page.clock.fastForward(2000);
      await expect(notice).toHaveText(strings['press.notice.no-answer-yet']);
      expect(await style(notice, 'border-left-color')).toEqual([color('warning-ink')]);
      await expect(line).toHaveCount(0);
      await expect(confirm).toHaveCount(1);
      await expect(confirm).toBeEnabled();
      expect(await notice.evaluate((node) => node.closest('[role="status"]') !== null)).toBe(true);
      const late = page.waitForResponse((response) => new URL(response.url()).pathname.endsWith('/confirm'));
      seen.press.release();
      await late;
      await drawn(page);
      await expect(notice).toHaveText(strings['press.notice.no-answer-yet']);
      await expect(row.locator('.action-line .side')).not.toHaveText(strings['strip.pill.confirmed']);
      expect(seen.press.bodies).toHaveLength(1);
      expect(seen.problems).toEqual([]);
    });
  });
}
