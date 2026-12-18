// The sign-in (AD-16, AD-25): one login at start, the channel header on every request, a token on every read, one new sign-in after a
// 401, and the plain failures of the Matrix. The password is never written to stdout or stderr.
import assert from 'node:assert/strict';
import test from 'node:test';

import { runToExit, serverEnv, startServer, startStub, textOf, tokenPair } from './support.mjs';

const API = '/ocudocket/api';
const PASSWORD = 'pw-that-must-never-show-4711';
const ANSWER = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'supplied', stateVersion: '7', data: { groups: [] } };
// The answer of any read: the KPI list holds a list in data, the others an object.
const answerOf = (request) => ({ status: 200, json: request.path.endsWith('/kpis') ? { ...ANSWER, data: [] } : ANSWER });
const isLogin = (request) => request.path === `${API}/login`;

async function until(condition, what) {
  const started = Date.now();
  while (!condition()) {
    if (Date.now() - started > 10_000) assert.fail(`timed out waiting for ${what}`);
    await new Promise((resolve) => setTimeout(resolve, 20));
  }
}

function assertNoPassword(output) {
  assert.ok(!output.stdout.includes(PASSWORD) && !output.stderr.includes(PASSWORD), 'the password is in the output');
}

test('start: one login with the environment\'s user and password, before any MCP message is read', async (t) => {
  const stub = await startStub((request) => (isLogin(request) ? tokenPair('t1') : answerOf(request)));
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin, 'sam-test', PASSWORD), t);
  await until(() => stub.requests.length === 1, 'the login before any MCP message');
  const [login] = stub.requests;
  assert.equal(login.method, 'POST');
  assert.equal(login.path, `${API}/login`);
  assert.deepEqual(JSON.parse(login.body), { user: 'sam-test', password: PASSWORD });
  assert.equal(login.headers['authorization'], undefined, 'the login sends no token');
  await server.initialize();
  assert.equal(stub.requests.length, 1, 'initialize makes no API call');
  await server.close();
  assertNoPassword(server.output());
});

test('every request carries the channel mcp, and a read carries the access token as a Bearer token', async (t) => {
  const stub = await startStub((request) => (isLogin(request) ? tokenPair('token-one') : answerOf(request)));
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin, 'tester', PASSWORD), t);
  await server.initialize();
  for (const name of ['list_decisions', 'get_storm_warning', 'get_on_time_share']) {
    assert.equal((await server.callTool(name)).isError, undefined, name);
  }
  await server.close();
  assert.equal(stub.requests.length, 4);
  for (const request of stub.requests) {
    assert.equal(request.headers['x-ocudocket-channel'], 'mcp', `${request.method} ${request.path}`);
    if (!isLogin(request)) assert.equal(request.headers['authorization'], 'Bearer token-one');
    assert.ok(!request.headers['authorization']?.startsWith('Basic'), 'no HTTP Basic');
  }
  assertNoPassword(server.output());
  assert.equal(server.output().stdout.split('\n').filter((line) => line !== '').every((line) => line.startsWith('{')), true, 'stdout holds protocol lines only');
});

for (const name of ['OCUDOCKET_MCP_URL', 'OCUDOCKET_MCP_USER', 'OCUDOCKET_MCP_PASSWORD']) {
  for (const value of [undefined, '']) {
    test(`missing configuration: ${name} ${value === undefined ? 'unset' : 'empty'}`, async (t) => {
      const stub = await startStub(() => tokenPair('t1'));
      t.after(() => stub.close());
      const env = serverEnv(stub.origin, 'tester', PASSWORD);
      if (value === undefined) delete env[name];
      else env[name] = value;
      const result = await runToExit(env, t);
      assert.equal(result.code, 1);
      assert.equal(result.stderr, `${name} is not set.\n`);
      assert.equal(result.stdout, '');
      assert.equal(stub.requests.length, 0, 'nothing is called');
      assertNoPassword(result);
    });
  }
}

