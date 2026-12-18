// The stack comparison's own script (test/stack/reads.mjs, run by ci/tier3/mcp-reads.test.sh against a real install) is judged here
// against a stub of the API, so the static job knows that it passes when the tools answer what the screen's calls answer and fails,
// naming the check, when they do not. The script also runs the canned request (node canned-request.mjs) against the same stub: it signs
// in a second time, so the stub can give that server a token of its own; and the README's two blocks (docs/readme/45-mcp.md), run from a
// fixture root (the real part with the npm ci line replaced by a command that exits 0, and mcp/ linked to the repository's), which sign
// in a third time. No stack is started.
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { MCP_DIR, ROOT, ensureGenerated, serverEnv, startStub, tokenPair } from './support.mjs';

const API = '/ocudocket/api';
const USER = 'sam-stub';
const PASSWORD = 'reads-script-password-4711';
const PART = fs.readFileSync(path.join(ROOT, 'docs', 'readme', '45-mcp.md'), 'utf8');
const NPM_CI = '\nnpm ci\n```';
assert.ok(PART.includes(NPM_CI), 'the packages block no longer ends with npm ci');

/** The real part with the npm ci line replaced by a command that exits 0 (no install in the static job). */
const partWithoutInstall = (markdown = PART) => markdown.replace(NPM_CI, '\ntrue\n```');

/** A folder under TMPDIR holding docs/readme/45-mcp.md (the given text) and mcp/, a link to the repository's; resolves its path. */
function readmeRoot(t, markdown) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'ocd-reads-readme-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  fs.mkdirSync(path.join(root, 'docs', 'readme'), { recursive: true });
  fs.writeFileSync(path.join(root, 'docs', 'readme', '45-mcp.md'), markdown);
  fs.symlinkSync(MCP_DIR, path.join(root, 'mcp'));
  return root;
}
const ENVELOPE = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'supplied', stateVersion: '3' };

const GROUPS = [
  { deadline: '2026-12-12', decisions: [{ uid: 'a__1', state: 'open' }] },
  { deadline: '2026-12-13', decisions: [{ uid: 'b__2', state: 'open' }] },
];

/** The API's answers for the paths the script reads; `groups` is the decision list. */
function answers(request, groups) {
  const { path: at, query } = request;
  if (at === `${API}/v1/decisions`) return { status: 200, json: { ...ENVELOPE, data: { open: groups.length, groups } } };
  const one = at.match(/^\/ocudocket\/api\/v1\/decisions\/(.+)$/);
  if (one) return { status: 200, json: { ...ENVELOPE, data: { uid: decodeURIComponent(one[1]), state: 'open', options: [{ id: 'keep' }] } } };
  if (at === `${API}/v1/lots/next-expiring`) {
    if (query.part !== 'PART001') return { status: 404, json: { code: 'unknown-part', message: `There is no part ${query.part}.` } };
    if (query.asOf !== undefined) return { status: 400, json: { code: 'invalid-date', message: `The date ${query.asOf} is not a date.` } };
    return { status: 200, json: { ...ENVELOPE, data: { part: 'PART001', lot: { lot: 'L1' }, left: [] } } };
  }
  if (at === `${API}/v1/kpis`) {
    return { status: 200, json: { ...ENVELOPE, data: [{ id: 'OcuOther' }, { id: 'OcuOnTime', rows: [{ name: 'Supplier A', value: { value: '88', text: '88%' } }] }] } };
  }
  if (at === `${API}/v1/humidity`) return { status: 200, json: { ...ENVELOPE, data: { readings: [], warnings: [{ uid: 'storm-warning__w1', kind: 'storm-warning' }] } } };
  return undefined;
}

/**
 * Runs the script against a stub. `shape(request, answer, fromTool)` may change what the stub answers: `fromTool` is true for the
 * server's own calls (Bearer token), false for the script's direct calls (HTTP Basic). `login(n)` answers the n-th sign-in: the first
 * is the script's own server, the second is the canned request's, the third is the README blocks'. `part` is the README part the fixture
 * root holds (null: no OCD_README_ROOT); `password` is the account's.
 * Resolves { code, lines, output }.
 */
