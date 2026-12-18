// The contrast tables of DESIGN.md against the colors of its front matter, in both modes.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

import { GROUNDS, contrastFindings, contrastRows, luminance, ratio } from './contrast.mjs';
import { DESIGN_PATH, parseFrontMatter } from './gen-tokens.mjs';
import { edit, makeRoot, realRoot } from './fixture.mjs';

const design = fs.readFileSync(path.join(realRoot, DESIGN_PATH), 'utf8');

test('contrast: the luminance and ratio follow WCAG 2.1', () => {
  assert.equal(luminance('#000000'), 0);
  assert.equal(luminance('#FFFFFF'), 1);
  assert.equal(ratio('#FFFFFF', '#000000'), 21);
  assert.equal(ratio('#000000', '#FFFFFF'), 21);
  assert.equal(ratio('#777777', '#777777'), 1);
});

test('contrast: both tables are read, every row with its floor, and "any ground or soft fill" is the eight grounds', () => {
  const rows = contrastRows(design);
  assert.equal(rows.filter((row) => row.floor === 4.5).length, 13);
  assert.equal(rows.filter((row) => row.floor === 3).length, 13);
  const softFills = parseFrontMatter(design).colors.map(([key]) => key).filter((key) => key.endsWith('-soft'));
  assert.deepEqual(GROUNDS, ['canvas', 'surface', 'sunken', 'header', ...softFills], 'the four grounds and every soft fill of the front matter');
  const inkOnAny = rows.find((row) => row.foreground === 'ink' && row.lowest);
  assert.deepEqual(inkOnAny.backgrounds, GROUNDS);
  assert.ok(rows.some((row) => row.foreground === 'brand-orange' && row.backgrounds[0] === 'header'), 'the wordmark on the header');
  assert.ok(rows.some((row) => row.foreground === 'surface' && row.backgrounds[0] === 'ink'), 'a pairing read as foreground on background');
});

test('contrast: every pairing of both tables meets its floor in light and dark, and the tables print what the colors give', () => {
  assert.deepEqual(contrastFindings(design), []);
});

test('contrast: the two pairings nearest their floors are 3.06 and 4.61 in dark mode', () => {
  const colors = Object.fromEntries(parseFrontMatter(design).colors);
  assert.ok(Math.abs(ratio(colors['line-strong-dark'], colors['neutral-soft-dark']) - 3.06) <= 0.01);
  assert.ok(Math.abs(ratio(colors['orange-ink-dark'], colors['action-soft-dark']) - 4.61) <= 0.01);
});

test('contrast: a token moved below its floor fails naming the pair and the mode', (t) => {
  const root = makeRoot();
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  edit(path.join(root, DESIGN_PATH), "line-strong-dark: '#6E859B'", "line-strong-dark: '#5E7389'");
  const findings = contrastFindings(fs.readFileSync(path.join(root, DESIGN_PATH), 'utf8'));
  assert.ok(findings.some((finding) => /^line-strong on neutral-soft, dark: 2\.\d\d is under 3$/.test(finding)), findings.join('\n'));
  assert.ok(findings.some((finding) => finding.startsWith('line-strong on surface, dark')), 'every pairing that uses the token is named');
});

test('contrast: a printed ratio that the colors do not give fails', () => {
  const findings = contrastFindings(design.replace('| `on-action` on `action` | 6.41 | 7.80 |', '| `on-action` on `action` | 6.41 | 7.50 |'));
  assert.equal(findings.length, 1, findings.join('\n'));
  assert.match(findings[0], /^on-action on action, dark: DESIGN\.md prints 7\.5 and the colors give 7\.80$/);
});
