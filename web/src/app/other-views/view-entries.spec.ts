import { Component, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { beforeEach, describe, expect, it } from 'vitest';

import { strings } from '../../generated/strings';
import { AreaViewEntry, HOME_SLOT_ORDER, VIEW_ENTRY_ORDER, entriesOf, slotsOf } from '../shell/area';
import { Frame } from '../shell/frame';
import { HOME_SLOTS, HomeComponent } from '../shell/home.component';
import { area } from './area';
import { VIEW_ENTRIES } from './entries';
import { ViewEntriesComponent } from './view-entries.component';

// Tier 1 of "Other views": the heading and the entries that areas declare, their order, the feature check, the route and new-tab
// forms and the `under` line, under jsdom, which applies no component stylesheet; the look is the gallery's check in Chromium
// (web/components/task-check.spec.ts). The words are read from the generated strings (AD-22).

const frame = { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status']), guideOn: signal(true) };

@Component({ selector: 'ocu-spec-under', template: '<p class="under">under line</p>' })
class UnderComponent {}

const entry = (folder: string, order: number, extra: Partial<AreaViewEntry> = {}): AreaViewEntry => ({
  folder,
  feature: 'status',
  order,
  label: 'kpis.tile.definition',
  opens: { route: `/${folder}` },
  ...extra,
});

beforeEach(() => {
  frame.features.set(['status']);
  frame.guideOn.set(true);
  TestBed.configureTestingModule({ providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: frame }] });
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

async function entries(list: AreaViewEntry[]): Promise<{ fixture: ComponentFixture<ViewEntriesComponent>; host: HTMLElement }> {
  TestBed.overrideProvider(VIEW_ENTRIES, { useValue: list });
  const fixture = TestBed.createComponent(ViewEntriesComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

describe('the other-views area', () => {
  it('is the always listed status feature, in the last place of the home view, and not guide-only', () => {
    expect(area.feature).toBe('status');
    expect(area.slot?.order).toBe(HOME_SLOT_ORDER.otherViews);
    expect(area.slot?.guideOnly).toBeUndefined();
  });

  it('reads the generated entries when nothing else is provided', async () => {
    const generated = await import('../../generated/areas');
    expect(TestBed.inject(VIEW_ENTRIES)).toBe(generated.viewEntries);
  });

  it('is in the home view with the guide on or hidden', async () => {
    TestBed.overrideProvider(HOME_SLOTS, { useValue: slotsOf('other-views', area) });
    TestBed.overrideProvider(VIEW_ENTRIES, { useValue: [entry('a', 1)] });
    const fixture = TestBed.createComponent(HomeComponent);
    await settle(fixture);
    const home = fixture.nativeElement as HTMLElement;
    expect(home.querySelector('ocu-view-entries')).not.toBeNull();
    expect(all(home, 'a')).toHaveLength(1);
    frame.guideOn.set(false);
    await settle(fixture);
    expect(all(home, 'a')).toHaveLength(1);
  });
});

describe('ocu-view-entries', () => {
  it('shows the heading and one link for each present entry, in the fixed order however the list is ordered', async () => {
    const { host } = await entries([
      entry('feed', VIEW_ENTRY_ORDER.feedHealth, { label: 'kpis.tile.changed' }),
      entry('log', VIEW_ENTRY_ORDER.decisionLog, { label: 'kpis.tile.definition' }),
      entry('settings', VIEW_ENTRY_ORDER.settings, { label: 'kpis.definition.counted' }),
    ]);
    expect(words(one(host, 'h2'))).toBe(strings['views.list.heading']);
    expect(all(host, 'a').map(words)).toEqual([strings['kpis.tile.definition'], strings['kpis.definition.counted'], strings['kpis.tile.changed']]);
    expect(all(host, 'a').map((link) => link.getAttribute('href'))).toEqual(['#/log', '#/settings', '#/feed']);
    expect(all(host, 'a[target]')).toHaveLength(0);
  });

  it('puts all four views of the UX in their order: Decision log, Settings, Dashboards, Data feed health, whatever the folders are called', async () => {
    const { host } = await entries([
      entry('feed', VIEW_ENTRY_ORDER.feedHealth, { label: 'kpis.tile.changed' }),
      entry('dashboards', VIEW_ENTRY_ORDER.dashboards, { label: 'kpis.definition.left-out' }),
      entry('settings', VIEW_ENTRY_ORDER.settings, { label: 'kpis.definition.counted' }),
      entry('log', VIEW_ENTRY_ORDER.decisionLog, { label: 'kpis.tile.definition' }),
    ]);
    expect(all(host, '.cell')).toHaveLength(4);
    expect(all(host, 'a').map((link) => link.getAttribute('href'))).toEqual(['#/log', '#/settings', '#/dashboards', '#/feed']);
  });

  it('leaves no cell for an entry whose feature the status does not list, and shows it when it is listed', async () => {
    const { fixture, host } = await entries([entry('a', 1), entry('b', 2, { feature: 'later' })]);
    expect(all(host, '.cell')).toHaveLength(1);
    frame.features.set(['status', 'later']);
    await settle(fixture);
    expect(all(host, '.cell')).toHaveLength(2);
  });

  it('renders nothing, not even the heading, when no entry is present', async () => {
    const { host } = await entries([entry('a', 1, { feature: 'never' })]);
    expect(host.children).toHaveLength(0);
    expect(words(host)).toBe('');
  });

  it('renders nothing for no entry at all', async () => {
    expect((await entries([])).host.children).toHaveLength(0);
  });

  it('shows a new-tab entry as a link that opens a new tab safely, with the words about the tab, the external-link icon and its under line', async () => {
    const { host } = await entries([entry('dash', 1, { label: 'kpis.tile.changed', opens: { newTab: 'https://example.invalid/dashboard' }, under: UnderComponent }), entry('plain', 2)]);
    const cells = all(host, '.cell');
    const link = one(cells[0], 'a');
    expect(link.getAttribute('href')).toBe('https://example.invalid/dashboard');
    expect(link.getAttribute('target')).toBe('_blank');
    expect(link.getAttribute('rel')).toBe('noopener noreferrer');
    expect(words(link)).toBe(`${strings['kpis.tile.changed']} ${strings['views.entry.new-tab']}`);
    expect(link.querySelector('ocu-icon')?.getAttribute('name')).toBe('external-link');
    expect(words(one(cells[0], '.under'))).toBe('under line');
    expect(one(cells[0], '.under').closest('a')).toBeNull();
    expect(cells[1].querySelector('.under')).toBeNull();
    expect(one(cells[1], 'a').querySelector('ocu-icon')?.getAttribute('name')).toBe('chevron-right');
    expect(cells[1].querySelector('[target]')).toBeNull();
  });
});

describe('entries collected from areas', () => {
  it('reach the list as declared: an area\'s `entry` becomes a cell of its folder', async () => {
    const declared = entriesOf('zz', { feature: 'status', entry: { order: VIEW_ENTRY_ORDER.settings, label: 'kpis.tile.definition', opens: { route: '/zz' } } });
    const { host } = await entries(declared);
    expect(all(host, 'a').map((link) => link.getAttribute('href'))).toEqual(['#/zz']);
  });
});