async function runScript(t, { groups = GROUPS, shape = (request, answer) => answer, login = () => tokenPair('t1'), part = partWithoutInstall(), password = PASSWORD } = {}) {
  ensureGenerated();
  const basic = `Basic ${Buffer.from(`${USER}:${password}`).toString('base64')}`;
  let served = 0;
  let logins = 0;
  const stub = await startStub((request) => {
    if (request.path === `${API}/login`) {
      logins += 1;
      return login(logins);
    }
    const authorization = request.headers['authorization'] ?? '';
    if (authorization !== basic && authorization !== 'Bearer t1' && authorization !== 'Bearer t2') return { status: 401, json: {} };
    served += 1;
    return shape({ ...request, served }, answers(request, groups), authorization !== basic);
  });
  t.after(() => stub.close());
  const env = {
    ...serverEnv(stub.origin, USER, password),
    ...(process.env.TMPDIR ? { TMPDIR: process.env.TMPDIR } : {}),
    ...(part === null ? {} : { OCD_README_ROOT: readmeRoot(t, part) }),
  };
  const child = spawn(process.execPath, ['test/stack/reads.mjs'], { cwd: MCP_DIR, env, stdio: ['ignore', 'pipe', 'pipe'] });
  let output = '';
  child.stdout.setEncoding('utf8');
  child.stderr.setEncoding('utf8');
  child.stdout.on('data', (chunk) => (output += chunk));
  child.stderr.on('data', (chunk) => (output += chunk));
  const code = await new Promise((resolve) => child.on('close', resolve));
  return { code, output, lines: output.split('\n').filter((line) => line !== '') };
}

const failures = (lines) => lines.filter((line) => line.startsWith('FAIL '));

test('the tools answer what the direct calls answer: every check passes and the script exits 0', async (t) => {
  const { code, lines, output } = await runScript(t);
  assert.deepEqual(failures(lines), [], output);
  assert.equal(code, 0, output);
  assert.ok(lines.includes('mcp_reads_fails=0'));
  for (const name of ['tools: the six tools are listed', 'list_decisions: the same as GET /v1/decisions, in the same order', 'get_decision: a__1 is the same as GET /v1/decisions/{uid}', 'get_decision: b__2 is the same as GET /v1/decisions/{uid}']) {
    assert.ok(lines.includes(`PASS ${name}`), `no PASS line for ${name}`);
  }
  assert.ok(lines.includes('PASS canned request: node canned-request.mjs prints the tools and GET /v1/decisions'), 'no PASS line for the canned request');
  assert.ok(lines.includes('PASS README blocks: mcp-packages then mcp-canned print the tools and GET /v1/decisions'), 'no PASS line for the README blocks');
  assert.equal(lines.filter((line) => line.startsWith('PASS ')).length, 11, output);
  assert.ok(!output.includes(PASSWORD), 'the password is printed');
});

