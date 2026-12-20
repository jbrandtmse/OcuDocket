import fs from 'node:fs';
import path from 'node:path';

import { BrowserContext, Page, expect, test } from '@playwright/test';

import { wordsOnTwoLines } from '../components/stub';
import { repositoryRoot, runCi } from '../tools/common.mjs';
import { apartFromRefusals, watchProblems } from './watch';
import { DESIGN_PATH, cssRgb as rgb, modeColors, parseFrontMatter } from '../tools/gen-tokens.mjs';

// The sign-in in Chromium against a served screen: what a tab with no token shows and calls, the layout of the sign-in in light
// and dark, the line under the title that says what OcuDocket is (also at 390 and 600 px), a refusal (the app's own notice and no
// browser dialog), a good sign-in, a reload and a new tab, sign-out, and the one refresh of a refused token. It reads
// OCD_SCREEN_URL (the printed address with its trailing slash) and the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are
// never printed. When OCD_SCREEN_REFUSED_USER and OCD_SCREEN_REFUSED_PASSWORD are set, an account that must be refused is tried
// too. One test (DW-40) checks that the notice above the button is announced: the panel's first region
// (`ocu-sign-in .panel > ocu-status`) stands before sign-in.json answers and then holds the notice's words as a hidden twin, the
// notice stands in no live region, and a later refusal is spoken by the same region.
const address = process.env['OCD_SCREEN_URL'] ?? '';
const user = process.env['OCD_SCREEN_USER'] ?? '';
const password = process.env['OCD_SCREEN_PASSWORD'] ?? '';
const refusedUser = process.env['OCD_SCREEN_REFUSED_USER'] ?? '';
const refusedPassword = process.env['OCD_SCREEN_REFUSED_PASSWORD'] ?? '';
const SESSION_KEY = 'ocudocket.session';
/** The catalogs' words, read from the catalog classes, so that the spec runs in a checkout where the generators have not run. */
const strings = JSON.parse(runCi(repositoryRoot(process.cwd()), 'catalogs.py', ['dump', repositoryRoot(process.cwd())])) as Record<string, string>;

const design = fs.readFileSync(path.join(repositoryRoot(process.cwd()), DESIGN_PATH), 'utf8');
const groups = parseFrontMatter(design);
const colors = modeColors(groups.colors);
const typography = Object.fromEntries(groups.typography as Array<[string, Record<string, string>]>);
const spacing = Object.fromEntries(groups.spacing as Array<[string, string]>);

interface Watched {
  fetches: string[];
  requests: string[];
  responses: Array<{ url: string; status: number }>;
  problems: string[];
  dialogs: number;
}

function requireEnvironment(): void {
  if (!address) throw new Error('OCD_SCREEN_URL is required: the address the install printed');
  if (!user || !password) throw new Error('OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required: the account to sign in with');
}

/** Listens to a page: its page errors, console errors and warnings, security policy violations, dialogs, and every request. */
async function watch(page: Page): Promise<Watched> {
  const seen: Watched = { fetches: [], requests: [], responses: [], problems: [], dialogs: 0 };
  await watchProblems(page, seen.problems, true);
  page.on('dialog', (dialog) => {
    seen.dialogs += 1;
    void dialog.dismiss();
  });
  page.on('request', (request) => {
    seen.requests.push(request.url());
    if (request.resourceType() === 'fetch' || request.resourceType() === 'xhr') seen.fetches.push(`${request.method()} ${new URL(request.url()).pathname}`);
  });
  page.on('response', (response) => seen.responses.push({ url: response.url(), status: response.status() }));
  return seen;
}

async function openAt(page: Page, hash: string): Promise<void> {
  await page.goto(`${address}${hash}`);
  await page.locator('ocu-sign-in form').waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
}

async function fill(page: Page, name: string, secret: string): Promise<void> {
  await page.locator('#ocu-sign-in-name').fill(name);
  await page.locator('#ocu-sign-in-password').fill(secret);
}

