// The listSettings example of contract/settings.json serves each setting under its own id. For each catalog key settings.<id>.name,
// the example row whose name is that text carries the id <id>, so an example cannot drift from the ids the server serves.
import assert from 'node:assert/strict';
import { test } from 'node:test';

import { repositoryRoot, runCi } from './common.mjs';
import { exampleOf, readContract } from './contract-examples.mjs';

const root = repositoryRoot(process.cwd());
const catalog = JSON.parse(runCi(root, 'catalogs.py', ['dump', root]));
const rows = exampleOf(readContract('settings'), 'listSettings', 'seven').data;

test('each setting named in the catalogs has its own id in the listSettings example', () => {
  const named = Object.entries(catalog)
    .map(([key, text]) => [/^settings\.([^.]+)\.name$/.exec(key)?.[1], text])
    .filter(([id]) => id !== undefined);
  assert.ok(named.length >= 5);
  for (const [id, text] of named) {
    const row = rows.find((candidate) => candidate.name === text);
    assert.ok(row, `the example has no row named "${text}"`);
    assert.equal(row.id, id, `the row named "${text}" carries the id "${row.id}", the catalog's is "${id}"`);
  }
});
