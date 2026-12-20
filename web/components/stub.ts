import fs from 'node:fs';
import path from 'node:path';

import { Locator, Page } from '@playwright/test';

import { repositoryRoot } from '../tools/common.mjs';
import { DESIGN_PATH, modeColors, parseFrontMatter } from '../tools/gen-tokens.mjs';

// What the gallery specs share: the design tokens read from the DESIGN.md front matter, the stubbed instance (the sign-in file, the
// status call and a stored session) that the harnesses of the gallery build run against, and the measures of an element and of a
// grid's cells. The browser specs use the measures too, so nothing here reads web/src/generated/.

/** The colors of both modes, the spacing and the typography of DESIGN.md, and `px`, a spacing key in pixels. */
export function designTokens() {
  const groups = parseFrontMatter(fs.readFileSync(path.join(repositoryRoot(process.cwd()), DESIGN_PATH), 'utf8'));
  const spacing = Object.fromEntries(groups.spacing as Array<[string, string]>);
  const typography = Object.fromEntries(groups.typography as Array<[string, Record<string, string>]>);
  return { colors: modeColors(groups.colors), spacing, typography, px: (token: string): number => Number.parseFloat(spacing[token]) };
}

export const SESSION_KEY = 'ocudocket.session';
export const AS_OF_TEXT = 'Friday, December 11, 2026';

/** The stubbed instance: what the next status answer says. */
export interface Instance {
  stateVersion: string;
  features: string[];
  resetNumber: number;
  changesStopped: boolean;
  /** The time the saved copy was captured (a Docker install), or null where there is none (an IPM install). */
  capturedAt: string | null;
  failing: boolean;
  statusCalls: number;
  /** The instant the demo starts fresh (an ISO 8601 UTC instant), or null while nothing has changed since the last reset. */
  startsFreshAt?: string | null;
}

export function newInstance(overrides: Partial<Instance> = {}): Instance {
  return { stateVersion: '1-0', features: [], resetNumber: 1, changesStopped: false, capturedAt: null, failing: false, statusCalls: 0, ...overrides };
}

/** Collects the page's errors: a page error, a console error or warning, and a failed response of the page's own files. */
export function watchProblems(page: Page): string[] {
  const problems: string[] = [];
  page.on('pageerror', (error) => problems.push(`page error: ${error.message}`));
  page.on('console', (message) => {
    if (message.type() === 'error' || message.type() === 'warning') problems.push(`console ${message.type()}: ${message.text()}`);
  });
  page.on('response', (response) => {
    if (response.status() >= 400 && !response.url().includes('/api/')) problems.push(`${response.status()} ${response.url()}`);
  });
  return problems;
}

/** Answers the sign-in file and the status call from `instance`, and stores a session in the tab before the page starts. */
export async function stubInstance(page: Page, instance: Instance): Promise<void> {
  await page.route('**/ocudocket/sign-in.json', (route) => route.fulfill({ contentType: 'application/json', body: JSON.stringify({ demo: false }) }));
  await page.route('**/ocudocket/api/v1/status', (route) => {
    instance.statusCalls += 1;
    if (instance.failing) return route.abort('connectionrefused');
    const data = {
      stateVersion: instance.stateVersion,
      capturedAt: instance.capturedAt,
      resetNumber: instance.resetNumber,
      restoredAt: null,
      startsFreshAt: instance.startsFreshAt ?? null,
      changesStopped: instance.changesStopped,
      serverTime: '2026-12-11T15:00:00Z',
      features: instance.features,
    };
    return route.fulfill({ contentType: 'application/json', body: JSON.stringify({ asOf: '2026-12-11', asOfText: AS_OF_TEXT, dataset: 'd', stateVersion: instance.stateVersion, data }) });
  });
  await page.addInitScript(
    ({ key }) => {
      if (sessionStorage.getItem(key) === null) sessionStorage.setItem(key, JSON.stringify({ access: 'A', refresh: 'R' }));
    },
    { key: SESSION_KEY },
  );
}

export async function style(locator: Locator, ...properties: string[]): Promise<string[]> {
  return locator.evaluate((element, names) => {
    const computed = getComputedStyle(element);
    return names.map((name) => computed.getPropertyValue(name));
  }, properties);
}

export interface Box {
  left: number;
  top: number;
  right: number;
  bottom: number;
  width: number;
  height: number;
}

export const box = (locator: Locator): Promise<Box> =>
  locator.evaluate((element) => {
    const rect = element.getBoundingClientRect();
    return { left: rect.left, top: rect.top, right: rect.right, bottom: rect.bottom, width: rect.width, height: rect.height };
  });

