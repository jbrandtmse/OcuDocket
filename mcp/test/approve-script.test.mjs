// The stack script of the approve tool (test/stack/approve.mjs, run by ci/tier3/mcp-approve.test.sh against a real install) is judged
// here against a stateful stub of the API, so the static job knows that it passes when the tool and the API agree and fails, naming
// the check, when they do not. No stack is started.
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { MCP_DIR, ROOT, ensureGenerated, serverEnv, startStub, tokenPair } from './support.mjs';

const API = '/ocudocket/api';
const USER = 'sam-stub';
const PASSWORD = 'approve-script-password-4711';
// A full name with a replacement pattern of String.replace in it: the expected by-line must hold it as written.
const FULL_NAME = 'Stub $& Sam';
const BASIC = `Basic ${Buffer.from(`${USER}:${PASSWORD}`).toString('base64')}`;
const ENVELOPE = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'supplied' };

const words = JSON.parse(spawnSync('python3', ['-I', path.join(ROOT, 'ci', 'catalogs.py'), 'dump', ROOT], { encoding: 'utf8' }).stdout);
const BY = { mcp: words['log.by.mcp'].replace('{who}', () => FULL_NAME), screen: `By ${FULL_NAME}. Channel: screen.` };

const money = (value) => ({ text: `$${value}`, value });
const OPTIONS = {
  'stop-buying__all': [
    { id: 'cancel', amount: money('343457.50') },
    { id: 'defer', amount: money('343457.50') },
    { id: 'keep', amount: null },
  ],
  'shipping-rule__all': [
    { id: 'keep-21', amount: null },
    { id: 'relax-14', amount: money('1200.00') },
  ],
};

/** A stub with the state of a fresh install: both decisions open, an empty log; presses change it as the API's would. */
function makeApi(uids) {
  const settled = new Set();
  const log = [];
  let version = 0;
  const envelope = () => ({ ...ENVELOPE, stateVersion: `1-${version}` });
  const list = () => ({ ...envelope(), data: { count: money(String(uids.length - settled.size)), noneLeft: null, groups: [{ id: 'today', name: 'Today', decisions: uids.filter((uid) => !settled.has(uid)).map((uid) => ({ uid, state: 'open' })) }] } });
  return {
    settled,
    log,
    list,
    decision: (uid) => ({ ...envelope(), data: { uid, state: settled.has(uid) ? 'settled' : 'open', options: OPTIONS[uid] } }),
    press(uid, body, channel) {
      if (!uids.includes(uid)) return { status: 404, json: { code: 'not-found', message: 'There is no decision with this uid.' } };
      const option = OPTIONS[uid].find((candidate) => candidate.id === body.optionId);
      if (option === undefined) return { status: 400, json: { code: 'invalid-request', message: 'The request is not valid.' } };
      if (settled.has(uid) || (option.amount !== null && option.amount.value !== body.amountShown)) {
        return { status: 409, json: { code: 'not-open', message: 'Not applied. Something changed before your press arrived.' } };
      }
      settled.add(uid);
      version += 1;
      const id = `log-${String(log.length + 1).padStart(4, '0')}`;
      log.unshift({ id, byLine: BY[channel] ?? `By ${FULL_NAME}. Channel: ${channel}.`, decision: uid });
      return { status: 200, json: { ...envelope(), data: { outcome: 'applied', sentence: 'Done.', effect: [], moved: [], remaining: '', logEntry: id, stateVersion: `1-${version}` } } };
    },
  };
}

/**
 * Runs the script against a stub. `shape(request, answer, fromTool)` may change what the stub answers: `fromTool` is true for the
 * server's own calls (Bearer token), false for the script's direct calls (HTTP Basic). Resolves { code, lines, output, answer }.
 */
