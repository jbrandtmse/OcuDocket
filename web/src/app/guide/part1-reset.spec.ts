import { PlatformLocation } from '@angular/common';
import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { strings } from '../../generated/strings';
import { withHome } from '../shell/app.routes';
import { Frame } from '../shell/frame';
import { HOME_SLOTS } from '../shell/home.component';
import { RootComponent } from '../shell/root.component';
import { Session } from '../shell/session';

// Tier 1 of the route across a reset with the page open (Story 19.4, ruling U-229): while the instance restarts, a status read can be
// answered 200 with no body. The tab keeps its last status, keeps the view it shows and logs no error; the next good answer, which
// carries the moved reset number, is taken with no reload: its state version applies and banner 2 shows. The network is a stub that
// counts the reads it answers with no body. The frame polls on real timers; the reads the test makes itself go through
// `Frame.refresh`, which settles after the read and rejects with any error the read raised, so such an error fails the test.

@Component({ selector: 'ocu-spec-view', template: 'view' })
class ProbeView {}

interface Server {
  stateVersion: string;
  resetNumber: number;
  /** While true, a status read is answered 200 with no body. */
  empty: boolean;
  emptyReads: number;
}

function serve(server: Server): void {
  vi.stubGlobal('fetch', async (url: string) => {
    const path = new URL(url, 'http://localhost').pathname;
    if (path.endsWith('/sign-in.json')) return new Response(JSON.stringify({ demo: false }), { status: 200 });
    if (path.endsWith('/status')) {
      if (server.empty) {
        server.emptyReads += 1;
        return new Response('', { status: 200 });
      }
      const data = {
        stateVersion: server.stateVersion,
        capturedAt: '2026-12-11T15:00:00Z',
        resetNumber: server.resetNumber,
        restoredAt: null,
        startsFreshAt: null,
        changesStopped: false,
        serverTime: '2026-12-11T15:00:00Z',
        features: ['zz'],
      };
      return new Response(JSON.stringify({ asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: server.stateVersion, data }), { status: 200 });
    }
    throw new TypeError('network');
  });
}

const settle = (fixture: { detectChanges: () => void }, check: () => void): Promise<void> =>
  vi.waitFor(
    () => {
      fixture.detectChanges();
      check();
    },
    { timeout: 3000, interval: 25 },
  );

beforeEach(() => {
  vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
});

afterEach(() => {
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
  history.replaceState(null, '', `${location.pathname}${location.search}`);
});

describe('the route across a reset with the page open', () => {
  it('keeps the view and logs no error at a status answer with no body, and takes the next good answer with the moved reset number', async () => {
    const errors = vi.spyOn(console, 'error');
    const server: Server = { stateVersion: '1-0', resetNumber: 3, empty: false, emptyReads: 0 };
    serve(server);
    TestBed.configureTestingModule({
      providers: [provideRouter(withHome([{ path: 'zz', feature: 'zz', component: ProbeView }]), withHashLocation()), { provide: HOME_SLOTS, useValue: [] }],
    });
    TestBed.inject(PlatformLocation).replaceState(null, '', '#/zz');
    const session = TestBed.inject(Session);
    session.store({ access_token: 'A1', refresh_token: 'R1', sub: 'sam', iat: 1, exp: 2 });
    const frame = TestBed.inject(Frame);
    const fixture = TestBed.createComponent(RootComponent);
    const element = fixture.nativeElement as HTMLElement;
    await settle(fixture, () => expect(element.querySelector('ocu-spec-view')).not.toBeNull());
    const view = element.querySelector('ocu-spec-view');

    // A read the test starts once every read under way has settled, answered with no body.
    await frame.refresh();
    const kept = session.status();
    expect(kept?.data.resetNumber).toBe(3);
    server.empty = true;
    await frame.refresh();
    server.empty = false;
    expect(server.emptyReads, 'one status read was answered with no body').toBe(1);
    expect(session.status(), 'the last status is kept').toBe(kept);
    fixture.detectChanges();
    expect(element.querySelector('ocu-spec-view'), 'the view stays mounted').toBe(view);
    expect(element.querySelector('ocu-failure-notice')).toBeNull();
    expect(element.querySelector('ocu-banner')).toBeNull();

    // The next good answer: the instance came back with a new state version and the moved reset number.
    server.stateVersion = '2-0';
    server.resetNumber = 4;
    await frame.refresh();
    expect(frame.version()).toBe('2-0');
    expect(session.status()?.data.resetNumber).toBe(4);
    expect(frame.noAnswer()).toBe(false);
    await settle(fixture, () => expect(element.querySelector('ocu-banner')?.textContent).toContain(strings['shell.banner.fresh']));
    expect(element.querySelector('ocu-spec-view'), 'the same view, not loaded again').toBe(view);
    expect(TestBed.inject(Router).url).toBe('/zz');
    expect(element.querySelector('ocu-sign-in')).toBeNull();
    expect(errors).not.toHaveBeenCalled();
  });
});