/** True when the page is no wider than its window, so that it does not scroll sideways. */
export const noSideways = (page: Page): Promise<boolean> =>
  page.evaluate(() => (document.scrollingElement?.scrollWidth ?? 0) <= document.documentElement.clientWidth);

/**
 * The words of the locator's subtree that are drawn on more than one line, so that a word broken inside itself shows. A break right
 * after a hyphen is a word break and does not count; text inside a visually hidden element (a box of 2 px or less) is skipped.
 */
export const wordsOnTwoLines = (locator: Locator): Promise<string[]> =>
  locator.evaluate((root) => {
    const hidden = (node: Node): boolean => {
      for (let element = node.parentElement; element !== null; element = element.parentElement) {
        const rect = element.getBoundingClientRect();
        if (rect.width <= 2 && rect.height <= 2 && getComputedStyle(element).overflow !== 'visible') return true;
        if (element === root) break;
      }
      return false;
    };
    const words: string[] = [];
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    for (let node = walker.nextNode(); node !== null; node = walker.nextNode()) {
      if (hidden(node)) continue;
      for (const match of (node.textContent ?? '').matchAll(/\S+/g)) {
        const start = match.index ?? 0;
        for (const part of match[0].matchAll(/[^-]+-?|-/g)) {
          const range = document.createRange();
          range.setStart(node, start + (part.index ?? 0));
          range.setEnd(node, start + (part.index ?? 0) + part[0].length);
          if (new Set([...range.getClientRects()].map((rect) => Math.round(rect.top))).size > 1) {
            words.push(match[0]);
            break;
          }
        }
      }
    }
    return words;
  });

/** The box of every element the locator matches now, read in one pass: it waits for none, so a re-render cannot leave a stale index. */
export const boxesOf = (locator: Locator): Promise<Box[]> =>
  locator.evaluateAll((elements) =>
    elements.map((element) => {
      const rect = element.getBoundingClientRect();
      return { left: rect.left, top: rect.top, right: rect.right, bottom: rect.bottom, width: rect.width, height: rect.height };
    }),
  );

/** Where a cell of a three-column grid stands: the column it starts in, the columns it spans, the top of its row and its height. */
export interface Cell {
  start: number;
  span: number;
  top: number;
  height: number;
}

/** The cell of each child of the three-column grid under the selector, measured from the laid-out boxes and the grid's own gap. */
export async function cells(page: Page, selector = '.grid'): Promise<Cell[]> {
  return page.locator(selector).first().evaluate((grid) => {
    const gap = Number.parseFloat(getComputedStyle(grid).columnGap);
    const left = grid.getBoundingClientRect().left + grid.clientLeft;
    const column = (grid.clientWidth - 2 * gap) / 3;
    return Array.from(grid.children).map((child) => {
      const rect = child.getBoundingClientRect();
      return { start: Math.round((rect.left - left) / (column + gap)), span: Math.round((rect.width + gap) / (column + gap)), top: Math.round(rect.top), height: rect.height };
    });
  });
}

/** The contrast ratio of every text node under the selector against its painted background, with the floor each needs. */
export async function contrastOf(page: Page, selector: string): Promise<Array<{ text: string; ratio: number; floor: number }>> {
  return page.locator(selector).first().evaluate((root) => {
    const channel = (byte: number): number => {
      const value = byte / 255;
      return value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4;
    };
    const parse = (color: string): { r: number; g: number; b: number; a: number } => {
      const found = color.match(/[\d.]+/g)?.map(Number) ?? [0, 0, 0, 0];
      return { r: found[0], g: found[1], b: found[2], a: found[3] ?? 1 };
    };
    const luminance = (c: { r: number; g: number; b: number }): number => 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
    const painted = (element: Element | null): { r: number; g: number; b: number; a: number } => {
      for (let node = element; node !== null; node = node.parentElement) {
        const color = parse(getComputedStyle(node).backgroundColor);
        if (color.a > 0) return color;
      }
      return { r: 255, g: 255, b: 255, a: 1 };
    };
    const found: Array<{ text: string; ratio: number; floor: number }> = [];
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    for (let node = walker.nextNode(); node !== null; node = walker.nextNode()) {
      const text = (node.textContent ?? '').trim();
      const parent = node.parentElement;
      if (text === '' || parent === null) continue;
      const computed = getComputedStyle(parent);
      const [high, low] = [luminance(parse(computed.color)), luminance(painted(parent))].sort((a, b) => b - a);
      const size = Number.parseFloat(computed.fontSize);
      const large = size >= 24 || (size >= 18.66 && Number.parseInt(computed.fontWeight, 10) >= 700);
      found.push({ text, ratio: (high + 0.05) / (low + 0.05), floor: large ? 3 : 4.5 });
    }
    return found;
  });
}
