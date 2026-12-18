// The approve tool: it refuses a request that lacks the option or the amount, or whose amount is not the option's served amount, before
// the press; it presses once with the screen's body; it returns the API's answer unchanged; and it adds the decision list to the
// API's refusal of a decision that is no longer open. Every request the server makes is recorded by the stub.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';

import { ROOT, serverEnv, startServer, startStub, textOf, tokenPair } from './support.mjs';

const API = '/ocudocket/api';
const UID = 'stop-buying__all';
const DECISION_PATH = `${API}/v1/decisions/${UID}`;
const APPROVE_PATH = `${DECISION_PATH}/approve`;
const LIST_PATH = `${API}/v1/decisions`;
const ENVELOPE = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'supplied', stateVersion: '1-4' };

const DECISION = {
  ...ENVELOPE,
  data: {
    uid: UID,
    state: 'open',
    options: [
      { id: 'cancel', name: 'Cancel the lines', amount: { text: '$343,457.50', value: '343457.50' } },
      { id: 'defer', name: 'Defer the lines', amount: { text: '$343,457.50', value: '343457.50' } },
      { id: 'keep', name: 'Keep as is', amount: null },
    ],
  },
};
const APPLIED = { ...ENVELOPE, data: { outcome: 'applied', sentence: 'You canceled 172 purchase order lines.', effect: [], moved: [], remaining: '1 decision left.', logEntry: 'log-0004', stateVersion: '1-5' } };
const FAILED = { ...ENVELOPE, data: { outcome: 'failed', sentence: 'The change did not go through.', effect: [], moved: [], remaining: '2 decisions left.', logEntry: null, stateVersion: '1-5' } };
const LIST = { ...ENVELOPE, stateVersion: '1-5', data: { count: { text: '1', value: '1' }, groups: [], noneLeft: null } };
const NOT_OPEN = { code: 'not-open', message: 'Not applied. Something changed before your press arrived.' };

const NOTHING = 'Nothing was approved.';
const O = 'The option is missing.';
const A = "The amount is missing: repeat the option's amount, or send null for an option that has none.";

// The contract's operations by operationId.
const operations = new Map();
for (const file of fs.readdirSync(path.join(ROOT, 'contract')).filter((name) => name.endsWith('.json'))) {
  const document = JSON.parse(fs.readFileSync(path.join(ROOT, 'contract', file), 'utf8'));
  for (const item of Object.values(document.paths ?? {})) {
    for (const verb of ['get', 'put', 'post', 'delete']) {
      if (item[verb]?.operationId) operations.set(item[verb].operationId, item[verb]);
    }
  }
}

/**
 * A stub: the login, the decision, the press and the list. `post` and `list` are the answers of the press and of the list call (a
 * function of the request, or a value). Resolves the server, the requests after the sign-in, and the stub.
 */
async function withServer(t, { decision = { status: 200, json: DECISION }, post = { status: 200, json: APPLIED }, list = { status: 200, json: LIST }, login = () => tokenPair('t1') } = {}) {
  const stub = await startStub((request) => {
    if (request.path === `${API}/login`) return login(request);
    const at = { [DECISION_PATH]: decision, [APPROVE_PATH]: post, [LIST_PATH]: list }[request.path];
    return typeof at === 'function' ? at(request) : at;
  });
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin), t);
  await server.initialize();
  const calls = () => stub.requests.filter((request) => request.path !== `${API}/login`);
  return { stub, server, calls };
}

const summary = (calls) => calls.map((call) => `${call.method} ${call.path}`);

