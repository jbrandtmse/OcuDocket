import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ApplicationRef, signal } from '@angular/core';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { DecisionList } from '../../generated/api';
import { homeSlots } from '../../generated/areas';
import { strings } from '../../generated/strings';
import { decisionLists, readContract } from '../../../tools/contract-examples.mjs';
import { area as countArea } from '../decision-count/area';
import { DecisionCountComponent } from '../decision-count/decision-count.component';
import { HOME_SLOT_ORDER, slotsOf } from '../shell/area';
import { Frame } from '../shell/frame';
import { HOME_SLOTS, HomeComponent } from '../shell/home.component';
import { NEXT_STEP_UID } from '../shell/next-step';
import { ShellApi } from '../shell/shell-api';
import { area } from './area';
import { DecisionListAnswer } from './decision-list-answer';
import { DecisionListComponent } from './decision-list.component';

// Tier 1 of the decision list and the decision count: the two slots, every state of the home view's list, the order of the groups and
// rows, the pills, the none-left message, the failure notice and the one shared load, under jsdom, which applies no component
// stylesheet and runs no native key activation; how it looks, and Enter and Space on a real row, are the gallery's check in Chromium
// (web/components/decision-list.spec.ts). The API and the frame are stubs, and every list is a contract example or a spread of one,
// read from contract/decisions.json by web/tools/contract-examples.mjs. The API's texts are pinned as served; the catalog's words are
// read from the generated strings.

const lists = decisionLists(readContract('decisions'));
type Served = { data: DecisionList };
const served = (name: keyof typeof lists): Served => structuredClone(lists[name]);

interface Stubs {
  frame: {
    version: ReturnType<typeof signal<string | null>>;
    features: ReturnType<typeof signal<readonly string[]>>;
    guideOn: ReturnType<typeof signal<boolean>>;
    demo: ReturnType<typeof signal<boolean>>;
    savedCopy: ReturnType<typeof signal<boolean>>;
  };
  listDecisions: ReturnType<typeof vi.fn>;
  navigate: ReturnType<typeof vi.spyOn>;
}

const stubs = {
  frame: { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['decisions']), guideOn: signal(true), demo: signal(false), savedCopy: signal(true) },
  listDecisions: vi.fn(),
} as Stubs;

