import { Component, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { TaskCheck, TaskCheckRow } from '../../generated/api';
import { StringKey, strings } from '../../generated/strings';
import { taskCheckLoaded } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { GUIDE_STEPS, stripSteps, taskSteps } from '../guide/steps';
import { HOME_SLOT_ORDER, AreaGuideStep, slotsOf } from '../shell/area';
import { formatInstant } from '../shell/clock-time';
import { Frame } from '../shell/frame';
import { HOME_SLOTS, HomeComponent } from '../shell/home.component';
import { ShellApi } from '../shell/shell-api';
import { area } from './area';
import { checkSummary } from './check-summary';
import { kpiTaskCheck } from './kpi-task-check';
import { TaskCheckTableComponent } from './task-check-table.component';
import { TaskCheckComponent } from './task-check.component';
import { TaskWaysComponent } from './task-ways.component';
import { guideShown, taskCheckRoute } from './task-check-route';

// Tier 1 of the task-check area: the four ways and their guide files, the guide-only slot, the guard and route helper, the KPI check
// reader, the task-check view and its table in every state, and the refetch on a state version, under jsdom, which applies no
// component stylesheet; how it looks is the gallery's check in Chromium (web/components/task-check.spec.ts). The API and the frame
// are stubs. The catalog's words are read from the generated strings, never pinned word for word (AD-22), except the golden text of
// the changed mark on an install with no saved copy.

const frame = { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status', 'kpis']), guideOn: signal(true), savedCopy: signal(true) };
const api = { listKpiTaskChecks: vi.fn(), getNextExpiringTaskCheck: vi.fn(), getHumidityTaskCheck: vi.fn() };
const guide = { report: vi.fn() };

beforeEach(() => {
  frame.version.set('1-0');
  frame.features.set(['status', 'kpis']);
  frame.guideOn.set(true);
  frame.savedCopy.set(true);
  for (const call of Object.values(api)) call.mockReset();
  guide.report.mockReset();
  TestBed.configureTestingModule({
    providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: frame }, { provide: ShellApi, useValue: api }, { provide: Guide, useValue: guide }],
  });
});

afterEach(() => {
  vi.restoreAllMocks();
});

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));
const one = (root: ParentNode, selector: string): HTMLElement => {
  const found = root.querySelector<HTMLElement>(selector);
  if (!found) throw new Error(`no ${selector}`);
  return found;
};

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
}

function deferred<T>(): { promise: Promise<T>; resolve: (value: T) => void; reject: (reason: unknown) => void } {
  let resolve!: (value: T) => void;
  let reject!: (reason: unknown) => void;
  const promise = new Promise<T>((done, fail) => {
    resolve = done;
    reject = fail;
  });
  return { promise, resolve, reject };
}

const step = (id: string, feature: string, extra: Record<string, unknown>): AreaGuideStep => ({ id, feature, folder: 'zz', ...extra });
/** A way: a well formed step of the strip (label, next and event are set) that declares a task and a view to open. */
const way = (id: string, feature: string, number: number, task: number, label: StringKey = 'kpis.definition.counted'): AreaGuideStep =>
  step(id, feature, { number, label, next: 'kpis.definition.against', event: `zz-${id}`, opens: `/zz/${id}`, task });

const figure = (text: string): { text: string; value: string } => ({ text, value: text });
const compared = (rows: TaskCheckRow[], task = 901): TaskCheck => ({ task, compared: true, rows });

const matching: TaskCheckRow = { checked: 'North supplier', expected: figure('94.4% (287 of 304)'), now: figure('94.4% (287 of 304)'), mark: 'matches' };
const changed: TaskCheckRow = { checked: 'Expired stock', expected: figure('8 lots'), now: figure('1 lot'), mark: 'changed' };
const differing: TaskCheckRow = { checked: 'South supplier', expected: figure('63.7%'), now: figure('61.0%'), mark: 'differs' };

