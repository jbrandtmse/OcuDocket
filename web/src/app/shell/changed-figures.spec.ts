import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { pressAnswers, readContract } from '../../../tools/contract-examples.mjs';
import { Kpi } from '../../generated/api';
import { strings } from '../../generated/strings';
import { KPI_CHANGED } from '../kpi/kpi-hooks';
import { KpiGridComponent } from '../kpi/kpi-grid.component';
import { appConfig, provideChangedFigures } from './app.config';
import { ChangedFigures } from './changed-figures';
import { Frame } from './frame';
import { ShellApi } from './shell-api';

// The record of changed figures meets Epic 4's KPI grid through the KPI_CHANGED token, with no edit to the kpi/ files: the real
// providers of the app resolve the token to the record's set, and a grid rendered with the record's provider marks the tile of
// the figure that an answer moved and no other.

const definition = { counted: 'Counted here.', against: 'The as-of date.', leftOut: 'Left out here.' };
const expired: Kpi = { id: 'OcuExpiredUnits', name: 'Expired units', figure: { text: '1,766 units', value: '1766' }, units: '', definition };
const late: Kpi = { id: 'OcuLateOrders', name: 'Late sales orders', figure: { text: '1,234', value: '1234' }, units: 'orders', definition };

const moved = pressAnswers(readContract('decisions')).withMoved.data.moved;
const listKpis = vi.fn();

beforeEach(() => {
  listKpis.mockReset();
  listKpis.mockResolvedValue({ data: [expired, late] });
});

afterEach(() => {
  vi.useRealTimers();
});

const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));
const tileOf = (host: HTMLElement, name: string): HTMLElement => {
  const found = all(host, 'ocu-kpi-tile').find((tile) => (tile.textContent ?? '').includes(name));
  if (!found) throw new Error(`no tile ${name}`);
  return found;
};

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
  fixture.detectChanges();
}

describe('the real providers of the app', () => {
  it('resolve KPI_CHANGED to the set of the record of changed figures, which an answer fills with the moved ids', () => {
    TestBed.configureTestingModule({ providers: [appConfig.providers] });
    const record = TestBed.inject(ChangedFigures);
    const set = TestBed.inject(KPI_CHANGED);
    expect(set).toBe(record.kpis);
    expect(set().size).toBe(0);
    record.answered(moved, { count: true });
    expect([...TestBed.inject(KPI_CHANGED)()]).toEqual(['OcuExpiredUnits']);
  });
});

describe('the KPI grid with the record of changed figures', () => {
  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideChangedFigures(), { provide: Frame, useValue: { version: signal('1-0') } }, { provide: ShellApi, useValue: { listKpis } }],
    });
  });

  it('marks the tile of the moved figure with the changed look and no other tile, and unmarks it when the marks go', async () => {
    const fixture = TestBed.createComponent(KpiGridComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(all(host, 'ocu-status-pill')).toHaveLength(0);

    TestBed.inject(ChangedFigures).answered(moved, { count: true });
    await settle(fixture);
    const pills = all(host, 'ocu-status-pill');
    expect(pills.map((pill) => (pill.textContent ?? '').trim())).toEqual([strings['kpis.tile.changed']]);
    expect(tileOf(host, 'Expired units').querySelector('ocu-status-pill')).not.toBeNull();
    expect(tileOf(host, 'Expired units').querySelector('.kpi-tile-changed')).not.toBeNull();
    expect(tileOf(host, 'Late sales orders').querySelector('ocu-status-pill')).toBeNull();
    expect(tileOf(host, 'Late sales orders').querySelector('.kpi-tile-changed')).toBeNull();

    TestBed.inject(ChangedFigures).answered([], { count: false });
    await settle(fixture);
    expect(all(host, 'ocu-status-pill')).toHaveLength(0);
  });

  it('draws the fill again for a figure that a second answer moves while it is still marked', async () => {
    const fixture = TestBed.createComponent(KpiGridComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    const record = TestBed.inject(ChangedFigures);
    record.answered(moved, { count: true });
    await settle(fixture);
    const first = tileOf(host, 'Expired units').querySelector('.kpi-tile-changed');
    expect(first).not.toBeNull();
    // The record replays the mark two animation frames after the second answer. The frames are the test's to give, one at a time,
    // so that what stands between them does not depend on how fast the machine is.
    vi.useFakeTimers({ toFake: ['requestAnimationFrame', 'cancelAnimationFrame'] });
    record.answered(moved, { count: true });
    fixture.detectChanges();
    expect(tileOf(host, 'Expired units').querySelector('.kpi-tile-changed')).toBeNull();
    await settle(fixture);
    expect(tileOf(host, 'Expired units').querySelector('.kpi-tile-changed')).toBeNull();
    vi.advanceTimersToNextFrame();
    await settle(fixture);
    expect(tileOf(host, 'Expired units').querySelector('.kpi-tile-changed')).toBeNull();
    vi.advanceTimersToNextFrame();
    await settle(fixture);
    expect(tileOf(host, 'Expired units').querySelector('.kpi-tile-changed')).not.toBeNull();
  });
});
