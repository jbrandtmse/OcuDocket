import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { exampleOf, readContract } from '../../../tools/contract-examples.mjs';
import { areaRoutes, viewEntries } from '../../generated/areas';
import type { FeedHealth } from '../../generated/api';
import { strings } from '../../generated/strings';
import { VIEW_ENTRIES } from '../other-views/entries';
import { ViewEntriesComponent } from '../other-views/view-entries.component';
import { VIEW_ENTRY_ORDER } from '../shell/area';
import { withHome } from '../shell/app.routes';
import { formatInstant } from '../shell/clock-time';
import { Frame } from '../shell/frame';
import { ShellApi } from '../shell/shell-api';
import { area } from './area';
import { HealthViewComponent } from './health-view.component';
import { routes } from './routes';

// Tier 1 of the health view: the three answers of the contract (no attempt, no error, with errors), the loading line, the failed load
// and its "Try again", the refetch on a state version, a bad instant, the entry under "Other views" and its feature, under jsdom,
// which applies no component stylesheet; how the view looks is the gallery's check in Chromium (web/components/feed-health.spec.ts).
// The API is a stub with the one call the area makes, the frame a stub, and the answers are the contract's own examples. The API's
// texts are pinned as served; the screen's labels are read from the generated catalog strings.

const contract = readContract('feeds');
const answer = (name: string): FeedHealth => exampleOf<{ data: FeedHealth }>(contract, 'getFeeds', name).data;
const answers = { noAttempt: answer('no-attempt'), noError: answer('no-error'), withErrors: answer('with-errors') };

const stubs = {
  frame: { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status', 'kpis', 'feeds']), guideOn: signal(true) },
  getFeeds: vi.fn(),
};
const api = { getFeeds: stubs.getFeeds };

beforeEach(() => {
  stubs.frame.version.set('1-0');
  stubs.frame.features.set(['status', 'kpis', 'feeds']);
  stubs.frame.guideOn.set(true);
  stubs.getFeeds.mockReset();
  TestBed.configureTestingModule({
    providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: stubs.frame }, { provide: ShellApi, useValue: api }],
  });
});

afterEach(() => {
  vi.useRealTimers();
});

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
  fixture.detectChanges();
}