for (const address of ['ftp://127.0.0.1/', 'not an address', 'file:///etc/hosts']) {
  test(`bad URL: ${address}`, async (t) => {
    const result = await runToExit(serverEnv(address, 'tester', PASSWORD), t);
    assert.equal(result.code, 1);
    assert.equal(result.stderr, 'OCUDOCKET_MCP_URL is not an http or https address.\n');
    assert.equal(result.stdout, '');
    assertNoPassword(result);
  });
}

test('the origin of the address is used: a path on it is dropped', async (t) => {
  const stub = await startStub((request) => (isLogin(request) ? tokenPair('t1') : answerOf(request)));
  t.after(() => stub.close());
  const server = startServer(serverEnv(`${stub.origin}/ocudocket/api/v1/`, 'tester', PASSWORD), t);
  await server.initialize();
  await server.callTool('list_decisions');
  await server.close();
  assert.deepEqual(stub.requests.map((request) => request.path), [`${API}/login`, `${API}/v1/decisions`]);
});

test('sign-in refused at start: the line, exit 1, no serving', async (t) => {
  const stub = await startStub(() => ({ status: 401, json: {} }));
  t.after(() => stub.close());
  const result = await runToExit(serverEnv(stub.origin, 'tester', PASSWORD), t);
  assert.equal(result.code, 1);
  assert.equal(result.stderr, 'The sign-in to OcuDocket was refused (HTTP 401).\n');
  assert.equal(result.stdout, '');
  assert.equal(stub.requests.length, 1);
  assertNoPassword(result);
});

test('sign-in answered by a server error or an empty success at start: the plain line with the status, exit 1, no serving', async (t) => {
  for (const [status, text, line] of [
    [500, '<html>Server error</html>', 'OcuDocket answered HTTP 500.'],
    [502, '', 'OcuDocket answered HTTP 502.'],
    [200, '', 'OcuDocket answered HTTP 200.'],
  ]) {
    const stub = await startStub(() => ({ status, text }));
    t.after(() => stub.close());
    const result = await runToExit(serverEnv(stub.origin, 'tester', PASSWORD), t);
    assert.equal(result.code, 1, line);
    assert.equal(result.stderr, `${line}\n`);
    assert.equal(result.stdout, '');
    assert.equal(stub.requests.length, 1, 'no second sign-in');
    assertNoPassword(result);
  }
});

test('API unreachable at start: the line with the origin, exit 1', async (t) => {
  const stub = await startStub(() => tokenPair('t1'));
  const origin = stub.origin;
  await stub.close();
  const result = await runToExit(serverEnv(origin, 'tester', PASSWORD), t);
  assert.equal(result.code, 1);
  assert.equal(result.stderr, `OcuDocket did not answer at ${origin}.\n`);
  assert.equal(result.stdout, '');
  assertNoPassword(result);
});

test('API unreachable in a tool: a tool error with that line', async (t) => {
  const stub = await startStub((request) => (isLogin(request) ? tokenPair('t1') : answerOf(request)));
  const origin = stub.origin;
  const server = startServer(serverEnv(origin, 'tester', PASSWORD), t);
  await server.initialize();
  await stub.close();
  const result = await server.callTool('list_decisions');
  assert.equal(result.isError, true);
  assert.equal(textOf(result), `OcuDocket did not answer at ${origin}.`);
  await server.close();
  assertNoPassword(server.output());
});

test('token expired: a read answers 401 once, one new login, the read repeated once, its answer returned', async (t) => {
  let logins = 0;
  const stub = await startStub((request) => {
    if (isLogin(request)) return tokenPair(`token-${++logins}`);
    return request.headers['authorization'] === 'Bearer token-2' ? answerOf(request) : { status: 401, json: {} };
  });
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin, 'tester', PASSWORD), t);
  await server.initialize();
  const result = await server.callTool('list_decisions');
  assert.equal(result.isError, undefined);
  assert.deepEqual(JSON.parse(textOf(result)), ANSWER);
  assert.deepEqual(
    stub.requests.map((request) => `${request.method} ${request.path} ${request.headers['authorization'] ?? '-'}`),
    [`POST ${API}/login -`, `GET ${API}/v1/decisions Bearer token-1`, `POST ${API}/login -`, `GET ${API}/v1/decisions Bearer token-2`],
  );
  assert.ok(stub.requests.every((request) => request.headers['x-ocudocket-channel'] === 'mcp'));
  await server.close();
  assertNoPassword(server.output());
});