test('the tool is listed with the contract\'s summary, the uid and amountShown descriptions, and only the uid required', async (t) => {
  const { server } = await withServer(t);
  const tool = (await server.listTools()).find((candidate) => candidate.name === 'approve_decision');
  assert.ok(tool, 'approve_decision is not listed');
  const approve = operations.get('approveDecision');
  assert.equal(tool.description, approve.summary);
  assert.equal(tool.inputSchema.properties.uid.description, approve.parameters[0].description);
  assert.equal(tool.inputSchema.properties.amountShown.description, JSON.parse(fs.readFileSync(path.join(ROOT, 'contract', 'decisions.json'), 'utf8')).components.schemas.ApproveRequest.properties.amountShown.description);
  assert.equal(tool.inputSchema.properties.optionId.description, undefined, 'the contract gives the option id no description');
  assert.deepEqual(Object.keys(tool.inputSchema.properties).sort(), ['amountShown', 'optionId', 'uid']);
  assert.deepEqual(tool.inputSchema.required, ['uid']);
});

for (const uid of ['', '.', '..']) {
  test(`a uid of ${JSON.stringify(uid)} is refused with no request at all`, async (t) => {
    const { server, calls } = await withServer(t);
    const result = await server.callTool('approve_decision', { uid, optionId: 'cancel', amountShown: '343457.50' });
    assert.equal(result.isError, true);
    assert.equal(textOf(result), `The uid of the decision is missing or is not a uid. ${NOTHING}`);
    assert.equal(calls().length, 0);
  });
}

test('the uid is checked first: a bad uid with no option and no amount gets only the uid line', async (t) => {
  const { server, calls } = await withServer(t);
  const result = await server.callTool('approve_decision', { uid: '..' });
  assert.equal(result.isError, true);
  assert.equal(textOf(result), `The uid of the decision is missing or is not a uid. ${NOTHING}`);
  assert.equal(calls().length, 0);
});

for (const [what, args, line] of [
  ['no option', { amountShown: '343457.50' }, `${O} ${NOTHING}`],
  ['an empty option', { optionId: '', amountShown: null }, `${O} ${NOTHING}`],
  ['no amount', { optionId: 'cancel' }, `${A} ${NOTHING}`],
  ['neither', {}, `${O} ${A} ${NOTHING}`],
]) {
  test(`${what}: the line names the missing part and no request is made`, async (t) => {
    const { server, calls } = await withServer(t);
    const result = await server.callTool('approve_decision', { uid: UID, ...args });
    assert.equal(result.isError, true);
    assert.equal(textOf(result), line);
    assert.equal(calls().length, 0);
  });
}

test('an amount of null is not a missing amount: the decision is read', async (t) => {
  const { server, calls } = await withServer(t);
  const result = await server.callTool('approve_decision', { uid: UID, optionId: 'keep', amountShown: null });
  assert.equal(result.isError, undefined);
  assert.deepEqual(summary(calls()), [`GET ${DECISION_PATH}`, `POST ${APPROVE_PATH}`]);
});

for (const [what, args, line] of [
  ['an unknown option', { optionId: 'bogus', amountShown: '343457.50' }, `The option bogus is not an option of this decision. ${NOTHING}`],
  ['a wrong amount', { optionId: 'cancel', amountShown: '1.00' }, `The amount is not the amount of the option cancel. ${NOTHING}`],
  ['null for an option that has an amount', { optionId: 'cancel', amountShown: null }, `The option cancel has an amount: repeat it. ${NOTHING}`],
  ['an amount for an option that has none', { optionId: 'keep', amountShown: '0.00' }, `The option keep has no amount: send null to state that it has none. ${NOTHING}`],
]) {
  test(`${what}: one read, the line, and no press`, async (t) => {
    const { server, calls } = await withServer(t);
    const result = await server.callTool('approve_decision', { uid: UID, ...args });
    assert.equal(result.isError, true);
    assert.equal(textOf(result), line);
    assert.deepEqual(summary(calls()), [`GET ${DECISION_PATH}`]);
  });
}

