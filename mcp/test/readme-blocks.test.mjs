// The extraction and the substitution of the README's two MCP blocks (test/stack/readme-blocks.mjs), which the stack run uses to run
// the README's own commands (DW-579): the real part passes, a part that cannot be taken out is an error that names the block and
// runs nothing, and the port agrees with block() of ci/install-tier/lib.sh. No stack is started.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import util from 'node:util';

import { ROOT } from './support.mjs';
import { readmeBlock, readmeScript, runReadmeBlocks, withStack } from './stack/readme-blocks.mjs';

const PART = path.join(ROOT, 'docs', 'readme', '45-mcp.md');
const part = fs.readFileSync(PART, 'utf8');
const ACCOUNT = { origin: 'http://127.0.0.1:24123', user: 'sam', password: 'ocudocket' };
const CANNED = 'OCUDOCKET_MCP_URL=http://localhost:52773 OCUDOCKET_MCP_USER=sam OCUDOCKET_MCP_PASSWORD=ocudocket node canned-request.mjs';

/** A part with the two blocks as given. */
const fixture = (packages, canned) =>
  `# Part\n\n<!-- ci-run: mcp-packages -->\n\`\`\`sh\n${packages}\n\`\`\`\n\nText.\n\n<!-- ci-run: mcp-canned -->\n\`\`\`sh\n${canned}\n\`\`\`\n`;

/** A folder under TMPDIR holding docs/readme/45-mcp.md (the given text) and an mcp folder; resolves its real path. */
function rootWith(t, markdown) {
  const root = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), 'ocd-readme-blocks-')));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  fs.mkdirSync(path.join(root, 'docs', 'readme'), { recursive: true });
  fs.mkdirSync(path.join(root, 'mcp'));
  fs.writeFileSync(path.join(root, 'docs', 'readme', '45-mcp.md'), markdown);
  return root;
}

/** block() of lib.sh, its function text taken from the file and evaluated in a throwaway bash. Resolves { code, stdout }. */
function libBlock(file, name) {
  const lib = fs.readFileSync(path.join(ROOT, 'ci', 'install-tier', 'lib.sh'), 'utf8');
  const fn = lib.split('\n');
  const from = fn.indexOf('block() {');
  assert.ok(from >= 0, 'lib.sh has no block() function');
  const text = fn.slice(from, fn.indexOf('}', from) + 1).join('\n');
  const run = spawnSync('bash', ['-c', `${text}\nblock "$1" "$2"`, 'bash', file, name], { encoding: 'utf8' });
  return { code: run.status, stdout: run.stdout };
}

test('the real part: mcp-packages is cd mcp and npm ci, mcp-canned is the one line', () => {
  assert.equal(readmeBlock(part, 'mcp-packages'), 'cd mcp\nnpm ci');
  assert.equal(readmeBlock(part, 'mcp-canned'), CANNED);
});

test('the port prints what lib.sh block() prints, for the real part and for a part that block() refuses', (t) => {
  for (const name of ['mcp-packages', 'mcp-canned']) {
    const lib = libBlock(PART, name);
    assert.equal(lib.code, 0);
    assert.equal(`${readmeBlock(part, name)}\n`, lib.stdout, name);
  }
  const refused = {
    'a missing marker': '# Part\n\n```sh\nx\n```\n',
    'a renamed marker': '<!-- ci-run: mcp-package -->\n```sh\nx\n```\n',
    'another fence language': '<!-- ci-run: mcp-packages -->\n```bash\nx\n```\n',
    'an unclosed fence': '<!-- ci-run: mcp-packages -->\n```sh\nx\n',
    'text between the marker and the fence': '<!-- ci-run: mcp-packages -->\nText.\n```sh\nx\n```\n',
    'a marker at the end of the part': '# Part\n\n<!-- ci-run: mcp-packages -->\n\n',
  };
  for (const [what, markdown] of Object.entries(refused)) {
    const root = rootWith(t, markdown);
    const file = path.join(root, 'docs', 'readme', '45-mcp.md');
    assert.notEqual(libBlock(file, 'mcp-packages').code, 0, `block() accepts ${what}`);
    assert.throws(() => readmeBlock(markdown, 'mcp-packages'), /mcp-packages/, what);
  }
  assert.throws(() => readmeBlock(refused['a marker at the end of the part'], 'mcp-packages'), /mcp-packages is not followed by an sh fence/);
  const allowed = '<!-- ci-run: mcp-packages -->\n\n\n```sh\nx\ny\n```\n';
  const root = rootWith(t, allowed);
  assert.equal(`${readmeBlock(allowed, 'mcp-packages')}\n`, libBlock(path.join(root, 'docs', 'readme', '45-mcp.md'), 'mcp-packages').stdout);
});

