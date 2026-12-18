import { Injectable, inject } from '@angular/core';

import { ApiClient, ApiError } from '../../generated/api';
import { Session, SignInFile, parseSignInFile } from './session';

/** The shape of a call the generated transport sends. */
type ShellRequest = Parameters<ApiClient['send']>[0];

/** Where sign-in.json is read from. It is not part of the API's contract. */
const SIGN_IN_FILE = '/ocudocket/sign-in.json';

const isRefused = (error: unknown): error is ApiError => error instanceof ApiError && error.status === 401;

/** Calls refused together share one refresh; `press` says that one of them changed data. */
interface RefusedGroup {
  outcome: Promise<boolean>;
  press: boolean;
}

/**
 * The one client every call after sign-in goes through, and the one place a 401 from such a call is handled. A call that
 * carries no token (the sign-in, the refresh, sign-in.json) is sent once as it is. A call refused with the token the session
 * still holds is repeated once, after one refresh shared by every call refused with it. A refused refresh, or a refused repeat,
 * ends the session: the online demo signs in again from sign-in.json, a local install shows the sign-in.
 */
@Injectable({ providedIn: 'root' })
export class ShellApi extends ApiClient {
  private readonly session: Session;
  private group: RefusedGroup | null = null;

  constructor() {
    const session = inject(Session);
    super({ token: () => session.accessToken(), channel: 'screen' });
    this.session = session;
  }

  /** The text of sign-in.json, read with no token. */
  readSignInFile(): Promise<unknown> {
    return this.send<unknown>({ method: 'GET', path: SIGN_IN_FILE, auth: false });
  }

  protected override async send<T>(request: ShellRequest): Promise<T> {
    if (!request.auth) return this.sendOnce<T>(request);
    if (request.path.endsWith('/logout')) {
      try {
        return await this.sendOnce<T>(request);
      } catch (error) {
        if (isRefused(error)) return undefined as T;
        throw error;
      }
    }
    const sent = this.session.accessToken();
    try {
      return await this.sendOnce<T>(request);
    } catch (error) {
      if (!isRefused(error)) throw error;
      return this.afterRefusal<T>(request, sent, error);
    }
  }

  private sendOnce<T>(request: ShellRequest): Promise<T> {
    return super.send<T>(request);
  }

  private async afterRefusal<T>(request: ShellRequest, sent: string | null, refused: ApiError): Promise<T> {
    const stored = this.session.accessToken();
    if (stored === null) throw refused;
    let press = request.method !== 'GET';
    if (stored === sent) {
      const group = (this.group ??= this.startGroup());
      if (press) group.press = true;
      if (!(await group.outcome)) throw refused;
      press = group.press;
    }
    try {
      return await this.sendOnce<T>(request);
    } catch (error) {
      if (isRefused(error)) await this.end(press);
      throw error;
    }
  }

  /** The refresh starts after the callers that were refused together have joined and marked their kind of call. */
  private startGroup(): RefusedGroup {
    const group: RefusedGroup = { press: false, outcome: Promise.resolve(false) };
    group.outcome = Promise.resolve()
      .then(() => this.renew(group))
      .finally(() => {
        this.group = null;
      });
    return group;
  }

  /**
   * One refresh with the stored token; when the platform refuses it, the demo signs in again and a local install ends. An answer that
   * arrives after the tab signed out stores nothing.
   */
  private async renew(group: RefusedGroup): Promise<boolean> {
    const refreshToken = this.session.refreshToken();
    if (refreshToken !== null) {
      try {
        const renewed = await this.refresh({ grant_type: 'refresh_token', refresh_token: refreshToken });
        if (!this.session.signedIn()) return false;
        this.session.store(renewed);
        return true;
      } catch (error) {
        if (!isRefused(error)) throw error;
      }
    }
    const file = await this.readFile();
    if (file?.demo) {
      try {
        const signedIn = await this.login({ user: file.name, password: file.password });
        if (!this.session.signedIn()) return false;
        this.session.store(signedIn);
        return true;
      } catch (error) {
        if (!isRefused(error)) throw error;
        this.session.end(null);
        return false;
      }
    }
    this.session.end(group.press ? 'ended-action' : 'ended');
    return false;
  }

  /** The session ends after a refused repeat: no notice on the online demo. */
  private async end(press: boolean): Promise<void> {
    const file = await this.readFile();
    this.session.end(file?.demo ? null : press ? 'ended-action' : 'ended');
  }

  private async readFile(): Promise<SignInFile | null> {
    try {
      return parseSignInFile(await this.readSignInFile());
    } catch {
      return null;
    }
  }
}