for (const [what, args, line] of [
  ['an empty amount for an option that has an amount', { optionId: 'cancel', amountShown: '' }, `The amount is not the amount of the option cancel. ${NOTHING}`],
  ['an empty amount for an option that has none', { optionId: 'keep', amountShown: '' }, `The option keep has no amount: send null to state that it has none. ${NOTHING}`],
  ['the amount written without its zero', { optionId: 'cancel', amountShown: '343457.5' }, `The amount is not the amount of the option cancel. ${NOTHING}`],
]) {
  test(`${what}: it is a stated amount, not a missing one: one read, the line, and no press`, async (t) => {
    const { server, calls } = await withServer(t);
    const result = await server.callTool('approve_decision', { uid: UID, ...args });
    assert.equal(result.isError, true);
    assert.equal(textOf(result), line);
    assert.deepEqual(summary(calls()), [`GET ${DECISION_PATH}`]);
  });
}

test('the guard lines never state the served amount', async (t) => {
  const { server } = await withServer(t);
  for (const args of [{ optionId: 'cancel', amountShown: '1.00' }, { optionId: 'cancel', amountShown: null }]) {
    const text = textOf(await server.callTool('approve_decision', { uid: UID, ...args }));
    assert.ok(!text.includes('343457'), text);
    assert.ok(!text.includes('343,457'), text);
  }
});

test('an option with an amount and its served value: one read, one press with the screen\'s body, the answer unchanged', async (t) => {
  const { server, calls } = await withServer(t);
  const result = await server.callTool('approve_decision', { uid: UID, optionId: 'cancel', amountShown: '343457.50' });
  assert.equal(result.isError, undefined);
  assert.equal(textOf(result), JSON.stringify(APPLIED));
  assert.deepEqual(summary(calls()), [`GET ${DECISION_PATH}`, `POST ${APPROVE_PATH}`]);
  const [read, press] = calls();
  assert.equal(press.body, '{"optionId":"cancel","amountShown":"343457.50"}');
  assert.deepEqual(JSON.parse(press.body), { optionId: 'cancel', amountShown: '343457.50' });
  for (const call of [read, press]) {
    assert.equal(call.headers['authorization'], 'Bearer t1');
    assert.equal(call.headers['x-ocudocket-channel'], 'mcp');
  }
  assert.equal(press.headers['content-type'], 'application/json');
});

test('an option with no amount and null: the press carries null', async (t) => {
  const { server, calls } = await withServer(t);
  const result = await server.callTool('approve_decision', { uid: UID, optionId: 'keep', amountShown: null });
  assert.equal(result.isError, undefined);
  assert.equal(textOf(result), JSON.stringify(APPLIED));
  assert.equal(calls()[1].body, '{"optionId":"keep","amountShown":null}');
  assert.equal(calls().length, 2);
});

test('a failed outcome is the API\'s answer unchanged and not a tool error', async (t) => {
  const { server, calls } = await withServer(t, { post: { status: 200, json: FAILED } });
  const result = await server.callTool('approve_decision', { uid: UID, optionId: 'cancel', amountShown: '343457.50' });
  assert.equal(result.isError, undefined);
  assert.equal(textOf(result), JSON.stringify(FAILED));
  assert.equal(calls().length, 2, 'no read after the press');
});

test('a uid is encoded into the paths of both calls', async (t) => {
  const odd = 'kind__a b';
  const encoded = `${API}/v1/decisions/kind__a%20b`;
  const stub = await startStub((request) => {
    if (request.path === `${API}/login`) return tokenPair('t1');
    if (request.path === encoded) return { status: 200, json: DECISION };
    if (request.path === `${encoded}/approve`) return { status: 200, json: APPLIED };
    return undefined;
  });
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin), t);
  await server.initialize();
  const result = await server.callTool('approve_decision', { uid: odd, optionId: 'keep', amountShown: null });
  assert.equal(textOf(result), JSON.stringify(APPLIED));
  assert.deepEqual(stub.requests.slice(1).map((request) => request.path), [encoded, `${encoded}/approve`]);
});

