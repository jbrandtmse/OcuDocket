// Against a running stack (ci/tier3/mcp-approve.test.sh starts one, a fresh install with steps 1 and 2a): the approve tool, through the
// server over stdio. On two listed decisions: (a) the six guard requests are refused with the tool's own lines and change nothing;
// (b) a decision approved elsewhere is answered with the API's refusal and the current list; (c) a request that names an option and
// its amount is applied, the log entry reads "By <the account's full name>. Channel: MCP server.", and the decision reads settled.
// The screen's calls are made here with a plain fetch and HTTP Basic, an independent path (the server itself signs in with tokens
// only). Not a *.test.mjs: it needs a stack, so the static job does not run it.
//   OCUDOCKET_MCP_URL=<address> OCUDOCKET_MCP_USER=<name> OCUDOCKET_MCP_PASSWORD=<password> OCD_MCP_FULL_NAME=<the account's full name>
//   OCD_MCP_ANSWER_FILE=<file for the tool's answer of (c)> node test/stack/approve.mjs
// Prints one PASS or FAIL line per check, then mcp_approve_fails=<n>; exits 1 when n > 0.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

import { ROOT, serverEnv, startServer, textOf } from '../support.mjs';

const {
  OCUDOCKET_MCP_URL: address,
  OCUDOCKET_MCP_USER: user,
  OCUDOCKET_MCP_PASSWORD: password,
  OCD_MCP_FULL_NAME: fullName,
  OCD_MCP_ANSWER_FILE: answerFile,
} = process.env;
if (!address || !user || !password || !fullName || !answerFile) {
  console.error('OCUDOCKET_MCP_URL, OCUDOCKET_MCP_USER, OCUDOCKET_MCP_PASSWORD, OCD_MCP_FULL_NAME and OCD_MCP_ANSWER_FILE must be set.');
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

/** The catalogs' words, from the catalog classes (ci/catalogs.py dump). */
function catalog() {
  const result = spawnSync('python3', ['-I', path.join(ROOT, 'ci', 'catalogs.py'), 'dump', ROOT], { encoding: 'utf8' });
  if (result.status !== 0) throw new Error(`ci/catalogs.py dump failed: ${`${result.stdout}${result.stderr}`.trim().split('\n')[0]}`);
  return JSON.parse(result.stdout);
}

/** The screen's call: HTTP Basic, the screen channel, answered within the server's own limit of 120 s. */
async function direct(method, pathAndQuery, body) {
  const headers = { Authorization: basic, 'X-OcuDocket-Channel': 'screen' };
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const response = await fetch(`${base}${pathAndQuery}`, { method, headers, body: body === undefined ? undefined : JSON.stringify(body), signal: AbortSignal.timeout(120_000) });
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

/** A check: runs the body and prints one line. */
async function check(name, body) {
  try {
    await body();
    pass(name);
  } catch (error) {
    fail(name, error instanceof Error ? error.message.split('\n').slice(0, 3).join(' ') : String(error));
  }
}

const NOTHING = 'Nothing was approved.';
const OPTION_MISSING = 'The option is missing.';
const AMOUNT_MISSING = "The amount is missing: repeat the option's amount, or send null for an option that has none.";

/** The rows of the list (each with its uid and its state, open or failed), in the list's order. */
async function listedRows() {
  const list = await direct('GET', '/v1/decisions');
  assert.equal(list.status, 200, `GET /v1/decisions answered ${list.status}`);
  return list.json.data.groups.flatMap((group) => group.decisions);
}

const listedUids = async () => (await listedRows()).map((row) => row.uid);

async function logIds() {
  const log = await direct('GET', '/v1/log');
  assert.equal(log.status, 200, `GET /v1/log answered ${log.status}`);
  return log.json.data.map((entry) => entry.id);
}

try {
  await server.initialize();
  const words = catalog();

  // The two decisions of a fresh install, each with an option with an amount and an option with none.
  const found = [];
  await check('setup: two listed decisions, each with an option with an amount and one with none', async () => {
    for (const uid of await listedUids()) {
      const read = await direct('GET', `/v1/decisions/${encodeURIComponent(uid)}`);
      assert.equal(read.status, 200, `GET /v1/decisions/${uid} answered ${read.status}`);
      const options = read.json.data.options;
      const withAmount = options.find((option) => option.amount !== null);
      const none = options.find((option) => option.amount === null);
      if (read.json.data.state === 'open' && withAmount && none) found.push({ uid, withAmount, none });
    }
    assert.ok(found.length >= 2, `${found.length} listed decision(s) have both kinds of option; two are needed, so the checks would prove nothing`);
  });
  // Without the two decisions the checks below would prove nothing: the setup line has failed, and they are not run.
  const [first, second] = found;

  if (found.length >= 2) await check('(a) the six guard requests are refused with the tool\'s lines, and the decision and the log are unchanged', async () => {
    const logBefore = await logIds();
    const served = first.withAmount.amount.value;
    const cases = [
      ['no option', { amountShown: served }, `${OPTION_MISSING} ${NOTHING}`],
      ['no amount', { optionId: first.withAmount.id }, `${AMOUNT_MISSING} ${NOTHING}`],
      ['an unknown option', { optionId: 'no-such-option', amountShown: served }, `The option no-such-option is not an option of this decision. ${NOTHING}`],
      ['a wrong amount', { optionId: first.withAmount.id, amountShown: served === '0.01' ? '0.02' : '0.01' }, `The amount is not the amount of the option ${first.withAmount.id}. ${NOTHING}`],
      ['null for an amount', { optionId: first.withAmount.id, amountShown: null }, `The option ${first.withAmount.id} has an amount: repeat it. ${NOTHING}`],
      ['an amount for none', { optionId: first.none.id, amountShown: '0.00' }, `The option ${first.none.id} has no amount: send null to state that it has none. ${NOTHING}`],
    ];
    for (const [what, args, line] of cases) {
      const result = await server.callTool('approve_decision', { uid: first.uid, ...args });
      assert.equal(result.isError, true, `${what}: the tool did not answer an error`);
      assert.equal(textOf(result), line, what);
    }
    assert.equal((await listedRows()).find((row) => row.uid === first.uid)?.state, 'open', 'the decision is no longer open');
    assert.deepEqual(await logIds(), logBefore, 'the log changed');
  });

  if (found.length >= 2) await check('(b) a decision approved elsewhere: the API\'s refusal body, then the decision list', async () => {
    const body = { optionId: second.none.id, amountShown: null };
    const pressed = await direct('POST', `/v1/decisions/${encodeURIComponent(second.uid)}/approve`, body);
    assert.equal(pressed.status, 200, `the direct press answered ${pressed.status}: ${pressed.text}`);
    assert.equal(pressed.json.data.outcome, 'applied', 'the direct press was not applied');
    let result = null;
    let steady = false;
    let api = null;
    for (let attempt = 1; attempt <= 2 && !steady; attempt += 1) {
      const before = await direct('GET', '/v1/decisions');
      result = await server.callTool('approve_decision', { uid: second.uid, ...body });
      api = await direct('GET', '/v1/decisions');
      steady = before.json?.stateVersion === api.json?.stateVersion;
    }
    assert.equal(result.isError, true, 'the tool did not answer an error');
    assert.equal(result.content.length, 2, `the tool answered ${result.content.length} block(s)`);
    const again = await direct('POST', `/v1/decisions/${encodeURIComponent(second.uid)}/approve`, body);
    assert.equal(again.status, 409, `a repeat press answered ${again.status}`);
    assert.equal(again.json?.code, 'not-open');
    assert.equal(result.content[0].text, again.text, 'the first block is not the API\'s refusal body');
    assert.ok(steady, 'the state version moved between the two reads of the list, twice');
    assert.deepEqual(JSON.parse(result.content[1].text).data, api.json.data, 'the second block is not the current list');
  });

  if (found.length >= 2) await check('(c) an option and its amount: applied, the log entry says By <the full name>. Channel: MCP server., and the decision reads settled', async () => {
    const args = { uid: first.uid, optionId: first.withAmount.id, amountShown: first.withAmount.amount.value };
    const result = await server.callTool('approve_decision', args);
    assert.equal(result.isError, undefined, `the tool answered an error: ${result.content.map((block) => block.text).join(' ')}`);
    const answer = JSON.parse(textOf(result));
    fs.writeFileSync(answerFile, textOf(result));
    assert.equal(answer.data.outcome, 'applied', `the outcome is ${answer.data.outcome}`);
    const log = await direct('GET', '/v1/log');
    assert.equal(log.status, 200);
    const entry = log.json.data.find((candidate) => candidate.id === answer.data.logEntry);
    assert.ok(entry, `the log holds no entry ${answer.data.logEntry}`);
    assert.equal(entry.byLine, words['log.by.mcp'].replace('{who}', () => fullName));
    const read = await direct('GET', `/v1/decisions/${encodeURIComponent(first.uid)}`);
    assert.equal(read.json.data.state, 'settled', `the decision reads ${read.json.data.state}`);
  });
} catch (error) {
  // The server's own last line says why it stopped; it is printed unless it holds the password.
  const said = server.output().stderr.trim().split('\n').pop() ?? '';
  const why = error instanceof Error ? error.message : String(error);
  fail('approve: the run stopped', said !== '' && !said.includes(password) ? `${why}; the server said: ${said}` : why);
} finally {
  await server.close();
}

if (server.output().stderr.includes(password)) fail('approve: the password is in the server\'s stderr', 'it was written to stderr');
console.log(`mcp_approve_fails=${fails}`);
process.exit(fails > 0 ? 1 : 0);