describe('taskSteps', () => {
  it('keeps the steps that declare a task and whose feature is listed, by step number', () => {
    const steps = [way('c', 'kpis', 7, 1), way('a', 'kpis', 5, 2), way('b', 'humidity', 6, 3), way('d', 'lots', 8, 4)];
    expect(taskSteps(steps, ['status', 'kpis', 'lots']).map((found) => found.id)).toEqual(['a', 'c', 'd']);
  });

  it('leaves out a step with no task, a step that is not well formed, and a step whose feature is not listed', () => {
    const complete = { label: 'kpis.definition.counted', next: 'kpis.definition.against', event: 'zz-done' };
    const steps = [
      step('no-task', 'kpis', { ...complete, number: 1, opens: '/zz/a' }),
      step('no-number', 'kpis', { ...complete, opens: '/zz/b', task: 1 }),
      step('no-opens', 'kpis', { ...complete, number: 2, task: 1 }),
      step('empty-opens', 'kpis', { ...complete, number: 3, opens: '', task: 1 }),
      step('no-label', 'kpis', { ...complete, label: undefined, number: 4, opens: '/zz/c', task: 1 }),
      step('unknown-label', 'kpis', { ...complete, label: 'kpis.no.such-key', number: 5, opens: '/zz/d', task: 1 }),
      step('text-task', 'kpis', { ...complete, number: 6, opens: '/zz/e', task: '1' }),
      step('no-next', 'kpis', { ...complete, next: undefined, number: 2, opens: '/zz/f', task: 1 }),
      step('no-event', 'kpis', { ...complete, event: undefined, number: 3, opens: '/zz/g', task: 1 }),
      way('absent', 'humidity', 7, 3),
      way('good', 'kpis', 8, 1),
    ];
    expect(taskSteps(steps, ['kpis']).map((found) => found.id)).toEqual(['good']);
  });

  it('leaves out a step the strip drops, so that a way is always a strip step', () => {
    const dropped = step('dropped', 'kpis', { number: 5, label: 'kpis.definition.counted', opens: '/zz/dropped', task: 1 });
    expect(taskSteps([dropped], ['kpis'])).toEqual([]);
    const steps = [dropped, way('b', 'kpis', 6, 2), way('a', 'kpis', 5, 1)];
    const strip = stripSteps(steps, ['kpis']).map((found) => found.id);
    expect(taskSteps(steps, ['kpis']).map((found) => found.id)).toEqual(['a', 'b']);
    expect(taskSteps(steps, ['kpis']).every((found) => strip.includes(found.id))).toBe(true);
  });

  it('gives nothing for no steps and for no listed feature, and does not reorder the given list', () => {
    const steps = [way('b', 'kpis', 2, 1), way('a', 'kpis', 1, 2)];
    expect(taskSteps([], ['kpis'])).toEqual([]);
    expect(taskSteps(steps, [])).toEqual([]);
    taskSteps(steps, ['kpis']);
    expect(steps.map((found) => found.id)).toEqual(['b', 'a']);
  });
});

describe('the task-check area', () => {
  it('is the always listed status feature, in the task-way place of the home view, and the only guide-only slot of the two new areas', () => {
    expect(area.feature).toBe('status');
    expect(area.slot?.order).toBe(HOME_SLOT_ORDER.taskWays);
    expect(area.slot?.guideOnly).toBe(true);
  });

  it('reads the generated guide steps when nothing else is provided', async () => {
    const generated = await import('../../generated/areas');
    expect(TestBed.inject(GUIDE_STEPS)).toBe(generated.guideSteps);
  });
});

describe('guideShown and taskCheckRoute', () => {
  const matchesNow = (): unknown => TestBed.runInInjectionContext(() => guideShown({} as never, [] as never, {} as never));

  it('matches while the guide is on and not while it is hidden', () => {
    expect(matchesNow()).toBe(true);
    frame.guideOn.set(false);
    expect(matchesNow()).toBe(false);
  });

  it('appends the guard to the route\'s own guards and keeps the rest of the route', () => {
    const own = () => true;
    const route = taskCheckRoute({ path: 'zz', canMatch: [own], data: { kept: 1 } });
    expect(route.canMatch).toEqual([own, guideShown]);
    expect(route).toMatchObject({ path: 'zz', data: { kept: 1 } });
    expect(taskCheckRoute({ path: 'zz' }).canMatch).toEqual([guideShown]);
  });

  it('marks the route as one that exists only for the guide, whatever data it has, so that the guide closes it when it turns off', () => {
    expect(taskCheckRoute({ path: 'zz' }).data).toEqual({ guideOnly: true });
    expect(taskCheckRoute({ path: 'zz', data: { kept: 1 } }).data).toEqual({ kept: 1, guideOnly: true });
  });
});

