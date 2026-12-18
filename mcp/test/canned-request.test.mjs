// The canned request (canned-request.mjs) run as a person runs it, against a stub of the API: what it prints, what it says when it
// cannot go on, and which calls the API sees. No stack is started. The stdout checks are byte for byte: nothing is parsed or reworded.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { CLIENT_MISSING, CLIENT_NOT_GENERATED, PACKAGES_MISSING } from '../src/lines.ts';
import { MCP_DIR, ROOT, ensureGenerated, runNode, serverEnv, startStub, tokenPair } from './support.mjs';

const API = '/ocudocket/api';
const PASSWORD = 'canned-request-password-4711';
const NAMES = ['list_decisions', 'get_decision', 'get_next_expiring_lot', 'get_on_time_share', 'get_storm_warning', 'approve_decision'];
const ENVELOPE = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'supplied', stateVersion: '1-4' };
const LIST = { ...ENVELOPE, data: { count: { text: '2', value: '2' }, groups: [{ deadline: '2026-12-12', decisions: [{ uid: 'a__1', amount: 1.5 }] }] } };
// The tool's text block is the server's one line of JSON of the API's answer: the script prints it without a parse of its own.
const LIST_TEXT = JSON.stringify(LIST);

const api = (request) => {
  if (request.path === `${API}/login`) return tokenPair('t1');
  if (request.path === `${API}/v1/decisions`) return { status: 200, json: LIST };
  return undefined;
};

/** The environment of a person's shell, as the script gets it: PATH (TMPDIR when set) and the three variables, no key of any kind. */
function environment(origin, extra = {}) {
  return { ...serverEnv(origin, 'sam-stub', PASSWORD), ...(process.env.TMPDIR ? { TMPDIR: process.env.TMPDIR } : {}), ...extra };
}

/** Runs `node canned-request.mjs` in `cwd`; resolves { code, stdout, stderr }. */
const runScript = ({ cwd = MCP_DIR, script = 'canned-request.mjs', env }) => runNode(script, { cwd, env });

/** The calls the stub saw, as `METHOD path`. */
const calls = (stub) => stub.requests.map((request) => `${request.method} ${request.path}`);

/** Starts a stub for the test; resolves it. */
async function stubFor(t, handle = api) {
  const stub = await startStub(handle);
  t.after(() => stub.close());
  return stub;
}

const printed = (text) => `tools/list\n${NAMES.join('\n')}\ntools/call list_decisions\n${text}\n`;

/**
 * A folder under TMPDIR holding a copy of mcp/ the way a person's checkout has it (without generated/), beside a web folder. `packages`:
 * true links the installed packages, 'one' installs only @modelcontextprotocol/server, false installs none.
 */
function copyOfMcp(t, { packages }) {
  const top = fs.mkdtempSync(path.join(os.tmpdir(), 'ocd-canned-'));
  t.after(() => fs.rmSync(top, { recursive: true, force: true }));
  const mcp = path.join(top, 'mcp');
  fs.mkdirSync(mcp);
  for (const name of ['canned-request.mjs', 'src', 'tools', 'package.json']) fs.cpSync(path.join(MCP_DIR, name), path.join(mcp, name), { recursive: true });
  if (packages === true) fs.symlinkSync(path.join(MCP_DIR, 'node_modules'), path.join(mcp, 'node_modules'));
  if (packages === 'one') {
    fs.mkdirSync(path.join(mcp, 'node_modules', '@modelcontextprotocol'), { recursive: true });
    fs.symlinkSync(path.join(MCP_DIR, 'node_modules', '@modelcontextprotocol', 'server'), path.join(mcp, 'node_modules', '@modelcontextprotocol', 'server'));
  }
  fs.symlinkSync(path.join(ROOT, 'web'), path.join(top, 'web'));
  return mcp;
}

test('the canned request prints the tools and the answer as served, makes one login and one list call, and exits 0', async (t) => {
  ensureGenerated();
  const stub = await stubFor(t);
  const { code, stdout, stderr } = await runScript({ env: environment(stub.origin) });
  assert.equal(stderr, '');
  assert.equal(stdout, printed(LIST_TEXT));
  assert.equal(code, 0);
  assert.equal(stub.requests.length, 2, JSON.stringify(stub.requests.map((request) => request.path)));
  assert.equal(stub.requests[0].method, 'POST');
  assert.equal(stub.requests[0].path, `${API}/login`);
  const [, list] = stub.requests;
  assert.equal(list.method, 'GET');
  assert.equal(list.path, `${API}/v1/decisions`);
  assert.equal(list.headers['authorization'], 'Bearer t1');
  assert.equal(list.headers['x-ocudocket-channel'], 'mcp');
  assert.ok(!stdout.includes(PASSWORD));
});

