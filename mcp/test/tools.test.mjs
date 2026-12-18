// The tool list (six tools), and the five read tools: each makes one contract call and returns the API's answer as served; errors are the API's bodies.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';

import { ROOT, serverEnv, startServer, startStub, textOf, tokenPair } from './support.mjs';

const API = '/ocudocket/api';
const ENVELOPE = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'supplied', stateVersion: '12' };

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

const KPIS = [
  { id: 'OcuOtherKpi', name: 'Other', units: 'days', figure: { value: '3', text: '3 days' }, definition: {} },
  { id: 'OcuOnTime', name: 'On-time share', units: '%', figure: { value: '91.5', text: '91.5%' }, rows: [{ name: 'Supplier A', value: { value: '88', text: '88%' } }], definition: { counted: 'a', against: 'b', leftOut: 'c' } },
];
const DECISIONS = { ...ENVELOPE, data: { open: 2, groups: [{ deadline: '2026-12-13', decisions: [{ uid: 'd__4', state: 'open' }, { uid: 'c__3', state: 'open' }] }, { deadline: '2026-12-12', decisions: [{ uid: 'b__2', state: 'open' }, { uid: 'a__1', state: 'open' }] }] } };
const HUMIDITY = { ...ENVELOPE, data: { readings: [{ at: 'x', value: 81 }], warnings: [{ id: 'w1', softGoods: { parts: ['P1'] } }] } };

/** A stub: the login, then the answers by path. */
async function withServer(t, answers) {
  const stub = await startStub((request) => {
    if (request.path === `${API}/login`) return tokenPair('t1');
    const answer = answers[request.path];
    return typeof answer === 'function' ? answer(request) : answer;
  });
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin), t);
  await server.initialize();
  const reads = () => stub.requests.filter((request) => request.path !== `${API}/login`);
  return { stub, server, reads };
}

test('tools/list holds exactly the six tools, with the contract\'s summaries as descriptions', async (t) => {
  const { server } = await withServer(t, {});
  const tools = await server.listTools();
  assert.deepEqual(tools.map((tool) => tool.name).sort(), ['approve_decision', 'get_decision', 'get_next_expiring_lot', 'get_on_time_share', 'get_storm_warning', 'list_decisions']);
  const byName = Object.fromEntries(tools.map((tool) => [tool.name, tool]));
  assert.equal(byName.list_decisions.description, operations.get('listDecisions').summary);
  assert.equal(byName.get_decision.description, operations.get('getDecision').summary);
  assert.equal(byName.get_next_expiring_lot.description, operations.get('getNextExpiringLot').summary);
  assert.equal(byName.get_storm_warning.description, operations.get('getHumidity').summary);
  assert.equal(byName.get_on_time_share.description, `${operations.get('listKpis').summary} Only the KPI OcuOnTime, the on-time share by supplier, is kept.`);
  const lot = operations.get('getNextExpiringLot').parameters;
  for (const parameter of lot) assert.equal(byName.get_next_expiring_lot.inputSchema.properties[parameter.name].description, parameter.description, parameter.name);
  assert.equal(byName.get_decision.inputSchema.properties.uid.description, operations.get('getDecision').parameters[0].description);
  assert.deepEqual(byName.get_next_expiring_lot.inputSchema.required, ['part']);
  assert.deepEqual(byName.get_decision.inputSchema.required, ['uid']);
});

test('list_decisions: one call, the answer as served', async (t) => {
  const { server, reads } = await withServer(t, { [`${API}/v1/decisions`]: { status: 200, json: DECISIONS } });
  const result = await server.callTool('list_decisions', {});
  assert.equal(result.isError, undefined);
  assert.equal(textOf(result), JSON.stringify(DECISIONS), 'unchanged, in the API\'s order');
  assert.equal(reads().length, 1);
  assert.equal(reads()[0].method, 'GET');
  assert.deepEqual(reads()[0].query, {});
});

