// The sign-in: the generated client's login call with the configured account, the access token it answers, and the one sign-in that
// calls refused together share. The token is kept in memory only.
import { ApiClient } from '../generated/api.ts';
import type { Config } from './config.ts';

export class Session {
  readonly client: ApiClient;
  private readonly config: Config;
  private token: string | null = null;
  private pending: Promise<void> | null = null;

  constructor(config: Config) {
    this.config = config;
    this.client = new ApiClient({
      origin: config.origin,
      token: () => this.token,
      signIn: (stale) => this.signIn(stale),
    });
  }

  /** Signs in. Rejects with an ApiError whose message is the line to print. */
  start(): Promise<void> {
    return this.signIn(null);
  }

  private signIn(stale: string | null): Promise<void> {
    if (this.pending !== null) return this.pending;
    // Another call has already replaced the token this request was refused with: nothing to sign in for.
    if (this.token !== null && this.token !== stale) return Promise.resolve();
    const attempt = this.login().finally(() => {
      this.pending = null;
    });
    this.pending = attempt;
    return attempt;
  }

  private async login(): Promise<void> {
    const pair = await this.client.login({ user: this.config.user, password: this.config.password });
    this.token = pair.access_token;
  }
}
