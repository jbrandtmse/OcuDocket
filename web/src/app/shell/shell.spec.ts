import { PlatformLocation } from '@angular/common';
import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Router, Routes, provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { areaRoutes, homeSlots } from '../../generated/areas';
import { strings } from '../../generated/strings';
import { AreaInfo, AreaViewEntry, HOME_SLOT_ORDER, HomeSlot, VIEW_ENTRY_ORDER, entriesOf, invalidRoutePaths, routesOf, slotsOf, sortEntries, sortSlots } from './area';
import { routes, withHome } from './app.routes';
import { Frame } from './frame';
import { HOME_SLOTS, HomeComponent } from './home.component';
import { RootComponent } from './root.component';
import { Session } from './session';
import { TextPipe, around, fill } from './text.pipe';

@Component({ selector: 'ocu-spec-one', template: '' })
class OneComponent {}

@Component({ selector: 'ocu-spec-two', template: '' })
class TwoComponent {}

@Component({ selector: 'ocu-spec-three', template: '' })
class ThreeComponent {}

@Component({ selector: 'ocu-spec-four', template: '' })
class FourComponent {}

@Component({ selector: 'ocu-spec-five', template: '' })
class FiveComponent {}

@Component({ selector: 'ocu-spec-six', template: '' })
class SixComponent {}

function slot(folder: string, order: number, type: new () => unknown): HomeSlot {
  return { folder, feature: folder, order, component: () => Promise.resolve(type as never) };
}

const envelope = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: '1-0', data: {} };

/** Replaces the network: every call is recorded as "METHOD /path", and the handler answers it. */
function stubNetwork(handler: (call: string, headers: Record<string, string>) => Response | undefined): string[] {
  const calls: string[] = [];
  vi.stubGlobal('fetch', async (url: string, init: { method: string; headers: Record<string, string> }) => {
    const call = `${init.method} ${new URL(url, 'http://localhost').pathname}`;
    calls.push(call);
    const answer = handler(call, init.headers);
    if (answer === undefined) throw new TypeError('network');
    return answer;
  });
  return calls;
}

const answers = (call: string): Response | undefined => {
  if (call.endsWith('/sign-in.json')) return new Response(JSON.stringify({ demo: false }), { status: 200 });
  if (call.endsWith('/status')) return new Response(JSON.stringify(envelope), { status: 200 });
  if (call.endsWith('/logout')) return new Response('', { status: 200 });
  return undefined;
};

const pair = { access_token: 'A1', refresh_token: 'R1', sub: 'sam', iat: 1, exp: 2 };

@Component({ selector: 'ocu-spec-probe', template: 'probe-view' })
class ProbeComponent {}

