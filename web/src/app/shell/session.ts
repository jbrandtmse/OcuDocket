import { Injectable, Injector, computed, inject, signal } from '@angular/core';

import { Envelope, StatusPayload, TokenPair } from '../../generated/api';
import { ShellApi } from './shell-api';

/**
 * What sign-in.json says: a local install, or the online demo with the shared account the "Enter the demo" button signs in with.
 * Stories 1.13 and 1.15 read this shape.
 */
export type SignInFile = { readonly demo: false } | { readonly demo: true; readonly name: string; readonly password: string };

/** The message the sign-in shows above its button after the session ended or the reader signed out. */
export type SessionNotice = 'ended' | 'ended-action' | 'signed-out';

/** The one key the shell keeps in the tab's sessionStorage: the access and refresh tokens and the last reset number seen. */
export const SESSION_KEY = 'ocudocket.session';

interface StoredPair {
  readonly access: string;
  readonly refresh: string;
}

interface Stored {
  readonly pair: StoredPair | null;
  readonly resetNumber: number | null;
}

function readStored(): Stored {
  try {
    const parsed: unknown = JSON.parse(sessionStorage.getItem(SESSION_KEY) ?? 'null');
    if (parsed === null || typeof parsed !== 'object') return { pair: null, resetNumber: null };
    const { access, refresh, resetNumber } = parsed as Record<string, unknown>;
    return {
      pair: typeof access === 'string' && access !== '' && typeof refresh === 'string' && refresh !== '' ? { access, refresh } : null,
      resetNumber: typeof resetNumber === 'number' && Number.isFinite(resetNumber) ? resetNumber : null,
    };
  } catch {
    return { pair: null, resetNumber: null };
  }
}

/** Writes the one stored object; nothing is stored when it would hold neither tokens nor a reset number. */
function writeStored(pair: StoredPair | null, resetNumber: number | null): void {
  try {
    if (pair === null && resetNumber === null) sessionStorage.removeItem(SESSION_KEY);
    else sessionStorage.setItem(SESSION_KEY, JSON.stringify({ ...pair, ...(resetNumber === null ? {} : { resetNumber }) }));
  } catch {
    // The values stay in memory for this page's life.
  }
}

/** The file's text as a SignInFile, or an error when it is not one. */
export function parseSignInFile(raw: unknown): SignInFile {
  if (raw !== null && typeof raw === 'object') {
    const { demo, name, password } = raw as Record<string, unknown>;
    if (demo === false) return { demo: false };
    if (demo === true && typeof name === 'string' && typeof password === 'string') return { demo: true, name, password };
  }
  throw new Error('sign-in.json is not a sign-in file');
}

/** True for an answer that carries the fields the shell reads from a status: a state version and a data object. */
function isStatusAnswer(answer: unknown): answer is Envelope & { data: StatusPayload } {
  if (answer === null || typeof answer !== 'object') return false;
  const { stateVersion, data } = answer as Record<string, unknown>;
  return typeof stateVersion === 'string' && data !== null && typeof data === 'object';
}

/**
 * The tab's session: the platform's tokens and the last reset number seen in the tab's sessionStorage, the message the sign-in
 * shows, and the last status answer. Clearing the tokens keeps the reset number. Only the shell reads its own key (`SESSION_KEY`); the guide keeps its progress under a key of its own.
 */
@Injectable({ providedIn: 'root' })
export class Session {
  private readonly injector = inject(Injector);
  private readonly held = readStored();
  private readonly pair = signal<StoredPair | null>(this.held.pair);
  private resetNumber: number | null = this.held.resetNumber;

  readonly signedIn = computed(() => this.pair() !== null);
  readonly notice = signal<SessionNotice | null>(null);
  readonly status = signal<(Envelope & { data: StatusPayload }) | null>(null);

  accessToken(): string | null {
    return this.pair()?.access ?? null;
  }

  refreshToken(): string | null {
    return this.pair()?.refresh ?? null;
  }

  store(pair: TokenPair): void {
    const stored = { access: pair.access_token, refresh: pair.refresh_token };
    writeStored(stored, this.resetNumber);
    this.pair.set(stored);
  }

  /**
   * Notes the reset number a status answer carries. The first one this tab sees is stored and moves nothing; the same number
   * moves nothing; a different one is stored and answers true, however far it moved.
   */
  noteResetNumber(resetNumber: number): boolean {
    const moved = this.resetNumber !== null && this.resetNumber !== resetNumber;
    if (this.resetNumber !== resetNumber) {
      this.resetNumber = resetNumber;
      writeStored(this.pair(), resetNumber);
    }
    return moved;
  }

  clear(): void {
    writeStored(null, this.resetNumber);
    this.pair.set(null);
    this.status.set(null);
  }

  /** The session is over: the tokens go, and the sign-in shows the notice (none for the online demo). */
  end(notice: SessionNotice | null): void {
    this.clear();
    this.notice.set(notice);
  }

  /** Reads sign-in.json afresh; rejects when it cannot be read or is not a sign-in file. */
  async signInFile(): Promise<SignInFile> {
    return parseSignInFile(await this.api().readSignInFile());
  }

  /** The platform's login. Rejects with the call's error when it is refused or unanswered. */
  async signIn(name: string, password: string): Promise<void> {
    this.store(await this.api().login({ user: name, password }));
    this.notice.set(null);
  }

  /**
   * The platform's logout, sent with the current token; then the tokens go and the sign-in says so at once, without waiting for
   * the answer. The returned promise settles when the call has, whatever it answered.
   */
  async signOut(): Promise<void> {
    const told = this.api()
      .logout()
      .catch(() => undefined);
    this.clear();
    this.notice.set('signed-out');
    await told;
  }

  /**
   * One status read. True when an answer was kept. A failed read, or an answer that is not a status object, leaves the last
   * answer and answers false, and an answer that arrives after the tokens went is dropped and answers false.
   */
  async readStatus(): Promise<boolean> {
    try {
      const answer = await this.api().getStatus();
      if (!this.signedIn() || !isStatusAnswer(answer)) return false;
      this.status.set(answer);
      return true;
    } catch {
      return false;
    }
  }

  private api(): ShellApi {
    return this.injector.get(ShellApi);
  }
}
