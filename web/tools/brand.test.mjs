// The brand files, the fonts, the favicon and the type classes of the screen's stylesheets against their sources.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

import { bitmap48, buildFromLogo, buildIco, readIco } from './favicon.mjs';
import { DESIGN_PATH, parseFrontMatter } from './gen-tokens.mjs';
import { realRoot, realWeb } from './fixture.mjs';

const MOCKUP_FONTS = '_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/mockups/fonts';
const read = (...parts) => fs.readFileSync(path.join(...parts));
const text = (...parts) => fs.readFileSync(path.join(...parts), 'utf8');
const design = text(realRoot, DESIGN_PATH);

test('brand: every logo and font file of web/public/ is a byte copy of its source', () => {
  const copies = [
    ...['OcuDocket-Mark-light.png', 'OcuDocket-Mark-dark.png', 'apple-touch-icon.png', 'favicon-32.png', 'favicon-16.png'].map((name) => [name, path.join('logo', 'web', name)]),
    ...['Inter-Regular.woff2', 'Inter-SemiBold.woff2', 'Montserrat-Bold.woff2'].map((name) => [`fonts/${name}`, path.join(MOCKUP_FONTS, name)]),
  ];
  for (const [served, source] of copies) {
    assert.ok(read(realWeb, 'public', served).equals(read(realRoot, source)), `${served} differs from ${source}`);
  }
});

test('brand: web/public holds exactly the two marks, the touch icon, the three favicon files and the fonts folder', () => {
  assert.deepEqual(fs.readdirSync(path.join(realWeb, 'public')).sort(), ['OcuDocket-Mark-dark.png', 'OcuDocket-Mark-light.png', 'apple-touch-icon.png', 'favicon-16.png', 'favicon-32.png', 'favicon.ico', 'fonts']);
});

test('brand: web/public/fonts holds exactly the three faces and the two license texts, and each license text is its family\'s OFL', () => {
  assert.deepEqual(fs.readdirSync(path.join(realWeb, 'public', 'fonts')).sort(), ['Inter-Regular.woff2', 'Inter-SemiBold.woff2', 'Montserrat-Bold.woff2', 'OFL-Inter.txt', 'OFL-Montserrat.txt']);
  for (const family of ['Inter', 'Montserrat']) {
    const license = text(realWeb, 'public', 'fonts', `OFL-${family}.txt`);
    assert.match(license, /SIL OPEN FONT LICENSE Version 1\.1/i, family);
    assert.match(license, new RegExp(`^Copyright .*The ${family} Project Authors`), `OFL-${family}.txt names the ${family} authors`);
  }
});

test('favicon: web/public/favicon.ico is the fresh build of tools/favicon.mjs', () => {
  assert.ok(read(realWeb, 'public', 'favicon.ico').equals(buildFromLogo(realRoot)), 'run `node tools/favicon.mjs` and commit its output');
});

test('favicon: three complete frames, 16 and 32 the two PNGs and 48 the original bitmap with a full mask', () => {
  const ico = read(realWeb, 'public', 'favicon.ico');
  const frames = readIco(ico);
  assert.deepEqual(frames.map((frame) => [frame.width, frame.height]), [[16, 16], [32, 32], [48, 48]]);
  for (const [index, side] of [[0, 16], [1, 32]]) {
    const png = frames[index].bytes;
    assert.deepEqual([...png.subarray(0, 8)], [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a], `frame ${side} is a PNG`);
    assert.deepEqual([png.readUInt32BE(16), png.readUInt32BE(20)], [side, side], `frame ${side}'s IHDR`);
    assert.ok(png.equals(read(realRoot, 'logo', 'web', `favicon-${side}.png`)), `frame ${side} is favicon-${side}.png`);
  }
  const bmp = frames[2].bytes;
  assert.equal(bmp.length, 40 + 48 * 48 * 3 + 384, 'the 48 frame: header, pixels and a 384-byte mask');
  assert.deepEqual([bmp.readUInt32LE(0), bmp.readInt32LE(4), bmp.readInt32LE(8), bmp.readUInt16LE(14)], [40, 48, 96, 24]);
  assert.ok(bmp.subarray(40 + 48 * 48 * 3).every((byte) => byte === 0), 'every mask bit is zero: opaque');
  const original = readIco(read(realRoot, 'logo', 'web', 'favicon.ico')).find((frame) => frame.width === 48);
  assert.ok(bmp.subarray(0, 40 + 48 * 48 * 3).equals(original.bytes.subarray(0, 40 + 48 * 48 * 3)), 'the pixels are the original file\'s');
  assert.ok(frames[2].bytes.equals(bitmap48(read(realRoot, 'logo', 'web', 'favicon.ico'))));
});

