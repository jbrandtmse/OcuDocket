import { Injectable } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { ApiError, TokenPair } from '../../generated/api';
import { strings } from '../../generated/strings';
import { SESSION_KEY, Session, parseSignInFile } from './session';
import { ShellApi } from './shell-api';
import { SignInComponent } from './sign-in.component';

interface Call {
  readonly url: string;
  readonly method: string;
  readonly headers: Record<string, string>;
  readonly body: unknown;
}

type Handler = (call: Call) => Response | undefined | Promise<Response | undefined>;

const reply = (status: number, body?: unknown): Response => new Response(body === undefined ? '' : JSON.stringify(body), { status });
const pair = (access: string, refresh: string): TokenPair => ({ access_token: access, refresh_token: refresh, sub: 'sam', iat: 1, exp: 2 });
const authorized = (call: Call): string | undefined => call.headers['Authorization'];
const ends = (call: Call, suffix: string): boolean => new URL(call.url, 'http://localhost').pathname.endsWith(suffix);

/** Replaces the network with the handler; a call it answers nothing for fails as a network error does. Returns every call made. */
function stubNetwork(handler: Handler): Call[] {
  const calls: Call[] = [];
  vi.stubGlobal('fetch', async (url: string, init: { method: string; headers: Record<string, string>; body?: string }) => {
    const call: Call = { url, method: init.method, headers: init.headers, body: init.body === undefined ? undefined : JSON.parse(init.body) };
    calls.push(call);
    const answer = await handler(call);
    if (answer === undefined) throw new TypeError('network');
    return answer;
  });
  return calls;
}

/** A client that lets a test send a call of any method through ShellApi's handling. */
@Injectable()
class ProbeApi extends ShellApi {
  call(method: string, path: string): Promise<unknown> {
    return this.send<unknown>({ method, path, auth: true });
  }
}

const stored = (): unknown => JSON.parse(sessionStorage.getItem(SESSION_KEY) ?? 'null');

beforeEach(() => {
  sessionStorage.clear();
  localStorage.clear();
  TestBed.configureTestingModule({ providers: [{ provide: ShellApi, useClass: ProbeApi }] });
});

