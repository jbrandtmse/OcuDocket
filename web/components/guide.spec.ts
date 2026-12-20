import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { StringKey, strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { CHECK_901, CHECK_902, CHECK_HUMIDITY, CHECK_LOTS, figure, plan } from './answers';
import { AS_OF_TEXT, Box, Instance, box, boxesOf, contrastOf, designTokens, newInstance, noSideways, style, stubInstance, watchProblems, wordsOnTwoLines } from './stub';

// The guide in Chromium at 1024 by 768, in light and in dark, on the guide harness of the gallery build (dist-gallery/, address
// `?guide`): the real root component with the guide, the KPI, task-check and "Other views" slots, four test steps of Part 1, the four
// test tasks of Part 2, and a test view with one button for each guide event. The API is stubbed through page.route: the status, the
// KPI tiles and the four task checks (4.3's answers). Colors and sizes come from the DESIGN.md front matter; the measured heights
// are DESIGN's. The catalog's words are read from the generated strings, never pinned word for word (AD-22). A page error or a
// console error fails the test.
const { colors, px } = designTokens();
const ZONE = 'America/New_York';

let server: { url: string; close: () => Promise<void> };

test.beforeAll(async () => {
  const folder = path.resolve('dist-gallery');
  if (!fs.existsSync(path.join(folder, 'index.html'))) throw new Error('dist-gallery/ is not built: run `npm run gallery`, which builds it first');
  server = await serveDist(folder);
});

test.afterAll(async () => {
  await server?.close();
});

const STORAGE_HIDDEN = 'ocudocket.guide.hidden';
const STORAGE_PROGRESS = 'ocudocket.guide.progress';
const FEATURES = ['status', 'kpis', 'lots/next-expiring', 'humidity'];
const DECISION_TITLE = 'A test decision';

/** The test labels of the four tasks of Part 2, in step order. */
const TASK_LABELS = ['kpis.definition.counted', 'kpis.definition.against', 'kpis.definition.left-out', 'shell.header.not-due'] as const;
const TASK_PATHS = ['zz-task/901', 'zz-task/902', 'zz-task/lots', 'zz-task/humidity'] as const;
/** The "Next" lines of the four test tasks, one existing key of 34 to 45 characters each. */
const TASK_NEXT = ['common.error.unknown-part', 'common.error.not-built', 'common.error.internal', 'shell.sign-in.refused-demo'] as const;
const TILES = plan([false, false, false, false, false, false, false]);

interface Opened {
  problems: string[];
  instance: Instance;
  /** While set, the KPI task checks answer only when it is resolved. */
  gate: { held: Promise<void> | null };
  /** The API calls the page made apart from status polls, in order, as "METHOD /path". */
  calls: string[];
}

interface Options {
  demo?: boolean;
  signedIn?: boolean;
  features?: string[];
  hash?: string;
  startsFreshAt?: string | null;
}

async function open(page: Page, options: Options = {}): Promise<Opened> {
  const instance = newInstance({ features: options.features ?? FEATURES, startsFreshAt: options.startsFreshAt ?? null });
  const calls: string[] = [];
  const gate: Opened['gate'] = { held: null };
  const seen: Opened = { problems: watchProblems(page), instance, gate, calls };
  await stubInstance(page, instance);
  if (options.signedIn === false) {
    await page.addInitScript(() => sessionStorage.removeItem('ocudocket.session'));
  }
  if (options.demo === true) {
    await page.route('**/ocudocket/sign-in.json', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify({ demo: true, name: 'Demo visitor', password: 'x' }) }));
  }
  const envelope = (data: unknown): string => JSON.stringify({ asOf: '2026-12-11', asOfText: AS_OF_TEXT, dataset: 'd', stateVersion: instance.stateVersion, data });
  page.on('request', (request) => {
    const pathname = new URL(request.url()).pathname;
    if (pathname.includes('/api/') && !pathname.endsWith('/v1/status')) calls.push(`${request.method()} ${pathname}`);
  });
  const answer = (data: unknown) => (route: Parameters<Parameters<Page['route']>[1]>[0]) => route.fulfill({ contentType: 'application/json', body: envelope(data) });
  await page.route('**/ocudocket/api/v1/kpis', answer(TILES));
  await page.route('**/ocudocket/api/v1/kpis/task-checks', async (route) => {
    if (gate.held !== null) await gate.held;
    return answer([CHECK_901, CHECK_902])(route);
  });
  await page.route('**/ocudocket/api/v1/lots/next-expiring/task-check', answer(CHECK_LOTS));
  await page.route('**/ocudocket/api/v1/humidity/task-check', answer({ check: CHECK_HUMIDITY, live: null, rule: { hours: figure('3'), lookAhead: figure('48'), threshold: figure('80%') } }));
  await page.goto(`${server.url}?guide${options.hash ?? '#/'}`);
  await page.locator(options.signedIn === false ? 'ocu-sign-in' : 'ocu-app-header .readout').first().waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return seen;
}

type StepState = 'done' | 'current' | 'upcoming';

const strip = (page: Page): Locator => page.locator('ocu-guide-strip');
const guideSwitch = (page: Page): Locator => page.locator('ocu-app-header ocu-guide-switch button');
const hideButton = (page: Page): Locator => page.locator('ocu-guide-strip .band > .row ocu-button-secondary button').last();
const openButton = (page: Page): Locator => page.locator('ocu-guide-strip ocu-button-primary button');
const stepItems = (page: Page): Locator => page.locator('ocu-guide-strip li.step');
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();
const fill = (key: StringKey, parameters: Record<string, string | number>): string => strings[key].replace(/\{([^{}]+)\}/g, (whole, name: string) => (name in parameters ? String(parameters[name]) : whole));

