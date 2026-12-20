import { existsSync } from 'node:fs';
import { join } from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { noSideways, wordsOnTwoLines } from '../components/stub';
import { NAMED, PILL, expectStepTwoLine, fill, freshList, openHome, openMarked, read, resetDir, strings, words } from './guide-route';
import { readSteps, restoreSteps, stackName, writeSteps } from './stack';

// Part 1 of the guide on a served instance, in Chromium, on the production build the stack serves, with the real decisions and
// strip API and the real step events (no stand-in steps). It runs only when OCD_SCREEN_STACK names a ci/stack.sh stack that was
// installed with steps 1 and 2a on (`ci/stack.sh up --env 'OCUDOCKET_STEPS=1 2a'`), so that the stack lists the stop buying
// decision of its own data, OCD_SCREEN_RESET_DIR names the stack's folder that holds reset.sh, and OCD_SCREEN_URL points at it. The
// spec reads the step list, writes "0 1 2a", and puts it back and reads it back after the last test, also after a failure. Apart
// from the reset.sh it starts with, no Approve and no Confirm reaches the stack (the one Approve it presses is answered by a route
// in the page) and it changes nothing else there. It checks, against what it reads from GET /v1/decisions and
// GET /v1/decisions/<uid>: Part 1's four labels in order; step 1 current with the Fixed line, on two lines at 1024; the one "Next
// step" pill, on the row with the served stop buying title; no "Open it" and no link on the labels of steps 1 to 3; no sideways
// scroll at 320 and 375 px, on the home view at step 1 and in the opened decision at step 2, and on that home view every decision
// title in whole words and every row's money and chevron inside the window (DW-346); that the header is static at
// 320 and 375 px, ends inside the page, and with the marked row's center 100 px below the top of the window leaves that point to
// the row, whose click opens it (DW-652); that there it is under 200 px tall and keeps the as-of readout's words whole (DW-699);
// that it is sticky at top 0 at 600, 768 and 1024 px after the window scrolls 400 px (DW-652), with its groups not wrapping
// (DW-699); that an Approve answered with 200 and no body shows the no-answer notice, claims nothing and sends once (DW-683); that
// opening the marked row takes the pill off the page's view, completes step 1 and gives step 2 the line its notes choose; that
// opening the decision log before step 3 completes nothing and sends no write, once the log has answered; and that the printed page
// leaves the pill off. It reads OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER and
// OCD_SCREEN_PASSWORD, which are never printed. Its first step is the stack's reset.sh, so that stop buying is open whatever the
// specs before it left. The catalogs' texts come from the helper (guide-route.ts), which reads the catalog classes (ci/catalogs.py
// dump), so the file runs in a checkout where the generators have not run, as the install tiers' checkouts are.

const PART_ONE_LABELS = ['guide-part-one.open.label', 'guide-part-one.read.label', 'guide-part-one.approve.label', 'guide-part-one.log.label'] as const;

/** The header is sticky at top 0 on a page taller than the window, and stays at the top after the window scrolls 400 px. */
async function stickyAtTop(page: Page): Promise<void> {
  const header = page.locator('ocu-app-header');
  await expect(header).toHaveCSS('position', 'sticky');
  await expect(header).toHaveCSS('top', '0px');
  // The groups wrap only below 600 px (DW-699): from 600 px the header is as it was.
  await expect(header.locator('.group.start')).toHaveCSS('flex-wrap', 'nowrap');
  await expect(header.locator('.group.end')).toHaveCSS('flex-wrap', 'nowrap');
  await expect
    .poll(() => page.evaluate(() => document.documentElement.scrollHeight - window.innerHeight), { message: 'the page is taller than the window, so the scroll below moves it' })
    .toBeGreaterThanOrEqual(400);
  console.log(`header height at ${await page.evaluate(() => window.innerWidth)}: ${Math.round((await header.boundingBox())?.height ?? 0)} px`);
  // The window's position and the header's top are read together, and the window is put back at 400 px if the shell has moved it.
  await expect
    .poll(() =>
      header.evaluate((node) => {
        if (window.scrollY !== 400) window.scrollTo(0, 400);
        return { y: window.scrollY, top: node.getBoundingClientRect().top };
      }),
    )
    .toEqual({ y: 400, top: 0 });
}