afterEach(() => {
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

describe('the session', () => {
  it('keeps the tokens in the tab\'s sessionStorage only, under one key', () => {
    const session = TestBed.inject(Session);
    session.store(pair('A1', 'R1'));
    expect(session.signedIn()).toBe(true);
    expect(session.accessToken()).toBe('A1');
    expect(session.refreshToken()).toBe('R1');
    expect(Object.keys(sessionStorage)).toEqual([SESSION_KEY]);
    expect(localStorage.length).toBe(0);
    expect(document.cookie).toBe('');
    session.clear();
    expect(session.signedIn()).toBe(false);
    expect(sessionStorage.length).toBe(0);
  });

  it('is read again by a page that reloads, and a new tab holds none', () => {
    TestBed.inject(Session).store(pair('A1', 'R1'));
    TestBed.resetTestingModule();
    const reloaded = TestBed.inject(Session);
    expect(reloaded.signedIn()).toBe(true);
    expect(reloaded.accessToken()).toBe('A1');
    sessionStorage.clear();
    TestBed.resetTestingModule();
    expect(TestBed.inject(Session).signedIn()).toBe(false);
  });

  it('treats a value of the wrong shape, and a storage that throws, as no token', () => {
    for (const value of ['not json', '[]', '{"access":"A"}', '{"access":1,"refresh":"R"}', '{"access":"","refresh":"R"}', 'null']) {
      sessionStorage.setItem(SESSION_KEY, value);
      TestBed.resetTestingModule();
      expect(TestBed.inject(Session).signedIn(), value).toBe(false);
    }
    vi.spyOn(Storage.prototype, 'getItem').mockImplementation(() => {
      throw new Error('storage is blocked');
    });
    TestBed.resetTestingModule();
    expect(TestBed.inject(Session).signedIn()).toBe(false);
  });

  it('still signs in for this page when the storage cannot be written', async () => {
    vi.spyOn(Storage.prototype, 'setItem').mockImplementation(() => {
      throw new Error('storage is full');
    });
    stubNetwork((call) => (ends(call, '/login') ? reply(200, pair('A1', 'R1')) : undefined));
    const session = TestBed.inject(Session);
    await session.signIn('sam', 'ocudocket');
    expect(session.accessToken()).toBe('A1');
  });

  it('reads sign-in.json as a local file, a demo file with its account, or an error', () => {
    expect(parseSignInFile({ demo: false })).toEqual({ demo: false });
    expect(parseSignInFile({ demo: true, name: 'n', password: 'p' })).toEqual({ demo: true, name: 'n', password: 'p' });
    for (const bad of [null, 'text', 3, {}, { demo: 'yes' }, { demo: true }, { demo: true, name: 'n' }, { demo: true, name: 1, password: 'p' }]) {
      expect(() => parseSignInFile(bad), JSON.stringify(bad)).toThrow();
    }
  });

  it('calls only the platform\'s login with the name and the password, with no token', async () => {
    const calls = stubNetwork((call) => (ends(call, '/login') ? reply(200, pair('A1', 'R1')) : undefined));
    await TestBed.inject(Session).signIn('sam', 'secret-value');
    expect(calls.map((call) => [call.method, new URL(call.url, 'http://localhost').pathname.split('/').slice(-1)[0]])).toEqual([['POST', 'login']]);
    expect(calls[0].body).toEqual({ user: 'sam', password: 'secret-value' });
    expect(authorized(calls[0])).toBeUndefined();
    expect(calls[0].headers['X-OcuDocket-Channel']).toBe('screen');
  });

  it('reads sign-in.json through the client with no token', async () => {
    const calls = stubNetwork((call) => (ends(call, '/sign-in.json') ? reply(200, { demo: false }) : undefined));
    TestBed.inject(Session).store(pair('A1', 'R1'));
    expect(await TestBed.inject(Session).signInFile()).toEqual({ demo: false });
    expect([calls[0].method, new URL(calls[0].url, 'http://localhost').pathname, authorized(calls[0])]).toEqual(['GET', '/ocudocket/sign-in.json', undefined]);
  });
});

describe('a call refused with a 401', () => {
  const GET = ['GET', '/ocudocket/thing'] as const;

  function signedIn(): ProbeApi {
    TestBed.inject(Session).store(pair('A1', 'R1'));
    return TestBed.inject(ShellApi) as ProbeApi;
  }

  it('is repeated once with the new tokens after one refresh that carries the grant type', async () => {
    const api = signedIn();
    const calls = stubNetwork((call) => {
      if (ends(call, '/refresh')) return reply(200, pair('A2', 'R2'));
      if (ends(call, '/thing')) return reply(authorized(call) === 'Bearer A2' ? 200 : 401, authorized(call) === 'Bearer A2' ? { ok: true } : undefined);
      return undefined;
    });
    expect(await api.call(...GET)).toEqual({ ok: true });
    const refresh = calls.filter((call) => ends(call, '/refresh'));
    expect(refresh.map((call) => call.body)).toEqual([{ grant_type: 'refresh_token', refresh_token: 'R1' }]);
    expect(authorized(refresh[0])).toBeUndefined();
    expect(calls.filter((call) => ends(call, '/thing')).map(authorized)).toEqual(['Bearer A1', 'Bearer A2']);
    expect(stored()).toEqual({ access: 'A2', refresh: 'R2' });
  });

  it('causes one refresh when three calls are refused together, and all three are repeated', async () => {
    const api = signedIn();
    const calls = stubNetwork(async (call) => {
      if (ends(call, '/refresh')) {
        await new Promise((resolve) => setTimeout(resolve, 20));
        return reply(200, pair('A2', 'R2'));
      }
      if (ends(call, '/thing')) return authorized(call) === 'Bearer A2' ? reply(200, { ok: true }) : reply(401);
      return undefined;
    });
    const answers = await Promise.all([api.call(...GET), api.call(...GET), api.call(...GET)]);
    expect(answers).toEqual([{ ok: true }, { ok: true }, { ok: true }]);
    expect(calls.filter((call) => ends(call, '/refresh')).length).toBe(1);
    expect(calls.filter((call) => ends(call, '/thing') && authorized(call) === 'Bearer A2').length).toBe(3);
  });

  it('is repeated with the stored token, with no refresh, when it carried an older one', async () => {
    const api = signedIn();
    const session = TestBed.inject(Session);
    let release: () => void = () => undefined;
    const gate = new Promise<void>((resolve) => (release = resolve));
    const calls = stubNetwork(async (call) => {
      if (!ends(call, '/thing')) return undefined;
      if (authorized(call) === 'Bearer A2') return reply(200, { ok: true });
      await gate;
      return reply(401);
    });
    const pending = api.call(...GET);
    session.store(pair('A2', 'R2'));
    release();
    expect(await pending).toEqual({ ok: true });
    expect(calls.some((call) => ends(call, '/refresh'))).toBe(false);
    expect(calls.map(authorized)).toEqual(['Bearer A1', 'Bearer A2']);
  });

  it('on a local install ends the session when the refresh is refused, keeps the address and rejects with the 401', async () => {
    const api = signedIn();
    const calls = stubNetwork((call) => {
      if (ends(call, '/refresh')) return reply(401);
      if (ends(call, '/sign-in.json')) return reply(200, { demo: false });
      return reply(401);
    });
    await expect(api.call(...GET)).rejects.toMatchObject({ status: 401 });
    await expect(api.call(...GET)).rejects.toBeInstanceOf(ApiError);
    expect(calls.some((call) => ends(call, '/sign-in.json'))).toBe(true);
    const session = TestBed.inject(Session);
    expect(session.signedIn()).toBe(false);
    expect(sessionStorage.length).toBe(0);
    expect(session.notice()).toBe('ended');
  });

  it('ends the session when the repeated call is refused too', async () => {
    const api = signedIn();
    stubNetwork((call) => {
      if (ends(call, '/refresh')) return reply(200, pair('A2', 'R2'));
      if (ends(call, '/sign-in.json')) return reply(200, { demo: false });
      return reply(401);
    });
    await expect(api.call(...GET)).rejects.toMatchObject({ status: 401 });
    const session = TestBed.inject(Session);
    expect(session.signedIn()).toBe(false);
    expect(session.notice()).toBe('ended');
  });

  it('leaves out "Nothing was changed" when a call that is not a read was refused', async () => {
    const api = signedIn();
    stubNetwork((call) => (ends(call, '/sign-in.json') ? reply(200, { demo: false }) : reply(401)));
    await expect(api.call('POST', '/ocudocket/thing')).rejects.toMatchObject({ status: 401 });
    expect(TestBed.inject(Session).notice()).toBe('ended-action');
  });

  it('says the action form when any call of the refused group was not a read, however the others went', async () => {
    const api = signedIn();
    stubNetwork((call) => (ends(call, '/sign-in.json') ? reply(200, { demo: false }) : reply(401)));
    const settled = await Promise.allSettled([api.call(...GET), api.call('POST', '/ocudocket/thing'), api.call(...GET)]);
    expect(settled.map((outcome) => outcome.status)).toEqual(['rejected', 'rejected', 'rejected']);
    expect(TestBed.inject(Session).notice()).toBe('ended-action');
  });

  it('says the action form when the refresh worked and the repeat of a call that is not a read was refused', async () => {
    const api = signedIn();
    stubNetwork((call) => {
      if (ends(call, '/refresh')) return reply(200, pair('A2', 'R2'));
      if (ends(call, '/sign-in.json')) return reply(200, { demo: false });
      return reply(401);
    });
    await expect(api.call('POST', '/ocudocket/thing')).rejects.toMatchObject({ status: 401 });
    expect(TestBed.inject(Session).notice()).toBe('ended-action');
  });

  it('stores nothing from a refresh whose answer arrives after the tab signed out', async () => {
    const api = signedIn();
    const session = TestBed.inject(Session);
    stubNetwork(async (call) => {
      if (ends(call, '/refresh')) {
        await new Promise((resolve) => setTimeout(resolve, 20));
        return reply(200, pair('A2', 'R2'));
      }
      if (ends(call, '/logout')) return reply(200);
      return authorized(call) === 'Bearer A2' ? reply(200, { ok: true }) : reply(401);
    });
    const refused = api.call(...GET);
    const settled = Promise.allSettled([refused]);
    await new Promise((resolve) => setTimeout(resolve, 5));
    await session.signOut();
    expect((await settled)[0].status).toBe('rejected');
    expect(session.signedIn()).toBe(false);
    expect(sessionStorage.length).toBe(0);
  });

  it('passes an answer that is not a 401 on unchanged, with no refresh and the session kept', async () => {
    const api = signedIn();
    const calls = stubNetwork(() => reply(500));
    await expect(api.call(...GET)).rejects.toMatchObject({ status: 500 });
    expect(calls.length, 'one call, no refresh and no repeat').toBe(1);
    expect(TestBed.inject(Session).signedIn()).toBe(true);
    expect(stored()).toEqual({ access: 'A1', refresh: 'R1' });
  });

  it('starts a new refresh when a later call is refused with the tokens the first refresh brought', async () => {
    const api = signedIn();
    let valid = 'Bearer A2';
    const calls = stubNetwork((call) => {
      if (ends(call, '/refresh')) return (call.body as { refresh_token: string }).refresh_token === 'R1' ? reply(200, pair('A2', 'R2')) : reply(200, pair('A3', 'R3'));
      if (ends(call, '/thing')) return authorized(call) === valid ? reply(200, { ok: true }) : reply(401);
      return undefined;
    });
    expect(await api.call(...GET)).toEqual({ ok: true });
    valid = 'Bearer A3';
    expect(await api.call(...GET)).toEqual({ ok: true });
    expect(calls.filter((call) => ends(call, '/refresh')).map((call) => call.body)).toEqual([
      { grant_type: 'refresh_token', refresh_token: 'R1' },
      { grant_type: 'refresh_token', refresh_token: 'R2' },
    ]);
    expect(stored()).toEqual({ access: 'A3', refresh: 'R3' });
  });

  it('rejects a call refused after the tab signed out with its 401, with no refresh and no repeat', async () => {
    const api = signedIn();
    const session = TestBed.inject(Session);
    let release: () => void = () => undefined;
    const gate = new Promise<void>((resolve) => (release = resolve));
    const calls = stubNetwork(async (call) => {
      if (ends(call, '/logout')) return reply(200);
      if (!ends(call, '/thing')) return undefined;
      await gate;
      return reply(401);
    });
    const pending = api.call(...GET);
    const settled = Promise.allSettled([pending]);
    await session.signOut();
    release();
    const [outcome] = await settled;
    expect(outcome.status).toBe('rejected');
    expect((outcome as PromiseRejectedResult).reason).toMatchObject({ status: 401 });
    expect(calls.filter((call) => !ends(call, '/logout')).length, 'the one refused call alone').toBe(1);
    expect(calls.some((call) => ends(call, '/refresh') || ends(call, '/sign-in.json'))).toBe(false);
    expect(session.notice()).toBe('signed-out');
  });

  it('is a plain error, with the session kept, when the refresh is not answered', async () => {
    const api = signedIn();
    stubNetwork((call) => (ends(call, '/thing') ? reply(401) : undefined));
    await expect(api.call(...GET)).rejects.toBeInstanceOf(TypeError);
    expect(TestBed.inject(Session).signedIn()).toBe(true);
    expect(stored()).toEqual({ access: 'A1', refresh: 'R1' });
  });

  it('on the online demo signs in again from sign-in.json, repeats the call and returns its answer', async () => {
    const api = signedIn();
    const calls = stubNetwork((call) => {
      if (ends(call, '/refresh')) return reply(401);
      if (ends(call, '/sign-in.json')) return reply(200, { demo: true, name: 'n', password: 'p' });
      if (ends(call, '/login')) return reply(200, pair('A3', 'R3'));
      return reply(authorized(call) === 'Bearer A3' ? 200 : 401, authorized(call) === 'Bearer A3' ? { ok: true } : undefined);
    });
    expect(await api.call(...GET)).toEqual({ ok: true });
    expect(calls.find((call) => ends(call, '/login'))?.body).toEqual({ user: 'n', password: 'p' });
    expect(calls.filter((call) => ends(call, '/thing')).map(authorized)).toEqual(['Bearer A1', 'Bearer A3']);
    const session = TestBed.inject(Session);
    expect(session.signedIn()).toBe(true);
    expect(session.notice()).toBeNull();
  });

  it('on the online demo clears the tokens with no notice when the shared sign-in is refused too', async () => {
    const api = signedIn();
    stubNetwork((call) => {
      if (ends(call, '/sign-in.json')) return reply(200, { demo: true, name: 'n', password: 'p' });
      return reply(401);
    });
    await expect(api.call(...GET)).rejects.toMatchObject({ status: 401 });
    const session = TestBed.inject(Session);
    expect(session.signedIn()).toBe(false);
    expect(sessionStorage.length).toBe(0);
    expect(session.notice()).toBeNull();
  });

  it('on the online demo clears the tokens with no notice when the repeated call is refused', async () => {
    const api = signedIn();
    stubNetwork((call) => {
      if (ends(call, '/refresh')) return reply(200, pair('A2', 'R2'));
      if (ends(call, '/sign-in.json')) return reply(200, { demo: true, name: 'n', password: 'p' });
      return reply(401);
    });
    await expect(api.call(...GET)).rejects.toMatchObject({ status: 401 });
    expect(TestBed.inject(Session).notice()).toBeNull();
  });

  it('never refreshes for the sign-in or the refresh themselves, while a session is held', async () => {
    const session = TestBed.inject(Session);
    session.store(pair('A1', 'R1'));
    const calls = stubNetwork(() => reply(401));
    const api = TestBed.inject(ShellApi);
    await expect(api.login({ user: 'a', password: 'b' })).rejects.toMatchObject({ status: 401 });
    await expect(api.refresh({ grant_type: 'refresh_token', refresh_token: 'R1' })).rejects.toMatchObject({ status: 401 });
    expect(calls.map((call) => new URL(call.url, 'http://localhost').pathname.split('/').slice(-1)[0])).toEqual(['login', 'refresh']);
    expect([session.signedIn(), session.notice()]).toEqual([true, null]);
  });
});

describe('signing in and out', () => {
  it('calls logout with the current token before the tokens are removed, then shows the signed-out notice', async () => {
    const session = TestBed.inject(Session);
    session.store(pair('A1', 'R1'));
    const seen: Array<{ token: string | undefined; held: unknown }> = [];
    stubNetwork((call) => {
      if (!ends(call, '/logout')) return undefined;
      seen.push({ token: authorized(call), held: stored() });
      return reply(200);
    });
    await session.signOut();
    expect(seen).toEqual([{ token: 'Bearer A1', held: { access: 'A1', refresh: 'R1' } }]);
    expect(sessionStorage.length).toBe(0);
    expect(session.signedIn()).toBe(false);
    expect(session.notice()).toBe('signed-out');
  });

  it('ends the session at once, before the logout answers, with the logout carrying the token', async () => {
    const session = TestBed.inject(Session);
    session.store(pair('A1', 'R1'));
    let answer: (response: Response) => void = () => undefined;
    const calls = stubNetwork((call) => (ends(call, '/logout') ? new Promise<Response>((resolve) => (answer = resolve)) : undefined));
    const done = session.signOut();
    expect([session.signedIn(), session.notice(), sessionStorage.length]).toEqual([false, 'signed-out', 0]);
    expect(calls.map((call) => authorized(call))).toEqual(['Bearer A1']);
    answer(reply(200));
    await done;
  });

  it('removes the tokens and shows the notice when logout is refused or not answered', async () => {
    for (const answer of [() => reply(401), () => reply(500), () => undefined]) {
      TestBed.resetTestingModule();
      TestBed.configureTestingModule({ providers: [{ provide: ShellApi, useClass: ProbeApi }] });
      const session = TestBed.inject(Session);
      session.store(pair('A1', 'R1'));
      const calls = stubNetwork(answer);
      await session.signOut();
      expect(calls.length, 'no refresh is tried for a refused logout').toBe(1);
      expect(session.signedIn()).toBe(false);
      expect(session.notice()).toBe('signed-out');
    }
  });

  it('reads the status once with the token and keeps the answer', async () => {
    const session = TestBed.inject(Session);
    session.store(pair('A1', 'R1'));
    const envelope = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: '1-0', data: { stateVersion: '1-0' } };
    const calls = stubNetwork((call) => (ends(call, '/status') ? reply(200, envelope) : undefined));
    expect(await session.readStatus()).toBe(true);
    expect(calls.map(authorized)).toEqual(['Bearer A1']);
    expect(session.status()).toEqual(envelope);
  });

  it('drops a status answer that arrives after the tokens went', async () => {
    const session = TestBed.inject(Session);
    session.store(pair('A1', 'R1'));
    const envelope = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: '1-0', data: { stateVersion: '1-0' } };
    stubNetwork(async (call) => {
      if (ends(call, '/status')) {
        await new Promise((resolve) => setTimeout(resolve, 20));
        return reply(200, envelope);
      }
      return reply(200);
    });
    const reading = session.readStatus();
    await session.signOut();
    expect(await reading).toBe(false);
    expect(session.status()).toBeNull();
  });

  it('keeps the last answer and answers false when the status call resolves with no status object', async () => {
    const session = TestBed.inject(Session);
    session.store(pair('A1', 'R1'));
    const envelope = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: '1-0', data: { stateVersion: '1-0' } };
    let answer: unknown = envelope;
    stubNetwork((call) => (ends(call, '/status') ? reply(200, answer) : undefined));
    expect(await session.readStatus()).toBe(true);
    for (const empty of [undefined, null, {}, { stateVersion: '1-1' }]) {
      answer = empty;
      expect(await session.readStatus()).toBe(false);
      expect(session.status()).toEqual(envelope);
    }
  });

  it('keeps nothing and shows nothing when the status read fails', async () => {
    const session = TestBed.inject(Session);
    session.store(pair('A1', 'R1'));
    stubNetwork((call) => (ends(call, '/status') ? reply(500) : undefined));
    expect(await session.readStatus()).toBe(false);
    expect(session.status()).toBeNull();
    expect(session.signedIn()).toBe(true);
  });

  describe('the reset number', () => {
    it('is stored in the one object beside the tokens, and a first number moves nothing', () => {
      const session = TestBed.inject(Session);
      session.store(pair('A1', 'R1'));
      expect(stored()).toEqual({ access: 'A1', refresh: 'R1' });
      expect(session.noteResetNumber(3)).toBe(false);
      expect(stored()).toEqual({ access: 'A1', refresh: 'R1', resetNumber: 3 });
      expect(Object.keys(sessionStorage)).toEqual([SESSION_KEY]);
      expect(session.noteResetNumber(3)).toBe(false);
    });

    it('answers true for a different number, once per move, and stores it', () => {
      const session = TestBed.inject(Session);
      session.store(pair('A1', 'R1'));
      session.noteResetNumber(3);
      expect(session.noteResetNumber(9)).toBe(true);
      expect(stored()).toMatchObject({ resetNumber: 9 });
      expect(session.noteResetNumber(9)).toBe(false);
    });

    it('stays when the tokens are cleared, alone in the stored object, and joins the next pair', () => {
      const session = TestBed.inject(Session);
      session.store(pair('A1', 'R1'));
      session.noteResetNumber(3);
      session.clear();
      expect(session.signedIn()).toBe(false);
      expect(stored()).toEqual({ resetNumber: 3 });
      session.store(pair('A2', 'R2'));
      expect(stored()).toEqual({ access: 'A2', refresh: 'R2', resetNumber: 3 });
      expect(session.noteResetNumber(4)).toBe(true);
    });

    it('is read again by a page that reloads, whether or not the tab holds tokens', () => {
      TestBed.inject(Session).store(pair('A1', 'R1'));
      TestBed.inject(Session).noteResetNumber(3);
      TestBed.resetTestingModule();
      expect(TestBed.inject(Session).noteResetNumber(3)).toBe(false);
      TestBed.inject(Session).clear();
      TestBed.resetTestingModule();
      const again = TestBed.inject(Session);
      expect(again.signedIn()).toBe(false);
      expect(again.noteResetNumber(5)).toBe(true);
    });

    it('is compared in memory for the page when the storage throws', () => {
      vi.spyOn(Storage.prototype, 'setItem').mockImplementation(() => {
        throw new Error('storage is full');
      });
      const session = TestBed.inject(Session);
      expect(session.noteResetNumber(3)).toBe(false);
      expect(session.noteResetNumber(4)).toBe(true);
    });

    it('ignores a stored number that is not a number', () => {
      sessionStorage.setItem(SESSION_KEY, '{"access":"A1","refresh":"R1","resetNumber":"3"}');
      const session = TestBed.inject(Session);
      expect(session.signedIn()).toBe(true);
      expect(session.noteResetNumber(5)).toBe(false);
    });
  });
});

