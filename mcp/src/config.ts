// The configuration: three variables of the environment and nothing else. There is no default account.
import { BAD_URL, notSet } from './lines.ts';

export interface Config {
  /** The origin of the install: scheme, host and port. */
  readonly origin: string;
  readonly user: string;
  readonly password: string;
}

/** A configuration that cannot be used; the message is the one line the server prints. */
export class ConfigError extends Error {}

function required(env: Readonly<Record<string, string | undefined>>, name: string): string {
  const value = env[name];
  if (value === undefined || value === '') throw new ConfigError(notSet(name));
  return value;
}

export function readConfig(env: Readonly<Record<string, string | undefined>>): Config {
  const address = required(env, 'OCUDOCKET_MCP_URL');
  const user = required(env, 'OCUDOCKET_MCP_USER');
  const password = required(env, 'OCUDOCKET_MCP_PASSWORD');
  let origin: string;
  try {
    const url = new URL(address);
    if (url.protocol !== 'http:' && url.protocol !== 'https:') throw new ConfigError(BAD_URL);
    origin = url.origin;
  } catch {
    throw new ConfigError(BAD_URL);
  }
  return { origin, user, password };
}