async function runScript(t, { uids = ['stop-buying__all', 'shipping-rule__all'], shape = (request, answer) => answer, login = () => tokenPair('t1') } = {}) {
  ensureGenerated();
  const api = makeApi(uids);
  const stub = await startStub((request) => {
    if (request.path === `${API}/login`) return login();
    const authorization = request.headers['authorization'] ?? '';
    if (authorization !== BASIC && authorization !== 'Bearer t1') return { status: 401, json: {} };
    const fromTool = authorization !== BASIC;
    const channel = request.headers['x-ocudocket-channel'];
    let answer;
    const decision = request.path.match(/^\/ocudocket\/api\/v1\/decisions\/([^/]+)(\/approve)?$/);
    if (request.path === `${API}/v1/decisions`) answer = { status: 200, json: api.list() };
    else if (request.path === `${API}/v1/log`) answer = { status: 200, json: { ...ENVELOPE, stateVersion: '1', data: api.log } };
    else if (decision && decision[2] === '/approve' && request.method === 'POST') answer = api.press(decodeURIComponent(decision[1]), JSON.parse(request.body), channel);
    else if (decision && uids.includes(decodeURIComponent(decision[1]))) answer = { status: 200, json: api.decision(decodeURIComponent(decision[1])) };
    else answer = { status: 404, json: { code: 'not-found', message: 'There is no decision with this uid.' } };
    return shape(request, answer, fromTool);
  });
  t.after(() => stub.close());
  const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'ocd-approve-script-'));
  t.after(() => fs.rmSync(folder, { recursive: true, force: true }));
  const answerFile = path.join(folder, 'answer.json');
  const env = { ...serverEnv(stub.origin, USER, PASSWORD), OCD_MCP_FULL_NAME: FULL_NAME, OCD_MCP_ANSWER_FILE: answerFile, ...(process.env.TMPDIR ? { TMPDIR: process.env.TMPDIR } : {}) };
  const child = spawn(process.execPath, ['test/stack/approve.mjs'], { cwd: MCP_DIR, env, stdio: ['ignore', 'pipe', 'pipe'] });
  let output = '';
  child.stdout.setEncoding('utf8');
  child.stderr.setEncoding('utf8');
  child.stdout.on('data', (chunk) => (output += chunk));
  child.stderr.on('data', (chunk) => (output += chunk));
  const code = await new Promise((resolve) => child.on('close', resolve));
  return { code, output, lines: output.split('\n').filter((line) => line !== ''), answer: fs.existsSync(answerFile) ? fs.readFileSync(answerFile, 'utf8') : null, api, requests: stub.requests };
}

const failures = (lines) => lines.filter((line) => line.startsWith('FAIL '));

test('the tool and the API agree: every check passes, the answer is kept, and the script exits 0', async (t) => {
  const { code, lines, output, answer, api, requests } = await runScript(t);
  assert.deepEqual(failures(lines), [], output);
  assert.equal(code, 0, output);
  assert.ok(lines.includes('mcp_approve_fails=0'));
  assert.equal(lines.filter((line) => line.startsWith('PASS ')).length, 4, output);
  assert.equal(JSON.parse(answer).data.outcome, 'applied');
  assert.equal(api.settled.size, 2, 'both decisions were approved, one directly and one through the tool');
  assert.equal(api.log.filter((entry) => entry.byLine === BY.mcp).length, 1);
  assert.equal(requests.filter((request) => request.method === 'POST' && request.path.endsWith('/approve') && request.headers['x-ocudocket-channel'] === 'mcp').length, 2, 'the tool pressed twice: the refused press and the applied one');
  assert.ok(!output.includes(PASSWORD), 'the password is printed');
});