/** Signs in with the configured account, by pressing the button or, with `enter`, by pressing Enter in the Password field. */
async function signIn(page: Page, enter = false): Promise<void> {
  await fill(page, user, password);
  if (enter) await page.locator('#ocu-sign-in-password').press('Enter');
  else await page.locator('ocu-sign-in ocu-button-primary button').click();
  await page.locator('ocu-root ocu-home').waitFor({ state: 'attached' });
}

/** What the tab's one stored object holds when it holds the tokens; null when there is none, or only the last reset number. */
const tokens = (page: Page): Promise<string | null> =>
  page.evaluate((key) => {
    const text = sessionStorage.getItem(key);
    try {
      const held = JSON.parse(text ?? 'null') as { access?: unknown } | null;
      return held !== null && typeof held.access === 'string' ? text : null;
    } catch {
      return null;
    }
  }, SESSION_KEY);

const statusAnswers = (seen: Watched): number[] => seen.responses.filter((response) => new URL(response.url).pathname.endsWith('/v1/status')).map((response) => response.status);


test.beforeAll(requireEnvironment);

test('a tab with no token shows the sign-in on any address, keeps the address, and calls only sign-in.json', async ({ context }) => {
  const problems: string[] = [];
  for (const hash of ['#/', '#/anything']) {
    const page = await context.newPage();
    const seen = await watch(page);
    await openAt(page, hash);
    expect(new URL(page.url()).hash, hash).toBe(hash);
    await expect(page.locator('ocu-root ocu-sign-in')).toHaveCount(1);
    await expect(page.locator('ocu-root ocu-home, ocu-root router-outlet')).toHaveCount(0);
    expect(seen.fetches, hash).toEqual(['GET /ocudocket/sign-in.json']);
    expect(seen.requests.filter((url) => new URL(url).pathname.startsWith('/ocudocket/api/')), hash).toEqual([]);
    problems.push(...seen.problems);
  }
  expect(problems).toEqual([]);
});

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`the local sign-in in ${scheme} mode`, () => {
    test.use({ colorScheme: scheme });
    const mode = scheme === 'light' ? colors.light : colors.dark;

    test('has the panel, fields, show control, large button and README line of the design', async ({ page }) => {
      const seen = await watch(page);
      await openAt(page, '#/');
      const measured = await page.evaluate(() => {
        const rect = (element: Element) => {
          const box = element.getBoundingClientRect();
          return { left: box.left, right: box.right, top: box.top, bottom: box.bottom, width: box.width, height: box.height };
        };
        const style = (element: Element) => getComputedStyle(element);
        const one = (selector: string) => document.querySelector(selector) as HTMLElement;
        const panel = one('ocu-sign-in .panel');
        const name = one('#ocu-sign-in-name');
        const secret = one('#ocu-sign-in-password');
        const show = one('ocu-sign-in button.show');
        const submit = one('ocu-sign-in ocu-button-primary button');
        const title = one('ocu-sign-in h1');
        const label = one('label[for="ocu-sign-in-name"]');
        const readme = one('ocu-sign-in p.line');
        const form = one('ocu-sign-in form');
        const text = (element: Element) => {
          const s = style(element);
          return [s.fontFamily.split(',')[0].replace(/["']/g, '').trim(), s.fontSize, s.fontWeight, s.lineHeight];
        };
        const box = (element: Element) => {
          const s = style(element);
          return {
            height: rect(element).height,
            border: [s.borderTopWidth, s.borderTopColor, s.borderTopLeftRadius],
            padding: [s.paddingLeft, s.paddingRight],
            background: s.backgroundColor,
            color: s.color,
          };
        };
        // Chromium draws and reports a border of 1.5 px as 1 px, so the width is read from the rule and the token it names.
        const boxRule = Array.from(document.styleSheets)
          .flatMap((sheet) => Array.from(sheet.cssRules))
          .find((rule) => rule instanceof CSSStyleRule && /^\.box\b/.test(rule.selectorText)) as CSSStyleRule | undefined;
        const root = parseFloat(getComputedStyle(document.documentElement).fontSize);
        const controlBorder = getComputedStyle(document.documentElement).getPropertyValue('--spacing-control-border').trim();
        return {
          boxBorder: { rule: boxRule?.style.cssText ?? '', width: controlBorder.endsWith('rem') ? parseFloat(controlBorder) * root : Number.NaN },
          viewport: document.documentElement.clientWidth,
          pageBackground: style(document.body).backgroundColor,
          panel: { ...rect(panel), ...box(panel), paddingTop: style(panel).paddingTop },
          name: box(name),
          secret: box(secret),
          secretRect: rect(secret),
          show: { ...rect(show), color: style(show).color, decoration: style(show).textDecorationLine, tag: show.tagName, link: show.classList.contains('link') },
          submit: { ...rect(submit), background: style(submit).backgroundColor, color: style(submit).color, text: text(submit) },
          formRect: rect(form),
          title: { text: text(title), color: style(title).color },
          label: { text: text(label), color: style(label).color },
          readme: { color: style(readme).color, text: text(readme), top: rect(readme).top },
          nameText: text(name),
          order: [rect(one('ocu-sign-in ocu-brand')).top, rect(title).top, rect(name).top, rect(secret).top, rect(submit).top, rect(readme).top],
          lockupGap: rect(title).top - rect(one('ocu-sign-in ocu-brand')).bottom,
          guide: document.querySelectorAll('app-header, ocu-guide, [class*="guide"], header').length,
          autofocus: document.querySelectorAll('[autofocus]').length,
          focused: document.activeElement?.tagName,
        };
      });
      expect(measured.pageBackground).toBe(rgb(mode['canvas']));
      expect(measured.panel.width).toBe(440);
      expect(Math.abs((measured.panel.left + measured.panel.right) / 2 - measured.viewport / 2)).toBeLessThanOrEqual(1);
      expect(measured.panel.background).toBe(rgb(mode['surface']));
      expect(measured.panel.border).toEqual(['1px', rgb(mode['line']), '12px']);
      expect([measured.panel.paddingTop, ...measured.panel.padding]).toEqual(['24px', '24px', '24px']);
      const display = typography['display'];
      expect([measured.title.text[0], measured.title.text[1], measured.title.text[2], measured.title.text[3]]).toEqual([display['fontFamily'], display['fontSize'], display['fontWeight'], display['lineHeight']]);
      expect(measured.title.color).toBe(rgb(mode['ink']));
      const label = typography['label'];
      expect(measured.label.text).toEqual([label['fontFamily'], label['fontSize'], label['fontWeight'], label['lineHeight']]);
      expect(measured.label.color).toBe(rgb(mode['ink-muted']));
      const body = typography['body'];
      expect(measured.nameText).toEqual([body['fontFamily'], body['fontSize'], body['fontWeight'], body['lineHeight']]);
      expect(measured.boxBorder.width).toBe(1.5);
      expect(measured.boxBorder.rule).toContain('var(--spacing-control-border)');
      for (const field of [measured.name, measured.secret]) {
        expect(field.height).toBeGreaterThanOrEqual(48);
        expect([field.border[1], field.border[2]]).toEqual([rgb(mode['line-strong']), '8px']);
        expect(parseFloat(field.border[0])).toBeGreaterThanOrEqual(1);
        expect(field.padding[0]).toBe('16px');
        expect(field.background).toBe(rgb(mode['surface']));
        expect(field.color).toBe(rgb(mode['ink']));
      }
      expect(measured.show.tag).toBe('BUTTON');
      expect(measured.show.link).toBe(true);
      expect(measured.show.color).toBe(rgb(mode['action-ink']));
      expect(measured.show.decoration).toBe('underline');
      expect(measured.show.height).toBeCloseTo(measured.secretRect.height, 1);
      expect(measured.secretRect.right - measured.show.right).toBeLessThanOrEqual(1.5);
      expect(measured.show.width).toBeGreaterThanOrEqual(44);
      expect(measured.submit.height).toBeGreaterThanOrEqual(48);
      expect(measured.submit.width).toBeCloseTo(measured.formRect.width, 0);
      expect(measured.submit.background).toBe(rgb(mode['action']));
      expect(measured.submit.color).toBe(rgb(mode['on-action']));
      const strong = typography['body-strong'];
      expect(measured.submit.text).toEqual([strong['fontFamily'], strong['fontSize'], strong['fontWeight'], strong['lineHeight']]);
      expect(measured.readme.color).toBe(rgb(mode['ink-muted']));
      expect(measured.order).toEqual([...measured.order].sort((a, b) => a - b));
      expect(measured.lockupGap).toBeCloseTo(parseFloat(spacing['24']), 0);
      expect(measured.guide).toBe(0);
      expect(measured.autofocus).toBe(0);
      expect(measured.focused).toBe('BODY');
      expect(seen.problems).toEqual([]);
    });
  });
}

// The line that says what OcuDocket is: the element right after the title on a local install and on the demo, in both modes, with the
// panel's other lines as they were, and in whole words with no sideways scroll at 390 and 600 px.
for (const scheme of ['light', 'dark'] as const) {
  for (const demo of [false, true]) {
    test(`the ${demo ? 'online demo' : 'local'} sign-in says what OcuDocket is right under the title, in ${scheme} mode`, async ({ browser }) => {
      const mode = scheme === 'light' ? colors.light : colors.dark;
      const context = await browser.newContext({ colorScheme: scheme });
      try {
        const page = await context.newPage();
        const seen = await watch(page);
        if (demo) await page.route('**/sign-in.json', (route) => route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ demo: true, name: 'fixture-name', password: 'fixture-secret' }) }));
        await openAt(page, '#/');
        const about = page.locator('ocu-sign-in p.about');
        await expect(about).toHaveCount(1);
        await expect(about).toHaveText(strings['shell.sign-in.about']);
        const measured = await about.evaluate((node) => {
          const style = getComputedStyle(node);
          const title = document.querySelector('ocu-sign-in h1') as HTMLElement;
          return { right: title.nextElementSibling === node, color: style.color, size: style.fontSize, weight: style.fontWeight, lineHeight: style.lineHeight, below: node.getBoundingClientRect().top >= title.getBoundingClientRect().bottom };
        });
        expect(measured.right, 'the element right after the title').toBe(true);
        expect(measured.below).toBe(true);
        expect(measured.color).toBe(rgb(mode['ink']));
        expect([measured.size, measured.weight, measured.lineHeight]).toEqual([typography['body']['fontSize'], typography['body']['fontWeight'], typography['body']['lineHeight']]);
        expect(await page.locator('ocu-sign-in p.line').count(), 'the panel keeps its one line').toBe(1);
        expect(seen.problems).toEqual([]);
      } finally {
        await context.close();
      }
    });
  }
}