beforeEach(() => {
  stubs.frame.version.set('1-0');
  stubs.frame.features.set(['decisions']);
  stubs.frame.guideOn.set(true);
  stubs.frame.demo.set(false);
  stubs.frame.savedCopy.set(true);
  stubs.listDecisions.mockReset();
  TestBed.configureTestingModule({
    providers: [
      provideRouter([], withHashLocation()),
      { provide: Frame, useValue: stubs.frame },
      { provide: ShellApi, useValue: { listDecisions: stubs.listDecisions } },
      { provide: HOME_SLOTS, useValue: [...slotsOf('decision-count', countArea), ...slotsOf('decisions', area)] },
    ],
  });
  stubs.navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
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

async function homeWith(list: Served): Promise<{ fixture: ComponentFixture<HomeComponent>; host: HTMLElement }> {
  stubs.listDecisions.mockImplementation(() => Promise.resolve(structuredClone(list)));
  const fixture = TestBed.createComponent(HomeComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

function deferred<T>(): { promise: Promise<T>; resolve: (value: T) => void } {
  let resolve!: (value: T) => void;
  const promise = new Promise<T>((done) => {
    resolve = done;
  });
  return { promise, resolve };
}

const groupNames = (host: HTMLElement): string[] => all(host, 'ocu-deadline-group h2').map(words);
const rowTitles = (root: ParentNode): string[] => all(root, 'ocu-decision-row .title .text').map(words);
const rowOf = (host: HTMLElement, title: string): HTMLElement => {
  const found = all(host, 'ocu-decision-row').find((row) => words(one(row, '.title .text')) === title);
  if (!found) throw new Error(`no row ${title}`);
  return found;
};

describe('the decision areas', () => {
  it('are the decisions feature, the count in slot 10 and the list in slot 20, and the generated home slots hold both', () => {
    expect(area.feature).toBe('decisions');
    expect(area.slot?.order).toBe(HOME_SLOT_ORDER.decisionList);
    expect(countArea.feature).toBe('decisions');
    expect(countArea.slot?.order).toBe(HOME_SLOT_ORDER.decisionCount);
    expect([HOME_SLOT_ORDER.decisionCount, HOME_SLOT_ORDER.decisionList]).toEqual([10, 20]);
    const found = homeSlots.filter((slot) => slot.feature === 'decisions').map((slot) => [slot.folder, slot.order]);
    expect(found).toEqual([
      ['decision-count', 10],
      ['decisions', 20],
    ]);
  });

  it('say their fixed words with the catalog: none-left on a local install is the contract\'s sentence, the hidden one drops its last sentence, the demo one points to the header', () => {
    const local = strings['decision-list.none-left.local'];
    expect(local).toBe(lists.noneLeft.data.noneLeft);
    expect(strings['decision-list.none-left.local-hidden']).toBe(local.replace(' The README says how to reset.', ''));
    expect(strings['decision-list.none-left.demo']).toBe('No decision is left. Everything on the list has been decided. The list starts fresh by itself, at the time shown at the top of this screen.');
  });
});

describe('the home view with the decision slots', () => {
  it('renders the count above the list, above nothing else, from one GET of the list', async () => {
    const { host } = await homeWith(served('mustShip'));
    const order = all(host, 'ocu-decision-count, ocu-decision-list').map((element) => element.tagName.toLowerCase());
    expect(order).toEqual(['ocu-decision-count', 'ocu-decision-list']);
    expect(stubs.listDecisions).toHaveBeenCalledTimes(1);
  });

  it('puts no element in the home view while the status does not list the feature, and both once it does', async () => {
    stubs.frame.features.set([]);
    const { fixture, host } = await homeWith(served('mustShip'));
    expect(host.querySelector('ocu-decision-count')).toBeNull();
    expect(host.querySelector('ocu-decision-list')).toBeNull();
    expect(stubs.listDecisions).not.toHaveBeenCalled();
    stubs.frame.features.set(['decisions']);
    await settle(fixture);
    expect(all(host, 'ocu-decision-count')).toHaveLength(1);
    expect(all(host, 'ocu-decision-list')).toHaveLength(1);
    expect(stubs.listDecisions).toHaveBeenCalledTimes(1);
  });

  it('drops both slots again, and clears the shared load, when the feature leaves the status', async () => {
    const { fixture, host } = await homeWith(served('mustShip'));
    stubs.frame.features.set([]);
    await settle(fixture);
    expect(host.querySelector('ocu-decision-count')).toBeNull();
    expect(host.querySelector('ocu-decision-list')).toBeNull();
    expect(TestBed.inject(DecisionListAnswer).current()).toBeUndefined();
  });
});

describe('the first load', () => {
  it('shows the loading line in the list slot and nothing in the count slot until the answer comes', async () => {
    const pending = deferred<Served>();
    stubs.listDecisions.mockReturnValue(pending.promise);
    const fixture = TestBed.createComponent(HomeComponent);
    // The list holds the app unstable while its first load is under way, so the wait is a turn of the clock, not whenStable.
    await new Promise((done) => setTimeout(done, 0));
    fixture.detectChanges();
    const host = fixture.nativeElement as HTMLElement;
    expect(words(one(host, 'ocu-decision-list'))).toBe(strings['shell.frame.loading']);
    expect(all(host, 'ocu-decision-list ocu-progress-line')).toHaveLength(1);
    expect(Array.from(one(host, 'ocu-decision-count').querySelectorAll('*'), (node) => node.tagName.toLowerCase())).toEqual(['ocu-status']);
    expect(words(one(host, 'ocu-decision-count'))).toBe('');
    pending.resolve(served('mustShip'));
    await settle(fixture);
    expect(all(host, 'ocu-progress-line')).toHaveLength(0);
    expect(words(one(host, 'ocu-decision-count'))).toContain('2 decisions');
  });
});

describe('the list holding the app unstable', () => {
  const stable = (): { now: () => boolean } => {
    let value = true;
    TestBed.inject(ApplicationRef).isStable.subscribe((next) => (value = next));
    return { now: () => value };
  };

  it('is not stable while the first load is under way, and is stable once the answer is in', async () => {
    const pending = deferred<Served>();
    stubs.listDecisions.mockReturnValue(pending.promise);
    const fixture = TestBed.createComponent(HomeComponent);
    const app = stable();
    await new Promise((done) => setTimeout(done, 0));
    expect(app.now()).toBe(false);
    pending.resolve(served('mustShip'));
    await settle(fixture);
    expect(app.now()).toBe(true);
  });

  it('is stable again after a failed first load', async () => {
    const pending = deferred<Served>();
    stubs.listDecisions.mockReturnValue(pending.promise.then(() => Promise.reject(new Error('refused'))));
    const fixture = TestBed.createComponent(HomeComponent);
    const app = stable();
    await new Promise((done) => setTimeout(done, 0));
    expect(app.now()).toBe(false);
    pending.resolve(served('mustShip'));
    await settle(fixture);
    expect(app.now()).toBe(true);
  });

  it('is stable again when the list is destroyed while its first load is under way', async () => {
    stubs.listDecisions.mockReturnValue(deferred<Served>().promise);
    const fixture = TestBed.createComponent(HomeComponent);
    const app = stable();
    await new Promise((done) => setTimeout(done, 0));
    expect(app.now()).toBe(false);
    fixture.destroy();
    await new Promise((done) => setTimeout(done, 0));
    expect(app.now()).toBe(true);
  });
});

describe('the must-ship list', () => {
  it('shows the served count with the line, the served Today line, and the groups, rows and labels as served, in the served order', async () => {
    const { host } = await homeWith(served('mustShip'));
    expect(words(one(host, 'ocu-decision-count h1'))).toBe('2 decisions');
    expect(words(one(host, 'ocu-decision-count p'))).toBe(strings['decision-list.count.line']);
    expect(groupNames(host)).toEqual(['Today', 'This week']);
    expect(words(one(host, 'ocu-deadline-group ocu-empty-state'))).toBe('Nothing is due today. 2 decisions are due this week.');
    expect(all(host, 'ocu-deadline-group').map((group) => all(group, 'ocu-decision-row').length)).toEqual([0, 2]);
    expect(rowTitles(host)).toEqual(['Stop buying parts that are already covered', 'Keep or relax the 3-week shipping rule']);
    // The first row is dated December 13 and the second December 12: the screen keeps the served order.
    expect(all(host, 'ocu-decision-row .deadline').map(words)).toEqual(['Sunday, December 13', 'Saturday, December 12']);
    expect(all(host, 'ocu-decision-row .money').map(words)).toEqual(['$343,457.50', '$96,135.00']);
    expect(all(host, 'ocu-decision-row .option span.type-body').map(words)).toEqual(['Cancel 172 purchase order lines', 'Keep the 3-week rule']);
    expect(all(host, 'ocu-decision-row .option-label').map(words)).toEqual([strings['decision-list.row.recommended'], strings['decision-list.row.recommended']]);
  });

  it('gives every heading row the labels "Deadline" and "Money at risk", and shows the clock of "Today" muted while it holds nothing', async () => {
    const { host } = await homeWith(served('mustShip'));
    const headings = all(host, 'ocu-deadline-group .heading');
    expect(headings).toHaveLength(2);
    for (const heading of headings) {
      expect(all(heading, '.column').map(words)).toEqual([strings['decision-list.column.deadline'], strings['decision-list.column.money']]);
    }
    expect(all(host, 'ocu-deadline-group .heading ocu-icon')).toHaveLength(1);
    expect(one(host, 'ocu-deadline-group .heading ocu-icon').classList.contains('clock-empty')).toBe(true);
    expect(all(host, 'ocu-deadline-group')[1].querySelector('.heading ocu-icon')).toBeNull();
    expect(all(host, 'ocu-decision-row.today, ocu-decision-row .today')).toHaveLength(0);
  });

  it('renders the groups in the served order even when the API serves them otherwise', async () => {
    const list = served('withLater');
    list.data.groups.reverse();
    const { host } = await homeWith(list);
    expect(groupNames(host)).toEqual(['Later', 'This week', 'Today']);
    // Reversed, the full plan's week is in neither deadline order (December 12, 12, 14, 13), so a sort either way moves a row.
    const plan = served('fullPlan');
    const week = plan.data.groups[1].decisions.reverse();
    const again = await homeWith(plan);
    expect(rowTitles(again.host.querySelectorAll('ocu-deadline-group')[1])).toEqual(week.map((row) => row.title));
  });
});

describe('the full plan', () => {
  it('shows "5 decisions", the orange clock and the due-today mark on the candy canes row alone', async () => {
    const { host } = await homeWith(served('fullPlan'));
    expect(words(one(host, 'ocu-decision-count h1'))).toBe('5 decisions');
    expect(rowTitles(host)).toEqual([
      'Candy canes are short today',
      'Stop buying parts that are already covered',
      'Order the parts that will run short',
      'Move orders away from unreliable suppliers',
      'Keep or relax the 3-week shipping rule',
    ]);
    const icon = one(host, 'ocu-deadline-group .heading ocu-icon');
    expect(icon.classList.contains('clock-empty')).toBe(false);
    expect(host.querySelector('ocu-deadline-group ocu-empty-state')).toBeNull();
    const today = all(host, 'ocu-decision-row .row.today');
    expect(today).toHaveLength(1);
    const deadline = one(today[0], '.deadline');
    expect(words(deadline)).toBe('Today, December 11');
    expect(deadline.classList.contains('type-body-strong')).toBe(true);
    expect(deadline.classList.contains('type-body')).toBe(false);
    expect(words(one(today[0], '.money'))).toBe('$499.90');
    const others = all(host, 'ocu-decision-row .row:not(.today) .deadline');
    expect(others).toHaveLength(4);
    for (const other of others) expect(other.classList.contains('type-body')).toBe(true);
  });
});

describe('a failed row', () => {
  it('shows the served count, not the count of the rows, and a "Failed" pill before the title of the failed row alone', async () => {
    const { host } = await homeWith(served('withFailed'));
    expect(all(host, 'ocu-decision-row')).toHaveLength(2);
    expect(words(one(host, 'ocu-decision-count h1'))).toBe('1 decision');
    const failed = rowOf(host, 'Stop buying parts that are already covered');
    const pill = one(failed, 'ocu-status-pill');
    expect(pill.getAttribute('data-tone')).toBe('warning');
    expect(words(pill)).toBe(strings['decision-list.pill.failed']);
    const title = one(failed, '.title');
    expect(Array.from(title.children).map((child) => child.tagName.toLowerCase())).toEqual(['ocu-status-pill', 'span']);
    expect(words(one(title, '.text'))).toBe('Stop buying parts that are already covered');
    expect(all(host, 'ocu-status-pill')).toHaveLength(1);
  });

  it('still opens', async () => {
    const { host } = await homeWith(served('withFailed'));
    one(rowOf(host, 'Stop buying parts that are already covered'), 'button').click();
    expect(stubs.navigate).toHaveBeenCalledWith('/decisions/stop-buying__all', { state: { title: 'Stop buying parts that are already covered' } });
  });
});

describe('a Later group', () => {
  it('renders after "This week", with the served name', async () => {
    const { host } = await homeWith(served('withLater'));
    expect(groupNames(host)).toEqual(['Today', 'This week', 'Later']);
    expect(all(host, 'ocu-deadline-group').map((group) => all(group, 'ocu-decision-row').length)).toEqual([0, 2, 1]);
    expect(words(one(host, 'ocu-decision-count h1'))).toBe('3 decisions');
  });
});

describe('the "Next step" pill', () => {
  const pillRows = (host: HTMLElement): string[] => all(host, 'ocu-decision-row').filter((row) => row.querySelector('ocu-status-pill') !== null).map((row) => words(one(row, '.title .text')));

  it('shows on the row the marker names, before its title, while the guide is on, and on no other row', async () => {
    TestBed.inject(NEXT_STEP_UID).set('stop-buying__all');
    const { host } = await homeWith(served('mustShip'));
    expect(pillRows(host)).toEqual(['Stop buying parts that are already covered']);
    const pill = one(host, 'ocu-decision-row ocu-status-pill');
    expect(words(pill)).toBe(strings['decision-list.pill.next-step']);
    expect(pill.getAttribute('data-tone')).toBe('guide');
    expect(one(host, 'ocu-decision-row .title').firstElementChild).toBe(pill);
  });

  it('is absent while the guide is hidden, shows again when the guide comes back, and is absent when the marker names no row', async () => {
    const marker = TestBed.inject(NEXT_STEP_UID);
    marker.set('stop-buying__all');
    stubs.frame.guideOn.set(false);
    const { fixture, host } = await homeWith(served('mustShip'));
    expect(pillRows(host)).toEqual([]);
    stubs.frame.guideOn.set(true);
    await settle(fixture);
    expect(pillRows(host)).toHaveLength(1);
    marker.set(null);
    await settle(fixture);
    expect(pillRows(host)).toEqual([]);
    marker.set('no-such-decision');
    await settle(fixture);
    expect(pillRows(host)).toEqual([]);
  });

  it('shows with the Failed pill when the marker names a failed row, the marker first', async () => {
    TestBed.inject(NEXT_STEP_UID).set('stop-buying__all');
    const { host } = await homeWith(served('withFailed'));
    expect(all(rowOf(host, 'Stop buying parts that are already covered'), 'ocu-status-pill').map(words)).toEqual([strings['decision-list.pill.next-step'], strings['decision-list.pill.failed']]);
  });
});

describe('no decision left', () => {
  const noMessage = (host: HTMLElement): void => {
    expect(words(one(host, 'ocu-decision-count h1'))).toBe('No decisions');
    expect(host.querySelector('ocu-deadline-group')).toBeNull();
    expect(host.querySelector('ocu-decision-row')).toBeNull();
  };

  it('on a local install shows the count and one message with the README sentence while the guide is on', async () => {
    const { host } = await homeWith(served('noneLeft'));
    noMessage(host);
    expect(all(host, 'ocu-decision-list ocu-empty-state')).toHaveLength(1);
    expect(words(one(host, 'ocu-decision-list ocu-empty-state'))).toBe('No decision is left. Everything on the list has been decided. The README says how to reset.');
    expect(words(one(host, 'ocu-decision-list'))).toBe('No decision is left. Everything on the list has been decided. The README says how to reset.');
  });

  it('on a local install leaves the last sentence out while the guide is hidden, and puts it back with the guide', async () => {
    stubs.frame.guideOn.set(false);
    const { fixture, host } = await homeWith(served('noneLeft'));
    noMessage(host);
    expect(words(one(host, 'ocu-decision-list'))).toBe('No decision is left. Everything on the list has been decided.');
    stubs.frame.guideOn.set(true);
    await settle(fixture);
    expect(words(one(host, 'ocu-decision-list'))).toContain('The README says how to reset.');
  });

  it('on a local install with no saved copy shows the sentence that names no reset, whether the guide is on or hidden, and puts the README sentence back with a saved copy', async () => {
    stubs.frame.savedCopy.set(false);
    const { fixture, host } = await homeWith(served('noneLeft'));
    noMessage(host);
    expect(strings['decision-list.none-left.local-hidden']).toBe('No decision is left. Everything on the list has been decided.');
    expect(words(one(host, 'ocu-decision-list'))).toBe(strings['decision-list.none-left.local-hidden']);
    expect(words(one(host, 'ocu-decision-list'))).not.toContain('reset');
    stubs.frame.guideOn.set(false);
    await settle(fixture);
    expect(words(one(host, 'ocu-decision-list'))).toBe(strings['decision-list.none-left.local-hidden']);
    stubs.frame.guideOn.set(true);
    stubs.frame.savedCopy.set(true);
    await settle(fixture);
    expect(words(one(host, 'ocu-decision-list'))).toBe(strings['decision-list.none-left.local']);
  });

  it('on the online demo shows the demo sentence, whether the guide is on or hidden', async () => {
    stubs.frame.demo.set(true);
    const demo = 'No decision is left. Everything on the list has been decided. The list starts fresh by itself, at the time shown at the top of this screen.';
    const { fixture, host } = await homeWith(served('noneLeft'));
    noMessage(host);
    expect(words(one(host, 'ocu-decision-list'))).toBe(demo);
    stubs.frame.guideOn.set(false);
    await settle(fixture);
    expect(words(one(host, 'ocu-decision-list'))).toBe(demo);
  });

  it('keeps a failed decision, which is not counted, in its place under the one message, and it still opens', async () => {
    const list = served('noneLeft');
    const week = served('mustShip').data.groups[1];
    list.data.groups.push({ ...week, decisions: [{ ...week.decisions[0], state: 'failed' }] });
    const { host } = await homeWith(list);
    expect(words(one(host, 'ocu-decision-count h1'))).toBe('No decisions');
    expect(all(host, 'ocu-decision-list ocu-empty-state').map(words)).toEqual([strings['decision-list.none-left.local']]);
    expect(Array.from(one(host, 'ocu-decision-list .list').children).map((child) => child.tagName.toLowerCase())).toEqual(['ocu-empty-state', 'ocu-deadline-group']);
    expect(groupNames(host)).toEqual(['This week']);
    const row = rowOf(host, 'Stop buying parts that are already covered');
    expect(words(one(row, 'ocu-status-pill'))).toBe(strings['decision-list.pill.failed']);
    one(row, 'button').click();
    expect(stubs.navigate).toHaveBeenCalledWith('/decisions/stop-buying__all', { state: { title: 'Stop buying parts that are already covered' } });
  });

  it('chooses the message by the install and not by the served sentence', async () => {
    const list = served('noneLeft');
    list.data.noneLeft = 'A served sentence that the screen must not show.';
    const { host } = await homeWith(list);
    expect(words(one(host, 'ocu-decision-list'))).toBe(strings['decision-list.none-left.local']);
  });
});

describe('a load that fails', () => {
  it('shows the failure notice in the list slot and nothing in the count slot, with no decision-log pointer, and "Try again" calls once more and shows the list', async () => {
    stubs.listDecisions.mockRejectedValueOnce(new Error('secret failure detail')).mockImplementation(() => Promise.resolve(served('mustShip')));
    const fixture = TestBed.createComponent(HomeComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(all(host, 'ocu-decision-list ocu-failure-notice')).toHaveLength(1);
    expect(words(one(host, 'ocu-decision-list'))).not.toContain('secret failure detail');
    expect(Array.from(one(host, 'ocu-decision-count').querySelectorAll('*'), (node) => node.tagName.toLowerCase())).toEqual(['ocu-status']);
    expect(host.querySelector('ocu-failure-notice a')).toBeNull();
    expect(host.querySelector('ocu-deadline-group')).toBeNull();
    expect(stubs.listDecisions).toHaveBeenCalledTimes(1);
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(stubs.listDecisions).toHaveBeenCalledTimes(2);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(rowTitles(host)).toHaveLength(2);
    expect(words(one(host, 'ocu-decision-count h1'))).toBe('2 decisions');
  });

  it('takes the count away as well when a later load fails', async () => {
    const { fixture, host } = await homeWith(served('mustShip'));
    stubs.listDecisions.mockRejectedValue(new Error('down'));
    stubs.frame.version.set('1-1');
    await settle(fixture);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(Array.from(one(host, 'ocu-decision-count').querySelectorAll('*'), (node) => node.tagName.toLowerCase())).toEqual(['ocu-status']);
  });
});

describe('the state version', () => {
  it('loads once more when it moves, once for the two slots, and shows the new count and rows', async () => {
    const { fixture, host } = await homeWith(served('mustShip'));
    expect(stubs.listDecisions).toHaveBeenCalledTimes(1);
    stubs.listDecisions.mockImplementation(() => Promise.resolve(served('fullPlan')));
    stubs.frame.version.set('1-1');
    await settle(fixture);
    expect(stubs.listDecisions).toHaveBeenCalledTimes(2);
    expect(words(one(host, 'ocu-decision-count h1'))).toBe('5 decisions');
    expect(all(host, 'ocu-decision-row')).toHaveLength(5);
  });

  it('does not load again for anything else', async () => {
    const { fixture } = await homeWith(served('mustShip'));
    stubs.frame.features.set(['decisions', 'other']);
    stubs.frame.guideOn.set(false);
    await settle(fixture);
    expect(stubs.listDecisions).toHaveBeenCalledTimes(1);
  });
});

describe('a decision row', () => {
  it('is a native button of type "button", one for each served row', async () => {
    const { host } = await homeWith(served('fullPlan'));
    const rows = all(host, 'ocu-decision-row');
    expect(rows).toHaveLength(5);
    for (const row of rows) {
      const buttons = all(row, 'button');
      expect(buttons).toHaveLength(1);
      expect(buttons[0].getAttribute('type')).toBe('button');
      expect(row.querySelector('a')).toBeNull();
      expect(buttons[0].getAttribute('tabindex')).toBeNull();
    }
  });

  it('opens /decisions/<uid> on a click, once, for the row that was clicked', async () => {
    const { host } = await homeWith(served('fullPlan'));
    one(rowOf(host, 'Move orders away from unreliable suppliers'), 'button').click();
    expect(stubs.navigate).toHaveBeenCalledTimes(1);
    expect(stubs.navigate).toHaveBeenCalledWith('/decisions/move-suppliers__all', { state: { title: 'Move orders away from unreliable suppliers' } });
    one(rowOf(host, 'Candy canes are short today'), 'button').click();
    expect(stubs.navigate).toHaveBeenLastCalledWith('/decisions/short-today__candy-canes', { state: { title: 'Candy canes are short today' } });
  });

  it('opens a uid with reserved characters as one encoded address segment', async () => {
    const list = served('mustShip');
    list.data.groups[1].decisions[0].uid = 'a/b c?d#e(f)';
    list.data.groups[1].decisions[0].title = 'Reserved characters';
    const { host } = await homeWith(list);
    one(rowOf(host, 'Reserved characters'), 'button').click();
    expect(stubs.navigate).toHaveBeenCalledWith('/decisions/a%2Fb%20c%3Fd%23e%28f%29', { state: { title: 'Reserved characters' } });
  });

  it('leaves a key to the native button: no key handler of its own stands in the way', async () => {
    const { host } = await homeWith(served('mustShip'));
    const button = one(host, 'ocu-decision-row button');
    // jsdom runs no native activation for a key; the keys are checked on a real row in Chromium. What this pins is that the row
    // is the one element that a browser activates on Enter and Space, and that a key reaches it unhandled.
    for (const key of ['Enter', ' ']) {
      const event = new KeyboardEvent('keydown', { key, bubbles: true, cancelable: true });
      button.dispatchEvent(event);
      expect(event.defaultPrevented, key).toBe(false);
    }
    expect(stubs.navigate).not.toHaveBeenCalled();
  });
});

describe('the shared load', () => {
  it('is published by the list while it is on screen and cleared when it leaves, and the count follows it', async () => {
    stubs.listDecisions.mockImplementation(() => Promise.resolve(served('mustShip')));
    const answer = TestBed.inject(DecisionListAnswer);
    const list = TestBed.createComponent(DecisionListComponent);
    const count = TestBed.createComponent(DecisionCountComponent);
    await settle(list);
    await settle(count);
    expect(answer.current()).toBeDefined();
    expect(words(count.nativeElement as HTMLElement)).toContain('2 decisions');
    expect(stubs.listDecisions).toHaveBeenCalledTimes(1);
    list.destroy();
    expect(answer.current()).toBeUndefined();
    await settle(count);
    expect(words(count.nativeElement as HTMLElement)).toBe('');
  });

  it('is not cleared by an older list that is destroyed after a newer one took its place', async () => {
    stubs.listDecisions.mockImplementation(() => Promise.resolve(served('mustShip')));
    const answer = TestBed.inject(DecisionListAnswer);
    const older = TestBed.createComponent(DecisionListComponent);
    const newer = TestBed.createComponent(DecisionListComponent);
    older.destroy();
    expect(answer.current()).toBeDefined();
    newer.destroy();
    expect(answer.current()).toBeUndefined();
  });

  it('has the count render nothing when no list has published a load', async () => {
    const count = TestBed.createComponent(DecisionCountComponent);
    await settle(count);
    expect(words(count.nativeElement as HTMLElement)).toBe('');
    expect(stubs.listDecisions).not.toHaveBeenCalled();
  });
});
