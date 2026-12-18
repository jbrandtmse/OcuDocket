import { Component, input, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { Kpi } from '../../generated/api';
import { strings } from '../../generated/strings';
import { HOME_SLOT_ORDER, slotsOf } from '../shell/area';
import { Frame } from '../shell/frame';
import { HOME_SLOTS, HomeComponent } from '../shell/home.component';
import { ShellApi } from '../shell/shell-api';
import { fill } from '../shell/text.pipe';
import { area } from './area';
import { KpiDefinitionComponent } from './kpi-definition.component';
import { gridSpans } from './grid-spans';
import { KPI_CHANGED, KPI_TILE_BODIES, KPI_TILE_PARTS } from './kpi-hooks';
import { KpiGridComponent } from './kpi-grid.component';

// Tier 1 of the KPI area: the grid's states, the tile's forms and strings, the changed look, the definition in place, the refetch
// on a state version and the span rule, under jsdom, which applies no component stylesheet; how it looks is the gallery's check in
// Chromium (web/components/kpi-tiles.spec.ts). The API and the frame are stubs. The catalog's words are read from the generated
// strings, never pinned word for word, because none of them is Fixed (AD-22); the API's texts are pinned as served.

const HEADING = strings['kpis.grid.heading'];
const DEFINITION = strings['kpis.tile.definition'];
const CHANGED = strings['kpis.tile.changed'];
const TERMS = [strings['kpis.definition.counted'], strings['kpis.definition.against'], strings['kpis.definition.left-out']];
const counts = (count: string, total: string): string => fill(strings['kpis.tile.counts'], { count, total });

const definition = { counted: 'Lots counted here.', against: 'The as-of date.', leftOut: 'Lots left out here.' };

const lateOrders: Kpi = { id: 'KpiLate', name: 'Late sales orders', figure: { text: '1,234', value: '1234' }, units: 'orders', setting: 'The test minimum is 21 days.', definition };
const share: Kpi = { id: 'KpiShare', name: 'Lots in date', figure: { text: '52.6%', value: '0.526' }, units: 'of the lots', definition };
const revenue: Kpi = { id: 'KpiRevenue', name: 'Revenue', figure: { text: '$5,298.00', value: '5298' }, units: 'this week', definition };
const noShare: Kpi = { id: 'KpiNone', name: 'Share of lots', figure: { text: strings['kpis.share.no-value'], value: '' }, units: 'of the lots', definition };
const byTwo: Kpi = {
  id: 'KpiTwo',
  name: 'On time by supplier',
  figure: { text: '90%', value: '0.9' },
  units: '',
  definition,
  rows: [
    { name: 'Supplier A', value: { text: '94.4%', value: '0.944' }, counts: { share: { text: '94.4%', value: '0.944' }, count: { text: '287', value: '287' }, total: { text: '304', value: '304' } } },
    { name: 'Supplier B', value: { text: '88.0%', value: '0.88' } },
  ],
};

interface Stubs {
  frame: { version: ReturnType<typeof signal<string | null>>; features: ReturnType<typeof signal<readonly string[]>>; guideOn: ReturnType<typeof signal<boolean>> };
  listKpis: ReturnType<typeof vi.fn>;
}

const stubs: Stubs = {
  frame: { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['kpis']), guideOn: signal(true) },
  listKpis: vi.fn(),
};

const answer = (data: Kpi[]): Promise<{ data: Kpi[] }> => Promise.resolve({ data });

beforeEach(() => {
  stubs.frame.version.set('1-0');
  stubs.frame.features.set(['kpis']);
  stubs.listKpis.mockReset();
  TestBed.configureTestingModule({
    providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: stubs.frame }, { provide: ShellApi, useValue: { listKpis: stubs.listKpis } }],
  });
});

afterEach(() => {
  vi.restoreAllMocks();
});