for (const width of [390, 600]) {
  for (const demo of [false, true]) {
    test(`the ${demo ? 'online demo' : 'local'} sign-in keeps whole words and does not scroll sideways at ${width} px`, async ({ browser }) => {
      const context = await browser.newContext({ viewport: { width, height: 800 } });
      try {
        const page = await context.newPage();
        const seen = await watch(page);
        if (demo) await page.route('**/sign-in.json', (route) => route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ demo: true, name: 'fixture-name', password: 'fixture-secret' }) }));
        await openAt(page, '#/');
        await expect(page.locator('ocu-sign-in p.about')).toHaveText(strings['shell.sign-in.about']);
        expect(await wordsOnTwoLines(page.locator('ocu-sign-in'))).toEqual([]);
        expect(await page.evaluate(() => (document.scrollingElement?.scrollWidth ?? 0) <= document.documentElement.clientWidth)).toBe(true);
        expect(seen.problems).toEqual([]);
      } finally {
        await context.close();
      }
    });
  }
}

test('the online demo\'s sign-in puts the filled Enter the demo first, and both buttons as wide as the form', async ({ page }) => {
  const seen = await watch(page);
  await page.route('**/sign-in.json', (route) => route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ demo: true, name: 'fixture-name', password: 'fixture-secret' }) }));
  await openAt(page, '#/');
  const measured = await page.evaluate(() => {
    const one = (selector: string) => document.querySelector(selector) as HTMLElement;
    const box = (element: Element) => element.getBoundingClientRect();
    const demo = one('ocu-sign-in ocu-button-primary button');
    const submit = one('ocu-sign-in ocu-button-secondary button');
    return {
      form: box(one('ocu-sign-in form')).width,
      demo: { width: box(demo).width, top: box(demo).top, background: getComputedStyle(demo).backgroundColor, type: demo.getAttribute('type') },
      submit: { width: box(submit).width, top: box(submit).top, background: getComputedStyle(submit).backgroundColor, type: submit.getAttribute('type') },
      nameTop: box(one('#ocu-sign-in-name')).top,
      lines: document.querySelectorAll('ocu-sign-in p.line').length,
      primaries: document.querySelectorAll('ocu-sign-in ocu-button-primary').length,
    };
  });
  expect(measured.demo.width).toBeCloseTo(measured.form, 0);
  expect(measured.submit.width).toBeCloseTo(measured.form, 0);
  expect(measured.demo.top).toBeLessThan(measured.nameTop);
  expect(measured.nameTop).toBeLessThan(measured.submit.top);
  expect(measured.demo.background).toBe(rgb(colors.light['action']));
  expect(measured.submit.background).not.toBe(rgb(colors.light['action']));
  expect([measured.demo.type, measured.submit.type]).toEqual(['button', 'submit']);
  expect([measured.lines, measured.primaries]).toEqual([1, 1]);
  expect(seen.problems).toEqual([]);
});

