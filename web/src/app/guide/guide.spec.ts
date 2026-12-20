import { Component, inject, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { StatusPayload } from '../../generated/api';
import { guideSteps } from '../../generated/areas';
import { StringKey, strings } from '../../generated/strings';
import { AreaGuideStep } from '../shell/area';
import { appConfig } from '../shell/app.config';
import { formatInstant } from '../shell/clock-time';
import { FRAME_PARTS, Frame } from '../shell/frame';
import { RootComponent } from '../shell/root.component';
import { ScrollKeeper } from '../shell/scroll-keeper';
import { Session } from '../shell/session';
import { fill } from '../shell/text.pipe';
import { GUIDE_EVENT, taskCheckLoaded } from './events';
import { HIDDEN_KEY, Guide, PROGRESS_KEY } from './guide-state';
import { GuideStripComponent } from './guide-strip.component';
import { GuideSwitchComponent } from './guide-switch.component';
import { applyEvent, checksLine, currentStep, finishLines, isFinished, waitingBefore, waitingSteps } from './progress';
import { provideGuide } from './provide-guide';
import { GUIDE_STEPS, GuideLive, GuideRecord, StripStep, partOf, stripSteps, taskSteps } from './steps';

// Tier 1 of the guide: the shape of a guide file, the pure rules of the route (Part 1 in order, Part 2 in any order, the current
// step, the finish and the task-checks line), the `Guide` service with test-only guide files and a test-only view, the strip and the
// header switch under jsdom (which applies no component stylesheet; how they look is the gallery's check in Chromium,
// web/components/guide.spec.ts). The status is set on the real session and the frame reads it. Words are read from the generated
// strings, never pinned word for word (AD-22).

const LABELS: readonly StringKey[] = ['shell.header.home', 'shell.view.home', 'shell.banner.stopped-lead', 'shell.failure.open-log', 'kpis.definition.counted', 'kpis.definition.against', 'kpis.definition.left-out', 'shell.header.not-due'];
const NEXTS: readonly StringKey[] = ['shell.sign-in.demo-line', 'shell.sign-in.ended-action', 'shell.failure.message', 'shell.frame.skip', 'common.error.unknown-part', 'common.error.not-built', 'common.error.internal', 'shell.sign-in.refused-demo'];

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));
const one = (root: ParentNode, selector: string): HTMLElement => {
  const found = root.querySelector<HTMLElement>(selector);
  if (!found) throw new Error(`no ${selector}`);
  return found;
};

/** A test-only guide file for step `number` in the feature `zz`; the extra fields win. */
function step(number: number, extra: Record<string, unknown> = {}): AreaGuideStep {
  return { id: `s${number}`, feature: 'zz', folder: 'zz', number, label: LABELS[number - 1], next: NEXTS[number - 1], event: `e${number}`, ...extra };
}

/** Steps 1 to 8, each completed by the event `e<number>`; the steps in `opens` lead to a view. */
const route = (opens: readonly number[] = []): AreaGuideStep[] => Array.from({ length: 8 }, (_, at) => step(at + 1, opens.includes(at + 1) ? { opens: `/zz/${at + 1}` } : {}));

const status = (resetNumber: number, features: readonly string[], asOfText = 'Friday, December 11, 2026', extra: Partial<StatusPayload> = {}) => ({
  asOf: '2026-12-11',
  asOfText,
  dataset: 'd',
  stateVersion: '1-0',
  data: { stateVersion: '1-0', capturedAt: null, resetNumber, restoredAt: null, startsFreshAt: null, changesStopped: false, serverTime: '2026-12-11T15:00:00Z', features: [...features], ...extra },
});

@Component({ selector: 'ocu-spec-page', template: '' })
class PageComponent {}

const keeper = { toHome: vi.fn(() => Promise.resolve()) };

interface Started {
  guide: Guide;
  frame: Frame;
  session: Session;
  router: Router;
}

/** Starts the guide on the real session and frame with the given guide files; the status lists `features` unless it is null. */
function start(files: readonly AreaGuideStep[], features: readonly string[] | null = ['zz', 'status'], resetNumber = 1): Started {
  TestBed.configureTestingModule({
    providers: [
      provideRouter(
        [
          { path: '', component: PageComponent },
          { path: 'zz/:n', component: PageComponent },
          { path: 'only', component: PageComponent, data: { guideOnly: true } },
          { path: 'plain', component: PageComponent, data: { other: true } },
        ],
        withHashLocation(),
      ),
      { provide: GUIDE_STEPS, useValue: files },
      { provide: ScrollKeeper, useValue: keeper },
    ],
  });
  const session = TestBed.inject(Session);
  if (features !== null) session.status.set(status(resetNumber, features));
  const guide = TestBed.inject(Guide);
  TestBed.tick();
  return { guide, frame: TestBed.inject(Frame), session, router: TestBed.inject(Router) };
}

const progress = (): unknown => JSON.parse(sessionStorage.getItem(PROGRESS_KEY) ?? 'null');

beforeEach(() => {
  sessionStorage.clear();
  localStorage.clear();
  keeper.toHome.mockClear();
});