// What the real install would show if a tool added something of its own: each variant changes only what the server's calls are answered
// (HTTP Basic is the script's own path), and the script must fail on that check by name and exit 1.
const DEPARTURES = [
  [
    'the decision groups come back in another order',
    'FAIL list_decisions:',
    (request, answer, fromTool) => (fromTool && request.path === `${API}/v1/decisions` ? { ...answer, json: { ...answer.json, data: { ...answer.json.data, groups: [...GROUPS].reverse() } } } : answer),
  ],
  [
    'a field is added to the humidity answer',
    'FAIL get_storm_warning:',
    (request, answer, fromTool) => (fromTool && request.path === `${API}/v1/humidity` ? { ...answer, json: { ...answer.json, data: { ...answer.json.data, extra: 1 } } } : answer),
  ],
  [
    'the on-time KPI loses its rows',
    'FAIL get_on_time_share:',
    (request, answer, fromTool) => (fromTool && request.path === `${API}/v1/kpis` ? { ...answer, json: { ...answer.json, data: [{ id: 'OcuOnTime', rows: [] }] } } : answer),
  ],
  [
    'the unknown-part message is another sentence',
    "FAIL get_next_expiring_lot: an unknown part",
    (request, answer, fromTool) => (fromTool && request.query.part === 'ZZ-NO-SUCH-PART' ? { status: 404, json: { code: 'unknown-part', message: 'Another sentence.' } } : answer),
  ],
];
for (const [what, expected, shape] of DEPARTURES) {
  test(`${what}: the script fails on it by name and exits 1`, async (t) => {
    const { code, lines, output } = await runScript(t, { shape });
    assert.equal(code, 1, output);
    assert.ok(failures(lines).some((line) => line.startsWith(expected)), `no ${expected} line in:\n${output}`);
    assert.ok(lines.some((line) => /^mcp_reads_fails=[1-9]/.test(line)), output);
  });
}

test('the canned request\'s server is answered another order of decision groups: FAIL canned request and exit 1', async (t) => {
  const { code, lines, output } = await runScript(t, {
    login: (n) => tokenPair(n === 2 ? 't2' : 't1'),
    shape: (request, answer) =>
      request.headers['authorization'] === 'Bearer t2' && request.path === `${API}/v1/decisions` ? { ...answer, json: { ...answer.json, data: { ...answer.json.data, groups: [...GROUPS].reverse() } } } : answer,
  });
  assert.equal(code, 1, output);
  assert.deepEqual(failures(lines).map((line) => line.split(':')[0]), ['FAIL canned request'], output);
  assert.ok(lines.some((line) => /^mcp_reads_fails=1$/.test(line)), output);
});

test('the canned request\'s sign-in is refused: FAIL canned request names the server\'s line, no password', async (t) => {
  const { code, lines, output } = await runScript(t, { login: (n) => (n === 2 ? { status: 401, json: {} } : tokenPair('t1')) });
  assert.equal(code, 1, output);
  const failed = failures(lines);
  assert.equal(failed.length, 1, output);
  assert.ok(failed[0].startsWith('FAIL canned request:') && failed[0].includes('The sign-in to OcuDocket was refused (HTTP 401).'), output);
  assert.ok(!output.includes(PASSWORD), 'the password is printed');
});

test('an install with no decision fails the list check and the canned request: the comparison would prove nothing', async (t) => {
  const { code, lines, output } = await runScript(t, { groups: [] });
  assert.equal(code, 1, output);
  for (const name of ['FAIL list_decisions:', 'FAIL canned request:', 'FAIL README blocks:']) {
    assert.ok(failures(lines).some((line) => line.startsWith(name) && line.includes('prove nothing')), `no ${name} line in:\n${output}`);
  }
});

// The README check: the blocks are the ones of the part, run in one shell from the fixture root.
const namesOf = (lines) => failures(lines).map((line) => line.split(':')[0]);

test('a README part with no mcp-canned marker: FAIL README blocks, nothing else, exit 1', async (t) => {
  const { code, lines, output } = await runScript(t, { part: partWithoutInstall().replace('<!-- ci-run: mcp-canned -->', '<!-- ci-run: mcp-cannd -->') });
  assert.equal(code, 1, output);
  assert.deepEqual(namesOf(lines), ['FAIL README blocks'], output);
  assert.ok(failures(lines)[0].includes('mcp-canned'), output);
});

test('a packages block that exits 1: FAIL README blocks names the exit code and stderr\'s last line, no password, exit 1', async (t) => {
  const { code, lines, output } = await runScript(t, { part: partWithoutInstall().replace('\ntrue\n```', '\necho npm-error-line >&2\nfalse\n```') });
  assert.equal(code, 1, output);
  assert.deepEqual(namesOf(lines), ['FAIL README blocks'], output);
  assert.ok(failures(lines)[0].includes('exited 1: npm-error-line'), output);
  assert.ok(!output.includes(PASSWORD), 'the password is printed');
});

