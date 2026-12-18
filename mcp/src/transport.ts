// The one place the server calls the network. The generated ApiClient extends ApiTransport and calls send() once for each contract
// operation. Every request carries the channel header with mcp; a request that needs a token carries it as a Bearer token; a 401
// signs in again once and repeats the request once. Erasable syntax only: Node runs this file as it is.
import { answeredStatus, noAnswer, signInRefused } from './lines.ts';

export interface ApiRequest {
  readonly method: string;
  readonly path: string;
  readonly auth: boolean;
  readonly body?: unknown;
  readonly query?: Readonly<Record<string, string | number | boolean | undefined>>;
  readonly header?: Readonly<Record<string, string | number | boolean | undefined>>;
}

export interface TransportOptions {
  /** The origin of the install (scheme, host, port). */
  readonly origin: string;
  /** The access token to send, or null when there is none yet. */
  readonly token: () => string | null;
  /** Signs in again after a 401 on a request that sent the given token (null when it sent none). */
  readonly signIn: (stale: string | null) => Promise<void>;
}

/** An answer that is not a success. `code` and `body` are the API's error body when it has the shape {code, message}. */
export class ApiError extends Error {
  readonly status: number;
  readonly code: string | null;
  readonly body: string | null;

  constructor(status: number, code: string | null, message: string, body: string | null) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.code = code;
    this.body = body;
  }

  /** What a tool returns for this failure: the API's error body as served, else the one fixed line. */
  get text(): string {
    return this.code !== null && this.body !== null ? this.body : this.message;
  }
}

const ANSWER_LIMIT_MS = 120_000;

interface Reply {
  readonly status: number;
  readonly text: string;
}

function errorShape(text: string): { code: string; message: string } | null {
  try {
    const parsed: unknown = JSON.parse(text);
    if (parsed !== null && typeof parsed === 'object' && 'code' in parsed && 'message' in parsed && typeof parsed.code === 'string' && typeof parsed.message === 'string') {
      return { code: parsed.code, message: parsed.message };
    }
  } catch {
    return null;
  }
  return null;
}

export class ApiTransport {
  private readonly options: TransportOptions;

  constructor(options: TransportOptions) {
    this.options = options;
  }

  protected async send<T>(request: ApiRequest): Promise<T> {
    const sent = request.auth ? this.options.token() : null;
    let reply = await this.once(request, sent);
    if (reply.status === 401 && request.auth) {
      await this.options.signIn(sent);
      reply = await this.once(request, this.options.token());
    }
    return this.answer<T>(reply);
  }

  private async once(request: ApiRequest, token: string | null): Promise<Reply> {
    const headers: Record<string, string> = {};
    for (const [name, value] of Object.entries(request.header ?? {})) {
      if (value !== undefined) headers[name] = String(value);
    }
    headers['X-OcuDocket-Channel'] = 'mcp';
    if (token !== null) headers['Authorization'] = `Bearer ${token}`;
    let body: string | undefined;
    if (request.body !== undefined) {
      headers['Content-Type'] = 'application/json';
      body = JSON.stringify(request.body);
    }
    const parameters = new URLSearchParams();
    for (const [name, value] of Object.entries(request.query ?? {})) {
      if (value !== undefined) parameters.set(name, String(value));
    }
    const query = parameters.toString();
    const address = `${this.options.origin}${request.path}${query === '' ? '' : `?${query}`}`;
    try {
      const response = await fetch(address, { method: request.method, headers, body, signal: AbortSignal.timeout(ANSWER_LIMIT_MS) });
      return { status: response.status, text: await response.text() };
    } catch {
      throw new ApiError(0, null, noAnswer(this.options.origin), null);
    }
  }

  /** A success is the API's JSON; one with no body, or a body that is not JSON, is the fixed line with its own status. */
  private answer<T>(reply: Reply): T {
    if (reply.status >= 200 && reply.status < 300) {
      try {
        return JSON.parse(reply.text) as T;
      } catch {
        throw new ApiError(reply.status, null, answeredStatus(reply.status), null);
      }
    }
    if (reply.status === 401) throw new ApiError(401, null, signInRefused(401), null);
    const shape = errorShape(reply.text);
    if (shape === null) throw new ApiError(reply.status, null, answeredStatus(reply.status), null);
    throw new ApiError(reply.status, shape.code, shape.message, reply.text);
  }
}
