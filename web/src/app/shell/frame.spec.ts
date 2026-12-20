import { PlatformLocation } from '@angular/common';
import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { strings } from '../../generated/strings';
import { AppHeaderComponent } from './app-header.component';
import { formatInstant } from './clock-time';
import { DemoResetInfoComponent } from './demo-reset-info.component';
import { withHome } from './app.routes';
import { FRAME_PARTS, Frame, POLL_MS } from './frame';
import { HOME_SLOTS } from './home.component';
import { RootComponent } from './root.component';
import { SESSION_KEY, Session } from './session';
import { ViewComponent } from './view.component';

// Tier 1 of the frame: the status polling, the shared first-load, no-answer and banner states, the reset number, the hooks views
// read, the header's readouts, the not-found route and the feature check. The network is a stub that records every status read;
// the polling tests run on fake timers, the root tests on real ones.

const pair = { access_token: 'A1', refresh_token: 'R1', sub: 'sam', iat: 1, exp: 2 };
const STARTS_FRESH_AT = '2026-12-11T15:19:00Z';

interface Server {
  reads: number[];
  signInReads: number;
  stateVersion: string;
  features: string[];
  changesStopped: boolean;
  resetNumber: number;
  startsFreshAt: string | null;
  capturedAt: string | null;
  asOfText: string;
  failing: boolean;
  /** While set, a status read waits for it before it answers. */
  hold: Promise<void> | null;
  /** The platform refuses the tokens: the status call and the refresh answer 401. */
  refused: boolean;
  demo: boolean | 'unreadable';
}

/** Replaces the network. The returned object is the instance's state: change it between reads. */
function serve(overrides: Partial<Server> = {}): Server {
  const server: Server = {
    reads: [],
    signInReads: 0,
    stateVersion: '1-0',
    features: ['zz'],
    changesStopped: false,
    resetNumber: 1,
    startsFreshAt: null,
    capturedAt: null,
    asOfText: 'Friday, December 11, 2026',
    failing: false,
    hold: null,
    refused: false,
    demo: false,
    ...overrides,
  };
  vi.stubGlobal('fetch', async (url: string) => {
    const path = new URL(url, 'http://localhost').pathname;
    if (path.endsWith('/sign-in.json')) {
      server.signInReads += 1;
      if (server.demo === 'unreadable') return new Response('<html></html>', { status: 200 });
      return new Response(JSON.stringify(server.demo ? { demo: true, name: 'Demo visitor', password: 'x' } : { demo: false }), { status: 200 });
    }
    if (path.endsWith('/status')) {
      server.reads.push(Date.now());
      const hold = server.hold;
      if (hold !== null) await hold;
      if (server.refused) return new Response('', { status: 401 });
      if (server.failing) throw new TypeError('network');
      const data = {
        stateVersion: server.stateVersion,
        capturedAt: server.capturedAt,
        resetNumber: server.resetNumber,
        restoredAt: null,
        startsFreshAt: server.startsFreshAt,
        changesStopped: server.changesStopped,
        serverTime: '2026-12-11T15:00:00Z',
        features: server.features,
      };
      return new Response(JSON.stringify({ asOf: '2026-12-11', asOfText: server.asOfText, dataset: 'd', stateVersion: server.stateVersion, data }), { status: 200 });
    }
    if (path.endsWith('/logout')) return new Response('', { status: 200 });
    if (path.endsWith('/refresh') && server.refused) return new Response('', { status: 401 });
    throw new TypeError('network');
  });
  return server;
}

let visibility: 'visible' | 'hidden' = 'visible';

function setVisibility(state: 'visible' | 'hidden'): void {
  visibility = state;
  document.dispatchEvent(new Event('visibilitychange'));
}

beforeEach(() => {
  sessionStorage.clear();
  visibility = 'visible';
  Object.defineProperty(document, 'visibilityState', { configurable: true, get: () => visibility });
  vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
});

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
  delete (document as unknown as Record<string, unknown>)['visibilityState'];
  history.replaceState(null, '', `${location.pathname}${location.search}`);
});

function signedInFrame(): { frame: Frame; session: Session } {
  const session = TestBed.inject(Session);
  session.store(pair);
  return { frame: TestBed.inject(Frame), session };
}

