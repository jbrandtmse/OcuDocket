import fs from 'node:fs';
import path from 'node:path';

import { Page, expect, test } from '@playwright/test';

import { repositoryRoot } from '../tools/common.mjs';
import { DESIGN_PATH, cssRgb as rgb, modeColors, parseFrontMatter } from '../tools/gen-tokens.mjs';

// The look of the served screen in Chromium, in light and in dark: the tokens applied, the wordmark, the type classes, the fonts,
// the focus ring, reduced motion, the mark, the favicons and the title, and nothing from another host. It looks at the sign-in, the
// first screen of a tab that holds no token. It needs OCD_SCREEN_URL, the printed address with its trailing slash, and reads the
// DESIGN.md front matter through the tokens generator.
const address = process.env['OCD_SCREEN_URL'] ?? '';
const design = fs.readFileSync(path.join(repositoryRoot(process.cwd()), DESIGN_PATH), 'utf8');
const groups = parseFrontMatter(design);
const colors = modeColors(groups.colors);
const brandOrange = (groups.colors.find(([key]: [string, string]) => key === 'brand-orange') as [string, string])[1];

interface Opened {
  requests: string[];
  responses: Array<{ url: string; status: number; type: string }>;
  problems: string[];
}

async function open(page: Page): Promise<Opened> {
  if (!address) throw new Error('OCD_SCREEN_URL is required: the address the install printed');
  const seen: Opened = { requests: [], responses: [], problems: [] };
  page.on('pageerror', (error) => seen.problems.push(`page error: ${error.message}`));
  page.on('console', (message) => {
    if (message.type() === 'error' || message.type() === 'warning') seen.problems.push(`console ${message.type()}: ${message.text()}`);
  });
  page.on('request', (request) => seen.requests.push(request.url()));
  page.on('response', (response) => seen.responses.push({ url: response.url(), status: response.status(), type: response.headers()['content-type'] ?? '' }));
  await page.goto(address);
  await page.locator('ocu-sign-in form').waitFor();
  await page.locator('ocu-brand img').waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
    const image = document.querySelector('ocu-brand img') as HTMLImageElement;
    await image.decode();
  });
  return seen;
}

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme });
    const mode = scheme === 'light' ? colors.light : colors.dark;

    test('the 24 mode tokens equal the front matter, the page is on canvas and ink, and there is no theme control', async ({ page }) => {
      const seen = await open(page);
      const applied = await page.evaluate((keys) => {
        const style = getComputedStyle(document.documentElement);
        const body = getComputedStyle(document.body);
        return {
          tokens: Object.fromEntries(keys.map((key) => [key, style.getPropertyValue(`--color-${key}`).trim()])),
          scheme: style.colorScheme,
          background: body.backgroundColor,
          color: body.color,
          text: [body.fontFamily.split(',')[0].replace(/["']/g, '').trim(), body.fontSize, body.fontWeight, body.lineHeight, body.letterSpacing],
          margin: [body.marginTop, body.marginRight, body.marginBottom, body.marginLeft],
          theme: document.querySelectorAll('[data-theme], .theme-control').length + (document.documentElement.hasAttribute('data-theme') ? 1 : 0),
        };
      }, colors.keys as string[]);
      expect(colors.keys.length).toBe(24);
      for (const key of colors.keys as string[]) expect(applied.tokens[key].toUpperCase(), `--color-${key}`).toBe(mode[key].toUpperCase());
      expect(applied.scheme).toBe('light dark');
      expect(applied.background).toBe(rgb(mode['canvas']));
      expect(applied.color).toBe(rgb(mode['ink']));
      const bodyToken = (groups.typography as Array<[string, Record<string, string>]>).find(([name]) => name === 'body')?.[1] as Record<string, string>;
      expect(applied.text).toEqual([bodyToken['fontFamily'], bodyToken['fontSize'], bodyToken['fontWeight'], bodyToken['lineHeight'], 'normal']);
      expect(applied.margin).toEqual(['0px', '0px', '0px', '0px']);
      expect(applied.theme).toBe(0);
      expect(seen.problems).toEqual([]);
    });

    test('the wordmark reads OcuDocket, "Ocu" in ink and "Docket" in brand-orange, in Montserrat 700 at 24/32', async ({ page }) => {
      await open(page);
      const mark = await page.evaluate(() => {
        const brand = document.querySelector('ocu-brand') as HTMLElement;
        const wordmark = brand.querySelector('.wordmark') as HTMLElement;
        const style = getComputedStyle(wordmark);
        return {
          text: brand.textContent,
          ocu: getComputedStyle(wordmark.children[0]).color,
          docket: getComputedStyle(wordmark.children[1]).color,
          family: style.fontFamily,
          weight: style.fontWeight,
          size: style.fontSize,
          line: style.lineHeight,
          spacing: style.letterSpacing,
          loaded: document.fonts.check('700 24px Montserrat'),
        };
      });
      expect(mark.text).toBe('OcuDocket');
      expect(mark.ocu).toBe(rgb(mode['ink']));
      expect(mark.docket).toBe(rgb(brandOrange));
      expect(mark.family.startsWith('Montserrat')).toBe(true);
      expect([mark.weight, mark.size, mark.line, mark.spacing]).toEqual(['700', '24px', '32px', '-0.24px']);
      expect(mark.loaded).toBe(true);
    });

    test('the mark is the mode\'s file, 36 px high with empty alt text and its clear space, and no full logo is requested', async ({ page }) => {
      const seen = await open(page);
      const mark = await page.evaluate(() => {
        const brand = document.querySelector('ocu-brand') as HTMLElement;
        const image = brand.querySelector('img') as HTMLImageElement;
        const wordmark = brand.querySelector('.wordmark') as HTMLElement;
        // The host fills the row; shrunk to its content, its edges are the clear space on all four sides.
        brand.style.width = 'max-content';
        const [b, i, w] = [brand, image, wordmark].map((element) => element.getBoundingClientRect());
        return {
          src: image.currentSrc,
          alt: image.getAttribute('alt'),
          loaded: image.complete && image.naturalWidth > 0,
          height: i.height,
          width: i.width,
          ratio: image.naturalWidth / image.naturalHeight,
          left: i.left - b.left,
          right: b.right - w.right,
          top: Math.min(i.top, w.top) - b.top,
          bottom: b.bottom - Math.max(i.bottom, w.bottom),
        };
      });
      expect(mark.src.endsWith(`/OcuDocket-Mark-${scheme}.png`)).toBe(true);
      expect(mark.alt).toBe('');
      expect(mark.loaded).toBe(true);
      expect(mark.height).toBeCloseTo(36, 1);
      expect(mark.width).toBeCloseTo(36 * mark.ratio, 1);
      expect(mark.left).toBeGreaterThanOrEqual(20);
      expect(mark.right).toBeGreaterThanOrEqual(20);
      expect(mark.top).toBeGreaterThanOrEqual(12);
      expect(mark.bottom).toBeGreaterThanOrEqual(12);
      const other = scheme === 'light' ? 'dark' : 'light';
      expect(seen.requests.some((url) => url.endsWith(`/OcuDocket-Mark-${other}.png`))).toBe(false);
      expect(seen.requests.filter((url) => /OcuDocket-(Logo|Social)|icon-(192|512)/.test(url))).toEqual([]);
    });

    test('every request goes to the instance that served the screen', async ({ page }) => {
      const seen = await open(page);
      const origin = new URL(address).origin;
      const foreign = seen.requests.filter((url) => /^https?:/.test(url) && new URL(url).origin !== origin);
      expect(foreign).toEqual([]);
      expect(seen.requests.length).toBeGreaterThan(5);
    });

    test('a button reached by Tab has the ring: 3 px solid focus at 2 px, and inside its edge with focus-inside', async ({ page }) => {
      await open(page);
      await page.evaluate(() => {
        for (const [probe, className] of [['ring', ''], ['ring-inside', 'focus-inside']]) {
          const button = document.createElement('button');
          button.dataset['probe'] = probe;
          button.className = className;
          button.textContent = 'x';
          document.body.append(button);
        }
      });
      const ring = () =>
        page.evaluate(() => {
          const style = getComputedStyle(document.activeElement as Element);
          return [style.outlineWidth, style.outlineStyle, style.outlineColor, style.outlineOffset];
        });
      const tabTo = async (probe: string) => {
        for (let step = 0; step < 20; step++) {
          await page.keyboard.press('Tab');
          if (await page.evaluate((name) => (document.activeElement as HTMLElement | null)?.dataset['probe'] === name, probe)) return;
        }
        throw new Error(`Tab never reached the probe button "${probe}"`);
      };
      await tabTo('ring');
      expect(await ring()).toEqual(['3px', 'solid', rgb(mode['focus']), '2px']);
      await tabTo('ring-inside');
      expect(await ring()).toEqual(['3px', 'solid', rgb(mode['focus']), '-3px']);
    });
  });
}

