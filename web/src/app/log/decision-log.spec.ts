import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { exampleOf, readContract } from '../../../tools/contract-examples.mjs';
import type { LogEntry } from '../../generated/api';
import { strings } from '../../generated/strings';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { formatInstant, zoneName } from '../shell/clock-time';
import { Frame } from '../shell/frame';
import { ShellApi } from '../shell/shell-api';
import { DecisionLogComponent } from './decision-log.component';

// Tier 1 of the decision log: the contract's `newest-first` answer, the loading line, the empty sentence, the entries in served order
// with their pills, texts and links, the refetch in place, the reset, the failed reload, and the one guide report of an open, under
// jsdom, which applies no component stylesheet; how the view looks is the browser case's check (web/browser/decision-log.spec.ts).
// The API is a stub with the one call the area makes, the frame and the guide are stubs, and the answer is the contract's own example.

const contract = readContract('log');
const newestFirst = (): LogEntry[] => exampleOf<{ data: LogEntry[] }>(contract, 'listLogEntries', 'newest-first').data;
/** The example with its decision entry (the third) given the Confirm's figures, so that one entry names its decision and has figures. */
const withDecisionFigures = (): LogEntry[] => {
  const data = newestFirst();
  return data.map((entry, index) => (index === 2 ? { ...entry, figures: data[1].figures } : entry));
};

const stubs = {
  frame: { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status', 'log']), guideOn: signal(true) },
  listLogEntries: vi.fn(),
  report: vi.fn(),
};

beforeEach(() => {
  stubs.frame.version.set('1-0');
  stubs.listLogEntries.mockReset();
  stubs.report.mockReset();
  TestBed.configureTestingModule({
    providers: [
      provideRouter([], withHashLocation()),
      { provide: Frame, useValue: stubs.frame },
      { provide: ShellApi, useValue: { listLogEntries: stubs.listLogEntries } },
      { provide: Guide, useValue: { report: stubs.report } },
    ],
  });
});

afterEach(() => {
  vi.useRealTimers();
});

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));
const one = (root: ParentNode, selector: string): HTMLElement => {
  const found = root.querySelector<HTMLElement>(selector);
  if (found === null) throw new Error(`no ${selector}`);
  return found;
};

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
  fixture.detectChanges();
}

