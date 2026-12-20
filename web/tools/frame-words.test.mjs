// (QA, Story 1.8) The words of the app frame are the words EXPERIENCE.md or the epics file gives: each of the twelve frame entries of
// Shell is a quoted string there, the loading line as the first part of a longer one. The test names keys and reads the texts from the
// catalogs (ci/catalogs.py dump, so no generate step is needed first): a catalog text that no longer matches its source fails it, and a
// wording change made in both passes it, because only Fixed wording is pinned word for word (AD-22).
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

import { catalogStrings, realRoot } from './fixture.mjs';

const KEYS = [
  'shell.header.home',
  'shell.header.starts-fresh',
  'shell.header.not-due',
  'shell.banner.stopped-lead',
  'shell.banner.stopped',
  'shell.banner.fresh',
  'shell.banner.not-available',
  'shell.frame.skip',
  'shell.frame.loading',
  'shell.frame.narrow',
  'shell.frame.guide',
  'shell.view.home',
];

// EXPERIENCE words the loading line as a string that may end in three dots; the others are whole quoted strings.
const FIRST_PART_ONLY = new Set(['shell.frame.loading']);

const planning = path.join(realRoot, '_bmad-output/planning-artifacts');

test('frame words: each of the twelve entries of the frame is a quoted string of EXPERIENCE.md or of the epics file', () => {
  const strings = catalogStrings();
  const sources = [
    fs.readFileSync(path.join(planning, 'ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md'), 'utf8'),
    fs.readFileSync(path.join(planning, 'epics.md'), 'utf8'),
  ];
  for (const key of KEYS) {
    const text = strings[key];
    assert.ok(typeof text === 'string' && text !== '', `${key} is in the catalogs`);
    const quoted = FIRST_PART_ONLY.has(key) ? `"${text.replace(/\u2026$/, '')}` : `"${text}"`;
    assert.ok(
      sources.some((source) => source.includes(quoted)),
      `${key}: ${quoted} is quoted in neither EXPERIENCE.md nor epics.md`,
    );
  }
});

// The online demo's header words, pinned word for word. The "10" is the configured default of the demo's reset delay, read from the
// server's Config class the way ci/tests/wording-readme.test.sh reads it, so the words and the rule cannot drift apart.
test('frame words: the demo header reads "Demo resets" over "10 minutes after a change", the 10 being Config DefaultFreshAfter', () => {
  const strings = catalogStrings();
  assert.equal(strings['shell.header.starts-fresh'], 'Demo resets');
  const config = fs.readFileSync(path.join(realRoot, 'src/OcuDocket/Core/Config.cls'), 'utf8');
  const minutes = /^Parameter DefaultFreshAfter = (\d+);$/m.exec(config)?.[1];
  assert.ok(minutes !== undefined, 'Config.cls has a DefaultFreshAfter parameter line');
  assert.equal(strings['shell.header.not-due'], `${minutes} minutes after a change`);
});
