import fs from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { strings } from '../src/generated/strings';
import { cssRgb as rgb } from '../tools/gen-tokens.mjs';
import { exampleOf, readContract } from '../tools/contract-examples.mjs';
import { serveDist } from '../tools/serve-dist.mjs';
import { Instance, box, boxesOf, contrastOf, designTokens, newInstance, style, stubInstance, watchProblems } from './stub';

// The settings view in Chromium, in light and in dark, on the settings harness of the gallery build (dist-gallery/, address
// `?settings`): the real root component with the settings area's real route and entry. The API is stubbed through page.route and
// answers the contract's own examples of contract/settings.json. It checks that each row is at least 68 px high, the segment box is
// 48 px high with equal segments, the box border and dividers, the chosen segment's fill and the others', the contrast of every text,
// the focus ring on the radio, the progress line within a second of the press, the no-answer-yet notice at 65 s with the button back,
// the failure notice with the decision-log pointer for a change answered 200 with an empty body (DW-698), the warning notice that
// says the outcome is not known yet for a change answered 503 no-outcome, and its drop once the list reads the pressed value,
// and the entry under "Other views". Colors and sizes come from the DESIGN.md front matter; the catalog's words are read from the
// generated strings and the API's texts are pinned as served. A page error or a console error fails the test.
const { colors, spacing, px, typography } = designTokens();
const contract = readContract('settings');
const SOFT = new Set(['soft-goods-categories', 'unreliable-share']);
type Row = { id: string; name: string; value: string; affects: string; changeable: boolean; choices?: Array<{ days: number; text: string; saves: string; shelfLifeLeft: string; current: boolean }> };
const rows = (): Row[] => (exampleOf(contract, 'listSettings', 'seven') as { data: Row[] }).data.filter((row) => !SOFT.has(row.id));
const applied = (): unknown => {
  const answer = exampleOf(contract, 'changeMinimumDays', 'applied') as { data: Record<string, unknown> };
  return { ...answer, data: { ...answer.data, sentence: 'The minimum days are set.' } };
};

/** The served rows with `days` as the current choice of the setting that can change. */
const rowsWithCurrent = (days: number): Row[] => {
  const list = rows();
  for (const row of list) for (const choice of row.choices ?? []) choice.current = choice.days === days;
  return list;
};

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
  puts: unknown[];
}

/** Stubs the instance and the two settings calls (the PUT is answered by `put`, which may wait), opens `address` of the settings harness and waits for the fonts. */
async function open(page: Page, address: string, put: () => Promise<unknown> = () => Promise.resolve(applied()), features = ['status', 'kpis', 'settings']): Promise<Opened> {
  const instance = newInstance({ features });
  const seen: Opened = { problems: watchProblems(page), instance, puts: [] };
  await stubInstance(page, instance);
  await page.route('**/ocudocket/api/v1/settings', (route) => route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ ...(exampleOf(contract, 'listSettings', 'seven') as object), data: rows() }) }));
  await page.route('**/ocudocket/api/v1/settings/minimum-days', async (route) => {
    seen.puts.push(route.request().postDataJSON());
    const body = await put();
    return route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify(body) });
  });
  await page.goto(`${server.url}?settings${address}`);
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return seen;
}