// (QA, Story 1.5) AC 2 on the served stylesheets: the three reference brand colors are used by no rule, and the raw brand-orange only by
// the wordmark's Docket rule. Only the :root rules of tokens.css (the mode mapping) read a raw --colors-* value; no other rule reads one but that rule.
test('no served rule reads brand-navy, brand-teal or brand-offwhite, and only the Docket rule reads brand-orange', async ({ page }) => {
  await open(page);
  const raw = await page.evaluate(() => {
    const found: Array<{ selector: string; text: string }> = [];
    const walk = (rules: CSSRuleList) => {
      for (const rule of Array.from(rules)) {
        if (rule instanceof CSSStyleRule) found.push({ selector: rule.selectorText, text: rule.style.cssText });
        if ('cssRules' in rule) walk((rule as CSSGroupingRule).cssRules);
      }
    };
    for (const sheet of Array.from(document.styleSheets)) walk(sheet.cssRules);
    return found.filter((rule) => rule.selector !== ':root' && /var\(\s*--colors-/.test(rule.text));
  });
  expect(raw.length, 'the wordmark reads one raw color').toBeGreaterThan(0);
  for (const rule of raw) {
    expect(rule.text, `${rule.selector}: ${rule.text}`).not.toMatch(/--colors-brand-(navy|teal|offwhite)/);
    expect(rule.selector, `${rule.selector}: ${rule.text}`).toMatch(/^\.docket(\[_ngcontent-[\w-]+\])?$/);
    expect(rule.text.match(/var\(\s*--colors-[\w-]+/g)).toEqual(['var(--colors-brand-orange']);
  }
});

test('the ten type classes have the front matter\'s size, line height, weight, spacing and first family, and double with a 32 px root', async ({ page }) => {
  await open(page);
  const tokens = groups.typography as Array<[string, Record<string, string>]>;
  expect(tokens.length).toBe(10);
  const measure = () =>
    page.evaluate((names) => {
      const found: Record<string, string[]> = {};
      for (const name of names) {
        const element = document.createElement('p');
        element.className = `type-${name}`;
        element.textContent = 'x';
        document.body.append(element);
        const style = getComputedStyle(element);
        found[name] = [style.fontSize, style.lineHeight, style.fontWeight, style.letterSpacing, style.fontFamily.split(',')[0].replace(/["']/g, '').trim(), style.fontVariantNumeric];
        element.remove();
      }
      return found;
    }, tokens.map(([name]) => name));
  const px = (value: string) => Number.parseFloat(value);
  for (const factor of [1, 2]) {
    if (factor === 2) await page.evaluate(() => (document.documentElement.style.fontSize = '32px'));
    const found = await measure();
    for (const [name, fields] of tokens) {
      const [size, line, weight, spacing, family, numerals] = found[name];
      const label = `type-${name} at ${factor}x`;
      expect(numerals, `${label}: tabular numerals for the figure tokens only`).toBe(name.startsWith('figure') ? 'tabular-nums' : 'normal');
      expect(px(size), label).toBe(px(fields['fontSize']) * factor);
      expect(px(line), label).toBe(px(fields['lineHeight']) * factor);
      expect(weight, label).toBe(fields['fontWeight']);
      expect(family, label).toBe(fields['fontFamily']);
      if (fields['letterSpacing']) expect(px(spacing), label).toBeCloseTo(Number.parseFloat(fields['letterSpacing']) * px(fields['fontSize']) * factor, 2);
      else expect(spacing, label).toBe('normal');
    }
  }
});

test('Montserrat Bold is preloaded and each of the three faces loads from the instance', async ({ page }) => {
  const seen = await open(page);
  const origin = new URL(address).origin;
  const preload = await page.evaluate(() => {
    const link = document.querySelector('link[rel="preload"][as="font"]') as HTMLLinkElement | null;
    return link && { href: link.href, type: link.type, crossorigin: link.getAttribute('crossorigin') };
  });
  expect(preload?.href.endsWith('/fonts/Montserrat-Bold.woff2')).toBe(true);
  expect(preload?.type).toBe('font/woff2');
  expect(preload?.crossorigin).not.toBeNull();
  const loaded = await page.evaluate(async () => {
    const found = await Promise.all([document.fonts.load('400 18px Inter'), document.fonts.load('600 18px Inter'), document.fonts.load('700 24px Montserrat')]);
    return {
      counts: found.map((faces) => faces.length),
      statuses: [...document.fonts].map((face) => `${face.family} ${face.weight} ${face.status}`).sort(),
    };
  });
  expect(loaded.counts).toEqual([1, 1, 1]);
  expect(loaded.statuses).toEqual(['Inter 400 loaded', 'Inter 600 loaded', 'Montserrat 700 loaded']);
  for (const file of ['Inter-Regular.woff2', 'Inter-SemiBold.woff2', 'Montserrat-Bold.woff2']) {
    const answers = seen.responses.filter((response) => response.url.endsWith(`/fonts/${file}`));
    expect(answers.length, file).toBeGreaterThan(0);
    for (const answer of answers) {
      expect(new URL(answer.url).origin).toBe(origin);
      expect([answer.status, answer.type]).toEqual([200, 'font/woff2']);
    }
  }
  expect(seen.requests.filter((url) => url.endsWith('/fonts/Montserrat-Bold.woff2')).length, 'the preload serves the face: one request').toBe(1);
});

test('with reduced motion nothing animates or transitions, and without it the same element does', async ({ page }) => {
  await open(page);
  await page.evaluate(() => {
    const sheet = new CSSStyleSheet();
    sheet.replaceSync('@keyframes ocu-probe { from { opacity: 0 } to { opacity: 1 } }');
    document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
    const probe = document.createElement('div');
    probe.id = 'probe';
    probe.textContent = 'x';
    probe.style.animation = 'ocu-probe 1s linear infinite';
    probe.style.transition = 'opacity 1s';
    document.documentElement.style.scrollBehavior = 'smooth';
    document.body.append(probe);
  });
  const read = () =>
    page.evaluate(() => {
      const style = getComputedStyle(document.getElementById('probe') as Element);
      return [style.animationName, style.transitionDuration, getComputedStyle(document.documentElement).scrollBehavior];
    });
  await page.emulateMedia({ reducedMotion: 'reduce' });
  expect(await read()).toEqual(['none', '0s', 'auto']);
  await page.emulateMedia({ reducedMotion: 'no-preference' });
  expect(await read()).toEqual(['ocu-probe', '1s', 'smooth']);
});

test('the page links the favicons and the touch icon itself, each file is the right type and size, there is no manifest, and the title is the name and the tagline', async ({ page }) => {
  await open(page);
  expect(await page.title()).toBe('OcuDocket: Decision list for Supply Chain Orchestrator');
  const links = await page.evaluate(() =>
    [...document.querySelectorAll('link[rel~="icon"], link[rel="apple-touch-icon"]')].map((link) => ({
      rel: link.getAttribute('rel'),
      href: (link as HTMLLinkElement).href,
      sizes: link.getAttribute('sizes'),
      type: link.getAttribute('type'),
    })),
  );
  expect(await page.locator('link[rel="manifest"]').count()).toBe(0);
  expect(await page.locator('meta[name="theme-color"]').count()).toBe(0);
  const byName = (name: string) => links.find((link) => link.href.endsWith(`/${name}`));
  expect(links.length).toBe(4);
  const origin = new URL(address).origin;
  for (const link of links) expect(new URL(link.href).origin, link.href).toBe(origin);
  expect(byName('favicon.ico')?.sizes).toBe('16x16 32x32 48x48');
  expect(byName('favicon-32.png')?.sizes).toBe('32x32');
  expect(byName('favicon-16.png')?.sizes).toBe('16x16');
  expect(byName('apple-touch-icon.png')?.rel).toBe('apple-touch-icon');
  const side = (png: Buffer) => [png.readUInt32BE(16), png.readUInt32BE(20)];
  for (const [name, type, square] of [['favicon-32.png', 'image/png', 32], ['favicon-16.png', 'image/png', 16], ['apple-touch-icon.png', 'image/png', 180]] as const) {
    const answer = await page.request.get(byName(name)?.href ?? '');
    expect([answer.status(), answer.headers()['content-type']], name).toEqual([200, type]);
    expect(side(await answer.body()), name).toEqual([square, square]);
  }
  const ico = await page.request.get(byName('favicon.ico')?.href ?? '');
  expect([ico.status(), ico.headers()['content-type']]).toEqual([200, 'image/x-icon']);
  const bytes = await ico.body();
  expect([bytes.readUInt16LE(0), bytes.readUInt16LE(2), bytes.readUInt16LE(4)]).toEqual([0, 1, 3]);
  const frames = [0, 1, 2].map((index) => {
    const at = 6 + index * 16;
    return { side: bytes[at], size: bytes.readUInt32LE(at + 8), offset: bytes.readUInt32LE(at + 12) };
  });
  expect(frames.map((frame) => frame.side)).toEqual([16, 32, 48]);
  for (const frame of frames) expect(frame.offset + frame.size, `frame ${frame.side} is complete`).toBeLessThanOrEqual(bytes.length);
  for (const frame of frames.slice(0, 2)) {
    const png = bytes.subarray(frame.offset, frame.offset + frame.size);
    expect(png.subarray(1, 4).toString('latin1')).toBe('PNG');
    expect(side(png)).toEqual([frame.side, frame.side]);
  }
  expect(frames[2].size).toBe(40 + 48 * 48 * 3 + 384);
});
