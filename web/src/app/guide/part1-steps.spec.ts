import { WritableSignal, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { DecisionList, DecisionRow, Strip } from '../../generated/api';
import { guideSteps } from '../../generated/areas';
import { StringKey, strings } from '../../generated/strings';
import { confirmAnswers, decisionLists, pressAnswers, readContract, stripAnswers } from '../../../tools/contract-examples.mjs';
import { DecisionListAnswer } from '../decisions/decision-list-answer';
import { formatInstant } from '../shell/clock-time';
import { Frame } from '../shell/frame';
import { NEXT_STEP_UID } from '../shell/next-step';
import { ScrollKeeper } from '../shell/scroll-keeper';
import { Session } from '../shell/session';
import { ShellApi } from '../shell/shell-api';
import { fill } from '../shell/text.pipe';
import { VersionedLoad } from '../shell/versioned-load';
import { StripAnswer } from '../strip/strip-answer';
import { GUIDE_EVENT, taskCheckLoaded } from './events';
import { Guide } from './guide-state';
import { GuideStripComponent } from './guide-strip.component';
import { namedItemNow } from './part1-live';
import { NAMED_ITEM_ORDER } from './part1-order';
import { stripSteps } from './steps';

// Tier 1 of Part 1 of the guide: the real `Guide` with the real generated guide files, on the real session and frame, with the status
// set on the session. The answers the screen holds are published on the root `DecisionListAnswer` and `StripAnswer` as fake loads
// that the test moves; a ShellApi that records every call stands where the API would be, and must stay uncalled: the guide reads
// answers that the screen holds and loads nothing. Titles and uids come from the contract's fixtures. Words are read from the
// generated strings, never typed.

const lists = decisionLists(readContract('decisions'));
const strips = stripAnswers(readContract('strip'));
const FEATURES = [...new Set([...guideSteps.map((step) => step.feature), 'decisions', 'strip', 'log', ...NAMED_ITEM_ORDER])];

const rowsOf = (list: DecisionList): DecisionRow[] => list.groups.flatMap((group) => group.decisions);
const stopBuying = rowsOf(lists.mustShip.data).find((row) => row.uid.startsWith('stop-buying__')) as DecisionRow;
const shippingRule = rowsOf(lists.mustShip.data).find((row) => row.uid.startsWith('shipping-rule__')) as DecisionRow;
const shortToday = rowsOf(lists.fullPlan.data).find((row) => row.uid.startsWith('short-today__')) as DecisionRow;
const expiredJob = strips.mustShip.data.jobs[0];

const listOf = (...rows: DecisionRow[]): DecisionList => ({ ...structuredClone(lists.mustShip.data), groups: [{ id: 'this-week', name: 'This week', decisions: structuredClone(rows) }] });
const stripOf = (...jobs: Strip['jobs']): Strip => ({ ...structuredClone(strips.mustShip.data), jobs: structuredClone([...jobs, strips.mustShip.data.jobs[1]]) });
const mustShipList = (): DecisionList => structuredClone(lists.mustShip.data);
const mustShipStrip = (): Strip => structuredClone(strips.mustShip.data);

const status = (features: readonly string[], extra: Record<string, unknown> = {}) => ({
  asOf: '2026-12-11',
  asOfText: 'Friday, December 11, 2026',
  dataset: 'd',
  stateVersion: '1-0',
  data: { stateVersion: '1-0', capturedAt: '2026-12-11T14:00:00Z', resetNumber: 1, restoredAt: null, startsFreshAt: null, changesStopped: false, serverTime: '2026-12-11T15:00:00Z', features: [...features], ...extra },
});

interface Fake<T> extends VersionedLoad<T> {
  readonly state: WritableSignal<'loading' | 'failed' | 'ready'>;
  readonly value: WritableSignal<T | undefined>;
}
const fake = <T>(value: T | undefined, state: 'loading' | 'failed' | 'ready' = 'ready'): Fake<T> => ({ state: signal(state), value: signal(value), reload: vi.fn(() => Promise.resolve()) });

const apiCalls: string[] = [];
const keeper = { toHome: vi.fn(() => Promise.resolve()) };

interface Started {
  guide: Guide;
  session: Session;
  marker: WritableSignal<string | null>;
  list: Fake<DecisionList>;
  strip: Fake<Strip>;
}

/** Starts the real guide with the real generated steps; the list and the strip are on screen with these answers unless they are null. */
function start(features: readonly string[] = FEATURES, list: DecisionList | null = mustShipList(), strip: Strip | null = mustShipStrip()): Started {
  TestBed.configureTestingModule({
    providers: [
      provideRouter([], withHashLocation()),
      { provide: ScrollKeeper, useValue: keeper },
      { provide: ShellApi, useValue: new Proxy({}, { get: (_, name) => () => { apiCalls.push(String(name)); return Promise.reject(new Error('no call')); } }) },
    ],
  });
  const session = TestBed.inject(Session);
  session.status.set(status(features));
  const guide = TestBed.inject(Guide);
  // A step done in an earlier test stays in the stored progress; each test starts with none.
  guide.runAgain();
  const listLoad = fake<DecisionList>(list ?? undefined);
  const stripLoad = fake<Strip>(strip ?? undefined);
  if (list !== null) TestBed.inject(DecisionListAnswer).current.set(listLoad);
  if (strip !== null) TestBed.inject(StripAnswer).current.set(stripLoad);
  TestBed.tick();
  return { guide, session, marker: TestBed.inject(NEXT_STEP_UID), list: listLoad, strip: stripLoad };
}

const flush = (): void => TestBed.tick();
const lineKey = (guide: Guide): StringKey | undefined => guide.nextLine()?.key;
const titleOf = (guide: Guide): unknown => guide.nextLine()?.params?.['title'];
const doneIds = (guide: Guide): string[] => Object.keys(guide.done()).sort();
const opened = (row: DecisionRow, hasNotes = true) => ({ uid: row.uid, title: row.title, state: 'open', hasNotes });
const pressed = (row: DecisionRow) => ({ uid: row.uid, title: row.title, option: 'cancel' });
const confirmed = { uid: expiredJob.uid, title: expiredJob.title, rowsOpen: false };
const IDS = ['try-open', 'try-read', 'try-approve', 'try-log'] as const;

beforeEach(() => {
  apiCalls.length = 0;
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('Part 1 guide files', () => {
  const part1 = stripStepsOf();

  function stripStepsOf() {
    return stripSteps(guideSteps, FEATURES).filter((step) => step.number <= 4);
  }

  it('are four steps, with their labels, in order', () => {
    expect(part1.map((step) => [step.number, step.label])).toEqual([
      [1, 'guide-part-one.open.label'],
      [2, 'guide-part-one.read.label'],
      [3, 'guide-part-one.approve.label'],
      [4, 'guide-part-one.log.label'],
    ]);
    expect(part1.map((step) => step.id)).toEqual([...IDS]);
  });

  it('give steps 1 to 3 no view to open, and step 4 the decision log', () => {
    expect(part1.map((step) => step.opens)).toEqual([undefined, undefined, undefined, '/log']);
  });

  it('keep every Next text but step 1\'s within 45 characters', () => {
    // The two "nothing open" lines and the finish sentences are the stated exceptions, with step 1's lines.
    const keys = Object.keys(strings).filter(
      (key) => key.startsWith('guide-part-one.') && !/^guide-part-one\.(open|nothing|finish)\./.test(key) && !key.endsWith('.label'),
    );
    expect(keys.length).toBeGreaterThanOrEqual(5);
    for (const key of keys) expect(strings[key as StringKey].length, key).toBeLessThanOrEqual(45);
    for (const step of part1.slice(1)) expect(strings[step['next'] as StringKey].length).toBeLessThanOrEqual(45);
  });

  it('quote no figure (DW-447): no text of Part 1 holds a dollar sign or a digit', () => {
    for (const key of Object.keys(strings).filter((name) => name.startsWith('guide-part-one.'))) expect(strings[key as StringKey], key).not.toMatch(/[$0-9]/);
  });
});

describe('step 1: the item to open', () => {
  it('on a fresh list shows the Fixed first line and marks the stop buying row', () => {
    const { guide, marker } = start();
    expect(guide.current()?.id).toBe('try-open');
    expect(lineKey(guide)).toBe('guide-part-one.open.first');
    expect(marker()).toBe(stopBuying.uid);
  });

  it('names a later decision with its served title and marks its row', () => {
    const { guide, marker } = start(FEATURES, listOf(shortToday, shippingRule), mustShipStrip());
    expect(lineKey(guide)).toBe('guide-part-one.open.decision');
    expect(titleOf(guide)).toBe(shortToday.title);
    expect(marker()).toBe(shortToday.uid);
  });

  it('names a job with its served title when no decision of the first places is open', () => {
    const { guide, marker } = start(FEATURES, listOf(), stripOf(expiredJob));
    expect(lineKey(guide)).toBe('guide-part-one.open.job');
    expect(titleOf(guide)).toBe(expiredJob.title);
    expect(marker()).toBe(expiredJob.uid);
  });

  it('never names a failed row, a confirmed job, a failed job, a job that does not confirm or the pack-first list', () => {
    const failed = { ...stopBuying, state: 'failed' as const };
    const { guide, marker, list, strip } = start(FEATURES, listOf(failed, shippingRule), stripOf({ ...expiredJob, confirm: false }));
    expect(marker()).toBe(shippingRule.uid);
    list.value.set(listOf(failed));
    strip.value.set(stripOf({ ...expiredJob, state: 'confirmed' }));
    flush();
    expect(marker()).toBeNull();
    strip.value.set(stripOf({ ...expiredJob, state: 'failed' }));
    flush();
    expect(marker()).toBeNull();
    // With none of them open, nothing is open: the guide goes on to Part 2 with the local install's line.
    expect(lineKey(guide)).toBe('guide-part-one.nothing.local');
    expect(guide.current()?.number).toBe(5);
  });

  it('skips a kind the status does not list', () => {
    const { marker } = start(FEATURES.filter((feature) => feature !== 'stop-buying' && feature !== 'shipping-rule'), mustShipList(), mustShipStrip());
    expect(marker()).toBe(expiredJob.uid);
    TestBed.resetTestingModule();
    const move = start(FEATURES.filter((feature) => feature !== 'remove-expired-stock'), listOf(), mustShipStrip());
    expect(move.marker()).toBeNull();
  });

  it('shows the file\'s own line, marks nothing and calls no API before any answer', () => {
    const { guide, marker } = start(FEATURES, null, null);
    expect(guide.current()?.id).toBe('try-open');
    expect(lineKey(guide)).toBe('guide-part-one.open.first');
    expect(marker()).toBeNull();
    expect(apiCalls).toEqual([]);
  });

  it('has no current step, marks nothing and calls no API before sign-in', () => {
    TestBed.configureTestingModule({
      providers: [
        provideRouter([], withHashLocation()),
        { provide: ScrollKeeper, useValue: keeper },
        { provide: ShellApi, useValue: new Proxy({}, { get: (_, name) => () => { apiCalls.push(String(name)); return Promise.reject(new Error('no call')); } }) },
      ],
    });
    const guide = TestBed.inject(Guide);
    TestBed.tick();
    expect(guide.present()).toBe(false);
    expect(guide.current()).toBeNull();
    expect(TestBed.inject(NEXT_STEP_UID)()).toBeNull();
    expect(apiCalls).toEqual([]);
  });

  it('with the step 2a areas absent has no Part 1 step, reads no answer still published, marks nothing and calls no API', () => {
    const { guide, marker } = start(FEATURES.filter((feature) => !['decisions', 'strip', 'log'].includes(feature)));
    expect(guide.steps().filter((step) => step.number <= 4)).toEqual([]);
    expect(guide.current()?.number).toBe(5);
    expect(TestBed.runInInjectionContext(() => namedItemNow())()).toBeUndefined();
    expect(marker()).toBeNull();
    expect(apiCalls).toEqual([]);
  });

  it('keeps the last named item when the list and the strip leave the screen', () => {
    const { guide, marker } = start(FEATURES, listOf(shortToday), mustShipStrip());
    TestBed.inject(DecisionListAnswer).current.set(undefined);
    TestBed.inject(StripAnswer).current.set(undefined);
    flush();
    expect(marker()).toBe(shortToday.uid);
    expect(titleOf(guide)).toBe(shortToday.title);
  });

  it('keeps the last named item while a load is loading, failed, or the only one ready', () => {
    const { guide, marker, list, strip } = start(FEATURES, listOf(shortToday), stripOf());
    strip.state.set('loading');
    list.value.set(mustShipList());
    flush();
    expect(marker()).toBe(shortToday.uid);
    strip.state.set('failed');
    flush();
    expect(marker()).toBe(shortToday.uid);
    expect(titleOf(guide)).toBe(shortToday.title);
    strip.state.set('ready');
    flush();
    expect(marker()).toBe(stopBuying.uid);
  });

  it('moves to the next open item when the named one is no longer open', () => {
    const { guide, marker, list } = start();
    expect(marker()).toBe(stopBuying.uid);
    list.value.set(listOf({ ...stopBuying, state: 'failed' }, shippingRule));
    flush();
    expect(marker()).toBe(expiredJob.uid);
    expect(lineKey(guide)).toBe('guide-part-one.open.job');
    expect(titleOf(guide)).toBe(expiredJob.title);
  });
});

describe('step 2 and step 3 lines', () => {
  it.each([
    ['a decision with notes', { ...opened(stopBuying, true) }, 'guide-part-one.read.notes'],
    ['a decision without notes', { ...opened(stopBuying, false) }, 'guide-part-one.read.reason'],
  ] as const)('step 2 reads %s from step 1\'s record', (_name, detail, key) => {
    const { guide } = start();
    guide.report(GUIDE_EVENT.decisionOpen, detail);
    expect(guide.current()?.id).toBe('try-read');
    expect(lineKey(guide)).toBe(key);
  });

  it('step 2 reads a job from step 1\'s record with no notes flag', () => {
    const { guide } = start();
    guide.report(GUIDE_EVENT.jobRowsOpen, { uid: expiredJob.uid, title: expiredJob.title });
    expect(lineKey(guide)).toBe('guide-part-one.read.job');
  });

  it('step 2 shows its own line while step 1 has no record', () => {
    const { guide } = start();
    guide.report(GUIDE_EVENT.decisionOpen);
    expect(guide.current()?.id).toBe('try-read');
    expect(lineKey(guide)).toBe('guide-part-one.read.notes');
  });

  it('step 3 says Approve after an approve press and Confirm after a confirm press', () => {
    const { guide } = start();
    guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
    guide.report(GUIDE_EVENT.approvePressed, pressed(stopBuying));
    expect(guide.current()?.id).toBe('try-approve');
    expect(lineKey(guide)).toBe('guide-part-one.approve.approve');
    guide.runAgain();
    guide.report(GUIDE_EVENT.jobRowsOpen, { uid: expiredJob.uid, title: expiredJob.title });
    guide.report(GUIDE_EVENT.confirmPressed, confirmed);
    expect(lineKey(guide)).toBe('guide-part-one.approve.confirm');
  });

  it('keeps the line of step 2 and step 3 when the named item is no longer open, and moves the marker', () => {
    const { guide, marker, list, strip } = start();
    strip.value.set(stripOf());
    guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying, true));
    list.value.set(listOf(shippingRule));
    flush();
    expect(lineKey(guide)).toBe('guide-part-one.read.notes');
    expect(marker()).toBe(shippingRule.uid);
    guide.report(GUIDE_EVENT.approvePressed, pressed(stopBuying));
    list.value.set(listOf(shortToday));
    flush();
    expect(lineKey(guide)).toBe('guide-part-one.approve.approve');
    expect(marker()).toBe(shortToday.uid);
  });

  it('goes on to Part 2 when nothing is open, keeps the done steps, and gives the recorded line back when an item opens again: a decision without notes, a job, a Confirm', () => {
    const { guide, marker, list, strip } = start();
    guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying, false));
    list.value.set(listOf());
    strip.value.set(stripOf());
    flush();
    expect(marker()).toBeNull();
    expect(lineKey(guide)).toBe('guide-part-one.nothing.local');
    expect(guide.current()?.number).toBe(5);
    list.value.set(mustShipList());
    strip.value.set(mustShipStrip());
    flush();
    expect(guide.current()?.id).toBe('try-read');
    expect(lineKey(guide)).toBe('guide-part-one.read.reason');
    guide.runAgain();
    guide.report(GUIDE_EVENT.jobRowsOpen, { uid: expiredJob.uid, title: expiredJob.title });
    list.value.set(listOf());
    strip.value.set(stripOf({ ...expiredJob, state: 'confirmed' }));
    flush();
    expect(marker()).toBeNull();
    expect(lineKey(guide)).toBe('guide-part-one.nothing.local');
    list.value.set(mustShipList());
    strip.value.set(mustShipStrip());
    flush();
    expect(lineKey(guide)).toBe('guide-part-one.read.job');
    guide.report(GUIDE_EVENT.confirmPressed, confirmed);
    flush();
    expect(guide.current()?.id).toBe('try-approve');
    expect(lineKey(guide)).toBe('guide-part-one.approve.confirm');
  });
});