describe('kpiTaskCheck', () => {
  const checks: TaskCheck[] = [compared([matching], 1), compared([differing], 4)];

  it('takes the check of the task from the API\'s list', async () => {
    api.listKpiTaskChecks.mockResolvedValue({ data: checks });
    expect(await kpiTaskCheck(api as unknown as ShellApi, 4)).toBe(checks[1]);
    expect(await kpiTaskCheck(api as unknown as ShellApi, 1)).toBe(checks[0]);
    expect(api.listKpiTaskChecks).toHaveBeenCalledTimes(2);
  });

  it('rejects when the list holds no check for the task', async () => {
    api.listKpiTaskChecks.mockResolvedValue({ data: checks });
    await expect(kpiTaskCheck(api as unknown as ShellApi, 2)).rejects.toThrow();
    api.listKpiTaskChecks.mockResolvedValue({ data: [] });
    await expect(kpiTaskCheck(api as unknown as ShellApi, 1)).rejects.toThrow();
  });
});

describe('ocu-task-ways', () => {
  const steps = [way('b', 'kpis', 6, 4, 'kpis.definition.against'), way('a', 'kpis', 5, 1), way('far', 'humidity', 7, 3, 'kpis.definition.left-out')];

  async function ways(list: AreaGuideStep[]): Promise<{ fixture: ComponentFixture<TaskWaysComponent>; host: HTMLElement }> {
    TestBed.overrideProvider(GUIDE_STEPS, { useValue: list });
    const fixture = TestBed.createComponent(TaskWaysComponent);
    await settle(fixture);
    return { fixture, host: fixture.nativeElement as HTMLElement };
  }

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [{ provide: GUIDE_STEPS, useValue: steps }] });
  });

  it('shows the heading and one link for each listed way, in step order, each to the route its guide file opens', async () => {
    const { host } = await ways(steps);
    expect(words(one(host, 'h2'))).toBe(strings['checks.ways.heading']);
    const nav = one(host, 'nav');
    expect(nav.getAttribute('aria-labelledby')).toBe(one(host, 'h2').id);
    const links = all(nav, 'a');
    expect(links.map(words)).toEqual([strings['kpis.definition.counted'], strings['kpis.definition.against']]);
    expect(links.map((link) => link.getAttribute('href'))).toEqual(['#/zz/a', '#/zz/b']);
    expect(links.every((link) => link.querySelector('ocu-icon') !== null)).toBe(true);
  });

  it('renders nothing, not even the heading, while none of the ways has its feature listed', async () => {
    frame.features.set(['status']);
    const { host } = await ways(steps);
    expect(host.children).toHaveLength(0);
    expect(words(host)).toBe('');
  });

  it('renders nothing for a step the strip drops: no heading and no link', async () => {
    const { host } = await ways([step('dropped', 'kpis', { number: 5, label: 'kpis.definition.counted', opens: '/zz/dropped', task: 1 })]);
    expect(host.children).toHaveLength(0);
    expect(words(host)).toBe('');
  });

  it('renders nothing for no guide file with a task', async () => {
    const { host } = await ways([step('plain', 'kpis', { number: 1 })]);
    expect(host.children).toHaveLength(0);
  });

  it('adds a way when its feature becomes listed, and drops it when it goes', async () => {
    const { fixture, host } = await ways(steps);
    expect(all(host, 'a')).toHaveLength(2);
    frame.features.set(['status', 'kpis', 'humidity']);
    await settle(fixture);
    expect(all(host, 'a')).toHaveLength(3);
    frame.features.set(['status']);
    await settle(fixture);
    expect(all(host, 'a')).toHaveLength(0);
  });

  it('is in the home view only while the guide is on, and leaves no element when it is hidden', async () => {
    TestBed.overrideProvider(HOME_SLOTS, { useValue: slotsOf('task-check', area) });
    const fixture = TestBed.createComponent(HomeComponent);
    await settle(fixture);
    const home = fixture.nativeElement as HTMLElement;
    expect(home.querySelector('ocu-task-ways')).not.toBeNull();
    expect(all(home, 'a')).toHaveLength(2);
    frame.guideOn.set(false);
    await settle(fixture);
    expect(home.querySelector('ocu-task-ways')).toBeNull();
    expect(words(home)).not.toContain(strings['checks.ways.heading']);
  });
});