test('favicon: the file the logo folder holds is not the one served, and a PNG of the wrong size is refused', () => {
  assert.ok(!read(realWeb, 'public', 'favicon.ico').equals(read(realRoot, 'logo', 'web', 'favicon.ico')));
  const png16 = read(realRoot, 'logo', 'web', 'favicon-16.png');
  const png32 = read(realRoot, 'logo', 'web', 'favicon-32.png');
  const original = read(realRoot, 'logo', 'web', 'favicon.ico');
  assert.throws(() => buildIco(png32, png16, original), /a PNG for frame 16 is 32 by 32/);
});

test('type: the stacks of src/styles/type.css are DESIGN.md\'s three bullets', () => {
  const css = text(realWeb, 'src', 'styles', 'type.css');
  for (const [label, property] of [['Inter', '--font-inter'], ['Montserrat', '--font-montserrat'], ['Monospace', '--font-mono']]) {
    const bullet = new RegExp(`^- ${label}: \`(.+)\`$`, 'm').exec(design);
    assert.ok(bullet, `DESIGN.md has the ${label} stack`);
    const declared = new RegExp(`${property}: ([^;]+);`).exec(css);
    assert.ok(declared, `type.css declares ${property}`);
    assert.equal(declared[1], bullet[1], property);
  }
});

test('type: each type-<token> rule reads that token\'s custom properties and the stack of its family', () => {
  const css = text(realWeb, 'src', 'styles', 'type.css');
  const tokens = parseFrontMatter(design).typography;
  assert.equal(tokens.length, 10);
  const stackOf = { Montserrat: '--font-montserrat', Inter: '--font-inter', 'ui-monospace': '--font-mono' };
  for (const [token, fields] of tokens) {
    const rule = new RegExp(`^\\.type-${token} \\{\\n([^}]*)\\}`, 'm').exec(css);
    assert.ok(rule, `type.css has .type-${token}`);
    const declarations = Object.fromEntries(rule[1].split(';').map((line) => line.trim()).filter(Boolean).map((line) => line.split(/:\s*/)));
    const expected = {
      'font-family': `var(${stackOf[fields.fontFamily]})`,
      'font-size': `var(--type-${token}-font-size)`,
      'font-weight': `var(--type-${token}-font-weight)`,
      'line-height': `var(--type-${token}-line-height)`,
      'letter-spacing': fields.letterSpacing ? `var(--type-${token}-letter-spacing)` : 'normal',
      ...(token.startsWith('figure') ? { 'font-variant-numeric': 'tabular-nums' } : {}),
    };
    assert.deepEqual(declarations, expected, `.type-${token}`);
  }
  assert.equal([...css.matchAll(/^\.type-[\w-]+ \{/gm)].length, tokens.length, 'no class beyond the front matter\'s tokens');
});

test('look: the stylesheets are listed in order in angular.json and the fonts are served by their URL under the base', () => {
  const build = JSON.parse(text(realWeb, 'angular.json')).projects.ocudocket.architect.build;
  assert.deepEqual(build.options.styles, ['src/generated/tokens.css', 'src/styles/fonts.css', 'src/styles/type.css', 'src/styles/base.css', 'src/styles/print.css']);
  assert.deepEqual(build.options.assets, [{ glob: '**/*', input: 'public' }]);
  assert.equal(build.configurations.production.optimization.styles.inlineCritical, false, 'no inlined critical CSS and no inline script in index.html');
  const fonts = text(realWeb, 'src', 'styles', 'fonts.css');
  const base = build.options.baseHref;
  assert.match(base, /^\/.*\/$/, 'baseHref is a root-relative folder');
  assert.deepEqual([...fonts.matchAll(/url\('([^']+)'\)/g)].map((match) => match[1]), ['Inter-Regular.woff2', 'Inter-SemiBold.woff2', 'Montserrat-Bold.woff2'].map((file) => `${base}fonts/${file}`));
  assert.deepEqual([...fonts.matchAll(/font-display: (\w+);/g)].map((match) => match[1]), ['swap', 'swap', 'block']);
});

// (QA, Story 1.5) A font or image is a byte copy of its source only if git never converts it: .gitattributes marks each served binary kind.
test('brand (QA): .gitattributes marks the served fonts, marks and favicon binary, so git never converts a byte', () => {
  const served = ['fonts/Inter-Regular.woff2', 'fonts/Inter-SemiBold.woff2', 'fonts/Montserrat-Bold.woff2', 'OcuDocket-Mark-light.png', 'OcuDocket-Mark-dark.png', 'apple-touch-icon.png', 'favicon-32.png', 'favicon-16.png', 'favicon.ico'].map((name) => `web/public/${name}`);
  const result = spawnSync('git', ['check-attr', 'binary', 'text', '--', ...served], { cwd: realRoot, encoding: 'utf8' });
  assert.equal(result.status, 0, result.stderr);
  const attributes = Object.fromEntries(result.stdout.trim().split('\n').map((line) => {
    const [file, name, value] = line.split(': ');
    return [`${file}|${name}`, value];
  }));
  for (const file of served) {
    assert.equal(attributes[`${file}|binary`], 'set', `${file} is marked binary`);
    assert.equal(attributes[`${file}|text`], 'unset', `${file} is not converted as text`);
  }
});