/** The words of a node, each text node apart from the next by one space, as the flex gaps and the line breaks show them. */
function text(node: Element): string {
  const words: string[] = [];
  const walker = document.createTreeWalker(node, NodeFilter.SHOW_TEXT);
  for (let next = walker.nextNode(); next !== null; next = walker.nextNode()) {
    const word = (next.textContent ?? '').replace(/\s+/g, ' ').trim();
    if (word !== '') words.push(word);
  }
  return words.join(' ');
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

async function gridWith(data: Kpi[]): Promise<{ fixture: ComponentFixture<KpiGridComponent>; host: HTMLElement }> {
  stubs.listKpis.mockImplementation(() => answer(data));
  const fixture = TestBed.createComponent(KpiGridComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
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

describe('gridSpans', () => {
  const T = true;
  const F = false;

  it('gives the spans of the 8-tile plan, the 7-tile plan, the fixture and a single tile', () => {
    expect(gridSpans([F, F, F, F, F, T, F, F])).toEqual([1, 1, 1, 1, 2, 2, 1, 3]);
    expect(gridSpans([F, F, F, F, T, F, F])).toEqual([1, 1, 1, 1, 2, 1, 2]);
    expect(gridSpans([T, T, F])).toEqual([3, 2, 1]);
    expect(gridSpans([F])).toEqual([3]);
  });

  it('widens an all-wide plan to whole rows, a wide first tile beside one cell, and no tile to nothing', () => {
    expect(gridSpans([T, T, T])).toEqual([3, 3, 3]);
    expect(gridSpans([T, F])).toEqual([2, 1]);
    expect(gridSpans([])).toEqual([]);
  });

  it('fills every row of three cells whatever the plan', () => {
    for (let plan = 0; plan < 256; plan += 1) {
      const wide = Array.from({ length: 8 }, (_, bit) => (plan >> bit) % 2 === 1);
      const spans = gridSpans(wide);
      let used = 0;
      spans.forEach((span, index) => {
        expect(span).toBeGreaterThanOrEqual(wide[index] ? 2 : 1);
        used += span;
        if (used > 3) throw new Error(`row overflows in ${JSON.stringify(wide)}`);
        if (used === 3) used = 0;
      });
      expect(used).toBe(0);
    }
  });
});

describe('the KPI area', () => {
  it('is the kpis feature in the KPI slot of the home view, and not guide-only', () => {
    expect(area.feature).toBe('kpis');
    expect(area.slot?.order).toBe(HOME_SLOT_ORDER.kpis);
    expect(area.slot?.guideOnly).toBeUndefined();
  });

  it('puts no element in the home view while the status does not list the feature, and the grid once it does', async () => {
    stubs.listKpis.mockImplementation(() => answer([lateOrders]));
    TestBed.overrideProvider(HOME_SLOTS, { useValue: slotsOf('kpi', area) });
    stubs.frame.features.set([]);
    const fixture = TestBed.createComponent(HomeComponent);
    await settle(fixture);
    const home = fixture.nativeElement as HTMLElement;
    expect(home.querySelector('ocu-kpi-grid')).toBeNull();
    expect(stubs.listKpis).not.toHaveBeenCalled();
    stubs.frame.features.set(['kpis']);
    await settle(fixture);
    expect(home.querySelector('ocu-kpi-grid')).not.toBeNull();
    expect(all(home, 'ocu-kpi-tile')).toHaveLength(1);
  });
});

describe('ocu-kpi-grid', () => {
  it('shows the heading and one progress line, and no tile, while the first answer is pending', async () => {
    const pending = deferred<{ data: Kpi[] }>();
    stubs.listKpis.mockReturnValue(pending.promise);
    const fixture = TestBed.createComponent(KpiGridComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(text(one(host, 'h2'))).toBe(strings['kpis.grid.heading']);
    expect(all(host, 'ocu-progress-line')).toHaveLength(1);
    expect(text(one(host, 'ocu-progress-line'))).toBe(strings['shell.in-place.loading']);
    expect(all(host, 'ocu-kpi-tile')).toHaveLength(0);
    expect(host.querySelector('.grid')).toBeNull();
    pending.resolve({ data: [lateOrders] });
    await settle(fixture);
    expect(all(host, 'ocu-progress-line')).toHaveLength(0);
    expect(all(host, 'ocu-kpi-tile')).toHaveLength(1);
  });

  it('shows the heading and one grid with the API\'s KPIs as tiles, in the API\'s order, none added or dropped', async () => {
    const { host } = await gridWith([revenue, lateOrders, byTwo, noShare, share]);
    expect(all(host, 'h2').map(text)).toEqual([HEADING]);
    expect(all(host, '.grid')).toHaveLength(1);
    const tiles = all(host, '.grid > ocu-kpi-tile');
    expect(tiles.map((tile) => text(one(tile, '.name')))).toEqual(['Revenue', 'Late sales orders', 'On time by supplier', 'Share of lots', 'Lots in date']);
    expect(tiles.map((tile) => tile.style.gridColumn)).toEqual(['span 1', 'span 2', 'span 2', 'span 1', 'span 3']);
    expect(all(host, 'ocu-progress-line, ocu-failure-notice')).toHaveLength(0);
  });

  it('renders nothing at all for an answer with no KPI', async () => {
    const { host } = await gridWith([]);
    expect(host.children).toHaveLength(0);
    expect(text(host)).toBe('');
  });

  it('shows the heading and the failure notice, with no raw error, when the call fails; "Try again" calls it once and shows the grid', async () => {
    stubs.listKpis.mockRejectedValueOnce(new Error('secret failure detail')).mockImplementation(() => answer([lateOrders, share]));
    const fixture = TestBed.createComponent(KpiGridComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(text(one(host, 'h2'))).toBe(strings['kpis.grid.heading']);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
    expect(text(host)).not.toContain('secret failure detail');
    expect(all(host, 'ocu-kpi-tile')).toHaveLength(0);
    expect(stubs.listKpis).toHaveBeenCalledTimes(1);
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(stubs.listKpis).toHaveBeenCalledTimes(2);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(0);
    expect(all(host, 'ocu-kpi-tile')).toHaveLength(2);
  });

  it('loads once more when the state version moves, keeps the tile elements and an open definition, and shows the new answer', async () => {
    const { fixture, host } = await gridWith([lateOrders, share]);
    expect(stubs.listKpis).toHaveBeenCalledTimes(1);
    const before = all(host, 'ocu-kpi-tile');
    one(before[1], 'ocu-in-place button').click();
    await settle(fixture);
    expect(all(host, 'ocu-kpi-definition')).toHaveLength(1);
    stubs.listKpis.mockImplementation(() => answer([{ ...lateOrders, figure: { text: '1,300', value: '1300' } }, { ...share, name: 'Lots in date now' }]));
    stubs.frame.version.set('1-1');
    await settle(fixture);
    expect(stubs.listKpis).toHaveBeenCalledTimes(2);
    const after = all(host, 'ocu-kpi-tile');
    expect(after[0]).toBe(before[0]);
    expect(after[1]).toBe(before[1]);
    expect(text(one(after[0], '.figure-line'))).toBe('1,300 orders');
    expect(all(host, 'ocu-kpi-definition')).toHaveLength(1);
    expect(text(one(after[1], 'ocu-kpi-definition .name'))).toBe('Lots in date now');
    expect(all(host, 'ocu-progress-line')).toHaveLength(0);
  });

  it('does not load again for anything but the state version', async () => {
    const { fixture } = await gridWith([lateOrders]);
    stubs.frame.features.set(['kpis', 'other']);
    await settle(fixture);
    expect(stubs.listKpis).toHaveBeenCalledTimes(1);
  });

  it('shows the failure notice when a load after the first fails', async () => {
    const { fixture, host } = await gridWith([lateOrders]);
    stubs.listKpis.mockRejectedValue(new Error('down'));
    stubs.frame.version.set('1-1');
    await settle(fixture);
    expect(all(host, 'ocu-failure-notice')).toHaveLength(1);
  });

  it('drops the answer of a load that a later load has overtaken', async () => {
    const first = deferred<{ data: Kpi[] }>();
    const second = deferred<{ data: Kpi[] }>();
    stubs.listKpis.mockReturnValueOnce(first.promise).mockReturnValueOnce(second.promise);
    const fixture = TestBed.createComponent(KpiGridComponent);
    await settle(fixture);
    stubs.frame.version.set('1-1');
    await settle(fixture);
    expect(stubs.listKpis).toHaveBeenCalledTimes(2);
    second.resolve({ data: [share] });
    await settle(fixture);
    first.resolve({ data: [lateOrders] });
    await settle(fixture);
    const names = all(fixture.nativeElement as HTMLElement, 'ocu-kpi-tile .name').map(text);
    expect(names).toEqual(['Lots in date']);
  });

  it('drops the failure of a load that a later load has overtaken, and keeps the later answer', async () => {
    const first = deferred<{ data: Kpi[] }>();
    stubs.listKpis.mockReturnValueOnce(first.promise).mockImplementationOnce(() => answer([share]));
    const fixture = TestBed.createComponent(KpiGridComponent);
    await settle(fixture);
    stubs.frame.version.set('1-1');
    await settle(fixture);
    first.reject(new Error('late'));
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(all(host, 'ocu-failure-notice')).toHaveLength(0);
    expect(all(host, 'ocu-kpi-tile .name').map(text)).toEqual(['Lots in date']);
  });

  it('shows the test part of a KPI id in its tile, with the KPI as its input', async () => {
    @Component({ selector: 'ocu-test-part', template: '<i class="probe">{{ kpi().id }}</i>' })
    class Part {
      readonly kpi = input.required<Kpi>();
    }
    TestBed.overrideProvider(KPI_TILE_PARTS, { useValue: new Map([[share.id, Part]]) });
    const { host } = await gridWith([lateOrders, share]);
    const tiles = all(host, 'ocu-kpi-tile');
    expect(tiles[0].querySelector('.probe')).toBeNull();
    expect(text(one(tiles[1], '.probe'))).toBe('KpiShare');
  });
});

describe('ocu-kpi-tile', () => {
  it('shows the muted name, the figure with its unit words on one line, the muted setting and "Definition", every string as the API gave it', async () => {
    const { host } = await gridWith([lateOrders]);
    const tile = one(host, 'ocu-kpi-tile');
    expect(text(tile)).toBe(`Late sales orders 1,234 orders The test minimum is 21 days. ${DEFINITION}`);
    const line = one(tile, '.figure-line');
    expect(text(one(line, '.type-figure'))).toBe('1,234');
    expect(text(one(line, '.type-body'))).toBe('orders');
    expect(tile.querySelector('.rows')).toBeNull();
    expect(one(tile, '.name').className).toContain('type-body');
    expect(one(tile, '.setting').className).toContain('type-body');
    const names = all(tile, '.name, .setting');
    expect(names).toHaveLength(2);
  });

  it('shows a share and an amount exactly as served, and no setting line when none is served', async () => {
    const { host } = await gridWith([share, revenue]);
    const tiles = all(host, 'ocu-kpi-tile');
    expect(text(tiles[0])).toBe(`Lots in date 52.6% of the lots ${DEFINITION}`);
    expect(text(tiles[1])).toBe(`Revenue $5,298.00 this week ${DEFINITION}`);
    expect(host.querySelector('.setting')).toBeNull();
  });

  it('shows the served text byte for byte where a number formatter would change it: a trailing zero, a short decimal, a grouped count', async () => {
    // Each `text` differs from what rounding or grouping its `value` would give (1234.5 to "1,234.5" or "1234.5", 0.526 to "52.6%" or
    // "0.5", 2000 to "2,000"), so a tile that formats a number instead of showing the API's text goes red.
    const trailing: Kpi = { id: 'KpiTrail', name: 'Open value', figure: { text: '1,234.50', value: '1234.5' }, units: 'dollars', definition };
    const short: Kpi = { id: 'KpiShort', name: 'Fill rate', figure: { text: '52.6', value: '0.526' }, units: 'percent', definition };
    const counted: Kpi = {
      id: 'KpiCounted',
      name: 'Dock by door',
      figure: { text: '90', value: '0.9' },
      units: '',
      definition,
      rows: [{ name: 'Door 1', value: { text: '7.10', value: '7.1' }, counts: { share: { text: '7.10', value: '7.1' }, count: { text: '2000', value: '2000' }, total: { text: '3,000.0', value: '3000' } } }],
    };
    const { host } = await gridWith([trailing, short, counted]);
    const tiles = all(host, 'ocu-kpi-tile');
    expect(all(tiles[0], '.figure-line .type-figure').map((node) => node.textContent)).toEqual(['1,234.50']);
    expect(all(tiles[1], '.figure-line .type-figure').map((node) => node.textContent)).toEqual(['52.6']);
    expect(all(tiles[2], '.row-value .type-figure').map((node) => node.textContent)).toEqual(['7.10']);
    expect(text(one(tiles[2], '.row-counts'))).toBe(counts('2000', '3,000.0'));
    expect(text(tiles[0])).toBe(`Open value 1,234.50 dollars ${DEFINITION}`);
    expect(text(tiles[1])).toBe(`Fill rate 52.6 percent ${DEFINITION}`);
  });

  it('shows a figure with no value as its text alone in body, with no unit words', async () => {
    const { host } = await gridWith([noShare]);
    const line = one(host, '.figure-line');
    expect(text(line)).toBe(strings['kpis.share.no-value']);
    expect(line.querySelector('.type-figure')).toBeNull();
    expect(one(line, 'span').className).toContain('type-body');
  });

  it('sets a KPI with rows as rows of name, value and counts in place of the figure line, and the tile spans two', async () => {
    const { host } = await gridWith([byTwo, lateOrders]);
    const tile = one(host, 'ocu-kpi-tile');
    expect(tile.style.gridColumn).toBe('span 2');
    expect(tile.querySelector('.figure-line')).toBeNull();
    const rows = all(tile, '.row');
    expect(rows.map((row) => text(one(row, '.row-name')))).toEqual(['Supplier A', 'Supplier B']);
    expect(rows.map((row) => text(one(row, '.row-value')))).toEqual(['94.4%', '88.0%']);
    expect(one(rows[0], '.row-value .type-figure')).toBeTruthy();
    expect(text(one(rows[0], '.row-counts'))).toBe(counts('287', '304'));
    expect(text(one(rows[1], '.row-counts'))).toBe('');
    expect(text(tile)).not.toContain('90%');
  });

  it('has a "Definition" button at the label size that keeps the touch height', async () => {
    const { host } = await gridWith([lateOrders]);
    const button = one(host, 'ocu-kpi-tile button');
    expect(text(button)).toBe(DEFINITION);
    expect(button.classList.contains('type-label')).toBe(true);
    expect(button.classList.contains('link-standalone')).toBe(true);
    expect(button.classList.contains('type-body-strong')).toBe(false);
    expect(button.getAttribute('aria-expanded')).toBe('false');
  });

  it('opens the definition in place under the link on a press, closes it on a second, and has none open on arrival', async () => {
    const { fixture, host } = await gridWith([lateOrders, share]);
    expect(all(host, 'ocu-kpi-definition')).toHaveLength(0);
    const tile = all(host, 'ocu-kpi-tile')[0];
    const button = one(tile, 'ocu-in-place button');
    button.click();
    await settle(fixture);
    expect(button.getAttribute('aria-expanded')).toBe('true');
    expect(text(button)).toBe(DEFINITION);
    const open = all(host, 'ocu-kpi-definition');
    expect(open).toHaveLength(1);
    expect(tile.contains(open[0])).toBe(true);
    expect(text(one(open[0], '.name'))).toBe('Late sales orders');
    expect(all(open[0], 'dt').map(text)).toEqual(TERMS);
    expect(all(open[0], 'dd').map(text)).toEqual([definition.counted, definition.against, definition.leftOut]);
    expect(one(open[0], 'dt').className).toContain('type-label');
    expect(one(open[0], 'dd').className).toContain('type-body');
    expect(button.closest('ocu-in-place')?.contains(open[0])).toBe(true);
    expect(button.compareDocumentPosition(open[0]) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    button.click();
    await settle(fixture);
    expect(all(host, 'ocu-kpi-definition')).toHaveLength(0);
    expect(button.getAttribute('aria-expanded')).toBe('false');
  });

  it('stacks the terms in a tile one column wide and sets them beside their text in a wider one', async () => {
    const { fixture, host } = await gridWith([lateOrders, share, revenue, byTwo]);
    for (const tile of all(host, 'ocu-kpi-tile')) one(tile, 'ocu-in-place button').click();
    await settle(fixture);
    const stacked = all(host, 'ocu-kpi-tile').map((tile) => one(tile, 'ocu-kpi-definition .terms').classList.contains('stacked'));
    expect(stacked).toEqual([true, true, true, false]);
  });
});

describe('the changed look', () => {
  it('puts the highlight on the figure and a neutral "Changed" pill after the units while changed, and none of it before or after', async () => {
    const changed = signal<ReadonlySet<string>>(new Set());
    TestBed.overrideProvider(KPI_CHANGED, { useValue: changed.asReadonly() });
    const { fixture, host } = await gridWith([lateOrders, share]);
    const tile = all(host, 'ocu-kpi-tile')[0];
    expect(tile.querySelector('.kpi-tile-changed')).toBeNull();
    expect(tile.querySelector('ocu-status-pill')).toBeNull();

    changed.set(new Set([lateOrders.id]));
    await settle(fixture);
    expect(text(one(tile, '.kpi-tile-changed'))).toBe('1,234');
    const pill = one(tile, 'ocu-status-pill');
    expect(text(pill)).toBe(CHANGED);
    expect(pill.getAttribute('data-tone')).toBe('neutral');
    expect(text(one(tile, '.figure-line'))).toBe(`1,234 orders ${CHANGED}`);
    expect(all(host, '.kpi-tile-changed')).toHaveLength(1);
    expect(all(host, 'ocu-status-pill')).toHaveLength(1);

    changed.set(new Set());
    await settle(fixture);
    expect(tile.querySelector('.kpi-tile-changed')).toBeNull();
    expect(tile.querySelector('ocu-status-pill')).toBeNull();
    expect(text(tile)).toBe(`Late sales orders 1,234 orders The test minimum is 21 days. ${DEFINITION}`);
  });

  it('puts the highlight on each row value of a multi-value tile', async () => {
    const changed = signal<ReadonlySet<string>>(new Set([byTwo.id]));
    TestBed.overrideProvider(KPI_CHANGED, { useValue: changed.asReadonly() });
    const { host } = await gridWith([byTwo]);
    expect(all(host, '.row .kpi-tile-changed').map(text)).toEqual(['94.4%', '88.0%']);
    expect(all(host, 'ocu-status-pill').map(text)).toEqual([CHANGED, CHANGED]);
  });

  it('shows no changed look by default', async () => {
    const { host } = await gridWith([lateOrders]);
    expect(host.querySelector('.kpi-tile-changed')).toBeNull();
    expect(TestBed.inject(KPI_CHANGED)().size).toBe(0);
  });
});

describe('gridSpans with a full tile', () => {
  const T = true;
  const F = false;

  it('puts a full tile on a row of its own and widens the tile before it, in the 7-tile step 1 plan and the 8-tile plan', () => {
    expect(gridSpans([F, F, F, F, T, F, F], [F, F, F, F, F, F, T])).toEqual([1, 1, 1, 1, 2, 3, 3]);
    expect(gridSpans([F, F, F, F, F, T, F, F], [F, F, F, F, F, F, T, F])).toEqual([1, 1, 1, 1, 2, 3, 3, 3]);
  });

  it('starts the next tile on a new row, takes a full first tile whole and gives the same spans when no tile is full', () => {
    expect(gridSpans([F, F, F, F], [F, T, F, F])).toEqual([3, 3, 1, 2]);
    expect(gridSpans([F, F], [T, F])).toEqual([3, 3]);
    expect(gridSpans([F, F, F, F, T, F, F])).toEqual(gridSpans([F, F, F, F, T, F, F], [F, F, F, F, F, F, F]));
    expect(gridSpans([T, T, F], [])).toEqual([3, 2, 1]);
  });
});

describe('ocu-kpi-grid with a tile body', () => {
  @Component({ selector: 'ocu-test-body', template: '<i class="body-probe">{{ kpi().id }}</i>' })
  class Body {
    readonly kpi = input.required<Kpi>();
  }

  it('shows the body in place of the figure line, keeps the name, the setting and "Definition", and spans the whole row of a full tile', async () => {
    TestBed.overrideProvider(KPI_TILE_BODIES, { useValue: new Map([[share.id, { component: Body, fullRow: true }]]) });
    const { host } = await gridWith([lateOrders, revenue, share]);
    const tiles = all(host, 'ocu-kpi-tile');
    expect(tiles[0].querySelector('.body-probe')).toBeNull();
    expect(text(one(tiles[2], '.body-probe'))).toBe('KpiShare');
    expect(tiles[2].querySelector('.figure-line')).toBeNull();
    expect(tiles[2].querySelector('.rows')).toBeNull();
    expect(text(tiles[2])).toBe(`Lots in date KpiShare ${DEFINITION}`);
    expect(tiles.map((tile) => tile.style.gridColumn)).toEqual(['span 1', 'span 2', 'span 3']);
  });

  it('keeps the figure line of a tile that has no body, and the spans of the grid with no full tile', async () => {
    TestBed.overrideProvider(KPI_TILE_BODIES, { useValue: new Map([[share.id, { component: Body, fullRow: false }]]) });
    const { host } = await gridWith([lateOrders, share]);
    const tiles = all(host, 'ocu-kpi-tile');
    expect(one(tiles[0], '.figure-line')).toBeTruthy();
    expect(tiles[1].querySelector('.figure-line')).toBeNull();
    expect(tiles.map((tile) => tile.style.gridColumn)).toEqual(['span 1', 'span 2']);
  });
});

describe('the definition\'s terms', () => {
  it('start a new line at each line feed of their text, as the revenue term lists one basket on each (DW-178)', () => {
    const styles = ((KpiDefinitionComponent as unknown as { '\u0275cmp': { styles: string[] } })['\u0275cmp'].styles ?? []).join('\n');
    expect(styles).toMatch(/(^|\n)dd(\[[^\]]*\])?\s*\{[^}]*white-space:\s*pre-line/);
  });
});
