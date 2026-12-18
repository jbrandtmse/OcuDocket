import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { beforeEach, describe, expect, it } from 'vitest';

import { areaRoutes, viewEntries } from '../../generated/areas';
import { strings } from '../../generated/strings';
import { VIEW_ENTRIES } from '../other-views/entries';
import { ViewEntriesComponent } from '../other-views/view-entries.component';
import { VIEW_ENTRY_ORDER } from '../shell/area';
import { withHome } from '../shell/app.routes';
import { Frame } from '../shell/frame';
import { area } from './area';
import { routes } from './routes';

// Tier 1 of the log area: its feature, its one entry first under "Other views", its route, and both absent while the status does not
// list the `log` feature, under jsdom. The generated lists are the ones the build collects from the area folders.

const frame = { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status', 'kpis', 'log']), guideOn: signal(true) };

beforeEach(() => {
  frame.features.set(['status', 'kpis', 'log']);
  frame.guideOn.set(true);
  TestBed.configureTestingModule({ providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: frame }] });
});

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
  fixture.detectChanges();
}

describe('the log area', () => {
  it('declares the feature log and one entry: the title, first in order, opening the route log, with no slot', () => {
    expect(area.feature).toBe('log');
    expect(area.slot).toBeUndefined();
    expect(area.entry?.order).toBe(VIEW_ENTRY_ORDER.decisionLog);
    expect(area.entry?.label).toBe('log.view.title');
    expect(area.entry?.opens).toEqual({ route: '/log' });
  });

  it('is collected by the generators: its route, and its entry first of all the entries', () => {
    expect(routes.map((route) => route.path)).toEqual(['log', 'log/decisions/:uid']);
    expect(areaRoutes.filter((route) => route.feature === 'log').map((route) => route.path)).toEqual(['log', 'log/decisions/:uid']);
    const mine = viewEntries.filter((entry) => entry.folder === 'log');
    expect(mine).toHaveLength(1);
    expect(viewEntries.filter((entry) => entry.order <= mine[0].order)).toEqual(mine);
  });

  it('ENTRY_FIRST: "Other views" lists "Decision log" first, with the guide on and off, and the link opens #/log', async () => {
    TestBed.overrideProvider(VIEW_ENTRIES, { useValue: viewEntries });
    const fixture = TestBed.createComponent(ViewEntriesComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    const links = (): HTMLElement[] => all(host, 'a');
    expect(words(links()[0])).toBe(strings['log.view.title']);
    expect(links()[0].getAttribute('href')).toBe('#/log');
    frame.guideOn.set(false);
    await settle(fixture);
    expect(words(links()[0])).toBe(strings['log.view.title']);
  });

  it('ENTRY_ABSENT: with no log feature there is no entry, no disabled control and no empty cell', async () => {
    frame.features.set(['status', 'kpis']);
    TestBed.overrideProvider(VIEW_ENTRIES, { useValue: viewEntries });
    const fixture = TestBed.createComponent(ViewEntriesComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(all(host, 'a').map(words)).not.toContain(strings['log.view.title']);
    expect(host.querySelector('[disabled], [aria-disabled="true"]')).toBeNull();
    expect(all(host, '.cell').every((cell) => words(cell) !== '')).toBe(true);
  });

  it('ENTRY_ABSENT: the route is matched only while the log feature is listed, else the address falls to home', async () => {
    const tree = withHome(areaRoutes);
    const found = tree.find((route) => route.path === 'log');
    expect(found?.data?.['feature']).toBe('log');
    const matchers = found?.canMatch ?? [];
    expect(matchers).toHaveLength(1);
    const matches = async (): Promise<boolean> => TestBed.runInInjectionContext(() => (matchers[0] as (route: unknown) => Promise<boolean>)(found));
    (frame as unknown as { whenAnswered: () => Promise<void> }).whenAnswered = () => Promise.resolve();
    expect(await matches()).toBe(true);
    frame.features.set(['status', 'kpis']);
    expect(await matches()).toBe(false);
  });
});
