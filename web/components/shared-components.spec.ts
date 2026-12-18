import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { strings } from '../src/generated/strings';
import { repositoryRoot } from '../tools/common.mjs';
import { DESIGN_PATH, cssRgb as rgb, modeColors, parseFrontMatter } from '../tools/gen-tokens.mjs';
import { serveDist } from '../tools/serve-dist.mjs';

// The shared components of web/src/app/shell in Chromium, in light and in dark, on the gallery build (dist-gallery/), which this
// file serves itself on a free port: no instance, no fixed port. Every expected color, and every size and type a component's
// tokens name, comes from the DESIGN.md front matter, read through the tokens generator; the values the story's matrix states
// outright (an inline link's 26 px line, the 3 px underline offset, a full radius, the 42% bar and its 1 s and 1.6 s, DW-38's
// icon sizes) are written as the matrix gives them. A failure to load, a page error or a console error fails the test.
const groups = parseFrontMatter(fs.readFileSync(path.join(repositoryRoot(process.cwd()), DESIGN_PATH), 'utf8'));
const colors = modeColors(groups.colors);
const spacing = Object.fromEntries(groups.spacing as Array<[string, string]>);
const px = (token: string): number => Number.parseFloat(spacing[token]);
const typography = Object.fromEntries(groups.typography as Array<[string, Record<string, string>]>);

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
}

async function open(page: Page): Promise<Opened> {
  const seen: Opened = { problems: [] };
  page.on('pageerror', (error) => seen.problems.push(`page error: ${error.message}`));
  page.on('console', (message) => {
    if (message.type() === 'error' || message.type() === 'warning') seen.problems.push(`console ${message.type()}: ${message.text()}`);
  });
  page.on('response', (response) => {
    if (response.status() >= 400) seen.problems.push(`${response.status()} ${response.url()}`);
  });
  await page.goto(server.url);
  await page.locator('[data-probe="pill-neutral"]').waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  return seen;
}

const probe = (page: Page, name: string, inner = ''): Locator => page.locator(`[data-probe="${name}"] ${inner}`.trim()).first();

async function style(locator: Locator, ...properties: string[]): Promise<string[]> {
  return locator.evaluate((element, names) => {
    const computed = getComputedStyle(element);
    return names.map((name) => computed.getPropertyValue(name));
  }, properties);
}

interface Box {
  left: number;
  top: number;
  right: number;
  bottom: number;
  width: number;
  height: number;
}

const box = (locator: Locator): Promise<Box> =>
  locator.evaluate((element) => {
    const rect = element.getBoundingClientRect();
    return { left: rect.left + scrollX, top: rect.top + scrollY, right: rect.right + scrollX, bottom: rect.bottom + scrollY, width: rect.width, height: rect.height };
  });