test('a packages block that prints the password: FAIL README blocks, no password in the output, exit 1', async (t) => {
  const { code, lines, output } = await runScript(t, { part: partWithoutInstall().replace('\ntrue\n```', `\necho ${PASSWORD}\n\`\`\``) });
  assert.equal(code, 1, output);
  assert.deepEqual(namesOf(lines), ['FAIL README blocks'], output);
  assert.ok(!output.includes(PASSWORD), 'the password is printed');
});

test('a packages block that writes the password to stderr and exits 0: FAIL README blocks, exit 1', async (t) => {
  const { code, lines, output } = await runScript(t, { part: partWithoutInstall().replace('\ntrue\n```', `\necho ${PASSWORD} >&2\n\`\`\``) });
  assert.equal(code, 1, output);
  assert.deepEqual(namesOf(lines), ['FAIL README blocks'], output);
  assert.ok(!output.includes(PASSWORD), 'the password is printed');
});

test('npm\'s own lines before tools/list are not judged: a packages block that prints some still passes the README check', async (t) => {
  const { code, lines, output } = await runScript(t, { part: partWithoutInstall().replace('\ntrue\n```', '\necho added 1 package in 1s\necho 1 package is looking for funding\n```') });
  assert.deepEqual(failures(lines), [], output);
  assert.equal(code, 0, output);
  assert.ok(lines.some((line) => line.startsWith('PASS README blocks:')), output);
});

test('a state version that moves once during the README check is read again: the README check passes on its second reads', async (t) => {
  // Reads of the API in order: the canned check's before (1), the canned request's own call (2), its after (3), then the README check's
  // before (4), its own call (5) and its after (6). Moving the version on the 4th makes the first attempt unsteady.
  let moved = 0;
  const { code, lines, output } = await runScript(t, {
    shape: (request, answer) => {
      if (request.served !== 4 || answer.json?.stateVersion === undefined) return answer;
      moved += 1;
      return { ...answer, json: { ...answer.json, stateVersion: 'moved' } };
    },
  });
  assert.equal(moved, 1, 'the stub did not move the version on the README check\'s first read');
  assert.deepEqual(failures(lines), [], output);
  assert.equal(code, 0, output);
  assert.ok(lines.some((line) => line.startsWith('PASS README blocks:')), output);
});

test('the README blocks\' server is answered another order of decision groups: FAIL README blocks only, exit 1', async (t) => {
  const { code, lines, output } = await runScript(t, {
    login: (n) => tokenPair(n === 3 ? 't2' : 't1'),
    shape: (request, answer) =>
      request.headers['authorization'] === 'Bearer t2' && request.path === `${API}/v1/decisions` ? { ...answer, json: { ...answer.json, data: { ...answer.json.data, groups: [...GROUPS].reverse() } } } : answer,
  });
  assert.equal(code, 1, output);
  assert.deepEqual(namesOf(lines), ['FAIL README blocks'], output);
});

test('an answer that holds /ocudocket/ and the password ocudocket: the canned request and the README blocks pass', async (t) => {
  const groups = [{ deadline: '2026-12-12', decisions: [{ uid: 'a__1', state: 'open', link: '/ocudocket/decisions/a__1' }] }];
  const { code, lines, output } = await runScript(t, { groups, password: 'ocudocket' });
  assert.deepEqual(failures(lines), [], output);
  assert.equal(code, 0, output);
  assert.ok(lines.some((line) => line.startsWith('PASS canned request:')), output);
  assert.ok(lines.some((line) => line.startsWith('PASS README blocks:')), output);
});