test('it runs from the repository\'s folder as node mcp/canned-request.mjs, and writes the client beside the script', async (t) => {
  const stub = await stubFor(t);
  const mcp = copyOfMcp(t, { packages: true });
  const top = path.dirname(mcp);
  const { code, stdout, stderr } = await runScript({ cwd: top, script: 'mcp/canned-request.mjs', env: environment(stub.origin, { OCD_ROOT: ROOT }) });
  assert.equal(stderr, '');
  assert.equal(stdout, printed(LIST_TEXT));
  assert.equal(code, 0);
  assert.ok(fs.existsSync(path.join(mcp, 'generated', 'api.ts')), 'the client was not written beside the script');
  assert.ok(!fs.existsSync(path.join(top, 'generated')), 'the client was written in the current folder');
});

test('with no API key or model setting in the environment (the three variables and PATH only) it is the same run', async (t) => {
  ensureGenerated();
  const stub = await stubFor(t);
  const env = environment(stub.origin);
  assert.deepEqual(Object.keys(env).filter((name) => !['PATH', 'TMPDIR'].includes(name)).sort(), ['OCUDOCKET_MCP_PASSWORD', 'OCUDOCKET_MCP_URL', 'OCUDOCKET_MCP_USER']);
  const { code, stdout, stderr } = await runScript({ env });
  assert.equal(stderr, '');
  assert.equal(stdout, printed(LIST_TEXT));
  assert.equal(code, 0);
  assert.deepEqual(calls(stub), [`POST ${API}/login`, `GET ${API}/v1/decisions`]);
});

test('a missing client is generated, then the request goes on (DW-563)', async (t) => {
  const stub = await stubFor(t);
  const mcp = copyOfMcp(t, { packages: true });
  assert.ok(!fs.existsSync(path.join(mcp, 'generated')));
  const { code, stdout, stderr } = await runScript({ cwd: mcp, env: environment(stub.origin, { OCD_ROOT: ROOT }) });
  assert.equal(stderr, '');
  assert.equal(stdout, printed(LIST_TEXT));
  assert.equal(code, 0);
  assert.ok(fs.existsSync(path.join(mcp, 'generated', 'api.ts')), 'the client was not written');
});

test('a client that differs from the contract is rewritten, then the request goes on', async (t) => {
  ensureGenerated();
  const stub = await stubFor(t);
  const mcp = copyOfMcp(t, { packages: true });
  const current = fs.readFileSync(path.join(MCP_DIR, 'generated', 'api.ts'), 'utf8');
  fs.mkdirSync(path.join(mcp, 'generated'));
  fs.writeFileSync(path.join(mcp, 'generated', 'api.ts'), `${current}\n// an older client\n`);
  const { code, stdout, stderr } = await runScript({ cwd: mcp, env: environment(stub.origin, { OCD_ROOT: ROOT }) });
  assert.equal(stderr, '');
  assert.equal(stdout, printed(LIST_TEXT));
  assert.equal(code, 0);
  assert.equal(fs.readFileSync(path.join(mcp, 'generated', 'api.ts'), 'utf8'), current, 'the older client was not rewritten');
});

test('without python3 it says what is needed, then the generator\'s message, prints nothing and makes no request (DW-563)', async (t) => {
  const stub = await stubFor(t);
  const noPython = fs.mkdtempSync(path.join(os.tmpdir(), 'ocd-nopython-'));
  t.after(() => fs.rmSync(noPython, { recursive: true, force: true }));
  const { code, stdout, stderr } = await runScript({ env: environment(stub.origin, { PATH: noPython }) });
  assert.equal(code, 1);
  assert.equal(stdout, '');
  const lines = stderr.trim().split('\n');
  assert.equal(lines[0], CLIENT_NOT_GENERATED);
  assert.ok(lines.length >= 2 && lines[1].includes('python3'), stderr);
  assert.equal(stub.requests.length, 0);
});

test('line G names Python 3 and claims no single cause, because the generator fails for more than one (DW-577 f, QA)', () => {
  assert.ok(CLIENT_NOT_GENERATED.includes('Python 3'), CLIENT_NOT_GENERATED);
  assert.ok(CLIENT_NOT_GENERATED.includes('python3'), CLIENT_NOT_GENERATED);
  assert.ok(CLIENT_NOT_GENERATED.includes('the message below says why'), 'it must point at the generator\'s own message');
  assert.ok(!/This needs Python 3/.test(CLIENT_NOT_GENERATED), 'it must not say that Python 3 is the only need');
  assert.ok(!/\b(only|because|missing|not installed)\b/i.test(CLIENT_NOT_GENERATED), CLIENT_NOT_GENERATED);
});

test('without the packages it says to run npm ci, prints nothing and makes no request (DW-563)', async (t) => {
  const stub = await stubFor(t);
  const mcp = copyOfMcp(t, { packages: false });
  const { code, stdout, stderr } = await runScript({ cwd: mcp, env: environment(stub.origin, { OCD_ROOT: ROOT }) });
  assert.equal(code, 1);
  assert.equal(stdout, '');
  assert.equal(stderr, `${PACKAGES_MISSING}\n`);
  assert.equal(stub.requests.length, 0);
  assert.ok(!fs.existsSync(path.join(mcp, 'generated')), 'the client was generated before the packages were checked');
});