test('calls refused together share one sign-in', async (t) => {
  let logins = 0;
  const stub = await startStub((request) => {
    if (isLogin(request)) return tokenPair(`token-${++logins}`);
    return request.headers['authorization'] === 'Bearer token-2' ? answerOf(request) : { status: 401, json: {} };
  });
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin, 'tester', PASSWORD), t);
  await server.initialize();
  const results = await Promise.all([server.callTool('list_decisions'), server.callTool('get_storm_warning'), server.callTool('get_on_time_share')]);
  for (const result of results) assert.equal(result.isError, undefined);
  assert.equal(stub.requests.filter(isLogin).length, 2, 'the start, and one more for the three refused calls');
  await server.close();
});

test('a call refused after another call has signed in again repeats with the new token and signs in no more', async (t) => {
  let logins = 0;
  const stub = await startStub(async (request, requests) => {
    if (isLogin(request)) return tokenPair(`token-${++logins}`);
    if (request.headers['authorization'] === 'Bearer token-2') return answerOf(request);
    // The storm warning is refused only once the decision list's call has repeated with the new token: the server sends that
    // repeat after its sign-in has ended, so by then it holds the new token and no sign-in is pending.
    const repeated = () => requests.some((seen) => seen.path.endsWith('/v1/decisions') && seen.headers['authorization'] === 'Bearer token-2');
    if (request.path.endsWith('/humidity')) await until(repeated, 'the decision list repeated with the new token');
    return { status: 401, json: {} };
  });
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin, 'tester', PASSWORD), t);
  await server.initialize();
  const results = await Promise.all([server.callTool('list_decisions'), server.callTool('get_storm_warning')]);
  for (const result of results) assert.equal(result.isError, undefined);
  assert.ok(stub.requests.some((request) => request.path.endsWith('/humidity') && request.headers['authorization'] === 'Bearer token-1'), 'the storm warning was first sent with the old token');
  assert.equal(stub.requests.filter(isLogin).length, 2, 'the start, and one more');
  await server.close();
});

test('refused twice: a tool error with the sign-in line and no third request', async (t) => {
  let logins = 0;
  const stub = await startStub((request) => (isLogin(request) ? tokenPair(`token-${++logins}`) : { status: 401, json: {} }));
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin, 'tester', PASSWORD), t);
  await server.initialize();
  const result = await server.callTool('list_decisions');
  assert.equal(result.isError, true);
  assert.equal(textOf(result), 'The sign-in to OcuDocket was refused (HTTP 401).');
  assert.deepEqual(
    stub.requests.map((request) => `${request.method} ${request.path}`),
    [`POST ${API}/login`, `GET ${API}/v1/decisions`, `POST ${API}/login`, `GET ${API}/v1/decisions`],
  );
  await new Promise((resolve) => setTimeout(resolve, 300));
  assert.equal(stub.requests.length, 4, 'no loop');
  await server.close();
  assertNoPassword(server.output());
});

test('a refused sign-in during a repeat is the tool error too', async (t) => {
  let logins = 0;
  const stub = await startStub((request) => {
    if (isLogin(request)) return ++logins === 1 ? tokenPair('t1') : { status: 401, json: {} };
    return { status: 401, json: {} };
  });
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin, 'tester', PASSWORD), t);
  await server.initialize();
  const result = await server.callTool('get_decision', { uid: 'x' });
  assert.equal(result.isError, true);
  assert.equal(textOf(result), 'The sign-in to OcuDocket was refused (HTTP 401).');
  assert.equal(stub.requests.length, 3);
  await server.close();
});
