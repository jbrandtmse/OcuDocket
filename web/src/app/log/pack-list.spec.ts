import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { SHIP_LINES, WAIT_LINES, packList } from '../../../tools/pack-list-fixture.mjs';
import type { PackLine, PackList } from '../../generated/api';
import { strings } from '../../generated/strings';
import { Frame } from '../shell/frame';
import { PackListComponent } from './pack-list.component';

// Tier 1 of the pack list: the served list of 131 lines that ship and 8 that wait (tools/pack-list-fixture.mjs, built from the
// contract's `with-pack-list` example), opened in place from its control. Under jsdom, which applies no component stylesheet, it pins
// the control, the table's head row of the seven served headings, the two groups with their heading rows and every line in served
// order with the seven cells' served text, the plan line, hostile text shown as text, and the in-place loading and failed states;
// how it looks and lays out is the gallery's check (web/components/pack-list.spec.ts). The component is given `load` and nothing else.

beforeEach(() => {
  TestBed.configureTestingModule({ providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status', 'log']) } }] });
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

async function opened(load: () => Promise<PackList>): Promise<{ fixture: ComponentFixture<PackListComponent>; host: HTMLElement }> {
  const fixture = TestBed.createComponent(PackListComponent);
  fixture.componentRef.setInput('load', load);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

const press = async (fixture: ComponentFixture<unknown>): Promise<void> => {
  one(fixture.nativeElement as HTMLElement, 'button[aria-expanded]').click();
  await settle(fixture);
};

/** The seven cells of a line in the order they stand, as served. */
const cellsOf = (line: PackLine): string[] => [line.store, line.basket, line.quantity.text, line.requestedShipDate.text, line.units.text, line.revenue.text, line.revenuePerUnit.text];

describe('ocu-pack-list', () => {
  it('CLOSED: only the control "See the pack list" stands, closed, and no table is drawn', async () => {
    const { host } = await opened(() => Promise.resolve(packList()));
    const control = one(host, 'button');
    expect(words(control)).toBe('See the pack list');
    expect(control.getAttribute('aria-expanded')).toBe('false');
    expect(host.querySelector('table')).toBeNull();
  });

  it('OPEN: one container holds one table with the seven served headings in the fixed order, in one head row', async () => {
    const list = packList();
    const { fixture, host } = await opened(() => Promise.resolve(list));
    await press(fixture);
    expect(one(host, 'button').getAttribute('aria-expanded')).toBe('true');
    expect(all(host, '.box')).toHaveLength(1);
    expect(all(host, 'table')).toHaveLength(1);
    const heads = all(host, 'thead th');
    expect(heads.map(words)).toEqual([list.columns.store, list.columns.basket, list.columns.quantity, list.columns.requestedShipDate, list.columns.units, list.columns.revenue, list.columns.revenuePerUnit]);
    expect(heads.every((head) => head.getAttribute('scope') === 'col')).toBe(true);
    expect(heads.map((head) => head.classList.contains('num'))).toEqual([false, false, true, false, true, true, true]);
  });

  it('GROUPS: "Ship:" with "131 lines" and its revenue, then its lines; "Wait:" with "8 lines" and its revenue, then its lines', async () => {
    const list = packList();
    const { fixture, host } = await opened(() => Promise.resolve(list));
    await press(fixture);
    const bodies = all(host, 'tbody');
    expect(bodies).toHaveLength(2);
    const heads = bodies.map((body) => one(body, 'tr.group-head th'));
    expect(heads.map((head) => head.getAttribute('scope'))).toEqual(['rowgroup', 'rowgroup']);
    expect(heads.map((head) => head.getAttribute('colspan'))).toEqual(['7', '7']);
    expect(heads.map(words)).toEqual(['Ship: 131 lines $6,733.69', 'Wait: 8 lines $279.92']);
    expect(heads.map((head) => words(one(head, '.name')))).toEqual(['Ship:', 'Wait:']);
    expect(heads.map((head) => all(head, '.figure').map(words))).toEqual([['131 lines', '$6,733.69'], ['8 lines', '$279.92']]);
    expect(heads[0].querySelector('.name')?.className).toContain('type-body-strong');
    expect(heads.map((head) => all(head, '.figure').every((figure) => figure.className.includes('figure')))).toEqual([true, true]);
    expect(bodies.map((body) => all(body, 'tr.line').length)).toEqual([SHIP_LINES, WAIT_LINES]);
  });

  it('LINES: every one of the 139 lines renders, each group in served order, each of the seven cells as served', async () => {
    const list = packList();
    const { fixture, host } = await opened(() => Promise.resolve(list));
    await press(fixture);
    expect(list.lines).toHaveLength(SHIP_LINES + WAIT_LINES);
    const [ship, wait] = all(host, 'tbody').map((body) => all(body, 'tr.line'));
    const served = (group: 'ship' | 'wait'): string[][] => list.lines.filter((line) => line.group === group).map(cellsOf);
    const shown = (rows: HTMLElement[]): string[][] => rows.map((row) => all(row, 'td').map((cell) => words(one(cell, '.value'))));
    expect(shown(ship)).toEqual(served('ship'));
    expect(shown(wait)).toEqual(served('wait'));
    expect(all(host, 'tr.line')).toHaveLength(139);
    expect(all(host, 'tr.line').every((row) => all(row, 'td').length === 7)).toBe(true);
  });

  it('CELLS: each cell also holds its column heading as a label, and money and counts are marked right-aligned', async () => {
    const list = packList();
    const { fixture, host } = await opened(() => Promise.resolve(list));
    await press(fixture);
    const row = one(host, 'tr.line');
    const cells = all(row, 'td');
    expect(cells.map((cell) => words(one(cell, '.label')))).toEqual(Object.values({ store: list.columns.store, basket: list.columns.basket, quantity: list.columns.quantity, requestedShipDate: list.columns.requestedShipDate, units: list.columns.units, revenue: list.columns.revenue, revenuePerUnit: list.columns.revenuePerUnit }));
    expect(cells.map((cell) => cell.classList.contains('num'))).toEqual([false, false, true, false, true, true, true]);
  });

  it('SERVED TEXT ONLY: no machine value is shown, and the list ends with the plan sentence after the table', async () => {
    const list = packList();
    const { fixture, host } = await opened(() => Promise.resolve(list));
    await press(fixture);
    const text = words(host);
    expect(text).not.toContain('2026-12-');
    expect(text).not.toContain('6733.69');
    const plan = one(host, '.plan');
    expect(words(plan)).toBe('This is a plan. Stock on hand does not change.');
    expect(words(plan)).toBe(strings['pack-list.view.plan']);
    expect(Array.from(one(host, '.box').children).map((child) => child.localName)).toEqual(['table', 'p']);
  });

  it('EMPTY CELL: a line whose revenuePerUnit text is empty marks that cell empty and still renders the other six', async () => {
    const list = packList();
    list.lines[0] = { ...list.lines[0], revenuePerUnit: { text: '', value: '0.00' } };
    const { fixture, host } = await opened(() => Promise.resolve(list));
    await press(fixture);
    const cells = all(one(host, 'tr.line'), 'td');
    expect(cells).toHaveLength(7);
    expect(cells.map((cell) => cell.classList.contains('empty'))).toEqual([false, false, false, false, false, false, true]);
    expect(cells.slice(0, 6).map((cell) => words(one(cell, '.value')))).toEqual(cellsOf(list.lines[0]).slice(0, 6));
    expect(words(one(cells[6], '.value'))).toBe('');
    expect(all(host, 'td.empty')).toHaveLength(1);
  });

  it('HOSTILE TEXT: a store of <b>x</b> is shown as that literal text', async () => {
    const list = packList();
    list.lines[0] = { ...list.lines[0], store: '<b>x</b>' };
    const { fixture, host } = await opened(() => Promise.resolve(list));
    await press(fixture);
    const cell = one(one(host, 'tr.line'), 'td .value');
    expect(cell.textContent).toBe('<b>x</b>');
    expect(host.querySelector('b')).toBeNull();
  });

  it('SERVED COUNTS: a group\'s count is the text served, not a count of its lines', async () => {
    const list = packList();
    list.groups.ship = { ...list.groups.ship, count: { text: '1,310 lines', value: 1310 } };
    const { fixture, host } = await opened(() => Promise.resolve(list));
    await press(fixture);
    expect(all(host, 'tr.group-head').map((head) => words(all(head, '.figure')[0]))).toEqual(['1,310 lines', '8 lines']);
  });

  it('LOADING: while load is pending "Loading\u2026" stands in the region and no table', async () => {
    const { fixture, host } = await opened(() => new Promise<PackList>(() => undefined));
    await press(fixture);
    expect(words(one(host, '.region ocu-progress-line'))).toContain(strings['shell.in-place.loading']);
    expect(host.querySelector('table')).toBeNull();
  });

  it('FAILED: a rejected load shows the failure notice with "Try again", which loads again and shows the list', async () => {
    const list = packList();
    const load = vi.fn<() => Promise<PackList>>().mockRejectedValueOnce(new Error('no')).mockResolvedValue(list);
    const { fixture, host } = await opened(load);
    await press(fixture);
    expect(host.querySelector('table')).toBeNull();
    const notice = one(host, 'ocu-failure-notice');
    const again = one(notice, 'button');
    expect(words(again)).toBe('Try again');
    again.click();
    await settle(fixture);
    expect(load).toHaveBeenCalledTimes(2);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(all(host, 'tr.line')).toHaveLength(139);
  });

  it('ON ARRIVAL: with openOnArrival the list opens at once and loads once', async () => {
    const load = vi.fn(() => Promise.resolve(packList()));
    const fixture = TestBed.createComponent(PackListComponent);
    fixture.componentRef.setInput('load', load);
    fixture.componentRef.setInput('openOnArrival', true);
    await settle(fixture);
    expect(load).toHaveBeenCalledTimes(1);
    expect(all(fixture.nativeElement as HTMLElement, 'tr.line')).toHaveLength(139);
  });
});
