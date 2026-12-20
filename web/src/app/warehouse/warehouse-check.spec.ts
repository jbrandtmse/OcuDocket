import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import type { Kpi, TaskCheck, TaskCheckRow } from '../../generated/api';
import { strings } from '../../generated/strings';
import { taskCheckLoaded } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { guideStepFault, stripSteps, taskSteps } from '../guide/steps';
import { AreaGuideStep, guideOf } from '../shell/area';
import { Frame } from '../shell/frame';
import { ShellApi } from '../shell/shell-api';
import { fill } from '../shell/text.pipe';
import { area, dashboardAddress } from './area';
import { guide } from './guide';
import { routes } from './routes';
import { WarehouseCheckComponent } from './warehouse-check.component';

// Tier 1 of task check 4: the view (its title, line, heading and loading line, the five rows with a Definition on each and the late
// sales orders' open on arrival, the link to the dashboard and the muted line under it, the report to the guide, a failed load, a
// later load that fails and a load that a later one overtook) and
// the area's guide file and route, under jsdom, which applies no component stylesheet; how it looks and works on a served instance is
// the stack's browser check (web/browser/warehouse-task.spec.ts). The API, the frame and the guide are stubs. The words are read from
// the generated strings and the API's own answer, never pinned word for word (AD-22), except Fixed wording.