test('get_decision: the uid is encoded into the path, the answer as served', async (t) => {
  const answer = { ...ENVELOPE, data: { uid: 'kind__a b/c', state: 'open', options: [{ id: 'keep' }] } };
  const encoded = `${API}/v1/decisions/kind__a%20b%2Fc`;
  const { server, reads } = await withServer(t, { [encoded]: { status: 200, json: answer } });
  const result = await server.callTool('get_decision', { uid: 'kind__a b/c' });
  assert.equal(textOf(result), JSON.stringify(answer));
  assert.equal(reads().length, 1);
  assert.equal(reads()[0].path, encoded);
});

test('get_decision: an unknown uid is the API\'s not-found body as a tool error', async (t) => {
  const body = { code: 'not-found', message: 'There is no decision with this uid.' };
  const { server, reads } = await withServer(t, { [`${API}/v1/decisions/nope`]: { status: 404, json: body } });
  const result = await server.callTool('get_decision', { uid: 'nope' });
  assert.equal(result.isError, true);
  assert.equal(textOf(result), JSON.stringify(body));
  assert.equal(reads().length, 1);
});

test('get_next_expiring_lot: the arguments are the query, the answer as served', async (t) => {
  const answer = { ...ENVELOPE, data: { found: { part: 'PART001', lot: 'L1' }, left: [] } };
  const { server, reads } = await withServer(t, { [`${API}/v1/lots/next-expiring`]: { status: 200, json: answer } });
  const full = await server.callTool('get_next_expiring_lot', { part: 'PART001', asOf: '2026-12-12', minimumDays: 30 });
  assert.equal(textOf(full), JSON.stringify(answer));
  assert.deepEqual(reads()[0].query, { part: 'PART001', asOf: '2026-12-12', minimumDays: '30' });
  const only = await server.callTool('get_next_expiring_lot', { part: 'PART001' });
  assert.equal(textOf(only), JSON.stringify(answer));
  assert.deepEqual(reads()[1].query, { part: 'PART001' });
  assert.equal(reads().length, 2);
});

test('get_next_expiring_lot: the API\'s unknown-part and invalid-date bodies are tool errors, and the argument values are the API\'s to check', async (t) => {
  const unknown = { code: 'unknown-part', message: 'There is no part ZZ.' };
  const invalid = { code: 'invalid-date', message: 'The date 2026-13-45 is not a date.' };
  const { server, reads } = await withServer(t, {
    [`${API}/v1/lots/next-expiring`]: (request) => (request.query.part === 'ZZ' ? { status: 404, json: unknown } : { status: 400, json: invalid }),
  });
  const first = await server.callTool('get_next_expiring_lot', { part: 'ZZ' });
  assert.equal(first.isError, true);
  assert.equal(textOf(first), JSON.stringify(unknown));
  const second = await server.callTool('get_next_expiring_lot', { part: 'PART001', asOf: '2026-13-45' });
  assert.equal(second.isError, true);
  assert.equal(textOf(second), JSON.stringify(invalid));
  assert.equal(reads()[1].query.asOf, '2026-13-45', 'the date reaches the API as it was typed');
});

test('get_on_time_share: the list answer with only the OcuOnTime entry in data', async (t) => {
  const answer = { ...ENVELOPE, data: KPIS };
  const { server, reads } = await withServer(t, { [`${API}/v1/kpis`]: { status: 200, json: answer } });
  const result = await server.callTool('get_on_time_share', {});
  assert.equal(textOf(result), JSON.stringify({ ...ENVELOPE, data: [KPIS[1]] }));
  assert.equal(reads().length, 1);
});

test('get_on_time_share: data is an empty array when the install has no OcuOnTime', async (t) => {
  const answer = { ...ENVELOPE, data: [KPIS[0]] };
  const { server } = await withServer(t, { [`${API}/v1/kpis`]: { status: 200, json: answer } });
  const result = await server.callTool('get_on_time_share', {});
  assert.deepEqual(JSON.parse(textOf(result)), { ...ENVELOPE, data: [] });
});

test('get_storm_warning: the humidity answer as served, a warning\'s soft goods included', async (t) => {
  const { server, reads } = await withServer(t, { [`${API}/v1/humidity`]: { status: 200, json: HUMIDITY } });
  const result = await server.callTool('get_storm_warning', {});
  assert.equal(textOf(result), JSON.stringify(HUMIDITY));
  assert.deepEqual(JSON.parse(textOf(result)).data.warnings[0].softGoods, { parts: ['P1'] });
  assert.equal(reads().length, 1);
});