describe('ocu-root', () => {
  beforeEach(() => {
    sessionStorage.clear();
    vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
  });

  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
    history.replaceState(null, '', `${location.pathname}${location.search}`);
  });

  function provide(extra: Routes = []): void {
    TestBed.configureTestingModule({ providers: [provideRouter([...extra, ...routes], withHashLocation()), { provide: HOME_SLOTS, useValue: [] }] });
  }

  it('renders ocu-home at the hash route #/ for a tab that holds a session, with the brand and Sign out in the header', async () => {
    stubNetwork(answers);
    provide();
    TestBed.inject(Session).store(pair);
    const fixture = TestBed.createComponent(RootComponent);
    await TestBed.inject(Router).navigateByUrl('/');
    const element = fixture.nativeElement as HTMLElement;
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(element.querySelector('ocu-home')).not.toBeNull();
    });
    expect(element.querySelector('ocu-app-header ocu-brand')).not.toBeNull();
    expect(element.querySelector('ocu-sign-in')).toBeNull();
    expect(element.querySelector('ocu-app-header button.link-standalone')?.textContent?.trim()).toBe(strings['shell.sign-out.link']);
    expect(element.querySelectorAll('button.link-standalone').length).toBe(1);
  });

  it('renders the sign-in instead of the routed view for a tab with no token, and calls only sign-in.json', async () => {
    const calls = stubNetwork(answers);
    provide();
    const fixture = TestBed.createComponent(RootComponent);
    await TestBed.inject(Router).navigateByUrl('/');
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect((fixture.nativeElement as HTMLElement).querySelector('form')).not.toBeNull();
    });
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('ocu-sign-in')).not.toBeNull();
    expect(element.querySelector('router-outlet')).toBeNull();
    expect(element.querySelector('ocu-home')).toBeNull();
    expect(calls).toEqual(['GET /ocudocket/sign-in.json']);
  });

  it('keeps the address the tab was opened on and shows it after a good sign-in', async () => {
    const calls = stubNetwork((call) => (call.endsWith('/login') ? new Response(JSON.stringify(pair), { status: 200 }) : answers(call)));
    provide([{ path: 'probe', component: ProbeComponent }]);
    const place = TestBed.inject(PlatformLocation);
    place.replaceState(null, '', '#/probe');
    const router = TestBed.inject(Router);
    const fixture = TestBed.createComponent(RootComponent);
    const element = fixture.nativeElement as HTMLElement;
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(element.querySelector('form')).not.toBeNull();
    });
    expect([place.hash, router.url]).toEqual(['#/probe', '/']);
    expect(element.querySelector('ocu-spec-probe')).toBeNull();
    (element.querySelector('#ocu-sign-in-name') as HTMLInputElement).value = 'sam';
    (element.querySelector('#ocu-sign-in-password') as HTMLInputElement).value = 'ocudocket';
    (element.querySelector('ocu-button-primary button') as HTMLButtonElement).click();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(element.querySelector('ocu-spec-probe')?.textContent).toBe('probe-view');
    });
    expect([place.hash, router.url]).toEqual(['#/probe', '/probe']);
    await vi.waitFor(() => expect(calls.filter((call) => call.endsWith('/status')).length).toBe(1));
  });

  it('reads the status at start with a stored session, each read with the token', async () => {
    const seen: string[] = [];
    stubNetwork((call, headers) => {
      if (call.endsWith('/status')) seen.push(headers['Authorization']);
      return answers(call);
    });
    provide();
    TestBed.inject(Session).store(pair);
    const fixture = TestBed.createComponent(RootComponent);
    await fixture.whenStable();
    await vi.waitFor(() => expect(TestBed.inject(Session).status()).not.toBeNull());
    expect(seen.length).toBeGreaterThanOrEqual(1);
    expect(seen.every((header) => header === 'Bearer A1'), 'every status read carries the token').toBe(true);
  });

  it('shows the sign-in with the session-ended notice, on the same address, when a refused call cannot be renewed', async () => {
    const calls = stubNetwork((call) => {
      if (call.endsWith('/status') || call.endsWith('/refresh')) return new Response('', { status: 401 });
      return answers(call);
    });
    provide([{ path: 'probe', component: ProbeComponent }]);
    TestBed.inject(Session).store(pair);
    const fixture = TestBed.createComponent(RootComponent);
    const router = TestBed.inject(Router);
    await router.navigateByUrl('/probe');
    const element = fixture.nativeElement as HTMLElement;
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(element.querySelector('ocu-sign-in ocu-result-notice')).not.toBeNull();
    });
    expect(element.querySelector('ocu-result-notice')?.textContent?.trim()).toBe(strings['shell.sign-in.ended']);
    expect(element.querySelector('ocu-spec-probe')).toBeNull();
    expect(sessionStorage.length).toBe(0);
    expect([TestBed.inject(PlatformLocation).hash, router.url]).toEqual(['#/probe', '/probe']);
    expect(calls.filter((call) => call.endsWith('/refresh')).length).toBe(1);
  });

  it('shows the failure notice in place of the form, with the tokens gone and the address kept, when the refresh is refused and sign-in.json cannot be read', async () => {
    stubNetwork((call) => {
      if (call.endsWith('/status') || call.endsWith('/refresh')) return new Response('', { status: 401 });
      if (call.endsWith('/sign-in.json')) return new Response('<html></html>', { status: 200 });
      return answers(call);
    });
    provide();
    TestBed.inject(Session).store(pair);
    const fixture = TestBed.createComponent(RootComponent);
    const router = TestBed.inject(Router);
    await router.navigateByUrl('/');
    const element = fixture.nativeElement as HTMLElement;
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(element.querySelector('ocu-sign-in ocu-failure-notice')).not.toBeNull();
    });
    expect(element.querySelector('ocu-sign-in form')).toBeNull();
    expect(element.querySelector('ocu-sign-in ocu-brand')).not.toBeNull();
    expect(element.querySelector('ocu-home')).toBeNull();
    expect(sessionStorage.length).toBe(0);
    expect(TestBed.inject(Session).signedIn()).toBe(false);
    expect(router.url).toBe('/');
  });

  it('signs out at once with no question, and shows the sign-in with the signed-out notice on the same address', async () => {
    const calls = stubNetwork(answers);
    provide([{ path: 'probe', component: ProbeComponent }]);
    const dialogs = [vi.spyOn(window, 'alert'), vi.spyOn(window, 'confirm')];
    TestBed.inject(Session).store(pair);
    const fixture = TestBed.createComponent(RootComponent);
    const router = TestBed.inject(Router);
    await router.navigateByUrl('/probe');
    const element = fixture.nativeElement as HTMLElement;
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(element.querySelector('ocu-app-header button.link-standalone')).not.toBeNull();
    });
    (element.querySelector('ocu-app-header button.link-standalone') as HTMLButtonElement).click();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(element.querySelector('ocu-result-notice')).not.toBeNull();
    });
    expect(calls.filter((call) => call.startsWith('POST ') && call.endsWith('/logout')).length).toBe(1);
    expect(element.querySelector('ocu-result-notice')?.textContent?.trim()).toBe(strings['shell.sign-in.signed-out']);
    expect(element.querySelector('ocu-spec-probe')).toBeNull();
    expect(sessionStorage.length).toBe(0);
    expect([TestBed.inject(PlatformLocation).hash, router.url]).toEqual(['#/probe', '/probe']);
    for (const dialog of dialogs) expect(dialog).not.toHaveBeenCalled();
  });
});

