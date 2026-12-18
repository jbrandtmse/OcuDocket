import { Provider, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { Decision, DecisionList, FeedHealth, Humidity, Kpi, Strip, TaskCheck } from '../../generated/api';
import { areaRoutes } from '../../generated/areas';
import { decisionAnswers, decisionLists, exampleOf, readContract, stripAnswers } from '../../../tools/contract-examples.mjs';
import { DecisionListComponent } from '../decisions/decision-list.component';
import { HealthViewComponent } from '../feeds/health-view.component';
import { HumidityTileComponent } from '../humidity/humidity-tile.component';
import { HUMIDITY_KPI_ID } from '../humidity/provide-humidity-tile';
import { KpiGridComponent } from '../kpi/kpi-grid.component';
import { NextExpiringCheckComponent } from '../lots/next-expiring-check.component';
import { TodoStripComponent } from '../strip/todo-strip.component';
import { TaskCheckComponent } from '../task-check/task-check.component';
import { Guide } from '../guide/guide-state';
import { withHome } from './app.routes';
import { Frame } from './frame';
import { HOME_SLOTS } from './home.component';
import { NEXT_STEP_UID } from './next-step';
import { Session } from './session';
import { ShellApi } from './shell-api';

// DW-477: eight views have their live region in a template, and `web/tools/status-hosts.test.mjs` reads template text, which cannot see
// whether the region stays. Each case here loads the view with a first answer that has not come, takes its `[role=status]` nodes, then
// lets the load fail, the "Try again" load, the state version move and fail a refetch, and the next "Try again" answer. The nodes it
// took at the first render are still in the page, the same objects, at every step, and no status stands in another. A host moved
// inside an `@if` that a state decides would be built again at the step and fail `toBe`. The todo strip's region is the first child of its
// rows from the first render (DW-476), so its cases hold it through the answer and a failed refetch as well.

const regionsOf = (root: ParentNode): Element[] => Array.from(root.querySelectorAll('[role="status"]'));
const progressOf = (root: ParentNode): number => root.querySelectorAll('ocu-progress-line').length;
const failureOf = (root: ParentNode): number => root.querySelectorAll('ocu-failure-notice').length;

/** Lets the promises that have settled run, and draws. It does not wait for the app to be stable: the list and the strip hold the app unstable while their first load is held. */
async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  fixture.detectChanges();
  await new Promise((done) => setTimeout(done, 0));
  fixture.detectChanges();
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

/** The same status nodes that stood at the first render, each still in the page, none inside another, and every notice and progress line in one of them. */
function expectKept(root: HTMLElement, first: Element[]): void {
  const now = regionsOf(root);
  for (const node of first) {
    expect(node.isConnected).toBe(true);
    expect(now).toContain(node);
  }
  for (const region of now) expect(region.querySelector('[role="status"]')).toBeNull();
  for (const shown of Array.from(root.querySelectorAll('ocu-failure-notice, ocu-progress-line'))) expect(first).toContain(shown.closest('[role="status"]'));
}

type Mode = 'ok' | 'fail';

/**
 * Serves a call by a mode that a case sets: the first call waits for the case to settle it; later calls answer or fail at once.
 * The first call is held so that the first render is the loading state.
 */
function served<T>(answer: () => T): { call: () => Promise<T>; first: ReturnType<typeof deferred<T>>; mode: { value: Mode }; calls: () => number } {
  const first = deferred<T>();
  const mode: { value: Mode } = { value: 'ok' };
  let count = 0;
  const call = (): Promise<T> => {
    count += 1;
    if (count === 1) return first.promise;
    return mode.value === 'ok' ? Promise.resolve(answer()) : Promise.reject(new Error('no answer'));
  };
  return { call, first, mode, calls: () => count };
}

const tryAgain = (root: HTMLElement): void => (root.querySelector('ocu-failure-notice button') as HTMLButtonElement).click();

interface Walk {
  fixture: ComponentFixture<unknown>;
  root: HTMLElement;
  version: ReturnType<typeof signal<string | null>>;
  first: { reject: (reason: unknown) => void };
  mode: { value: Mode };
}

/** Loading, failed, "Try again" to ready, a version that moves and fails a refetch, and "Try again" to ready: the regions are the same at every step. */
async function walk(w: Walk): Promise<void> {
  const { fixture, root } = w;
  await settle(fixture);
  expect(progressOf(root)).toBe(1);
  expect(failureOf(root)).toBe(0);
  const first = regionsOf(root);
  expect(first.length).toBeGreaterThan(0);
  w.first.reject(new Error('no answer'));
  await settle(fixture);
  expect(failureOf(root)).toBe(1);
  expect(progressOf(root)).toBe(0);
  expectKept(root, first);
  w.mode.value = 'ok';
  tryAgain(root);
  await settle(fixture);
  expect(failureOf(root)).toBe(0);
  expect(progressOf(root)).toBe(0);
  expectKept(root, first);
  w.mode.value = 'fail';
  w.version.set('2-0');
  await settle(fixture);
  expect(failureOf(root)).toBe(1);
  expectKept(root, first);
  w.mode.value = 'ok';
  tryAgain(root);
  await settle(fixture);
  expect(failureOf(root)).toBe(0);
  expectKept(root, first);
}

const stubFrame = (extra: Record<string, unknown> = {}) => ({
  version: signal<string | null>('1-0'),
  features: signal<readonly string[]>(['status', 'kpis', 'decisions', 'feeds', 'humidity']),
  guideOn: signal(true),
  demo: signal(false),
  changesStopped: signal(false),
  savedCopy: signal(true),
  ...extra,
});

function configure(frame: object, api: object, extra: Provider[] = []): void {
  TestBed.configureTestingModule({
    providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: frame }, { provide: ShellApi, useValue: api }, ...extra],
  });
}