describe('Frame polling', () => {
  beforeEach(() => {
    vi.useFakeTimers({ toFake: ['setInterval', 'clearInterval', 'setTimeout', 'clearTimeout', 'Date'] });
  });

  it('reads the status at once, then at most 5 s apart while the screen is visible', async () => {
    const server = serve();
    const { frame } = signedInFrame();
    frame.start();
    await vi.advanceTimersByTimeAsync(0);
    expect(server.reads.length).toBe(1);
    await vi.advanceTimersByTimeAsync(20_000);
    expect(POLL_MS).toBeLessThanOrEqual(5000);
    expect(server.reads.length).toBeGreaterThanOrEqual(5);
    const gaps = server.reads.slice(1).map((at, index) => at - server.reads[index]);
    expect(Math.max(...gaps)).toBeLessThanOrEqual(5000);
    frame.stop();
  });

  it('makes no read while the page is hidden, and one at once when it becomes visible', async () => {
    const server = serve();
    const { frame } = signedInFrame();
    frame.start();
    await vi.advanceTimersByTimeAsync(0);
    setVisibility('hidden');
    const before = server.reads.length;
    await vi.advanceTimersByTimeAsync(20_000);
    expect(server.reads.length).toBe(before);
    setVisibility('visible');
    await vi.advanceTimersByTimeAsync(0);
    expect(server.reads.length).toBe(before + 1);
    frame.stop();
  });

  it('makes no read after stop, or while the tab holds no token', async () => {
    const server = serve();
    const { frame, session } = signedInFrame();
    frame.start();
    await vi.advanceTimersByTimeAsync(0);
    session.clear();
    const before = server.reads.length;
    await vi.advanceTimersByTimeAsync(20_000);
    expect(server.reads.length).toBe(before);
    frame.stop();
    session.store(pair);
    await vi.advanceTimersByTimeAsync(20_000);
    expect(server.reads.length).toBe(before);
  });

  it('applies a new state version at once, and holds it while a pause is held, applying the latest when the last pause is released', async () => {
    const server = serve();
    const { frame } = signedInFrame();
    frame.start();
    await vi.advanceTimersByTimeAsync(0);
    expect(frame.version()).toBe('1-0');
    server.stateVersion = '1-1';
    await vi.advanceTimersByTimeAsync(POLL_MS);
    expect(frame.version()).toBe('1-1');
    const first = frame.pause();
    const second = frame.pause();
    server.stateVersion = '1-2';
    await vi.advanceTimersByTimeAsync(POLL_MS);
    server.stateVersion = '1-3';
    await vi.advanceTimersByTimeAsync(POLL_MS);
    expect(frame.version()).toBe('1-1');
    first();
    first();
    expect(frame.version()).toBe('1-1');
    second();
    expect(frame.version()).toBe('1-3');
    frame.stop();
  });

  it('shows no notice after one failed read, and the notice after two in a row; the next answer removes it and the figures stay', async () => {
    const server = serve();
    const { frame } = signedInFrame();
    frame.start();
    await vi.advanceTimersByTimeAsync(0);
    expect(frame.phase()).toBe('ready');
    server.failing = true;
    await vi.advanceTimersByTimeAsync(POLL_MS);
    expect(frame.noAnswer()).toBe(false);
    await vi.advanceTimersByTimeAsync(POLL_MS);
    expect(frame.noAnswer()).toBe(true);
    expect(frame.asOfText()).toBe('Friday, December 11, 2026');
    await vi.advanceTimersByTimeAsync(POLL_MS);
    expect(frame.noAnswer()).toBe(true);
    server.failing = false;
    await vi.advanceTimersByTimeAsync(POLL_MS);
    expect(frame.noAnswer()).toBe(false);
    server.failing = true;
    await vi.advanceTimersByTimeAsync(POLL_MS);
    expect(frame.noAnswer()).toBe(false);
    frame.stop();
  });

  it('fails the first load on one failed read, keeps polling, and the first answer makes the frame ready', async () => {
    const server = serve({ failing: true });
    const { frame } = signedInFrame();
    frame.start();
    await vi.advanceTimersByTimeAsync(0);
    expect(frame.phase()).toBe('failed');
    expect(frame.noAnswer()).toBe(false);
    await vi.advanceTimersByTimeAsync(POLL_MS);
    expect(server.reads.length).toBe(2);
    expect(frame.noAnswer()).toBe(false);
    server.failing = false;
    await vi.advanceTimersByTimeAsync(POLL_MS);
    expect(frame.phase()).toBe('ready');
    frame.stop();
  });

  it('counts a read that stays unanswered as reads with no answer, starts no second read meanwhile, and takes its late answer', async () => {
    const server = serve();
    const { frame } = signedInFrame();
    frame.start();
    await vi.advanceTimersByTimeAsync(0);
    expect(frame.phase()).toBe('ready');
    let answer: () => void = () => undefined;
    server.hold = new Promise<void>((resolve) => {
      answer = resolve;
    });
    await vi.advanceTimersByTimeAsync(POLL_MS);
    const reads = server.reads.length;
    server.hold = null;
    await vi.advanceTimersByTimeAsync(POLL_MS);
    expect(frame.noAnswer()).toBe(false);
    await vi.advanceTimersByTimeAsync(2 * POLL_MS);
    expect(frame.noAnswer()).toBe(true);
    expect(server.reads.length).toBe(reads);
    answer();
    await vi.advanceTimersByTimeAsync(0);
    expect(frame.noAnswer()).toBe(false);
    frame.stop();
  });

  it('reads once more at once on refresh, and a refresh made during a read joins it', async () => {
    const server = serve();
    const { frame } = signedInFrame();
    frame.start();
    await vi.advanceTimersByTimeAsync(0);
    const before = server.reads.length;
    await Promise.all([frame.refresh(), frame.refresh()]);
    expect(server.reads.length).toBe(before + 1);
    frame.stop();
  });
});

