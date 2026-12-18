// Against a running stack (ci/tier3/mcp-reads.test.sh starts one): the six tools are listed, and the five read tools, through the
// server over stdio, answer what the screen's own call answers for the same thing, with the same as-of date. The screen's call is
// made here with a plain fetch and HTTP Basic, an independent path (the server itself signs in with tokens only). The canned request
// (node canned-request.mjs) is run as a person runs it, again when the state version moved, and the list it prints is compared the
// same way. Then the README's own commands (docs/readme/45-mcp.md: the blocks mcp-packages and mcp-canned, with the install's address
// and account in place of the README's, run in one shell from OCD_README_ROOT; test/stack/readme-blocks.mjs) are run, and what they
// print is compared with GET /v1/decisions the same way (DW-579). The password may be in no stderr and in no stdout line but the
// answer. Not a *.test.mjs: it needs a stack, so the static job does not run it.
//   OCUDOCKET_MCP_URL=<address of the install> OCUDOCKET_MCP_USER=<name> OCUDOCKET_MCP_PASSWORD=<password>
//   OCD_README_ROOT=<the folder that holds docs/readme/45-mcp.md and mcp/, with no node_modules in mcp/> node test/stack/reads.mjs
// Prints one PASS or FAIL line per check, then mcp_reads_fails=<n>; exits 1 when n > 0.
import assert from 'node:assert/strict';

import { MCP_DIR, runNode, serverEnv, startServer, textOf } from '../support.mjs';
import { runReadmeBlocks } from './readme-blocks.mjs';

const { OCUDOCKET_MCP_URL: address, OCUDOCKET_MCP_USER: user, OCUDOCKET_MCP_PASSWORD: password, OCD_README_ROOT: readmeRoot } = process.env;
if (!address || !user || !password) {
  console.error('OCUDOCKET_MCP_URL, OCUDOCKET_MCP_USER and OCUDOCKET_MCP_PASSWORD must be set.');
  process.exit(2);
}
if (!readmeRoot) {
  console.error('OCD_README_ROOT must be set.');
  process.exit(2);
}
const origin = new URL(address).origin;
const base = `${origin}/ocudocket/api`;
const basic = `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}`;

let fails = 0;
const pass = (name) => console.log(`PASS ${name}`);
const fail = (name, why) => {
  fails += 1;
  console.log(`FAIL ${name}: ${why}`);
};

/** The screen's call: a GET with HTTP Basic, answered within the server's own limit of 120 s. */
async function direct(pathAndQuery) {
  const response = await fetch(`${base}${pathAndQuery}`, { headers: { Authorization: basic, 'X-OcuDocket-Channel': 'screen' }, signal: AbortSignal.timeout(120_000) });
  const text = await response.text();
  let json = null;
  try {
    json = JSON.parse(text);
  } catch {
    json = null;
  }
  return { status: response.status, text, json };
}

const server = startServer(serverEnv(origin, user, password));

/**
 * Reads `pathAndQuery` from the API, runs `act()`, reads the API again, and does it all once more when the state version moved in
 * between. Resolves { api, result, steady } of the last attempt (`api` is its second read).
 */
async function steadily(pathAndQuery, act) {
  let last = null;
  for (let attempt = 1; attempt <= 2; attempt += 1) {
    const before = await direct(pathAndQuery);
    const result = await act();
    const after = await direct(pathAndQuery);
    last = { api: after, result, steady: before.json?.stateVersion === after.json?.stateVersion };
    if (last.steady) break;
  }
  return last;
}

/** Calls the tool between two reads of the API (steadily); resolves { api, tool, steady } of the last attempt. */
async function both(name, args, pathAndQuery) {
  const { api, result, steady } = await steadily(pathAndQuery, () => server.callTool(name, args));
  return { api, tool: result, steady };
}

/** A check: runs the body and prints one line. */
async function check(name, body) {
  try {
    await body();
    pass(name);
  } catch (error) {
    fail(name, error instanceof Error ? error.message.split('\n').slice(0, 3).join(' ') : String(error));
  }
}

/** Runs `node canned-request.mjs` in the mcp folder with PATH and the three variables only; resolves { code, stdout, stderr }. */
const cannedRequest = () => runNode('canned-request.mjs', { cwd: MCP_DIR, env: serverEnv(origin, user, password) });