test('a wrong password shows the app\'s own warning above the button, keeps the name and the password, opens no dialog, and a good sign-in follows', async ({ page }) => {
  const seen = await watch(page);
  await openAt(page, '#/');
  await fill(page, user, `${password}-wrong`);
  const refusal = page.waitForResponse((response) => new URL(response.url()).pathname.endsWith('/login'));
  await page.locator('ocu-sign-in ocu-button-primary button').click();
  const refused = await refusal;
  expect(refused.status()).toBe(401);
  expect(await refused.headerValue('www-authenticate'), 'a challenge header would open the browser\'s own sign-in box').toBeNull();
  const notice = page.locator('ocu-sign-in ocu-result-notice');
  await expect(notice).toHaveCount(1);
  await expect(notice).toHaveAttribute('data-tone', 'warning');
  await expect(page.locator('ocu-sign-in ocu-button-primary button')).toBeVisible();
  await expect(page.locator('#ocu-sign-in-name')).toHaveValue(user);
  // Compared as a flag, so that a failure never prints the password.
  expect((await page.locator('#ocu-sign-in-password').inputValue()) === `${password}-wrong`, 'the password is kept').toBe(true);
  expect(seen.dialogs).toBe(0);
  expect((await tokens(page)) === null, 'no tokens are held').toBe(true);
  await signIn(page);
  expect(seen.dialogs).toBe(0);
  expect(apartFromRefusals(seen.problems)).toEqual([]);
});

