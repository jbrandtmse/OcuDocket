// The README's two MCP commands (docs/readme/45-mcp.md: the blocks `mcp-packages` and `mcp-canned`) taken out of the part and run the
// way a person runs them: in one shell, in order, from the repository's folder, with the address and the account of the install
// under test in place of the README's example ones (DW-579). Used by the stack run (test/stack/reads.mjs) and pinned without a stack
// by readme-blocks.test.mjs.
//
// The extraction is a port of block() of ci/install-tier/lib.sh: the line exactly `<!-- ci-run: NAME -->`, blank lines, a line exactly
// "```sh", the block's lines up to a line exactly "```". lib.sh cannot be sourced by a tier 3 script (it installs an EXIT trap of its
// own), so readme-blocks.test.mjs compares this port with block() itself.
import fs from 'node:fs';
import path from 'node:path';

import { runCommand } from '../support.mjs';

/** The variables the README shell does not inherit: the only account it may see is the one its canned block sets. */
const NOT_INHERITED = ['OCUDOCKET_MCP_URL', 'OCUDOCKET_MCP_USER', 'OCUDOCKET_MCP_PASSWORD', 'OCD_ROOT', 'OCD_README_ROOT'];

const SAFE = /^[A-Za-z0-9_./:@%+,=-]+$/;

/** The text of the sh block that follows `<!-- ci-run: name -->`, as lib.sh's block() prints it (without the final newline). Throws, naming the block. */
export function readmeBlock(markdown, name) {
  let state = 0;
  const lines = [];
  let closed = false;
  for (const line of markdown.split('\n')) {
    if (state === 0) {
      if (line === `<!-- ci-run: ${name} -->`) state = 1;
    } else if (state === 1) {
      if (/^[ \t]*$/.test(line)) continue;
      if (line !== '```sh') throw new Error(`the README block ${name} is not followed by an sh fence`);
      state = 2;
    } else if (line === '```') {
      closed = true;
      break;
    } else {
      lines.push(line);
    }
  }
  if (state === 0) throw new Error(`the README has no block marked ci-run: ${name}`);
  if (state === 1) throw new Error(`the README block ${name} is not followed by an sh fence`);
  if (!closed) throw new Error(`the README block ${name} has no closing fence`);
  const text = lines.join('\n').replace(/\n+$/, '');
  if (text === '') throw new Error(`the README block ${name} is empty`);
  return text;
}

/** The value as the shell reads it back: as is when it holds only safe characters, otherwise in single quotes. */
function shellValue(value) {
  return SAFE.test(value) ? value : `'${value.replaceAll("'", "'\\''")}'`;
}

/**
 * The canned block with the value of OCUDOCKET_MCP_URL, OCUDOCKET_MCP_USER and OCUDOCKET_MCP_PASSWORD replaced by the install's
 * (`origin` is the address without a path). Each assignment must occur exactly once; nothing else of the text changes.
 */
export function withStack(cannedText, { origin, user, password }) {
  const values = { OCUDOCKET_MCP_URL: origin, OCUDOCKET_MCP_USER: user, OCUDOCKET_MCP_PASSWORD: password };
  const assignment = /(?<=^|\s)(OCUDOCKET_MCP_(?:URL|USER|PASSWORD))=\S+/g;
  const seen = Object.fromEntries(Object.keys(values).map((name) => [name, 0]));
  for (const found of cannedText.matchAll(assignment)) seen[found[1]] += 1;
  for (const [name, count] of Object.entries(seen)) {
    if (count !== 1) throw new Error(`the README block mcp-canned holds ${count} assignments of ${name}, not one`);
  }
  return cannedText.replace(assignment, (all, name) => `${name}=${shellValue(values[name])}`);
}

/** The script of the two blocks: the packages block, a newline, the canned block with the install's account. */
export function readmeScript(markdown, account) {
  return `${readmeBlock(markdown, 'mcp-packages')}\n${withStack(readmeBlock(markdown, 'mcp-canned'), account)}`;
}

/** `env` without the variables the README shell does not inherit. */
export function readmeEnv(env) {
  return Object.fromEntries(Object.entries(env).filter(([name]) => !NOT_INHERITED.includes(name)));
}

/**
 * Runs the blocks of `<root>/docs/readme/45-mcp.md` in one `bash -e -c` shell with cwd `root`. Rejects, naming the block, when the
 * blocks cannot be taken out (nothing runs), and with the message only when bash cannot be started. Resolves { code, stdout, stderr }.
 */
export async function runReadmeBlocks({ root, account, env = process.env }) {
  const script = readmeScript(fs.readFileSync(path.join(root, 'docs', 'readme', '45-mcp.md'), 'utf8'), account);
  return runCommand('bash', ['-e', '-c', script], { cwd: root, env: readmeEnv(env) });
}