interface Fact {
  notes: string[];
}
interface Served {
  title: string;
  facts: Fact[];
  options: Array<{ notes: string[] }>;
}

/** Waits until the page has drawn what the last change made. */
const drawn = (page: Page): Promise<unknown> => page.evaluate(() => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))));

test.describe('Part 1 of the guide on the real decisions and strip API', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.skip(resetDir === '' || !existsSync(join(resetDir, 'reset.sh')), 'OCD_SCREEN_RESET_DIR does not name a stack folder that holds reset.sh');
  test.describe.configure({ mode: 'serial', timeout: 120_000 });

  let steps: [string, string] | undefined;

  test.beforeAll(async ({ browser }) => {
    test.setTimeout(600_000);
    steps = await readSteps();
    const page = await browser.newPage();
    try {
      await freshList(page);
    } finally {
      await page.close();
    }
    await writeSteps('0 1 2a');
  });

  test.afterAll(async () => {
    test.setTimeout(240_000);
    if (steps !== undefined) {
      await restoreSteps(steps);
      expect(await readSteps(), 'the step list is as it was found').toEqual(steps);
    }
  });

  test.describe('at 1024 by 768', () => {
    test.use({ viewport: { width: 1024, height: 768 } });

    test('shows the four labels, the Fixed first line on two lines, one pill on the stop buying row, and no button or link at steps 1 to 3', async ({ page }) => {
      const problems: string[] = [];
      const list = (await read<{ data: { groups: Array<{ decisions: Array<{ uid: string; title: string }> }> } }>(page, 'ocudocket/api/v1/decisions')).data;
      const named = list.groups.flatMap((group) => group.decisions).find((row) => row.uid === NAMED);
      if (named === undefined) throw new Error(`GET /v1/decisions does not list ${NAMED}: start the stack with --env 'OCUDOCKET_STEPS=1 2a'`);
      await openHome(page, problems);

      const strip = page.locator('ocu-guide-strip');
      await expect(strip.locator('.part-label').first()).toHaveText(strings['guide.part.try']);
      const part = strip.locator('.part').first();
      const items = part.locator('li.step');
      await expect(items).toHaveCount(4);
      for (const [at, key] of PART_ONE_LABELS.entries()) await expect(items.nth(at)).toContainText(strings[key]);
      await expect(items.nth(0)).toHaveAttribute('aria-current', 'step');

      const line = strip.locator('.next-words');
      await expect(line).toHaveText(strings['guide-part-one.open.first']);
      expect(strings['guide-part-one.open.first'], 'the Fixed line names the served title').toContain(named.title);
      expect((await line.boundingBox())?.height).toBeCloseTo(52, 0);

      await expect(page.locator(PILL)).toHaveCount(1);
      const marked = page.locator('ocu-decision-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') });
      await expect(marked.locator('.title .text')).toHaveText(named.title);
      await expect(marked.locator('.title > :first-child')).toHaveAttribute('data-tone', 'guide');

      await expect(strip.locator('.band > .row ocu-button-primary')).toHaveCount(0);
      for (let at = 0; at < 3; at += 1) await expect(items.nth(at).locator('a')).toHaveCount(0);
      expect(problems).toEqual([]);
    });

    test('the header is sticky at top 0 while the window scrolls (DW-652)', async ({ page }) => {
      const problems: string[] = [];
      await openHome(page, problems);
      await stickyAtTop(page);
      expect(problems).toEqual([]);
    });

    test('opening the marked row takes the pill off the view, completes step 1 and gives step 2 the line its notes choose', async ({ page }) => {
      const problems: string[] = [];
      await openHome(page, problems);
      const served = (await read<{ data: Served }>(page, `ocudocket/api/v1/decisions/${NAMED}`)).data;
      const hasNotes = served.facts.some((fact) => fact.notes.length > 0) || served.options.some((option) => option.notes.length > 0);

      await page.locator('ocu-decision-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') }).locator('button.row').click();
      await page.locator('ocu-decision-view').waitFor();
      await expect(page.locator('ocu-decision-view h1, ocu-decision-view h2').first()).toContainText(served.title);
      await expect(page.locator('ocu-decision-view ocu-status-pill[data-tone="guide"]')).toHaveCount(0);

      const items = page.locator('ocu-guide-strip .part').first().locator('li.step');
      await expect(items.nth(0)).toHaveClass(/done/);
      await expect(items.nth(1)).toHaveAttribute('aria-current', 'step');
      await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings[hasNotes ? 'guide-part-one.read.notes' : 'guide-part-one.read.reason']);
      await expect(page.locator('ocu-guide-strip .band > .row ocu-button-primary')).toHaveCount(0);
      await expect(items.nth(1).locator('a')).toHaveCount(0);
      expect(problems).toEqual([]);
    });

    test('opening the decision log before step 3 completes nothing and writes nothing', async ({ page }) => {
      const problems: string[] = [];
      const writes: string[] = [];
      page.on('request', (request) => {
        if (request.method() !== 'GET' && request.url().includes('/api/v1/')) writes.push(`${request.method()} ${new URL(request.url()).pathname}`);
      });
      await openHome(page, problems);
      await page.locator('ocu-decision-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') }).locator('button.row').click();
      await page.locator('ocu-decision-view').waitFor();
      const items = page.locator('ocu-guide-strip .part').first().locator('li.step');
      await expect(items.nth(1)).toHaveAttribute('aria-current', 'step');
      await page.evaluate(() => {
        window.location.hash = '#/log';
      });
      await page.locator('ocu-decision-log').waitFor();
      // The log has answered (its entries or its empty state), so it has reported its log-open, and the strip has been drawn since.
      await page.locator('ocu-decision-log ocu-empty-state, ocu-decision-log ocu-log-entry').first().waitFor();
      await drawn(page);
      // The log is open, and step 4 is not done: step 2 is still the current step, with no button and no link.
      await expect(items.nth(0)).toHaveClass(/done/);
      await expect(items.nth(1)).toHaveAttribute('aria-current', 'step');
      await expect(items.nth(3)).not.toHaveClass(/done/);
      await expect(page.locator('ocu-guide-strip .band > .row ocu-button-primary')).toHaveCount(0);
      expect(writes, 'nothing is approved, confirmed or written').toEqual([]);
      expect(problems).toEqual([]);
    });

    test('the printed page leaves off the "Next step" pill of the real marked row, and the screen shows it (DW-492)', async ({ page }) => {
      const problems: string[] = [];
      await openHome(page, problems);
      const pill = page.locator('ocu-decision-row ocu-status-pill[data-tone="guide"]');
      await expect(pill).toHaveCount(1);
      await page.emulateMedia({ media: 'screen' });
      await expect(pill).toBeVisible();
      await page.emulateMedia({ media: 'print' });
      await expect(pill).toBeHidden();
      expect(problems).toEqual([]);
    });

    test('an Approve answered with 200 and no body shows the no-answer notice, claims nothing and sends once (DW-683)', async ({ page }) => {
      const problems: string[] = [];
      // The stack's server never sees the press: the route answers it, as a proxy that drops the body would.
      let sent = 0;
      await page.route(`**/ocudocket/api/v1/decisions/${NAMED}/approve`, async (route) => {
        sent += 1;
        await route.fulfill({ status: 200, body: '' });
      });
      await openHome(page, problems);
      await openMarked(page);
      await expect(page.locator('ocu-option-block input[type="radio"]:checked')).toHaveCount(1);
      await page.locator('ocu-option-block ocu-button-primary button').click();
      const dialog = page.locator('ocu-large-amount-step dialog');
      await expect(dialog).toBeVisible();
      await dialog.locator('ocu-button-primary button').click();

      const notice = page.locator('ocu-option-block ocu-failure-notice');
      await expect(notice).toHaveCount(1, { timeout: 10_000 });
      expect(words(await notice.textContent())).toContain(strings['shell.failure.no-answer']);
      await expect(notice.locator('a')).toHaveText(strings['shell.failure.open-log']);
      await expect(notice.locator('a')).toHaveAttribute('href', '#/log');
      await expect(page.locator('ocu-progress-line')).toHaveCount(0);
      await expect(page.locator('ocu-approve-notice')).toHaveCount(0);
      await expect(page.locator('ocu-option-block ocu-button-primary button')).toHaveCount(0);
      expect(sent, 'the Approve was sent once and never again').toBe(1);
      await expect(page.locator('ocu-guide-strip .part').first().locator('li.step').nth(2), 'the guide is told of no applied Approve').not.toHaveClass(/done/);
      expect(problems, 'no TypeError reaches the page').toEqual([]);
    });
  });

  for (const [width, height] of [
    [600, 700],
    [768, 1024],
  ]) {
    test.describe(`at ${width} by ${height}`, () => {
      test.use({ viewport: { width, height } });

      test('the header is sticky at top 0 while the window scrolls (DW-652)', async ({ page }) => {
        const problems: string[] = [];
        await openHome(page, problems);
        await stickyAtTop(page);
        expect(problems).toEqual([]);
      });
    });
  }

  // The line that names the product's issue: every decision the list serves, opened by its address (of the five kinds, those the
  // stack's steps list), is open and shows the open sentence with the issue uid GET /v1/decisions/<uid> serves, in whole words at
  // 390 px, with no sideways scroll.
  test.describe('at 390 px wide', () => {
    test.use({ viewport: { width: 390, height: 800 } });

    test('every listed decision shows the open issue line with the id the API serves, in whole words', async ({ page }) => {
      const problems: string[] = [];
      const list = (await read<{ data: { groups: Array<{ decisions: Array<{ uid: string }> }> } }>(page, 'ocudocket/api/v1/decisions')).data;
      const uids = list.groups.flatMap((group) => group.decisions.map((row) => row.uid));
      expect(uids.length).toBeGreaterThan(0);
      await openHome(page, problems);
      const kinds = new Set<string>();
      for (const uid of uids) {
        const served = (await read<{ data: { kind: string; issueUid: string | null; state: string } }>(page, `ocudocket/api/v1/decisions/${uid}`)).data;
        kinds.add(served.kind);
        expect(served.state, uid).toBe('open');
        expect(typeof served.issueUid === 'string' && served.issueUid !== '', `${uid} is served with an issue uid`).toBe(true);
        await page.evaluate((hash) => {
          window.location.hash = hash;
        }, `#/decisions/${uid}`);
        const line = page.locator('ocu-decision-detail section.panel > .issue');
        await expect(line, uid).toHaveCount(1);
        await expect(line, uid).toHaveText(fill('decision-detail.issue.open', { issue: served.issueUid as string }));
        await drawn(page);
        expect(await wordsOnTwoLines(page.locator('ocu-decision-detail')), `${uid} at 390 px`).toEqual([]);
        expect(await noSideways(page), `${uid} does not scroll sideways`).toBe(true);
      }
      // The stack lists the decisions of steps 1 and 2a (stop buying and the shipping rule); each is one of the five kinds.
      expect(kinds.has('stop-buying'), 'the named decision is listed').toBe(true);
      for (const kind of kinds) expect(['stop-buying', 'shipping-rule', 'move-suppliers', 'order-short-parts', 'short-today'], kind).toContain(kind);
      expect(problems).toEqual([]);
    });
  });

  for (const width of [320, 375]) {
    test.describe(`at ${width} px wide`, () => {
      test.use({ viewport: { width, height: 700 } });

      /** The page does not scroll sideways, and nothing in the guide's strip ends past the page's width. */
      async function fits(page: Page): Promise<void> {
        const sizes = await page.evaluate(() => ({ scroll: document.documentElement.scrollWidth, client: document.documentElement.clientWidth }));
        expect(sizes.scroll).toBeLessThanOrEqual(sizes.client);
        const ends = await page.locator('ocu-guide-strip, ocu-guide-strip *').evaluateAll((nodes) => nodes.map((node) => node.getBoundingClientRect().right));
        expect(Math.max(...ends)).toBeLessThanOrEqual(width + 0.5);
      }

      test('the header scrolls with the page and the marked row opens by a click (DW-652)', async ({ page }) => {
        const problems: string[] = [];
        await openHome(page, problems);
        await expect(page.locator(PILL)).toHaveCount(1);
        const header = page.locator('ocu-app-header');
        await expect(header).toHaveCSS('position', 'static');
        const measured = await page.evaluate(() => ({
          height: document.querySelector('ocu-app-header')?.getBoundingClientRect().height ?? 0,
          ends: [...document.querySelectorAll('ocu-app-header, ocu-app-header *')].map((node) => node.getBoundingClientRect().right),
          scroll: document.documentElement.scrollWidth,
          client: document.documentElement.clientWidth,
        }));
        console.log(`header height at ${width}: ${Math.round(measured.height)} px`);
        expect(Math.max(...measured.ends)).toBeLessThanOrEqual(width + 0.5);
        expect(measured.scroll).toBeLessThanOrEqual(measured.client);
        expect(measured.height, 'the header is short once its groups wrap').toBeLessThan(200);
        await expect(page.locator('ocu-app-header .group.start .readout')).toBeVisible();
        // The as-of readout keeps whole words: no word of its text is drawn on more than one line.
        const readout = page.locator('ocu-app-header .group.start .readout');
        const text = (await readout.innerText()).trim();
        console.log(`readout at ${width}: ${text}`);
        expect(text).not.toBe('');
        expect(await wordsOnTwoLines(readout)).toEqual([]);
        const row = page.locator('ocu-decision-row', { has: page.locator('ocu-status-pill[data-tone="guide"]') }).locator('button.row');
        // The row's center goes to 100 px below the top of the window, where a header stuck at the top would be, and the point there
        // is read in the same step; the row is put back there if the shell has moved the window since.
        await expect
          .poll(
            () =>
              row.evaluate((node) => {
                const before = node.getBoundingClientRect();
                window.scrollBy(0, before.top + before.height / 2 - 100);
                const rect = node.getBoundingClientRect();
                const center = rect.top + rect.height / 2;
                const at = document.elementFromPoint(rect.left + rect.width / 2, center);
                return { center, atHundred: Math.abs(center - 100) < 1, row: at !== null && node.contains(at) };
              }),
            { message: "the marked row's center is 100 px below the top of the window, and the point there is the row" },
          )
          .toMatchObject({ atHundred: true, row: true });
        const { detail } = await openMarked(page);
        await expectStepTwoLine(page, detail);
        expect(problems).toEqual([]);
      });

      test('the page does not scroll sideways and the list reads at phone width with the guide on at step 1 (DW-346)', async ({ page }) => {
        const problems: string[] = [];
        await openHome(page, problems);
        await expect(page.locator('ocu-guide-strip .next-words')).toHaveText(strings['guide-part-one.open.first']);
        await expect(page.locator(PILL)).toHaveCount(1);
        await fits(page);
        expect(words(await page.locator('ocu-guide-strip .next-words').textContent())).toBe(strings['guide-part-one.open.first']);
        // The list reads at this width: every decision title keeps whole words, and every row's money and chevron end inside the window.
        const titles = page.locator('ocu-decision-row .title');
        const count = await titles.count();
        expect(count).toBeGreaterThan(0);
        for (let at = 0; at < count; at += 1) expect(await wordsOnTwoLines(titles.nth(at)), `the title of row ${at} at phone width`).toEqual([]);
        for (const part of ['.money', '.chevron']) {
          const ends = await page.locator(`ocu-decision-row ${part}`).evaluateAll((nodes) => nodes.map((node) => node.getBoundingClientRect().right));
          expect(ends.length, part).toBe(count);
          for (const end of ends) expect(end, `${part} ends inside the window`).toBeLessThanOrEqual(width + 0.5);
        }
        expect(problems).toEqual([]);
      });

      test('the opened decision does not scroll sideways with the guide on at step 2 (DW-346)', async ({ page }) => {
        const problems: string[] = [];
        await openHome(page, problems);
        await expect(page.locator(PILL)).toHaveCount(1);
        await openMarked(page);
        await expect(page.locator('ocu-guide-strip .part').first().locator('li.step').nth(1)).toHaveAttribute('aria-current', 'step');
        await drawn(page);
        await fits(page);
        expect(problems).toEqual([]);
      });
    });
  }
});