describe('done conditions and order', () => {
  it('step 1 is done by a decision open and by job rows open', () => {
    for (const [event, detail] of [[GUIDE_EVENT.decisionOpen, opened(stopBuying)], [GUIDE_EVENT.jobRowsOpen, { uid: expiredJob.uid, title: expiredJob.title }]] as const) {
      const { guide } = start();
      guide.report(event, detail);
      expect(doneIds(guide)).toEqual(['try-open']);
      guide.runAgain();
      TestBed.resetTestingModule();
    }
  });

  it('a confirm press with steps 1 and 2 open completes both together', () => {
    const { guide } = start();
    guide.report(GUIDE_EVENT.confirmPressed, confirmed);
    expect(doneIds(guide)).toEqual(['try-open', 'try-read']);
    expect(guide.current()?.id).toBe('try-approve');
  });

  it('step 2 is done by an approve press, and step 3 by an applied approve or an applied confirm', () => {
    const { guide } = start();
    guide.report(GUIDE_EVENT.approveApplied, { title: 'x' });
    expect(doneIds(guide)).toEqual([]);
    guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
    guide.report(GUIDE_EVENT.approvePressed, pressed(stopBuying));
    expect(doneIds(guide)).toEqual(['try-open', 'try-read']);
    guide.report(GUIDE_EVENT.confirmApplied, { title: 'x' });
    expect(doneIds(guide)).toEqual(['try-approve', 'try-open', 'try-read']);
    expect(guide.current()?.id).toBe('try-log');
  });

  it('the log opening before step 3 completes nothing, and after it completes step 4', () => {
    const { guide } = start();
    guide.report(GUIDE_EVENT.logOpen);
    expect(doneIds(guide)).toEqual([]);
    guide.report(GUIDE_EVENT.confirmPressed, confirmed);
    guide.report(GUIDE_EVENT.logOpen);
    expect(doneIds(guide)).toEqual(['try-open', 'try-read']);
    guide.report(GUIDE_EVENT.approveApplied, { title: 'x' });
    guide.report(GUIDE_EVENT.logOpen);
    expect(doneIds(guide)).toEqual([...IDS].sort());
  });
});