test('an error with no {code, message} body is OcuDocket answered HTTP <status>.', async (t) => {
  const { server } = await withServer(t, {
    [`${API}/v1/decisions`]: { status: 502, text: '<html>Bad gateway</html>' },
    [`${API}/v1/humidity`]: { status: 500, json: { oops: true } },
  });
  const first = await server.callTool('list_decisions', {});
  assert.equal(first.isError, true);
  assert.equal(textOf(first), 'OcuDocket answered HTTP 502.');
  const second = await server.callTool('get_storm_warning', {});
  assert.equal(second.isError, true);
  assert.equal(textOf(second), 'OcuDocket answered HTTP 500.');
});

test('a success that is not JSON, or has no body, is OcuDocket answered HTTP <status>.', async (t) => {
  const { server } = await withServer(t, {
    [`${API}/v1/decisions`]: { status: 200, text: '<html>A sign-in page</html>' },
    [`${API}/v1/humidity`]: { status: 200, text: '' },
    [`${API}/v1/kpis`]: { status: 204, text: '' },
  });
  const first = await server.callTool('list_decisions', {});
  assert.equal(first.isError, true);
  assert.equal(textOf(first), 'OcuDocket answered HTTP 200.');
  const second = await server.callTool('get_storm_warning', {});
  assert.equal(second.isError, true);
  assert.equal(textOf(second), 'OcuDocket answered HTTP 200.');
  const third = await server.callTool('get_on_time_share', {});
  assert.equal(third.isError, true);
  assert.equal(textOf(third), 'OcuDocket answered HTTP 204.', 'the status as served, and the on-time filter never reads an empty answer');
});

test('a tool call with no arguments object works for the tools that take none', async (t) => {
  const { server } = await withServer(t, { [`${API}/v1/decisions`]: { status: 200, json: DECISIONS } });
  const result = await server.callTool('list_decisions', undefined);
  assert.equal(textOf(result), JSON.stringify(DECISIONS));
});

test('a minimum of 0 days reaches the API as 0 (a zero is an argument, not a missing one)', async (t) => {
  const answer = { ...ENVELOPE, data: { part: 'PART001', lot: null, left: [] } };
  const { server, reads } = await withServer(t, { [`${API}/v1/lots/next-expiring`]: { status: 200, json: answer } });
  const result = await server.callTool('get_next_expiring_lot', { part: 'PART001', minimumDays: 0 });
  assert.equal(textOf(result), JSON.stringify(answer));
  assert.deepEqual(reads()[0].query, { part: 'PART001', minimumDays: '0' });
});

test('the API\'s own words and figures reach the client byte for byte, characters beyond ASCII included', async (t) => {
  const answer = {
    ...ENVELOPE,
    asOfText: 'Friday, December 11, 2026 \u2013 as of today',
    data: { open: 1, groups: [{ deadline: '2026-12-12', decisions: [{ uid: 'a__1', title: 'Order from M\u00fcller & S\u00f8ren \u2014 \u20ac1,234.50', state: 'open' }] }] },
  };
  const { server } = await withServer(t, { [`${API}/v1/decisions`]: { status: 200, json: answer } });
  const result = await server.callTool('list_decisions', {});
  assert.equal(textOf(result), JSON.stringify(answer));
  assert.ok(textOf(result).includes('M\u00fcller & S\u00f8ren \u2014 \u20ac1,234.50'));
});

test('get_on_time_share: an API error body is the tool error, unchanged (the filter never touches an error)', async (t) => {
  const body = { code: 'unavailable', message: 'The KPIs are not ready.' };
  const { server, reads } = await withServer(t, { [`${API}/v1/kpis`]: { status: 503, json: body } });
  const result = await server.callTool('get_on_time_share', {});
  assert.equal(result.isError, true);
  assert.equal(textOf(result), JSON.stringify(body));
  assert.equal(reads().length, 1);
});