async function viewWith(data: FeedHealth): Promise<{ fixture: ComponentFixture<HealthViewComponent>; host: HTMLElement }> {
  stubs.getFeeds.mockImplementation(() => Promise.resolve({ data }));
  const fixture = TestBed.createComponent(HealthViewComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

/** The readings of the row as [label, value] pairs, in the order they stand. */
const readings = (host: HTMLElement): string[][] => all(host, '.reading').map((reading) => [words(reading.querySelector('.label') as Element), words(reading.querySelector('.value') as Element)]);
const since = (data: FeedHealth): string => formatInstant(data.countingSince, 'date-time') ?? '';
const headReadings = (data: FeedHealth): string[][] => [
  [strings['feeds.view.counting-since'], since(data)],
  [strings['feeds.view.attempts'], data.attempts.text],
  [strings['feeds.view.errors'], data.errors.text],
];

describe('the contract examples the view is read against', () => {
  it('hold the three states: no attempt, no error and errors of two types', () => {
    expect(answers.noAttempt.emptyLine).not.toBeNull();
    expect(answers.noAttempt.types).toEqual([]);
    expect(answers.noError.emptyLine).not.toBeNull();
    expect(answers.noError.attempts.value).not.toBe('0');
    expect(answers.withErrors.emptyLine).toBeNull();
    expect(answers.withErrors.types.map((type) => type.type)).toEqual(['no-answer', 'unreadable-answer']);
  });
});

describe('ocu-health-view', () => {
  it('NO_ATTEMPT: shows the name, since when it counts, no attempts and no errors, then the served line in the empty-state place and no type reading', async () => {
    const { host } = await viewWith(answers.noAttempt);
    expect(all(host, '.box')).toHaveLength(1);
    expect(all(host, '.row')).toHaveLength(1);
    expect(words(host.querySelector('.name') as Element)).toBe(answers.noAttempt.name);
    expect(readings(host)).toEqual(headReadings(answers.noAttempt));
    expect(readings(host)[0][1]).not.toBe('');
    expect(readings(host)[1][1]).toBe('0');
    expect(readings(host)[2][1]).toBe('0');
    expect(all(host, 'ocu-empty-state').map(words)).toEqual([answers.noAttempt.emptyLine]);
    expect(host.querySelector('table, ul, ol')).toBeNull();
    expect(host.querySelector('ocu-progress-line, ocu-failure-notice')).toBeNull();
  });

  it('NO_ERROR: shows the readings and the served line, and no type reading', async () => {
    const { host } = await viewWith(answers.noError);
    expect(readings(host)).toEqual(headReadings(answers.noError));
    expect(all(host, 'ocu-empty-state').map(words)).toEqual([answers.noError.emptyLine]);
    expect(words(host)).toContain(answers.noError.emptyLine as string);
  });

  it('WITH_ERRORS: shows one reading for each served type in served order, named and counted as served, and no empty line', async () => {
    const { host } = await viewWith(answers.withErrors);
    expect(readings(host)).toEqual([...headReadings(answers.withErrors), ...answers.withErrors.types.map((type) => [type.name, type.count.text])]);
    expect(host.querySelector('ocu-empty-state')).toBeNull();
  });

  it('shows the type name as served, never the stable id, and the count as served', async () => {
    const data: FeedHealth = { ...answers.withErrors, types: [{ type: 'refused-connection', name: 'Served name', count: { text: '9,999', value: '9999' } }] };
    const { host } = await viewWith(data);
    expect(readings(host).slice(3)).toEqual([['Served name', '9,999']]);
    expect(words(host)).not.toContain('refused-connection');
  });

  it('shows the served line in place of the types, and no type reading, even when types come with it', async () => {
    const { host } = await viewWith({ ...answers.withErrors, emptyLine: answers.noError.emptyLine });
    expect(readings(host)).toEqual(headReadings(answers.withErrors));
    expect(all(host, 'ocu-empty-state').map(words)).toEqual([answers.noError.emptyLine]);
  });

  it('shows the back link, the title and the labels from the catalog', async () => {
    const { host } = await viewWith(answers.withErrors);
    expect(words(host.querySelector('ocu-back-link') as Element)).toBe(strings['shell.view.home']);
    expect(words(host.querySelector('h1') as Element)).toBe(strings['feeds.view.title']);
  });

  it('LOADING: stands one progress line with the loading words where the container will be, and no container', async () => {
    stubs.getFeeds.mockImplementation(() => new Promise(() => undefined));
    const fixture = TestBed.createComponent(HealthViewComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(all(host, 'ocu-progress-line').map(words)).toEqual([strings['feeds.view.loading']]);
    expect(host.querySelector('.box')).toBeNull();
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
  });

  it('LOAD_FAILS: shows the failure notice, and "Try again" calls the API once more and shows the row', async () => {
    stubs.getFeeds.mockImplementation(() => Promise.reject(new Error('500')));
    const fixture = TestBed.createComponent(HealthViewComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('.box')).toBeNull();
    expect(host.querySelector('ocu-progress-line')).toBeNull();
    expect(stubs.getFeeds).toHaveBeenCalledTimes(1);
    stubs.getFeeds.mockImplementation(() => Promise.resolve({ data: answers.withErrors }));
    (host.querySelector('ocu-failure-notice button') as HTMLButtonElement).click();
    await settle(fixture);
    expect(stubs.getFeeds).toHaveBeenCalledTimes(2);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(readings(host)).toEqual([...headReadings(answers.withErrors), ...answers.withErrors.types.map((type) => [type.name, type.count.text])]);
  });

  it('LOAD_FAILS: the notice stays when the second load fails too', async () => {
    stubs.getFeeds.mockImplementation(() => Promise.reject(new Error('500')));
    const fixture = TestBed.createComponent(HealthViewComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    (host.querySelector('ocu-failure-notice button') as HTMLButtonElement).click();
    await settle(fixture);
    expect(stubs.getFeeds).toHaveBeenCalledTimes(2);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('.box')).toBeNull();
  });

  it('REFETCH: loads again when the state version moves and updates the counts in place, with no progress line over the shown row', async () => {
    const { fixture, host } = await viewWith(answers.withErrors);
    expect(stubs.getFeeds).toHaveBeenCalledTimes(1);
    const row = host.querySelector('.row');
    const later: FeedHealth = { ...answers.withErrors, attempts: { text: '1,300', value: '1300' }, errors: { text: '5', value: '5' }, types: [{ ...answers.withErrors.types[0], count: { text: '4', value: '4' } }, answers.withErrors.types[1]] };
    let release: (value: unknown) => void = () => undefined;
    stubs.getFeeds.mockImplementation(() => new Promise((done) => (release = done)));
    stubs.frame.version.set('1-1');
    await settle(fixture);
    expect(stubs.getFeeds).toHaveBeenCalledTimes(2);
    expect(readings(host)[1][1]).toBe('1,234');
    expect(host.querySelector('ocu-progress-line')).toBeNull();
    release({ data: later });
    await settle(fixture);
    expect(readings(host)).toEqual([...headReadings(later), ...later.types.map((type) => [type.name, type.count.text])]);
    expect(host.querySelector('.row')).toBe(row);
    expect(host.querySelector('ocu-progress-line, ocu-failure-notice')).toBeNull();
  });

  it('REFETCH: a failed refetch keeps the last answer on screen', async () => {
    const { fixture, host } = await viewWith(answers.withErrors);
    stubs.getFeeds.mockImplementation(() => Promise.reject(new Error('500')));
    stubs.frame.version.set('1-1');
    await settle(fixture);
    expect(stubs.getFeeds).toHaveBeenCalledTimes(2);
    expect(readings(host)).toEqual([...headReadings(answers.withErrors), ...answers.withErrors.types.map((type) => [type.name, type.count.text])]);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
  });

  it('never loads on its own: with no state version change it calls the API once, however long the view stays open', async () => {
    stubs.getFeeds.mockImplementation(() => Promise.resolve({ data: answers.noError }));
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'setInterval', 'clearInterval'] });
    const fixture = TestBed.createComponent(HealthViewComponent);
    await vi.advanceTimersByTimeAsync(10 * 60_000);
    vi.useRealTimers();
    await settle(fixture);
    expect(stubs.getFeeds).toHaveBeenCalledTimes(1);
    expect(readings(fixture.nativeElement as HTMLElement)).toEqual(headReadings(answers.noError));
  });

  it('BAD_INSTANT: leaves the since value empty and breaks nothing else', async () => {
    const { host } = await viewWith({ ...answers.withErrors, countingSince: 'yesterday' });
    expect(readings(host)[0]).toEqual([strings['feeds.view.counting-since'], '']);
    expect(readings(host)[1][1]).toBe(answers.withErrors.attempts.text);
    expect(readings(host)).toHaveLength(5);
  });

  it('formats the instant with the shell clock helper, in the form with the date and the time', async () => {
    const { host } = await viewWith(answers.noError);
    expect(readings(host)[0][1]).toBe(formatInstant(answers.noError.countingSince, 'date-time'));
    expect(readings(host)[0][1]).toMatch(/^\w+day, \w+ \d+, \d{4}, \d+:\d{2} (AM|PM) /);
  });

  it('calls only getFeeds of the shell API, which is the only call the stub has', async () => {
    expect(Object.keys(api)).toEqual(['getFeeds']);
    await viewWith(answers.withErrors);
    expect(stubs.getFeeds).toHaveBeenCalledTimes(1);
  });
});

