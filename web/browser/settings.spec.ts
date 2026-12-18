import fs from 'node:fs';
import path from 'node:path';

import { APIResponse, Page, expect, test } from '@playwright/test';

import { runCi } from '../tools/common.mjs';
import { address, password, root, signIn, stackName, user } from './stack';
import { watchProblems } from './watch';

// The journey "Sam returns to 21 days" (Story 16.3) on a served instance in Chromium at 1024 by 768, once in light and once in dark.
// It runs only when OCD_SCREEN_STACK names a ci/stack.sh stack that was installed with OCUDOCKET_STEPS="1 2a" and has had nothing
// run after the install (or only a reset): the minimum days are 21. Each round presses for real: the minimum days go to 14 and back
// to 21, so the spec ends where it began; a round that stops partway puts them back to 21 through the API. It reads OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER and
// OCD_SCREEN_PASSWORD, which are never printed. The catalogs' texts come from the catalog classes (ci/catalogs.py dump) and the
// reference figures from expected/, because the install tier runs this file in a checkout where the generators have not run. Each
// round: "Settings" under "Other views"; the panel's 5 rows with "21 days" current; the choice of 14 and its press, with no dialog,
// the progress line within a second and the notice "Done." with the answer's own sentence, which names the two shippable figures, and the link to the decision log;
// the home tile with the 14-day figure and the changed mark; where the strip serves the pack-first list, its figures changed; the
// way back to 21; and the two new entries of the decision log, newest first.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;
const figures = (JSON.parse(fs.readFileSync(path.join(root, 'expected', 'supplied', '2026-12-11', 'step-1-engine.json'), 'utf8')) as { figures: Record<string, number> }).figures;
const at = (days: number): string => figures[`stock.shippable.${days}.units`].toLocaleString('en-US');

const PACK_FIRST = 'pack-first-list__all';
const ROWS = 'ocu-settings-panel .box > .row';
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();
const choice = (days: number): string => strings['log.setting.choice'].replace('{days}', String(days));

interface Setting {
  id: string;
  value: string;
  choices?: Array<{ days: number; text: string; current: boolean }>;
}
interface LogEntry {
  id: string;
  title: string;
  choice: string;
  result: string;
  byLine: string;
}