test('Enter in the Name field submits the form, a refusal leaves the focus in that field, and Enter there signs in', async ({ page }) => {
  const seen = await watch(page);
  await openAt(page, '#/');
  await fill(page, user, `${password}-wrong`);
  const name = page.locator('#ocu-sign-in-name');
  await name.focus();
  const refusal = page.waitForResponse((response) => new URL(response.url()).pathname.endsWith('/login'));
  await name.press('Enter');
  expect((await refusal).status()).toBe(401);
  await expect(page.locator('ocu-sign-in ocu-result-notice')).toHaveAttribute('data-tone', 'warning');
  expect(await page.evaluate(() => document.activeElement?.id), 'no focus is moved by a refusal').toBe('ocu-sign-in-name');
  await page.locator('#ocu-sign-in-password').fill(password);
  await name.focus();
  await name.press('Enter');
  await page.locator('ocu-root ocu-home').waitFor({ state: 'attached' });
  expect(await page.evaluate(() => document.activeElement?.tagName), 'no focus is moved by a good sign-in').toBe('BODY');
  expect(seen.dialogs).toBe(0);
  expect(apartFromRefusals(seen.problems)).toEqual([]);
});

test('a good sign-in keeps the tokens in this tab\'s sessionStorage alone, opens the home view and reads the status with the token', async ({ page }) => {
  const seen = await watch(page);
  await openAt(page, '#/');
  await signIn(page);
  expect(new URL(page.url()).hash).toBe('#/');
  await expect(page.locator('ocu-root ocu-sign-in')).toHaveCount(0);
  const stored = JSON.parse((await tokens(page)) ?? 'null') as { access: string; refresh: string } | null;
  expect(typeof stored?.access).toBe('string');
  expect(typeof stored?.refresh).toBe('string');
  expect(await page.evaluate(() => [localStorage.length, document.cookie])).toEqual([0, '']);
  await expect.poll(() => statusAnswers(seen).length).toBeGreaterThanOrEqual(1);
  expect(statusAnswers(seen).every((status) => status === 200), 'every status read is answered 200').toBe(true);
  expect(seen.problems).toEqual([]);
});