// What the real install would show if the tool or the API departed: each variant changes only what the stub answers, and the script
// must fail on that check by name and exit 1.
const DEPARTURES = [
  [
    'the log says the press came by another channel',
    'FAIL (c)',
    (request, answer, fromTool) => (request.path === `${API}/v1/log` ? { ...answer, json: { ...answer.json, data: answer.json.data.map((entry) => ({ ...entry, byLine: entry.byLine.replace('Channel: MCP server.', 'Channel: API.') })) } } : answer),
  ],
  [
    'the refusal comes without the list',
    'FAIL (b)',
    (request, answer, fromTool) => (fromTool && request.path === `${API}/v1/decisions` ? { status: 500, json: { code: 'internal', message: 'Something went wrong.' } } : answer),
  ],
  [
    'a guard case reaches the press',
    'FAIL (a)',
    // The tool is served the option's amount as the script's wrong amount, so its own check lets the press through.
    (request, answer, fromTool) =>
      fromTool && request.method === 'GET' && request.path === `${API}/v1/decisions/stop-buying__all`
        ? { ...answer, json: { ...answer.json, data: { ...answer.json.data, options: answer.json.data.options.map((option) => (option.id === 'cancel' ? { ...option, amount: { text: '$0.01', value: '0.01' } } : option)) } } }
        : answer,
  ],
  [
    'the log changes while the guard cases run',
    'FAIL (a)',
    // The second read of the log (after the guard cases) holds an entry the first did not.
    (() => {
      let reads = 0;
      return (request, answer, fromTool) => (!fromTool && request.path === `${API}/v1/log` && (reads += 1) === 2 ? { ...answer, json: { ...answer.json, data: [{ id: 'log-9999', byLine: BY.screen, decision: 'stop-buying__all' }, ...answer.json.data] } } : answer);
    })(),
  ],
  [
    'the decision is no longer listed after the guard cases',
    'FAIL (a)',
    // The second direct read of the list (after the guard cases) leaves the first decision out.
    (() => {
      let reads = 0;
      return (request, answer, fromTool) =>
        !fromTool && request.path === `${API}/v1/decisions` && (reads += 1) === 2
          ? { ...answer, json: { ...answer.json, data: { ...answer.json.data, groups: answer.json.data.groups.map((group) => ({ ...group, decisions: group.decisions.filter((decision) => decision.uid !== 'stop-buying__all') })) } } }
          : answer;
    })(),
  ],
  [
    'the decision is listed as failed after the guard cases',
    'FAIL (a)',
    // The second direct read of the list (after the guard cases) still lists the first decision, as failed.
    (() => {
      let reads = 0;
      return (request, answer, fromTool) =>
        !fromTool && request.path === `${API}/v1/decisions` && (reads += 1) === 2
          ? { ...answer, json: { ...answer.json, data: { ...answer.json.data, groups: answer.json.data.groups.map((group) => ({ ...group, decisions: group.decisions.map((decision) => (decision.uid === 'stop-buying__all' ? { ...decision, state: 'failed' } : decision)) })) } } }
          : answer;
    })(),
  ],
];
for (const [what, expected, shape] of DEPARTURES) {
  test(`${what}: the script fails on it by name and exits 1`, async (t) => {
    const { code, lines, output } = await runScript(t, { shape });
    assert.equal(code, 1, output);
    assert.ok(failures(lines).some((line) => line.startsWith(expected)), `no ${expected} line in:\n${output}`);
    assert.ok(lines.some((line) => /^mcp_approve_fails=[1-9]/.test(line)), output);
  });
}

test('an install with one decision fails the setup check: the comparison would prove nothing', async (t) => {
  const { code, lines, output, api } = await runScript(t, { uids: ['stop-buying__all'] });
  assert.equal(code, 1, output);
  assert.ok(failures(lines).some((line) => line.startsWith('FAIL setup:') && line.includes('prove nothing')), output);
  assert.equal(api.settled.size, 0, 'nothing was approved');
});

test('a server that stops at start: the FAIL line carries the server\'s own line, and no password', async (t) => {
  const { code, lines, output } = await runScript(t, { login: () => ({ status: 401, json: {} }) });
  assert.equal(code, 1, output);
  assert.ok(failures(lines).some((line) => line.startsWith('FAIL approve: the run stopped:') && line.endsWith('the server said: The sign-in to OcuDocket was refused (HTTP 401).')), output);
  assert.ok(!output.includes(PASSWORD), 'the password is printed');
});