afterEach(() => {
  vi.restoreAllMocks();
  history.replaceState(null, '');
});

describe('the decision list keeps its status node', () => {
  it('through loading, a failed load, "Try again", a refetch that fails and the next answer', async () => {
    const list = structuredClone(decisionLists(readContract('decisions')).mustShip) as { data: DecisionList };
    const load = served(() => structuredClone(list));
    const frame = stubFrame();
    configure(frame, { listDecisions: load.call });
    const fixture = TestBed.createComponent(DecisionListComponent);
    await walk({ fixture, root: fixture.nativeElement as HTMLElement, version: frame.version, first: load.first, mode: load.mode });
    expect(load.calls()).toBe(4);
  });
});

describe('the opened decision keeps its status node', () => {
  it('through loading, a failed load, "Try again", a refetch that fails and the next answer', async () => {
    const answer = structuredClone(decisionAnswers(readContract('decisions')).open) as { data: Decision };
    const load = served(() => structuredClone(answer));
    const frame = stubFrame({ asOfText: signal('Friday, December 11, 2026'), notAvailable: vi.fn(), whenAnswered: () => Promise.resolve(), pause: vi.fn(() => vi.fn()), pressStarted: vi.fn(), refresh: vi.fn(() => Promise.resolve()) });
    TestBed.configureTestingModule({
      providers: [
        provideRouter(withHome(areaRoutes), withHashLocation()),
        { provide: Frame, useValue: frame },
        { provide: ShellApi, useValue: { getDecision: load.call, approveDecision: vi.fn(), getDecisionRows: vi.fn(), listDecisions: vi.fn() } },
        { provide: Guide, useValue: { report: vi.fn() } },
        { provide: HOME_SLOTS, useValue: [] },
      ],
    });
    const harness = await RouterTestingHarness.create();
    await TestBed.inject(Router).navigateByUrl(`/decisions/${answer.data.uid}`);
    harness.fixture.detectChanges();
    await walk({ fixture: harness.fixture, root: harness.fixture.nativeElement as HTMLElement, version: frame.version, first: load.first, mode: load.mode });
    expect(load.calls()).toBe(4);
  });
});

describe('the KPI grid keeps its status node', () => {
  it('through loading, a failed load, "Try again", a refetch that fails and the next answer', async () => {
    const kpi: Kpi = { id: 'KpiLate', name: 'Late sales orders', figure: { text: '1,234', value: '1234' }, units: 'orders', definition: { counted: 'Counted.', against: 'Against.', leftOut: 'Left out.' } };
    const load = served(() => ({ data: [kpi] }));
    const frame = stubFrame();
    configure(frame, { listKpis: load.call });
    const fixture = TestBed.createComponent(KpiGridComponent);
    await walk({ fixture, root: fixture.nativeElement as HTMLElement, version: frame.version, first: load.first, mode: load.mode });
    expect((fixture.nativeElement as HTMLElement).querySelectorAll('ocu-kpi-tile')).toHaveLength(1);
  });
});

