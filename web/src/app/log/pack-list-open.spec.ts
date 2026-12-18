import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { exampleOf, readContract } from '../../../tools/contract-examples.mjs';
import { packListAnswer } from '../../../tools/pack-list-fixture.mjs';
import type { LogEntry } from '../../generated/api';
import { Guide } from '../guide/guide-state';
import { Frame } from '../shell/frame';
import { ScrollKeeper } from '../shell/scroll-keeper';
import { ShellApi } from '../shell/shell-api';
import { DecisionLogComponent } from './decision-log.component';

// Tier 1 of the pack list's place in the log: an entry whose record holds a pack list has the control "See the pack list" in the slot
// Epic 17 left, and any other entry (no record, or a record with no pack list) keeps the slot empty, as the log's own pins read it. A
// navigation that carries an entry's id under `packList` opens that entry's list on arrival and scrolls the entry into view once, after
// the page is placed; an id the log does not list opens and scrolls nothing. The list opens from the answer the log already holds, so
// the one call the area makes is the only call. Under jsdom, which applies no stylesheet and has no scrollIntoView of its own.

const contract = readContract('log');
const newestFirst = (): LogEntry[] => exampleOf<{ data: LogEntry[] }>(contract, 'listLogEntries', 'newest-first').data;
const withPack = (): LogEntry[] => [...packListAnswer().data, ...newestFirst()];
const PACK_ID = 'log-0007';