/** The tool's answer must equal the API's: asOf, dataset and data (and so the order of every list), with `pick` applied to the API's data. */
function sameAnswer(pair, pick = (data) => data) {
  assert.equal(pair.api.status, 200, `the API answered ${pair.api.status}`);
  assert.equal(pair.tool.isError, undefined, `the tool answered an error: ${textOf(pair.tool)}`);
  assert.ok(pair.steady, 'the state version moved between the two reads of the API, twice');
  const answer = JSON.parse(textOf(pair.tool));
  assert.equal(answer.asOf, pair.api.json.asOf, 'asOf');
  assert.equal(answer.dataset, pair.api.json.dataset, 'dataset');
  assert.deepEqual(answer.data, pick(pair.api.json.data), 'data');
  return answer;
}

const lastLine = (text) => text.trim().split('\n').pop();

/** `text` with the README folder's path written as OCD_README_ROOT: the path is not the password, though a folder's name may hold the install's default one. */
const withoutRoot = (text) => text.replaceAll(readmeRoot, 'OCD_README_ROOT');

/** The password is in no stderr and in no stdout line but the answer line (the one after `tools/call list_decisions`), which its equality with the API's answer covers. */
function assertNoLeak(run) {
  assert.ok(!run.stderr.includes(password), 'the password is in stderr');
  const lines = run.stdout.split('\n');
  const marker = lines.indexOf('tools/call list_decisions');
  const answerAt = marker < 0 ? -1 : marker + 1;
  assert.ok(!lines.some((line, at) => at !== answerAt && line.includes(password)), 'the password is in a stdout line that is not the answer');
}

/**
 * The lines of `stdout` from line `from` on are the canned request's format: `tools/list`, the tool names in order, `tools/call
 * list_decisions` and one answer line whose asOf, dataset and data are the API's, with a decision in the list.
 */
function assertPrinted(stdout, { names, api, steady, from }) {
  assert.equal(api.status, 200, `the API answered ${api.status}`);
  assert.ok(steady, 'the state version moved between the two reads of the API, twice');
  assert.ok(from >= 0, 'the output has no tools/list line');
  const lines = stdout.split('\n');
  assert.equal(lines.pop(), '', 'the output does not end with a newline');
  const printed = lines.slice(from);
  assert.equal(printed[0], 'tools/list', 'the output does not start with tools/list');
  const at = printed.indexOf('tools/call list_decisions');
  assert.ok(at > 0, 'the output has no tools/call list_decisions line');
  assert.deepEqual(printed.slice(1, at), names, 'the printed tool names');
  assert.equal(printed.length, at + 2, 'the answer is not exactly one line');
  let answer;
  try {
    answer = JSON.parse(printed[at + 1]);
  } catch {
    // The parser's own message quotes the line, which the leak check does not cover.
    assert.fail('the answer line is not JSON');
  }
  assert.equal(answer.asOf, api.json.asOf, 'asOf');
  assert.equal(answer.dataset, api.json.dataset, 'dataset');
  assert.deepEqual(answer.data, api.json.data, 'data');
  assert.ok(answer.data.groups.some((group) => group.decisions.length > 0), 'the list holds no decision, so the comparison would prove nothing');
}