const stepStates = (page: Page): Promise<StepState[]> =>
  stepItems(page).evaluateAll((items) => items.map((item) => (item.classList.contains('done') ? 'done' : item.classList.contains('current') ? 'current' : 'upcoming')));

/** Presses the probe buttons of the test view, one for each event named, on its own address. */
async function press(page: Page, ...events: string[]): Promise<void> {
  if (!page.url().endsWith('#/zz-guide')) {
    await page.evaluate(() => {
      window.location.hash = '#/zz-guide';
    });
    await page.locator('ocu-zz-guide-view').waitFor();
  }
  for (const event of events) await page.locator(`[data-probe="report-${event}"] button`).click();
}

/** Waits until the page has drawn what the last press changed. */
const drawn = (page: Page): Promise<unknown> => page.evaluate(() => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))));

const home = async (page: Page): Promise<void> => {
  await page.evaluate(() => {
    window.location.hash = '#/';
  });
  await page.locator('ocu-home').waitFor();
};

/** Opens a task check by its address and waits for its answer to be in. */
async function visitCheck(page: Page, at: number): Promise<void> {
  await page.evaluate((hash) => {
    window.location.hash = hash;
  }, `#/${TASK_PATHS[at]}`);
  await page.locator('ocu-task-check-table').waitFor();
}

