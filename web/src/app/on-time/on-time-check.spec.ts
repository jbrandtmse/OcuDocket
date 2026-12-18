import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import type { TaskCheck, TaskCheckRow } from '../../generated/api';
import { strings } from '../../generated/strings';
import { taskCheckLoaded } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { guideStepFault, stripSteps, taskSteps } from '../guide/steps';
import { AreaGuideStep, guideOf } from '../shell/area';
import { Frame } from '../shell/frame';
import { ShellApi } from '../shell/shell-api';
import { area } from './area';
import { guide } from './guide';
import { OnTimeCheckComponent } from './on-time-check.component';
import { routes } from './routes';

// Tier 1 of the supplier performance area: the view of task check 1 (its title, line, heading and loading line, its rows and the
// definition open after them, the report to the guide, a failed load) and the area's guide file, route and feature, under jsdom,
// which applies no component stylesheet; how it looks and works on a served instance is the stack's browser check
// (web/browser/on-time.spec.ts). The API, the frame and the guide are stubs. The words are read from the generated strings and the
// API's own answer, never pinned word for word (AD-22), except Fixed wording.

const frame = { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status', 'kpis']), guideOn: signal(true), savedCopy: signal(true) };
const api = { listKpiTaskChecks: vi.fn() };
const guideService = { report: vi.fn() };

beforeEach(() => {
  frame.version.set('1-0');
  frame.features.set(['status', 'kpis']);
  frame.guideOn.set(true);
  api.listKpiTaskChecks.mockReset();
  guideService.report.mockReset();
  TestBed.configureTestingModule({
    providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: frame }, { provide: ShellApi, useValue: api }, { provide: Guide, useValue: guideService }],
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

function deferred<T>(): { promise: Promise<T>; resolve: (value: T) => void } {
  let resolve!: (value: T) => void;
  const promise = new Promise<T>((done) => {
    resolve = done;
  });
  return { promise, resolve };
}

const figure = (text: string, value: string): { text: string; value: string } => ({ text, value });
const row = (checked: string, text: string, mark: TaskCheckRow['mark']): TaskCheckRow => ({ checked, expected: figure(text, text), now: figure(text, text), mark });

const check = (rows: TaskCheckRow[], task = 1): TaskCheck => ({ task, compared: true, rows });
const answer = (checks: TaskCheck[]): { data: TaskCheck[] } => ({ data: checks });

async function open(): Promise<{ fixture: ComponentFixture<OnTimeCheckComponent>; host: HTMLElement }> {
  const fixture = TestBed.createComponent(OnTimeCheckComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

describe('task check 1 while it loads', () => {
  it('shows the title, the contest line and the one loading line, and no table and no definition', async () => {
    const pending = deferred<{ data: TaskCheck[] }>();
    api.listKpiTaskChecks.mockReturnValue(pending.promise);
    const { fixture, host } = await open();
    expect(words(one(host, 'h1'))).toBe(strings['ontime.task.title']);
    expect(words(one(host, 'p'))).toBe(strings['ontime.task.asks']);
    expect(words(one(host, 'ocu-progress-line'))).toBe(strings['checks.view.loading']);
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
    expect(host.querySelector('ocu-kpi-definition')).toBeNull();
    expect(guideService.report).not.toHaveBeenCalled();
    pending.resolve(answer([check([])]));
    await settle(fixture);
    expect(host.querySelector('ocu-progress-line')).toBeNull();
  });
});

describe('task check 1 after a load', () => {
  const rows = [row('North Pole Confections', '94.4% (287 of 304)', 'matches'), row('Golden Oven Bakery', '63.7% (186 of 292)', 'differs')];

  it('reads only the KPI task checks, and shows the table with the KPI\'s name as its heading and the API\'s rows', async () => {
    api.listKpiTaskChecks.mockResolvedValue(answer([check([row('Another task', '1', 'matches')], 4), check(rows)]));
    const { host } = await open();
    expect(api.listKpiTaskChecks).toHaveBeenCalledTimes(1);
    expect(words(one(host, '.head [role="columnheader"]'))).toBe(strings['ontime.kpi.name']);
    const cells = all(host, '.check').map((found) => all(found, '[role="cell"]:not(.mark)').map(words));
    expect(cells).toEqual([
      ['North Pole Confections', '94.4% (287 of 304)', '94.4% (287 of 304)'],
      ['Golden Oven Bakery', '63.7% (186 of 292)', '63.7% (186 of 292)'],
    ]);
    expect(all(host, 'ocu-status-pill').map(words)).toEqual([strings['checks.mark.matches'], strings['checks.mark.differs']]);
  });

  it('shows the definition after the rows, with the KPI\'s name and the catalog\'s three terms', async () => {
    api.listKpiTaskChecks.mockResolvedValue(answer([check(rows)]));
    const { host } = await open();
    const definition = one(host, 'ocu-kpi-definition');
    const table = one(host, 'ocu-task-check-table');
    expect(table.compareDocumentPosition(definition) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    expect(words(one(definition, '.name'))).toBe(strings['ontime.kpi.name']);
    expect(all(definition, '.term').map((term) => [words(one(term, 'dt')), words(one(term, 'dd'))])).toEqual([
      [strings['kpis.definition.counted'], strings['ontime.kpi.counted']],
      [strings['kpis.definition.against'], strings['ontime.kpi.against']],
      [strings['kpis.definition.left-out'], strings['ontime.kpi.left-out']],
    ]);
    expect(definition.querySelector('details')).toBeNull();
    expect(definition.querySelector('button')).toBeNull();
  });

  it('shows the other-data line and no pill when the API compared nothing, and still shows the definition', async () => {
    api.listKpiTaskChecks.mockResolvedValue(answer([{ task: 1, compared: false, notCompared: 'The API says nothing is compared.', rows: [{ checked: 'North Pole Confections', now: figure('94.4% (287 of 304)', '287|304|94.4') }] }]));
    const { host } = await open();
    expect(words(one(host, '.other'))).toBe('The API says nothing is compared.');
    expect(all(host, 'ocu-status-pill')).toHaveLength(0);
    expect(all(host, 'ocu-kpi-definition')).toHaveLength(1);
  });

  it('reports the event of task 1 with the check\'s summary, once for the answer', async () => {
    api.listKpiTaskChecks.mockResolvedValue(answer([check(rows)]));
    await open();
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith('task-check-loaded-1', { compared: true, matches: false });
    expect(guideService.report.mock.calls[0][0]).toBe(taskCheckLoaded(1));
  });

  it('reports a match when every row matches or changed', async () => {
    api.listKpiTaskChecks.mockResolvedValue(answer([check([rows[0], row('Golden Oven Bakery', '63.7%', 'changed')])]));
    await open();
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith('task-check-loaded-1', { compared: true, matches: true });
  });
});

describe('task check 1 when the load fails', () => {
  it('shows the failure notice, no table, no definition and no report; "Try again" loads once more and then shows the definition', async () => {
    api.listKpiTaskChecks.mockRejectedValueOnce(new Error('down')).mockResolvedValue(answer([check([row('North Pole Confections', '94.4%', 'matches')])]));
    const { fixture, host } = await open();
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
    expect(host.querySelector('ocu-kpi-definition')).toBeNull();
    expect(guideService.report).not.toHaveBeenCalled();
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(api.listKpiTaskChecks).toHaveBeenCalledTimes(2);
    expect(all(host, 'ocu-kpi-definition')).toHaveLength(1);
    expect(guideService.report).toHaveBeenCalledTimes(1);
  });

  it('shows the failure notice and no definition when the list holds no check for task 1', async () => {
    api.listKpiTaskChecks.mockResolvedValue(answer([check([], 4)]));
    const { host } = await open();
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('ocu-kpi-definition')).toBeNull();
  });

  it('takes the definition away when a later load fails', async () => {
    api.listKpiTaskChecks.mockResolvedValueOnce(answer([check([row('North Pole Confections', '94.4%', 'matches')])])).mockRejectedValue(new Error('down'));
    const { fixture, host } = await open();
    expect(all(host, 'ocu-kpi-definition')).toHaveLength(1);
    frame.version.set('1-1');
    await settle(fixture);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('ocu-kpi-definition')).toBeNull();
  });

  it('keeps the definition beside the table when a load that a later one overtook fails after it', async () => {
    let failFirst!: (reason: Error) => void;
    const first = new Promise<{ data: TaskCheck[] }>((_, reject) => {
      failFirst = reject;
    });
    api.listKpiTaskChecks.mockReturnValueOnce(first).mockResolvedValue(answer([check([row('North Pole Confections', '94.4%', 'matches')])]));
    const { fixture, host } = await open();
    frame.version.set('1-1');
    await settle(fixture);
    expect(all(host, 'ocu-task-check-table')).toHaveLength(1);
    expect(all(host, 'ocu-kpi-definition')).toHaveLength(1);
    failFirst(new Error('down'));
    await settle(fixture);
    expect(api.listKpiTaskChecks).toHaveBeenCalledTimes(2);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(0);
    expect(all(host, 'ocu-task-check-table')).toHaveLength(1);
    expect(all(host, 'ocu-kpi-definition')).toHaveLength(1);
  });
});

describe('the supplier performance area', () => {
  const steps = (): AreaGuideStep[] => [guideOf('on-time', area, guide)];

  it('lists the kpis feature, and routes the way to task check 1 only while the guide is on', () => {
    expect(area.feature).toBe('kpis');
    expect(routes).toHaveLength(1);
    expect(routes[0].path).toBe('supplier-kpi');
    expect(routes[0].data).toEqual({ guideOnly: true });
    expect(routes[0].canMatch).toHaveLength(1);
  });

  it('has a guide file that is well formed, and that the strip and the four ways both keep', () => {
    expect(guideStepFault(steps()[0])).toBeNull();
    expect(stripSteps(steps(), ['status', area.feature]).map((step) => step.id)).toEqual([guide.id]);
    expect(taskSteps(steps(), ['status', area.feature]).map((step) => step.id)).toEqual([guide.id]);
    expect(stripSteps(steps(), ['status'])).toEqual([]);
  });

  it('is step 5 of task 1, done when task check 1 has loaded, and opens the route of the view', () => {
    expect(guide).toMatchObject({ id: 'supplier-kpi', number: 5, task: 1, label: 'ontime.guide.label', next: 'ontime.guide.next', event: taskCheckLoaded(1), opens: '/supplier-kpi' });
    expect(`/${routes[0].path}`).toBe(guide.opens);
  });

  it('words its label and its Next line as the Fixed wording says', () => {
    expect(strings['ontime.guide.label']).toBe('Supplier performance KPI');
    expect(strings['ontime.guide.next']).toBe('Check task 1: supplier performance KPI.');
    expect(strings['ontime.task.title']).toBe('Task 1: Supplier performance KPI');
    expect(strings['ontime.task.asks']).toBe("The contest asks for each supplier's on-time share, as a KPI over a cube that brings in purchase orders and supplier shipments.");
  });
});