async function viewWith(data: LogEntry[]): Promise<{ fixture: ComponentFixture<DecisionLogComponent>; host: HTMLElement }> {
  stubs.listLogEntries.mockImplementation(() => Promise.resolve({ data }));
  const fixture = TestBed.createComponent(DecisionLogComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

const titles = (host: HTMLElement): string[] => all(host, 'ocu-log-entry .title').map(words);

describe('the contract example the view is read against', () => {
  it('holds a settings change, a job, a decision and a failed action, newest first', () => {
    const data = newestFirst();
    expect(data.map((entry) => entry.id)).toEqual(['log-0006', 'log-0005', 'log-0003', 'log-0002']);
    expect(data.map((entry) => entry.result)).toEqual(['done', 'done', 'done', 'not-done']);
    expect(data.map((entry) => entry.decision)).toEqual([null, null, 'shipping-rule__all', null]);
  });
});

describe('ocu-decision-log', () => {
  it('LOADING: stands one progress line with the loading words and no container, under the title and the zone line', async () => {
    stubs.listLogEntries.mockImplementation(() => new Promise(() => undefined));
    const fixture = TestBed.createComponent(DecisionLogComponent);
    // The view holds the app unstable until its first answer, so the wait is a turn of the clock, not whenStable.
    await new Promise((done) => setTimeout(done, 0));
    fixture.detectChanges();
    const host = fixture.nativeElement as HTMLElement;
    expect(all(host, 'ocu-progress-line').map(words)).toEqual(['Loading the decision log\u2026']);
    expect(words(one(host, 'h1'))).toBe('Decision log');
    expect(words(one(host, '.zone'))).toBe(`Times are in your time zone (${zoneName()}).`);
    expect(host.querySelector('.box, ocu-empty-state, ocu-log-entry, ocu-failure-notice')).toBeNull();
    expect(stubs.report).not.toHaveBeenCalled();
  });

  it('takes its words from the catalogs: the title, the loading line, the zone line, the empty sentence and the link', () => {
    expect(strings['log.view.title']).toBe('Decision log');
    expect(strings['log.view.loading']).toBe('Loading the decision log\u2026');
    expect(strings['log.view.zone']).toBe('Times are in your time zone ({zone}).');
    expect(strings['log.view.empty']).toBe('Nothing is on record yet. Each decision you approve and each job you confirm is listed here with its date and time.');
    expect(strings['log.entry.decision']).toBe('See the decision');
  });

  it('names the browser time zone of the current moment, as the shell clock helper names it', async () => {
    const { host } = await viewWith([]);
    expect(zoneName()).toMatch(/^[A-Za-z0-9+:-]+$/);
    expect(words(one(host, '.zone'))).toBe(`Times are in your time zone (${zoneName()}).`);
  });

  it('EMPTY: shows the back link, the title, the zone line and the empty sentence inside the one container, and no entry', async () => {
    const { host } = await viewWith([]);
    expect(words(one(host, 'ocu-back-link'))).toBe(strings['shell.view.home']);
    expect(words(one(host, 'h1'))).toBe('Decision log');
    expect(all(host, '.box')).toHaveLength(1);
    expect(all(host, '.box ocu-empty-state').map(words)).toEqual([strings['log.view.empty']]);
    expect(host.querySelector('ocu-log-entry, ocu-progress-line, ocu-failure-notice')).toBeNull();
  });

  it('ENTRIES: one container with one entry for each served entry in the served order, with no head row and no paging', async () => {
    const { host } = await viewWith(newestFirst());
    expect(all(host, '.box')).toHaveLength(1);
    expect(all(host, '.box > ocu-log-entry')).toHaveLength(4);
    expect(titles(host)).toEqual(newestFirst().map((entry) => entry.title));
    expect(host.querySelector('ocu-empty-state, ocu-progress-line, ocu-failure-notice, thead, th, nav, [role="columnheader"]')).toBeNull();
    expect(host.querySelector('button')).toBeNull();
  });

  it('ENTRIES: the first column is the date and time over the data as-of text; the second is the pill, title, option, effect and by-line as served', async () => {
    const data = newestFirst();
    const { host } = await viewWith(data);
    const rows = all(host, 'ocu-log-entry');
    rows.forEach((row, index) => {
      const entry = data[index];
      expect(words(one(row, '.when .at'))).toBe(formatInstant(entry.at, 'date-time'));
      expect(words(one(row, '.when .at'))).not.toBe('');
      expect(words(one(row, '.when .as-of'))).toBe(`Data as of ${entry.asOfText}`);
      expect(words(one(row, '.head .title'))).toBe(entry.title);
      expect(words(one(row, '.choice'))).toBe(entry.choice);
      expect(words(one(row, '.effect'))).toBe(entry.effect);
      expect(words(one(row, '.by'))).toBe(entry.byLine);
    });
    expect(words(one(rows[0], '.by'))).toBe("By Demo visitor. Channel: Sam's screen.");
  });

  it('ENTRIES: column one stands before column two, and the second column runs pill and title, option, effect, its figure lines when it names its decision and has any, by-line, then the links line', async () => {
    const data = withDecisionFigures();
    expect(data.some((entry) => entry.decision !== null && entry.figures.length > 0)).toBe(true);
    const { host } = await viewWith(data);
    for (const [index, row] of all(host, 'ocu-log-entry').entries()) {
      expect(Array.from(row.children).map((child) => child.className.split(' ')[0])).toEqual(['when', 'what']);
      expect(Array.from(one(row, '.when').children).map((child) => child.className.split(' ')[0])).toEqual(['at', 'as-of']);
      const middle = data[index].decision !== null && data[index].figures.length > 0 ? ['figures'] : [];
      const issue = data[index].result === 'done' && typeof data[index].issueUid === 'string' ? ['issue'] : [];
      expect(Array.from(one(row, '.what').children).map((child) => child.className.split(' ')[0])).toEqual(['head', 'choice', 'effect', ...middle, 'by', ...issue, 'links']);
      expect(Array.from(one(row, '.head').children).map((child) => child.localName)).toEqual(['ocu-status-pill', 'span']);
      expect(Array.from(one(row, '.links').children).at(-1)?.className).toContain('pack-list');
    }
  });

  it('ENTRIES: each entry that names its decision shows each of its served figures under the effect in the form of an option\'s Effect line, and an entry with none, or that names no decision, shows no figure line', async () => {
    const data = withDecisionFigures();
    const { host } = await viewWith(data);
    const rows = all(host, 'ocu-log-entry');
    const shownFigures = data.map((entry) => (entry.decision !== null ? entry.figures : []));
    rows.forEach((row, index) => {
      const lines = all(row, '.figures .shown').map(words);
      expect(lines).toEqual(shownFigures[index].map((line) => `${line.name}: ${line.before.text} \u2192 ${line.after.text}`));
      expect(all(row, '.figures .spoken').map(words)).toEqual(shownFigures[index].map((line) => `${line.name}: from ${line.before.text} to ${line.after.text}`));
      expect(all(row, '.figures').length).toBe(shownFigures[index].length > 0 ? 1 : 0);
    });
    expect(rows.map((row) => all(row, '.figures .shown').length)).toEqual(shownFigures.map((figures) => figures.length));
    expect(shownFigures.some((figures) => figures.length > 0)).toBe(true);
    expect(data.some((entry) => entry.figures.length > 0 && entry.decision === null)).toBe(true);
  });

  it('ISSUE: the line stands on the one entry that names its decision, with the id it is served, and on no other', async () => {
    const data = newestFirst();
    expect(data.map((entry) => entry.issueUid)).toEqual([null, null, 'issue-0002', null]);
    const { host } = await viewWith(data);
    const rows = all(host, 'ocu-log-entry');
    expect(rows.map((row) => all(row, '.issue').map(words))).toEqual([[], [], [strings['log.entry.issue'].replace('{issue}', 'issue-0002')], []]);
  });

  it('ENTRIES: a done entry has the success pill "Done", the failed one the warning pill "Not done"', async () => {
    const { host } = await viewWith(newestFirst());
    const pills = all(host, 'ocu-log-entry ocu-status-pill');
    expect(pills.map(words)).toEqual(['Done', 'Done', 'Done', 'Not done']);
    expect(pills.map((pill) => pill.getAttribute('data-tone'))).toEqual(['success', 'success', 'success', 'warning']);
  });

  it('LINKS: "See the decision" stands only on the done entry that names a decision, and opens that decision; the slot stands on every entry, empty', async () => {
    const { host } = await viewWith(newestFirst());
    const rows = all(host, 'ocu-log-entry');
    expect(rows.map((row) => all(row, 'a').map(words))).toEqual([[], [], ['See the decision'], []]);
    expect(one(rows[2], 'a').getAttribute('href')).toBe('#/log/decisions/shipping-rule__all');
    expect(one(rows[2], 'a').className).toContain('link-standalone');
    expect(rows.map((row) => all(row, '.pack-list[data-slot="pack-list"]').length)).toEqual([1, 1, 1, 1]);
    expect(all(host, '.pack-list').every((slot) => slot.childElementCount === 0 && words(slot) === '')).toBe(true);
  });

  it('LINKS: a not-done entry has no link even when it names a decision, and a done entry with no decision has none', async () => {
    const data = newestFirst();
    data[3] = { ...data[3], decision: 'stop-buying__all' };
    const { host } = await viewWith(data);
    const rows = all(host, 'ocu-log-entry');
    expect(rows.map((row) => all(row, 'a').length)).toEqual([0, 0, 1, 0]);
    expect(all(rows[3], '.pack-list')).toHaveLength(1);
  });

  it('REFETCH: loads again when the state version moves and replaces the entries in place, focus on the title kept, no progress line or notice', async () => {
    const { fixture, host } = await viewWith(newestFirst());
    const title = one(host, 'h1');
    expect(document.activeElement).toBe(title);
    expect(stubs.listLogEntries).toHaveBeenCalledTimes(1);
    const later = [{ ...newestFirst()[0], id: 'log-0007', title: 'Approved later' }, ...newestFirst()];
    let release: (value: unknown) => void = () => undefined;
    stubs.listLogEntries.mockImplementation(() => new Promise((done) => (release = done)));
    stubs.frame.version.set('1-7');
    await settle(fixture);
    expect(stubs.listLogEntries).toHaveBeenCalledTimes(2);
    expect(titles(host)).toHaveLength(4);
    expect(host.querySelector('ocu-progress-line, ocu-failure-notice')).toBeNull();
    release({ data: later });
    await settle(fixture);
    expect(titles(host)).toEqual(later.map((entry) => entry.title));
    expect(one(host, 'h1')).toBe(title);
    expect(document.activeElement).toBe(title);
    expect(host.querySelector('ocu-progress-line, ocu-failure-notice')).toBeNull();
  });

  it('RESET: an empty answer after entries shows the empty sentence in place of the entries', async () => {
    const { fixture, host } = await viewWith(newestFirst());
    stubs.listLogEntries.mockImplementation(() => Promise.resolve({ data: [] }));
    stubs.frame.version.set('1-8');
    await settle(fixture);
    expect(host.querySelector('ocu-log-entry')).toBeNull();
    expect(all(host, '.box ocu-empty-state').map(words)).toEqual([strings['log.view.empty']]);
  });

  it('LOAD_FAILS: a failed reload keeps the entries on screen and shows the failure notice, whose "Try again" loads once more', async () => {
    const { fixture, host } = await viewWith(newestFirst());
    stubs.listLogEntries.mockImplementation(() => Promise.reject(new Error('500')));
    stubs.frame.version.set('1-9');
    await settle(fixture);
    expect(titles(host)).toEqual(newestFirst().map((entry) => entry.title));
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    stubs.listLogEntries.mockImplementation(() => Promise.resolve({ data: newestFirst().slice(1) }));
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(stubs.listLogEntries).toHaveBeenCalledTimes(3);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(titles(host)).toEqual(newestFirst().slice(1).map((entry) => entry.title));
  });

  it('LOAD_FAILS: a failed first load shows the notice and no container, and "Try again" shows the entries', async () => {
    stubs.listLogEntries.mockImplementation(() => Promise.reject(new Error('500')));
    const fixture = TestBed.createComponent(DecisionLogComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(host.querySelector('.box, ocu-progress-line')).toBeNull();
    stubs.listLogEntries.mockImplementation(() => Promise.resolve({ data: newestFirst() }));
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(titles(host)).toHaveLength(4);
  });

  it('GUIDE: reports the log open once when the first answer is in, and not again on a version move', async () => {
    const { fixture } = await viewWith(newestFirst());
    expect(stubs.report).toHaveBeenCalledTimes(1);
    expect(stubs.report).toHaveBeenCalledWith(GUIDE_EVENT.logOpen);
    for (const version of ['1-10', '1-11']) {
      stubs.frame.version.set(version);
      await settle(fixture);
    }
    expect(stubs.listLogEntries).toHaveBeenCalledTimes(3);
    expect(stubs.report).toHaveBeenCalledTimes(1);
  });

  it('GUIDE: a failed reload and the "Try again" after it do not report the log open a second time', async () => {
    const { fixture, host } = await viewWith(newestFirst());
    expect(stubs.report).toHaveBeenCalledTimes(1);
    stubs.listLogEntries.mockImplementation(() => Promise.reject(new Error('500')));
    stubs.frame.version.set('1-12');
    await settle(fixture);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    stubs.listLogEntries.mockImplementation(() => Promise.resolve({ data: newestFirst() }));
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(stubs.report).toHaveBeenCalledTimes(1);
  });

  it('GUIDE: an empty first answer reports it too, and a failed first load reports nothing until an answer is in', async () => {
    stubs.listLogEntries.mockImplementation(() => Promise.reject(new Error('500')));
    const fixture = TestBed.createComponent(DecisionLogComponent);
    await settle(fixture);
    expect(stubs.report).not.toHaveBeenCalled();
    stubs.listLogEntries.mockImplementation(() => Promise.resolve({ data: [] }));
    one(fixture.nativeElement as HTMLElement, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(stubs.report).toHaveBeenCalledTimes(1);
    expect(stubs.report).toHaveBeenCalledWith(GUIDE_EVENT.logOpen);
  });

  it('never loads on its own: with no state version change it calls the API once, however long the view stays open', async () => {
    stubs.listLogEntries.mockImplementation(() => Promise.resolve({ data: newestFirst() }));
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'setInterval', 'clearInterval'] });
    const fixture = TestBed.createComponent(DecisionLogComponent);
    await vi.advanceTimersByTimeAsync(10 * 60_000);
    vi.useRealTimers();
    await settle(fixture);
    expect(stubs.listLogEntries).toHaveBeenCalledTimes(1);
    expect(titles(fixture.nativeElement as HTMLElement)).toHaveLength(4);
  });
});