try {
  await server.initialize();

  await check('tools: the six tools are listed', async () => {
    const names = (await server.listTools()).map((tool) => tool.name).sort();
    assert.deepEqual(names, ['approve_decision', 'get_decision', 'get_next_expiring_lot', 'get_on_time_share', 'get_storm_warning', 'list_decisions']);
  });

  await check('canned request: node canned-request.mjs prints the tools and GET /v1/decisions', async () => {
    const names = (await server.listTools()).map((tool) => tool.name);
    const { result: run, api, steady } = await steadily('/v1/decisions', cannedRequest);
    assertNoLeak(run);
    assert.equal(run.code, 0, `the canned request exited ${run.code}: ${lastLine(run.stderr)}`);
    assert.equal(run.stderr, '', `the canned request wrote to stderr: ${lastLine(run.stderr)}`);
    assertPrinted(run.stdout, { names, api, steady, from: 0 });
  });

  await check('README blocks: mcp-packages then mcp-canned print the tools and GET /v1/decisions', async () => {
    const names = (await server.listTools()).map((tool) => tool.name);
    const { result: run, api, steady } = await steadily('/v1/decisions', () => runReadmeBlocks({ root: readmeRoot, account: { origin, user, password }, env: process.env }));
    const shown = { stdout: withoutRoot(run.stdout), stderr: withoutRoot(run.stderr) };
    assertNoLeak(shown);
    assert.equal(run.code, 0, `the README blocks exited ${run.code}: ${lastLine(shown.stderr)}`);
    // npm's own lines come before tools/list and are not judged.
    assertPrinted(run.stdout, { names, api, steady, from: run.stdout.split('\n').indexOf('tools/list') });
  });

  let uids = [];
  await check('list_decisions: the same as GET /v1/decisions, in the same order', async () => {
    const pair = await both('list_decisions', {}, '/v1/decisions');
    const answer = sameAnswer(pair);
    uids = answer.data.groups.flatMap((group) => group.decisions.map((decision) => decision.uid));
    assert.ok(uids.length >= 1, 'the list holds no decision, so the comparison would prove nothing');
  });

  for (const uid of uids) {
    await check(`get_decision: ${uid} is the same as GET /v1/decisions/{uid}`, async () => {
      const answer = sameAnswer(await both('get_decision', { uid }, `/v1/decisions/${encodeURIComponent(uid)}`));
      assert.equal(answer.data.uid, uid);
      assert.ok(Array.isArray(answer.data.options) && answer.data.options.length >= 1, 'the decision names no option');
    });
  }

  await check('get_next_expiring_lot: PART001 is the same as GET /v1/lots/next-expiring', async () => {
    const answer = sameAnswer(await both('get_next_expiring_lot', { part: 'PART001' }, '/v1/lots/next-expiring?part=PART001'));
    assert.equal(answer.data.part, 'PART001');
    assert.ok(answer.data.lot !== null && typeof answer.data.lot === 'object', 'the answer names no lot');
  });

  await check('get_on_time_share: the OcuOnTime entry of GET /v1/kpis', async () => {
    const pair = await both('get_on_time_share', {}, '/v1/kpis');
    const answer = sameAnswer(pair, (data) => data.filter((kpi) => kpi.id === 'OcuOnTime'));
    assert.equal(answer.data.length, 1, 'the install holds no OcuOnTime KPI');
    assert.ok(Array.isArray(answer.data[0].rows) && answer.data[0].rows.length >= 1, 'OcuOnTime holds no supplier row');
  });

  await check('get_storm_warning: the same as GET /v1/humidity', async () => {
    const answer = sameAnswer(await both('get_storm_warning', {}, '/v1/humidity'));
    assert.ok(Array.isArray(answer.data.warnings) && answer.data.warnings.length >= 1, 'the answer holds no warning, so the comparison of warnings would prove nothing');
  });

  for (const [label, args, query] of [
    ['an unknown part', { part: 'ZZ-NO-SUCH-PART' }, '?part=ZZ-NO-SUCH-PART'],
    ['an invalid date', { part: 'PART001', asOf: '2026-13-45' }, '?part=PART001&asOf=2026-13-45'],
  ]) {
    await check(`get_next_expiring_lot: ${label} is the API's error body as a tool error`, async () => {
      const api = await direct(`/v1/lots/next-expiring${query}`);
      assert.ok(api.status >= 400 && api.status < 500, `the API answered ${api.status}`);
      assert.ok(api.json && typeof api.json.code === 'string' && typeof api.json.message === 'string', 'the API answered no error body');
      const tool = await server.callTool('get_next_expiring_lot', args);
      assert.equal(tool.isError, true);
      assert.deepEqual(JSON.parse(textOf(tool)), api.json);
    });
  }
} catch (error) {
  // The server's own last line says why it stopped; it is printed unless it holds the password.
  const said = server.output().stderr.trim().split('\n').pop() ?? '';
  const why = error instanceof Error ? error.message : String(error);
  fail('reads: the run stopped', said !== '' && !said.includes(password) ? `${why}; the server said: ${said}` : why);
} finally {
  await server.close();
}

// The server's log channel must never hold the password. (Stdout is the protocol: the install's default password is a word the API's
// own answers hold, so only the unique password of sign-in.test.mjs can prove it there.)
if (server.output().stderr.includes(password)) fail('reads: the password is in the server\'s stderr', 'it was written to stderr');
console.log(`mcp_reads_fails=${fails}`);
process.exit(fails > 0 ? 1 : 0);
