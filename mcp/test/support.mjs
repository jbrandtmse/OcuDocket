// Shared by the tests: the generated client, a stub of the API, an MCP client over stdio that starts the server as a person's client
// would (`node src/server.ts` with an environment), which is the stdio client of tools/stdio-client.mjs, and a run of a node script.
import { spawn } from 'node:child_process';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { generate } from '../tools/generate.mjs';
import { startStdioServer } from '../tools/stdio-client.mjs';

export const MCP_DIR = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const ROOT = path.resolve(MCP_DIR, '..');

let generated = false;
/** Writes mcp/generated/api.ts once for the process (the write is atomic, so tests in other processes read it whole). */
export function ensureGenerated() {
  if (!generated) {
    generate();
    generated = true;
  }
}

/**
 * A stub of the API on 127.0.0.1. `handle(request)` returns (or resolves to) { status, json } or { status, text }; every request is recorded as
 * { method, path, query, headers, body }.
 */
export async function startStub(handle) {
  const requests = [];
  const server = http.createServer((req, res) => {
    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', async () => {
      const url = new URL(req.url, 'http://stub.invalid');
      const request = {
        method: req.method,
        path: url.pathname,
        query: Object.fromEntries(url.searchParams),
        headers: req.headers,
        body: Buffer.concat(chunks).toString('utf8'),
      };
      requests.push(request);
      const answer = (await handle(request, requests)) ?? { status: 404, json: { code: 'not-found', message: 'Nothing here.' } };
      const text = answer.text ?? JSON.stringify(answer.json ?? {});
      res.writeHead(answer.status, { 'Content-Type': answer.text === undefined ? 'application/json' : 'text/plain' });
      res.end(text);
    });
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const { port } = server.address();
  return {
    origin: `http://127.0.0.1:${port}`,
    requests,
    /** Cuts every open connection, so a request still waiting for its answer gets none; the stub goes on listening. */
    drop: () => server.closeAllConnections(),
    close: () =>
      new Promise((resolve) => {
        server.closeAllConnections();
        server.close(resolve);
      }),
  };
}

/** The answer of the login call: a token pair with the given access token. */
export function tokenPair(access) {
  return { status: 200, json: { access_token: access, refresh_token: `refresh-of-${access}`, sub: 'sam', iat: 1, exp: 2 } };
}

/** An environment for the server: the three variables, and nothing of the person's own. */
export function serverEnv(origin, user = 'tester', password = 'secret-password-for-tests') {
  return { PATH: process.env.PATH ?? '', OCUDOCKET_MCP_URL: origin, OCUDOCKET_MCP_USER: user, OCUDOCKET_MCP_PASSWORD: password };
}

/** Starts the server with the environment, through the one stdio client of the tools folder (the canned request uses it too). */
export function startServer(env, t) {
  ensureGenerated();
  const server = startStdioServer({ env, clientName: 'ocudocket-mcp-test' });
  // A failed assertion must not leave the server running: the test runner would wait for it forever.
  if (t) t.after(() => server.close());
  return server;
}

/**
 * Runs `command` with `args` in `cwd` with `env` and no stdin; resolves { code, stdout, stderr }. When the command cannot be started
 * it rejects with an error that carries the message only (not the arguments, which may hold a password).
 */
export async function runCommand(command, args, { cwd, env }) {
  const child = spawn(command, args, { cwd, env, stdio: ['ignore', 'pipe', 'pipe'] });
  let stdout = '';
  let stderr = '';
  child.stdout.setEncoding('utf8');
  child.stderr.setEncoding('utf8');
  child.stdout.on('data', (chunk) => (stdout += chunk));
  child.stderr.on('data', (chunk) => (stderr += chunk));
  const code = await new Promise((resolve, reject) => {
    child.on('error', (error) => reject(new Error(error.message)));
    child.on('close', resolve);
  });
  return { code, stdout, stderr };
}

/** Runs `node <script>` in `cwd` with `env` and no stdin, as a person runs a script; resolves { code, stdout, stderr }. */
export async function runNode(script, { cwd = MCP_DIR, env }) {
  return runCommand(process.execPath, [script], { cwd, env });
}

/** Runs the server to its end with no MCP traffic (a start that must fail); resolves { code, stdout, stderr }. */
export async function runToExit(env, t) {
  const server = startServer(env, t);
  const code = await server.exited;
  return { code, ...server.output() };
}

/** The text of a tool result's one text block. */
export function textOf(result) {
  if (result.content.length !== 1 || result.content[0].type !== 'text') throw new Error('a tool answers with one text block');
  return result.content[0].text;
}
