// The server compiles with its own generated types: tsc with erasable syntax only, which is what lets Node run the files as they are.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import test from 'node:test';

import { MCP_DIR, ensureGenerated } from './support.mjs';

test('tsc --noEmit passes over src and generated', () => {
  ensureGenerated();
  const result = spawnSync(process.execPath, ['node_modules/typescript/bin/tsc', '-p', 'tsconfig.json'], { cwd: MCP_DIR, encoding: 'utf8', timeout: 240_000 });
  assert.equal(result.status, 0, `${result.stdout}${result.stderr}`);
});