describe('Frame state', () => {
  async function started(overrides: Partial<Server> = {}): Promise<{ server: Server; frame: Frame; session: Session }> {
    const server = serve(overrides);
    const { frame, session } = signedInFrame();
    frame.start();
    await frame.whenAnswered();
    return { server, frame, session };
  }

  async function nextAnswer(frame: Frame): Promise<void> {
    await frame.refresh();
  }

  it('says there is a saved copy when the status gives the time it was captured', async () => {
    const { frame } = await started({ capturedAt: '2026-12-11T14:00:00Z' });
    expect(frame.savedCopy()).toBe(true);
  });

  it('says there is no saved copy when the status gives no capture time (an IPM install)', async () => {
    const { frame } = await started({ capturedAt: null });
    expect(frame.savedCopy()).toBe(false);
  });

  it('exposes the as-of text (never the as-of date), the features, the changes-stopped flag and the time the list starts fresh', async () => {
    const { frame } = await started({ features: ['a', 'b'], changesStopped: true, startsFreshAt: STARTS_FRESH_AT });
    expect([frame.asOfText(), frame.features(), frame.changesStopped(), frame.startsFreshAt()]).toEqual(['Friday, December 11, 2026', ['a', 'b'], true, STARTS_FRESH_AT]);
  });

  it('keeps no state of a sign-in after stop', async () => {
    const { frame, session } = await started({ changesStopped: false, demo: true });
    await vi.waitFor(() => expect(frame.demo()).toBe(true));
    frame.notAvailable();
    session.clear();
    frame.stop();
    expect([frame.phase(), frame.banner(), frame.version(), frame.demo()]).toEqual(['idle', null, null, false]);
  });

  it('takes banner 2 with it at a stop: the next sign-in on the same reset number shows no banner', async () => {
    const { server, frame, session } = await started({ resetNumber: 3 });
    server.resetNumber = 4;
    await nextAnswer(frame);
    expect(frame.banner()).toBe(2);
    session.clear();
    frame.stop();
    expect(frame.banner()).toBeNull();
    session.store(pair);
    frame.start();
    await frame.whenAnswered();
    expect(frame.banner()).toBeNull();
    frame.stop();
  });

  it('ignores the answer of sign-in.json that arrives after a stop', async () => {
    const server = serve({ demo: true });
    const { frame } = signedInFrame();
    frame.start();
    frame.stop();
    await vi.waitFor(() => expect(server.signInReads).toBe(1));
    await new Promise<void>((resolve) => setTimeout(resolve, 20));
    expect(frame.demo()).toBe(false);
  });

  it('gives a view the first version at the first answer even when a pause was taken before it', async () => {
    const server = serve({ stateVersion: '5-0' });
    const { frame } = signedInFrame();
    frame.start();
    const release = frame.pause();
    await frame.whenAnswered();
    expect(frame.version()).toBe('5-0');
    await nextAnswer(frame); // settles the first read, which a refresh made at once would join
    server.stateVersion = '6-0';
    await nextAnswer(frame);
    expect(frame.version()).toBe('5-0');
    release();
    expect(frame.version()).toBe('6-0');
    frame.stop();
  });

  it('holds no pause over a stop: the next sign-in applies a new version, and a late release does nothing', async () => {
    const { server, frame, session } = await started();
    const release = frame.pause();
    frame.stop();
    session.store(pair);
    frame.start();
    await frame.whenAnswered();
    server.stateVersion = '2-0';
    await vi.waitFor(async () => {
      await frame.refresh();
      expect(frame.version()).toBe('2-0');
    });
    release();
    server.stateVersion = '3-0';
    await vi.waitFor(async () => {
      await frame.refresh();
      expect(frame.version()).toBe('3-0');
    });
    frame.stop();
  });

  it('reads the demo flag of sign-in.json once per start: true on the demo, false on a local install, false when the file cannot be read', async () => {
    for (const [demo, expected] of [[true, true], [false, false], ['unreadable', false]] as const) {
      TestBed.resetTestingModule();
      sessionStorage.clear();
      const { frame, server } = await started({ demo });
      await vi.waitFor(() => expect(server.signInReads).toBe(1));
      await new Promise<void>((resolve) => setTimeout(resolve, 20));
      expect(frame.demo()).toBe(expected);
      frame.stop();
    }
  });

  describe('the banner', () => {
    it('shows the lowest number only, in any combination', async () => {
      const { server, frame, session } = await started({ resetNumber: 4 });
      server.resetNumber = 5;
      server.changesStopped = true;
      frame.notAvailable();
      await nextAnswer(frame);
      expect(frame.banner()).toBe(1);
      server.changesStopped = false;
      await nextAnswer(frame);
      expect(frame.banner()).toBe(2);
      frame.pressStarted();
      expect(frame.banner()).toBe(3);
      frame.closeBanner();
      expect(frame.banner()).toBeNull();
      expect(session.signedIn()).toBe(true);
    });

    it('is the warning banner while changes are stopped, and goes when they are not', async () => {
      const { server, frame } = await started({ changesStopped: true });
      expect(frame.banner()).toBe(1);
      server.changesStopped = false;
      await nextAnswer(frame);
      expect(frame.changesStopped()).toBe(false);
      expect(frame.banner()).toBeNull();
    });

    it('shows banner 3 until it is closed', async () => {
      const { frame } = await started();
      frame.notAvailable();
      expect(frame.banner()).toBe(3);
      frame.closeBanner();
      expect(frame.banner()).toBeNull();
    });

    it('drops banner 3 at a navigation away from home, and keeps it at home', async () => {
      TestBed.configureTestingModule({ providers: [provideRouter([{ path: '', component: ProbeView }, { path: 'other', component: ProbeView }], withHashLocation())] });
      const { frame } = await started();
      const router = TestBed.inject(Router);
      await router.navigateByUrl('/');
      frame.notAvailable();
      await router.navigateByUrl('/');
      expect(frame.banner()).toBe(3);
      await router.navigateByUrl('/other');
      expect(frame.banner()).toBeNull();
    });
  });

  describe('the reset number', () => {
    it('is stored at the first answer after a sign-in with no banner, and the same number moves nothing', async () => {
      const { frame } = await started({ resetNumber: 3 });
      expect(JSON.parse(sessionStorage.getItem(SESSION_KEY) ?? 'null')).toMatchObject({ access: 'A1', refresh: 'R1', resetNumber: 3 });
      expect(frame.banner()).toBeNull();
      await nextAnswer(frame);
      expect(frame.banner()).toBeNull();
    });

    it('shows banner 2 once for a different number, however far it moved, and stores it', async () => {
      const { server, frame } = await started({ resetNumber: 3 });
      server.resetNumber = 9;
      await nextAnswer(frame);
      expect(frame.banner()).toBe(2);
      expect(JSON.parse(sessionStorage.getItem(SESSION_KEY) ?? 'null').resetNumber).toBe(9);
      await nextAnswer(frame);
      frame.pressStarted();
      expect(frame.banner()).toBeNull();
      await nextAnswer(frame);
      expect(frame.banner()).toBeNull();
    });

    it('keeps the stored number when the tokens are cleared, so the next sign-in shows banner 2 when it moved', async () => {
      const { server, frame, session } = await started({ resetNumber: 3 });
      frame.stop();
      session.clear();
      expect(JSON.parse(sessionStorage.getItem(SESSION_KEY) ?? 'null')).toEqual({ resetNumber: 3 });
      server.resetNumber = 4;
      session.store(pair);
      frame.start();
      await frame.whenAnswered();
      expect(frame.banner()).toBe(2);
    });

    it('shows no banner at the first answer of a tab that stored nothing, even for a high number', async () => {
      const { frame } = await started({ resetNumber: 12 });
      expect(frame.banner()).toBeNull();
    });

    it('compares in memory for the page when the storage throws', async () => {
      vi.spyOn(Storage.prototype, 'setItem').mockImplementation(() => {
        throw new Error('full');
      });
      const { server, frame } = await started({ resetNumber: 3 });
      expect(frame.banner()).toBeNull();
      server.resetNumber = 4;
      await nextAnswer(frame);
      expect(frame.banner()).toBe(2);
    });
  });

  describe('the changes-stopped hook', () => {
    it('lets a consumer remove its action control while changes are stopped and leave nothing in its place', async () => {
      const { server, frame } = await started();
      const fixture = TestBed.createComponent(ActionConsumer);
      fixture.detectChanges();
      const element = fixture.nativeElement as HTMLElement;
      expect(element.querySelector('button')).not.toBeNull();
      server.changesStopped = true;
      await nextAnswer(frame);
      fixture.detectChanges();
      expect(frame.changesStopped()).toBe(true);
      expect(element.querySelector('button')).toBeNull();
      expect(element.innerHTML.replace(/<!--[\s\S]*?-->/g, '').trim()).toBe('');
    });
  });
});