test('an empty block is an error that names it', () => {
  assert.throws(() => readmeBlock('<!-- ci-run: mcp-canned -->\n```sh\n```\n', 'mcp-canned'), /mcp-canned.*empty/);
});

test('the substitution changes the three values and nothing else, and the real values put back give the README\'s blocks', () => {
  const script = readmeScript(part, ACCOUNT);
  assert.equal(script, 'cd mcp\nnpm ci\nOCUDOCKET_MCP_URL=http://127.0.0.1:24123 OCUDOCKET_MCP_USER=sam OCUDOCKET_MCP_PASSWORD=ocudocket node canned-request.mjs');
  const home = readmeScript(part, { origin: 'http://localhost:52773', user: 'sam', password: 'ocudocket' });
  assert.equal(home, `${readmeBlock(part, 'mcp-packages')}\n${readmeBlock(part, 'mcp-canned')}`);
});

test('a value outside the safe characters is single-quoted for the shell, and the shell reads the value back', () => {
  const password = "p'w $x";
  const text = withStack(CANNED, { ...ACCOUNT, password });
  assert.ok(text.includes("OCUDOCKET_MCP_PASSWORD='p'\\''w $x' node"), text);
  const read = spawnSync('bash', ['-c', `${text.replace('node canned-request.mjs', 'printenv OCUDOCKET_MCP_PASSWORD')}`], { encoding: 'utf8' });
  assert.equal(read.stdout, `${password}\n`);
  assert.ok(withStack(CANNED, { ...ACCOUNT, user: 'a b' }).includes("OCUDOCKET_MCP_USER='a b' "));
});

test('a canned block without, or with two, assignments of a variable is an error that names the variable', () => {
  const without = 'OCUDOCKET_MCP_URL=http://localhost:52773 OCUDOCKET_MCP_PASSWORD=ocudocket node canned-request.mjs';
  assert.throws(() => withStack(without, ACCOUNT), /OCUDOCKET_MCP_USER/);
  const twice = `OCUDOCKET_MCP_USER=a ${CANNED}`;
  assert.throws(() => withStack(twice, ACCOUNT), /OCUDOCKET_MCP_USER/);
});

test('a part that cannot be taken out runs nothing: the error names the block', async (t) => {
  const marked = (name, fence) => `<!-- ci-run: ${name} -->\n\`\`\`${fence}\nSOMETHING\n\`\`\`\n`;
  const cases = [
    ['mcp-canned', `<!-- ci-run: mcp-packages -->\n\`\`\`sh\ntouch ran\n\`\`\`\n`],
    ['mcp-canned', `<!-- ci-run: mcp-packages -->\n\`\`\`sh\ntouch ran\n\`\`\`\n${marked('mcp-cannd', 'sh')}`],
    ['mcp-canned', `<!-- ci-run: mcp-packages -->\n\`\`\`sh\ntouch ran\n\`\`\`\n${marked('mcp-canned', 'bash')}`],
    ['mcp-packages', `<!-- ci-run: mcp-packages -->\n\`\`\`sh\n\`\`\`\n${marked('mcp-canned', 'sh')}`],
    ['OCUDOCKET_MCP_USER', fixture('touch ran', 'OCUDOCKET_MCP_URL=a OCUDOCKET_MCP_PASSWORD=b touch ran')],
  ];
  for (const [named, markdown] of cases) {
    const root = rootWith(t, markdown);
    await assert.rejects(runReadmeBlocks({ root, account: ACCOUNT, env: { PATH: process.env.PATH } }), (error) => error.message.includes(named), named);
    assert.ok(!fs.existsSync(path.join(root, 'ran')), `${named}: a command ran`);
  }
});