afterEach(() => {
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

describe('stripSteps and partOf', () => {
  it('keeps the well formed steps whose area\'s feature is listed, by number and then by id', () => {
    const files = [step(3, { id: 'b' }), step(3, { id: 'a' }), step(1), step(2, { feature: 'far' })];
    expect(stripSteps(files, ['zz']).map((found) => found.id)).toEqual(['s1', 'a', 'b']);
    expect(stripSteps(files, [])).toEqual([]);
    expect(stripSteps([], ['zz'])).toEqual([]);
  });

  it('leaves out a step that is not well formed', () => {
    const bad = [
      step(0),
      step(9),
      step(1.5),
      step(2, { number: '2' }),
      step(2, { id: '' }),
      step(2, { label: 'no.such.key' }),
      step(2, { label: undefined }),
      step(2, { next: 'no.such.key' }),
      step(2, { next: undefined }),
      step(2, { event: '' }),
      step(2, { event: [] }),
      step(2, { event: [''] }),
      step(2, { event: 7 }),
      step(2, { event: undefined }),
      step(2, { opens: '' }),
      step(2, { opens: 4 }),
    ];
    expect(stripSteps(bad, ['zz'])).toEqual([]);
    expect(stripSteps([step(2, { opens: '/zz/x' }), step(3, { event: ['a', 'b'] }), step(4)], ['zz']).map((found) => found.number)).toEqual([2, 3, 4]);
  });

  it('puts steps 1 to 4 in Part 1 and steps 5 to 8 in Part 2', () => {
    expect([1, 2, 3, 4, 5, 6, 7, 8].map(partOf)).toEqual([1, 1, 1, 1, 2, 2, 2, 2]);
  });

  it('takes the four ways from the strip: a step that has a task and opens, and is well formed', () => {
    const files = [step(5, { opens: '/zz/5', task: 1 }), step(6, { task: 2 }), step(7, { opens: '/zz/7' })];
    expect(taskSteps(files, ['zz']).map((found) => found.number)).toEqual([5]);
    expect(stripSteps(files, ['zz']).map((found) => found.number)).toEqual([5, 6, 7]);
  });

  it('does not make a way of a step the strip drops, so a way is always a strip step', () => {
    const files = [step(5, { opens: '/zz/5', task: 1, next: undefined, event: undefined }), step(6, { opens: '/zz/6', task: 2, event: [] }), step(7, { opens: '/zz/7', task: 3 })];
    expect(stripSteps(files, ['zz']).map((found) => found.number)).toEqual([7]);
    expect(taskSteps(files, ['zz']).map((found) => found.number)).toEqual([7]);
    const strip = stripSteps(files, ['zz']).map((found) => found.id);
    expect(taskSteps(files, ['zz']).every((way) => strip.includes(way.id))).toBe(true);
  });
});

describe('the pure rules of the route', () => {
  const steps = (opens: number[] = []): StripStep[] => stripSteps(route(opens), ['zz']);
  const record = (detail: GuideRecord['detail'] = null, resetNumber: number | null = 1): GuideRecord => ({ detail, resetNumber });

  it('completes a Part 1 step only while every present lower Part 1 step is done', () => {
    const none = {};
    expect(applyEvent(steps(), none, 'e2', record())).toBe(none);
    expect(applyEvent(steps(), none, 'e4', record())).toBe(none);
    const first = applyEvent(steps(), none, 'e1', record());
    expect(Object.keys(first)).toEqual(['s1']);
    expect(Object.keys(applyEvent(steps(), first, 'e2', record())).sort()).toEqual(['s1', 's2']);
    expect(applyEvent(steps(), first, 'e3', record())).toBe(first);
  });

  it('completes steps 1 and 2 with one event that both name, in step-number order, with the same record', () => {
    const both = steps().map((found) => (found.number <= 2 ? { ...found, event: 'both' } : found));
    const given = record({ title: 'T' });
    const done = applyEvent(both, {}, 'both', given);
    expect(done['s1']).toBe(given);
    expect(done['s2']).toBe(given);
    expect(Object.keys(done)).toEqual(['s1', 's2']);
  });

  it('completes a Part 2 step in any order, before Part 1 too', () => {
    const done = applyEvent(steps(), applyEvent(steps(), {}, 'e7', record()), 'e5', record());
    expect(Object.keys(done).sort()).toEqual(['s5', 's7']);
  });

  it('counts only the present steps as lower: a step that is not present does not hold the order back', () => {
    const present = stripSteps(route().filter((file) => file['number'] !== 1), ['zz']);
    expect(Object.keys(applyEvent(present, {}, 'e2', record()))).toEqual(['s2']);
  });

  it('keeps the first record of a step that is done, and returns the same object for an event nothing names', () => {
    const first = record({ a: 1 });
    const done = applyEvent(steps(), {}, 'e1', first);
    expect(applyEvent(steps(), done, 'e1', record({ a: 2 }))).toBe(done);
    expect(applyEvent(steps(), done, 'nothing', record())['s1']).toBe(first);
  });

  it('takes the first present step that is neither done nor waiting as the current step', () => {
    const all8 = steps();
    expect(currentStep(all8, {}, new Set())?.id).toBe('s1');
    expect(currentStep(all8, { s1: record() }, new Set(['s2']))?.id).toBe('s3');
    expect(currentStep(all8, {}, new Set(all8.map((found) => found.id)))).toBeNull();
    expect(currentStep([], {}, new Set())).toBeNull();
    expect(waitingBefore(all8, { s1: record() }, new Set(['s2']))?.id).toBe('s2');
    expect(waitingBefore(all8, {}, new Set(['s4']))).toBeNull();
  });

  it('holds every Part 1 step that is not done behind the first waiting Part 1 step, and no Part 2 step, so Part 1 waits as a whole', () => {
    const all8 = steps();
    const sorted = (set: ReadonlySet<string>): string[] => [...set].sort();
    expect(sorted(waitingSteps(all8, {}, new Set(['s1'])))).toEqual(['s1', 's2', 's3', 's4']);
    expect(sorted(waitingSteps(all8, { s1: record() }, new Set(['s2'])))).toEqual(['s2', 's3', 's4']);
    expect(sorted(waitingSteps(all8, { s1: record(), s3: record() }, new Set(['s2'])))).toEqual(['s2', 's4']);
    expect(sorted(waitingSteps(all8, {}, new Set(['s3'])))).toEqual(['s3', 's4']);
    expect(sorted(waitingSteps(all8, {}, new Set(['s6'])))).toEqual(['s6']);
    expect(sorted(waitingSteps(all8, {}, new Set()))).toEqual([]);
    const held = waitingSteps(all8, { s1: record() }, new Set(['s2']));
    expect(currentStep(all8, { s1: record() }, held)?.id).toBe('s5');
    expect(waitingBefore(all8, { s1: record() }, held)?.id).toBe('s2');
  });

  it('is finished when a step is present and every present step is done or waiting', () => {
    const all8 = steps();
    const done = Object.fromEntries(all8.map((found) => [found.id, record()]));
    expect(isFinished(all8, done, new Set())).toBe(true);
    const { s4: _gone, ...most } = done;
    expect(isFinished(all8, most, new Set())).toBe(false);
    expect(isFinished(all8, most, new Set(['s4']))).toBe(true);
    expect(isFinished([], {}, new Set())).toBe(false);
  });

  it('words the finish from the done steps\' own finish lines, by step number, or with the Part 2 sentence when there are none', () => {
    const files = steps().map((found) =>
      found.number === 3
        ? { ...found, finish: (given: GuideRecord, now: { resetNumber: number | null }) => [{ key: 'shell.header.as-of' as const, params: { date: `${given.detail?.['title']} ${given.resetNumber} ${now.resetNumber}` } }] }
        : found.number === 2
          ? { ...found, finish: () => [{ key: 'shell.view.home' as const }] }
          : found.number === 1
            ? { ...found, finish: () => [{ key: 'shell.header.home' as const }] }
            : found,
    );
    const done = { s1: record(), s2: record(), s3: record({ title: 'Stop it' }, 2) };
    expect(finishLines(files, done, 5)).toEqual([{ key: 'shell.header.home' }, { key: 'shell.view.home' }, { key: 'shell.header.as-of', params: { date: 'Stop it 2 5' } }]);
    expect(finishLines(files, { s1: record() }, null)).toEqual([{ key: 'shell.header.home' }]);
    expect(finishLines(files, { s5: record(), s6: record() }, 1)).toEqual([{ key: 'guide.finish.part-two' }]);
    expect(finishLines(files, {}, 1)).toEqual([{ key: 'guide.finish.part-two' }]);
  });

  it('leaves a step out of the finish when its finish line cannot be worded', () => {
    const files = steps().map((found) => (found.number === 1 ? { ...found, finish: () => { throw new Error('no'); } } : found));
    expect(finishLines(files, { s1: record() }, 1)).toEqual([{ key: 'guide.finish.part-two' }]);
  });

  describe('the task-checks line', () => {
    const tasks = (count: number): StripStep[] => stripSteps(Array.from({ length: count }, (_, at) => step(5 + at, { opens: `/zz/${5 + at}`, task: at + 1 })), ['zz']);
    const matching = record({ compared: true, matches: true });
    const differing = record({ compared: true, matches: false });
    const other = record({ compared: false, matches: false });
    const none = record({ compared: true, matches: false, noData: true });

    it('counts the tasks that compared and matched, out of the present task steps', () => {
      const four = tasks(4);
      expect(checksLine(four, { s5: matching, s6: matching, s7: matching, s8: matching })).toEqual({ key: 'guide.finish.checks', params: { n: 4, total: 4 } });
      expect(checksLine(four, { s5: matching, s6: differing, s7: matching, s8: matching })).toEqual({ key: 'guide.finish.checks', params: { n: 3, total: 4 } });
      expect(checksLine(tasks(2), { s5: matching, s6: matching })).toEqual({ key: 'guide.finish.checks', params: { n: 2, total: 2 } });
    });

    it('counts a compared check with no rows as no data, neither a match nor a mismatch', () => {
      expect(checksLine(tasks(4), { s5: matching, s6: none, s7: matching, s8: differing })).toEqual({ key: 'guide.finish.checks-no-data', params: { n: 2, total: 4, none: 1 } });
      expect(checksLine(tasks(2), { s5: none, s6: none })).toEqual({ key: 'guide.finish.checks-no-data', params: { n: 0, total: 2, none: 2 } });
      expect(checksLine(tasks(2), { s5: other, s6: none })).toEqual({ key: 'guide.finish.checks-no-data', params: { n: 0, total: 2, none: 1 } });
      expect(checksLine(tasks(2), { s5: matching, s6: differing })).toEqual({ key: 'guide.finish.checks', params: { n: 1, total: 2 } });
    });

    it('says "seen" when every record says nothing was compared', () => {
      expect(checksLine(tasks(4), { s5: other, s6: other, s7: other, s8: other })).toEqual({ key: 'guide.finish.other-data', params: { total: 4 } });
    });

    it('counts a record with no detail as no match, and a mix of compared and not compared as a count', () => {
      expect(checksLine(tasks(2), { s5: record(null), s6: matching })).toEqual({ key: 'guide.finish.checks', params: { n: 1, total: 2 } });
      expect(checksLine(tasks(2), { s5: other, s6: matching })).toEqual({ key: 'guide.finish.checks', params: { n: 1, total: 2 } });
      expect(checksLine(tasks(2), { s5: record(null), s6: other })).toEqual({ key: 'guide.finish.checks', params: { n: 0, total: 2 } });
    });

    it('is no line when no present step declares a task, and ignores a done step that is no task step', () => {
      expect(checksLine(stripSteps(route(), ['zz']), { s1: matching })).toBeNull();
      expect(checksLine(tasks(1), {})).toEqual({ key: 'guide.finish.checks', params: { n: 0, total: 1 } });
    });
  });
});

describe('Guide', () => {
  it('has no present step, no strip and no switch while no guide file is well formed with a listed feature', () => {
    for (const [files, features] of [[[], ['zz']], [route(), ['other']], [route(), null], [[step(0), step(2, { event: '' })], ['zz']]] as const) {
      TestBed.resetTestingModule();
      const { guide, frame } = start(files, features);
      expect(guide.present()).toBe(false);
      expect(guide.steps()).toEqual([]);
      expect(guide.current()).toBeNull();
      expect(guide.finished()).toBe(false);
      expect(guide.nextLine()).toBeNull();
      expect(frame.guidePresent()).toBe(false);
    }
  });

  it('reads the ways, the strip, the switch and the finish count from one list: a lane step is all four (QA)', () => {
    const lane = [step(5, { opens: '/zz/5', task: 1 })];
    const { guide, frame } = start(lane);
    const ways = taskSteps(lane, frame.features());
    expect(ways.map((way) => way.id)).toEqual(['s5']);
    expect(guide.steps().map((found) => found.id)).toEqual(['s5']);
    expect(frame.guidePresent()).toBe(true);
    expect(guide.finish()).toContainEqual({ key: 'guide.finish.checks', params: { n: 0, total: 1 } });
  });

  it('gives no way, no strip step, no switch and no finish count for a task step the strip drops (QA)', () => {
    const dropped = [step(5, { opens: '/zz/5', task: 1, next: undefined, event: undefined })];
    const { guide, frame } = start(dropped);
    expect(taskSteps(dropped, frame.features())).toEqual([]);
    expect(guide.steps()).toEqual([]);
    expect(frame.guidePresent()).toBe(false);
    expect(guide.finish().map((line) => line.key)).not.toContain('guide.finish.checks');
  });

  it('is on at first, with step 1 current and its "Next" line the file\'s own', () => {
    const { guide, frame } = start(route());
    expect(frame.guideOn()).toBe(true);
    expect(frame.guidePresent()).toBe(true);
    expect(guide.present()).toBe(true);
    expect(guide.steps()).toHaveLength(8);
    expect(guide.current()?.id).toBe('s1');
    expect(guide.finished()).toBe(false);
    expect(guide.nextLine()).toEqual({ key: NEXTS[0] });
  });

  it('shows the steps when the status first lists their feature, and drops them when it stops', () => {
    const { guide, frame, session } = start(route(), ['status']);
    expect(frame.guidePresent()).toBe(false);
    session.status.set(status(1, ['status', 'zz']));
    TestBed.tick();
    expect(frame.guidePresent()).toBe(true);
    session.status.set(status(1, ['status']));
    TestBed.tick();
    expect(frame.guidePresent()).toBe(false);
    expect(guide.present()).toBe(false);
  });

  it('completes the steps in order by their events, and moves the current step and the "Next" line', () => {
    const { guide } = start(route());
    guide.report('e2');
    expect(guide.current()?.id).toBe('s1');
    guide.report('e1');
    expect(guide.current()?.id).toBe('s2');
    expect(guide.nextLine()).toEqual({ key: NEXTS[1] });
    guide.report('e2');
    guide.report('e4');
    expect(guide.current()?.id).toBe('s3');
    expect(Object.keys(guide.done()).sort()).toEqual(['s1', 's2']);
  });

  it('completes steps 1 and 2 together when one event names both', () => {
    const { guide } = start([step(1, { event: ['open', 'confirm'] }), step(2, { event: ['approve', 'confirm'] }), step(3)]);
    guide.report('confirm');
    expect(Object.keys(guide.done())).toEqual(['s1', 's2']);
    expect(guide.current()?.id).toBe('s3');
  });

  it('completes a Part 2 step in any order, before Part 1 too, and leaves Part 1 where it was', () => {
    const { guide } = start(route());
    guide.report('e6');
    guide.report('e5');
    expect(Object.keys(guide.done()).sort()).toEqual(['s5', 's6']);
    expect(guide.current()?.id).toBe('s1');
  });

  it('keeps for each step a record of the detail and the status\'s reset number at that moment, and keeps the first record', () => {
    const { guide, session } = start(route(), ['zz'], 3);
    guide.report('e1', { title: 'First', figure: '$1' });
    session.status.set(status(4, ['zz']));
    guide.report('e1', { title: 'Second' });
    guide.report('e2');
    expect(guide.done()['s1']).toEqual({ detail: { title: 'First', figure: '$1' }, resetNumber: 3 });
    expect(guide.done()['s2']).toEqual({ detail: null, resetNumber: 4 });
  });

  it('keeps the progress in sessionStorage under one key, and a reload finds it', () => {
    const first = start(route());
    first.guide.report('e1', { title: 'First' });
    first.guide.report('e5', { compared: true, matches: false });
    expect(progress()).toEqual({ s1: { detail: { title: 'First' }, resetNumber: 1 }, s5: { detail: { compared: true, matches: false }, resetNumber: 1 } });
    TestBed.resetTestingModule();
    const again = start(route());
    expect(Object.keys(again.guide.done()).sort()).toEqual(['s1', 's5']);
    expect(again.guide.current()?.id).toBe('s2');
  });

  it('ignores stored progress that is not a record of steps, and reads each good record', () => {
    sessionStorage.setItem(PROGRESS_KEY, JSON.stringify({ s1: { detail: { a: 1 }, resetNumber: 2 }, s2: { detail: { nested: { a: 1 } }, resetNumber: 2 }, s3: 'text', s4: { detail: null, resetNumber: 'x' }, s5: { detail: null, resetNumber: null } }));
    const { guide } = start(route());
    expect(Object.keys(guide.done()).sort()).toEqual(['s1', 's5']);
    TestBed.resetTestingModule();
    sessionStorage.setItem(PROGRESS_KEY, '[1,2]');
    expect(Object.keys(start(route()).guide.done())).toEqual([]);
    TestBed.resetTestingModule();
    sessionStorage.setItem(PROGRESS_KEY, 'not json');
    expect(Object.keys(start(route()).guide.done())).toEqual([]);
  });

  it('keeps tracking while the guide is hidden, and clears nothing when the status shows a new reset number', () => {
    const { guide, frame, session } = start(route());
    guide.report('e1');
    frame.guideOn.set(false);
    guide.report('e2');
    session.status.set(status(9, ['zz']));
    TestBed.tick();
    expect(Object.keys(guide.done()).sort()).toEqual(['s1', 's2']);
    expect(progress()).toEqual(expect.objectContaining({ s1: expect.anything(), s2: expect.anything() }));
    session.status.set(status(10, ['zz']));
    TestBed.tick();
    expect(Object.keys(guide.done()).sort()).toEqual(['s1', 's2']);
  });

  it('keeps the progress in memory when storage throws, and is on by default', () => {
    const broken = { getItem: () => { throw new Error('no'); }, setItem: () => { throw new Error('no'); }, removeItem: () => { throw new Error('no'); } };
    vi.stubGlobal('localStorage', broken);
    vi.stubGlobal('sessionStorage', broken);
    const { guide, frame } = start(route());
    expect(frame.guideOn()).toBe(true);
    guide.report('e1');
    frame.guideOn.set(false);
    TestBed.tick();
    guide.runAgain();
    guide.report('e1');
    expect(Object.keys(guide.done())).toEqual(['s1']);
  });

  it('leaves the first load on when the stored flag is absent, and hides at once when it says true', () => {
    expect(start(route()).frame.guideOn()).toBe(true);
    TestBed.resetTestingModule();
    localStorage.setItem(HIDDEN_KEY, 'true');
    expect(start(route()).frame.guideOn()).toBe(false);
    TestBed.resetTestingModule();
    localStorage.setItem(HIDDEN_KEY, 'false');
    expect(start(route()).frame.guideOn()).toBe(true);
  });

  it('writes the flag when `Frame.guideOn` changes, from the service or from the frame itself, and a reload keeps it', () => {
    const { guide, frame } = start(route());
    expect(localStorage.getItem(HIDDEN_KEY)).toBeNull();
    guide.setOn(false);
    TestBed.tick();
    expect(frame.guideOn()).toBe(false);
    expect(localStorage.getItem(HIDDEN_KEY)).toBe('true');
    guide.setOn(true);
    TestBed.tick();
    expect(localStorage.getItem(HIDDEN_KEY)).toBeNull();
    frame.guideOn.set(false);
    TestBed.tick();
    expect(localStorage.getItem(HIDDEN_KEY)).toBe('true');
    TestBed.resetTestingModule();
    expect(start(route()).frame.guideOn()).toBe(false);
  });

  describe('a live hook', () => {
    const live = signal<GuideLive | null>(null);

    beforeEach(() => live.set(null));

    const files = (): AreaGuideStep[] => [step(1), step(2, { live: () => live }), step(3), step(4)];

    it('replaces the line of its step with `next` while that step is current, and not before', () => {
      const { guide } = start(files());
      live.set({ next: { key: 'shell.frame.narrow' } });
      expect(guide.nextLine()).toEqual({ key: NEXTS[0] });
      guide.report('e1');
      expect(guide.nextLine()).toEqual({ key: 'shell.frame.narrow' });
      live.set({ next: { key: 'shell.view.home', startsFresh: true } });
      expect(guide.nextLine()).toEqual({ key: 'shell.view.home', startsFresh: true });
      live.set(null);
      expect(guide.nextLine()).toEqual({ key: NEXTS[1] });
    });

    it('skips a waiting step for the current step, holds the Part 1 steps after it, goes on to Part 2, and says its `waiting` line meanwhile', () => {
      const { guide } = start([...files(), step(5)]);
      guide.report('e1');
      live.set({ waiting: { key: 'shell.frame.narrow' } });
      expect(guide.current()?.id).toBe('s5');
      expect(guide.nextLine()).toEqual({ key: 'shell.frame.narrow' });
      guide.report('e3');
      expect(guide.done()).not.toHaveProperty('s3');
      expect(guide.finished()).toBe(false);
      guide.report('e5');
      expect(guide.current()).toBeNull();
      expect(guide.finished()).toBe(true);
      live.set(null);
      expect(guide.finished()).toBe(false);
      expect(guide.current()?.id).toBe('s2');
      guide.report('e2');
      guide.report('e3');
      expect(guide.current()?.id).toBe('s4');
    });

    it('does not hold the "Next" line when the waiting step stands after the current step', () => {
      const { guide } = start([step(1, { live: () => live }), step(2), step(5)]);
      live.set({ waiting: { key: 'shell.frame.narrow' } });
      expect(guide.current()?.id).toBe('s5');
      expect(guide.nextLine()).toEqual({ key: 'shell.frame.narrow' });
      TestBed.resetTestingModule();
      const second = start([step(1), step(2, { live: () => live }), step(3)]).guide;
      expect(second.current()?.id).toBe('s1');
      expect(second.nextLine()).toEqual({ key: NEXTS[0] });
    });

    it('finishes when every present step is done or waiting', () => {
      const { guide } = start([step(1), step(2, { live: () => live })]);
      expect(guide.finished()).toBe(false);
      guide.report('e1');
      expect(guide.finished()).toBe(false);
      live.set({ waiting: { key: 'shell.frame.narrow' } });
      expect(guide.finished()).toBe(true);
      expect(guide.current()).toBeNull();
      live.set(null);
      expect(guide.finished()).toBe(false);
    });

    it('is called once, when the guide starts, in an injection context, and a hook that throws leaves its step with the file\'s line', () => {
      const hook = vi.fn(() => {
        inject(Frame);
        return signal<GuideLive | null>({ next: { key: 'shell.frame.narrow' } });
      });
      const { guide } = start([step(1, { live: hook }), step(2, { live: () => { throw new Error('no'); } })]);
      expect(guide.nextLine(), 'the line of a hook that injects').toEqual({ key: 'shell.frame.narrow' });
      guide.report('e1');
      expect(hook).toHaveBeenCalledTimes(1);
      expect(guide.nextLine()).toEqual({ key: NEXTS[1] });
    });
  });

  describe('the finish', () => {
    it('lists the finish lines of the done steps, then the task-checks line, the rules and the pointer to the other views', () => {
      const { guide } = start([
        step(1, { finish: (given: GuideRecord) => [{ key: 'shell.header.as-of', params: { date: String(given.detail?.['title']) } }] }),
        step(5, { opens: '/zz/5', task: 1 }),
        step(6, { opens: '/zz/6', task: 2 }),
      ]);
      guide.report('e1', { title: 'T' });
      guide.report('e5', { compared: true, matches: true });
      guide.report('e6', { compared: true, matches: false });
      expect(guide.finished()).toBe(true);
      expect(guide.finish()).toEqual([
        { key: 'shell.header.as-of', params: { date: 'T' } },
        { key: 'guide.finish.checks', params: { n: 1, total: 2 } },
        { key: 'guide.finish.rules' },
        { key: 'guide.finish.more' },
      ]);
    });

    it('says the Part 2 sentence when no done step has a finish line, and "seen" for other data', () => {
      const { guide } = start([step(5, { opens: '/zz/5', task: 1 })]);
      guide.report('e5', { compared: false, matches: false });
      expect(guide.finish().map((line) => line.key)).toEqual(['guide.finish.part-two', 'guide.finish.other-data', 'guide.finish.rules', 'guide.finish.more']);
    });

    it('clears the progress on "Run again" and nothing else: the hidden flag stays', () => {
      const { guide, frame } = start(route());
      for (const event of ['e1', 'e2', 'e3', 'e4', 'e5', 'e6', 'e7', 'e8']) guide.report(event);
      expect(guide.finished()).toBe(true);
      frame.guideOn.set(false);
      TestBed.tick();
      guide.runAgain();
      expect(guide.done()).toEqual({});
      expect(sessionStorage.getItem(PROGRESS_KEY)).toBeNull();
      expect(guide.finished()).toBe(false);
      expect(guide.current()?.id).toBe('s1');
      expect(frame.guideOn()).toBe(false);
      expect(localStorage.getItem(HIDDEN_KEY)).toBe('true');
    });

    it('makes no call to the API when run again: only the progress key is touched', () => {
      const fetcher = vi.fn();
      vi.stubGlobal('fetch', fetcher);
      const { guide } = start(route());
      guide.report('e1');
      guide.runAgain();
      expect(fetcher).not.toHaveBeenCalled();
    });
  });

  describe('turning the guide off with a view that exists only for the guide open (DW-146)', () => {
    it('opens the home view through the scroll keeper', async () => {
      const { guide, frame, router } = start(route());
      await router.navigateByUrl('/only');
      guide.setOn(false);
      TestBed.tick();
      expect(frame.guideOn()).toBe(false);
      expect(keeper.toHome).toHaveBeenCalledTimes(1);
    });

    it('does so for the frame\'s own flag too, as the harness sets it', async () => {
      const { frame, router } = start(route());
      await router.navigateByUrl('/only');
      frame.guideOn.set(false);
      TestBed.tick();
      expect(keeper.toHome).toHaveBeenCalledTimes(1);
    });

    it('leaves any other view where it is, and the home view', async () => {
      const { guide, router } = start(route());
      for (const url of ['/plain', '/zz/3', '/']) {
        await router.navigateByUrl(url);
        guide.setOn(false);
        TestBed.tick();
        guide.setOn(true);
        TestBed.tick();
      }
      expect(keeper.toHome).not.toHaveBeenCalled();
    });

    it('does not close the view when the guide turns on, or when it was off already', async () => {
      localStorage.setItem(HIDDEN_KEY, 'true');
      const { guide, router } = start(route());
      await router.navigateByUrl('/only');
      TestBed.tick();
      expect(keeper.toHome).not.toHaveBeenCalled();
      guide.setOn(true);
      TestBed.tick();
      expect(keeper.toHome).not.toHaveBeenCalled();
    });
  });
});

/** A test-only view, as a later epic's view will be: it reports an event through `Guide` and knows nothing of any guide file. */
@Component({ selector: 'ocu-spec-view', template: '' })
class ReportingView {
  constructor() {
    inject(Guide).report(GUIDE_EVENT.decisionOpen, { title: 'From the view' });
  }
}

describe('a view that reports through Guide', () => {
  it('completes a test-only guide file\'s step, with its record kept for the session, with no change to any Epic 4 file', () => {
    const { guide } = start([step(1, { event: GUIDE_EVENT.decisionOpen }), step(2, { event: GUIDE_EVENT.approvePressed })]);
    TestBed.createComponent(ReportingView);
    expect(Object.keys(guide.done())).toEqual(['s1']);
    expect(guide.done()['s1']).toEqual({ detail: { title: 'From the view' }, resetNumber: 1 });
    expect(progress()).toEqual({ s1: { detail: { title: 'From the view' }, resetNumber: 1 } });
    expect(guide.current()?.id).toBe('s2');
  });

  it('names the events the later epics send, as kebab-case strings, and the check event with its task', () => {
    for (const name of Object.values(GUIDE_EVENT)) expect(name).toMatch(/^[a-z]+(-[a-z]+)*$/);
    expect(new Set(Object.values(GUIDE_EVENT)).size).toBe(Object.values(GUIDE_EVENT).length);
    expect(taskCheckLoaded(901)).toBe('task-check-loaded-901');
    expect(taskCheckLoaded(2)).toBe('task-check-loaded-2');
  });
});

describe('the generated guide steps', () => {
  it('are each kept by the strip, and each that declares a task by the four ways, with every feature listed (F-3)', () => {
    expect(guideSteps.length).toBeGreaterThan(0);
    const features = [...new Set(guideSteps.map((step) => step.feature))];
    const ids = (steps: readonly AreaGuideStep[]): string[] => steps.map((step) => String(step.id)).sort();
    expect(ids(stripSteps(guideSteps, features))).toEqual(ids(guideSteps));
    expect(ids(taskSteps(guideSteps, features))).toEqual(ids(guideSteps.filter((step) => step['task'] !== undefined)));
  });
});

describe('ocu-guide-switch', () => {
  function build(): { fixture: ComponentFixture<GuideSwitchComponent>; host: HTMLElement; guide: Guide; frame: Frame } {
    const started = start(route());
    const fixture = TestBed.createComponent(GuideSwitchComponent);
    fixture.detectChanges();
    return { fixture, host: fixture.nativeElement as HTMLElement, guide: started.guide, frame: started.frame };
  }

  it('is one native button with the switch role, the word "Guide", a track with a knob, and the state in words', () => {
    const { host } = build();
    const button = one(host, 'button');
    expect(button.getAttribute('type')).toBe('button');
    expect(button.getAttribute('role')).toBe('switch');
    expect(button.getAttribute('aria-checked')).toBe('true');
    expect(all(button, '.type-body-strong, .state').map(words)).toEqual([strings['shell.frame.guide'], strings['guide.switch.on']]);
    expect(button.querySelector('.track .knob')).not.toBeNull();
  });

  it('turns the guide off and on, and says so in words and in aria-checked', () => {
    const { fixture, host, frame } = build();
    one(host, 'button').click();
    fixture.detectChanges();
    expect(frame.guideOn()).toBe(false);
    expect(one(host, 'button').getAttribute('aria-checked')).toBe('false');
    expect(all(host, '.type-body-strong, .state').map(words)).toEqual([strings['shell.frame.guide'], strings['guide.switch.off']]);
    one(host, 'button').click();
    fixture.detectChanges();
    expect(frame.guideOn()).toBe(true);
    expect(one(host, 'button').getAttribute('aria-checked')).toBe('true');
  });

  it('shows the state of the frame whoever set it', () => {
    const { fixture, host, frame } = build();
    frame.guideOn.set(false);
    fixture.detectChanges();
    expect(one(host, 'button').getAttribute('aria-checked')).toBe('false');
  });
});

describe('ocu-guide-strip', () => {
  async function build(files: readonly AreaGuideStep[], features: readonly string[] | null = ['zz', 'status']): Promise<{ fixture: ComponentFixture<GuideStripComponent>; host: HTMLElement } & Started> {
    const started = start(files, features);
    const fixture = TestBed.createComponent(GuideStripComponent);
    fixture.detectChanges();
    await fixture.whenStable();
    return { fixture, host: fixture.nativeElement as HTMLElement, ...started };
  }

  const refresh = async (fixture: ComponentFixture<unknown>): Promise<void> => {
    TestBed.tick();
    fixture.detectChanges();
    await fixture.whenStable();
  };

  it('shows the introduction with the status\'s own as-of text, then row one, then each present part with its steps', async () => {
    const { host, session } = await build(route([4, 5]));
    const asOf = session.status()?.asOfText ?? 'no text';
    expect(words(one(host, '.intro'))).toBe(fill(strings['guide.strip.intro'], { date: asOf }));
    const row = one(host, '.row');
    expect(all(row, '.tag, .time, .next-label, .next-words').map(words)).toEqual([strings['shell.frame.guide'], strings['guide.strip.time'], strings['guide.strip.next'], strings[NEXTS[0]]]);
    expect(row.querySelector('ocu-button-primary')).toBeNull();
    expect(words(one(row, 'ocu-button-secondary'))).toBe(strings['guide.strip.hide']);
    expect(all(host, '.part-label').map(words)).toEqual([strings['guide.part.try'], strings['guide.part.tasks']]);
    expect(all(host, '.part').map((part) => all(part, 'li.step').length)).toEqual([4, 4]);
    const order = [one(host, '.intro'), row, ...all(host, '.part')];
    for (let at = 1; at < order.length; at += 1) expect(order[at - 1].compareDocumentPosition(order[at]) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  it('reads the date from the frame: a later as-of text shows in the introduction', async () => {
    const { fixture, host, session } = await build(route());
    session.status.set(status(1, ['zz'], 'Monday, December 14, 2026'));
    await refresh(fixture);
    expect(words(one(host, '.intro'))).toBe(fill(strings['guide.strip.intro'], { date: 'Monday, December 14, 2026' }));
  });

  it('gives each step its state: done with a check, current with its number and `aria-current`, upcoming with its number, each with its state in hidden words', async () => {
    const { fixture, host, guide } = await build(route([4, 5]));
    guide.report('e1');
    guide.report('e6');
    await refresh(fixture);
    const steps = all(host, 'li.step');
    expect(steps).toHaveLength(8);
    const states = steps.map((item) => (item.classList.contains('done') ? 'done' : item.classList.contains('current') ? 'current' : 'upcoming'));
    expect(states).toEqual(['done', 'current', 'upcoming', 'upcoming', 'upcoming', 'done', 'upcoming', 'upcoming']);
    expect(steps.map((item) => item.getAttribute('aria-current'))).toEqual([null, 'step', null, null, null, null, null, null]);
    expect(steps.map((item) => words(one(item, '.state-words')))).toEqual(states.map((state) => strings[`guide.state.${state}` as StringKey]));
    expect(steps.map((item) => item.querySelector('.disc ocu-icon') !== null)).toEqual([true, false, false, false, false, true, false, false]);
    expect(steps.map((item) => words(one(item, '.disc')))).toEqual(['', '2', '3', '4', '5', '', '7', '8']);
    expect(all(host, '.state-words').every((node) => node.closest('li') !== null)).toBe(true);
  });

  it('makes a label with `opens` a native link to its path and a label without it plain text', async () => {
    const { host } = await build(route([4, 5]));
    const links = all(host, 'li.step a');
    expect(links.map((link) => link.getAttribute('href'))).toEqual(['#/zz/4', '#/zz/5']);
    expect(links.map(words)).toEqual([strings[LABELS[3]], strings[LABELS[4]]]);
    expect(all(host, 'li.step').filter((item) => item.querySelector('a') === null).map((item) => words(one(item, 'span:not(.disc):not(.state-words)')))).toEqual([LABELS[0], LABELS[1], LABELS[2], LABELS[5], LABELS[6], LABELS[7]].map((key) => strings[key]));
  });

  it('shows the label of a part only while one of its steps is present', async () => {
    const { host } = await build([step(1), step(2), step(3)]);
    expect(all(host, '.part-label').map(words)).toEqual([strings['guide.part.try']]);
    TestBed.resetTestingModule();
    const second = await build([step(5), step(6)]);
    expect(all(second.host, '.part-label').map(words)).toEqual([strings['guide.part.tasks']]);
  });

  it('shows "Open it" only while the current step opens a view, and it goes there and only there', async () => {
    const { fixture, host, guide, router } = await build(route([2, 4]));
    expect(host.querySelector('ocu-button-primary')).toBeNull();
    guide.report('e1');
    await refresh(fixture);
    const open = one(host, 'ocu-button-primary');
    expect(words(open)).toBe(strings['guide.strip.open']);
    one(open, 'button').click();
    await fixture.whenStable();
    expect(router.url).toBe('/zz/2');
    await refresh(fixture);
    expect(host.querySelector('ocu-button-primary')).toBeNull();
    expect(guide.done()).not.toHaveProperty('s2');
    await router.navigateByUrl('/');
    await refresh(fixture);
    expect(host.querySelector('ocu-button-primary')).not.toBeNull();
  });

  it('shows the live line of the current step, and the first waiting step\'s line in its place, with the button still the current step\'s', async () => {
    const live = signal<GuideLive | null>(null);
    const { fixture, host, guide } = await build([step(1, { live: () => live, opens: '/zz/1' }), step(5, { opens: '/zz/5' })]);
    live.set({ waiting: { key: 'shell.frame.narrow' } });
    await refresh(fixture);
    expect(words(one(host, '.next-words'))).toBe(strings['shell.frame.narrow']);
    expect(guide.current()?.id).toBe('s5');
    expect(host.querySelector('ocu-button-primary')).not.toBeNull();
    live.set({ next: { key: 'kpis.tile.counts', params: { count: 2, total: 5 } } });
    await refresh(fixture);
    expect(words(one(host, '.next-words'))).toBe(fill(strings['kpis.tile.counts'], { count: 2, total: 5 }));
  });

  it('renders nothing for a live line whose key is not in the catalog, and the rest of the strip stays (QA)', async () => {
    const live = signal<GuideLive | null>({ next: { key: 'no.such.key' as StringKey } });
    const { fixture, host } = await build([step(1, { live: () => live, opens: '/zz/1' }), step(2)]);
    expect(host.querySelector('.band')).not.toBeNull();
    expect(words(one(host, '.next-words'))).toBe('');
    expect(all(host, 'li.step')).toHaveLength(2);
    live.set({ next: { key: 'shell.frame.narrow' } });
    await refresh(fixture);
    expect(words(one(host, '.next-words'))).toBe(strings['shell.frame.narrow']);
  });

  it('adds the demo\'s "Demo resets" field to a line that asks for it, with the time through formatInstant or "10 minutes after a change", and only on the demo', async () => {
    const live = signal<GuideLive | null>({ next: { key: 'shell.frame.narrow', startsFresh: true } });
    const { fixture, host, frame, session } = await build([step(1, { live: () => live })]);
    expect(words(one(host, '.next-words'))).toBe(strings['shell.frame.narrow']);
    const demo = (on: boolean): void => {
      (frame as unknown as { demoState: { set: (value: boolean) => void } }).demoState.set(on);
    };
    demo(true);
    await refresh(fixture);
    expect(words(one(host, '.next-words'))).toBe(`${strings['shell.frame.narrow']} ${strings['shell.header.starts-fresh']} ${strings['shell.header.not-due']}`);
    session.status.set(status(1, ['zz'], 'Friday, December 11, 2026', { startsFreshAt: '2026-12-11T15:19:00Z' }));
    await refresh(fixture);
    const time = formatInstant('2026-12-11T15:19:00Z', 'time') ?? 'no text';
    expect(words(one(host, '.next-words'))).toBe(`${strings['shell.frame.narrow']} ${strings['shell.header.starts-fresh']} ${time}`);
    live.set({ next: { key: 'shell.frame.narrow' } });
    await refresh(fixture);
    expect(words(one(host, '.next-words'))).toBe(strings['shell.frame.narrow']);
  });

  it('hides the guide from "Hide guide" through the one frame flag, and puts the focus on the header switch', async () => {
    const { fixture, host, frame } = await build(route());
    const switchHost = document.createElement('ocu-guide-switch');
    const control = document.createElement('button');
    switchHost.append(control);
    document.body.append(switchHost);
    one(host, '.row ocu-button-secondary button').click();
    expect(frame.guideOn()).toBe(false);
    expect(document.activeElement).toBe(control);
    switchHost.remove();
    await refresh(fixture);
  });

  describe('the finish', () => {
    async function finished(): Promise<{ fixture: ComponentFixture<GuideStripComponent>; host: HTMLElement; guide: Guide }> {
      const { fixture, host, guide } = await build([
        step(1, { finish: (given: GuideRecord) => [{ key: 'shell.header.as-of', params: { date: String(given.detail?.['title']) } }] }),
        step(5, { opens: '/zz/5', task: 1 }),
        step(6, { opens: '/zz/6', task: 2 }),
      ]);
      guide.report('e1', { title: 'A decision' });
      guide.report('e5', { compared: true, matches: true });
      guide.report('e6', { compared: true, matches: true });
      await refresh(fixture);
      return { fixture, host, guide };
    }

    it('replaces the introduction, the "Next" line and both parts with row one and one paragraph, in order', async () => {
      const { host } = await finished();
      for (const gone of ['.intro', '.next', '.part', 'ocu-button-primary', '.time']) expect(host.querySelector(gone), gone).toBeNull();
      const row = one(host, '.row');
      expect(words(one(row, '.tag'))).toBe(strings['shell.frame.guide']);
      const pill = one(row, 'ocu-status-pill');
      expect(pill.getAttribute('data-tone')).toBe('success');
      expect(pill.querySelector('ocu-icon')).not.toBeNull();
      expect(words(pill)).toBe(strings['guide.state.done']);
      expect(all(row, 'ocu-button-secondary').map(words)).toEqual([strings['guide.finish.again'], strings['guide.strip.hide']]);
      expect(words(one(host, '.summary'))).toBe(
        [fill(strings['shell.header.as-of'], { date: 'A decision' }), fill(strings['guide.finish.checks'], { n: 2, total: 2 }), strings['guide.finish.rules'], strings['guide.finish.more']].join(' '),
      );
      expect(row.compareDocumentPosition(one(host, '.summary')) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    });

    it('runs the guide again from "Run again": the strip is back at its first step, the focus is on the band, and no call is made', async () => {
      const fetcher = vi.fn();
      vi.stubGlobal('fetch', fetcher);
      const { fixture, host, guide } = await finished();
      document.body.append(host);
      one(host, '.row ocu-button-secondary button').click();
      await refresh(fixture);
      expect(guide.done()).toEqual({});
      expect(host.querySelector('.summary')).toBeNull();
      expect(one(host, 'li.step').getAttribute('aria-current')).toBe('step');
      expect(document.activeElement).toBe(one(host, '.band'));
      expect(one(host, '.band').getAttribute('tabindex')).toBe('-1');
      expect(fetcher).not.toHaveBeenCalled();
      host.remove();
    });

    it('leaves a finish line whose key is not in the catalog out of the paragraph, with no stray space (QA)', async () => {
      const { fixture, host, guide } = await build([step(1, { finish: () => [{ key: 'shell.frame.narrow' }, { key: 'no.such.key' as StringKey }] })]);
      guide.report('e1');
      await refresh(fixture);
      expect(words(one(host, '.summary'))).toBe([strings['shell.frame.narrow'], strings['guide.finish.rules'], strings['guide.finish.more']].join(' '));
      expect(one(host, '.summary').textContent, 'one space between sentences, none doubled').toBe([strings['shell.frame.narrow'], strings['guide.finish.rules'], strings['guide.finish.more']].join(' '));
    });

    it('says the Part 2 sentence in the paragraph when no done step has a finish line', async () => {
      const { fixture, host, guide } = await build([step(5, { opens: '/zz/5', task: 1 })]);
      guide.report('e5', { compared: false, matches: false });
      await refresh(fixture);
      expect(words(one(host, '.summary'))).toBe([strings['guide.finish.part-two'], fill(strings['guide.finish.other-data'], { total: 1 }), strings['guide.finish.rules'], strings['guide.finish.more']].join(' '));
    });
  });
});

describe('the sign-in', () => {
  it('shows no strip and no switch while the tab holds no token', async () => {
    TestBed.configureTestingModule({ providers: [provideRouter([], withHashLocation()), provideGuide(), { provide: GUIDE_STEPS, useValue: route() }] });
    TestBed.inject(Session).status.set(status(1, ['zz']));
    const fixture = TestBed.createComponent(RootComponent);
    fixture.detectChanges();
    await fixture.whenStable();
    const host = fixture.nativeElement as HTMLElement;
    expect(host.querySelector('ocu-sign-in')).not.toBeNull();
    expect(host.querySelector('ocu-guide-strip, ocu-guide-switch, section.guide, header')).toBeNull();
    const parts = TestBed.inject(FRAME_PARTS);
    expect(parts.guideStrip).toBe(GuideStripComponent);
    expect(parts.guideSwitch).toBe(GuideSwitchComponent);
  });
});

describe('the production providers', () => {
  it('give the frame the guide\'s switch and strip and start the Guide with the app', () => {
    TestBed.configureTestingModule({ providers: [...appConfig.providers, { provide: GUIDE_STEPS, useValue: route() }] });
    const parts = TestBed.inject(FRAME_PARTS);
    expect(parts.guideSwitch).toBe(GuideSwitchComponent);
    expect(parts.guideStrip).toBe(GuideStripComponent);
    const frame = TestBed.inject(Frame);
    expect(frame.guidePresent()).toBe(true);
    TestBed.tick();
    expect(frame.guidePresent(), 'the started Guide finds no listed feature and no step is present').toBe(false);
  });
});
