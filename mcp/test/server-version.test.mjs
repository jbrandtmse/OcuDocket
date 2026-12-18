// The version a client sees (Story 30.1; release 1.0.1): the running server announces it in the `initialize` answer's serverInfo, the
// same way a person's MCP client reads it. The server is started as a client would start it (test/support.mjs), not read as text.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import test from 'node:test';

import { MCP_DIR, serverEnv, startServer, startStub, tokenPair } from './support.mjs';

test('initialize announces the server as ocudocket 1.0.1, the version of the package', async (t) => {
  const stub = await startStub((request) => (request.path.endsWith('/login') ? tokenPair('t1') : { status: 404, json: { code: 'not-found', message: 'Nothing here.' } }));
  t.after(() => stub.close());
  const server = startServer(serverEnv(stub.origin), t);
  const answer = await server.initialize();
  assert.equal(answer.serverInfo.name, 'ocudocket');
  assert.equal(answer.serverInfo.version, '1.0.1');
  assert.equal(answer.serverInfo.version, JSON.parse(readFileSync(path.join(MCP_DIR, 'package.json'), 'utf8')).version, 'the package and the server agree');
});