@Component({ selector: 'ocu-spec-view', template: 'view' })
class ProbeView {}

@Component({ selector: 'ocu-spec-action', template: '@if (!frame.changesStopped()) { <button type="button">Approve</button> }' })
class ActionConsumer {
  protected readonly frame = TestBed.inject(Frame);
}

describe('the header', () => {
  async function render(overrides: Partial<Server> = {}): Promise<{ element: HTMLElement; fixture: ReturnType<typeof TestBed.createComponent<AppHeaderComponent>>; frame: Frame; server: Server }> {
    const server = serve(overrides);
    const { frame } = signedInFrame();
    frame.start();
    if (overrides.failing !== true) await frame.whenAnswered();
    const fixture = TestBed.createComponent(AppHeaderComponent);
    fixture.detectChanges();
    await vi.waitFor(() => expect(server.reads.length).toBeGreaterThan(0));
    return { element: fixture.nativeElement as HTMLElement, fixture, frame, server };
  }

  it('has the home link, the as-of label over the envelope text, and Sign out last, in a header landmark', async () => {
    const { element } = await render();
    const header = element.querySelector('header') as HTMLElement;
    expect(header).not.toBeNull();
    const home = element.querySelector('a.home') as HTMLAnchorElement;
    expect(home.getAttribute('aria-label')).toBe(strings['shell.header.home']);
    expect(home.querySelector('ocu-brand')).not.toBeNull();
    expect(element.querySelector('.readout .label')?.textContent?.trim()).toBe('Data as of');
    expect(element.querySelector('.readout .type-body-strong')?.textContent?.trim()).toBe('Friday, December 11, 2026');
    const last = Array.from(header.querySelectorAll('a, button')).at(-1) as HTMLElement;
    expect(last.textContent?.trim()).toBe(strings['shell.sign-out.link']);
    expect(last.className).toContain('link-standalone');
  });

  it('shows the Monday text of a later as-of date as the status gives it, with no note', async () => {
    const { element } = await render({ asOfText: 'Monday, December 14, 2026' });
    expect(element.querySelector('.readout .type-body-strong')?.textContent?.trim()).toBe('Monday, December 14, 2026');
    expect(element.textContent).not.toContain('2026-12-14');
  });

  it('shows the header without the readout until the first status answer', async () => {
    const { element } = await render({ failing: true });
    expect(element.querySelector('header')).not.toBeNull();
    expect(element.querySelector('.readout')).toBeNull();
  });

  it('shows the online demo line on the demo, and none on a local install or when sign-in.json cannot be read', async () => {
    for (const [demo, present] of [[true, true], [false, false], ['unreadable', false]] as const) {
      TestBed.resetTestingModule();
      sessionStorage.clear();
      const { element, fixture, server } = await render({ demo });
      await vi.waitFor(() => expect(server.signInReads).toBe(1));
      await new Promise<void>((resolve) => setTimeout(resolve, 20));
      fixture.detectChanges();
      expect(element.querySelector('ocu-demo-reset-info') !== null).toBe(present);
    }
  });

  it('draws no Guide switch and no second divider while no story provides a switch', async () => {
    const { element } = await render();
    expect(element.querySelectorAll('.divider').length).toBe(1);
  });

  it('draws the Guide switch and its divider when a story provides one', async () => {
    TestBed.configureTestingModule({ providers: [{ provide: FRAME_PARTS, useValue: { guideSwitch: SwitchPart } }] });
    const { element } = await render();
    expect(element.querySelector('ocu-spec-switch')).not.toBeNull();
    expect(element.querySelectorAll('.divider').length).toBe(2);
  });

  it('draws no Guide switch and no second divider while the guide has no step to show, and draws them when it has one', async () => {
    TestBed.configureTestingModule({ providers: [{ provide: FRAME_PARTS, useValue: { guideSwitch: SwitchPart } }] });
    const { element, fixture, frame } = await render();
    frame.guidePresent.set(false);
    fixture.detectChanges();
    expect(element.querySelector('ocu-spec-switch')).toBeNull();
    expect(element.querySelectorAll('.divider').length).toBe(1);
    frame.guidePresent.set(true);
    fixture.detectChanges();
    expect(element.querySelector('ocu-spec-switch')).not.toBeNull();
    expect(element.querySelectorAll('.divider').length).toBe(2);
  });

  it('keeps the Guide switch while the guide is hidden: it is the control that brings the guide back', async () => {
    TestBed.configureTestingModule({ providers: [{ provide: FRAME_PARTS, useValue: { guideSwitch: SwitchPart } }] });
    const { element, fixture, frame } = await render();
    frame.guideOn.set(false);
    fixture.detectChanges();
    expect(element.querySelector('ocu-spec-switch')).not.toBeNull();
  });
});