const ROW = 'ocu-settings-panel .box > .row';
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, viewport: { width: 1024, height: 768 }, timezoneId: 'America/New_York', locale: 'en-US' });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('the box border and the dividers between the segments are line-strong at the control border', async ({ page }) => {
      const seen = await open(page, '#/settings');
      await page.locator(ROW).first().waitFor();
      const segments = page.locator('ocu-settings-panel .segment');
      await expect(segments).toHaveCount(4);
      // Chromium computes a border width at a whole pixel at one device pixel to the CSS pixel, so the 1.5 px of the control border is
      // read from the token and from the rules that apply it, as the shared components' check does.
      const rules = await page.evaluate(() => {
        const found: string[] = [];
        for (const sheet of Array.from(document.styleSheets)) {
          for (const rule of Array.from(sheet.cssRules)) if (rule instanceof CSSStyleRule && /\.segment\b/.test(rule.selectorText)) found.push(rule.cssText);
        }
        return { token: getComputedStyle(document.documentElement).getPropertyValue('--spacing-control-border').trim(), found };
      });
      expect(rules.token).toBe(`${px('control-border') / 16}rem`);
      expect(rules.found.some((rule) => /border-width: var\(--spacing-control-border\) 0(px)? var\(--spacing-control-border\) var\(--spacing-control-border\)/.test(rule))).toBe(true);
      expect(rules.found.some((rule) => /border-right-width: var\(--spacing-control-border\)/.test(rule))).toBe(true);
      const border = await Promise.all((await segments.all()).map((segment) => style(segment, 'border-top-color', 'border-top-width', 'border-bottom-width', 'border-left-width', 'border-right-width', 'border-top-style')));
      border.forEach(([topColor, top, bottom, left, right, line], index) => {
        expect([topColor, line]).toEqual([color('line-strong'), 'solid']);
        for (const width of [top, bottom, left]) expect(Number.parseFloat(width)).toBeGreaterThanOrEqual(1);
        expect(Number.parseFloat(right)).toBe(index === 3 ? Number.parseFloat(top) : 0);
      });
      expect(seen.problems).toEqual([]);
    });

    test('every row is at least 68 px high, the segment box is 48 px high with four equal segments', async ({ page }) => {
      const seen = await open(page, '#/settings');
      await page.locator(ROW).first().waitFor();
      await expect(page.locator('ocu-settings-panel h1')).toHaveText(strings['settings.view.title']);
      const heights = (await boxesOf(page.locator(ROW))).map((one) => one.height);
      expect(heights).toHaveLength(rows().length);
      for (const height of heights) expect(height).toBeGreaterThanOrEqual(px('row-min-height') - 0.5);
      const segments = page.locator('ocu-settings-panel .segment');
      await expect(segments).toHaveCount(4);
      const boxes = await boxesOf(segments);
      for (const one of boxes) expect(one.height).toBeCloseTo(px('control-lg'), 0);
      for (const one of boxes) expect(Math.abs(one.width - boxes[0].width)).toBeLessThanOrEqual(1);
      expect(boxes[0].top).toBeCloseTo(boxes[3].top, 0);
      expect(seen.problems).toEqual([]);
    });

    test('each row has the name in body-strong over the muted affects line and the value in title at the right; a fixed row says "Set at install" in muted ink with no control, no icon and no chevron (QA)', async ({ page }) => {
      const seen = await open(page, '#/settings');
      await page.locator(ROW).first().waitFor();
      const served = rows();
      const lines = page.locator(`${ROW} .line`);
      await expect(lines).toHaveCount(served.length);
      for (const [index, setting] of served.entries()) {
        const line = lines.nth(index);
        const [name, affects, value] = [line.locator('.name'), line.locator('.affects'), line.locator('.value')];
        await expect(name).toHaveText(setting.name);
        await expect(affects).toHaveText(setting.affects);
        await expect(value).toHaveText(setting.value);
        const [n, a, v, whole] = [await box(name), await box(affects), await box(value), await box(line)];
        expect(a.top, `${setting.id}: the affects line stands under the name`).toBeGreaterThanOrEqual(n.bottom - 0.5);
        expect(v.left, `${setting.id}: the value stands at the right of the name`).toBeGreaterThanOrEqual(Math.max(n.right, a.right) - 0.5);
        expect(whole.right - v.right, `${setting.id}: the value ends at the row's right edge`).toBeLessThanOrEqual(1);
        expect(await style(name, 'font-size', 'font-weight', 'line-height', 'color')).toEqual([typography['body-strong'].fontSize, typography['body-strong'].fontWeight, typography['body-strong'].lineHeight, color('ink')]);
        expect(await style(affects, 'color')).toEqual([color('ink-muted')]);
        expect(await style(value, 'font-size', 'font-weight', 'color')).toEqual([typography['title'].fontSize, typography['title'].fontWeight, color('ink')]);
        const fixed = page.locator(ROW).nth(index).locator('.fixed');
        if (setting.changeable) {
          await expect(fixed).toHaveCount(0);
        } else {
          await expect(fixed).toHaveText(strings['settings.row.fixed']);
          expect(await style(fixed, 'color')).toEqual([color('ink-muted')]);
          await expect(page.locator(ROW).nth(index).locator('input, button, a, ocu-icon, svg, ocu-button-primary, ocu-button-secondary, [role="button"]')).toHaveCount(0);
        }
      }
      expect(seen.problems).toEqual([]);
    });

    test('the chosen segment is filled with the action color and on-action text, the others are the surface with ink, each with the two readings under it, and every text has its contrast', async ({ page }) => {
      const seen = await open(page, '#/settings');
      await page.locator(ROW).first().waitFor();
      const choices = rows()[0].choices ?? [];
      const segments = page.locator('ocu-settings-panel .segment');
      const look = async (): Promise<string[][]> => Promise.all((await segments.all()).map((segment) => style(segment, 'background-color', 'color')));
      const current = choices.findIndex((choice) => choice.current);
      let seenLooks = await look();
      seenLooks.forEach((one, index) => expect(one, `segment ${index}`).toEqual(index === current ? [color('action'), color('on-action')] : [color('surface'), color('ink')]));
      await expect(segments.nth(current).locator('ocu-icon')).toHaveCount(1);
      await expect(page.locator('ocu-settings-panel .segment ocu-icon')).toHaveCount(1);
      expect(await page.locator('ocu-settings-panel .segment .text-label').allTextContents()).toEqual(choices.map((choice) => choice.text));
      const under = await page.locator('ocu-settings-panel .under').evaluateAll((nodes) => nodes.map((node) => Array.from(node.children).map((child) => (child.textContent ?? '').replace(/\s+/g, ' ').trim())));
      expect(under).toEqual(choices.map((choice) => [strings['settings.panel.saves'], choice.saves, strings['settings.panel.shelf-life'], choice.shelfLifeLeft]));
      await segments.nth(1).click();
      await expect.poll(look, { message: 'the chosen segment takes the fill' }).toEqual(choices.map((_, index) => (index === 1 ? [color('action'), color('on-action')] : [color('surface'), color('ink')])));
      expect(seen.puts).toEqual([]);
      for (const found of await contrastOf(page, 'ocu-settings-panel')) expect(found.ratio, found.text).toBeGreaterThanOrEqual(found.floor);
      expect(seen.problems).toEqual([]);
    });

    test('the radio takes the global focus ring, and the arrow keys move the choice', async ({ page }) => {
      const seen = await open(page, '#/settings');
      await page.locator(ROW).first().waitFor();
      const radios = page.locator('ocu-settings-panel input[type="radio"]');
      await expect(radios).toHaveCount(4);
      for (let turn = 0; turn < 20; turn += 1) {
        await page.keyboard.press('Tab');
        if (await radios.evaluateAll((nodes) => nodes.includes(document.activeElement as HTMLInputElement))) break;
      }
      expect(await radios.evaluateAll((nodes) => nodes.indexOf(document.activeElement as HTMLInputElement))).toBe(0);
      const ring = await page.evaluate(() => {
        const computed = getComputedStyle(document.activeElement as Element);
        return [computed.outlineStyle, computed.outlineWidth, computed.outlineColor];
      });
      expect(ring).toEqual(['solid', spacing['focus-ring'], color('focus')]);
      await page.keyboard.press('ArrowRight');
      await expect(radios.nth(1)).toBeChecked();
      await expect(page.locator('ocu-settings-panel ocu-button-primary button')).toHaveText(strings['log.setting.choice'].replace('{days}', '14'));
      expect(seen.problems).toEqual([]);
    });

    test('the change shows the progress line within a second of the press, then the notice with the served sentence', async ({ page }) => {
      const seen = await open(page, '#/settings', async () => {
        await new Promise((done) => setTimeout(done, 3000));
        return applied();
      });
      await page.locator(ROW).first().waitFor();
      await page.locator('ocu-settings-panel .segment').nth(1).click();
      const button = page.locator('ocu-settings-panel ocu-button-primary button');
      await expect(button).toBeEnabled();
      await button.click();
      await expect(page.locator('ocu-settings-panel ocu-button-primary ocu-progress-line')).toHaveText(strings['settings.panel.changing'].replace('{days}', '14'), { timeout: 1000 });
      await expect(page.locator('ocu-settings-panel ocu-approve-notice ocu-result-notice')).toContainText('The minimum days are set.', { timeout: 10_000 });
      await expect(page.locator('ocu-settings-panel ocu-approve-notice .lead')).toHaveText(strings['press.notice.done']);
      expect(seen.puts).toEqual([{ oldValue: 21, newValue: 14 }]);
      expect(seen.problems).toEqual([]);
    });

    test('the done notice holds "Done." and the served sentence only: the served effect lines are not repeated beside it (QA)', async ({ page }) => {
      const seen = await open(page, '#/settings');
      await page.locator(ROW).first().waitFor();
      await page.locator('ocu-settings-panel .segment').nth(1).click();
      await page.locator('ocu-settings-panel ocu-button-primary button').click();
      const notice = page.locator('ocu-settings-panel ocu-approve-notice ocu-result-notice');
      await expect(notice).toBeVisible();
      // The answer served by the stub does carry an effect line, so that a screen that passed it on would show one.
      expect(((applied() as { data: { effect: unknown[] } }).data.effect).length).toBeGreaterThan(0);
      await expect(notice).toHaveText(`${strings['press.notice.done']} The minimum days are set.`, { useInnerText: true });
      await expect(notice.locator('.shown, .spoken')).toHaveCount(0);
      expect(seen.puts).toEqual([{ oldValue: 21, newValue: 14 }]);
      expect(seen.problems).toEqual([]);
    });

    test('a call that never answers shows the no-answer-yet notice at 65 s and gives the button back for the next press', async ({ page }) => {
      await page.clock.install();
      const seen = await open(page, '#/settings', () => new Promise(() => undefined));
      await page.locator(ROW).first().waitFor();
      await page.locator('ocu-settings-panel .segment').nth(1).click();
      await page.locator('ocu-settings-panel ocu-button-primary button').click();
      await expect(page.locator('ocu-settings-panel ocu-button-primary ocu-progress-line')).toBeVisible();
      await page.clock.fastForward(64_000);
      await expect(page.locator('ocu-settings-panel ocu-result-notice')).toHaveCount(0);
      await page.clock.fastForward(2000);
      const notice = page.locator('ocu-settings-panel ocu-result-notice');
      await expect(notice).toHaveText(strings['press.notice.no-answer-yet']);
      await expect(page.locator('ocu-settings-panel ocu-button-primary button')).toBeEnabled();
      expect(seen.puts).toHaveLength(1);
      expect(await style(notice, 'border-left-color')).toEqual([color('warning-ink')]);
      expect(seen.problems).toEqual([]);
    });

    test('a change answered 200 with an empty body shows the failure notice with the decision-log pointer and sends once (DW-698)', async ({ page }) => {
      const seen = await open(page, '#/settings', undefined, ['status', 'kpis', 'settings', 'log']);
      let sent = 0;
      await page.route('**/ocudocket/api/v1/settings/minimum-days', (route) => {
        sent += 1;
        return route.fulfill({ status: 200, contentType: 'application/json', body: '' });
      });
      await page.locator(ROW).first().waitFor();
      await page.locator('ocu-settings-panel .segment').nth(1).click();
      await page.locator('ocu-settings-panel ocu-button-primary button').click();
      const notice = page.locator('ocu-settings-panel ocu-failure-notice');
      await expect(notice).toContainText(strings['shell.failure.no-answer']);
      await expect(notice.locator('a.link')).toHaveAttribute('href', '#/log');
      await expect(page.locator('ocu-settings-panel ocu-progress-line')).toHaveCount(0);
      expect(sent).toBe(1);
      expect(seen.problems).toEqual([]);
    });

    test('a change answered 503 no-outcome shows the warning notice that says the outcome is not known yet with the decision-log pointer, offers the button again, and drops the notice once the list reads the pressed value (DW-757)', async ({ page }) => {
      const seen = await open(page, '#/settings', undefined, ['status', 'kpis', 'settings', 'log']);
      await page.route('**/ocudocket/api/v1/settings/minimum-days', (route) => {
        seen.puts.push(route.request().postDataJSON());
        return route.fulfill({ status: 503, contentType: 'application/json', body: JSON.stringify({ code: 'no-outcome', message: strings['common.error.no-outcome'] }) });
      });
      await page.locator(ROW).first().waitFor();
      await page.locator('ocu-settings-panel .segment').nth(1).click();
      await page.locator('ocu-settings-panel ocu-button-primary button').click();
      const notice = page.locator('ocu-settings-panel ocu-result-notice');
      await expect(notice).toBeVisible();
      await expect(notice.locator('p.sentence')).toHaveText([strings['press.notice.no-outcome'], strings['shell.failure.no-answer']]);
      await expect(notice.locator('a.link')).toHaveText(strings['shell.failure.open-log']);
      await expect(notice.locator('a.link')).toHaveAttribute('href', '#/log');
      expect(await style(notice, 'background-color', 'border-left-color')).toEqual([color('warning-soft'), color('warning-ink')]);
      for (const item of await contrastOf(page, 'ocu-settings-panel ocu-result-notice')) expect(item.ratio, `"${item.text}"`).toBeGreaterThanOrEqual(item.floor);
      await expect(page.locator('ocu-settings-panel ocu-failure-notice')).toHaveCount(0);
      await expect(page.locator('ocu-settings-panel').getByText(strings['shell.failure.message'])).toHaveCount(0);
      await expect(page.locator('ocu-settings-panel ocu-button-primary button')).toBeEnabled();
      await page.route('**/ocudocket/api/v1/settings', (route) => route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ ...(exampleOf(contract, 'listSettings', 'seven') as object), data: rowsWithCurrent(14) }) }));
      seen.instance.stateVersion = '1-6';
      await expect(notice).toHaveCount(0, { timeout: 15_000 });
      expect(seen.puts).toEqual([{ oldValue: 21, newValue: 14 }]);
      expect(seen.problems.filter((problem) => !problem.includes('503'))).toEqual([]);
    });

    for (const guide of [true, false]) {
      test(`"Settings" stands under "Other views" with the guide ${guide ? 'on' : 'off'}, and its link opens the view`, async ({ page }) => {
        const seen = await open(page, '#/');
        await page.locator('ocu-view-entries a').first().waitFor();
        await page.evaluate((on) => (window as unknown as { ocuGuide: (on: boolean) => void }).ocuGuide(on), guide);
        await expect(page.locator('ocu-view-entries h2')).toHaveText(strings['views.list.heading']);
        const links = page.locator('ocu-view-entries a');
        expect((await links.allTextContents()).map(words)).toEqual([strings['settings.view.title']]);
        await links.first().click();
        await page.locator(ROW).first().waitFor();
        expect(new URL(page.url()).hash).toBe('#/settings');
        expect(seen.problems).toEqual([]);
      });
    }

    test('without the settings feature there is no entry', async ({ page }) => {
      const seen = await open(page, '#/', undefined, ['status', 'kpis']);
      await expect(page.locator('ocu-view-entries a')).toHaveCount(0);
      expect(seen.problems).toEqual([]);
    });

    test('while changes are stopped the minimum days shows its value with no control', async ({ page }) => {
      const instance = newInstance({ features: ['status', 'kpis', 'settings'], changesStopped: true });
      const problems = watchProblems(page);
      await stubInstance(page, instance);
      await page.route('**/ocudocket/api/v1/settings', (route) => route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ ...(exampleOf(contract, 'listSettings', 'seven') as object), data: rows() }) }));
      await page.goto(`${server.url}?settings#/settings`);
      await page.locator(ROW).first().waitFor();
      await expect(page.locator('ocu-settings-panel input, ocu-settings-panel ocu-button-primary')).toHaveCount(0);
      await expect(page.locator('ocu-settings-panel .fixed')).toHaveCount(rows().length - 1);
      expect(problems).toEqual([]);
    });
  });
}