const stubs = {
  frame: { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status', 'log']), guideOn: signal(true) },
  listLogEntries: vi.fn(),
  report: vi.fn(),
  scrollIntoView: vi.fn(),
};

beforeEach(() => {
  stubs.frame.version.set('1-0');
  stubs.listLogEntries.mockReset();
  stubs.report.mockReset();
  stubs.scrollIntoView.mockReset();
  Object.defineProperty(Element.prototype, 'scrollIntoView', { configurable: true, writable: true, value: stubs.scrollIntoView });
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
  history.replaceState(null, '');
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
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
}

async function viewWith(data: LogEntry[]): Promise<{ fixture: ComponentFixture<DecisionLogComponent>; host: HTMLElement }> {
  stubs.listLogEntries.mockImplementation(() => Promise.resolve({ data }));
  const fixture = TestBed.createComponent(DecisionLogComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

const rowOf = (host: HTMLElement, id: string): HTMLElement => one(host, `ocu-log-entry[data-entry="${id}"]`);

describe('the pack list in the decision log', () => {
  it('SLOT: only the entry whose record holds a pack list has the control, in the slot, the last child of the links line', async () => {
    const { host } = await viewWith(withPack());
    const rows = all(host, 'ocu-log-entry');
    expect(rows.map((row) => all(row, 'ocu-pack-list').length)).toEqual([1, 0, 0, 0, 0]);
    const own = rowOf(host, PACK_ID);
    expect(words(one(own, '.pack-list ocu-pack-list button'))).toBe('See the pack list');
    expect(Array.from(one(own, '.links').children).at(-1)?.className).toContain('pack-list');
    expect(all(host, '.pack-list')).toHaveLength(5);
    expect(all(host, '.pack-list').filter((slot) => slot.childElementCount === 0)).toHaveLength(4);
  });

  it('NO PACK LIST: no record, or a record with no pack list, leaves the slot empty and no control', async () => {
    const data = newestFirst();
    data[0] = { ...data[0], record: { canceled: ['a'] } } as unknown as LogEntry;
    data[1] = { ...data[1], record: {} };
    const { host } = await viewWith(data);
    expect(all(host, 'ocu-pack-list')).toHaveLength(0);
    expect(words(host)).not.toContain('See the pack list');
    expect(all(host, '.pack-list').every((slot) => slot.childElementCount === 0 && words(slot) === '')).toBe(true);
  });

  it('OPEN IN PLACE: pressing the control opens the list in that entry\'s slot from the answer the log holds, with no second call', async () => {
    const { fixture, host } = await viewWith(withPack());
    one(rowOf(host, PACK_ID), '.pack-list button[aria-expanded]').click();
    await settle(fixture);
    expect(all(rowOf(host, PACK_ID), '.pack-list table')).toHaveLength(1);
    expect(all(rowOf(host, PACK_ID), '.pack-list tr.line')).toHaveLength(139);
    expect(all(host, 'table')).toHaveLength(1);
    expect(stubs.listLogEntries).toHaveBeenCalledTimes(1);
    expect(stubs.scrollIntoView).not.toHaveBeenCalled();
  });

  it('CARRIED ID: the entry the navigation names opens its list on arrival and is scrolled into view once, after the page is placed', async () => {
    history.replaceState({ packList: PACK_ID }, '');
    const { host } = await viewWith(withPack());
    expect(all(host, 'ocu-log-entry .pack-list table')).toHaveLength(1);
    expect(all(rowOf(host, PACK_ID), 'tr.line')).toHaveLength(139);
    expect(one(rowOf(host, PACK_ID), 'button[aria-expanded]').getAttribute('aria-expanded')).toBe('true');
    expect(stubs.scrollIntoView).toHaveBeenCalledTimes(1);
    expect(stubs.scrollIntoView.mock.contexts[0]).toBe(rowOf(host, PACK_ID));
    expect(stubs.scrollIntoView.mock.calls[0]).toEqual([{ block: 'start' }]);
    expect((history.state as Record<string, unknown> | null)?.['packList'], 'the id is dropped from the history entry once used').toBeUndefined();
  });

  it('CARRIED ID, PAGE NOT PLACED YET: nothing scrolls while whenPlaced is pending, then the entry scrolls once', async () => {
    let place!: () => void;
    const placed = new Promise<void>((done) => {
      place = done;
    });
    TestBed.overrideProvider(ScrollKeeper, { useValue: { whenPlaced: () => placed } });
    history.replaceState({ packList: PACK_ID }, '');
    const { fixture, host } = await viewWith(withPack());
    expect(one(rowOf(host, PACK_ID), 'button[aria-expanded]').getAttribute('aria-expanded')).toBe('true');
    expect(stubs.scrollIntoView).not.toHaveBeenCalled();
    expect((history.state as Record<string, unknown> | null)?.['packList'], 'the id stays until the page is placed').toBe(PACK_ID);
    place();
    await settle(fixture);
    expect(stubs.scrollIntoView).toHaveBeenCalledTimes(1);
    expect(stubs.scrollIntoView.mock.contexts[0]).toBe(rowOf(host, PACK_ID));
  });

  it('CARRIED ID, A LATER REFETCH: the entry is not scrolled to again', async () => {
    history.replaceState({ packList: PACK_ID }, '');
    const { fixture } = await viewWith(withPack());
    stubs.frame.version.set('1-1');
    await settle(fixture);
    expect(stubs.listLogEntries).toHaveBeenCalledTimes(2);
    expect(stubs.scrollIntoView).toHaveBeenCalledTimes(1);
  });

  it('CARRIED ID NOT LISTED: the log shows as usual, with nothing open and no scroll', async () => {
    history.replaceState({ packList: 'log-0042' }, '');
    const { host } = await viewWith(withPack());
    expect(all(host, 'ocu-log-entry')).toHaveLength(5);
    expect(all(host, 'table')).toHaveLength(0);
    expect(all(host, 'button[aria-expanded]').map((button) => button.getAttribute('aria-expanded'))).toEqual(['false']);
    expect(stubs.scrollIntoView).not.toHaveBeenCalled();
  });

  it('NO CARRIED ID: nothing opens and nothing scrolls', async () => {
    const { host } = await viewWith(withPack());
    expect(all(host, 'table')).toHaveLength(0);
    expect(stubs.scrollIntoView).not.toHaveBeenCalled();
  });
});
