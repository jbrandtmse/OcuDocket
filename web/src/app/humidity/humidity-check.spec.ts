import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import type { Humidity, HumidityTaskCheck, Reading, TaskCheck, TaskCheckRow, Warning } from '../../generated/api';
import { strings } from '../../generated/strings';
import { taskCheckLoaded } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { guideStepFault, stripSteps, taskSteps } from '../guide/steps';
import { AreaGuideStep, guideOf } from '../shell/area';
import { formatInstant } from '../shell/clock-time';
import { Frame } from '../shell/frame';
import { ShellApi } from '../shell/shell-api';
import { fill } from '../shell/text.pipe';
import { area } from './area';
import { HumidityCheckComponent, recordedWarning } from './humidity-check.component';
import { guide } from './guide';
import { routes } from './routes';

// Tier 1 of task check 3: the view (its title, line and heading, the rows as the API gives them, the recorded sample's pill, name and
// time above them, the rule, the raised time and the strip link under them, each state of the live part, a failed recorded warning,
// a failed load and the report to the guide) and the area's guide file and route, under jsdom, which applies no component
// stylesheet; how it looks and works on a served instance is the stack's browser check (web/browser/humidity-task.spec.ts). The API,
// the frame and the guide are stubs. Words are read from the generated strings and the stubbed answers, never from the README.

const frame = { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status', 'humidity']), guideOn: signal(true), savedCopy: signal(true) };
const api = { getHumidityTaskCheck: vi.fn(), getHumidity: vi.fn() };
const guideService = { report: vi.fn() };

beforeEach(() => {
  frame.version.set('1-0');
  frame.features.set(['status', 'humidity']);
  frame.guideOn.set(true);
  frame.savedCopy.set(true);
  api.getHumidityTaskCheck.mockReset();
  api.getHumidity.mockReset();
  guideService.report.mockReset();
  TestBed.configureTestingModule({
    providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: frame }, { provide: ShellApi, useValue: api }, { provide: Guide, useValue: guideService }],
  });
});

/** The words of a node, each text node apart, as the screen shows them (a label and its value are two). */
function words(node: Element): string {
  const found: string[] = [];
  const walker = document.createTreeWalker(node, NodeFilter.SHOW_TEXT);
  for (let next = walker.nextNode(); next !== null; next = walker.nextNode()) {
    const word = (next.textContent ?? '').replace(/\s+/g, ' ').trim();
    if (word !== '') found.push(word);
  }
  return found.join(' ');
}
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

const figure = (text: string, value = text): { text: string; value: string } => ({ text, value });
const START = '2026-12-08T03:00:00Z';
const RECORDED_AT = '2026-12-04T09:15:00Z';
const row = (checked: string, now: TaskCheckRow['now'], mark: TaskCheckRow['mark'] = 'matches'): TaskCheckRow => ({ checked, now, expected: now, mark });
const rows = (): TaskCheckRow[] => [row('Humid period starts', START), row('Humid period lasts', figure('14 hours', '14')), row('Highest forecast humidity', figure('97%', '97'))];
const check = (found: TaskCheckRow[] = rows()): TaskCheck => ({ task: 3, compared: true, rows: found });
const reading = (text: string, value: string, source: Reading['source'], dataTime: string): Reading => ({ humidity: figure(text, value), at: dataTime, dataTime, source });
const LIVE = reading('81%', '81', 'weather-source', '2026-12-11T04:30:00Z');
const PEAK = reading('93%', '93', 'weather-source', '2026-12-11T06:00:00Z');
const RULE = { threshold: figure('85%', '85'), hours: figure('10 hours', '10'), lookAhead: figure('48 hours', '48') };
const warning = (source: Warning['source'], state: Warning['state'], overrides: Partial<Warning> = {}): Warning => ({
  uid: `storm-warning__${source}_1`,
  kind: 'storm-warning',
  subject: source,
  state,
  issueUid: null,
  listedAt: state === 'failed' ? null : '2026-12-05T18:35:00Z',
  title: 'A title.',
  facts: [],
  source,
  dataTime: source === 'recorded-sample' ? RECORDED_AT : '2026-12-11T04:30:00Z',
  assumption: 'An assumption.',
  ...overrides,
});
const humidity = (overrides: Partial<Humidity> = {}): Humidity => ({ live: null, peak: null, recorded: null, stale: false, warnings: [warning('recorded-sample', 'open')], ...overrides });
const taskAnswer = (overrides: Partial<HumidityTaskCheck> = {}): HumidityTaskCheck => ({ check: check(), live: null, rule: RULE, ...overrides });