describe('the humidity tile keeps its status node', () => {
  it('through loading, a failed load, "Try again", a refetch that fails and the next answer', async () => {
    const reading = { humidity: { text: '87%', value: '87' }, at: '2026-12-11T04:00:00Z', dataTime: '2026-12-11T04:30:00Z', source: 'weather-source' } as const;
    const data: Humidity = { live: reading, peak: reading, recorded: null, stale: false, warnings: [] };
    const load = served(() => ({ data }));
    const frame = stubFrame();
    configure(frame, { getHumidity: load.call });
    const fixture = TestBed.createComponent(HumidityTileComponent);
    fixture.componentRef.setInput('kpi', { id: HUMIDITY_KPI_ID, name: 'Humidity', figure: { text: '87%', value: '87' }, units: 'relative humidity', definition: { counted: 'Counted.', against: 'Against.', leftOut: 'Left out.' } } satisfies Kpi);
    await walk({ fixture, root: fixture.nativeElement as HTMLElement, version: frame.version, first: load.first, mode: load.mode });
    expect((fixture.nativeElement as HTMLElement).querySelector('ocu-humidity-reading')).not.toBeNull();
  });
});

describe('the health view keeps its status node', () => {
  it('through loading, a failed load, "Try again", a refetch that fails and the next answer', async () => {
    const data = exampleOf<{ data: FeedHealth }>(readContract('feeds'), 'getFeeds', 'with-errors');
    const load = served(() => structuredClone(data));
    const frame = stubFrame();
    configure(frame, { getFeeds: load.call });
    const fixture = TestBed.createComponent(HealthViewComponent);
    await walk({ fixture, root: fixture.nativeElement as HTMLElement, version: frame.version, first: load.first, mode: load.mode });
    expect((fixture.nativeElement as HTMLElement).querySelector('.box')).not.toBeNull();
  });
});

describe('the task check keeps its status node', () => {
  it('through loading, a failed load, "Try again", a refetch that fails and the next answer', async () => {
    const check: TaskCheck = { task: 901, compared: true, rows: [{ checked: 'North supplier', expected: { text: '94.4%', value: '0.944' }, now: { text: '94.4%', value: '0.944' }, mark: 'matches' }] };
    const load = served(() => structuredClone(check));
    const frame = stubFrame();
    configure(frame, {}, [{ provide: Guide, useValue: { report: vi.fn() } }]);
    const fixture = TestBed.createComponent(TaskCheckComponent);
    fixture.componentRef.setInput('title', 'kpis.definition.counted');
    fixture.componentRef.setInput('asks', 'kpis.grid.heading');
    fixture.componentRef.setInput('heading', 'shell.header.starts-fresh');
    fixture.componentRef.setInput('load', load.call);
    await walk({ fixture, root: fixture.nativeElement as HTMLElement, version: frame.version, first: load.first, mode: load.mode });
    expect((fixture.nativeElement as HTMLElement).querySelector('ocu-task-check-table')).not.toBeNull();
  });
});

describe('the next-expiring check keeps its status nodes', () => {
  it('through the run\'s progress, a failed call, "Try again" and the answer', async () => {
    const envelope = <T>(data: T) => ({ asOf: '2026-12-11', asOfText: 'as-of text', dataset: 'd', stateVersion: '1-0', data });
    const lot = envelope({ asOf: '2026-12-11', cutoff: '2027-01-01', lot: { uid: 'lot', units: 10, expiry: '2028-01-14' }, minimumDays: 21, part: 'p', sentence: 'The API sentence.', skipped: { expired: 0, tooSoon: 0, empty: 0 }, skippedLots: [] });
    const check = envelope({ task: 2, compared: true, rows: [{ checked: 'Next lot', expected: { text: 'a', value: 'a' }, now: { text: 'a', value: 'a' }, mark: 'matches' }] });
    const first = deferred<typeof lot>();
    let calls = 0;
    let fail = true;
    const getNextExpiringLot = (): Promise<typeof lot> => {
      calls += 1;
      if (calls === 1) return first.promise;
      return fail ? Promise.reject(new Error('no answer')) : Promise.resolve(lot);
    };
    const frame = stubFrame();
    configure(frame, { getNextExpiringLot, getNextExpiringTaskCheck: () => Promise.resolve(check) }, [
      { provide: Session, useValue: { signInFile: () => Promise.resolve({ demo: false }) } },
      { provide: Guide, useValue: { report: vi.fn() } },
    ]);
    const fixture = TestBed.createComponent(NextExpiringCheckComponent);
    const root = fixture.nativeElement as HTMLElement;
    await settle(fixture);
    const firstRegions = regionsOf(root);
    expect(firstRegions.length).toBeGreaterThan(1);
    expect(progressOf(root)).toBe(0);
    (root.querySelector('ocu-button-primary button') as HTMLButtonElement).click();
    await settle(fixture);
    expect(progressOf(root)).toBe(1);
    expectKept(root, firstRegions);
    first.reject(new Error('no answer'));
    await settle(fixture);
    expect(failureOf(root)).toBe(1);
    expect(progressOf(root)).toBe(0);
    expectKept(root, firstRegions);
    fail = false;
    tryAgain(root);
    await settle(fixture);
    expect(failureOf(root)).toBe(0);
    expect(root.querySelector('.api-sentence')?.textContent).toBe('The API sentence.');
    expectKept(root, firstRegions);
  });
});