describe('ocu-task-check-table', () => {
  async function table(check: TaskCheck): Promise<{ fixture: ComponentFixture<TaskCheckTableComponent>; host: HTMLElement }> {
    const fixture = TestBed.createComponent(TaskCheckTableComponent);
    fixture.componentRef.setInput('check', check);
    fixture.componentRef.setInput('heading', 'shell.header.starts-fresh' satisfies StringKey);
    await settle(fixture);
    return { fixture, host: fixture.nativeElement as HTMLElement };
  }

  const rowCells = (host: HTMLElement, at: number): string[] => all(all(host, '.check')[at], '[role="cell"]:not(.mark)').map(words);

  it('shows the head row with the heading, "README" and "Now", then each check with what it checks and the API\'s two figure texts', async () => {
    const { host } = await table(compared([matching, differing]));
    expect(all(host, '.head [role="columnheader"]').map(words)).toEqual([strings['shell.header.starts-fresh'], strings['checks.table.readme'], strings['checks.table.now']]);
    expect(all(host, '.check')).toHaveLength(2);
    expect(rowCells(host, 0)).toEqual(['North supplier', '94.4% (287 of 304)', '94.4% (287 of 304)']);
    expect(rowCells(host, 1)).toEqual(['South supplier', '63.7%', '61.0%']);
    expect(host.querySelector('.other')).toBeNull();
  });

  it('heads the third column with the figure heading when the caller gives one, and keeps "Now" when it does not', async () => {
    const { fixture, host } = await table(compared([matching]));
    expect(all(host, '.head [role="columnheader"]').map(words)[2]).toBe(strings['checks.table.now']);
    fixture.componentRef.setInput('figureHeading', 'humidity.tile.recorded-at' satisfies StringKey);
    await settle(fixture);
    expect(all(host, '.head [role="columnheader"]').map(words)).toEqual([strings['shell.header.starts-fresh'], strings['checks.table.readme'], strings['humidity.tile.recorded-at']]);
  });

  it('gives each mark its words, tone and icon, and its sentence, all from the catalog', async () => {
    const { host } = await table(compared([matching, changed, differing]));
    const marks = all(host, '.check').map((row) => ({ pill: one(row, 'ocu-status-pill'), line: words(one(row, '.sentence')) }));
    expect(marks.map((mark) => words(mark.pill))).toEqual([strings['checks.mark.matches'], strings['checks.mark.changed'], strings['checks.mark.differs']]);
    expect(marks.map((mark) => mark.line)).toEqual([strings['checks.mark.matches-line'], strings['checks.mark.changed-line'], strings['checks.mark.differs-line']]);
    expect(marks.map((mark) => mark.pill.getAttribute('data-tone'))).toEqual(['success', 'neutral', 'warning']);
    expect(marks.map((mark) => mark.pill.querySelector('ocu-icon') !== null)).toEqual([true, false, true]);
  });

  it('words the changed mark for an install with no saved copy as "since the install", and keeps its sentence', async () => {
    frame.savedCopy.set(false);
    const { host } = await table(compared([matching, changed, differing]));
    const marks = all(host, '.check').map((row) => ({ pill: one(row, 'ocu-status-pill'), line: words(one(row, '.sentence')) }));
    expect(marks.map((mark) => words(mark.pill))).toEqual([strings['checks.mark.matches'], strings['checks.mark.changed-no-reset'], strings['checks.mark.differs']]);
    expect(words(marks[1].pill)).toBe('Changed since the install');
    expect(marks[1].pill.textContent).not.toContain('reset');
    expect(marks.map((mark) => mark.line)).toEqual([strings['checks.mark.matches-line'], strings['checks.mark.changed-line'], strings['checks.mark.differs-line']]);
  });

  it('words the changed mark as today when the instance has a saved copy', async () => {
    frame.savedCopy.set(true);
    const { host } = await table(compared([changed]));
    expect(words(one(host, 'ocu-status-pill'))).toBe(strings['checks.mark.changed']);
    expect(words(one(host, '.sentence'))).toBe(strings['checks.mark.changed-line']);
  });

  it('shows the API\'s own text for a value that is no instant', async () => {
    const { host } = await table(compared([{ checked: 'A warning', expected: 'not an instant', now: 'also text', mark: 'matches' }]));
    expect(formatInstant('not an instant', 'date-time')).toBeNull();
    expect(rowCells(host, 0)).toEqual(['A warning', 'not an instant', 'also text']);
  });

  it('shows an instant through the shell\'s formatter, in either column', async () => {
    const at = '2026-12-11T15:00:00Z';
    const later = '2027-01-02T09:30:00Z';
    const { host } = await table(compared([{ checked: 'A warning', expected: at, now: later, mark: 'matches' }]));
    expect(formatInstant(at, 'date-time')).not.toBeNull();
    expect(rowCells(host, 0)).toEqual(['A warning', formatInstant(at, 'date-time'), formatInstant(later, 'date-time')]);
  });

  it('shows one muted line, no pill and no sentence, and an empty README cell, when nothing is compared', async () => {
    const { host } = await table({ task: 1, compared: false, notCompared: 'Nothing is compared on this data.', rows: [{ checked: 'North supplier', now: figure('94.4%') }, { checked: 'South supplier', expected: figure('1%'), now: figure('2%'), mark: 'differs' }] });
    expect(words(one(host, '.other'))).toBe('Nothing is compared on this data.');
    expect(all(host, 'ocu-status-pill')).toHaveLength(0);
    expect(all(host, '.sentence')).toHaveLength(0);
    expect(rowCells(host, 0)).toEqual(['North supplier', '', '94.4%']);
    expect(rowCells(host, 1)).toEqual(['South supplier', '', '2%']);
    expect(all(host, '.head [role="columnheader"]')).toHaveLength(3);
  });

  it('shows one muted no-data sentence, and no row, for a compared check with no rows', async () => {
    const { host } = await table(compared([]));
    expect(all(host, '.other')).toHaveLength(1);
    expect(words(one(host, '.no-data'))).toBe(strings['checks.task.no-data']);
    expect(all(host, '.check')).toHaveLength(0);
    expect(all(host, 'ocu-status-pill')).toHaveLength(0);
  });

  it('shows no no-data sentence when the host gives its own, when rows are listed, or when nothing is compared', async () => {
    const fixture = TestBed.createComponent(TaskCheckTableComponent);
    fixture.componentRef.setInput('check', compared([]));
    fixture.componentRef.setInput('heading', 'shell.header.starts-fresh' satisfies StringKey);
    fixture.componentRef.setInput('ownNoData', true);
    await settle(fixture);
    expect(all(fixture.nativeElement as HTMLElement, '.other')).toHaveLength(0);
    expect(all((await table(compared([matching]))).host, '.no-data')).toHaveLength(0);
    expect(all((await table({ task: 1, compared: false, rows: [] })).host, '.no-data')).toHaveLength(0);
  });

  it('shows no pill for a compared row that the API gave no mark', async () => {
    const { host } = await table(compared([{ checked: 'Bare', expected: figure('1'), now: figure('1') }]));
    expect(all(host, 'ocu-status-pill')).toHaveLength(0);
  });
});

