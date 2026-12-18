// The one-call script of the stack tests (test/stack/call.mjs, run by the browser spec of Story 29.2 in a process of its own) is judged
// here against a stub of the API: it prints the tool's result as one JSON line, an error result included, and exits 0; with a server
// that cannot start it exits 1 with one line that holds no password; with its input missing it exits 2. No stack is started.
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import test from 'node:test';

import { MCP_DIR, ensureGenerated, serverEnv, startStub, tokenPair } from './support.mjs';

const API = '/ocudocket/api';
const PASSWORD = 'call-script-password-4711';
const ENVELOPE = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'supplied', stateVersion: '1-4' };
const LIST = { ...ENVELOPE, data: { count: { text: '2', value: '2' }, groups: [], noneLeft: null } };

/** Runs call.mjs against a stub with the arguments given; resolves { code, stdout, stderr }. */
async function run(t, { handle, args, env = {} }) {
  ensureGenerated();
  const stub = await startStub(handle);
  t.after(() => stub.close());
  const child = spawn(process.execPath, ['test/stack/call.mjs', ...args], { cwd: MCP_DIR, env: { ...serverEnv(stub.origin, 'sam-stub', PASSWORD), ...env }, stdio: ['ignore', 'pipe', 'pipe'] });
  let stdout = '';
  let stderr = '';
  child.stdout.setEncoding('utf8');
  child.stderr.setEncoding('utf8');
  child.stdout.on('data', (chunk) => (stdout += chunk));
  child.stderr.on('data', (chunk) => (stderr += chunk));
  const code = await new Promise((resolve) => child.on('close', resolve));
  return { code, stdout, stderr, requests: stub.requests };
}

const api = (request) => (request.path === `${API}/login` ? tokenPair('t1') : request.path === `${API}/v1/decisions` ? { status: 200, json: LIST } : { status: 404, json: { code: 'not-found', message: 'There is no decision with this uid.' } });

test('one tool call: the result is printed as one JSON line and the script exits 0', async (t) => {
  const { code, stdout, stderr } = await run(t, { handle: api, args: ['list_decisions', '{}'] });
  assert.equal(code, 0, stderr);
  assert.equal(stdout.trim().split('\n').length, 1);
  assert.deepEqual(JSON.parse(stdout), { content: [{ type: 'text', text: JSON.stringify(LIST) }] });
});

test('a tool error is a result, printed, with exit 0', async (t) => {
  const { code, stdout, stderr } = await run(t, { handle: api, args: ['get_decision', '{"uid":"no-such__x"}'] });
  assert.equal(code, 0, stderr);
  const result = JSON.parse(stdout);
  assert.equal(result.isError, true);
  assert.equal(result.content[0].text, JSON.stringify({ code: 'not-found', message: 'There is no decision with this uid.' }));
});

test('a server that stops at start: exit 1 and one line on stderr with the server\'s own line and no password', async (t) => {
  const { code, stdout, stderr } = await run(t, { handle: (request) => (request.path === `${API}/login` ? { status: 401, json: {} } : api(request)), args: ['list_decisions', '{}'] });
  assert.equal(code, 1);
  assert.equal(stdout, '');
  assert.equal(stderr.trim().split('\n').length, 1, stderr);
  assert.ok(stderr.trim().endsWith('the server said: The sign-in to OcuDocket was refused (HTTP 401).'), stderr);
  assert.ok(!stderr.includes(PASSWORD), 'the password is printed');
});

test('input missing: exit 2, nothing printed on stdout, and no request', async (t) => {
  const missingArguments = await run(t, { handle: api, args: ['list_decisions'] });
  assert.equal(missingArguments.code, 2);
  assert.equal(missingArguments.stdout, '');
  assert.equal(missingArguments.requests.length, 0);
  const noPassword = await run(t, { handle: api, args: ['list_decisions', '{}'], env: { OCUDOCKET_MCP_PASSWORD: '' } });
  assert.equal(noPassword.code, 2);
  assert.equal(noPassword.requests.length, 0);
});