describe('the marker', () => {
  it('names the item at steps 1 to 3 and none at step 4, at a Part 2 step or when the guide is finished', () => {
    const { guide, marker } = start();
    expect(marker()).toBe(stopBuying.uid);
    guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
    flush();
    expect(guide.current()?.number).toBe(2);
    expect(marker()).toBe(stopBuying.uid);
    guide.report(GUIDE_EVENT.approvePressed, pressed(stopBuying));
    flush();
    expect(guide.current()?.number).toBe(3);
    expect(marker()).toBe(stopBuying.uid);
    guide.report(GUIDE_EVENT.approveApplied, { title: 'x' });
    flush();
    expect(guide.current()?.number).toBe(4);
    expect(marker()).toBeNull();
    guide.report(GUIDE_EVENT.logOpen);
    flush();
    expect(guide.current()?.number).toBe(5);
    expect(marker()).toBeNull();
    for (const step of stripSteps(guideSteps, FEATURES).filter((found) => found.number > 4)) guide.report(typeof step.event === 'string' ? step.event : step.event[0]);
    flush();
    expect(guide.finished()).toBe(true);
    expect(marker()).toBeNull();
  });

  it('is back on the stop buying row when the list starts fresh with steps 1 and 2 done, and step 3 is current', () => {
    const { guide, marker, list, strip } = start();
    strip.value.set(stripOf());
    guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
    guide.report(GUIDE_EVENT.approvePressed, pressed(stopBuying));
    list.value.set(listOf(shippingRule));
    flush();
    expect(marker()).toBe(shippingRule.uid);
    list.value.set(mustShipList());
    flush();
    expect(doneIds(guide)).toEqual(['try-open', 'try-read']);
    expect(guide.current()?.id).toBe('try-approve');
    expect(marker()).toBe(stopBuying.uid);
  });
});