describe('ocu-home', () => {
  /** Renders the home view with the status listing `features`; the slots are the first element after the narrow line. */
  async function render(slots: HomeSlot[], features: string[] = slots.map((entry) => entry.feature)): Promise<HTMLElement> {
    TestBed.configureTestingModule({ providers: [{ provide: HOME_SLOTS, useValue: slots }] });
    TestBed.inject(Session).status.set({ ...envelope, data: { features } } as never);
    const fixture = TestBed.createComponent(HomeComponent);
    await fixture.whenStable();
    return fixture.nativeElement as HTMLElement;
  }
  const slotTags = (element: HTMLElement): string[] => Array.from(element.children).filter((child) => !child.classList.contains('narrow')).map((child) => child.tagName.toLowerCase());

  it('renders the slots by order, then by folder name', async () => {
    const element = await render([slot('b-area', 2, ThreeComponent), slot('z-area', 1, TwoComponent), slot('a-area', 1, OneComponent)]);
    expect(slotTags(element)).toEqual(['ocu-spec-one', 'ocu-spec-two', 'ocu-spec-three']);
  });

  it('renders every HOME_SLOT_ORDER value in the fixed order, however the list is ordered', async () => {
    const types = [OneComponent, TwoComponent, ThreeComponent, FourComponent, FiveComponent, SixComponent];
    const entries = Object.entries(HOME_SLOT_ORDER).map(([name, order], index) => slot(name, order, types[index] as new () => unknown));
    const element = await render([...entries].reverse());
    expect(Object.keys(HOME_SLOT_ORDER)).toEqual(['decisionCount', 'decisionList', 'todo', 'kpis', 'taskWays', 'otherViews']);
    expect(Object.values(HOME_SLOT_ORDER)).toEqual([10, 20, 30, 40, 50, 60]);
    expect(slotTags(element)).toEqual(['ocu-spec-one', 'ocu-spec-two', 'ocu-spec-three', 'ocu-spec-four', 'ocu-spec-five', 'ocu-spec-six']);
  });

  it('drops a slot whose feature the status does not list: no element and no empty space', async () => {
    const element = await render([slot('a', 1, OneComponent), slot('b', 2, TwoComponent)], ['a']);
    expect(slotTags(element)).toEqual(['ocu-spec-one']);
    expect(element.querySelector('ocu-spec-two')).toBeNull();
  });

  it('shows a guide-only slot only while the guide is on', async () => {
    const element = await render([{ ...slot('a', 1, OneComponent), guideOnly: true }, slot('b', 2, TwoComponent)]);
    const fixtureFrame = TestBed.inject(Frame);
    expect(slotTags(element)).toEqual(['ocu-spec-one', 'ocu-spec-two']);
    fixtureFrame.guideOn.set(false);
    TestBed.tick();
    expect(slotTags(element)).toEqual(['ocu-spec-two']);
  });

  it('renders only the narrow-window line when no area has a slot', async () => {
    const element = await render([]);
    expect(element.children.length).toBe(1);
    expect(element.querySelector('.narrow')?.textContent).toBe(strings['shell.frame.narrow']);
  });

  it('takes its slots from the generated homeSlots when nothing else is provided', () => {
    TestBed.configureTestingModule({});
    expect(TestBed.inject(HOME_SLOTS)).toBe(homeSlots);
  });
});

