// The client is generated from the contract by the screen's generator, with the server's transport in place of the screen's.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { runCi } from '../../web/tools/common.mjs';
import { apiSource } from '../../web/tools/gen-api.mjs';
import { MCP_DIR, ROOT, ensureGenerated } from './support.mjs';

function bundle() {
  const folder = fs.mkdtempSync(path.join(process.env.TMPDIR || os.tmpdir(), 'ocd-mcp-bundle-'));
  try {
    const file = path.join(folder, 'bundle.json');
    runCi(ROOT, 'contract.py', ['bundle', file, ROOT]);
    return JSON.parse(fs.readFileSync(file, 'utf8'));
  } finally {
    fs.rmSync(folder, { recursive: true, force: true });
  }
}

test('the generated client has one method for each operationId of the contract', () => {
  ensureGenerated();
  const ids = [];
  for (const item of Object.values(bundle().paths)) {
    for (const verb of ['get', 'put', 'post', 'delete', 'patch']) {
      if (item[verb]) ids.push(item[verb].operationId);
    }
  }
  assert.ok(ids.length > 15, 'the contract names its operations');
  const source = fs.readFileSync(path.join(MCP_DIR, 'generated', 'api.ts'), 'utf8');
  const methods = [...source.matchAll(/^ {2}(\w+)\(.*\): Promise<.*> \{$/gm)].map((match) => match[1]);
  assert.deepEqual([...methods].sort(), [...ids].sort());
  for (const read of ['listDecisions', 'getDecision', 'getNextExpiringLot', 'listKpis', 'getHumidity', 'login']) {
    assert.ok(methods.includes(read), `${read} is generated`);
  }
});

test('the generated file holds the types, imports the server transport and holds none of the screen\'s', () => {
  ensureGenerated();
  const source = fs.readFileSync(path.join(MCP_DIR, 'generated', 'api.ts'), 'utf8');
  assert.match(source, /^export type TokenPair = /m);
  assert.match(source, /^export type Envelope = /m);
  assert.ok(source.includes("import { ApiTransport } from '../src/transport.ts';"));
  assert.ok(source.includes('export class ApiClient extends ApiTransport {'));
  assert.ok(!source.includes('class ApiTransport'), 'the transport is imported, not written into the file');
  assert.ok(!source.includes('ApiClientOptions'), 'none of the screen\'s CLIENT_BASE');
  assert.ok(!source.includes('fetch('), 'the generated client does not call the network itself');
});

test('the generator keeps the screen\'s transport by default and places another transport before the client', () => {
  const contract = bundle();
  const screen = apiSource(contract);
  assert.ok(screen.includes('class ApiTransport {'), 'the default is the screen\'s own transport');
  assert.ok(screen.includes('export class ApiClient extends ApiTransport {'));
  const other = apiSource(contract, '// another transport\nimport { ApiTransport } from "x";\n');
  assert.ok(!other.includes('class ApiTransport {'));
  assert.ok(other.indexOf('// another transport') > 0 && other.indexOf('// another transport') < other.indexOf('export class ApiClient'));
});
