// What the source must not hold (AD-25): a second place that calls the network, a path of the API outside the generated client, a
// package of the owner's MCP servers or an MCP client, a byte that is not ASCII.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';

import { MCP_DIR } from './support.mjs';

function files(folder, filter) {
  const found = [];
  for (const entry of fs.readdirSync(folder, { withFileTypes: true })) {
    if (entry.name === 'node_modules' || entry.name === 'generated') continue;
    const full = path.join(folder, entry.name);
    if (entry.isDirectory()) found.push(...files(full, filter));
    else if (filter(entry.name)) found.push(full);
  }
  return found;
}

const sources = files(path.join(MCP_DIR, 'src'), (name) => name.endsWith('.ts'));

test('the source folder is the six files of the server', () => {
  assert.deepEqual(sources.map((file) => path.basename(file)).sort(), ['config.ts', 'lines.ts', 'server.ts', 'session.ts', 'tools.ts', 'transport.ts']);
});

test('nothing calls fetch but the transport', () => {
  for (const file of sources) {
    const text = fs.readFileSync(file, 'utf8');
    if (path.basename(file) === 'transport.ts') assert.ok(text.includes('fetch('), 'the transport is the one caller');
    else assert.ok(!/\bfetch\s*\(/.test(text), `${path.relative(MCP_DIR, file)} calls fetch`);
  }
});

test('no path of the API is written in the source (the generated client holds them)', () => {
  for (const file of sources) {
    assert.ok(!fs.readFileSync(file, 'utf8').includes('/ocudocket/api'), `${path.relative(MCP_DIR, file)} names the API's address`);
  }
});

test('the canned request and the stdio client call no fetch and name no path of the API', () => {
  for (const name of ['canned-request.mjs', path.join('tools', 'stdio-client.mjs')]) {
    const text = fs.readFileSync(path.join(MCP_DIR, name), 'utf8');
    assert.ok(!/\bfetch\s*\(/.test(text), `${name} calls fetch`);
    assert.ok(!text.includes('/ocudocket/api'), `${name} names the API's address`);
  }
});

test('the canned request and the stdio client import no network module and read no key (no model, no call of their own)', () => {
  const network = /(?:from|import)\s*\(?\s*['"](?:node:)?(?:http|https|http2|net|tls|dgram|dns|undici|ws|axios|node-fetch)['"]/;
  for (const name of ['canned-request.mjs', path.join('tools', 'stdio-client.mjs')]) {
    const text = fs.readFileSync(path.join(MCP_DIR, name), 'utf8');
    assert.ok(!network.test(text), `${name} imports a network module`);
    assert.ok(!/\b(?:WebSocket|XMLHttpRequest|EventSource)\b/.test(text), `${name} names a network object`);
    const variables = [...text.matchAll(/process\.env\.(\w+)/g)].map((found) => found[1]);
    assert.ok(variables.every((variable) => variable === 'OCUDOCKET_MCP_PASSWORD'), `${name} reads ${variables.join(', ')}`);
  }
});

test('the description of package.json names the read tools and the approve tool', () => {
  const { description } = JSON.parse(fs.readFileSync(path.join(MCP_DIR, 'package.json'), 'utf8'));
  assert.ok(/\bread tools\b/.test(description) && /\bapprove\b/.test(description), description);
});

test('the dependencies are exactly the pinned set and none is another MCP server or an MCP client', () => {
  const manifest = JSON.parse(fs.readFileSync(path.join(MCP_DIR, 'package.json'), 'utf8'));
  assert.deepEqual(manifest.dependencies, { '@modelcontextprotocol/server': '2.4.0', zod: '4.6.7' });
  assert.deepEqual(manifest.devDependencies, { '@types/node': '26.6.12', typescript: '6.0.3' });
  const names = [...Object.keys(manifest.dependencies), ...Object.keys(manifest.devDependencies), ...Object.keys(manifest.optionalDependencies ?? {}), ...Object.keys(manifest.peerDependencies ?? {})];
  assert.ok(!names.some((name) => name.startsWith('@iris-mcp/') || name === '@modelcontextprotocol/client'));
  const lock = JSON.parse(fs.readFileSync(path.join(MCP_DIR, 'package-lock.json'), 'utf8'));
  const locked = Object.keys(lock.packages).filter((key) => key !== '').map((key) => key.slice('node_modules/'.length)).sort();
  assert.deepEqual(locked, ['@modelcontextprotocol/core', '@modelcontextprotocol/server', '@types/node', 'typescript', 'undici-types', 'zod']);
});

test('every byte of the source is ASCII', () => {
  const all = [
    ...files(MCP_DIR, (name) => /\.(ts|mjs|json)$/.test(name) && name !== 'package-lock.json'),
    path.join(MCP_DIR, '.gitignore'),
  ];
  assert.ok(all.length > 15);
  for (const file of all) {
    const bytes = fs.readFileSync(file);
    const bad = bytes.findIndex((byte) => byte > 127);
    assert.equal(bad, -1, `${path.relative(MCP_DIR, file)} holds a byte above 127 at offset ${bad}`);
  }
});