describe('the route', () => {
  it('does not finish with Part 2 done and Part 1 at step 2 (F-8 1)', () => {
    const { guide } = start();
    for (const step of stripSteps(guideSteps, FEATURES).filter((found) => found.number > 4)) guide.report(typeof step.event === 'string' ? step.event : step.event[0]);
    guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
    expect(guide.finished()).toBe(false);
    expect(guide.current()?.number).toBe(2);
  });

  it('calls no API in any of it', () => {
    const { guide } = start();
    guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
    guide.report(GUIDE_EVENT.approvePressed, pressed(stopBuying));
    flush();
    expect(apiCalls).toEqual([]);
  });

  it('keeps Part 2\'s events working: a task check loaded reports through the same guide', () => {
    const { guide } = start();
    guide.report(taskCheckLoaded(1), { compared: false });
    expect(doneIds(guide)).toContain('supplier-kpi');
  });
});

describe('the strip with the real Part 1 steps', () => {
  async function build(): Promise<{ fixture: ComponentFixture<GuideStripComponent>; host: HTMLElement; guide: Guide }> {
    const started = start();
    const fixture = TestBed.createComponent(GuideStripComponent);
    fixture.detectChanges();
    await fixture.whenStable();
    return { fixture, host: fixture.nativeElement as HTMLElement, guide: started.guide };
  }
  const refresh = async (fixture: ComponentFixture<unknown>): Promise<void> => {
    TestBed.tick();
    fixture.detectChanges();
    await fixture.whenStable();
  };
  const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();

  it('shows the four labels of Part 1 with no button and no link at steps 1 to 3', async () => {
    const { fixture, host, guide } = await build();
    const part = host.querySelector('.part') as HTMLElement;
    expect(Array.from(part.querySelectorAll('li.step')).map((item) => words(item.querySelector('span:not(.disc):not(.state-words), a') as Element))).toEqual([
      strings['guide-part-one.open.label'],
      strings['guide-part-one.read.label'],
      strings['guide-part-one.approve.label'],
      strings['guide-part-one.log.label'],
    ].map((text) => text));
    expect(strings['guide-part-one.open.label']).toBe('Open a decision');
    expect(words(host.querySelector('.next-words') as Element)).toBe(strings['guide-part-one.open.first']);
    for (const [event, detail] of [[GUIDE_EVENT.decisionOpen, opened(stopBuying)], [GUIDE_EVENT.approvePressed, pressed(stopBuying)]] as const) {
      expect(host.querySelector('.row ocu-button-primary')).toBeNull();
      expect(part.querySelectorAll('li.step:nth-child(-n+3) a').length).toBe(0);
      guide.report(event, detail);
      await refresh(fixture);
    }
    expect(host.querySelector('.row ocu-button-primary')).toBeNull();
    expect(words(host.querySelector('.next-words') as Element)).toBe(strings['guide-part-one.approve.approve']);
  });

  it('gives step 4 "Open it" and a label link to the decision log, and nothing else', async () => {
    const { fixture, host, guide } = await build();
    guide.report(GUIDE_EVENT.confirmPressed, confirmed);
    guide.report(GUIDE_EVENT.confirmApplied, { title: 'x' });
    await refresh(fixture);
    expect(words(host.querySelector('.next-words') as Element)).toBe(strings['guide-part-one.log.next']);
    expect(words(host.querySelector('.row ocu-button-primary') as Element)).toBe(strings['guide.strip.open']);
    const links = Array.from((host.querySelector('.part') as HTMLElement).querySelectorAll('a.opens'));
    expect(links.map(words)).toEqual([strings['guide-part-one.log.label']]);
    expect(links[0].getAttribute('href')).toMatch(/\/log$/);
  });

  it('at step 4 pressing "Open it" or the label only opens the decision log: no API call, no step done, no event reported', async () => {
    const { fixture, host, guide } = await build();
    guide.report(GUIDE_EVENT.confirmPressed, confirmed);
    guide.report(GUIDE_EVENT.confirmApplied, { title: 'x' });
    await refresh(fixture);
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    const report = vi.spyOn(guide, 'report');
    const before = doneIds(guide);
    expect(before).toEqual(['try-approve', 'try-open', 'try-read']);
    (host.querySelector('.row ocu-button-primary button') as HTMLButtonElement).click();
    expect(navigate.mock.calls).toEqual([['/log']]);
    // The label is a link to the same place, and no other control of the strip acts on a decision or a job.
    const label = host.querySelector('.part a.opens') as HTMLAnchorElement;
    expect(label.getAttribute('href')).toMatch(/\/log$/);
    label.click();
    expect(navigate).toHaveBeenCalledTimes(2);
    expect(String(navigate.mock.calls[1][0])).toBe('/log');
    const controls = Array.from(host.querySelectorAll('button, a')).map(words);
    for (const key of ['guide-part-one.approve.label', 'guide-part-one.approve.approve', 'guide-part-one.approve.confirm'] as const) {
      expect(controls.filter((text) => text === strings[key])).toEqual([]);
    }
    await refresh(fixture);
    expect(doneIds(guide)).toEqual(before);
    expect(report).not.toHaveBeenCalled();
    expect(apiCalls).toEqual([]);
  });

  it('keeps every step and the recorded line while changes are stopped, and steps 5 to 8 still link to their checks', async () => {
    const { fixture, host, guide } = await build();
    guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying, false));
    await refresh(fixture);
    TestBed.inject(Session).status.set(status(FEATURES, { changesStopped: true }));
    await refresh(fixture);
    expect(guide.current()?.id).toBe('try-read');
    expect(words(host.querySelector('.next-words') as Element)).toBe(strings['guide-part-one.read.reason']);
    const tasks = guide.steps().filter((step) => step.number >= 5).sort((a, b) => a.number - b.number);
    expect(tasks).toHaveLength(4);
    const partTwo = host.querySelectorAll('.part')[1] as HTMLElement;
    expect(Array.from(partTwo.querySelectorAll('li.step a.opens')).map(words)).toEqual(tasks.map((step) => strings[step.label as StringKey]));
  });

  it('puts the served title into the line of a later place', async () => {
    const started = start(FEATURES, listOf(shortToday), mustShipStrip());
    const fixture = TestBed.createComponent(GuideStripComponent);
    fixture.detectChanges();
    await fixture.whenStable();
    expect(started.guide.current()?.id).toBe('try-open');
    expect(words((fixture.nativeElement as HTMLElement).querySelector('.next-words') as Element)).toBe(fill(strings['guide-part-one.open.decision'], { title: shortToday.title }));
  });
});