@Component({ selector: 'ocu-spec-switch', template: 'switch' })
class SwitchPart {}

describe('ocu-demo-reset-info', () => {
  function render(startsFreshAt: string | null): HTMLElement {
    const fixture = TestBed.createComponent(DemoResetInfoComponent);
    fixture.componentRef.setInput('startsFreshAt', startsFreshAt);
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  }

  it('shows the label over the clock time of the instant, with no date and no icon', () => {
    const element = render(STARTS_FRESH_AT);
    expect(element.querySelector('.label')?.textContent).toBe(strings['shell.header.starts-fresh']);
    expect(element.querySelector('.type-body-strong')?.textContent?.trim()).toBe(formatInstant(STARTS_FRESH_AT, 'time'));
    expect(element.querySelector('.type-body-strong')?.textContent).toMatch(/^\d{1,2}:\d{2} [AP]M \S+$/);
    expect(formatInstant(STARTS_FRESH_AT, 'time', 'America/New_York')).toBe('10:19 AM EST');
    expect(element.querySelector('ocu-icon, svg, img')).toBeNull();
  });

  it('shows the same text however near the time is', () => {
    vi.useFakeTimers({ now: new Date('2026-12-11T15:18:59Z') });
    const before = render(STARTS_FRESH_AT).textContent;
    vi.setSystemTime(new Date('2026-12-11T15:19:00Z'));
    TestBed.resetTestingModule();
    expect(render(STARTS_FRESH_AT).textContent).toBe(before);
  });

  it('shows the rule\'s first step while nothing is due', () => {
    expect(render(null).querySelector('.type-body-strong')?.textContent?.trim()).toBe(strings['shell.header.not-due']);
  });

  it('shows the rule\'s first step for an instant it cannot read', () => {
    expect(render('soon').querySelector('.type-body-strong')?.textContent?.trim()).toBe(strings['shell.header.not-due']);
  });

  it('says "Demo resets" over "10 minutes after a change" while nothing has changed, and over the clock time alone after a change', () => {
    const idle = render(null);
    expect(idle.querySelector('.label')?.textContent?.trim()).toBe('Demo resets');
    expect(idle.querySelector('.type-body-strong')?.textContent?.trim()).toBe('10 minutes after a change');
    const changed = render(STARTS_FRESH_AT);
    expect(changed.querySelector('.label')?.textContent?.trim()).toBe('Demo resets');
    expect(changed.querySelector('.type-body-strong')?.textContent?.trim()).toBe(formatInstant(STARTS_FRESH_AT, 'time'));
    expect(changed.textContent).not.toContain('after a change');
  });
});