describe('the area lists', () => {
  const info: AreaInfo = { feature: 'zz', slot: { order: 3, component: () => Promise.resolve(OneComponent) } };

  it('carry the feature of their area on every route and slot', () => {
    expect(routesOf(info, [{ path: 'zz/:uid' }]).map((route) => route.feature)).toEqual(['zz']);
    expect(slotsOf('zz-area', info).map((entry) => entry.feature)).toEqual(['zz']);
    expect(slotsOf('zz-area', { feature: 'zz' })).toEqual([]);
  });

  it('carry a guide-only slot as such, and a slot that is not as it was', () => {
    expect(slotsOf('zz-area', { feature: 'zz', slot: { order: 50, component: info.slot!.component, guideOnly: true } })[0].guideOnly).toBe(true);
    expect('guideOnly' in slotsOf('zz-area', info)[0]).toBe(false);
  });

  it('reach the router with the feature in the route data and not on the route itself', () => {
    const [home, area] = withHome([{ path: 'zz/:uid', feature: 'zz', data: { kept: 1 } }]);
    expect(home.path).toBe('');
    expect(area).toMatchObject({ path: 'zz/:uid', data: { kept: 1, feature: 'zz' } });
    expect(area.canMatch?.length).toBe(1);
  });

  it('sort slots by order, then by folder name', () => {
    expect(sortSlots([slot('b', 1, OneComponent), slot('a', 2, OneComponent), slot('a2', 1, OneComponent)]).map((entry) => entry.folder)).toEqual(['a2', 'b', 'a']);
  });

  it('carry an area\'s entry with its folder and feature, and none for an area that declares none', () => {
    const entry = { order: VIEW_ENTRY_ORDER.settings, label: 'shell.view.home', opens: { route: '/zz' } } as const;
    expect(entriesOf('zz-area', { feature: 'zz', entry })).toEqual([{ ...entry, folder: 'zz-area', feature: 'zz' }]);
    expect(entriesOf('zz-area', info)).toEqual([]);
  });

  it('sort entries by order, then by folder name, and leave the given list as it was', () => {
    const entry = (folder: string, order: number): AreaViewEntry => ({ folder, feature: folder, order, label: 'shell.view.home', opens: { route: `/${folder}` } });
    const given = [entry('b', 1), entry('a', 2), entry('a2', 1)];
    expect(sortEntries(given).map((found) => found.folder)).toEqual(['a2', 'b', 'a']);
    expect(given.map((found) => found.folder)).toEqual(['b', 'a', 'a2']);
  });

  it('fix the order of the four entries of "Other views"', () => {
    expect(Object.keys(VIEW_ENTRY_ORDER)).toEqual(['decisionLog', 'settings', 'dashboards', 'feedHealth']);
    expect(Object.values(VIEW_ENTRY_ORDER)).toEqual([10, 20, 30, 40]);
  });

  it('hold only route paths with at most one parameter, and it is :uid', () => {
    const paths = areaRoutes.map((route) => route.path ?? '');
    expect(invalidRoutePaths(areaRoutes), `route paths: ${paths.join(', ')}`).toEqual([]);
  });

  it('name a route path whose parameter is not :uid or that has two', () => {
    expect(invalidRoutePaths([{ path: 'a/:id' }, { path: 'a/:uid/:x' }, { path: 'a/:uid' }, { path: 'b', children: [{ path: ':x' }] }])).toEqual(['a/:id', 'a/:uid/:x', 'b/:x']);
  });
});

describe('ocuText', () => {
  it('shows a catalog string and fills its parameters', () => {
    const pipe = new TextPipe();
    expect(pipe.transform('shell.failure.try-again')).toBe('Try again');
    expect(pipe.transform('shell.header.as-of', { date: 'Friday, December 11, 2026' })).toBe('Data as of Friday, December 11, 2026');
    expect(pipe.transform('shell.header.as-of')).toBe('Data as of {date}');
  });

  it('splits a template at its placeholder: the text before it and the text after it', () => {
    expect(around('shell.header.as-of', 'date')).toEqual({ before: 'Data as of ', after: '' });
    expect(around('shell.header.as-of', 'nothing')).toEqual({ before: 'Data as of {date}', after: '' });
  });

  it('reads a placeholder as the server does, and fills only from the parameters themselves', () => {
    expect(fill('{as-of} and {row_id}', { 'as-of': 'today', row_id: 7 })).toBe('today and 7');
    expect(fill('{constructor} {toString}', {})).toBe('{constructor} {toString}');
  });
});