describe('the todo strip keeps its status node', () => {
  it('through loading, a failed load and a reload while it stands', async () => {
    const strip = structuredClone(stripAnswers(readContract('strip')).noAsk) as { data: Strip };
    const first = deferred<{ data: Strip }>();
    const second = deferred<{ data: Strip }>();
    const getStrip = vi.fn().mockReturnValueOnce(first.promise).mockReturnValueOnce(second.promise).mockImplementation(() => Promise.resolve(structuredClone(strip)));
    const frame = stubFrame({ pause: vi.fn(() => vi.fn()), pressStarted: vi.fn(), refresh: vi.fn() });
    configure(frame, { getStrip, confirmJob: vi.fn(), getJobRows: vi.fn() }, [
      { provide: Session, useValue: { status: signal(null) } },
      { provide: Guide, useValue: { report: vi.fn() } },
      { provide: NEXT_STEP_UID, useValue: signal<string | null>(null) },
    ]);
    const fixture = TestBed.createComponent(TodoStripComponent);
    const root = fixture.nativeElement as HTMLElement;
    await settle(fixture);
    expect(progressOf(root)).toBe(1);
    const firstRegions = regionsOf(root);
    expect(firstRegions).toHaveLength(1);
    first.reject(new Error('no answer'));
    await settle(fixture);
    expect(failureOf(root)).toBe(1);
    expect(progressOf(root)).toBe(0);
    expectKept(root, firstRegions);
    // A reload while the failure stands keeps the failure notice and its region until the answer is in.
    tryAgain(root);
    await settle(fixture);
    expect(failureOf(root)).toBe(1);
    expectKept(root, firstRegions);
    second.resolve(structuredClone(strip));
    await settle(fixture);
    // The answer empties the region and the rows stand after it; the region is the same node.
    expect(failureOf(root)).toBe(0);
    expect(progressOf(root)).toBe(0);
    expectKept(root, firstRegions);
    expect(root.querySelector('ocu-job-row')).not.toBeNull();
    expect(getStrip).toHaveBeenCalledTimes(2);
  });

  it('from before the first answer through the answer and a refetch that fails', async () => {
    const strip = structuredClone(stripAnswers(readContract('strip')).noAsk) as { data: Strip };
    const first = deferred<{ data: Strip }>();
    const getStrip = vi.fn().mockReturnValueOnce(first.promise).mockRejectedValueOnce(new Error('no answer')).mockImplementation(() => Promise.resolve(structuredClone(strip)));
    const frame = stubFrame({ pause: vi.fn(() => vi.fn()), pressStarted: vi.fn(), refresh: vi.fn() });
    configure(frame, { getStrip, confirmJob: vi.fn(), getJobRows: vi.fn() }, [
      { provide: Session, useValue: { status: signal(null) } },
      { provide: Guide, useValue: { report: vi.fn() } },
      { provide: NEXT_STEP_UID, useValue: signal<string | null>(null) },
    ]);
    const fixture = TestBed.createComponent(TodoStripComponent);
    const root = fixture.nativeElement as HTMLElement;
    await settle(fixture);
    expect(progressOf(root)).toBe(1);
    const firstRegions = regionsOf(root);
    expect(firstRegions).toHaveLength(1);
    const rows = root.querySelector('.rows') as HTMLElement;
    expect(rows.firstElementChild).toBe(firstRegions[0]);
    expect(firstRegions[0].querySelector('ocu-progress-line')).not.toBeNull();
    first.resolve(structuredClone(strip));
    await settle(fixture);
    expect(progressOf(root)).toBe(0);
    expect(failureOf(root)).toBe(0);
    expectKept(root, firstRegions);
    expect(rows.firstElementChild).toBe(firstRegions[0]);
    expect(firstRegions[0].children).toHaveLength(0);
    expect(firstRegions[0].textContent?.trim()).toBe('');
    expect(firstRegions[0].nextElementSibling?.tagName.toLowerCase()).toBe('ocu-job-row');
    frame.version.set('2-0');
    await settle(fixture);
    expect(failureOf(root)).toBe(1);
    expect(firstRegions[0].querySelector('ocu-failure-notice.state')).not.toBeNull();
    expect(root.querySelector('ocu-job-row')).toBeNull();
    expectKept(root, firstRegions);
    tryAgain(root);
    await settle(fixture);
    expect(failureOf(root)).toBe(0);
    expect(root.querySelector('ocu-job-row')).not.toBeNull();
    expectKept(root, firstRegions);
    expect(getStrip).toHaveBeenCalledTimes(3);
  });
});