function serve(task: HumidityTaskCheck = taskAnswer(), now: Humidity = humidity()): void {
  api.getHumidityTaskCheck.mockResolvedValue({ data: task });
  api.getHumidity.mockResolvedValue({ data: now });
}

async function open(): Promise<{ fixture: ComponentFixture<HumidityCheckComponent>; host: HTMLElement }> {
  const fixture = TestBed.createComponent(HumidityCheckComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

const field = (label: string, instant: string): string => `${label} ${formatInstant(instant, 'date-time')}`;

describe('task check 3 after a load', () => {
  it('shows the title, the contest line, the heading and the rows exactly as the API gives them, each marked', async () => {
    serve();
    const { host } = await open();
    expect(words(one(host, 'h1'))).toBe(strings['humidity.task.title']);
    expect(words(one(host, 'p'))).toBe(strings['humidity.task.asks']);
    expect(words(one(host, '.head [role="columnheader"]'))).toBe(strings['humidity.task.heading']);
    expect(all(host, '.check .checked').map(words)).toEqual(['Humid period starts', 'Humid period lasts', 'Highest forecast humidity']);
    expect(all(host, '.check .answer').map(words)).toEqual([formatInstant(START, 'date-time'), formatInstant(START, 'date-time'), '14 hours', '14 hours', '97%', '97%']);
    expect(all(host, 'ocu-task-check-table ocu-status-pill').map(words)).toEqual([1, 2, 3].map(() => strings['checks.mark.matches']));
  });

  it('heads the compared column "Recorded", the label of the sample\'s time, and shows no "Now" anywhere in the table', async () => {
    serve();
    const { host } = await open();
    expect(all(host, '.head [role="columnheader"]').map(words)).toEqual([strings['humidity.task.heading'], strings['checks.table.readme'], strings['humidity.tile.recorded-at']]);
    expect(words(one(host, 'ocu-task-check-table')).split(/\s+/)).not.toContain(strings['checks.table.now']);
  });

  it('shows a fourth row, the one that the API gives, with no extra code', async () => {
    serve(taskAnswer({ check: check([...rows(), row('Cookies and Candy exposed', figure('7 units worth $1,234.50', '7|1234.50'))]) }));
    const { host } = await open();
    expect(all(host, '.check .checked').map(words)).toHaveLength(4);
    expect(words(all(host, '.check .checked')[3])).toBe('Cookies and Candy exposed');
    expect(all(host, '.check .answer').map(words).slice(6)).toEqual(['7 units worth $1,234.50', '7 units worth $1,234.50']);
  });

  it('stands the "recorded" pill, the source name and the Recorded time above the rows', async () => {
    serve();
    const { host } = await open();
    const above = one(host, '.source');
    const table = one(host, 'ocu-task-check-table');
    expect(above.compareDocumentPosition(table) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    const pill = one(above, 'ocu-status-pill');
    expect(words(pill)).toBe(strings['humidity.tile.recorded']);
    expect(pill.getAttribute('data-tone')).toBe('neutral');
    expect(words(one(above, '.source-name'))).toBe(strings['storm-warning.source.recorded-sample']);
    expect(all(above, 'ocu-clock-time').map(words)).toEqual([field(strings['humidity.tile.recorded-at'], RECORDED_AT)]);
  });

  it('shows the rule filled with the API\'s figure texts, and the Raised time, after the rows', async () => {
    serve();
    const { host } = await open();
    const table = one(host, 'ocu-task-check-table');
    const rule = one(host, '.rule');
    expect(table.compareDocumentPosition(rule) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    expect(words(rule)).toBe(fill(strings['humidity.task.rule'], { threshold: '85%', hours: '10 hours' }));
    expect(all(one(host, '.under'), 'ocu-clock-time').map(words)).toEqual([field(strings['humidity.task.raised'], '2026-12-05T18:35:00Z')]);
  });

  it('words the rule as the contest example for the default figures', async () => {
    serve(taskAnswer({ rule: { threshold: figure('90%', '90'), hours: figure('12 hours', '12'), lookAhead: figure('48 hours', '48') } }));
    const { host } = await open();
    expect(words(one(host, '.rule'))).toBe('Raised by the rule: 90% or more for 12 hours in a row.');
  });

  it('shows the strip link, to the home view, only when the strip is among the features', async () => {
    serve();
    const without = await open();
    expect(without.host.querySelector('.strip-link')).toBeNull();
    frame.features.set(['status', 'humidity', 'strip']);
    const link = one((await open()).host, '.strip-link');
    expect(words(link)).toBe(strings['humidity.task.strip-link']);
    expect(link.getAttribute('href')).toBe('#/');
  });
});

describe('task check 3 live part', () => {
  it('says the source has not answered when the humidity call has no live reading, and shows no reading', async () => {
    serve();
    const { host } = await open();
    expect(words(one(host, '.no-live'))).toBe(strings['humidity.task.no-live']);
    expect(host.querySelector('ocu-humidity-reading')).toBeNull();
    expect(host.querySelector('.no-period')).toBeNull();
  });

  it('says the live feed is switched off when the humidity call says liveOff, and shows no reading', async () => {
    serve(taskAnswer(), humidity({ liveOff: true }));
    const { host } = await open();
    expect(words(one(host, '.no-live'))).toBe(strings['humidity.task.no-live-off']);
    expect(host.textContent).not.toContain(strings['humidity.task.no-live']);
    expect(host.querySelector('ocu-humidity-reading')).toBeNull();
  });

  it('keeps the has-not-answered sentence when liveOff is false', async () => {
    serve(taskAnswer(), humidity({ liveOff: false }));
    const { host } = await open();
    expect(words(one(host, '.no-live'))).toBe(strings['humidity.task.no-live']);
    expect(host.textContent).not.toContain(strings['humidity.task.no-live-off']);
  });

  it('shows a live reading as it does without liveOff when the humidity call says liveOff, and no sentence about the feed', async () => {
    serve(taskAnswer(), humidity({ live: LIVE, peak: PEAK, liveOff: true }));
    const { host } = await open();
    expect(host.querySelector('.no-live')).toBeNull();
    expect(host.querySelector('ocu-humidity-reading')).not.toBeNull();
    expect(host.textContent).not.toContain(strings['humidity.task.no-live-off']);
  });

  const NO_PERIOD = 'The live forecast has no humid period in the next 48 hours: no 10 hours in a row at 85% or more.';

  it('shows the live reading in the tile\'s words, then that the forecast holds no humid period when no live warning is listed', async () => {
    serve(taskAnswer(), humidity({ live: LIVE, peak: PEAK }));
    const { host } = await open();
    const live = one(host, '.live');
    expect(words(one(live, '.live-figure'))).toBe('81%');
    expect(words(one(live, '.live-now'))).toBe(strings['humidity.tile.now']);
    expect(all(live, 'ocu-clock-time').map(words)).toEqual([field(strings['humidity.tile.peak'], PEAK.at), field(strings['humidity.tile.data-from'], LIVE.dataTime)]);
    expect(words(one(live, '.no-period'))).toBe(NO_PERIOD);
    expect(host.querySelector('.no-live')).toBeNull();
  });

  it('fills the look-ahead of the no-period line from the served rule, not from fixed text (DW-817)', async () => {
    serve(taskAnswer({ rule: { ...RULE, lookAhead: figure('72 hours', '72') } }), humidity({ live: LIVE, peak: PEAK }));
    const { host } = await open();
    expect(words(one(host, '.no-period'))).toBe('The live forecast has no humid period in the next 72 hours: no 10 hours in a row at 85% or more.');
    serve(taskAnswer({ rule: { ...RULE, lookAhead: figure('1 hour', '1') } }), humidity({ live: LIVE, peak: PEAK }));
    expect(words(one((await open()).host, '.no-period'))).toContain('in the next 1 hour:');
  });

  it('shows no "no humid period" line when the humidity call says a live storm warning is open, confirmed or failed (listed or not)', async () => {
    serve(taskAnswer(), humidity({ live: LIVE, liveWarning: true, warnings: [warning('recorded-sample', 'open'), warning('weather-source', 'confirmed')] }));
    expect((await open()).host.querySelector('.no-period')).toBeNull();
    serve(taskAnswer(), humidity({ live: LIVE, liveWarning: true, warnings: [warning('recorded-sample', 'open'), warning('weather-source', 'failed')] }));
    expect((await open()).host.querySelector('.no-period')).toBeNull();
  });

  it('shows no "no humid period" line for a live warning that is detected and not yet listed, which the call does not serve (DW-381)', async () => {
    serve(taskAnswer(), humidity({ live: LIVE, liveWarning: true, warnings: [warning('recorded-sample', 'open')] }));
    const { host } = await open();
    expect(host.querySelector('.no-period')).toBeNull();
    expect(host.querySelector('ocu-humidity-reading')).not.toBeNull();
  });

  it('shows the "no humid period" line when no live warning is in any state, with liveWarning false or absent', async () => {
    serve(taskAnswer(), humidity({ live: LIVE, liveWarning: false, warnings: [warning('recorded-sample', 'open')] }));
    expect(words(one((await open()).host, '.no-period'))).toBe(NO_PERIOD);
    serve(taskAnswer(), humidity({ live: LIVE, warnings: [warning('recorded-sample', 'open'), warning('weather-source', 'withdrawn')] }));
    expect(words(one((await open()).host, '.no-period'))).toBe(NO_PERIOD);
  });

  it('shows a stale reading as the last reading with the stale pill and its time', async () => {
    serve(taskAnswer(), humidity({ live: LIVE, stale: true }));
    const { host } = await open();
    const live = one(host, '.live');
    expect(words(one(live, '.last-reading'))).toBe(fill(strings['humidity.tile.last-reading'], { value: '81%' }));
    expect(all(live, 'ocu-status-pill').map(words)).toEqual([strings['humidity.tile.stale']]);
    expect(all(live, 'ocu-clock-time').map(words)).toEqual([field(strings['humidity.tile.data-from'], LIVE.dataTime)]);
    expect(live.querySelector('.live-now')).toBeNull();
  });
});

describe('task check 3 with a failed recorded warning', () => {
  it('shows the failed sentence and no Raised time, with the rows the API gives', async () => {
    serve(taskAnswer({ check: check([]) }), humidity({ warnings: [warning('recorded-sample', 'failed')] }));
    const { host } = await open();
    expect(words(one(host, '.failed'))).toBe(strings['storm-warning.warning.failed']);
    expect(all(one(host, '.under'), 'ocu-clock-time')).toHaveLength(0);
    expect(all(host, '.check')).toHaveLength(0);
  });

  it('shows the none-listed sentence above the table, and no source line, failed sentence or next step, when the area lists no recorded warning', async () => {
    serve(taskAnswer({ check: check([]) }), humidity({ warnings: [] }));
    const { host } = await open();
    const none = one(host, '.none-listed');
    expect(words(none)).toBe(strings['humidity.task.none-listed']);
    expect(host.querySelector('.no-data')).toBeNull();
    expect(none.compareDocumentPosition(one(host, 'ocu-task-check-table')) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    expect(host.querySelector('.source')).toBeNull();
    expect(host.querySelector('.failed')).toBeNull();
    expect(host.querySelector('.failed-next')).toBeNull();
    expect(words(one(host, '.rule'))).toContain('85%');
  });

  it('shows none-listed, then the failed sentence, then the next step, when the failed warning is on an instance with a saved copy', async () => {
    serve(taskAnswer({ check: check([]) }), humidity({ warnings: [warning('recorded-sample', 'failed')] }));
    const { host } = await open();
    expect(words(one(host, '.none-listed'))).toBe(strings['humidity.task.none-listed']);
    const failed = one(host, '.failed');
    const next = one(host, '.failed-next');
    expect(words(failed)).toBe(strings['storm-warning.warning.failed']);
    expect(words(next)).toBe(strings['humidity.task.failed-next']);
    expect(failed.compareDocumentPosition(next) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    expect(one(host, '.rule').compareDocumentPosition(failed) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  it('shows no next step under the failed sentence when the instance has no saved copy', async () => {
    frame.savedCopy.set(false);
    serve(taskAnswer({ check: check([]) }), humidity({ warnings: [warning('recorded-sample', 'failed')] }));
    const { host } = await open();
    expect(words(one(host, '.none-listed'))).toBe(strings['humidity.task.none-listed']);
    expect(words(one(host, '.failed'))).toBe(strings['storm-warning.warning.failed']);
    expect(host.querySelector('.failed-next')).toBeNull();
  });

  it('shows neither the none-listed sentence nor a next step when a recorded warning is listed', async () => {
    serve();
    const { host } = await open();
    expect(all(host, '.check').length).toBeGreaterThan(0);
    expect(host.querySelector('.none-listed')).toBeNull();
    expect(host.querySelector('.failed')).toBeNull();
    expect(host.querySelector('.failed-next')).toBeNull();
  });

  it('shows no none-listed sentence when the load fails', async () => {
    api.getHumidityTaskCheck.mockRejectedValue(new Error('down'));
    api.getHumidity.mockResolvedValue({ data: humidity({ warnings: [] }) });
    const { host } = await open();
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('.none-listed')).toBeNull();
  });

  it('picks the listed recorded warning before a failed one, and none for a warning of the weather source', () => {
    const listedOne = warning('recorded-sample', 'confirmed');
    expect(recordedWarning([warning('recorded-sample', 'failed'), listedOne])).toBe(listedOne);
    expect(recordedWarning([warning('weather-source', 'open')])).toBeNull();
  });
});

describe('task check 3 report and failures', () => {
  it('reports the event of task 3 with the check\'s summary once both calls have answered', async () => {
    serve();
    await open();
    expect(api.getHumidityTaskCheck).toHaveBeenCalledTimes(1);
    expect(api.getHumidity).toHaveBeenCalledTimes(1);
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith('task-check-loaded-3', { compared: true, matches: true });
    expect(guideService.report.mock.calls[0][0]).toBe(taskCheckLoaded(3));
  });

  it('reports a mismatch as no match', async () => {
    serve(taskAnswer({ check: check([row('Humid period starts', START, 'differs')]) }));
    await open();
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith('task-check-loaded-3', { compared: true, matches: false });
  });

  it('reports a compared answer with no rows as no data', async () => {
    serve(taskAnswer({ check: check([]) }));
    await open();
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith('task-check-loaded-3', { compared: true, matches: false, noData: true });
  });

  it('shows the failure notice, nothing above or under the rows and no report when the task check fails; Try again loads both', async () => {
    api.getHumidityTaskCheck.mockRejectedValueOnce(new Error('down')).mockResolvedValue({ data: taskAnswer() });
    api.getHumidity.mockResolvedValue({ data: humidity() });
    const { fixture, host } = await open();
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
    expect(host.querySelector('.source')).toBeNull();
    expect(host.querySelector('.under')).toBeNull();
    expect(guideService.report).not.toHaveBeenCalled();
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(api.getHumidityTaskCheck).toHaveBeenCalledTimes(2);
    expect(api.getHumidity).toHaveBeenCalledTimes(2);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(0);
    expect(guideService.report).toHaveBeenCalledTimes(1);
  });

  it('shows the failure notice, nothing else and no report when the humidity call fails, though the check answered', async () => {
    api.getHumidityTaskCheck.mockResolvedValue({ data: taskAnswer() });
    api.getHumidity.mockRejectedValue(new Error('down'));
    const { host } = await open();
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
    expect(host.querySelector('.under')).toBeNull();
    expect(guideService.report).not.toHaveBeenCalled();
  });

  it('takes the parts above and under the rows away when a later load fails', async () => {
    api.getHumidityTaskCheck.mockResolvedValueOnce({ data: taskAnswer() }).mockRejectedValue(new Error('down'));
    api.getHumidity.mockResolvedValue({ data: humidity() });
    const { fixture, host } = await open();
    expect(host.querySelector('.under')).not.toBeNull();
    frame.version.set('1-1');
    await settle(fixture);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('.under')).toBeNull();
    expect(host.querySelector('.source')).toBeNull();
  });
});

describe('the humidity area\'s guide step', () => {
  const steps = (): AreaGuideStep[] => [guideOf('humidity', area, guide)];

  it('is listed with the humidity feature, and holds no slot and no entry', () => {
    expect(area.feature).toBe('humidity');
    expect(area.slot).toBeUndefined();
    expect(area.entry).toBeUndefined();
  });

  it('routes the way to task check 3 only while the guide is on', () => {
    expect(routes).toHaveLength(1);
    expect(routes[0].path).toBe('humidity-alerts');
    expect(routes[0].data).toEqual({ guideOnly: true });
    expect(routes[0].canMatch).toHaveLength(1);
  });

  it('has a guide file that is well formed, and that the strip and the four ways both keep', () => {
    expect(guideStepFault(steps()[0])).toBeNull();
    expect(stripSteps(steps(), ['status', area.feature]).map((step) => step.id)).toEqual([guide.id]);
    expect(taskSteps(steps(), ['status', area.feature]).map((step) => step.id)).toEqual([guide.id]);
    expect(stripSteps(steps(), ['status'])).toEqual([]);
  });

  it('is step 7 of task 3, done when task check 3 has loaded, and opens the route of the view', () => {
    expect(guide).toMatchObject({ id: 'humidity-alerts', number: 7, task: 3, label: 'humidity.guide.label', next: 'humidity.guide.next', event: taskCheckLoaded(3), opens: '/humidity-alerts' });
    expect(`/${routes[0].path}`).toBe(guide.opens);
  });

  it('words its label, its Next line, its title and the contest line as the Fixed wording says', () => {
    expect(strings['humidity.guide.label']).toBe('Humidity alerts');
    expect(strings['humidity.guide.next']).toBe('Check task 3: humidity alerts.');
    expect(strings['humidity.task.title']).toBe('Task 3, humidity alerts: the storm warning');
    expect(strings['humidity.task.asks']).toBe('The contest asks for humidity data taken in from a weather source, and an issue raised when humidity is high.');
    expect(strings['humidity.task.no-live']).toBe('The weather source has not answered yet. The check above does not need it.');
    expect(strings['humidity.task.no-period']).toBe('The live forecast has no humid period in the next {lookAhead}: no {hours} in a row at {threshold} or more.');
  });
});