test('a press the API refuses as not open: its body, then the decision list; three requests', async (t) => {
  const { server, calls } = await withServer(t, { post: { status: 409, json: NOT_OPEN } });
  const result = await server.callTool('approve_decision', { uid: UID, optionId: 'keep', amountShown: null });
  assert.equal(result.isError, true);
  assert.equal(result.content.length, 2);
  assert.deepEqual(
    result.content.map((block) => block.type),
    ['text', 'text'],
  );
  assert.equal(result.content[0].text, JSON.stringify(NOT_OPEN));
  assert.equal(result.content[1].text, JSON.stringify(LIST));
  assert.deepEqual(summary(calls()), [`GET ${DECISION_PATH}`, `POST ${APPROVE_PATH}`, `GET ${LIST_PATH}`]);
});

test('a refused press whose list call fails: the second block is that failure\'s text', async (t) => {
  const failing = { status: 500, json: { code: 'internal', message: 'Something went wrong.' } };
  const first = await withServer(t, { post: { status: 409, json: NOT_OPEN }, list: failing });
  const one = await first.server.callTool('approve_decision', { uid: UID, optionId: 'keep', amountShown: null });
  assert.equal(one.isError, true);
  assert.deepEqual(
    one.content.map((block) => block.text),
    [JSON.stringify(NOT_OPEN), JSON.stringify(failing.json)],
  );
  const second = await withServer(t, { post: { status: 409, json: NOT_OPEN }, list: { status: 502, text: '<html>Bad gateway</html>' } });
  const two = await second.server.callTool('approve_decision', { uid: UID, optionId: 'keep', amountShown: null });
  assert.deepEqual(
    two.content.map((block) => block.text),
    [JSON.stringify(NOT_OPEN), 'OcuDocket answered HTTP 502.'],
  );
});

// The catalogs' words (ci/catalogs.py dump), from which the API writes its answers. The not-ready and no-outcome rows below take
// their message from it, so that the pass-through is shown with the words the API serves; the test before them pins those two
// entries of the catalog to the owner's words (DW-795, DW-805). The MCP server holds no copy of either.
const words = JSON.parse(spawnSync('python3', ['-I', path.join(ROOT, 'ci', 'catalogs.py'), 'dump', ROOT], { encoding: 'utf8' }).stdout);
function catalogText(key) {
  assert.equal(typeof words[key], 'string', `${key} is in the catalogs`);
  return words[key];
}

test('the two answers the Planner fixed are the owner\'s words in the catalog', () => {
  assert.equal(catalogText('common.error.not-ready'), 'Not applied. OcuDocket has not finished its install or its restart, so your press changed nothing. Wait, then press again.');
  assert.equal(catalogText('common.error.no-outcome'), 'Not known yet. The action has not finished, and it may still be applied.');
});

for (const [status, body] of [
  [409, { code: 'changes-stopped', message: 'Changes are stopped.' }],
  [409, { code: 'not-ready', message: catalogText('common.error.not-ready') }],
  [503, { code: 'no-outcome', message: catalogText('common.error.no-outcome') }],
  [400, { code: 'invalid-request', message: 'The request is not valid.' }],
  [404, { code: 'not-found', message: 'There is no decision with this uid.' }],
  [500, { code: 'internal', message: 'Something went wrong.' }],
]) {
  test(`a press answered ${status} ${body.code}: the API's body as one tool error block, and no list`, async (t) => {
    const { server, calls } = await withServer(t, { post: { status, json: body } });
    const result = await server.callTool('approve_decision', { uid: UID, optionId: 'cancel', amountShown: '343457.50' });
    assert.equal(result.isError, true);
    assert.equal(textOf(result), JSON.stringify(body));
    assert.deepEqual(summary(calls()), [`GET ${DECISION_PATH}`, `POST ${APPROVE_PATH}`]);
  });
}