test('a reload stays signed in on the same view with no login, and a new tab asks again and then opens its address', async ({ page, context }) => {
  const seen = await watch(page);
  await openAt(page, '#/');
  await signIn(page);
  seen.fetches.length = 0;
  await page.reload();
  await page.locator('ocu-root ocu-home').waitFor({ state: 'attached' });
  await expect(page.locator('ocu-root ocu-sign-in')).toHaveCount(0);
  expect(seen.fetches.filter((call) => call.endsWith('/login'))).toEqual([]);
  expect(seen.fetches.filter((call) => call.endsWith('/sign-in.json')).length, 'only the frame reads sign-in.json, once, for the demo flag').toBeLessThanOrEqual(1);
  const other = await newTab(context);
  await openAt(other.page, '#/');
  expect((await tokens(other.page)) === null, 'the new tab holds no tokens').toBe(true);
  await signIn(other.page, true);
  expect(new URL(other.page.url()).hash).toBe('#/');
  expect([...seen.problems, ...other.seen.problems]).toEqual([]);
});

async function newTab(context: BrowserContext): Promise<{ page: Page; seen: Watched }> {
  const page = await context.newPage();
  return { page, seen: await watch(page) };
}

test('Sign out ends the tab\'s session at once with no question, and the sign-in says so', async ({ page }) => {
  const seen = await watch(page);
  await openAt(page, '#/');
  await signIn(page);
  await expect.poll(() => statusAnswers(seen).length).toBeGreaterThanOrEqual(1);
  await page.locator('ocu-app-header button.link-standalone').click();
  await page.locator('ocu-sign-in form').waitFor();
  expect((await tokens(page)) === null, 'no tokens are held').toBe(true);
  await expect(page.locator('ocu-sign-in ocu-result-notice')).toHaveAttribute('data-tone', 'success');
  expect(new URL(page.url()).hash).toBe('#/');
  expect(seen.dialogs).toBe(0);
  expect(seen.fetches.filter((call) => call.endsWith('/logout'))).toEqual(['POST /ocudocket/api/logout']);
  await signIn(page);
  expect(seen.problems).toEqual([]);
});