const TRANSPARENT = 'rgba(0, 0, 0, 0)';
const px2 = (value: string): number => Number.parseFloat(value);

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme, timezoneId: 'America/Chicago' });
    const mode = scheme === 'light' ? colors.light : colors.dark;
    const color = (key: string): string => rgb(mode[key]);

    test('each component\'s colors equal its tokens\' front matter values', async ({ page }) => {
      const seen = await open(page);
      const rows: Array<[string, string, string, string]> = [
        // [probe, inner selector, property, token or 'transparent']
        ['pill-neutral', '', 'background-color', 'neutral-soft'], ['pill-neutral', '', 'color', 'ink'],
        ['pill-recommended', '', 'background-color', 'ink'], ['pill-recommended', '', 'color', 'surface'],
        ['pill-success', '', 'background-color', 'success-soft'], ['pill-success', '', 'color', 'success-ink'],
        ['pill-success-check', '', 'background-color', 'success-soft'], ['pill-success-check', '', 'color', 'success-ink'],
        ['pill-warning', '', 'background-color', 'warning-soft'], ['pill-warning', '', 'color', 'warning-ink'],
        ['pill-guide', '', 'background-color', 'action'], ['pill-guide', '', 'color', 'on-action'],
        ['primary', 'button', 'background-color', 'action'], ['primary', 'button', 'border-top-color', 'action'], ['primary', 'button', 'color', 'on-action'],
        ['primary-large', 'button', 'background-color', 'action'], ['primary-large', 'button', 'border-top-color', 'action'], ['primary-large', 'button', 'color', 'on-action'],
        ['primary-unavailable', 'button', 'background-color', 'neutral-soft'], ['primary-unavailable', 'button', 'border-top-color', 'neutral-soft'], ['primary-unavailable', 'button', 'color', 'ink-muted'],
        ['primary-unavailable', '.reason', 'color', 'ink-muted'],
        ['secondary', 'button', 'background-color', 'transparent'], ['secondary', 'button', 'border-top-color', 'line-strong'], ['secondary', 'button', 'color', 'ink'],
        ['secondary-large', 'button', 'background-color', 'transparent'], ['secondary-large', 'button', 'border-top-color', 'line-strong'], ['secondary-large', 'button', 'color', 'ink'],
        ['secondary-action', 'button', 'background-color', 'surface'], ['secondary-action', 'button', 'border-top-color', 'action'], ['secondary-action', 'button', 'color', 'action-ink'],
        ['link-standalone', '', 'color', 'action-ink'], ['figure-link', 'button', 'color', 'action-ink'], ['back-link', 'a', 'color', 'action-ink'],
        ['progress', '', 'background-color', 'sunken'], ['progress', '', 'border-top-color', 'line'], ['progress', '.spinner', 'color', 'action-ink'],
        ['progress', '.track', 'background-color', 'action-soft'], ['progress', '.bar', 'background-color', 'action'],
        ['notice-success', '', 'background-color', 'success-soft'], ['notice-success', '', 'border-left-color', 'success-ink'],
        ['notice-success', 'ocu-icon', 'color', 'success-ink'], ['notice-success', '.lead', 'color', 'success-ink'],
        ['notice-warning', '', 'background-color', 'warning-soft'], ['notice-warning', '', 'border-left-color', 'warning-ink'],
        ['notice-warning', 'ocu-icon', 'color', 'warning-ink'], ['notice-warning', '.lead', 'color', 'warning-ink'],
        ['failure', 'ocu-result-notice', 'background-color', 'warning-soft'], ['failure', 'ocu-result-notice', 'border-left-color', 'warning-ink'],
        ['failure', 'button', 'border-top-color', 'line-strong'], ['failure', 'button', 'color', 'ink'],
        ['banner-neutral', '', 'background-color', 'neutral-soft'], ['banner-neutral', '', 'border-bottom-color', 'line'], ['banner-neutral', 'ocu-icon', 'color', 'ink-muted'],
        ['banner-warning', '', 'background-color', 'warning-soft'], ['banner-warning', 'ocu-icon', 'color', 'warning-ink'], ['banner-warning', '.lead', 'color', 'warning-ink'],
        ['banner-closable', 'button', 'border-top-color', 'line-strong'], ['banner-closable', 'button', 'color', 'ink'],
        ['banner-neutral-closable', '', 'background-color', 'neutral-soft'], ['banner-neutral-closable', 'ocu-icon', 'color', 'ink-muted'],
        ['banner-neutral-closable', 'button', 'border-top-color', 'line-strong'], ['banner-neutral-closable', 'button', 'color', 'ink'],
        ['empty', 'p', 'color', 'ink-muted'],
        ['clock', '.label', 'color', 'ink-muted'], ['clock', '.value', 'color', 'ink'],
      ];
      for (const [name, inner, property, token] of rows) {
        const [actual] = await style(probe(page, name, inner), property);
        expect(actual, `${name} ${inner} ${property}`).toBe(token === 'transparent' ? TRANSPARENT : color(token));
      }
      expect(seen.problems).toEqual([]);
    });

    test('a pill is at least 28 high in the label type, a full radius, padding 12, gap 6 and a small icon, and Tab never reaches one', async ({ page }) => {
      const seen = await open(page);
      const label = typography['label'];
      for (const name of ['pill-neutral', 'pill-recommended', 'pill-success', 'pill-success-check', 'pill-warning', 'pill-guide']) {
        const pill = probe(page, name);
        expect((await box(pill)).height, name).toBeGreaterThanOrEqual(px('28'));
        const [size, weight, line, radius, left, right, gap, tabindex] = await pill.evaluate((element) => {
          const computed = getComputedStyle(element);
          return [computed.fontSize, computed.fontWeight, computed.lineHeight, computed.borderTopLeftRadius, computed.paddingLeft, computed.paddingRight, computed.columnGap, element.getAttribute('tabindex') ?? ''];
        });
        expect([size, weight, line], name).toEqual([label['fontSize'], label['fontWeight'], label['lineHeight']]);
        expect(px2(radius), name).toBeGreaterThanOrEqual(9999);
        expect([left, right, gap, tabindex], name).toEqual([spacing['12'], spacing['12'], spacing['6'], '']);
      }
      for (const name of ['pill-success-check', 'pill-warning']) {
        const icon = await box(probe(page, name, 'ocu-icon'));
        expect([icon.width, icon.height], name).toEqual([px('icon-sm'), px('icon-sm')]);
      }
      for (const name of ['pill-neutral', 'pill-success', 'pill-guide', 'pill-recommended']) expect(await probe(page, name, 'ocu-icon').count(), name).toBe(0);
      for (let step = 0; step < 80; step += 1) {
        await page.keyboard.press('Tab');
        expect(await page.evaluate(() => document.activeElement?.closest('ocu-status-pill') !== null && document.activeElement?.closest('ocu-status-pill') !== undefined), `Tab stop ${step}`).toBe(false);
      }
      expect(seen.problems).toEqual([]);
    });

    test('the buttons are native, at least 44 high (48 large) and 44 wide, radius md, border 1.5, body-strong, padded 20 (28 large), and hover changes only the fill', async ({ page }) => {
      const seen = await open(page);
      const strong = typography['body-strong'];
      const specs: Array<[string, boolean]> = [['primary', false], ['primary-large', true], ['primary-unavailable', false], ['secondary', false], ['secondary-large', true], ['secondary-action', false]];
      for (const [name, large] of specs) {
        const button = probe(page, name, 'button');
        const rect = await box(button);
        expect(rect.height, name).toBeGreaterThanOrEqual(large ? px('control-lg') : px('touch-min'));
        expect(rect.width, name).toBeGreaterThanOrEqual(px('touch-min'));
        const [size, weight, lineHeight, radius, left, right, tag] = await button.evaluate((element) => {
          const computed = getComputedStyle(element);
          return [computed.fontSize, computed.fontWeight, computed.lineHeight, computed.borderTopLeftRadius, computed.paddingLeft, computed.paddingRight, element.tagName];
        });
        expect([size, weight, lineHeight], name).toEqual([strong['fontSize'], strong['fontWeight'], strong['lineHeight']]);
        expect([radius, tag], name).toEqual([groups.rounded.find(([key]: [string, string]) => key === 'md')[1], 'BUTTON']);
        expect([left, right], name).toEqual(large ? [spacing['28'], spacing['28']] : [spacing['20'], spacing['20']]);
      }
      // Chromium computes a border width at a whole pixel, so the 1.5 px of the control border is read from the token and from the
      // rule that applies it.
      const border = await page.evaluate(() => {
        const rules: string[] = [];
        for (const sheet of Array.from(document.styleSheets)) {
          for (const rule of Array.from(sheet.cssRules)) if (rule instanceof CSSStyleRule && /^\.button\b/.test(rule.selectorText)) rules.push(rule.cssText);
        }
        return { token: getComputedStyle(document.documentElement).getPropertyValue('--spacing-control-border').trim(), rules };
      });
      expect(border.token).toBe(`${px('control-border') / 16}rem`);
      expect(border.rules.filter((rule) => /border: var\(--spacing-control-border\) solid/.test(rule)).length).toBeGreaterThan(0);
      for (const name of ['primary', 'secondary', 'secondary-action']) expect(px2((await style(probe(page, name, 'button'), 'border-top-width'))[0]), name).toBeGreaterThanOrEqual(1);
      const hovered: Array<[string, string[], string[]]> = [
        ['primary', ['background-color', 'border-top-color'], [color('action-hover'), color('action-hover')]],
        ['primary-large', ['background-color', 'border-top-color'], [color('action-hover'), color('action-hover')]],
        ['secondary', ['background-color', 'border-top-color', 'color'], [color('action-soft'), color('line-strong'), color('ink')]],
        ['secondary-action', ['background-color', 'border-top-color', 'color'], [color('action-soft'), color('action'), color('action-ink')]],
        ['primary-unavailable', ['background-color', 'border-top-color', 'color'], [color('neutral-soft'), color('neutral-soft'), color('ink-muted')]],
      ];
      for (const [name, properties, expected] of hovered) {
        const button = probe(page, name, 'button');
        await button.hover({ force: true });
        expect(await style(button, ...properties), `${name} hovered`).toEqual(expected);
        await page.mouse.move(0, 0);
      }
      const unavailable = probe(page, 'primary-unavailable', 'button');
      expect(await unavailable.isDisabled()).toBe(true);
      const reason = probe(page, 'primary-unavailable', '.reason');
      const [button, why] = [await box(unavailable), await box(reason)];
      expect(why.left).toBeGreaterThanOrEqual(button.right);
      expect(Math.abs(why.top + why.height / 2 - (button.top + button.height / 2))).toBeLessThan(button.height / 2);
      expect(await unavailable.getAttribute('aria-describedby')).toBe(await reason.getAttribute('id'));
      expect(await reason.innerText()).toBe(strings['shell.failure.no-answer']);
      expect(await probe(page, 'secondary', 'button').isDisabled()).toBe(false);
      expect(seen.problems).toEqual([]);
    });

    test('in a pair the safe button comes first in the DOM and the reading order, and the two wrap without overlapping', async ({ page }) => {
      const seen = await open(page);
      const pair = probe(page, 'pair');
      const order = await pair.evaluate((element) => Array.from(element.children).map((child) => child.tagName.toLowerCase()));
      expect(order).toEqual(['ocu-button-secondary', 'ocu-button-primary']);
      for (const width of [null, '12rem']) {
        await pair.evaluate((element, value) => {
          (element as HTMLElement).style.width = value ?? '';
          (element as HTMLElement).style.maxWidth = value ?? '';
        }, width);
        const [first, second] = [await box(probe(page, 'pair', 'ocu-button-secondary')), await box(probe(page, 'pair', 'ocu-button-primary'))];
        const apart = second.left >= first.right || second.top >= first.bottom || first.left >= second.right || first.top >= second.bottom;
        expect(apart, `width ${width}`).toBe(true);
        if (width === null) expect(first.left).toBeLessThan(second.left);
        else expect(second.top).toBeGreaterThanOrEqual(first.bottom);
      }
      expect(seen.problems).toEqual([]);
    });

    for (const name of ['press-primary', 'press-secondary']) {
      test(`a press on ${name} swaps the button for a progress line at the block's width within a second, and a second press does nothing`, async ({ page }) => {
        const seen = await open(page);
        const block = probe(page, name);
        const button = block.locator('button');
        const where = await box(button);
        await button.click();
        const line = block.locator('ocu-progress-line');
        await expect(line).toBeVisible({ timeout: 1000 });
        expect(await block.locator('button').count()).toBe(0);
        expect(Math.abs((await box(line)).width - (await box(block)).width)).toBeLessThan(1);
        await page.mouse.click(where.left + where.width / 2, where.top + where.height / 2);
        await page.keyboard.press('Enter');
        await page.keyboard.press('Space');
        await page.waitForTimeout(200);
        expect(await block.getAttribute('data-presses')).toBe('1');
        expect(seen.problems).toEqual([]);
      });
    }

    test('every a and .link has the link style, nothing else is underlined, and the standalone ones are at least 44 high', async ({ page }) => {
      const seen = await open(page);
      const found = await page.evaluate(() => {
        const underlined: string[] = [];
        const links: Array<{ tag: string; probe: string; color: string; weight: string; line: string; styleName: string; offset: string }> = [];
        for (const element of document.querySelectorAll('ocu-gallery, ocu-gallery *')) {
          const computed = getComputedStyle(element);
          const isLink = element.matches('a, .link');
          if (isLink) {
            links.push({
              tag: element.tagName,
              probe: element.closest('[data-probe]')?.getAttribute('data-probe') ?? '',
              color: computed.color,
              weight: computed.fontWeight,
              line: computed.textDecorationLine,
              styleName: computed.textDecorationStyle,
              offset: computed.textUnderlineOffset,
            });
          } else if (computed.textDecorationLine !== 'none') underlined.push(`${element.tagName} ${computed.textDecorationLine}`);
        }
        return { underlined, links };
      });
      expect(found.underlined).toEqual([]);
      expect(found.links.length).toBeGreaterThanOrEqual(6);
      const names = new Set(found.links.map((link) => link.probe));
      for (const name of ['link-standalone', 'figure-link', 'back-link', 'sentence-link', 'failure-log']) expect(names.has(name), name).toBe(true);
      for (const link of found.links) {
        expect([link.color, link.weight, link.line, link.styleName, link.offset], `${link.tag} in ${link.probe}`).toEqual([color('action-ink'), '600', 'underline', 'solid', '3px']);
      }
      for (const [name, inner] of [['link-standalone', ''], ['figure-link', ''], ['figure-link', 'button'], ['back-link', ''], ['back-link', 'a'], ['failure-log', 'a']] as const) {
        expect((await box(probe(page, name, inner))).height, `${name} ${inner}`).toBeGreaterThanOrEqual(px('touch-min'));
      }
      const [withLink, plain] = [await box(probe(page, 'sentence-link')), await box(probe(page, 'sentence-plain'))];
      expect([withLink.height, plain.height]).toEqual([26, 26]);
      expect(seen.problems).toEqual([]);
    });

    test('the figure link toggles its caller\'s words with a medium icon at a 4 gap, and the back link sits 6 up and 6 left with a chevron', async ({ page }) => {
      const seen = await open(page);
      const control = probe(page, 'figure-link', 'button');
      expect(await control.getAttribute('aria-expanded')).toBe('false');
      expect(await control.innerText()).toBe(strings['shell.failure.open-log']);
      const icon = await box(control.locator('ocu-icon'));
      expect([icon.width, icon.height]).toEqual([px('icon-md'), px('icon-md')]);
      const words = await box(control.locator('span'));
      expect(words.left - icon.right).toBe(px('4'));
      await control.click();
      await expect(control).toHaveAttribute('aria-expanded', 'true');
      await expect(control).toHaveText(strings['shell.failure.try-again']);
      await control.click();
      await expect(control).toHaveAttribute('aria-expanded', 'false');

      const view = probe(page, 'view');
      const [viewBox, back] = [await box(view), await box(probe(page, 'back-link'))];
      expect([back.top - viewBox.top, back.left - viewBox.left]).toEqual([-px('6'), -px('6')]);
      expect(await probe(page, 'back-link', 'a').getAttribute('href')).toBe('#/');
      const chevron = await box(probe(page, 'back-link', 'ocu-icon'));
      expect([chevron.width, chevron.height]).toEqual([px('icon-md'), px('icon-md')]);
      expect(chevron.right).toBeLessThanOrEqual((await box(probe(page, 'back-link', 'span'))).left);
      expect((await box(probe(page, 'view-title'))).top).toBeGreaterThanOrEqual(back.bottom);
      expect(seen.problems).toEqual([]);
    });

    test('the progress line is a sunken box with a spinner, one body-strong line and a track whose bar is 42% wide, travels and never fills', async ({ page }) => {
      const seen = await open(page);
      const line = probe(page, 'progress');
      const [role, border, radius, padding, gap] = await line.evaluate((element) => {
        const computed = getComputedStyle(element);
        return [element.closest('ocu-status')?.getAttribute('role') ?? '', computed.borderTopWidth, computed.borderTopLeftRadius, computed.paddingTop + ' ' + computed.paddingLeft, computed.columnGap];
      });
      expect([role, border, radius, padding, gap]).toEqual(['status', spacing['hairline'], groups.rounded.find(([key]: [string, string]) => key === 'sm')[1], `${spacing['16']} ${spacing['16']}`, spacing['12']]);
      const spinner = await probe(page, 'progress', '.spinner').evaluate((element) => [(element as HTMLElement).offsetWidth, (element as HTMLElement).offsetHeight]);
      expect(spinner).toEqual([px('icon-lg'), px('icon-lg')]);
      const words = probe(page, 'progress', 'p');
      const strong = typography['body-strong'];
      expect(await style(words, 'font-size', 'font-weight', 'line-height')).toEqual([strong['fontSize'], strong['fontWeight'], strong['lineHeight']]);
      expect((await box(words)).height).toBe(px2(strong['lineHeight']));
      expect(await words.innerText()).toBe(strings['shell.in-place.loading']);
      expect(await line.innerText()).not.toContain('%');
      expect(await line.locator('progress, [role="progressbar"], [aria-valuenow]').count()).toBe(0);
      const track = probe(page, 'progress', '.track');
      const trackBox = await box(track);
      expect(trackBox.height).toBe(px('6'));
      expect(px2((await style(track, 'border-top-left-radius'))[0])).toBeGreaterThanOrEqual(9999);
      const lefts: number[] = [];
      for (let sample = 0; sample < 4; sample += 1) {
        const bar = await box(probe(page, 'progress', '.bar'));
        expect(bar.width / trackBox.width, `sample ${sample}`).toBeCloseTo(0.42, 2);
        expect(bar.left).toBeGreaterThanOrEqual(trackBox.left - 0.5);
        expect(bar.right).toBeLessThanOrEqual(trackBox.right + 0.5);
        lefts.push(bar.left);
        await page.waitForTimeout(300);
      }
      expect(new Set(lefts.map((left) => Math.round(left))).size, 'the bar travels').toBeGreaterThan(1);
      expect(await style(probe(page, 'progress', '.spinner'), 'animation-name', 'animation-duration')).toEqual([expect.stringMatching(/(^|_)turn$/), '1s']);
      expect(await style(probe(page, 'progress', '.bar'), 'animation-name', 'animation-duration')).toEqual([expect.stringMatching(/(^|_)travel$/), '1.6s']);
      expect(seen.problems).toEqual([]);
    });

    test('with reduced motion the spinner and the bar stand still, and the bar rests at the start of the track', async ({ page }) => {
      const seen = await open(page);
      await page.emulateMedia({ reducedMotion: 'reduce' });
      expect(await style(probe(page, 'progress', '.spinner'), 'animation-name')).toEqual(['none']);
      expect(await style(probe(page, 'progress', '.bar'), 'animation-name')).toEqual(['none']);
      const track = await box(probe(page, 'progress', '.track'));
      const first = await box(probe(page, 'progress', '.bar'));
      await page.waitForTimeout(400);
      const second = await box(probe(page, 'progress', '.bar'));
      expect([first.left, second.left]).toEqual([track.left, track.left]);
      expect(second.width / track.width).toBeCloseTo(0.42, 2);
      expect(seen.problems).toEqual([]);
    });

    test('the notices are a band with a 4 left edge, a large icon, the lead word and body sentences; the failure notice holds its sentence and Try again', async ({ page }) => {
      const seen = await open(page);
      const body = typography['body'];
      for (const name of ['notice-success', 'notice-warning']) {
        const notice = probe(page, name);
        expect(await notice.evaluate((element) => element.closest('ocu-status')?.getAttribute('role'))).toBe('status');
        expect(await notice.evaluate((element) => element.closest('ocu-status')?.getAttribute('aria-live'))).toBe('polite');
        expect(await notice.evaluate((element) => element.hasAttribute('role') || element.hasAttribute('aria-live'))).toBe(false);
        const [edge, radius, top, side, gap] = await notice.evaluate((element) => {
          const computed = getComputedStyle(element);
          return [computed.borderLeftWidth, computed.borderTopLeftRadius, computed.paddingTop, computed.paddingLeft, computed.columnGap];
        });
        expect([edge, radius, top, side, gap], name).toEqual([spacing['state-bar'], groups.rounded.find(([key]: [string, string]) => key === 'sm')[1], spacing['16'], spacing['20'], spacing['12']]);
        const icon = await box(probe(page, name, 'ocu-icon'));
        expect([icon.width, icon.height], name).toEqual([px('icon-lg'), px('icon-lg')]);
        expect(await style(probe(page, name, '.lead'), 'font-weight'), name).toEqual([typography['body-strong']['fontWeight']]);
        expect(await style(probe(page, name, '.text'), 'font-size', 'font-weight', 'line-height'), name).toEqual([body['fontSize'], body['fontWeight'], body['lineHeight']]);
      }
      const failure = probe(page, 'failure');
      expect(await failure.locator('ocu-result-notice').getAttribute('data-tone')).toBe('warning');
      expect(await probe(page, 'failure', '.lead').innerText()).toBe('');
      expect(await probe(page, 'failure', '.sentence').innerText()).toBe(strings['shell.failure.message']);
      expect(await failure.locator('button').innerText()).toBe(strings['shell.failure.try-again']);
      expect((await box(failure.locator('ocu-result-notice'))).height).toBeGreaterThan(px('touch-min') + 2 * px('16'));
      await failure.locator('button').click();
      await expect(failure).toHaveAttribute('data-reads', '1');
      expect(await failure.locator('ocu-result-notice').count()).toBe(1);
      const withLog = probe(page, 'failure-log');
      expect(await withLog.innerText()).toContain(strings['shell.failure.no-answer']);
      expect(await withLog.locator('a').innerText()).toBe(strings['shell.failure.open-log']);
      expect(seen.problems).toEqual([]);
    });

    test('a banner is a full-width band with a line below, an icon, padding 12 and 24, a Close at the right end, and it pushes what follows down', async ({ page }) => {
      const seen = await open(page);
      const section = await box(probe(page, 'banners'));
      for (const name of ['banner-neutral', 'banner-warning']) {
        const banner = probe(page, name);
        const rect = await box(banner);
        expect([rect.left, rect.width], name).toEqual([section.left, section.width]);
        expect(rect.height, name).toBeGreaterThanOrEqual(px('row-height'));
        const [below, top, side, gap, role] = await banner.evaluate((element) => {
          const computed = getComputedStyle(element);
          return [computed.borderBottomWidth, computed.paddingTop, computed.paddingLeft, computed.columnGap, element.getAttribute('role') ?? ''];
        });
        expect([below, top, side, gap, role], name).toEqual([spacing['hairline'], spacing['12'], spacing['gutter'], spacing['12'], '']);
        const icon = await box(probe(page, name, 'ocu-icon'));
        expect([icon.width, icon.height], name).toEqual([px('icon-lg'), px('icon-lg')]);
      }
      expect(await style(probe(page, 'banner-warning', '.lead'), 'font-weight')).toEqual([typography['body-strong']['fontWeight']]);
      expect(await probe(page, 'banner-neutral', 'button').count()).toBe(0);
      const [first, second] = [await box(probe(page, 'banner-neutral')), await box(probe(page, 'banner-warning'))];
      expect(second.top).toBe(first.bottom);
      const closable = probe(page, 'banner-closable', 'ocu-banner');
      const [bannerBox, closeBox] = [await box(closable), await box(probe(page, 'banner-closable', 'button'))];
      expect(Math.abs(bannerBox.right - px('gutter') - closeBox.right)).toBeLessThan(1);
      expect((await box(probe(page, 'banner-after'))).top).toBe(bannerBox.bottom);
      expect(await probe(page, 'banner-closable', 'button').innerText()).toBe(strings['shell.banner.close']);
      await probe(page, 'banner-closable', 'button').click();
      await expect(probe(page, 'banner-closable')).toHaveAttribute('data-closes', '1');
      expect(seen.problems).toEqual([]);
    });

    test('the empty state is one body sentence in ink-muted with no svg and no img', async ({ page }) => {
      const seen = await open(page);
      const empty = probe(page, 'empty');
      expect(await empty.locator('p').count()).toBe(1);
      expect(await empty.locator('svg, img').count()).toBe(0);
      const body = typography['body'];
      expect(await style(empty.locator('p'), 'font-size', 'font-weight', 'line-height')).toEqual([body['fontSize'], body['fontWeight'], body['lineHeight']]);
      expect(await empty.innerText()).toBe(strings['common.error.not-open']);
      expect(seen.problems).toEqual([]);
    });

    test('a clock time shows its label on one line and the value below it, in the browser\'s zone, and the time alone when the list starts fresh', async ({ page }) => {
      const seen = await open(page);
      const [label, value] = [probe(page, 'clock', '.label'), probe(page, 'clock', '.value')];
      expect(await style(label, 'font-size', 'font-weight', 'line-height')).toEqual([typography['label']['fontSize'], typography['label']['fontWeight'], typography['label']['lineHeight']]);
      expect((await box(label)).height).toBe(px2(typography['label']['lineHeight']));
      expect((await box(value)).top).toBeGreaterThanOrEqual((await box(label)).bottom);
      expect(await label.innerText()).toBe(strings['shell.demo.visitor-name']);
      expect(await value.innerText()).toBe('Wednesday, November 25, 2026, 4:00 AM CST');
      expect(await probe(page, 'clock-fresh', '.value').innerText()).toBe('9:19 AM CST');
      expect(await style(value, 'font-variant-numeric'), 'a readout takes tabular numerals').toEqual(['tabular-nums']);
      expect(seen.problems).toEqual([]);
    });

    test('two in-place blocks open right under their controls, both stay open, only the same control closes one, and each loads again', async ({ page }) => {
      const seen = await open(page);
      const [controlA, controlB] = [probe(page, 'in-place-a', 'button[aria-expanded]'), probe(page, 'in-place-b', 'button[aria-expanded]')];
      const loads = async (name: string) => probe(page, name).getAttribute('data-loads');
      const afterBefore = await box(probe(page, 'after-a'));
      await controlA.click();
      const region = probe(page, 'in-place-a', '.region');
      await expect(region).toBeVisible();
      expect(await controlA.getAttribute('aria-controls')).toBe(await region.getAttribute('id'));
      const [controlBox, regionBox, afterOpen] = [await box(controlA), await box(region), await box(probe(page, 'after-a'))];
      expect(regionBox.top).toBeGreaterThanOrEqual(controlBox.bottom);
      expect(afterOpen.top - afterBefore.top).toBeCloseTo(regionBox.height, 1);
      expect(await region.locator('ocu-progress-line').count()).toBe(1);
      expect(await region.innerText()).toBe(strings['shell.in-place.loading']);
      expect(await loads('in-place-a-block')).toBe('1');

      await controlB.click();
      const failure = probe(page, 'in-place-b', '.region ocu-failure-notice');
      await expect(failure).toBeVisible();
      expect(await region.count()).toBe(1);
      await page.mouse.click(1000, 5);
      await page.keyboard.press('Escape');
      await page.waitForTimeout(200);
      expect(await region.count()).toBe(1);
      expect(await failure.count()).toBe(1);
      await failure.locator('button').click();
      await expect(probe(page, 'in-place-b-content')).toHaveText(strings['shell.failure.message']);
      expect(await loads('in-place-b-block')).toBe('2');

      await controlA.click();
      await expect(region).toHaveCount(0);
      expect((await box(probe(page, 'after-a'))).top).toBeCloseTo(afterBefore.top, 1);
      expect(await probe(page, 'in-place-b', '.region').count()).toBe(1);
      await controlA.click();
      await expect(region).toBeVisible();
      expect(await loads('in-place-a-block')).toBe('2');
      await controlB.click();
      await controlB.click();
      await expect(probe(page, 'in-place-b-content')).toHaveText(strings['shell.failure.message']);
      expect(await loads('in-place-b-block')).toBe('3');
      expect(seen.problems).toEqual([]);
    });

    test('nothing is cut, clipped to a scroll or ellipsized, and long text wraps in a narrow column', async ({ page }) => {
      const seen = await open(page);
      const found = await page.evaluate(() => {
        const bad: string[] = [];
        for (const element of document.querySelectorAll('ocu-gallery, ocu-gallery *')) {
          const computed = getComputedStyle(element);
          const name = `${element.tagName}${element.closest('[data-probe]') ? ' in ' + element.closest('[data-probe]')?.getAttribute('data-probe') : ''}`;
          if (computed.textOverflow === 'ellipsis') bad.push(`${name} text-overflow`);
          const clamp = computed.getPropertyValue('-webkit-line-clamp');
          if (clamp !== '' && clamp !== 'none') bad.push(`${name} line-clamp ${clamp}`);
          for (const axis of [computed.overflowX, computed.overflowY]) if (axis === 'auto' || axis === 'scroll') bad.push(`${name} overflow ${axis}`);
        }
        const lines = (node: Node): number => {
          const range = document.createRange();
          range.selectNodeContents(node);
          return new Set(Array.from(range.getClientRects()).map((rect) => Math.round(rect.top))).size;
        };
        const wraps: Array<{ name: string; long: number; spans: number[]; overflows: boolean }> = [];
        for (const host of document.querySelectorAll('[data-probe^="wrap-"]')) {
          const walker = document.createTreeWalker(host, NodeFilter.SHOW_TEXT);
          const spans: number[] = [];
          for (let node = walker.nextNode(); node; node = walker.nextNode()) {
            if ((node.textContent ?? '').trim().length > 30) spans.push(lines(node));
          }
          const overflows = [host, ...Array.from(host.querySelectorAll('*'))].some((element) => element.clientWidth > 0 && element.scrollWidth > element.clientWidth);
          wraps.push({ name: host.getAttribute('data-probe') ?? '', long: spans.length, spans, overflows });
        }
        return { bad, wraps };
      });
      expect(found.bad).toEqual([]);
      expect(found.wraps.length).toBe(15);
      for (const wrap of found.wraps) {
        expect(wrap.long, `${wrap.name} holds a long text`).toBeGreaterThanOrEqual(1);
        for (const spans of wrap.spans) expect(spans, `${wrap.name} wraps`).toBeGreaterThan(1);
        expect(wrap.overflows, `${wrap.name} overflows its width`).toBe(false);
      }
      expect(seen.problems).toEqual([]);
    });

    test('(QA) every native control takes the global focus ring, and a pill and an unavailable button take no focus', async ({ page }) => {
      const seen = await open(page);
      const [ring, offset] = [px('focus-ring'), px('focus-offset')];
      const controls: Array<[string, string]> = [
        ['primary', 'button'], ['primary-large', 'button'], ['secondary', 'button'], ['secondary-large', 'button'], ['secondary-action', 'button'],
        ['figure-link', 'button'], ['back-link', 'a'], ['link-standalone', ''], ['sentence-link', 'a'], ['failure', 'button'], ['failure-log', 'a'],
        ['banner-closable', 'button'], ['in-place-a', 'button'],
      ];
      await page.keyboard.press('Tab');
      for (const [name, inner] of controls) {
        const control = probe(page, name, inner);
        await control.focus();
        expect(await control.evaluate((element) => element === document.activeElement || element.contains(document.activeElement)), `${name} ${inner} takes focus`).toBe(true);
        const [style_, width, colorValue, gap] = await page.evaluate(() => {
          const computed = getComputedStyle(document.activeElement as Element);
          return [computed.outlineStyle, computed.outlineWidth, computed.outlineColor, computed.outlineOffset];
        });
        expect([style_, px2(width), colorValue, px2(gap)], `${name} ${inner} ring`).toEqual(['solid', ring, color('focus'), offset]);
      }
      const unavailable = probe(page, 'primary-unavailable', 'button');
      await unavailable.focus({ timeout: 500 }).catch(() => undefined);
      expect(await unavailable.evaluate((element) => element === document.activeElement)).toBe(false);
      await probe(page, 'pill-neutral').focus({ timeout: 500 }).catch(() => undefined);
      expect(await page.evaluate(() => document.activeElement?.closest('ocu-status-pill') ?? null)).toBeNull();
      expect(seen.problems).toEqual([]);
    });

    test('(QA) a control drawn in the link style has none of the browser button look: no fill, no border, no padding, the page font', async ({ page }) => {
      const seen = await open(page);
      const bodyFont = (await style(page.locator('body'), 'font-family'))[0];
      for (const [name, inner] of [['figure-link', 'button'], ['in-place-a', 'button[aria-expanded]'], ['in-place-b', 'button[aria-expanded]']] as const) {
        const [fill, borderWidth, borderStyle, padding, font] = await style(probe(page, name, inner), 'background-color', 'border-top-width', 'border-top-style', 'padding-left', 'font-family');
        expect([fill, px2(borderWidth), px2(padding), font], name).toEqual([TRANSPARENT, 0, 0, bodyFont]);
        expect(['none', 'hidden', 'solid']).toContain(borderStyle);
      }
      expect(seen.problems).toEqual([]);
    });

    test('a control in the link style keeps the body-strong type in a parent of another size', async ({ page }) => {
      const seen = await open(page);
      await probe(page, 'links').evaluate((element) => ((element as HTMLElement).style.fontSize = '2rem'));
      const strong = typography['body-strong'];
      expect(await style(probe(page, 'figure-link', 'button'), 'font-size', 'font-weight', 'line-height')).toEqual([strong['fontSize'], strong['fontWeight'], strong['lineHeight']]);
      expect(await style(probe(page, 'in-place-a', 'button[aria-expanded]'), 'font-size', 'font-weight', 'line-height'), 'ocu-in-place with its default linkType').toEqual([strong['fontSize'], strong['fontWeight'], strong['lineHeight']]);
      expect(seen.problems).toEqual([]);
    });

    test('DW-38:ocu-icon sm, md and lg are 18, 20 and 24 square at the default root and twice that at a 32 px root', async ({ page }) => {
      const seen = await open(page);
      const sizes = async () => {
        const out: number[][] = [];
        for (const name of ['icon-sm', 'icon-md', 'icon-lg']) {
          const [host, svg] = [await box(probe(page, name)), await box(probe(page, name, 'svg'))];
          out.push([host.width, host.height, svg.width, svg.height]);
        }
        return out;
      };
      expect(await sizes()).toEqual([[18, 18, 18, 18], [20, 20, 20, 20], [24, 24, 24, 24]]);
      await page.evaluate(() => (document.documentElement.style.fontSize = '32px'));
      expect(await sizes()).toEqual([[36, 36, 36, 36], [40, 40, 40, 40], [48, 48, 48, 48]]);
      expect(seen.problems).toEqual([]);
    });
  });
}