test('a folder whose name holds the password is not a leak: blocks that print their folder still pass the README check', async (t) => {
  // The fixture root is named ocd-reads-readme-<random>, as a stack's folder (ocd-<lane>-<name>) can hold the install's default password.
  const part = partWithoutInstall().replace('\ntrue\n```', '\npwd\npwd >&2\n```');
  const { code, lines, output } = await runScript(t, { part, password: 'ocd-reads-readme' });
  assert.deepEqual(failures(lines), [], output);
  assert.equal(code, 0, output);
  assert.ok(lines.some((line) => line.startsWith('PASS README blocks:')), output);
});

test('an answer line that is not JSON and is the password: FAIL README blocks says so, with no password in the output', async (t) => {
  // The packages block prints the canned format itself and ends the shell with exit 0, so the canned block never runs. The password
  // is short, so a parser's message would quote all of it.
  const password = 'pw-4711';
  const names = ['list_decisions', 'get_decision', 'get_next_expiring_lot', 'get_on_time_share', 'get_storm_warning', 'approve_decision'];
  const printed = ['tools/list', ...names, 'tools/call list_decisions', password].map((line) => `echo '${line}'`).join('\n');
  const { code, lines, output } = await runScript(t, { part: partWithoutInstall().replace('\ntrue\n```', `\n${printed}\nexit 0\n\`\`\``), password });
  assert.equal(code, 1, output);
  assert.deepEqual(namesOf(lines), ['FAIL README blocks'], output);
  assert.ok(failures(lines)[0].includes('the answer line is not JSON'), output);
  assert.ok(!output.includes(password), 'the password is printed');
});

test('no OCD_README_ROOT: the script says so and exits 2 before any check', async (t) => {
  const { code, lines, output } = await runScript(t, { part: null });
  assert.equal(code, 2, output);
  assert.deepEqual(lines, ['OCD_README_ROOT must be set.']);
});

test('an install with no warning fails the storm-warning check: the comparison would prove nothing', async (t) => {
  const { code, lines, output } = await runScript(t, {
    shape: (request, answer) => (request.path === `${API}/v1/humidity` ? { ...answer, json: { ...answer.json, data: { ...answer.json.data, warnings: [] } } } : answer),
  });
  assert.equal(code, 1, output);
  assert.ok(failures(lines).some((line) => line.startsWith('FAIL get_storm_warning:') && line.includes('prove nothing')), output);
});

test('a server that stops at start: the FAIL line carries the server\'s own line, and no password', async (t) => {
  const { code, lines, output } = await runScript(t, { login: () => ({ status: 401, json: {} }) });
  assert.equal(code, 1, output);
  assert.ok(failures(lines).some((line) => line.startsWith('FAIL reads: the run stopped:') && line.endsWith('the server said: The sign-in to OcuDocket was refused (HTTP 401).')), output);
  assert.ok(!output.includes(PASSWORD), 'the password is printed');
});

test('a state version that moves on every read fails the comparison instead of passing it', async (t) => {
  const { code, lines, output } = await runScript(t, {
    shape: (request, answer) => (answer.json?.stateVersion === undefined ? answer : { ...answer, json: { ...answer.json, stateVersion: String(request.served) } }),
  });
  assert.equal(code, 1, output);
  const moved = failures(lines).filter((line) => line.includes('state version moved')).map((line) => line.split(':')[0]);
  assert.ok(moved.includes('FAIL canned request') && moved.includes('FAIL README blocks') && moved.includes('FAIL list_decisions'), output);
});

test('a state version that moves once is read again: the canned request\'s check passes on its second reads', async (t) => {
  // The canned request's check makes the run's first read of the API (the tool-list check calls no API).
  const { code, lines, output } = await runScript(t, {
    shape: (request, answer) => (request.served === 1 && answer.json?.stateVersion !== undefined ? { ...answer, json: { ...answer.json, stateVersion: 'moved' } } : answer),
  });
  assert.deepEqual(failures(lines), [], output);
  assert.equal(code, 0, output);
  assert.ok(lines.includes('PASS canned request: node canned-request.mjs prints the tools and GET /v1/decisions'), output);
});
