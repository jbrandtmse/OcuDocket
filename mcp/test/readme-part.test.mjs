// The README part of the MCP server (docs/readme/45-mcp.md): its two commands are pinned as text here and run by the stack check
// (test/stack/reads.mjs, through test/stack/readme-blocks.mjs), its claims are the ones the product makes, and its wording keeps the
// rules of the public text. The part is checked as a file; ci/static-checks.sh and ci/readme.py check it with the other parts.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';

import { readmeBlock } from './stack/readme-blocks.mjs';
import { MCP_DIR, ROOT } from './support.mjs';

const text = fs.readFileSync(path.join(ROOT, 'docs', 'readme', '45-mcp.md'), 'utf8');

/** The fenced sh block that follows `<!-- ci-run: name -->`: its lines. */
const block = (name) => readmeBlock(text, name).split('\n');

test('the packages block installs the packages in the mcp folder', () => {
  assert.deepEqual(block('mcp-packages'), ['cd mcp', 'npm ci']);
});

test('the canned block is the one command, naming a script that exists in mcp/', () => {
  const [line, ...rest] = block('mcp-canned');
  assert.deepEqual(rest, []);
  assert.equal(line, 'OCUDOCKET_MCP_URL=http://localhost:52773 OCUDOCKET_MCP_USER=sam OCUDOCKET_MCP_PASSWORD=ocudocket node canned-request.mjs');
  const script = line.split(' ').pop();
  assert.equal(script, 'canned-request.mjs');
  assert.ok(fs.existsSync(path.join(MCP_DIR, script)), `mcp/${script} does not exist`);
});

test('the part names what the person needs and what the install does not do', () => {
  assert.ok(text.includes('Node.js 26'));
  assert.ok(text.includes('Python 3'));
  assert.ok(text.includes('The install does not start it, and the IPM package does not install it.'));
  for (const name of ['OCUDOCKET_MCP_URL', 'OCUDOCKET_MCP_USER', 'OCUDOCKET_MCP_PASSWORD']) assert.ok(text.includes(`\`${name}\``), name);
});

test('the part never says "first", and every "model" is inside "no AI model"', () => {
  assert.ok(!/\bfirst\b/i.test(text), 'the word first occurs');
  const models = text.match(/\bmodels?\b/gi) ?? [];
  assert.equal(models.length, (text.match(/\bno AI model\b/g) ?? []).length, 'a model is named outside "no AI model"');
});

// The part's claims against the product, so that a rename or a new tool makes the text fail here and not in a reader's hands.
test('the files the part names exist, and the three variables are the ones the server reads', () => {
  for (const named of ['mcp/src/server.ts', 'contract/']) {
    assert.ok(text.includes(`\`${named}\``), `the part no longer names ${named}`);
    assert.ok(fs.existsSync(path.join(ROOT, named)), `${named} does not exist`);
  }
  const config = fs.readFileSync(path.join(MCP_DIR, 'src', 'config.ts'), 'utf8');
  const named = [...text.matchAll(/^- `(OCUDOCKET_MCP_[A-Z]+)`/gm)].map((found) => found[1]);
  assert.deepEqual(named, ['OCUDOCKET_MCP_URL', 'OCUDOCKET_MCP_USER', 'OCUDOCKET_MCP_PASSWORD']);
  for (const variable of named) assert.ok(config.includes(`'${variable}'`), `the server does not read ${variable}`);
});

test('"six tools" is the number the server registers', () => {
  const registered = fs.readFileSync(path.join(MCP_DIR, 'src', 'tools.ts'), 'utf8').match(/server\.registerTool\(/g) ?? [];
  assert.equal(registered.length, 6);
  assert.equal((text.match(/\bsix tools\b/g) ?? []).length, 3, 'the part says "six tools" three times');
  assert.ok(!/\b(?:five|seven|eight|four|three|two) tools\b/.test(text));
});

test('the example address and account are the ones the install part gives', () => {
  const install = fs.readFileSync(path.join(ROOT, 'docs', 'readme', '10-install.md'), 'utf8');
  assert.ok(install.includes('`sam`') && install.includes('`ocudocket`') && install.includes('http://localhost:52773/'));
  const [line] = block('mcp-canned');
  assert.ok(line.includes('OCUDOCKET_MCP_URL=http://localhost:52773 ') && line.includes('OCUDOCKET_MCP_USER=sam ') && line.includes('OCUDOCKET_MCP_PASSWORD=ocudocket '));
});