test.describe('ten seconds', () => {
  test('the progress line changes its words once, 10 s after it was created, and the other one never changes', async ({ page }) => {
    await page.clock.install();
    const seen = await open(page);
    const waiting = probe(page, 'progress', 'p');
    const never = probe(page, 'wrap-progress', 'p');
    const first = strings['shell.in-place.loading'];
    await expect(waiting).toHaveText(first);
    await page.clock.fastForward(9_000);
    await expect(waiting).toHaveText(first);
    await page.clock.fastForward(1_500);
    await expect(waiting).toHaveText(strings['shell.failure.try-again']);
    await page.clock.fastForward(10_000);
    await expect(waiting).toHaveText(strings['shell.failure.try-again']);
    await expect(never).toHaveText(strings['common.error.not-open']);
    expect(seen.problems).toEqual([]);
  });

  test('the notices, the failure notice and the banners are still shown, with the same words, ten minutes after they appear', async ({ page }) => {
    await page.clock.install();
    const seen = await open(page);
    const names = ['notice-success', 'notice-warning', 'failure', 'banner-neutral', 'banner-warning', 'banner-neutral-closable', 'banner-closable'];
    const before = await Promise.all(names.map((name) => probe(page, name).innerText()));
    await page.clock.fastForward(10 * 60_000);
    for (const [at, name] of names.entries()) {
      await expect(probe(page, name), name).toBeVisible();
      expect(await probe(page, name).innerText(), name).toBe(before[at]);
    }
    expect(seen.problems).toEqual([]);
  });
});