describe('checkSummary', () => {
  it('says compared with matches when no row is marked differs, and counts a changed row as a match', () => {
    expect(checkSummary(compared([matching, matching]))).toEqual({ compared: true, matches: true });
    expect(checkSummary(compared([matching, changed]))).toEqual({ compared: true, matches: true });
  });

  it('says no data, neither a match nor a mismatch, for a compared check with no rows', () => {
    expect(checkSummary(compared([]))).toEqual({ compared: true, matches: false, noData: true });
    expect(checkSummary({ task: 1, compared: false, rows: [] })).toEqual({ compared: false, matches: false });
  });

  it('says noData for no other check', () => {
    expect('noData' in checkSummary(compared([matching]))).toBe(false);
    expect('noData' in checkSummary(compared([differing]))).toBe(false);
    expect('noData' in checkSummary({ task: 1, compared: false, rows: [] })).toBe(false);
  });

  it('says no match when one row is marked differs', () => {
    expect(checkSummary(compared([matching, differing]))).toEqual({ compared: true, matches: false });
  });

  it('says no match when nothing is compared, whatever the rows are marked', () => {
    expect(checkSummary({ task: 1, compared: false, rows: [{ checked: 'A', now: figure('1') }] })).toEqual({ compared: false, matches: false });
    expect(checkSummary({ task: 1, compared: false, rows: [] })).toEqual({ compared: false, matches: false });
  });
});