const apiUrl = (apiPath: string): string => new URL(apiPath.replace(/^\//, ''), new URL(address).origin + '/').toString();
const basic = (): Record<string, string> => ({ authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}` });

/** The answer of a GET on the stack's API, signed in as the account. */
async function read<T>(page: Page, apiPath: string): Promise<T> {
  const response: APIResponse = await page.request.get(apiUrl(apiPath), { headers: basic() });
  expect(response.status(), apiPath).toBe(200);
  return ((await response.json()) as { data: T }).data;
}

const packFirstFigures = async (page: Page): Promise<string | null> => {
  const strip = await read<{ jobs: Array<{ uid: string; kind: string; figures: string }> }>(page, 'ocudocket/api/v1/strip');
  return strip.jobs.find((job) => job.uid === PACK_FIRST || job.kind === 'pack-first-list')?.figures ?? null;
};

/** The 8th tile reads `days`' figure and carries the changed mark and its pill. */
async function expectTile(page: Page, days: number): Promise<void> {
  const tile = page.locator('.grid > ocu-kpi-tile').nth(7);
  await expect(tile.locator(':scope > .name')).toHaveText(strings['shippable.kpi.name']);
  await expect(tile.locator('.figure-line .type-figure')).toHaveText(at(days));
  await expect(tile.locator('.figure-line .type-body')).toHaveText(strings['shippable.kpi.units']);
  await expect(tile.locator('.kpi-tile-changed')).toHaveCount(1);
  await expect(tile.locator('ocu-status-pill')).toHaveText(strings['kpis.tile.changed']);
}

/** Chooses `days` in the panel and presses the button once; answers the sentence of the PUT answer and the milliseconds from the press to the progress line. */
async function change(page: Page, from: number, days: number): Promise<{ sentence: string; progressAfter: number }> {
  await page.locator('ocu-settings-panel .segment').filter({ hasText: new RegExp(`^\\s*${days} days`) }).click();
  const button = page.locator('ocu-settings-panel ocu-button-primary button');
  await expect(button).toHaveText(choice(days));
  await expect(button).toBeEnabled();
  await page.evaluate(() => {
    const seen = window as unknown as { ocuProgressAt: number | null };
    seen.ocuProgressAt = null;
    new MutationObserver(() => {
      if (seen.ocuProgressAt === null && document.querySelector('ocu-settings-panel ocu-progress-line') !== null) seen.ocuProgressAt = performance.now();
    }).observe(document.body, { childList: true, subtree: true });
  });
  const put = page.waitForResponse((response) => new URL(response.url()).pathname.endsWith('/v1/settings/minimum-days') && response.request().method() === 'PUT');
  const sent = await page.evaluate(() => performance.now());
  await button.click();
  const answer = await put;
  expect(answer.status()).toBe(200);
  expect(answer.request().postDataJSON()).toEqual({ oldValue: from, newValue: days });
  const served = ((await answer.json()) as { data: { outcome: string; sentence: string } }).data;
  expect(served.outcome).toBe('applied');
  const shown = await page.evaluate(() => (window as unknown as { ocuProgressAt: number | null }).ocuProgressAt);
  expect(shown, 'the progress line stood in the row').not.toBeNull();
  await expect(page.locator('dialog[open]')).toHaveCount(0);
  return { sentence: served.sentence, progressAfter: (shown ?? Number.POSITIVE_INFINITY) - sent };
}

test.describe('Sam returns to 21 days, on a stack installed with steps 1 and 2a', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 240_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  // A round that stopped after its change to 14 leaves the stack there: put the minimum days back to 21, so the next run starts where the journey begins.
  test.afterEach(async ({ page }) => {
    if (!address || !user || !password) return;
    const minimum = (await read<Setting[]>(page, 'ocudocket/api/v1/settings')).find((setting) => setting.id === 'minimum-days');
    const now = minimum?.choices?.find((one) => one.current)?.days;
    if (now === undefined || now === 21) return;
    const back = await page.request.put(apiUrl('ocudocket/api/v1/settings/minimum-days'), { headers: basic(), data: { oldValue: now, newValue: 21 } });
    expect(back.status(), 'the minimum days put back to 21').toBe(200);
  });

  for (const scheme of ['light', 'dark'] as const) {
    test(`21 to 14 and back to 21, with the notices, the tile's mark, the pack-first figures and two log entries, in ${scheme} mode`, async ({ page }) => {
      if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
      await page.emulateMedia({ colorScheme: scheme });
      const problems: string[] = [];
      await watchProblems(page, problems, true);
      const logBefore = new Set((await read<LogEntry[]>(page, 'ocudocket/api/v1/log')).map((entry) => entry.id));
      const packBefore = await packFirstFigures(page);
      await page.goto(`${address}#/`);
      await signIn(page);
      await page.locator('.grid > ocu-kpi-tile').first().waitFor();

      // 1. "Settings" sits under "Other views".
      await expect(page.locator('ocu-view-entries h2')).toHaveText(strings['views.list.heading']);
      const link = page.locator('ocu-view-entries a').filter({ hasText: strings['settings.view.title'] });
      await expect(link).toHaveCount(1);

      // 2. Open it: 5 rows, and the minimum days "21 days" is current.
      const listed = page.waitForResponse((response) => new URL(response.url()).pathname.endsWith('/v1/settings') && response.request().method() === 'GET');
      await link.click();
      const settings = ((await (await listed).json()) as { data: Setting[] }).data;
      await page.locator(ROWS).first().waitFor();
      await expect(page.locator(ROWS)).toHaveCount(5);
      expect(new URL(page.url()).hash).toBe('#/settings');
      const minimum = settings.find((setting) => setting.id === 'minimum-days');
      expect(minimum?.choices?.find((one) => one.current)?.days).toBe(21);
      expect(minimum?.value).toBe('21 days');
      await expect(page.locator(ROWS).first().locator('.value')).toHaveText('21 days');

      // 3. Choose 14 and press: no dialog, the progress line within a second, then "Done." and the answer's own sentence.
      const down = await change(page, 21, 14);
      expect(down.progressAfter).toBeLessThan(1000);
      expect(down.sentence).toContain(at(21));
      expect(down.sentence).toContain(at(14));
      const notice = page.locator('ocu-settings-panel ocu-approve-notice ocu-result-notice');
      await expect(notice).toHaveCount(1);
      await expect(notice.locator('.lead')).toHaveText(strings['press.notice.done']);
      await expect(notice).toHaveText(`${strings['press.notice.done']} ${down.sentence} ${strings['press.notice.log']}`, { useInnerText: true });
      await expect(page.locator(ROWS).first().locator('.value')).toHaveText('14 days');

      // 4. Back home: the 8th tile reads the 14-day figure, with the mark and "Changed".
      await page.locator('ocu-settings-panel ocu-back-link').click();
      await page.locator('.grid > ocu-kpi-tile').nth(7).waitFor();
      await expectTile(page, 14);

      // 5. Where the strip serves the pack-first list, its figures differ from those before the change.
      const packDown = await packFirstFigures(page);
      if (packBefore !== null) expect(packDown).not.toBe(packBefore);

      // 6. Settings again: back to 21, with the 14 to 21 figures in the notice and the mark on the tile.
      await link.click();
      await page.locator(ROWS).first().waitFor();
      await expect(page.locator(ROWS).first().locator('.value')).toHaveText('14 days');
      const up = await change(page, 14, 21);
      expect(up.progressAfter).toBeLessThan(1000);
      expect(up.sentence).toContain(at(14));
      expect(up.sentence).toContain(at(21));
      await expect(page.locator('ocu-settings-panel ocu-approve-notice ocu-result-notice')).toHaveText(`${strings['press.notice.done']} ${up.sentence} ${strings['press.notice.log']}`, { useInnerText: true });
      await expect(page.locator(ROWS).first().locator('.value')).toHaveText('21 days');
      await page.locator('ocu-settings-panel ocu-back-link').click();
      await page.locator('.grid > ocu-kpi-tile').nth(7).waitFor();
      await expectTile(page, 21);
      if (packBefore !== null) expect(await packFirstFigures(page)).toBe(packBefore);

      // 7. The log holds the two new entries, newest first: the way back, then the way down, each done through Sam's screen.
      const fresh = (await read<LogEntry[]>(page, 'ocudocket/api/v1/log')).filter((entry) => !logBefore.has(entry.id));
      expect(fresh.map((entry) => [entry.title, entry.choice, entry.result])).toEqual([
        [strings['settings.minimum-days.name'], choice(21), 'done'],
        [strings['settings.minimum-days.name'], choice(14), 'done'],
      ]);
      const channel = strings['log.by.screen'].replace('By {who}. ', '');
      for (const entry of fresh) expect(words(entry.byLine)).toContain(channel);
      expect(problems).toEqual([]);
    });
  }
});