test('with only one of the packages installed it says to run npm ci, prints nothing and makes no request (DW-563)', async (t) => {
  const stub = await stubFor(t);
  const mcp = copyOfMcp(t, { packages: 'one' });
  const { code, stdout, stderr } = await runScript({ cwd: mcp, env: environment(stub.origin, { OCD_ROOT: ROOT }) });
  assert.equal(code, 1);
  assert.equal(stdout, '');
  assert.equal(stderr, `${PACKAGES_MISSING}\n`);
  assert.equal(stub.requests.length, 0);
});

test('node src/server.ts without generated/ prints one line and exits 1', async (t) => {
  const stub = await stubFor(t);
  const mcp = copyOfMcp(t, { packages: true });
  assert.ok(!fs.existsSync(path.join(mcp, 'generated')));
  const { code, stdout, stderr } = await runNode('src/server.ts', { cwd: mcp, env: environment(stub.origin) });
  assert.equal(stderr, `${CLIENT_MISSING}\n`);
  assert.equal(stdout, '');
  assert.equal(code, 1);
  assert.equal(stub.requests.length, 0);
  assert.ok(!fs.existsSync(path.join(mcp, 'generated')), 'the server generated the client');
});

test('node src/server.ts without generated/ and without its variables: the missing client is the line, not the configuration', async (t) => {
  const mcp = copyOfMcp(t, { packages: true });
  const { code, stdout, stderr } = await runNode('src/server.ts', { cwd: mcp, env: process.env.TMPDIR ? { TMPDIR: process.env.TMPDIR } : {} });
  assert.equal(stderr, `${CLIENT_MISSING}\n`);
  assert.equal(stdout, '');
  assert.equal(code, 1);
});

test('a variable that is missing: the server\'s own line on stderr, nothing on stdout, exit 1', async (t) => {
  ensureGenerated();
  const stub = await stubFor(t);
  const env = environment(stub.origin);
  delete env.OCUDOCKET_MCP_PASSWORD;
  const { code, stdout, stderr } = await runScript({ env });
  assert.equal(code, 1);
  assert.equal(stdout, '');
  assert.equal(stderr, 'OCUDOCKET_MCP_PASSWORD is not set.\n');
  assert.equal(stub.requests.length, 0);
});

test('a sign-in that is refused: the server\'s line on stderr, no password anywhere, exit 1', async (t) => {
  ensureGenerated();
  const stub = await stubFor(t, (request) => (request.path === `${API}/login` ? { status: 401, json: {} } : api(request)));
  const { code, stdout, stderr } = await runScript({ env: environment(stub.origin) });
  assert.equal(code, 1);
  assert.equal(stdout, '');
  assert.equal(stderr, 'The sign-in to OcuDocket was refused (HTTP 401).\n');
  assert.ok(!stdout.includes(PASSWORD) && !stderr.includes(PASSWORD), 'the password is printed');
  assert.deepEqual(calls(stub), [`POST ${API}/login`]);
});

test('an API error is printed as served and the exit is 1', async (t) => {
  ensureGenerated();
  const error = { code: 'internal', message: 'Something broke.' };
  const body = JSON.stringify(error);
  const stub = await stubFor(t, (request) => (request.path === `${API}/v1/decisions` ? { status: 500, json: error } : api(request)));
  const { code, stdout, stderr } = await runScript({ env: environment(stub.origin) });
  assert.equal(stderr, '');
  assert.equal(stdout, printed(body));
  assert.equal(code, 1);
  assert.deepEqual(calls(stub), [`POST ${API}/login`, `GET ${API}/v1/decisions`]);
});

// A server that stops before it answers, in a copy of mcp/ whose src/server.ts is replaced by a few lines: what the script says is the
// server's own last stderr line (the error's line after a crash), the client's message when that line is empty, and never a line that
// holds the password.
const STOPS = [
  ['says why', "console.error('an older line');\nconsole.error('The server says why.');\nprocess.exit(1);\n", 'The server says why.\n'],
  ['crashes', "throw new Error('The server broke.');\n", 'Error: The server broke.\n'],
  ['says nothing', 'process.exit(1);\n', 'the server exited\n'],
  ['says a line with the password', "console.error(`it failed for ${process.env.OCUDOCKET_MCP_PASSWORD}`);\nprocess.exit(1);\n", 'the server exited\n'],
];
for (const [what, body, expected] of STOPS) {
  test(`a server that stops and ${what}: stdout stays empty, exit 1, the password is never printed`, async (t) => {
    const stub = await stubFor(t);
    const mcp = copyOfMcp(t, { packages: true });
    fs.writeFileSync(path.join(mcp, 'src', 'server.ts'), body);
    const { code, stdout, stderr } = await runScript({ cwd: mcp, env: environment(stub.origin, { OCD_ROOT: ROOT }) });
    assert.equal(code, 1);
    assert.equal(stdout, '');
    assert.equal(stderr, expected);
    assert.ok(!stderr.includes(PASSWORD), 'the password is printed');
    assert.equal(stub.requests.length, 0);
  });
}