describe('nothing open', () => {
  const partTwo = (): ReturnType<typeof stripSteps> => stripSteps(guideSteps, FEATURES).filter((found) => found.number > 4);
  const eventOf = (step: { event: string | readonly string[] }): string => (typeof step.event === 'string' ? step.event : step.event[0]);
  const setDemo = (on: boolean): void => (TestBed.inject(Frame) as unknown as { demoState: { set: (value: boolean) => void } }).demoState.set(on);
  const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
  const refresh = async (fixture: ComponentFixture<unknown>): Promise<void> => {
    TestBed.tick();
    fixture.detectChanges();
    await fixture.whenStable();
  };

  /** Starts the guide with every item of the order settled. */
  const startEmpty = (): Started => start(FEATURES, listOf(), stripOf({ ...expiredJob, state: 'confirmed' }));

  describe('the line', () => {
    it('on a local install is the README line with no field, no marker, and goes on to the first task check', async () => {
      const started = startEmpty();
      const fixture = TestBed.createComponent(GuideStripComponent);
      fixture.detectChanges();
      await fixture.whenStable();
      const host = fixture.nativeElement as HTMLElement;
      expect(words(host.querySelector('.next-words') as Element)).toBe(strings['guide-part-one.nothing.local']);
      expect(started.marker()).toBeNull();
      expect(started.guide.current()?.number).toBe(5);
      expect(doneIds(started.guide)).toEqual([]);
      const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
      (host.querySelector('.row ocu-button-primary button') as HTMLButtonElement).click();
      expect(navigate.mock.calls).toEqual([[partTwo()[0].opens]]);
      expect(apiCalls).toEqual([]);
    });

    it('on an install with no saved copy is the decided line with no word about a reset, and still goes on to the first task check', async () => {
      const started = startEmpty();
      started.session.status.set(status(FEATURES, { capturedAt: null }));
      const fixture = TestBed.createComponent(GuideStripComponent);
      await refresh(fixture);
      const host = fixture.nativeElement as HTMLElement;
      expect(words(host.querySelector('.next-words') as Element)).toBe(strings['guide-part-one.nothing.local-no-reset']);
      expect(words(host.querySelector('.next-words') as Element)).not.toContain('reset');
      expect(started.marker()).toBeNull();
      expect(started.guide.current()?.number).toBe(5);
      started.session.status.set(status(FEATURES));
      await refresh(fixture);
      expect(words(host.querySelector('.next-words') as Element)).toBe(strings['guide-part-one.nothing.local']);
    });

    it('on the demo is the decided line, then the "Demo resets" field with the status\'s time, or "10 minutes after a change"', async () => {
      const started = startEmpty();
      setDemo(true);
      const fixture = TestBed.createComponent(GuideStripComponent);
      await refresh(fixture);
      const host = fixture.nativeElement as HTMLElement;
      const label = strings['shell.header.starts-fresh'];
      expect(words(host.querySelector('.next-words') as Element)).toBe(`${strings['guide-part-one.nothing.demo']} ${label} ${strings['shell.header.not-due']}`);
      started.session.status.set(status(FEATURES, { startsFreshAt: '2026-12-11T15:19:00Z' }));
      await refresh(fixture);
      const time = formatInstant('2026-12-11T15:19:00Z', 'time') ?? 'no text';
      expect(words(host.querySelector('.next-words') as Element)).toBe(`${strings['guide-part-one.nothing.demo']} ${label} ${time}`);
      expect(started.marker()).toBeNull();
      expect(started.guide.current()?.number).toBe(5);
    });

    it('is not shown before any answer, and not while an item is open', () => {
      const none = start(FEATURES, null, null);
      expect(none.guide.nextLine()?.key).toBe('guide-part-one.open.first');
      TestBed.resetTestingModule();
      const open = start();
      expect(open.guide.nextLine()?.key).toBe('guide-part-one.open.first');
    });

    it('is not shown before the second answer is in: only one of the two loads is ready', () => {
      const { guide, list, strip } = start();
      strip.state.set('loading');
      list.value.set(listOf());
      flush();
      expect(lineKey(guide)).toBe('guide-part-one.open.first');
    });
  });

  describe('the route', () => {
    it('keeps the done Part 1 steps while the steps of Part 2 are done in any order, and the current step is the first Part 2 step not done', () => {
      const { guide, list, strip } = start();
      guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
      guide.report(GUIDE_EVENT.approvePressed, pressed(stopBuying));
      list.value.set(listOf());
      strip.value.set(stripOf());
      flush();
      const steps = partTwo();
      expect(guide.current()?.id).toBe(steps[0].id);
      for (const step of [steps[2], steps[0], steps[3]]) {
        guide.report(eventOf(step));
        flush();
        expect(doneIds(guide).filter((id) => IDS.includes(id as (typeof IDS)[number]))).toEqual(['try-open', 'try-read']);
        expect(guide.current()?.id).toBe(steps.find((found) => !Object.hasOwn(guide.done(), found.id))?.id);
        expect(lineKey(guide)).toBe('guide-part-one.nothing.local');
      }
    });

    it('goes on from the reached step when an item opens again: step 2, with the marker on the named item', () => {
      const { guide, marker, list, strip } = start();
      guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying, true));
      strip.value.set(stripOf());
      list.value.set(listOf());
      flush();
      expect(guide.current()?.number).toBe(5);
      expect(marker()).toBeNull();
      list.value.set(listOf(shortToday));
      flush();
      expect(guide.current()?.id).toBe('try-read');
      expect(lineKey(guide)).toBe('guide-part-one.read.notes');
      expect(marker()).toBe(shortToday.uid);
    });

    it('goes on from step 1 when an item opens again, with the item\'s own line', () => {
      const { guide, marker, list, strip } = start();
      strip.value.set(stripOf());
      list.value.set(listOf());
      flush();
      expect(guide.current()?.number).toBe(5);
      list.value.set(listOf(shortToday));
      flush();
      expect(guide.current()?.id).toBe('try-open');
      expect(lineKey(guide)).toBe('guide-part-one.open.decision');
      expect(titleOf(guide)).toBe(shortToday.title);
      expect(marker()).toBe(shortToday.uid);
    });

    it('does not wait at step 4: after step 3 the log step is current with its line and "Open it"', async () => {
      const started = startEmpty();
      started.guide.report(GUIDE_EVENT.confirmPressed, confirmed);
      started.guide.report(GUIDE_EVENT.confirmApplied, { title: 'x' });
      const fixture = TestBed.createComponent(GuideStripComponent);
      await refresh(fixture);
      const host = fixture.nativeElement as HTMLElement;
      expect(started.guide.current()?.id).toBe('try-log');
      expect(started.guide.finished()).toBe(false);
      expect(words(host.querySelector('.next-words') as Element)).toBe(strings['guide-part-one.log.next']);
      expect(host.querySelector('.row ocu-button-primary')).not.toBeNull();
    });

    it('stays on its step and names stop buying again when the list starts fresh on the route', () => {
      const { guide, marker, list, strip, session } = start();
      strip.value.set(stripOf());
      guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
      list.value.set(listOf(shippingRule));
      flush();
      expect(marker()).toBe(shippingRule.uid);
      session.status.set(status(FEATURES, { resetNumber: 2 }));
      flush();
      expect(guide.current()?.id).toBe('try-read');
      expect(marker()).toBe(shippingRule.uid);
      list.value.set(mustShipList());
      flush();
      expect(guide.current()?.id).toBe('try-read');
      expect(doneIds(guide)).toEqual(['try-open']);
      expect(marker()).toBe(stopBuying.uid);
    });

    it('drops a kept "nothing open" when the list starts fresh while the answers are off the screen, and goes on at its step', () => {
      const { guide, marker, session } = start(FEATURES, listOf(), stripOf());
      expect(lineKey(guide)).toBe('guide-part-one.nothing.local');
      TestBed.inject(DecisionListAnswer).current.set(undefined);
      TestBed.inject(StripAnswer).current.set(undefined);
      flush();
      expect(lineKey(guide)).toBe('guide-part-one.nothing.local');
      expect(guide.current()?.number).toBe(5);
      session.status.set(status(FEATURES, { resetNumber: 2 }));
      flush();
      expect(guide.current()?.id).toBe('try-open');
      expect(lineKey(guide)).toBe('guide-part-one.open.first');
      expect(marker()).toBeNull();
      TestBed.inject(DecisionListAnswer).current.set(fake<DecisionList>(mustShipList()));
      TestBed.inject(StripAnswer).current.set(fake<Strip>(mustShipStrip()));
      flush();
      expect(marker()).toBe(stopBuying.uid);
      expect(apiCalls).toEqual([]);
    });

    it('drops a kept item when the list starts fresh while the answers are off the screen: step 1 names stop buying with its own line', () => {
      const { guide, marker, session } = start(FEATURES, listOf(shortToday), stripOf());
      TestBed.inject(DecisionListAnswer).current.set(undefined);
      TestBed.inject(StripAnswer).current.set(undefined);
      flush();
      expect(marker()).toBe(shortToday.uid);
      expect(titleOf(guide)).toBe(shortToday.title);
      session.status.set(status(FEATURES, { resetNumber: 2 }));
      flush();
      expect(guide.current()?.id).toBe('try-open');
      expect(lineKey(guide)).toBe('guide-part-one.open.first');
      expect(marker()).toBeNull();
      TestBed.inject(DecisionListAnswer).current.set(fake<DecisionList>(mustShipList()));
      TestBed.inject(StripAnswer).current.set(fake<Strip>(mustShipStrip()));
      flush();
      expect(marker()).toBe(stopBuying.uid);
      expect(apiCalls).toEqual([]);
    });

    it('clears nothing of the progress on nothing open or on a fresh list', () => {
      const { guide, list, strip, session } = start();
      strip.value.set(stripOf());
      guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
      list.value.set(listOf());
      flush();
      session.status.set(status(FEATURES, { resetNumber: 2 }));
      flush();
      expect(doneIds(guide)).toEqual(['try-open']);
    });
  });

  describe('the finish', () => {
    const words2 = (host: HTMLElement): string => words(host.querySelector('.summary') as Element);
    const presses = pressAnswers(readContract('decisions'));
    const confirms = confirmAnswers(readContract('strip'));

    it('shows for Part 2 alone when Part 2 is done with nothing open, Part 1 at step 1, 2 or 3', async () => {
      for (const reached of [0, 1, 2]) {
        const { guide, list, strip } = start();
        if (reached >= 1) guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
        if (reached >= 2) guide.report(GUIDE_EVENT.approvePressed, pressed(stopBuying));
        expect(doneIds(guide), `reached ${reached}`).toEqual(IDS.slice(0, reached).sort());
        strip.value.set(stripOf());
        list.value.set(listOf());
        flush();
        expect(guide.finished()).toBe(false);
        for (const step of partTwo()) guide.report(eventOf(step), { compared: true, matches: true });
        flush();
        expect(guide.finished()).toBe(true);
        const fixture = TestBed.createComponent(GuideStripComponent);
        await refresh(fixture);
        const summary = words2(fixture.nativeElement as HTMLElement);
        expect(summary.startsWith(strings['guide.finish.part-two'])).toBe(true);
        expect(summary).not.toContain('You approved');
        expect(summary).not.toContain('You confirmed');
        fixture.destroy();
        TestBed.resetTestingModule();
      }
    });

    it('states the rules sentence once after all eight steps, with the Approve the screen reported', async () => {
      const { guide } = start();
      const first = (presses.applied as { data: { effect: { name: string; before: { text: string }; after: { text: string } }[]; sentence: string } }).data;
      guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
      guide.report(GUIDE_EVENT.approvePressed, pressed(stopBuying));
      guide.report(GUIDE_EVENT.approveApplied, {
        uid: stopBuying.uid,
        title: stopBuying.title,
        action: 'approve',
        leaveAsIs: false,
        sentence: first.sentence,
        figure: first.effect[0].name,
        before: first.effect[0].before.text,
        after: first.effect[0].after.text,
      });
      guide.report(GUIDE_EVENT.logOpen);
      for (const step of partTwo()) guide.report(eventOf(step), { compared: true, matches: true });
      flush();
      const fixture = TestBed.createComponent(GuideStripComponent);
      await refresh(fixture);
      const summary = words2(fixture.nativeElement as HTMLElement);
      expect(guide.finished()).toBe(true);
      expect(summary.startsWith(`You approved "${stopBuying.title}". ${first.effect[0].name} went from ${first.effect[0].before.text} to ${first.effect[0].after.text}. ${strings['guide-part-one.finish.log-choice']}`)).toBe(true);
      expect(summary.split(strings['guide.finish.rules']).length - 1).toBe(1);
      expect(summary).not.toContain(strings['guide.finish.part-two']);
    });

    it('gives the fresh-list sentence for a Confirm when the reset number has moved since it', async () => {
      const { guide, session } = start();
      const data = (confirms.withMoved as { data: { sentence: string; effect: { name: string; before: { text: string }; after: { text: string } }[] } }).data;
      guide.report(GUIDE_EVENT.confirmPressed, confirmed);
      guide.report(GUIDE_EVENT.confirmApplied, {
        uid: expiredJob.uid,
        title: expiredJob.title,
        action: 'confirm',
        sentence: data.sentence,
        figure: data.effect[0].name,
        before: data.effect[0].before.text,
        after: data.effect[0].after.text,
      });
      guide.report(GUIDE_EVENT.logOpen);
      for (const step of partTwo()) guide.report(eventOf(step), { compared: true, matches: true });
      session.status.set(status(FEATURES, { resetNumber: 2 }));
      flush();
      const fixture = TestBed.createComponent(GuideStripComponent);
      await refresh(fixture);
      const summary = words2(fixture.nativeElement as HTMLElement);
      const figure = `${data.effect[0].name} went from ${data.effect[0].before.text} to ${data.effect[0].after.text}.`;
      expect(summary.startsWith(`You confirmed "${expiredJob.title}". ${figure} ${strings['guide-part-one.finish.fresh']}`)).toBe(true);
      expect(summary).not.toContain(strings['guide-part-one.finish.log-job']);
    });

    it('falls back to the guide\'s sentence for a step 3 record that cannot be read', async () => {
      const { guide } = start();
      guide.report(GUIDE_EVENT.decisionOpen, opened(stopBuying));
      guide.report(GUIDE_EVENT.approvePressed, pressed(stopBuying));
      guide.report(GUIDE_EVENT.approveApplied, { title: 'x' });
      guide.report(GUIDE_EVENT.logOpen);
      for (const step of partTwo()) guide.report(eventOf(step), { compared: true, matches: true });
      flush();
      expect(guide.finish()[0]).toEqual({ key: 'guide.finish.part-two' });
    });
  });
});