describe('ocu-root frame', () => {
  const probe = { path: 'zz', feature: 'zz', component: ProbeView };

  function provide(areas = [probe]): void {
    TestBed.configureTestingModule({ providers: [provideRouter(withHome(areas), withHashLocation()), { provide: HOME_SLOTS, useValue: [] }] });
  }

  async function open(server: Server, hash = '#/'): Promise<{ element: HTMLElement; fixture: ReturnType<typeof TestBed.createComponent<RootComponent>>; router: Router }> {
    provide();
    TestBed.inject(PlatformLocation).replaceState(null, '', hash);
    TestBed.inject(Session).store(pair);
    const fixture = TestBed.createComponent(RootComponent);
    return { element: fixture.nativeElement as HTMLElement, fixture, router: TestBed.inject(Router) };
  }

  const settle = (fixture: { detectChanges: () => void }, check: () => void, timeout = 3000): Promise<void> =>
    vi.waitFor(
      () => {
        fixture.detectChanges();
        check();
      },
      { timeout, interval: 25 },
    );

  it('draws the frame top to bottom: the skip link, the header, the banner, the guide strip, the notice and the main column', async () => {
    serve({ resetNumber: 1 });
    TestBed.configureTestingModule({
      providers: [provideRouter(withHome([probe]), withHashLocation()), { provide: HOME_SLOTS, useValue: [] }, { provide: FRAME_PARTS, useValue: { guideStrip: StripPart } }],
    });
    sessionStorage.setItem(SESSION_KEY, JSON.stringify({ access: 'A1', refresh: 'R1', resetNumber: 0 }));
    const fixture = TestBed.createComponent(RootComponent);
    const element = fixture.nativeElement as HTMLElement;
    await settle(fixture, () => expect(element.querySelector('ocu-banner')).not.toBeNull());
    const order = ['a.skip', 'ocu-app-header', 'ocu-banner', 'section.guide', 'main#ocu-main'].map((selector) => element.querySelector(selector) as Element);
    expect(order.every((node) => node !== null)).toBe(true);
    for (let i = 1; i < order.length; i += 1) expect(order[i - 1].compareDocumentPosition(order[i]) & Node.DOCUMENT_POSITION_FOLLOWING, `${i}`).toBeTruthy();
    expect(element.querySelector('section.guide')?.getAttribute('aria-label')).toBe(strings['shell.frame.guide']);
    expect(element.querySelector('main')?.getAttribute('tabindex')).toBe('-1');
    expect(element.querySelector('a.skip')?.getAttribute('href')).toBe('#ocu-main');
  });

  it('draws no guide section while the guide has no step to show or is hidden, and draws it when both are back', async () => {
    serve({ resetNumber: 1 });
    TestBed.configureTestingModule({
      providers: [provideRouter(withHome([probe]), withHashLocation()), { provide: HOME_SLOTS, useValue: [] }, { provide: FRAME_PARTS, useValue: { guideStrip: StripPart } }],
    });
    TestBed.inject(Session).store(pair);
    const frame = TestBed.inject(Frame);
    const fixture = TestBed.createComponent(RootComponent);
    const element = fixture.nativeElement as HTMLElement;
    await settle(fixture, () => expect(element.querySelector('ocu-home')).not.toBeNull());
    expect(element.querySelector('section.guide')).not.toBeNull();
    frame.guidePresent.set(false);
    fixture.detectChanges();
    expect(element.querySelector('section.guide')).toBeNull();
    expect(element.querySelector('ocu-spec-strip')).toBeNull();
    frame.guidePresent.set(true);
    frame.guideOn.set(false);
    fixture.detectChanges();
    expect(element.querySelector('section.guide')).toBeNull();
    expect(element.querySelector('ocu-spec-strip')).toBeNull();
    frame.guideOn.set(true);
    fixture.detectChanges();
    expect(element.querySelector('section.guide')).not.toBeNull();
  });

  it('draws no guide section while no story provides a strip', async () => {
    const server = serve();
    const { element, fixture } = await open(server);
    await settle(fixture, () => expect(element.querySelector('ocu-home')).not.toBeNull());
    expect(element.querySelector('section.guide')).toBeNull();
  });

  it('shows the progress line before the first answer and the home view after it, with no outlet content between', async () => {
    const server = serve();
    let release: () => void = () => undefined;
    const held = new Promise<void>((resolve) => {
      release = resolve;
    });
    const real = globalThis.fetch;
    vi.stubGlobal('fetch', async (url: string, init: unknown) => {
      if (new URL(url, 'http://localhost').pathname.endsWith('/status')) await held;
      return (real as (u: string, i: unknown) => Promise<Response>)(url, init);
    });
    const { element, fixture } = await open(server);
    await settle(fixture, () => expect(element.querySelector('main ocu-progress-line')).not.toBeNull());
    expect(element.querySelector('main ocu-progress-line')?.textContent).toContain(strings['shell.frame.loading']);
    expect(element.querySelector('ocu-home')).toBeNull();
    expect(element.querySelector('ocu-app-header header')).not.toBeNull();
    release();
    await settle(fixture, () => expect(element.querySelector('ocu-home')).not.toBeNull());
    expect(element.querySelector('main ocu-progress-line')).toBeNull();
  });

  it('shows the failure notice at the top of the main column when the first read fails, and Try again reads the status again', async () => {
    const server = serve({ failing: true });
    const { element, fixture } = await open(server);
    await settle(fixture, () => expect(element.querySelector('main ocu-failure-notice')).not.toBeNull());
    expect(element.querySelector('ocu-home')).toBeNull();
    const reads = server.reads.length;
    server.failing = false;
    (element.querySelector('main ocu-failure-notice button') as HTMLButtonElement).click();
    await settle(fixture, () => expect(element.querySelector('ocu-home')).not.toBeNull());
    expect(server.reads.length).toBeGreaterThan(reads);
    expect(element.querySelector('ocu-failure-notice')).toBeNull();
  });

  it('shows the failure notice between the frame and the main column after two failed reads, keeps the view, and removes it with the next answer', async () => {
    const server = serve();
    const { element, fixture } = await open(server);
    await settle(fixture, () => expect(element.querySelector('ocu-home')).not.toBeNull());
    server.failing = true;
    await settle(fixture, () => expect(element.querySelector('.notice ocu-failure-notice')).not.toBeNull(), 9000);
    const notice = element.querySelector('.notice') as Element;
    expect(notice.compareDocumentPosition(element.querySelector('main') as Element) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    expect(element.querySelector('ocu-home')).not.toBeNull();
    expect(element.querySelector('ocu-app-header .readout')).not.toBeNull();
    server.failing = false;
    (element.querySelector('.notice ocu-failure-notice button') as HTMLButtonElement).click();
    await settle(fixture, () => expect(element.querySelector('.notice')).toBeNull());
  }, 20000);

  it('opens the home view with banner 3 for an address that leads nowhere, with the address #/ and no error', async () => {
    const errors = vi.spyOn(console, 'error').mockImplementation(() => undefined);
    const server = serve();
    const { element, fixture, router } = await open(server, '#/nowhere');
    await settle(fixture, () => expect(element.querySelector('ocu-home')).not.toBeNull());
    expect(router.url).toBe('/');
    expect(TestBed.inject(PlatformLocation).hash).toBe('#/');
    expect(element.querySelector('ocu-banner')?.textContent).toContain(strings['shell.banner.not-available']);
    expect(element.querySelector('ocu-banner button')?.textContent?.trim()).toBe(strings['shell.banner.close']);
    (element.querySelector('ocu-banner button') as HTMLButtonElement).click();
    await settle(fixture, () => expect(element.querySelector('ocu-banner')).toBeNull());
    expect(errors).not.toHaveBeenCalled();
  });

  it('shows banner 3 for an address that leads nowhere and carries a query', async () => {
    const server = serve();
    const { element, fixture } = await open(server, '#/nowhere?x=1');
    await settle(fixture, () => expect(element.querySelector('ocu-home')).not.toBeNull());
    expect(element.querySelector('ocu-banner')?.textContent).toContain(strings['shell.banner.not-available']);
  });

  it('opens the area view when the status lists its feature, and the home view with banner 3 when it does not', async () => {
    const server = serve({ features: ['zz'] });
    const listed = await open(server, '#/zz');
    await settle(listed.fixture, () => expect(listed.element.querySelector('ocu-spec-view')).not.toBeNull());
    expect(listed.element.querySelector('ocu-banner')).toBeNull();
    TestBed.resetTestingModule();
    history.replaceState(null, '', location.pathname);
    server.features = ['status'];
    const dropped = await open(server, '#/zz');
    await settle(dropped.fixture, () => expect(dropped.element.querySelector('ocu-home')).not.toBeNull());
    expect(dropped.element.querySelector('ocu-spec-view')).toBeNull();
    expect(dropped.element.querySelector('ocu-banner')?.textContent).toContain(strings['shell.banner.not-available']);
    expect(dropped.router.url).toBe('/');
  });

  it('shows banner 2 after a sign-in when the stored reset number differs from the status answer', async () => {
    serve({ resetNumber: 7 });
    sessionStorage.setItem(SESSION_KEY, JSON.stringify({ access: 'A1', refresh: 'R1', resetNumber: 5 }));
    provide();
    const fixture = TestBed.createComponent(RootComponent);
    const element = fixture.nativeElement as HTMLElement;
    await settle(fixture, () => expect(element.querySelector('ocu-banner')?.textContent).toContain(strings['shell.banner.fresh']));
    expect(element.querySelector('ocu-banner button')).toBeNull();
  });

  it('shows the warning banner with its lead word and no Close while changes are stopped, with the reset sentence when the instance has a saved copy', async () => {
    const server = serve({ changesStopped: true, resetNumber: 1, capturedAt: '2026-12-11T14:00:00Z' });
    const { element, fixture } = await open(server);
    await settle(fixture, () => expect(element.querySelector('ocu-banner[data-tone="warning"]')).not.toBeNull());
    const banner = element.querySelector('ocu-banner') as HTMLElement;
    expect(banner.querySelector('.lead')?.textContent).toBe(strings['shell.banner.stopped-lead']);
    expect(banner.textContent).toContain(strings['shell.banner.stopped']);
    expect(banner.textContent).toContain('A reset starts changes again.');
    expect(banner.textContent).not.toContain(strings['shell.banner.stopped-no-reset']);
    expect(banner.querySelector('button')).toBeNull();
  });

  it('shows the lead word and the no-reset sentence while changes are stopped on an instance with no saved copy, never the reset sentence', async () => {
    const server = serve({ changesStopped: true, resetNumber: 1, capturedAt: null });
    const { element, fixture } = await open(server);
    await settle(fixture, () => expect(element.querySelector('ocu-banner[data-tone="warning"]')).not.toBeNull());
    const banner = element.querySelector('ocu-banner') as HTMLElement;
    expect(banner.querySelector('.lead')?.textContent).toBe(strings['shell.banner.stopped-lead']);
    expect(banner.textContent).toContain(strings['shell.banner.stopped-no-reset']);
    expect(strings['shell.banner.stopped-no-reset']).toBe('An action could not be completed or put back. Install again on a clean instance.');
    expect((banner.textContent ?? '').replace(/\s+/g, ' ').trim()).toBe(`Changes stopped. An action could not be completed or put back. Install again on a clean instance.`);
    expect(banner.textContent).not.toContain(strings['shell.banner.stopped']);
    expect(banner.textContent).not.toContain('A reset starts changes again.');
    expect(banner.querySelector('button')).toBeNull();
  });

  it('starts over at the next sign-in after a sign-out: no banner of the earlier sign-in, and the first load again', async () => {
    const server = serve();
    const { element, fixture } = await open(server, '#/nowhere');
    await settle(fixture, () => expect(element.querySelector('ocu-banner')).not.toBeNull());
    (element.querySelector('ocu-app-header button.link-standalone') as HTMLButtonElement).click();
    await settle(fixture, () => expect(element.querySelector('ocu-sign-in')).not.toBeNull());
    server.failing = true;
    TestBed.inject(Session).store(pair);
    await settle(fixture, () => expect(element.querySelector('main ocu-failure-notice')).not.toBeNull());
    expect(element.querySelector('ocu-banner')).toBeNull();
    expect(element.querySelector('ocu-home')).toBeNull();
  });

  it('opens the same address with banner 2 at the sign-in that follows a reset, which ended the session', async () => {
    const server = serve({ resetNumber: 3 });
    const { element, fixture, router } = await open(server, '#/zz');
    await settle(fixture, () => expect(element.querySelector('ocu-spec-view')).not.toBeNull());
    server.refused = true;
    await settle(fixture, () => expect(element.querySelector('ocu-sign-in ocu-result-notice')?.textContent?.trim()).toBe(strings['shell.sign-in.ended']), 9000);
    server.refused = false;
    server.resetNumber = 4;
    TestBed.inject(Session).store(pair);
    await settle(fixture, () => expect(element.querySelector('ocu-spec-view')).not.toBeNull());
    expect(router.url).toBe('/zz');
    expect(TestBed.inject(PlatformLocation).hash).toBe('#/zz');
    expect(element.querySelector('ocu-banner')?.textContent).toContain(strings['shell.banner.fresh']);
  }, 20000);

  it('moves the focus to the main column when the skip link is pressed, with no hash change', async () => {
    const server = serve();
    const { element, fixture } = await open(server);
    await settle(fixture, () => expect(element.querySelector('ocu-home')).not.toBeNull());
    document.body.append(element);
    const hash = TestBed.inject(PlatformLocation).hash;
    (element.querySelector('a.skip') as HTMLAnchorElement).click();
    expect(document.activeElement).toBe(element.querySelector('main'));
    expect(TestBed.inject(PlatformLocation).hash).toBe(hash);
    element.remove();
  });

  it('leaves a click with Ctrl, Cmd, Shift or Alt on the skip link and the home link to the browser, and takes a plain click itself', async () => {
    const server = serve();
    const { element, fixture } = await open(server);
    await settle(fixture, () => expect(element.querySelector('ocu-home')).not.toBeNull());
    document.body.append(element);
    for (const link of [element.querySelector('a.skip'), element.querySelector('a.home')] as HTMLAnchorElement[]) {
      // The component's handler runs first; this later listener records what it did, then stops the jsdom navigation.
      const seen: boolean[] = [];
      link.addEventListener('click', (event) => {
        seen.push(event.defaultPrevented);
        event.preventDefault();
      });
      for (const modifier of ['ctrlKey', 'metaKey', 'shiftKey', 'altKey'] as const) {
        link.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, [modifier]: true }));
      }
      link.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
      expect(seen).toEqual([false, false, false, false, true]);
    }
    element.remove();
  });

  it('moves no focus at the first load', async () => {
    const server = serve();
    const { element, fixture } = await open(server);
    document.body.append(element);
    const before = document.activeElement;
    await settle(fixture, () => expect(element.querySelector('ocu-home')).not.toBeNull());
    expect(document.activeElement).toBe(before);
    element.remove();
  });
});