describe('ocu-sign-in', () => {
  type Fixture = ComponentFixture<SignInComponent>;

  const host = (fixture: Fixture): HTMLElement => fixture.nativeElement as HTMLElement;
  const q = (fixture: Fixture, selector: string): HTMLElement | null => host(fixture).querySelector(selector);
  const words = (key: keyof typeof strings): string => strings[key];

  async function until(fixture: Fixture, condition: () => boolean): Promise<void> {
    await vi.waitFor(() => {
      fixture.detectChanges();
      if (!condition()) throw new Error('not yet');
    });
  }

  async function render(file: unknown, handler: Handler = () => undefined): Promise<{ fixture: Fixture; calls: Call[] }> {
    const calls = stubNetwork((call) => (ends(call, '/sign-in.json') ? (file === undefined ? undefined : reply(200, file)) : handler(call)));
    const fixture = TestBed.createComponent(SignInComponent);
    await until(fixture, () => q(fixture, 'form') !== null || q(fixture, 'ocu-failure-notice') !== null);
    return { fixture, calls };
  }

  function type(fixture: Fixture, name: string, password: string): void {
    (q(fixture, '#ocu-sign-in-name') as HTMLInputElement).value = name;
    (q(fixture, '#ocu-sign-in-password') as HTMLInputElement).value = password;
  }

  const press = (fixture: Fixture, selector: string): void => (q(fixture, `${selector} button`) as HTMLButtonElement).click();

  it('shows the local layout in order: the brand, the title, the fields, one large primary submit and the README line', async () => {
    const { fixture, calls } = await render({ demo: false });
    expect(calls.length).toBe(1);
    expect(q(fixture, 'ocu-brand')).not.toBeNull();
    expect(q(fixture, 'h1')?.textContent?.trim()).toBe(words('shell.sign-in.title'));
    const order = Array.from(host(fixture).querySelectorAll('ocu-brand, h1, label, input, button.show, ocu-button-primary, ocu-button-secondary, p.about, p.line')).map((element) => element.tagName.toLowerCase() + (element.id ? `#${element.id}` : ''));
    expect(order).toEqual(['ocu-brand', 'h1', 'p', 'label', 'input#ocu-sign-in-name', 'label', 'input#ocu-sign-in-password', 'button', 'ocu-button-primary', 'p']);
    expect(q(fixture, 'ocu-button-secondary')).toBeNull();
    const submit = q(fixture, 'ocu-button-primary button') as HTMLButtonElement;
    expect(submit.type).toBe('submit');
    expect(submit.classList.contains('large')).toBe(true);
    expect(submit.textContent?.trim()).toBe(words('shell.sign-in.submit'));
    expect(q(fixture, 'p.line')?.textContent?.trim()).toBe(words('shell.sign-in.readme'));
    expect(q(fixture, '.demo')).toBeNull();
    expect(q(fixture, '[autofocus]')).toBeNull();
  });

  it('says what OcuDocket is in the element right after the title, on a local install and on the demo, and keeps it when the file cannot be read', async () => {
    for (const file of [{ demo: false }, { demo: true, name: 'n', password: 'p' }, { demo: true }]) {
      TestBed.resetTestingModule();
      TestBed.configureTestingModule({ providers: [{ provide: ShellApi, useClass: ProbeApi }] });
      const { fixture } = await render(file);
      const about = q(fixture, 'p.about') as HTMLElement;
      expect(about, JSON.stringify(file)).not.toBeNull();
      expect(about.textContent?.trim()).toBe(words('shell.sign-in.about'));
      expect(about.classList.contains('line')).toBe(false);
      expect(about.classList.contains('type-body')).toBe(true);
      expect(q(fixture, 'h1')?.nextElementSibling).toBe(about);
      expect(host(fixture).querySelectorAll('p.about')).toHaveLength(1);
    }
  });

  it('names each field by its label and gives the fields their attributes', async () => {
    const { fixture } = await render({ demo: false });
    const name = q(fixture, '#ocu-sign-in-name') as HTMLInputElement;
    const password = q(fixture, '#ocu-sign-in-password') as HTMLInputElement;
    expect(host(fixture).querySelector('label[for="ocu-sign-in-name"]')?.textContent?.trim()).toBe(words('shell.sign-in.name'));
    expect(host(fixture).querySelector('label[for="ocu-sign-in-password"]')?.textContent?.trim()).toBe(words('shell.sign-in.password'));
    expect([name.type, name.getAttribute('autocomplete'), name.getAttribute('autocapitalize'), name.getAttribute('spellcheck')]).toEqual(['text', 'username', 'none', 'false']);
    expect([password.type, password.getAttribute('autocomplete')]).toEqual(['password', 'current-password']);
  });

  it('shows and hides the password with a button that names the field and says what it will do', async () => {
    const { fixture } = await render({ demo: false });
    const show = q(fixture, 'button.show') as HTMLButtonElement;
    expect(show.classList.contains('link')).toBe(true);
    expect(show.getAttribute('aria-controls')).toBe('ocu-sign-in-password');
    expect(show.getAttribute('aria-pressed')).toBeNull();
    expect(show.textContent?.trim()).toBe(words('shell.sign-in.show'));
    show.click();
    fixture.detectChanges();
    expect((q(fixture, '#ocu-sign-in-password') as HTMLInputElement).type).toBe('text');
    expect(show.textContent?.trim()).toBe(words('shell.sign-in.hide'));
    show.click();
    fixture.detectChanges();
    expect((q(fixture, '#ocu-sign-in-password') as HTMLInputElement).type).toBe('password');
  });

  it('on the demo puts Enter the demo first as the one filled button, with its line, and Sign in as the outlined one', async () => {
    const { fixture } = await render({ demo: true, name: 'n', password: 'p' });
    const controls = Array.from(host(fixture).querySelectorAll('ocu-button-primary, ocu-button-secondary, input')).map((element) => element.tagName.toLowerCase());
    expect(controls).toEqual(['ocu-button-primary', 'input', 'input', 'ocu-button-secondary']);
    const demo = q(fixture, 'ocu-button-primary button') as HTMLButtonElement;
    expect([demo.type, demo.classList.contains('large'), demo.textContent?.trim()]).toEqual(['button', true, words('shell.sign-in.enter-demo')]);
    expect(q(fixture, '.demo p.line')?.textContent?.trim()).toBe(words('shell.sign-in.demo-line'));
    const submit = q(fixture, 'ocu-button-secondary button') as HTMLButtonElement;
    expect([submit.type, submit.classList.contains('large'), submit.textContent?.trim()]).toEqual(['submit', true, words('shell.sign-in.submit')]);
    expect(host(fixture).textContent).not.toContain(words('shell.sign-in.readme'));
  });

  it('signs in with the file\'s account when Enter the demo is pressed', async () => {
    const { fixture, calls } = await render({ demo: true, name: 'n', password: 'p' }, (call) => (ends(call, '/login') ? reply(200, pair('A1', 'R1')) : undefined));
    press(fixture, 'ocu-button-primary');
    await until(fixture, () => TestBed.inject(Session).signedIn());
    expect(calls.find((call) => ends(call, '/login'))?.body).toEqual({ user: 'n', password: 'p' });
    expect(stored()).toEqual({ access: 'A1', refresh: 'R1' });
  });

  it('signs in with the typed name and password on a submit', async () => {
    const { fixture, calls } = await render({ demo: false }, (call) => (ends(call, '/login') ? reply(200, pair('A1', 'R1')) : undefined));
    type(fixture, 'sam', 'ocudocket');
    press(fixture, 'ocu-button-primary');
    await until(fixture, () => TestBed.inject(Session).signedIn());
    expect(calls.find((call) => ends(call, '/login'))?.body).toEqual({ user: 'sam', password: 'ocudocket' });
  });

  it('sends empty fields as they are, with no check of its own', async () => {
    const { fixture, calls } = await render({ demo: false }, () => reply(401));
    press(fixture, 'ocu-button-primary');
    await until(fixture, () => q(fixture, 'ocu-result-notice') !== null);
    expect(calls.find((call) => ends(call, '/login'))?.body).toEqual({ user: '', password: '' });
  });

  it('shows the progress line in the pressed button\'s place in the same change detection, and a second press calls nothing', async () => {
    let answer: (response: Response) => void = () => undefined;
    const { fixture, calls } = await render({ demo: false }, (call) => (ends(call, '/login') ? new Promise<Response>((resolve) => (answer = resolve)) : undefined));
    type(fixture, 'sam', 'x');
    press(fixture, 'ocu-button-primary');
    fixture.detectChanges();
    const progress = q(fixture, 'ocu-button-primary ocu-progress-line');
    expect(progress?.textContent).toContain(words('shell.sign-in.checking'));
    expect(q(fixture, 'ocu-button-primary button')).toBeNull();
    (q(fixture, 'form') as HTMLFormElement).requestSubmit();
    fixture.detectChanges();
    expect(calls.filter((call) => ends(call, '/login')).length).toBe(1);
    answer(reply(200, pair('A1', 'R1')));
    await until(fixture, () => TestBed.inject(Session).signedIn());
  });

  it('keeps one press from a second button while the first is checking', async () => {
    let answer: (response: Response) => void = () => undefined;
    const { fixture, calls } = await render({ demo: true, name: 'n', password: 'p' }, (call) => (ends(call, '/login') ? new Promise<Response>((resolve) => (answer = resolve)) : undefined));
    press(fixture, 'ocu-button-primary');
    fixture.detectChanges();
    press(fixture, 'ocu-button-secondary');
    fixture.detectChanges();
    expect(calls.filter((call) => ends(call, '/login')).length).toBe(1);
    answer(reply(200, pair('A1', 'R1')));
    await until(fixture, () => TestBed.inject(Session).signedIn());
  });

  it('on a refusal brings the button back with a warning above it and keeps the name and the password', async () => {
    const { fixture } = await render({ demo: false }, () => reply(401));
    type(fixture, 'sam', 'wrong-value');
    press(fixture, 'ocu-button-primary');
    await until(fixture, () => q(fixture, 'ocu-result-notice') !== null);
    const notice = q(fixture, 'ocu-result-notice') as HTMLElement;
    expect(notice.getAttribute('data-tone')).toBe('warning');
    expect(notice.textContent?.trim()).toBe(words('shell.sign-in.refused'));
    expect(notice.closest('ocu-status')?.nextElementSibling?.tagName.toLowerCase()).toBe('ocu-button-primary');
    expect(q(fixture, 'ocu-button-primary button')).not.toBeNull();
    expect((q(fixture, '#ocu-sign-in-name') as HTMLInputElement).value).toBe('sam');
    expect((q(fixture, '#ocu-sign-in-password') as HTMLInputElement).value).toBe('wrong-value');
  });

  it('on the demo says the first sentence alone for a refusal, above the button that was pressed', async () => {
    const { fixture } = await render({ demo: true, name: 'n', password: 'p' }, () => reply(401));
    press(fixture, 'ocu-button-secondary');
    await until(fixture, () => q(fixture, 'ocu-result-notice') !== null);
    expect(q(fixture, 'ocu-result-notice')?.textContent?.trim()).toBe(words('shell.sign-in.refused-demo'));
    expect(q(fixture, 'ocu-result-notice')?.closest('ocu-status')?.nextElementSibling?.tagName.toLowerCase()).toBe('ocu-button-secondary');
    press(fixture, 'ocu-button-primary');
    await until(fixture, () => q(fixture, '.demo ocu-result-notice') !== null);
    expect(q(fixture, '.submit ocu-result-notice')).toBeNull();
  });

  it('moves no focus on a refusal or on no answer: the field the reader was in keeps it', async () => {
    let answers = 0;
    const { fixture } = await render({ demo: false }, (call) => {
      if (!ends(call, '/login')) return undefined;
      answers += 1;
      return answers === 1 ? reply(401) : reply(500);
    });
    const password = q(fixture, '#ocu-sign-in-password') as HTMLInputElement;
    password.focus();
    expect(document.activeElement).toBe(password);
    (q(fixture, 'form') as HTMLFormElement).requestSubmit();
    await until(fixture, () => q(fixture, 'ocu-result-notice') !== null);
    expect(document.activeElement, 'after a refusal').toBe(password);
    (q(fixture, 'form') as HTMLFormElement).requestSubmit();
    await until(fixture, () => q(fixture, 'ocu-failure-notice') !== null);
    expect(document.activeElement, 'after no answer').toBe(password);
  });

  it('removes the notice at the next press', async () => {
    let answer: (response: Response) => void = () => undefined;
    let first = true;
    const { fixture } = await render({ demo: false }, (call) => {
      if (!ends(call, '/login')) return undefined;
      if (first) {
        first = false;
        return reply(401);
      }
      return new Promise<Response>((resolve) => (answer = resolve));
    });
    press(fixture, 'ocu-button-primary');
    await until(fixture, () => q(fixture, 'ocu-result-notice') !== null);
    press(fixture, 'ocu-button-primary');
    fixture.detectChanges();
    expect(q(fixture, 'ocu-result-notice')).toBeNull();
    answer(reply(200, pair('A1', 'R1')));
    await until(fixture, () => TestBed.inject(Session).signedIn());
  });

  it('removes a session notice at a press, while the sign-in is checking', async () => {
    let answer: (response: Response) => void = () => undefined;
    TestBed.inject(Session).notice.set('signed-out');
    const { fixture } = await render({ demo: false }, (call) => (ends(call, '/login') ? new Promise<Response>((resolve) => (answer = resolve)) : undefined));
    expect(q(fixture, 'ocu-result-notice')).not.toBeNull();
    press(fixture, 'ocu-button-primary');
    fixture.detectChanges();
    expect(q(fixture, 'ocu-button-primary ocu-progress-line')).not.toBeNull();
    expect(q(fixture, 'ocu-result-notice')).toBeNull();
    answer(reply(200, pair('A1', 'R1')));
    await until(fixture, () => TestBed.inject(Session).signedIn());
  });

  it('shows the failure notice when the platform does not answer, and its Try again repeats the same sign-in', async () => {
    let attempts = 0;
    const { fixture, calls } = await render({ demo: false }, (call) => {
      if (!ends(call, '/login')) return undefined;
      attempts += 1;
      return attempts === 1 ? undefined : reply(200, pair('A1', 'R1'));
    });
    type(fixture, 'sam', 'ocudocket');
    press(fixture, 'ocu-button-primary');
    await until(fixture, () => q(fixture, 'ocu-failure-notice') !== null);
    expect(q(fixture, 'ocu-result-notice')?.getAttribute('data-tone')).toBe('warning');
    expect(q(fixture, 'ocu-failure-notice')?.closest('ocu-status')?.nextElementSibling?.tagName.toLowerCase()).toBe('ocu-button-primary');
    (q(fixture, 'ocu-failure-notice button') as HTMLButtonElement).click();
    await until(fixture, () => TestBed.inject(Session).signedIn());
    const logins = calls.filter((call) => ends(call, '/login'));
    expect(logins.map((call) => call.body)).toEqual([
      { user: 'sam', password: 'ocudocket' },
      { user: 'sam', password: 'ocudocket' },
    ]);
  });

  it('treats an answer that is not a 401 as no answer', async () => {
    const { fixture } = await render({ demo: false }, () => reply(500));
    press(fixture, 'ocu-button-primary');
    await until(fixture, () => q(fixture, 'ocu-failure-notice') !== null);
    expect(q(fixture, 'ocu-result-notice')?.textContent).not.toContain(words('shell.sign-in.refused'));
  });

  it('shows the lockup, the title and the failure notice when sign-in.json cannot be read, and reads it again on Try again', async () => {
    let readable = false;
    const calls = stubNetwork((call) => {
      if (!ends(call, '/sign-in.json')) return undefined;
      return readable ? reply(200, { demo: false }) : new Response('<html></html>', { status: 200 });
    });
    const fixture = TestBed.createComponent(SignInComponent);
    await until(fixture, () => q(fixture, 'ocu-failure-notice') !== null);
    expect(q(fixture, 'ocu-brand')).not.toBeNull();
    expect(q(fixture, 'h1')).not.toBeNull();
    expect(q(fixture, 'form')).toBeNull();
    readable = true;
    (q(fixture, 'ocu-failure-notice button') as HTMLButtonElement).click();
    await until(fixture, () => q(fixture, 'form') !== null);
    expect(q(fixture, 'ocu-failure-notice')).toBeNull();
    expect(calls.length).toBe(2);
  });

  it('treats a demo file with no account, and a failed read, as unreadable', async () => {
    for (const file of [{ demo: true }, undefined]) {
      TestBed.resetTestingModule();
      TestBed.configureTestingModule({ providers: [{ provide: ShellApi, useClass: ProbeApi }] });
      const { fixture } = await render(file);
      expect(q(fixture, 'ocu-failure-notice'), JSON.stringify(file)).not.toBeNull();
      expect(q(fixture, 'form')).toBeNull();
    }
  });

  it('shows the session notices above Sign in, or above Enter the demo for the demo\'s signed-out notice', async () => {
    const cases: Array<[unknown, 'ended' | 'ended-action' | 'signed-out', string, string, string]> = [
      [{ demo: false }, 'ended', 'warning', 'shell.sign-in.ended', 'ocu-button-primary'],
      [{ demo: false }, 'ended-action', 'warning', 'shell.sign-in.ended-action', 'ocu-button-primary'],
      [{ demo: false }, 'signed-out', 'success', 'shell.sign-in.signed-out', 'ocu-button-primary'],
      [{ demo: true, name: 'n', password: 'p' }, 'signed-out', 'success', 'shell.sign-in.signed-out', 'ocu-button-primary'],
    ];
    for (const [file, notice, tone, key, next] of cases) {
      TestBed.resetTestingModule();
      TestBed.configureTestingModule({ providers: [{ provide: ShellApi, useClass: ProbeApi }] });
      TestBed.inject(Session).notice.set(notice);
      const { fixture } = await render(file);
      const shown = q(fixture, 'ocu-result-notice') as HTMLElement;
      expect([shown.getAttribute('data-tone'), shown.textContent?.trim(), shown.closest('ocu-status')?.nextElementSibling?.tagName.toLowerCase()], notice).toEqual([tone, words(key as keyof typeof strings), next]);
      expect(host(fixture).querySelectorAll('ocu-result-notice').length).toBe(1);
    }
  });
});
