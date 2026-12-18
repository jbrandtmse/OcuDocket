// Test helper: a temporary repository root and web folder built from the real ones.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { repositoryRoot, runCi } from './common.mjs';
import { DESIGN_PATH } from './gen-tokens.mjs';

export const realWeb = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const realRoot = repositoryRoot(realWeb);

/** The catalogs' texts by key, read from the catalog classes (ci/catalogs.py dump), so no generate step is needed first. */
export function catalogStrings() {
  return JSON.parse(runCi(realRoot, 'catalogs.py', ['dump', realRoot]));
}

export function tempFolder(prefix) {
  return fs.mkdtempSync(path.join(os.tmpdir(), `${prefix}-`));
}

function copy(from, to) {
  fs.mkdirSync(path.dirname(to), { recursive: true });
  fs.cpSync(from, to, { recursive: true });
}

/** A root holding what the generators read: DESIGN.md, ci/catalogs.py, ci/contract.py, the catalogs, the contract and the recorded engine answers. */
export function makeRoot() {
  const root = tempFolder('ocd-gen-root');
  for (const item of [DESIGN_PATH, 'ci/catalogs.py', 'ci/contract.py', 'src/OcuDocket/Text', 'src/OcuDocket/Api/ErrorWriter.cls', 'contract']) {
    copy(path.join(realRoot, item), path.join(root, item));
  }
  const supplied = path.join('expected', 'supplied');
  for (const day of fs.readdirSync(path.join(realRoot, supplied))) {
    const file = path.join(supplied, day, 'step-1-engine.json');
    if (fs.existsSync(path.join(realRoot, file))) copy(path.join(realRoot, file), path.join(root, file));
  }
  return root;
}

/** A web folder holding the tools (not their tests) and an empty src/app/shell/. */
export function makeWeb() {
  const web = tempFolder('ocd-gen-web');
  for (const name of fs.readdirSync(path.join(realWeb, 'tools'))) {
    if (!name.endsWith('.test.mjs')) copy(path.join(realWeb, 'tools', name), path.join(web, 'tools', name));
  }
  fs.mkdirSync(path.join(web, 'src', 'app', 'shell'), { recursive: true });
  return web;
}

/** Replaces the one occurrence of old in a file of the root; throws when old is not there exactly once. */
export function edit(file, old, replacement) {
  const text = fs.readFileSync(file, 'utf8');
  if (text.split(old).length !== 2) throw new Error(`edit: "${old}" is not in ${file} exactly once`);
  fs.writeFileSync(file, text.replace(old, replacement));
}

export function put(file, text) {
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text);
}