test('the session notice and a later refusal are announced by the panel\'s first region, which stood before sign-in.json answered (DW-40)', async ({ page }) => {
  const seen = await watch(page);
  await openAt(page, '#/');
  await signIn(page);
  await expect.poll(() => statusAnswers(seen).length).toBeGreaterThanOrEqual(1);
  let release: () => void = () => undefined;
  const gate = new Promise<void>((done) => {
    release = done;
  });
  await page.route('**/sign-in.json', async (route) => {
    await gate;
    await route.continue();
  });
  await page.locator('ocu-app-header button.link-standalone').click();
  const region = page.locator('ocu-sign-in .panel > ocu-status');
  await expect(region).toHaveCount(1);
  const handle = await region.elementHandle();
  if (handle === null) throw new Error('no first region');
  await expect(page.locator('ocu-sign-in form')).toHaveCount(0);
  expect(await handle.evaluate((element) => [element.getAttribute('role'), element.getAttribute('aria-live'), (element.textContent ?? '').trim()])).toEqual(['status', 'polite', '']);
  release();
  await page.locator('ocu-sign-in form').waitFor();
  const shownWords = (): Promise<string> =>
    page.locator('ocu-sign-in ocu-result-notice').evaluate((element) => {
      const copy = element.cloneNode(true) as Element;
      copy.querySelectorAll('ocu-icon').forEach((part) => part.remove());
      return (copy.textContent ?? '').replace(/\s+/g, ' ').trim();
    });
  const spokenWords = (): Promise<string> => handle.evaluate((element) => (element.textContent ?? '').replace(/\s+/g, ' ').trim());
  const expectSpoken = async (words: string): Promise<void> => {
    expect(words).not.toBe('');
    expect(await spokenWords()).toBe(words);
    expect(await handle.evaluate((element) => [element.isConnected, element.getAttribute('role'), element.querySelector('.spoken') !== null])).toEqual([true, 'status', true]);
    // The twin is out of sight: its box is at most 2 px wide.
    expect(await handle.evaluate((element) => element.querySelector('.spoken')?.getBoundingClientRect().width ?? Number.POSITIVE_INFINITY)).toBeLessThanOrEqual(2);
    expect(await page.locator('ocu-sign-in ocu-result-notice').evaluate((element) => element.closest('[role="status"], [aria-live]') === null)).toBe(true);
    expect(await page.evaluate((text) => Array.from(document.querySelectorAll('[role="status"], [aria-live]')).filter((live) => (live.textContent ?? '').includes(text)).length, words)).toBe(1);
  };
  await expect(page.locator('ocu-sign-in ocu-result-notice')).toHaveAttribute('data-tone', 'success');
  await expectSpoken(await shownWords());
  // A wrong password: the same region speaks the refusal.
  await fill(page, user, `${password}-not`);
  await page.locator('ocu-sign-in ocu-button-primary button').click();
  await expect(page.locator('ocu-sign-in ocu-result-notice')).toHaveAttribute('data-tone', 'warning');
  await expect.poll(spokenWords).toBe(await shownWords());
  await expectSpoken(await shownWords());
  expect(apartFromRefusals(seen.problems)).toEqual([]);
});

test('a refused access token causes exactly one refresh, and the status call then answers 200', async ({ page }) => {
  const seen = await watch(page);
  await openAt(page, '#/');
  await signIn(page);
  await expect.poll(() => statusAnswers(seen).length).toBeGreaterThanOrEqual(1);
  await page.evaluate((key) => {
    const held = JSON.parse(sessionStorage.getItem(key) ?? '{}') as { access: string };
    sessionStorage.setItem(key, JSON.stringify({ ...held, access: `${held.access}-bad` }));
  }, SESSION_KEY);
  seen.fetches.length = 0;
  seen.responses.length = 0;
  await page.reload();
  await page.locator('ocu-root ocu-home').waitFor({ state: 'attached' });
  await expect.poll(() => statusAnswers(seen).slice(0, 2)).toEqual([401, 200]);
  expect(seen.fetches.filter((call) => call.endsWith('/refresh'))).toEqual(['POST /ocudocket/api/refresh']);
  expect(seen.dialogs).toBe(0);
  expect(apartFromRefusals(seen.problems)).toEqual([]);
});

test.describe('the configured account', () => {
  test.skip(!refusedUser || !refusedPassword, 'OCD_SCREEN_REFUSED_USER and OCD_SCREEN_REFUSED_PASSWORD are not set');

  test('signs in, and the account the install does not have is refused with the app\'s notice', async ({ page }) => {
    const seen = await watch(page);
    await openAt(page, '#/');
    await fill(page, refusedUser, refusedPassword);
    const refusal = page.waitForResponse((response) => new URL(response.url()).pathname.endsWith('/login'));
    await page.locator('ocu-sign-in ocu-button-primary button').click();
    expect((await refusal).status()).toBe(401);
    await expect(page.locator('ocu-sign-in ocu-result-notice')).toHaveAttribute('data-tone', 'warning');
    await expect(page.locator('ocu-sign-in ocu-failure-notice')).toHaveCount(0);
    expect((await tokens(page)) === null, 'no tokens are held').toBe(true);
    expect(seen.dialogs).toBe(0);
    await signIn(page);
    await expect(page.locator('ocu-root ocu-home')).toHaveCount(1);
    expect(apartFromRefusals(seen.problems)).toEqual([]);
  });
});
