// The words of the sign-in are the words EXPERIENCE.md gives: each new Shell entry's text is a whole quoted string there, except the
// two entries that EXPERIENCE.md words as the first part of a longer string. "Show" (from the mockup) and "Hide" (its other state)
// have no quoted source there, so they are only checked to exist. The texts are read from the catalogs themselves
// (ci/catalogs.py dump), not from the generated strings.ts, so the test needs no generate step first.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

import { catalogStrings, realRoot } from './fixture.mjs';

const KEYS = [
  'shell.sign-in.title',
  'shell.sign-in.name',
  'shell.sign-in.password',
  'shell.sign-in.submit',
  'shell.sign-in.readme',
  'shell.sign-in.demo-line',
  'shell.sign-in.checking',
  'shell.sign-in.refused',
  'shell.sign-in.refused-demo',
  'shell.sign-in.ended',
  'shell.sign-in.ended-action',
  'shell.sign-in.signed-out',
  'shell.sign-out.link',
];

const FIRST_PART_ONLY = new Set(['shell.sign-in.refused-demo', 'shell.sign-in.ended-action']);

const NO_QUOTED_SOURCE = ['shell.sign-in.show', 'shell.sign-in.hide'];

test('sign-in words: every new entry is a quoted string of EXPERIENCE.md, and "Show" and "Hide" exist', () => {
  const strings = catalogStrings();
  const experience = fs.readFileSync(path.join(realRoot, '_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md'), 'utf8');
  for (const key of KEYS) {
    assert.equal(typeof strings[key], 'string', key);
    const quoted = FIRST_PART_ONLY.has(key) ? `"${strings[key]}` : `"${strings[key]}"`;
    assert.ok(experience.includes(quoted), `${key}: "${strings[key]}" is not quoted in EXPERIENCE.md`);
  }
  for (const key of NO_QUOTED_SOURCE) assert.ok(typeof strings[key] === 'string' && strings[key] !== '', key);
});

test('sign-in words: the two fixed strings stay as they were', () => {
  const strings = catalogStrings();
  assert.equal(strings['shell.sign-in.enter-demo'], 'Enter the demo');
  assert.equal(strings['shell.demo.visitor-name'], 'Demo visitor');
});