const frame = { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status', 'kpis']), guideOn: signal(true), savedCopy: signal(true) };
const api = { listKpiTaskChecks: vi.fn(), listKpis: vi.fn() };
const guideService = { report: vi.fn() };

beforeEach(() => {
  frame.version.set('1-0');
  frame.features.set(['status', 'kpis']);
  frame.guideOn.set(true);
  api.listKpiTaskChecks.mockReset();
  api.listKpis.mockReset();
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

const NAMES = ['warehouse.expiring.name', 'warehouse.expired.name', 'warehouse.late.name', 'warehouse.overdue.name', 'warehouse.revenue.name'] as const;
const figure = (text: string, value = text): { text: string; value: string } => ({ text, value });
const row = (checked: string, text: string, mark: TaskCheckRow['mark']): TaskCheckRow => ({ checked, expected: figure(text), now: figure(text), mark });
const rows = (): TaskCheckRow[] => NAMES.map((key, index) => row(strings[key], `${index + 1}`, 'matches'));
const check = (found: TaskCheckRow[], task = 4): TaskCheck => ({ task, compared: true, rows: found });
const answer = (checks: TaskCheck[]): { data: TaskCheck[] } => ({ data: checks });
const kpi = (name: string, counted: string): Kpi => ({ id: `Kpi${name}`, name, figure: figure('1'), units: '', definition: { counted, against: `Against ${name}`, leftOut: `Left out of ${name}` } });
const kpis = (): { data: Kpi[] } => ({ data: [...NAMES.map((key) => kpi(strings[key], `Counted: ${strings[key]}`)), kpi('A KPI of another task', 'Other')] });

async function open(): Promise<{ fixture: ComponentFixture<WarehouseCheckComponent>; host: HTMLElement }> {
  const fixture = TestBed.createComponent(WarehouseCheckComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

function serve(checks: TaskCheck[] = [check(rows())]): void {
  api.listKpiTaskChecks.mockResolvedValue(answer(checks));
  api.listKpis.mockResolvedValue(kpis());
}

describe('task check 4 while it loads', () => {
  it('shows the title, the contest line and the one loading line, and no table, no link and no muted line', async () => {
    const pending = deferred<{ data: TaskCheck[] }>();
    api.listKpiTaskChecks.mockReturnValue(pending.promise);
    api.listKpis.mockResolvedValue(kpis());
    const { fixture, host } = await open();
    expect(words(one(host, 'h1'))).toBe(strings['warehouse.task.title']);
    expect(words(one(host, 'p'))).toBe(strings['warehouse.task.asks']);
    expect(words(one(host, 'ocu-progress-line'))).toBe(strings['checks.view.loading']);
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
    expect(host.querySelector('a.dashboard')).toBeNull();
    expect(host.querySelector('.line')).toBeNull();
    expect(guideService.report).not.toHaveBeenCalled();
    pending.resolve(answer([check(rows())]));
    await settle(fixture);
    expect(host.querySelector('ocu-progress-line')).toBeNull();
  });
});

describe('task check 4 after a load', () => {
  it('reads the KPI task checks and the KPI list once each, and shows the five rows with the warehouse heading', async () => {
    serve([check([row('Another task', '1', 'matches')], 1), check(rows())]);
    const { host } = await open();
    expect(api.listKpiTaskChecks).toHaveBeenCalledTimes(1);
    expect(api.listKpis).toHaveBeenCalledTimes(1);
    expect(words(one(host, '.head [role="columnheader"]'))).toBe(strings['kpis.grid.heading']);
    expect(all(host, '.check .checked').map(words)).toEqual(NAMES.map((key) => strings[key]));
    expect(all(host, '.check .answer').map(words)).toEqual(['1', '1', '2', '2', '3', '3', '4', '4', '5', '5']);
    expect(all(host, 'ocu-status-pill').map(words)).toEqual(NAMES.map(() => strings['checks.mark.matches']));
  });

  it('puts a Definition on each row, and opens only the late sales orders\' on arrival, with the KPI\'s own definition', async () => {
    serve();
    const { fixture, host } = await open();
    const places = all(host, '.check');
    expect(places).toHaveLength(5);
    const states = places.map((place) => [words(one(place, 'ocu-in-place button')), one(place, 'ocu-in-place button').getAttribute('aria-expanded')]);
    expect(states).toEqual(NAMES.map((key) => [strings['kpis.tile.definition'], key === 'warehouse.late.name' ? 'true' : 'false']));
    const opened = all(host, 'ocu-kpi-definition');
    expect(opened).toHaveLength(1);
    expect(words(one(opened[0], '.name'))).toBe(strings['warehouse.late.name']);
    expect(all(opened[0], 'dd').map(words)).toEqual([`Counted: ${strings['warehouse.late.name']}`, `Against ${strings['warehouse.late.name']}`, `Left out of ${strings['warehouse.late.name']}`]);
    one(places[0], 'ocu-in-place button').click();
    await settle(fixture);
    expect(all(host, 'ocu-kpi-definition').map((found) => words(one(found, '.name')))).toEqual([strings['warehouse.expiring.name'], strings['warehouse.late.name']]);
  });

  it('gives a row that no KPI of the list names no Definition', async () => {
    api.listKpiTaskChecks.mockResolvedValue(answer([check([row('Not a KPI', '1', 'matches'), row(strings['warehouse.late.name'], '2', 'matches')])]));
    api.listKpis.mockResolvedValue(kpis());
    const { host } = await open();
    const places = all(host, '.check');
    expect(places.map((place) => all(place, 'ocu-in-place').length)).toEqual([0, 1]);
  });

  it('shows the other-data line and no pill when the API compared nothing, and still shows the Definitions and the link', async () => {
    api.listKpiTaskChecks.mockResolvedValue(answer([{ task: 4, compared: false, notCompared: 'The API says nothing is compared.', rows: NAMES.map((key) => ({ checked: strings[key], now: figure('1') })) }]));
    api.listKpis.mockResolvedValue(kpis());
    const { host } = await open();
    expect(words(one(host, '.other'))).toBe('The API says nothing is compared.');
    expect(all(host, 'ocu-status-pill')).toHaveLength(0);
    expect(all(host, 'ocu-in-place')).toHaveLength(5);
    expect(all(host, 'a.dashboard')).toHaveLength(1);
    expect(words(one(host, '.line'))).toBe(strings['warehouse.task.dashboard-line']);
    expect(words(one(host, '.line'))).not.toContain('checks them against the README');
  });

  it('stands the link to the dashboard and then the muted line after the rows, and nothing else', async () => {
    serve();
    const { host } = await open();
    const link = one(host, 'a.dashboard');
    expect(words(link)).toBe(fill(strings['warehouse.task.dashboard'], { name: strings['calls.dashboard.name'] }));
    expect(link.getAttribute('href')).toBe(dashboardAddress());
    expect(link.getAttribute('target')).toBe('_blank');
    expect(link.getAttribute('rel')).toBe('noopener noreferrer');
    expect(link.querySelector('ocu-icon')?.getAttribute('name')).toBe('external-link');
    const line = one(host, '.line');
    expect(words(line)).toBe(`${strings['warehouse.task.dashboard-line']} ${strings['warehouse.task.dashboard-compare']}`);
    const table = one(host, 'ocu-task-check-table');
    expect(table.compareDocumentPosition(link) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    expect(link.nextElementSibling).toBe(line);
    expect(line.nextElementSibling).toBeNull();
    expect(link.parentElement?.lastElementChild).toBe(line);
  });

  it('carries the 44 px height of the link in its stylesheet', () => {
    const styles = ((WarehouseCheckComponent as unknown as { '\u0275cmp': { styles: string[] } })['\u0275cmp'].styles ?? []).join('\n');
    expect(styles).toMatch(/min-height:\s*2\.75rem/);
  });

  it('reports the event of task 4 with the check\'s summary, once for the answer', async () => {
    serve([check([...rows().slice(0, 4), row(strings['warehouse.revenue.name'], '5', 'differs')])]);
    await open();
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith('task-check-loaded-4', { compared: true, matches: false });
    expect(guideService.report.mock.calls[0][0]).toBe(taskCheckLoaded(4));
  });

  it('reports a match when every row matches or changed', async () => {
    serve([check([...rows().slice(0, 4), row(strings['warehouse.revenue.name'], '5', 'changed')])]);
    await open();
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith('task-check-loaded-4', { compared: true, matches: true });
  });

  it('reports a compared answer with no rows as no data', async () => {
    serve([check([])]);
    await open();
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith('task-check-loaded-4', { compared: true, matches: false, noData: true });
  });
});

describe('task check 4 when the load fails', () => {
  it('shows the failure notice, no table, no link and no report when the check fails; "Try again" loads both once more', async () => {
    api.listKpiTaskChecks.mockRejectedValueOnce(new Error('down')).mockResolvedValue(answer([check(rows())]));
    api.listKpis.mockResolvedValue(kpis());
    const { fixture, host } = await open();
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
    expect(host.querySelector('a.dashboard')).toBeNull();
    expect(guideService.report).not.toHaveBeenCalled();
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(api.listKpiTaskChecks).toHaveBeenCalledTimes(2);
    expect(api.listKpis).toHaveBeenCalledTimes(2);
    expect(all(host, 'a.dashboard')).toHaveLength(1);
    expect(guideService.report).toHaveBeenCalledTimes(1);
  });

  it('shows the failure notice and no link when the KPI list fails, though the check answered, and reports nothing', async () => {
    api.listKpiTaskChecks.mockResolvedValue(answer([check(rows())]));
    api.listKpis.mockRejectedValue(new Error('down'));
    const { host } = await open();
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
    expect(host.querySelector('a.dashboard')).toBeNull();
    expect(guideService.report).not.toHaveBeenCalled();
  });

  it('shows the failure notice when the list holds no check for task 4', async () => {
    serve([check([], 1)]);
    const { host } = await open();
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('a.dashboard')).toBeNull();
  });

  it('takes the Definitions, the link and the muted line away when a later load fails', async () => {
    api.listKpiTaskChecks.mockResolvedValueOnce(answer([check(rows())])).mockRejectedValue(new Error('down'));
    api.listKpis.mockResolvedValue(kpis());
    const { fixture, host } = await open();
    expect(all(host, 'ocu-in-place')).toHaveLength(5);
    expect(all(host, 'a.dashboard')).toHaveLength(1);
    frame.version.set('1-1');
    await settle(fixture);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('ocu-in-place')).toBeNull();
    expect(host.querySelector('a.dashboard')).toBeNull();
    expect(host.querySelector('.line')).toBeNull();
  });

  it('keeps the Definitions, the link and the muted line when a load that a later one overtook fails after it', async () => {
    let failFirst!: (reason: Error) => void;
    const first = new Promise<{ data: TaskCheck[] }>((_, reject) => {
      failFirst = reject;
    });
    api.listKpiTaskChecks.mockReturnValueOnce(first).mockResolvedValue(answer([check(rows())]));
    api.listKpis.mockResolvedValue(kpis());
    const { fixture, host } = await open();
    frame.version.set('1-1');
    await settle(fixture);
    expect(all(host, 'ocu-in-place')).toHaveLength(5);
    failFirst(new Error('down'));
    await settle(fixture);
    expect(api.listKpiTaskChecks).toHaveBeenCalledTimes(2);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(0);
    expect(all(host, 'ocu-in-place')).toHaveLength(5);
    expect(all(host, 'a.dashboard')).toHaveLength(1);
    expect(all(host, '.line')).toHaveLength(1);
  });
});

describe('the warehouse area\'s guide step', () => {
  const steps = (): AreaGuideStep[] => [guideOf('warehouse', area, guide)];

  it('routes the way to task check 4 only while the guide is on, and keeps the Dashboards entry', () => {
    expect(area.feature).toBe('kpis');
    expect(area.entry?.label).toBe('warehouse.dashboards.entry');
    expect(routes).toHaveLength(1);
    expect(routes[0].path).toBe('warehouse-dashboard');
    expect(routes[0].data).toEqual({ guideOnly: true });
    expect(routes[0].canMatch).toHaveLength(1);
  });

  it('has a guide file that is well formed, and that the strip and the four ways both keep', () => {
    expect(guideStepFault(steps()[0])).toBeNull();
    expect(stripSteps(steps(), ['status', area.feature]).map((step) => step.id)).toEqual([guide.id]);
    expect(taskSteps(steps(), ['status', area.feature]).map((step) => step.id)).toEqual([guide.id]);
    expect(stripSteps(steps(), ['status'])).toEqual([]);
  });

  it('is step 8 of task 4, done when task check 4 has loaded, and opens the route of the view', () => {
    expect(guide).toMatchObject({ id: 'warehouse-dashboard', number: 8, task: 4, label: 'warehouse.guide.label', next: 'warehouse.guide.next', event: taskCheckLoaded(4), opens: '/warehouse-dashboard' });
    expect(`/${routes[0].path}`).toBe(guide.opens);
  });

  it('words its label, its Next line and the view as the Fixed wording says', () => {
    expect(strings['warehouse.guide.label']).toBe('Warehouse dashboard');
    expect(strings['warehouse.guide.next']).toBe('Check task 4: warehouse dashboard.');
    expect(strings['warehouse.task.title']).toBe('Task 4: Warehouse dashboard');
    expect(strings['warehouse.task.asks']).toBe('The contest asks for the warehouse KPIs, each defined over a cube, and a dashboard over the same cubes.');
    expect(strings['warehouse.task.dashboard']).toBe('Open the dashboard "{name}"');
    expect(strings['warehouse.task.dashboard-line']).toBe('The dashboard charts the counts and amounts behind these figures.');
    expect(strings['warehouse.task.dashboard-compare']).toBe('This screen checks them against the README.');
    expect(strings['calls.dashboard.name']).toBe('OcuDocket KPIs');
  });
});
