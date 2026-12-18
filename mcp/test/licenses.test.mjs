// The server's dependencies hold the owner's license rule, by the same check as the screen's.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { checkLicenses } from '../../web/tools/licenses.mjs';
import { MCP_DIR, ROOT } from './support.mjs';

const FILES = ['package.json', 'package-lock.json', 'license-exceptions.json'];

function scratchCopy(t) {
  const folder = fs.mkdtempSync(path.join(process.env.TMPDIR || os.tmpdir(), 'ocd-mcp-licenses-'));
  t.after(() => fs.rmSync(folder, { recursive: true, force: true }));
  for (const file of FILES) fs.copyFileSync(path.join(MCP_DIR, file), path.join(folder, file));
  return folder;
}

test('the package holds the license rule and pins every dependency', () => {
  const { findings, checked } = checkLicenses(MCP_DIR, ROOT);
  assert.deepEqual(findings, []);
  assert.equal(checked, 6, 'the lockfile holds the six packages of the story');
});

test('a ^ version is a finding', (t) => {
  const folder = scratchCopy(t);
  const manifest = JSON.parse(fs.readFileSync(path.join(folder, 'package.json'), 'utf8'));
  manifest.dependencies.zod = '^4.6.7';
  fs.writeFileSync(path.join(folder, 'package.json'), JSON.stringify(manifest));
  const { findings } = checkLicenses(folder, ROOT);
  assert.ok(findings.some((finding) => finding.includes('zod') && finding.includes('not an exact version')), findings.join('\n'));
});

test('a GPL-3.0-only lockfile entry is a finding', (t) => {
  const folder = scratchCopy(t);
  const lock = JSON.parse(fs.readFileSync(path.join(folder, 'package-lock.json'), 'utf8'));
  lock.packages['node_modules/zod'].license = 'GPL-3.0-only';
  fs.writeFileSync(path.join(folder, 'package-lock.json'), JSON.stringify(lock));
  const { findings } = checkLicenses(folder, ROOT);
  assert.ok(findings.some((finding) => finding.includes('zod') && finding.includes('GPL-3.0-only')), findings.join('\n'));
});