test('a shell that cannot be started is a rejection with the message only: the script, which holds the password, is not in the error', async (t) => {
  const root = rootWith(t, fixture('cd mcp', CANNED));
  const password = 'pw-never-in-an-error';
  const error = await runReadmeBlocks({ root, account: { ...ACCOUNT, password }, env: { PATH: path.join(root, 'no-such-folder') } }).then(
    () => null,
    (rejected) => rejected,
  );
  assert.ok(error instanceof Error, 'the run did not reject');
  assert.match(error.message, /ENOENT/);
  assert.ok(!util.inspect(error).includes(password), 'the error carries the script');
});

test('a packages block that exits non-zero stops the shell: the canned block never runs', async (t) => {
  const root = rootWith(t, fixture('cd mcp\nfalse', `${CANNED.replace('node canned-request.mjs', 'touch ../canned-ran')}`));
  const run = await runReadmeBlocks({ root, account: ACCOUNT, env: { PATH: process.env.PATH } });
  assert.notEqual(run.code, 0);
  assert.ok(!fs.existsSync(path.join(root, 'canned-ran')));
});

test('the blocks run in one shell, in order, from the root: block 2 starts where cd mcp left, with the install\'s account only', async (t) => {
  const canned = `OCUDOCKET_MCP_URL=http://localhost:52773 OCUDOCKET_MCP_USER=sam OCUDOCKET_MCP_PASSWORD=ocudocket sh -c 'pwd; echo "$OCUDOCKET_MCP_URL $OCUDOCKET_MCP_USER $OCUDOCKET_MCP_PASSWORD"'`;
  const root = rootWith(t, fixture('cd mcp', canned));
  const run = await runReadmeBlocks({ root, account: { origin: 'http://127.0.0.1:24123', user: 'ann', password: "x'y" }, env: { PATH: process.env.PATH } });
  assert.equal(run.code, 0, run.stderr);
  assert.equal(run.stdout, `${path.join(root, 'mcp')}\nhttp://127.0.0.1:24123 ann x'y\n`);
});

test('the shell does not inherit the three variables, OCD_ROOT or OCD_README_ROOT; PATH and HOME pass through', async (t) => {
  // The packages block runs before any of the canned block's own assignments, so it sees what the shell inherited.
  const packages = 'cd mcp\necho "${OCUDOCKET_MCP_URL-unset} ${OCUDOCKET_MCP_USER-unset} ${OCUDOCKET_MCP_PASSWORD-unset}"';
  const canned = 'OCUDOCKET_MCP_URL=a OCUDOCKET_MCP_USER=b OCUDOCKET_MCP_PASSWORD=c sh -c \'echo "${OCD_ROOT-unset} ${OCD_README_ROOT-unset} ${HOME-unset} ${KEPT-unset}"\'';
  const root = rootWith(t, fixture(packages, canned));
  const env = { PATH: process.env.PATH, HOME: '/home-of-the-test', KEPT: 'kept', OCD_ROOT: '/x', OCD_README_ROOT: '/y', OCUDOCKET_MCP_URL: 'u', OCUDOCKET_MCP_USER: 'v', OCUDOCKET_MCP_PASSWORD: 'w' };
  const run = await runReadmeBlocks({ root, account: ACCOUNT, env });
  assert.equal(run.code, 0, run.stderr);
  assert.equal(run.stdout, 'unset unset unset\nunset unset /home-of-the-test kept\n');
});

test('the tier 3 script hands the stack\'s own folder (dir= of stack.sh info) to reads.mjs as OCD_README_ROOT', () => {
  const script = fs.readFileSync(path.join(ROOT, 'ci', 'tier3', 'mcp-reads.test.sh'), 'utf8');
  assert.match(script, /^sdir=\$\(printf '%s\\n' "\$sinfo" \| sed -n 's\/\^dir=\/\/p'\)$/m, 'sdir is no longer the dir= of stack.sh info');
  const run = script.split('\n').filter((line) => line.includes('node test/stack/reads.mjs'));
  assert.equal(run.length, 1, 'the script does not run reads.mjs exactly once');
  assert.ok(run[0].includes('OCD_README_ROOT="$sdir"'), run[0]);
});