/** The words of the page a reader could read, lower case, that name the tasks or the contest. */
const scanWords = (page: Page): Promise<string[]> =>
  page.evaluate(
    ({ names }) => {
      const text = document.body.innerText.toLowerCase();
      return ['task', 'readme', 'contest', ...names].filter((word) => text.includes(word.toLowerCase()));
    },
    { names: TASK_LABELS.map((key) => strings[key]) },
  );

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 }, timezoneId: ZONE, locale: 'en-US' });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('step 1: the region, the band, the introduction with the as-of text, row one in order, and the two parts with their steps', async ({ page }) => {
      const seen = await open(page);
      await expect(page.getByRole('region', { name: strings['shell.frame.guide'] })).toHaveCount(1);
      await expect(page.locator('section.guide ocu-guide-strip')).toHaveCount(1);
      expect(await style(strip(page), 'background-color', 'border-bottom-color', 'border-bottom-width')).toEqual([color('sunken'), color('line'), `${px('hairline')}px`]);
      const intro = page.locator('ocu-guide-strip .intro');
      await expect(intro).toHaveText(fill('guide.strip.intro', { date: AS_OF_TEXT }));
      expect(await style(intro, 'color', 'font-size')).toEqual([color('ink'), '18px']);
      expect((await box(intro)).height).toBeCloseTo(2 * 26, 0);

      const row = page.locator('ocu-guide-strip .band > .row');
      const tag = row.locator('.tag');
      const time = row.locator('.time');
      const next = row.locator('.next');
      const label = row.locator('.next-label');
      const wordsBox = row.locator('.next-words');
      await expect(tag).toHaveText(strings['shell.frame.guide']);
      await expect(time).toHaveText(strings['guide.strip.time']);
      await expect(label).toHaveText(strings['guide.strip.next']);
      await expect(wordsBox).toHaveText(strings['shell.sign-in.demo-line']);
      expect(await style(tag, 'font-weight', 'color')).toEqual(['600', color('ink')]);
      expect(await style(time, 'font-weight', 'color')).toEqual(['400', color('ink-muted')]);
      expect(await style(label, 'color', 'font-weight')).toEqual([color('ink-muted'), '400']);
      expect(await style(wordsBox, 'color', 'font-weight', 'font-size')).toEqual([color('ink'), '600', '18px']);
      expect(await style(next, 'border-left-color', 'border-left-width', 'padding-left', 'margin-top')).toEqual([color('line-strong'), `${px('hairline')}px`, `${px('16')}px`, '11px']);
      const boxes = { tag: await box(tag), time: await box(time), next: await box(next), words: await box(wordsBox), hide: await box(hideButton(page)), band: await box(row) };
      expect(boxes.time.left - boxes.tag.right).toBeCloseTo(px('16'), 0);
      expect(boxes.next.left - boxes.time.right).toBeCloseTo(px('16'), 0);
      expect(boxes.words.width).toBeLessThanOrEqual(25.5 * 16 + 0.5);
      expect(boxes.words.height).toBeCloseTo(2 * 26, 0);
      expect(boxes.hide.right).toBeCloseTo(1024 - px('gutter'), 0);
      expect(boxes.band.height).toBeCloseTo(74, 0);
      await expect(openButton(page)).toHaveCount(0);
      await expect(hideButton(page)).toHaveText(strings['guide.strip.hide']);
      expect(await style(hideButton(page), 'border-top-color', 'color')).toEqual([color('line-strong'), color('ink')]);

      await expect(page.locator('ocu-guide-strip .part-label')).toHaveText([strings['guide.part.try'], strings['guide.part.tasks']]);
      expect(await style(page.locator('ocu-guide-strip .part-label').first(), 'color', 'font-size', 'font-weight')).toEqual([color('ink-muted'), '16px', '600']);
      await expect(page.locator('ocu-guide-strip .part')).toHaveCount(2);
      await expect(page.locator('ocu-guide-strip .part').nth(0).locator('li.step')).toHaveCount(4);
      await expect(page.locator('ocu-guide-strip .part').nth(1).locator('li.step')).toHaveCount(4);
      expect((await box(page.locator('ocu-guide-strip .part').first())).height).toBeCloseTo(50, 0);
      expect(seen.problems).toEqual([]);
    });

    test('the step states: discs with numbers and checks, the current step, the words, the links, and each state in hidden words', async ({ page }) => {
      const seen = await open(page);
      expect(await stepStates(page)).toEqual(['current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      await press(page, 'decision-open');
      await expect.poll(() => stepStates(page)).toEqual(['done', 'current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      const items = stepItems(page);
      await expect(items.nth(1)).toHaveAttribute('aria-current', 'step');
      await expect(page.locator('ocu-guide-strip [aria-current="step"]')).toHaveCount(1);
      const hidden = await items.evaluateAll((nodes) => nodes.map((node) => (node.querySelector('.state-words')?.textContent ?? '').trim()));
      expect(hidden).toEqual([strings['guide.state.done'], strings['guide.state.current'], ...Array<string>(6).fill(strings['guide.state.upcoming'])]);

      const disc = (at: number): Locator => items.nth(at).locator('.disc');
      for (let at = 0; at < 8; at += 1) {
        const size = await box(disc(at));
        expect([size.width, size.height]).toEqual([26, 26]);
      }
      expect(await style(disc(0), 'background-color', 'border-top-color', 'color', 'border-top-width')).toEqual([color('success-soft'), color('success-ink'), color('success-ink'), `${px('emphasis-border')}px`]);
      await expect(disc(0).locator('ocu-icon svg')).toHaveCount(1);
      expect(await disc(0).innerText()).toBe('');
      expect(await style(disc(1), 'background-color', 'border-top-color', 'color')).toEqual([color('action'), color('action'), color('on-action')]);
      await expect(disc(1)).toHaveText('2');
      expect(await style(disc(2), 'border-top-color', 'color', 'background-color')).toEqual([color('line-strong'), color('ink-muted'), 'rgba(0, 0, 0, 0)']);
      await expect(disc(2)).toHaveText('3');
      expect(await style(items.nth(1), 'color', 'font-weight')).toEqual([color('ink'), '600']);
      expect(await style(items.nth(2), 'color', 'font-weight')).toEqual([color('ink-muted'), '400']);
      expect(await style(items.nth(0), 'color', 'font-weight')).toEqual([color('ink-muted'), '400']);
      const link = items.nth(3).locator('a');
      expect(await style(link, 'color', 'text-decoration-line', 'font-weight')).toEqual([color('action-ink'), 'underline', '400']);
      await expect(items.nth(2).locator('a')).toHaveCount(0);
      const dash = await items.nth(1).evaluate((node) => {
        const computed = getComputedStyle(node, '::before');
        return [computed.width, computed.height, computed.backgroundColor];
      });
      expect(dash).toEqual([`${px('8')}px`, `${px('2')}px`, color('line-strong')]);
      expect(seen.problems).toEqual([]);
    });

    test('"Open it" shows only at a step that opens a view, and not while the router is on that view', async ({ page }) => {
      const seen = await open(page);
      await expect(openButton(page)).toHaveCount(0);
      await press(page, 'decision-open', 'approve-pressed', 'approve-applied');
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      await expect(openButton(page)).toHaveText(strings['guide.strip.open']);
      expect(await style(openButton(page), 'background-color', 'color')).toEqual([color('action'), color('on-action')]);
      await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['shell.frame.skip']);
      await openButton(page).click();
      await page.locator('ocu-guide-harness-log').waitFor();
      expect(await page.evaluate(() => window.location.hash)).toBe('#/zz-guide/log');
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming']);
      await expect(openButton(page)).toHaveCount(1);
      let release!: () => void;
      seen.gate.held = new Promise<void>((resolve) => {
        release = resolve;
      });
      await openButton(page).click();
      await page.locator('ocu-task-check').waitFor();
      expect(await page.evaluate(() => window.location.hash)).toBe('#/zz-task/901');
      await expect(page.locator('ocu-progress-line')).toHaveCount(1);
      await drawn(page);
      expect(await stepStates(page)).toEqual(['done', 'done', 'done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming']);
      await expect(openButton(page), 'no button while the router is on the current step\'s view').toHaveCount(0);
      release();
      await page.locator('ocu-task-check-table').waitFor();
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'done', 'done', 'done', 'current', 'upcoming', 'upcoming']);
      await expect(openButton(page)).toHaveCount(1);
      expect(seen.problems).toEqual([]);
    });

    test('Part 1 completes in order, and one event can complete steps 1 and 2 together', async ({ page }) => {
      const seen = await open(page);
      await press(page, 'approve-pressed');
      await drawn(page);
      expect(await stepStates(page)).toEqual(['current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      await press(page, 'approve-applied', 'log-open');
      await drawn(page);
      expect(await stepStates(page)).toEqual(['current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      await press(page, 'job-rows-open');
      await expect.poll(() => stepStates(page)).toEqual(['done', 'current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      await page.evaluate(() => sessionStorage.removeItem('ocudocket.guide.progress'));
      await page.reload();
      await page.locator('ocu-guide-strip').waitFor();
      await press(page, 'confirm-pressed');
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      expect(seen.problems).toEqual([]);
    });

    test('Part 2 steps are done by opening each check from its link and its button, in any order, before Part 1 too', async ({ page }) => {
      const seen = await open(page);
      await strip(page).locator('li.step a', { hasText: strings[TASK_LABELS[1]] }).click();
      await page.locator('ocu-task-check-table').waitFor();
      expect(await page.evaluate(() => window.location.hash)).toBe('#/zz-task/902');
      await expect.poll(() => stepStates(page)).toEqual(['current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'done', 'upcoming', 'upcoming']);
      await home(page);
      await strip(page).locator('li.step a', { hasText: strings[TASK_LABELS[0]] }).click();
      await page.locator('ocu-task-check-table').waitFor();
      await expect.poll(() => stepStates(page)).toEqual(['current', 'upcoming', 'upcoming', 'upcoming', 'done', 'done', 'upcoming', 'upcoming']);
      await home(page);
      await press(page, 'decision-open', 'approve-pressed', 'approve-applied', 'log-open');
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'done', 'done', 'done', 'done', 'current', 'upcoming']);
      await openButton(page).click();
      await page.locator('ocu-task-check-table').waitFor();
      expect(await page.evaluate(() => window.location.hash)).toBe('#/zz-task/lots');
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'done', 'done', 'done', 'done', 'done', 'current']);
      await home(page);
      await openButton(page).click();
      await page.locator('ocu-task-check-table').waitFor();
      await expect(page.locator('ocu-guide-strip .summary')).toHaveCount(1);
      expect(seen.calls.filter((call) => !call.startsWith('GET '))).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('the heights at 1024: 271 at step 1, 245 with a Part 2 step current, each Part 2 "Next" line on one line, and the as-of text in view', async ({ page }) => {
      const seen = await open(page);
      expect((await box(strip(page))).height).toBeCloseTo(271, 0);
      const readout = async (): Promise<void> => {
        const header = await box(page.locator('ocu-app-header .readout'));
        const intro = await box(page.locator('ocu-guide-strip .intro'));
        expect(header.bottom).toBeLessThanOrEqual(768);
        expect(intro.bottom).toBeLessThanOrEqual(768);
        await expect(page.locator('ocu-app-header .readout .type-body-strong')).toBeInViewport({ ratio: 1 });
        await expect(page.locator('ocu-guide-strip .intro')).toBeInViewport({ ratio: 1 });
      };
      await readout();
      await press(page, 'decision-open', 'approve-pressed', 'approve-applied', 'log-open');
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming']);
      for (let at = 0; at < 4; at += 1) {
        await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings[TASK_NEXT[at]]);
        expect(Math.abs((await box(strip(page))).height - 245), `the strip with Part 2 step ${at + 5} current`).toBeLessThanOrEqual(1);
        expect((await box(page.locator('ocu-guide-strip .next-words'))).height, `the "Next" line of Part 2 step ${at + 5}`).toBeCloseTo(26, 0);
        expect((await box(page.locator('ocu-guide-strip .band > .row'))).height).toBeCloseTo(px('row-height'), 0);
        await readout();
        if (at < 3) {
          await visitCheck(page, at);
          await home(page);
          await expect.poll(async () => (await stepStates(page))[at + 4]).toBe('done');
        }
      }
      expect(seen.problems).toEqual([]);
    });

    test('the finish: row one, then one paragraph of the finish lines in order, 185 high with four lines, and "Run again" brings back the first step', async ({ page }) => {
      const seen = await open(page);
      await press(page, 'decision-open', 'approve-pressed', 'approve-applied', 'log-open');
      for (let at = 0; at < 4; at += 1) await visitCheck(page, at);
      await home(page);
      const summary = page.locator('ocu-guide-strip .summary');
      await expect(summary).toBeVisible();
      for (const gone of ['.intro', '.next', '.part', 'ocu-button-primary', '.time']) await expect(page.locator(`ocu-guide-strip ${gone}`)).toHaveCount(0);
      const row = page.locator('ocu-guide-strip .band > .row');
      await expect(row.locator('.tag')).toHaveText(strings['shell.frame.guide']);
      const pill = row.locator('ocu-status-pill');
      await expect(pill).toHaveText(strings['guide.state.done']);
      await expect(pill).toHaveAttribute('data-tone', 'success');
      await expect(pill.locator('ocu-icon svg')).toHaveCount(1);
      expect(await style(pill, 'background-color', 'color')).toEqual([color('success-soft'), color('success-ink')]);
      await expect(row.locator('ocu-button-secondary button')).toHaveText([strings['guide.finish.again'], strings['guide.strip.hide']]);
      const buttons = row.locator('ocu-button-secondary button');
      expect((await box(buttons.nth(1))).right).toBeCloseTo(1024 - px('gutter'), 0);
      expect((await box(buttons.nth(1))).left - (await box(buttons.nth(0))).right).toBeCloseTo(px('16'), 0);
      // The test steps' own lines, then the task-checks line over the served marks (the lots and humidity checks match, the 901 check has a row that differs and the 902 check compares nothing), the rules and the pointer.
      await expect(summary).toHaveText(
        [
          fill('shell.header.as-of', { date: DECISION_TITLE }),
          strings['shell.banner.fresh'],
          strings['shell.banner.stopped'],
          fill('guide.finish.checks', { n: 2, total: 4 }),
          strings['guide.finish.rules'],
          strings['guide.finish.more'],
        ].join(' '),
      );
      expect((await box(summary)).height).toBeCloseTo(4 * 26, 0);
      expect(await style(summary, 'color', 'font-size', 'font-weight')).toEqual([color('ink'), '18px', '400']);
      expect(Math.abs((await box(strip(page))).height - 185)).toBeLessThanOrEqual(1);
      expect((await box(summary)).top - (await box(row)).bottom).toBeCloseTo(px('8'), 0);
      await expect(page.locator('ocu-app-header .readout .type-body-strong')).toBeInViewport({ ratio: 1 });

      const before = seen.calls.length;
      await buttons.nth(0).click();
      await expect.poll(() => stepStates(page)).toEqual(['current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      expect(await page.evaluate(() => document.activeElement?.classList.contains('band') ?? false)).toBe(true);
      expect(await page.evaluate((key) => sessionStorage.getItem(key), STORAGE_PROGRESS)).toBeNull();
      expect(seen.calls.slice(before).filter((call) => !call.startsWith('GET '))).toEqual([]);
      expect(seen.calls.filter((call) => !call.startsWith('GET '))).toEqual([]);
      expect((await box(strip(page))).height).toBeCloseTo(271, 0);
      expect(seen.problems).toEqual([]);
    });

    test('the finish of a route that has Part 2 only is as high as its paragraph, and its height is recorded', async ({ page }, info) => {
      // Without the `status` feature the test steps of Part 1 are not present; the four checks still are.
      const seen = await open(page, { features: ['kpis', 'lots/next-expiring', 'humidity'] });
      await expect(page.locator('ocu-guide-strip .part')).toHaveCount(1);
      await expect(page.locator('ocu-guide-strip .part-label')).toHaveText(strings['guide.part.tasks']);
      for (let at = 0; at < 4; at += 1) await visitCheck(page, at);
      await home(page);
      const summary = page.locator('ocu-guide-strip .summary');
      await expect(summary).toHaveText(
        [strings['guide.finish.part-two'], fill('guide.finish.checks', { n: 2, total: 4 }), strings['guide.finish.rules'], strings['guide.finish.more']].join(' '),
      );
      const height = (await box(strip(page))).height;
      info.annotations.push({ type: 'part-two-finish-height', description: `${height}` });
      expect(height).toBeGreaterThan(px('row-height'));
      expect(seen.problems).toEqual([]);
    });

    test('the header switch: its word, track and knob on and off, and the state in words; both controls set the one state', async ({ page }) => {
      const seen = await open(page);
      const control = guideSwitch(page);
      await expect(control).toHaveAttribute('role', 'switch');
      await expect(control).toHaveAttribute('aria-checked', 'true');
      await expect(control.locator('span').first()).toHaveText(strings['shell.frame.guide']);
      await expect(control.locator('.state')).toHaveText(strings['guide.switch.on']);
      expect(await style(control.locator('span').first(), 'font-weight', 'color')).toEqual(['600', color('ink')]);
      expect(await style(control.locator('.state'), 'color', 'font-weight')).toEqual([color('ink-muted'), '400']);
      const track = control.locator('.track');
      const knob = control.locator('.knob');
      const on = { track: await box(track), knob: await box(knob) };
      expect([on.track.width, on.track.height, on.knob.width, on.knob.height]).toEqual([52, 30, 24, 24]);
      expect(await style(track, 'background-color', 'border-top-left-radius')).toEqual([color('action'), expect.stringMatching(/^\d+(\.\d+)?px$/)]);
      expect(await style(knob, 'background-color')).toEqual([color('on-action')]);
      expect(on.track.right - on.knob.right).toBeCloseTo(3, 0);
      expect((await box(control)).height).toBeGreaterThanOrEqual(px('touch-min'));
      expect((await box(control.locator('.state'))).left - on.track.right).toBeCloseTo(px('10'), 0);

      await control.click();
      await expect(strip(page)).toHaveCount(0);
      await expect(page.locator('section.guide')).toHaveCount(0);
      await expect(control).toHaveAttribute('aria-checked', 'false');
      await expect(control.locator('.state')).toHaveText(strings['guide.switch.off']);
      const off = { track: await box(track), knob: await box(knob) };
      expect(await style(track, 'background-color')).toEqual([color('line-strong')]);
      expect(await style(knob, 'background-color')).toEqual([color('surface')]);
      expect(off.knob.left - off.track.left).toBeCloseTo(3, 0);
      expect(await page.evaluate((key) => localStorage.getItem(key), STORAGE_HIDDEN)).toBe('true');

      await control.click();
      await expect(strip(page)).toHaveCount(1);
      await expect(control).toHaveAttribute('aria-checked', 'true');
      expect(await page.evaluate((key) => localStorage.getItem(key), STORAGE_HIDDEN)).toBeNull();

      await hideButton(page).click();
      await expect(strip(page)).toHaveCount(0);
      await expect(control).toHaveAttribute('aria-checked', 'false');
      await expect(control.locator('.state')).toHaveText(strings['guide.switch.off']);
      expect(await page.evaluate(() => document.activeElement === document.querySelector('ocu-app-header ocu-guide-switch button'))).toBe(true);
      expect(seen.problems).toEqual([]);
    });

    test('hidden: no strip, no ways and no heading, the KPI tiles, the entries and the demo line stay, a check address gives home with banner 3, and a reload keeps it', async ({ page }) => {
      const seen = await open(page, { demo: true });
      await expect(page.locator('ocu-task-ways h2')).toHaveText(strings['checks.ways.heading']);
      await guideSwitch(page).click();
      await expect(strip(page)).toHaveCount(0);
      await expect(page.locator('ocu-task-ways')).toHaveCount(0);
      await expect(page.getByText(strings['checks.ways.heading'])).toHaveCount(0);
      await expect(page.locator('ocu-kpi-tile')).toHaveCount(TILES.length);
      await expect(page.locator('ocu-kpi-tile').first().getByText(strings['kpis.tile.definition'])).toHaveCount(1);
      await expect(page.locator('ocu-view-entries a.way')).toHaveCount(1);
      await expect(page.locator('ocu-view-entries .cell').first().locator('ocu-task-harness-under')).toHaveCount(1);
      await expect(page.locator('ocu-app-header ocu-demo-reset-info')).toHaveCount(1);
      await expect(page.locator('ocu-app-header ocu-demo-reset-info')).toContainText(strings['shell.header.not-due']);
      await page.evaluate(() => {
        window.location.hash = '#/zz-task/901';
      });
      await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.not-available']);
      await expect(page.locator('ocu-task-check')).toHaveCount(0);
      await expect(page.locator('ocu-home')).toHaveCount(1);
      await page.reload();
      await page.locator('ocu-app-header .readout').first().waitFor();
      await expect(strip(page)).toHaveCount(0);
      await expect(guideSwitch(page)).toHaveAttribute('aria-checked', 'false');
      await expect(guideSwitch(page).locator('.state')).toHaveText(strings['guide.switch.off']);
      await guideSwitch(page).click();
      await expect(strip(page)).toHaveCount(1);
      expect(seen.problems).toEqual([]);
    });

    test('the hidden flag and the progress survive a reload, and a reset number that moves clears neither', async ({ page }) => {
      const seen = await open(page);
      await press(page, 'decision-open');
      await expect.poll(() => stepStates(page)).toEqual(['done', 'current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      await page.reload();
      await expect(strip(page)).toHaveCount(1);
      await expect.poll(() => stepStates(page)).toEqual(['done', 'current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      await guideSwitch(page).click();
      seen.instance.resetNumber += 1;
      // The restore notice says the page has applied the new reset number.
      await expect(page.locator('ocu-banner')).toContainText(strings['shell.banner.fresh']);
      await page.reload();
      await expect(guideSwitch(page)).toHaveAttribute('aria-checked', 'false');
      await guideSwitch(page).click();
      await expect.poll(() => stepStates(page)).toEqual(['done', 'current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      expect(seen.problems).toEqual([]);
    });

    test('the guide keeps tracking while it is hidden, and shows the steps done when it comes back', async ({ page }) => {
      const seen = await open(page);
      await guideSwitch(page).click();
      await press(page, 'decision-open', 'approve-pressed');
      await guideSwitch(page).click();
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      expect(seen.problems).toEqual([]);
    });

    test('turning the guide off with a check open gives the home view, with no banner and none of the words of the tasks (DW-146)', async ({ page }) => {
      const seen = await open(page);
      await visitCheck(page, 0);
      expect((await scanWords(page)).length, 'the scan is red while the guide is on and a check is open').toBeGreaterThan(0);
      await guideSwitch(page).click();
      await expect(page.locator('ocu-home')).toHaveCount(1);
      await expect(page.locator('ocu-task-check')).toHaveCount(0);
      expect(await page.evaluate(() => window.location.hash)).toBe('#/');
      await expect(page.locator('ocu-banner')).toHaveCount(0);
      await expect(page.locator('ocu-kpi-tile')).toHaveCount(TILES.length);
      expect(await scanWords(page)).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('"Hide guide" with a check open does the same, and puts the focus on the header switch', async ({ page }) => {
      const seen = await open(page);
      await visitCheck(page, 1);
      await hideButton(page).click();
      await expect(page.locator('ocu-home')).toHaveCount(1);
      await expect(page.locator('ocu-task-check')).toHaveCount(0);
      expect(await scanWords(page)).toEqual([]);
      expect(await page.evaluate(() => document.activeElement === document.querySelector('ocu-app-header ocu-guide-switch button'))).toBe(true);
      expect(seen.problems).toEqual([]);
    });

    test('turning the guide off with another view open leaves that view where it is', async ({ page }) => {
      const seen = await open(page, { hash: '#/zz-guide' });
      await page.locator('ocu-zz-guide-view').waitFor();
      await guideSwitch(page).click();
      await expect(strip(page)).toHaveCount(0);
      await expect(page.locator('ocu-zz-guide-view')).toHaveCount(1);
      expect(await page.evaluate(() => window.location.hash)).toBe('#/zz-guide');
      expect(seen.problems).toEqual([]);
    });

    test('the sign-in shows no strip and no switch', async ({ page }) => {
      const seen = await open(page, { signedIn: false });
      await expect(page.locator('ocu-sign-in')).toHaveCount(1);
      await expect(page.locator('ocu-guide-strip, ocu-guide-switch, section.guide')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('with no present step there is no strip, no switch and no empty landmark', async ({ page }) => {
      // The status lists none of the features of the test steps, which all name an area that is not loaded.
      const seen = await open(page, { features: [] });
      await expect(page.locator('ocu-guide-strip, ocu-guide-switch, section.guide')).toHaveCount(0);
      await expect(page.getByRole('region')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('the strip\'s content and the header\'s are at most 70 rem wide in a wide window, and the band runs the full width', async ({ page }) => {
      const seen = await open(page);
      await page.setViewportSize({ width: 1600, height: 900 });
      const band = await box(page.locator('ocu-guide-strip .band'));
      expect(band.width).toBeCloseTo(px('content-max'), 0);
      expect((await box(strip(page))).width).toBeCloseTo(1600, 0);
      expect(Math.abs(band.left - (await box(page.locator('ocu-app-header .bar'))).left)).toBeLessThan(1);
      expect(seen.problems).toEqual([]);
    });

    test('"Run again" changes no answer: the page makes no call but reads', async ({ page }) => {
      const seen = await open(page);
      await press(page, 'decision-open', 'approve-pressed', 'approve-applied', 'log-open');
      for (let at = 0; at < 4; at += 1) await visitCheck(page, at);
      await home(page);
      await page.locator('ocu-guide-strip .band > .row ocu-button-secondary button').first().click();
      await expect(page.locator('ocu-guide-strip .intro')).toHaveCount(1);
      expect(seen.calls.filter((call) => !call.startsWith('GET '))).toEqual([]);
      expect(seen.problems).toEqual([]);
    });

    test('(QA) a step is done by the page\'s own answer and by nothing the guide does: "Open it" on a failed answer, then the switch and "Hide guide", leave it undone and make only reads', async ({ page }) => {
      const seen = await open(page);
      await press(page, 'decision-open', 'approve-pressed', 'approve-applied', 'log-open');
      await home(page);
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming']);
      let failing = true;
      await page.route('**/ocudocket/api/v1/kpis/task-checks', (route) => (failing ? route.fulfill({ status: 500, contentType: 'application/json', body: '{"error":"boom"}' }) : route.fallback()));
      await openButton(page).click();
      await expect(page.locator('ocu-task-check ocu-failure-notice')).toHaveCount(1);
      await drawn(page);
      expect(await stepStates(page), 'the view was opened and nothing was answered').toEqual(['done', 'done', 'done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming']);
      await guideSwitch(page).click();
      await expect(page.locator('ocu-home')).toHaveCount(1);
      await guideSwitch(page).click();
      await expect(strip(page)).toHaveCount(1);
      await hideButton(page).click();
      await guideSwitch(page).click();
      await expect(strip(page)).toHaveCount(1);
      expect(await stepStates(page), 'turning the guide off and on moves no step').toEqual(['done', 'done', 'done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming']);
      expect(JSON.parse((await page.evaluate((key) => sessionStorage.getItem(key), STORAGE_PROGRESS)) ?? '{}')).not.toHaveProperty('zz-task-901');
      failing = false;
      await openButton(page).click();
      await page.locator('ocu-task-check-table').waitFor();
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'done', 'done', 'done', 'current', 'upcoming', 'upcoming']);
      expect(seen.calls.filter((call) => !call.startsWith('GET '))).toEqual([]);
      expect(seen.problems.filter((problem) => !/Failed to load resource: the server responded with a status of 500/.test(problem))).toEqual([]);
    });

    test('Tab alone reaches the switch, "Open it", "Hide guide" and the steps that open a view, in order, with the focus ring', async ({ page }) => {
      const seen = await open(page);
      await press(page, 'decision-open', 'approve-pressed', 'approve-applied');
      await home(page);
      await page.reload();
      await page.locator('ocu-guide-strip').waitFor();
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming', 'upcoming']);
      const reached: string[] = [];
      let ring: string[] = [];
      for (let press = 0; press < 40 && reached.length < 8; press += 1) {
        await page.keyboard.press('Tab');
        const found = await page.evaluate(() => {
          const element = document.activeElement as HTMLElement | null;
          if (element === null) return null;
          if (element.closest('ocu-guide-switch')) return 'switch';
          if (element.closest('ocu-guide-strip ocu-button-primary')) return 'open';
          if (element.closest('ocu-guide-strip .band > .row ocu-button-secondary')) return 'hide';
          if (element.closest('ocu-guide-strip li.step a')) return `step:${element.getAttribute('href')}`;
          return null;
        });
        if (found !== null) {
          reached.push(found);
          if (found === 'switch') ring = await style(guideSwitch(page), 'outline-width', 'outline-style');
        }
      }
      expect(reached).toEqual(['switch', 'open', 'hide', 'step:#/zz-guide/log', 'step:#/zz-task/901', 'step:#/zz-task/902', 'step:#/zz-task/lots', 'step:#/zz-task/humidity']);
      expect([ring[0], ring[1]]).toEqual([`${px('focus-ring')}px`, 'solid']);
      expect(seen.problems).toEqual([]);
    });

    test('every text of the strip, the finish and the switch has the contrast its size needs, every control is at least 44 high, and the page raises no error', async ({ page }) => {
      const seen = await open(page);
      // Each group is read in one pass (`boxesOf`, one evaluateAll), so a re-render between two reads cannot leave a stale index.
      // `held` names the groups that must hold at least one control at that moment, so a drifted selector cannot pass by measuring nothing.
      const targets = async (held: { primary: boolean; secondary: boolean; links: boolean }): Promise<void> => {
        const groups: Array<[string, boolean]> = [
          ['ocu-guide-strip ocu-button-primary button', held.primary],
          ['ocu-guide-strip ocu-button-secondary button', held.secondary],
          ['ocu-app-header ocu-guide-switch button', true],
        ];
        for (const [selector, needed] of groups) {
          const sizes = await boxesOf(page.locator(selector));
          if (needed) expect(sizes.length, `${selector} holds a control`).toBeGreaterThan(0);
          for (const size of sizes) {
            expect(size.height, selector).toBeGreaterThanOrEqual(px('touch-min'));
            expect(size.width, selector).toBeGreaterThanOrEqual(px('touch-min'));
          }
        }
        const reaches = await page.locator('ocu-guide-strip li.step a').evaluateAll((links) =>
          links.map((link) => ({ height: Number.parseFloat(getComputedStyle(link, '::after').height), width: link.getBoundingClientRect().width })),
        );
        if (held.links) expect(reaches.length, 'the strip holds a step link').toBeGreaterThan(0);
        for (const target of reaches) {
          expect(target.height).toBeGreaterThanOrEqual(px('touch-min') - 0.5);
          expect(target.width).toBeGreaterThanOrEqual(px('touch-min'));
        }
      };
      const readable = async (selector: string, least: number): Promise<void> => {
        const found = await contrastOf(page, selector);
        expect(found.length).toBeGreaterThan(least);
        for (const item of found) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      };
      await readable('ocu-guide-strip', 20);
      await readable('ocu-app-header ocu-guide-switch', 1);
      await targets({ primary: false, secondary: true, links: true });
      await press(page, 'decision-open', 'approve-pressed', 'approve-applied', 'log-open');
      await expect.poll(() => stepStates(page)).toEqual(['done', 'done', 'done', 'done', 'current', 'upcoming', 'upcoming', 'upcoming']);
      await readable('ocu-guide-strip', 20);
      await targets({ primary: true, secondary: true, links: true });
      for (let at = 0; at < 4; at += 1) await visitCheck(page, at);
      await home(page);
      await expect(page.locator('ocu-guide-strip .summary')).toBeVisible();
      await readable('ocu-guide-strip', 4);
      await targets({ primary: false, secondary: true, links: false });
      await guideSwitch(page).click();
      await expect(strip(page), 'the switch takes the strip away before the last measure').toHaveCount(0);
      await readable('ocu-app-header ocu-guide-switch', 1);
      await targets({ primary: false, secondary: false, links: false });
      expect(seen.problems).toEqual([]);
    });
  });
}

// The online demo's header line at a phone (390 px) and the two laptop widths (1024, 1366 px), in both of its states: "Demo resets"
// over "10 minutes after a change" while nothing has changed, and over the clock time with its zone after a change. The label stands
// above the value, each on one line; no item of the header is clipped, overlaps another or scrolls the page sideways at any width;
// from 600 px the line shares its row with the guide switch (below 600 px the header wraps), and from 1366 px the whole header is one row.
const DEMO_HEADER_STATES = [
  { name: 'idle', startsFreshAt: null, value: strings['shell.header.not-due'] },
  { name: 'clock', startsFreshAt: '2026-12-11T15:40:00Z', value: '10:40 AM EST' },
] as const;
test.describe('the demo header', () => {
  test.use({ timezoneId: ZONE, locale: 'en-US' });
  for (const width of [390, 1024, 1366]) {
    for (const state of DEMO_HEADER_STATES) {
      test(`demo header ${width} ${state.name}: reads the plain words, label over value, each on one line, nothing clipped, overlapping or scrolling sideways`, async ({ page }) => {
        await page.setViewportSize({ width, height: 768 });
        const seen = await open(page, { demo: true, startsFreshAt: state.startsFreshAt });
        const info = page.locator('ocu-app-header ocu-demo-reset-info');
        await expect(info.locator('.label')).toHaveText('Demo resets');
        await expect(info.locator('.type-body-strong')).toHaveText(state.value);
        if (state.startsFreshAt === null) await expect(info.locator('.type-body-strong')).toHaveText('10 minutes after a change');
        const [label, value, readout, switchBox] = [await box(info.locator('.label')), await box(info.locator('.type-body-strong')), await box(info.locator('.readout')), await box(guideSwitch(page))];
        expect(value.top, 'the value stands under the label').toBeGreaterThanOrEqual(label.bottom - 1);
        expect(label.height, 'the label is one line').toBeLessThan(30);
        expect(value.height, 'the value is one line').toBeLessThan(30);
        if (width >= 600) {
          expect(readout.top, 'the line shares its row with the guide switch').toBeLessThan(switchBox.bottom);
          expect(readout.bottom, 'the line shares its row with the guide switch').toBeGreaterThan(switchBox.top);
        }
        if (width >= 1366) {
          // One row from 1366 px: the brand and the as-of line stand beside the demo line, the guide switch and the sign-out link.
          // Below that the idle value may push the end group to a second row; the checks that follow still hold.
          const [start, end] = [await box(page.locator('ocu-app-header .group.start')), await box(page.locator('ocu-app-header .group.end'))];
          expect(end.top, 'the header stays on one row').toBeLessThan(start.bottom);
          expect(end.bottom, 'the header stays on one row').toBeGreaterThan(start.top);
          await expect(page.locator('ocu-app-header .bar')).not.toHaveClass(/\bwrapped\b/);
        }
        // Clipped: every item of the header lies inside the window, and the demo line's text fits its own box.
        const items = ['ocu-app-header .home', 'ocu-app-header .group.start .readout', 'ocu-app-header ocu-demo-reset-info .readout', 'ocu-app-header ocu-guide-switch button', 'ocu-app-header .group.end > button.link'];
        const boxes: Box[] = [];
        for (const item of items) {
          const itemBox = await box(page.locator(item).first());
          expect(itemBox.left, `${item} starts inside the window`).toBeGreaterThanOrEqual(0);
          expect(itemBox.right, `${item} ends inside the window`).toBeLessThanOrEqual(width + 0.5);
          boxes.push(itemBox);
        }
        expect(await info.locator('.readout').evaluate((element) => element.scrollWidth <= element.clientWidth + 1), 'the line is not clipped inside its box').toBe(true);
        expect(await page.locator('ocu-app-header .bar').evaluate((element) => element.scrollWidth <= element.clientWidth + 1), 'the header bar holds its items').toBe(true);
        // Overlap: no two items of the header share a patch of the screen.
        for (let a = 0; a < boxes.length; a += 1) {
          for (let b = a + 1; b < boxes.length; b += 1) {
            const across = Math.min(boxes[a].right, boxes[b].right) - Math.max(boxes[a].left, boxes[b].left);
            const down = Math.min(boxes[a].bottom, boxes[b].bottom) - Math.max(boxes[a].top, boxes[b].top);
            expect(across > 0.5 && down > 0.5, `${items[a]} and ${items[b]} do not overlap`).toBe(false);
          }
        }
        expect(await wordsOnTwoLines(page.locator('ocu-app-header')), 'no word of the header on two lines').toEqual([]);
        expect(await noSideways(page), 'no sideways scroll').toBe(true);
        expect(seen.problems).toEqual([]);
      });
    }
  }
});