@Component({ selector: 'ocu-spec-strip', template: '<button type="button">strip</button>' })
class StripPart {}

describe('ocu-view', () => {
  @Component({ selector: 'ocu-spec-host', imports: [ViewComponent], template: '<ocu-view><span ocu-title>Title words</span><p>body</p></ocu-view>' })
  class Host {}

  it('has the back link to the home view first, then one h1 holding the title, and focuses the h1 when it has rendered', async () => {
    TestBed.configureTestingModule({ providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(Host);
    document.body.append(fixture.nativeElement as HTMLElement);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    const view = element.querySelector('ocu-view') as HTMLElement;
    expect(view.firstElementChild?.tagName.toLowerCase()).toBe('ocu-back-link');
    expect(view.querySelector('ocu-back-link')?.textContent?.trim()).toBe(strings['shell.view.home']);
    expect(view.querySelector('ocu-back-link a')?.getAttribute('href')).toBe('/');
    const titles = view.querySelectorAll('h1');
    expect(titles.length).toBe(1);
    expect(titles[0].textContent?.trim()).toBe('Title words');
    expect(titles[0].getAttribute('tabindex')).toBe('-1');
    expect(titles[0].classList.contains('type-display-lg')).toBe(true);
    expect(document.activeElement).toBe(titles[0]);
    element.remove();
  });
});

describe('the frame hooks', () => {
  it('are signals and methods of Frame that later stories read', () => {
    TestBed.configureTestingModule({});
    const frame = TestBed.inject(Frame);
    const hooks = ['version', 'pause', 'pressStarted', 'changesStopped', 'notAvailable', 'guideOn', 'guidePresent', 'features', 'savedCopy', 'asOfText', 'banner', 'closeBanner', 'refresh', 'whenAnswered', 'start', 'stop'] as const;
    for (const hook of hooks) expect(typeof frame[hook], hook).toBe('function');
    expect(frame.guideOn()).toBe(true);
    expect(frame.guidePresent()).toBe(true);
  });
});