describe('ocu-task-check', () => {
  async function view(load: () => Promise<TaskCheck>): Promise<{ fixture: ComponentFixture<TaskCheckComponent>; host: HTMLElement }> {
    const fixture = TestBed.createComponent(TaskCheckComponent);
    fixture.componentRef.setInput('title', 'kpis.definition.counted' satisfies StringKey);
    fixture.componentRef.setInput('asks', 'kpis.grid.heading' satisfies StringKey);
    fixture.componentRef.setInput('heading', 'shell.header.starts-fresh' satisfies StringKey);
    fixture.componentRef.setInput('load', load);
    await settle(fixture);
    return { fixture, host: fixture.nativeElement as HTMLElement };
  }

  it('shows the back link, the title and the line, then one progress line in the table\'s place until the answer', async () => {
    const pending = deferred<TaskCheck>();
    const { fixture, host } = await view(() => pending.promise);
    expect(words(one(host, 'ocu-back-link'))).toBe(strings['shell.view.home']);
    expect(words(one(host, 'h1'))).toBe(strings['kpis.definition.counted']);
    expect(words(one(host, 'p'))).toBe(strings['kpis.grid.heading']);
    expect(all(host, 'ocu-progress-line')).toHaveLength(1);
    expect(words(one(host, 'ocu-progress-line'))).toBe(strings['checks.view.loading']);
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
    pending.resolve(compared([matching]));
    await settle(fixture);
    expect(all(host, 'ocu-progress-line')).toHaveLength(0);
    expect(all(host, 'ocu-task-check-table')).toHaveLength(1);
    expect(all(host, '.check')).toHaveLength(1);
  });

  it('heads the third column "Now" when no figure heading is given, and with the caller\'s key when one is', async () => {
    const { fixture, host } = await view(() => Promise.resolve(compared([matching])));
    expect(all(host, '.head [role="columnheader"]').map(words)[2]).toBe(strings['checks.table.now']);
    fixture.componentRef.setInput('figureHeading', 'humidity.tile.recorded-at' satisfies StringKey);
    await settle(fixture);
    expect(all(host, '.head [role="columnheader"]').map(words)[2]).toBe(strings['humidity.tile.recorded-at']);
  });

  it('reports the event of its task with the check\'s summary when an answer loads, once for each answer, and nothing before it', async () => {
    const pending = deferred<TaskCheck>();
    const load = vi.fn().mockReturnValueOnce(pending.promise).mockResolvedValue(compared([differing], 4));
    const { fixture } = await view(load);
    expect(guide.report).not.toHaveBeenCalled();
    const first = compared([matching, changed], 902);
    pending.resolve(first);
    await settle(fixture);
    expect(guide.report).toHaveBeenCalledTimes(1);
    expect(guide.report).toHaveBeenLastCalledWith(taskCheckLoaded(902), checkSummary(first));
    expect(guide.report.mock.calls[0][0]).toBe('task-check-loaded-902');
    expect(guide.report.mock.calls[0][1]).toEqual({ compared: true, matches: true });
    frame.version.set('1-1');
    await settle(fixture);
    expect(guide.report).toHaveBeenCalledTimes(2);
    expect(guide.report).toHaveBeenLastCalledWith('task-check-loaded-4', { compared: true, matches: false });
  });

  it('reports nothing for a load that fails, and the next answer after "Try again"', async () => {
    const load = vi.fn().mockRejectedValueOnce(new Error('down')).mockResolvedValue(compared([matching], 901));
    const { fixture, host } = await view(load);
    expect(guide.report).not.toHaveBeenCalled();
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(guide.report).toHaveBeenCalledTimes(1);
    expect(guide.report).toHaveBeenLastCalledWith('task-check-loaded-901', { compared: true, matches: true });
    load.mockRejectedValue(new Error('down again'));
    frame.version.set('1-1');
    await settle(fixture);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(guide.report).toHaveBeenCalledTimes(1);
  });

  it('shows the failure notice, with no raw error, in the table\'s place; "Try again" loads once and shows the table', async () => {
    const load = vi.fn().mockRejectedValueOnce(new Error('secret failure detail')).mockResolvedValue(compared([matching]));
    const { fixture, host } = await view(load);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(words(host)).not.toContain('secret failure detail');
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
    expect(load).toHaveBeenCalledTimes(1);
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(load).toHaveBeenCalledTimes(2);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(0);
    expect(all(host, '.check')).toHaveLength(1);
  });

  it('shows the failure notice when the reader finds no KPI check for the task, and calls nothing but its own reader on "Try again"', async () => {
    api.listKpiTaskChecks.mockResolvedValue({ data: [] });
    const { fixture, host } = await view(() => kpiTaskCheck(api as unknown as ShellApi, 901));
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(api.listKpiTaskChecks).toHaveBeenCalledTimes(2);
    expect(api.getNextExpiringTaskCheck).not.toHaveBeenCalled();
    expect(api.getHumidityTaskCheck).not.toHaveBeenCalled();
  });

  it('loads when the state version moves, and only then; the rows keep their elements and show the new answer in place', async () => {
    const load = vi.fn().mockResolvedValueOnce(compared([differing, matching])).mockResolvedValue(compared([{ ...differing, mark: 'changed', now: figure('60.0%') }, matching]));
    const { fixture, host } = await view(load);
    expect(load).toHaveBeenCalledTimes(1);
    const before = all(host, '.check');
    expect(before.map((row) => words(one(row, 'ocu-status-pill')))).toEqual([strings['checks.mark.differs'], strings['checks.mark.matches']]);
    frame.features.set(['status', 'kpis', 'other']);
    await settle(fixture);
    expect(load).toHaveBeenCalledTimes(1);
    frame.version.set('1-1');
    await settle(fixture);
    expect(load).toHaveBeenCalledTimes(2);
    const after = all(host, '.check');
    expect(after[0]).toBe(before[0]);
    expect(after[1]).toBe(before[1]);
    expect(after.map((row) => words(one(row, 'ocu-status-pill')))).toEqual([strings['checks.mark.changed'], strings['checks.mark.matches']]);
    expect(words(all(after[0], '.answer')[1])).toBe('60.0%');
    expect(all(host, 'ocu-progress-line')).toHaveLength(0);
  });

  it('drops the answer of a load that a later load has overtaken', async () => {
    const first = deferred<TaskCheck>();
    const second = deferred<TaskCheck>();
    const load = vi.fn().mockReturnValueOnce(first.promise).mockReturnValueOnce(second.promise);
    const { fixture, host } = await view(load);
    frame.version.set('1-1');
    await settle(fixture);
    expect(load).toHaveBeenCalledTimes(2);
    second.resolve(compared([matching]));
    await settle(fixture);
    first.resolve(compared([differing, differing]));
    await settle(fixture);
    expect(all(host, '.check')).toHaveLength(1);
    expect(words(one(host, '.check'))).toContain('North supplier');
  });

  it('shows the failure notice when a load after the first fails', async () => {
    const load = vi.fn().mockResolvedValueOnce(compared([matching])).mockRejectedValue(new Error('down'));
    const { fixture, host } = await view(load);
    frame.version.set('1-1');
    await settle(fixture);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
  });
});