test('an unknown uid: the API\'s not-found body from the read, and no press', async (t) => {
  const body = { code: 'not-found', message: 'There is no decision with this uid.' };
  const { server, calls } = await withServer(t, { decision: { status: 404, json: body } });
  const result = await server.callTool('approve_decision', { uid: UID, optionId: 'keep', amountShown: null });
  assert.equal(result.isError, true);
  assert.equal(textOf(result), JSON.stringify(body));
  assert.deepEqual(summary(calls()), [`GET ${DECISION_PATH}`]);
});

test('a read with no {code, message} body is OcuDocket answered HTTP <status>., and no press', async (t) => {
  const { server, calls } = await withServer(t, { decision: { status: 502, text: '<html>Bad gateway</html>' } });
  const result = await server.callTool('approve_decision', { uid: UID, optionId: 'keep', amountShown: null });
  assert.equal(result.isError, true);
  assert.equal(textOf(result), 'OcuDocket answered HTTP 502.');
  assert.equal(calls().length, 1);
});

test('a 401 on the press signs in once and sends the press once more; the read and the press are otherwise one each', async (t) => {
  let logins = 0;
  let pressed = 0;
  const { server, stub } = await withServer(t, {
    login: () => tokenPair(`t${++logins}`),
    post: (request) => {
      pressed += 1;
      return request.headers['authorization'] === 'Bearer t2' ? { status: 200, json: APPLIED } : { status: 401, json: {} };
    },
  });
  const result = await server.callTool('approve_decision', { uid: UID, optionId: 'cancel', amountShown: '343457.50' });
  assert.equal(result.isError, undefined);
  assert.equal(textOf(result), JSON.stringify(APPLIED));
  assert.equal(logins, 2);
  assert.equal(pressed, 2);
  assert.deepEqual(
    stub.requests.map((request) => `${request.method} ${request.path}`),
    [`POST ${API}/login`, `GET ${DECISION_PATH}`, `POST ${APPROVE_PATH}`, `POST ${API}/login`, `POST ${APPROVE_PATH}`],
  );
});

test('a press whose connection drops: the no-answer line, the press sent once, and no list', { timeout: 60_000 }, async (t) => {
  let presses = 0;
  const { server, stub, calls } = await withServer(t, { post: () => (++presses === 1 ? new Promise(() => {}) : { status: 200, json: APPLIED }) });
  const pending = server.callTool('approve_decision', { uid: UID, optionId: 'cancel', amountShown: '343457.50' });
  for (let waited = 0; presses === 0; waited += 10) {
    assert.ok(waited < 10_000, 'the press was not sent');
    await new Promise((done) => setTimeout(done, 10));
  }
  stub.drop();
  const result = await pending;
  assert.equal(result.isError, true);
  assert.equal(textOf(result), `OcuDocket did not answer at ${stub.origin}.`);
  assert.deepEqual(summary(calls()), [`GET ${DECISION_PATH}`, `POST ${APPROVE_PATH}`]);
});

test('a 401 that the second sign-in does not cure is not pressed a third time', async (t) => {
  let pressed = 0;
  const { server } = await withServer(t, {
    post: () => {
      pressed += 1;
      return { status: 401, json: {} };
    },
  });
  const result = await server.callTool('approve_decision', { uid: UID, optionId: 'cancel', amountShown: '343457.50' });
  assert.equal(result.isError, true);
  assert.equal(textOf(result), 'The sign-in to OcuDocket was refused (HTTP 401).');
  assert.equal(pressed, 2);
});

test('a number for the amount is the SDK\'s own validation error, and nothing is sent', async (t) => {
  const { server, calls } = await withServer(t);
  const result = await server.callTool('approve_decision', { uid: UID, optionId: 'cancel', amountShown: 343457.5 });
  assert.equal(result.isError, true);
  assert.match(result.content[0].text, /amountShown: Invalid input: expected string, received number/);
  assert.equal(calls().length, 0);
});