describe('the feeds area', () => {
  it('declares the feature feeds and one entry: the title, last in order, opening the route feeds, with no slot', () => {
    expect(area.feature).toBe('feeds');
    expect(area.slot).toBeUndefined();
    expect(area.entry?.order).toBe(VIEW_ENTRY_ORDER.feedHealth);
    expect(area.entry?.label).toBe('feeds.view.title');
    expect(area.entry?.opens).toEqual({ route: '/feeds' });
  });

  it('is collected by the generators: its route and its entry, the entry last', () => {
    expect(routes.map((route) => route.path)).toEqual(['feeds']);
    expect(areaRoutes.filter((route) => route.feature === 'feeds').map((route) => route.path)).toEqual(['feeds']);
    const mine = viewEntries.filter((entry) => entry.folder === 'feeds');
    expect(mine).toHaveLength(1);
    expect(Math.max(...viewEntries.map((entry) => entry.order))).toBe(mine[0].order);
  });

  it('ENTRY_LAST: "Other views" lists Dashboards and then "Data feed health" last, with the guide on and off, and the link opens #/feeds', async () => {
    TestBed.overrideProvider(VIEW_ENTRIES, { useValue: viewEntries });
    const fixture = TestBed.createComponent(ViewEntriesComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    const names = (): string[] => all(host, 'a').map((link) => words(link));
    expect(names().at(-1)).toBe(strings['feeds.view.title']);
    expect(names().at(-2)).toContain(strings['warehouse.dashboards.entry']);
    expect(all(host, 'a').at(-1)?.getAttribute('href')).toBe('#/feeds');
    stubs.frame.guideOn.set(false);
    await settle(fixture);
    expect(names().at(-1)).toBe(strings['feeds.view.title']);
    expect(names().at(-2)).toContain(strings['warehouse.dashboards.entry']);
  });

  it('ENTRY_ABSENT: with no feeds feature there is no entry, no disabled control and no empty cell', async () => {
    stubs.frame.features.set(['status', 'kpis']);
    TestBed.overrideProvider(VIEW_ENTRIES, { useValue: viewEntries });
    const fixture = TestBed.createComponent(ViewEntriesComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(words(host)).not.toContain(strings['feeds.view.title']);
    expect(all(host, 'a').map(words).some((text) => text.includes(strings['feeds.view.title']))).toBe(false);
    expect(host.querySelector('[disabled], [aria-disabled="true"]')).toBeNull();
    expect(all(host, '.cell').every((cell) => words(cell) !== '')).toBe(true);
  });

  it('ENTRY_ABSENT: the route is matched only while the feeds feature is listed, else the address falls to home', async () => {
    const tree = withHome(areaRoutes);
    const found = tree.find((route) => route.path === 'feeds');
    expect(found?.data?.['feature']).toBe('feeds');
    const matchers = found?.canMatch ?? [];
    expect(matchers).toHaveLength(1);
    const matches = async (): Promise<boolean> => {
      const result = await TestBed.runInInjectionContext(() => (matchers[0] as (route: unknown) => Promise<boolean>)(found));
      return result;
    };
    const stubbed = stubs.frame as unknown as { whenAnswered: () => Promise<void> };
    stubbed.whenAnswered = () => Promise.resolve();
    expect(await matches()).toBe(true);
    stubs.frame.features.set(['status', 'kpis']);
    expect(await matches()).toBe(false);
    expect(tree.at(-1)?.path).toBe('**');
  });
});