@Component({
  selector: 'ocu-spec-task-host',
  imports: [TaskCheckComponent],
  template: `<ocu-task-check [title]="title" [asks]="asks" [heading]="heading" [load]="load"><p ocu-task-above class="above">A</p><p class="after">B</p></ocu-task-check>`,
})
class HostComponent {
  readonly title: StringKey = 'kpis.definition.counted';
  readonly asks: StringKey = 'kpis.grid.heading';
  readonly heading: StringKey = 'shell.header.starts-fresh';
  readonly load = (): Promise<TaskCheck> => Promise.resolve(compared([matching]));
}

describe('ocu-task-check projections', () => {
  it('stands the `ocu-task-above` content between the line and the table, and any other content after the table', async () => {
    const fixture = TestBed.createComponent(HostComponent);
    await settle(fixture);
    const order = all(fixture.nativeElement as HTMLElement, 'h1, .above, ocu-task-check-table, .after').map((node) => node.tagName.toLowerCase() + (node.classList.contains('above') ? '.above' : node.classList.contains('after') ? '.after' : ''));
    expect(order).toEqual(['h1', 'p.above', 'ocu-task-check-table', 'p.after']);
  });
});

@Component({
  selector: 'ocu-spec-task-under-host',
  imports: [TaskCheckComponent],
  template: `
    <ocu-task-check [title]="title" [asks]="asks" [heading]="heading" [load]="load" [under]="slot" />
    <ng-template #slot let-row let-index="index"><i class="under-row">{{ index }}:{{ row.checked }}</i></ng-template>
  `,
})
class UnderHostComponent {
  readonly title: StringKey = 'kpis.definition.counted';
  readonly asks: StringKey = 'kpis.grid.heading';
  readonly heading: StringKey = 'shell.header.starts-fresh';
  readonly load = (): Promise<TaskCheck> => Promise.resolve(compared([matching, differing]));
}

@Component({
  selector: 'ocu-spec-task-under-other-host',
  imports: [TaskCheckComponent],
  template: `
    <ocu-task-check [title]="title" [asks]="asks" [heading]="heading" [load]="load" [under]="slot" />
    <ng-template #slot let-row let-index="index"><i class="under-row">{{ index }}:{{ row.checked }}</i></ng-template>
  `,
})
class UnderOtherDataHostComponent {
  readonly title: StringKey = 'kpis.definition.counted';
  readonly asks: StringKey = 'kpis.grid.heading';
  readonly heading: StringKey = 'shell.header.starts-fresh';
  readonly load = (): Promise<TaskCheck> => Promise.resolve({ task: 1, compared: false, notCompared: 'Nothing is compared.', rows: [{ checked: 'A', now: figure('1') }] });
}

describe('the `under` slot of a task check', () => {
  it('stands the caller\'s template in each row after the mark, with the row and its index', async () => {
    const fixture = TestBed.createComponent(UnderHostComponent);
    await settle(fixture);
    const rows = all(fixture.nativeElement as HTMLElement, '.check');
    expect(rows.map((found) => words(one(found, '.under .under-row')))).toEqual(['0:North supplier', '1:South supplier']);
    for (const found of rows) {
      const children = Array.from(found.children);
      expect(children.at(-1)?.classList.contains('under')).toBe(true);
      expect(children.at(-2)?.classList.contains('mark')).toBe(true);
    }
  });

  it('stands it where the mark would stand when nothing is compared: after the two answers', async () => {
    const fixture = TestBed.createComponent(UnderOtherDataHostComponent);
    await settle(fixture);
    const found = one(fixture.nativeElement as HTMLElement, '.check');
    expect(found.querySelector('.mark')).toBeNull();
    const children = Array.from(found.children);
    expect(children.at(-1)?.classList.contains('under')).toBe(true);
    expect(children.at(-2)?.classList.contains('answer')).toBe(true);
    expect(words(one(found, '.under .under-row'))).toBe('0:A');
  });

  it('adds nothing when no template is given', async () => {
    const fixture = TestBed.createComponent(TaskCheckTableComponent);
    fixture.componentRef.setInput('check', { task: 1, compared: false, notCompared: 'Nothing is compared.', rows: [{ checked: 'A', now: figure('1') }] });
    fixture.componentRef.setInput('heading', 'shell.header.starts-fresh' satisfies StringKey);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(all(host, '.under')).toHaveLength(0);
    expect(all(host, '.check [role="cell"]')).toHaveLength(3);
  });
});
