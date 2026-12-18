// Tests of the five generators and of --check, on fixtures made in temporary folders that each test removes.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

import { jsonAscii, runCi } from './common.mjs';
import { apiSource, generateApi } from './gen-api.mjs';
import { areasSource } from './gen-areas.mjs';
import { examplesSource, exampleParts, generateExamples } from './gen-examples.mjs';
import { generateStrings } from './gen-strings.mjs';
import { DESIGN_PATH, cssRgb, generateTokens, modeColors, parseFrontMatter, tokensCss } from './gen-tokens.mjs';
import { drift } from './generate.mjs';
import { edit, makeRoot, makeWeb, put, realRoot } from './fixture.mjs';

const design = fs.readFileSync(path.join(realRoot, DESIGN_PATH), 'utf8');

/** Removes the folders when the test ends. */
function cleanup(t, ...folders) {
  t.after(() => folders.forEach((folder) => fs.rmSync(folder, { recursive: true, force: true })));
}

function runGenerate(web, root, ...args) {
  return spawnSync('node', [path.join(web, 'tools', 'generate.mjs'), ...args], { encoding: 'utf8', env: { ...process.env, OCD_ROOT: root } });
}

test('tokens: one custom property per color, size and typography field', () => {
  const css = tokensCss(design);
  assert.match(css, /--colors-canvas: #F3F6F9;/);
  assert.match(css, /--colors-scrim: #10284066;/, 'an 8-digit hex is kept');
  assert.match(css, /--colors-canvas-dark: #0D2033;/);
  assert.match(css, /--spacing-2: 0\.125rem;/, 'a quoted numeric key, px to rem');
  assert.match(css, /--spacing-control-border: 0\.09375rem;/);
  assert.match(css, /--spacing-content-max: 70rem;/);
  assert.match(css, /--rounded-full: 624\.9375rem;/);
  assert.match(css, /--type-figure-lg-font-size: 2\.5rem;/);
  assert.match(css, /--type-figure-lg-font-weight: 600;/, 'the weight is a number');
  assert.match(css, /--type-figure-lg-letter-spacing: -0\.01em;/, 'em is kept');
  assert.match(css, /--type-code-font-family: ui-monospace;/, 'the family as given');
  assert.doesNotMatch(css, /--components/);
});

for (const [group, key, line, bad] of [
  ['colors', 'ink', "  ink: '#102840'", 'rgb(1,2,3)'],
  ['colors', 'ink', "  ink: '#102840'", '#FFF'],
  ['colors', 'ink', "  ink: '#102840'", '2rem'],
  ['rounded', 'md', '  md: 8px', 'rgb(1,2,3)'],
  ['rounded', 'md', '  md: 8px', '2rem'],
  ['spacing', 'gutter', '  gutter: 24px', '#FFF'],
  ['spacing', 'gutter', '  gutter: 24px', '2rem'],
  ['typography', 'body', '  body: { fontFamily: Inter, fontSize: 18px,', '2rem'],
]) {
  test(`tokens: ${bad} in ${group}.${key} fails naming the group, key and value, and writes nothing`, (t) => {
    const root = makeRoot();
    const web = makeWeb();
    cleanup(t, root, web);
    const file = path.join(root, DESIGN_PATH);
    if (group === 'typography') edit(file, line, line.replace('fontSize: 18px', `fontSize: ${bad}`));
    else edit(file, line, `  ${key}: '${bad}'`);
    assert.throws(() => generateTokens({ root }), (error) => error.message.includes(`${group}`) && error.message.includes(key) && error.message.includes(bad));
    const result = runGenerate(web, root);
    assert.equal(result.status, 1);
    assert.match(result.stderr, new RegExp(`${group}.*${key}`));
    assert.equal(fs.existsSync(path.join(web, 'src', 'generated')), false, 'nothing is written');
  });
}

test('tokens: one mode-switched --color-<key> per color with a -dark twin, light in :root and dark under prefers-color-scheme', () => {
  const css = tokensCss(design);
  const { colors } = parseFrontMatter(design);
  const keys = colors.map(([key]) => key).filter((key) => !key.endsWith('-dark') && !key.startsWith('brand-'));
  assert.equal(keys.length, 24);
  const darkAt = css.indexOf('@media (prefers-color-scheme: dark)');
  assert.ok(darkAt > 0, 'the dark block exists');
  const light = css.slice(css.indexOf('color-scheme: light dark;'), darkAt);
  const dark = css.slice(darkAt);
  assert.match(css, /:root \{\n {2}color-scheme: light dark;/);
  assert.deepEqual([...light.matchAll(/--color-([\w-]+): var\(--colors-([\w-]+)\);/g)].map((m) => [m[1], m[2]]), keys.map((key) => [key, key]));
  assert.deepEqual([...dark.matchAll(/--color-([\w-]+): var\(--colors-([\w-]+)\);/g)].map((m) => [m[1], m[2]]), keys.map((key) => [key, `${key}-dark`]));
  assert.doesNotMatch(css, /--color-brand/, 'a brand color has no mode property');
  assert.match(css, /--colors-brand-orange: #E04B2D;/, 'the raw lines stay');
  assert.match(css, /--colors-canvas: #F3F6F9;/);
});

for (const [name, from, to, expected] of [
  ['a color without its -dark twin', "  neutral-soft-dark: '#213A52'\n", '', /colors\.neutral-soft: has no neutral-soft-dark twin/],
  ['a -dark color without its base', "  scrim: '#10284066'\n", '', /colors\.scrim-dark: has no light color named scrim/],
]) {
  test(`tokens: ${name} fails naming the key, and writes nothing`, (t) => {
    const root = makeRoot();
    const web = makeWeb();
    cleanup(t, root, web);
    edit(path.join(root, DESIGN_PATH), from, to);
    assert.throws(() => generateTokens({ root }), expected);
    const result = runGenerate(web, root);
    assert.equal(result.status, 1);
    assert.match(result.stderr, expected);
    assert.equal(fs.existsSync(path.join(web, 'src', 'generated')), false, 'nothing is written');
  });
}

test('tokens: modeColors keeps the front matter order and the light and dark values', () => {
  const { keys, light, dark } = modeColors([['a', '#111111'], ['brand-x', '#222222'], ['a-dark', '#333333']]);
  assert.deepEqual(keys, ['a']);
  assert.deepEqual([light.a, dark.a], ['#111111', '#333333']);
});

test('tokens: a component entry changed leaves the output unchanged', (t) => {
  const root = makeRoot();
  cleanup(t, root);
  const before = generateTokens({ root })[0].content;
  const text = fs.readFileSync(path.join(root, DESIGN_PATH), 'utf8');
  const marker = '\ncomponents:\n';
  const at = text.indexOf(marker) + marker.length;
  fs.writeFileSync(path.join(root, DESIGN_PATH), `${text.slice(0, at)}  zz-changed: { backgroundColor: rgb(1,2,3), padding: 2rem }\n${text.slice(at)}`);
  assert.equal(generateTokens({ root })[0].content, before);
});

test('strings: every catalog key with its text, as const, with StringKey', (t) => {
  const root = makeRoot();
  cleanup(t, root);
  const dump = JSON.parse(runCi(root, 'catalogs.py', ['dump', root]));
  const { content } = generateStrings({ root })[0];
  assert.match(content, /\} as const;/);
  assert.match(content, /export type StringKey = keyof typeof strings;/);
  assert.ok(Object.keys(dump).length >= 8);
  for (const [key, text] of Object.entries(dump)) assert.ok(content.includes(`${jsonAscii(key)}: ${jsonAscii(text)},`), key);
});

test('strings: a failing dump fails the generator with its lines', (t) => {
  const root = makeRoot();
  const web = makeWeb();
  cleanup(t, root, web);
  edit(path.join(root, 'src/OcuDocket/Text/Shell.cls'), 'XData Entries', 'XData Other');
  const result = runGenerate(web, root);
  assert.equal(result.status, 1);
  assert.match(result.stderr, /catalogs\.py dump failed/);
  assert.match(result.stderr, /Entries/);
});

test('api: one type per schema and one client method per operationId', (t) => {
  const root = makeRoot();
  cleanup(t, root);
  const { content } = generateApi({ root })[0];
  for (const type of ['Envelope', 'Error', 'ErrorCode', 'Figure', 'Instant', 'StatusPayload', 'TokenPair', 'FeedHealth', 'FeedErrorType']) assert.match(content, new RegExp(`export type ${type} = `));
  const methods = ['getStatus', 'login', 'refresh', 'logout', 'listKpis', 'listKpiTaskChecks', 'getNextExpiringLot', 'getNextExpiringTaskCheck', 'getHumidity', 'getHumidityTaskCheck'];
  const step2a = ['listDecisions', 'getDecision', 'getDecisionRows', 'approveDecision', 'getStrip', 'getJobRows', 'confirmJob', 'listLogEntries', 'listSettings', 'changeMinimumDays'];
  const healthView = ['getFeeds'];
  for (const method of [...methods, ...step2a, ...healthView]) assert.match(content, new RegExp(`\\n  ${method}\\(`));
  assert.equal((content.match(/\n {2}\w+\([^)]*\): Promise</g) ?? []).length, 21);
  assert.match(content, /approveDecision\(uid: string, body: ApproveRequest\): Promise<Envelope & \{ data: PressAnswer \}>/, 'Approve takes the uid and its body and answers the press answer');
  assert.match(content, /changeMinimumDays\(body: MinimumDaysChange\): Promise<Envelope & \{ data: PressAnswer \}>/, 'the minimum days change takes its body and answers the press answer');
  assert.match(content, /export class ApiClient/);
  assert.match(content, /getNextExpiringLot\(query: \{ "part": string; "asOf"\?: string; "minimumDays"\?: number \}\): Promise<Envelope & \{ data: NextExpiringLot \}>/, 'the lot call takes its part and answers its data');
  assert.match(content, /getNextExpiringTaskCheck\(\): Promise<Envelope & \{ data: TaskCheck \}>/, 'the lot task check answers the shared TaskCheck');
  for (const type of ['Kpi', 'KpiRow', 'TaskCheck', 'NextExpiringLot', 'SkippedLot', 'Humidity', 'Warning', 'TwoCounts']) assert.match(content, new RegExp(`export type ${type} = \\{`));
  assert.match(content, /export type NextExpiringLot = \{[^\n]*part: string;/, 'the part is a required field');
  assert.match(content, /login\(body: [^\n]*\n    return this\.send<TokenPair>\(\{ method: "POST", path: `\/ocudocket\/api\/login`, auth: false, body \}\)/);
  assert.match(content, /logout\(\)[^\n]*\n    return this\.send<void>\(\{ method: "POST", path: `\/ocudocket\/api\/logout`, auth: true \}\)/);
  assert.match(content, /refresh\(body: [^\n]*\n    return this\.send<TokenPair>\(\{ method: "POST", path: `\/ocudocket\/api\/refresh`, auth: false, body \}\)/);
  assert.match(content, /getStatus\(\)[^\n]*\n    return this\.send<[^\n]*\(\{ method: "GET", path: `\/ocudocket\/api\/v1\/status`, auth: true \}\)/);
  assert.match(content, /getStatus\(\): Promise<Envelope & \{ data: StatusPayload \}>/, 'the status answer always holds its data');
});

test('api: a construct it does not handle fails naming the JSON pointer', () => {
  const bundle = { paths: {}, components: { schemas: { Odd: { type: 'object', properties: { a: { not: { type: 'string' } } } } } } };
  assert.throws(() => apiSource(bundle), /#\/components\/schemas\/Odd\/properties\/a\/not/);
  const external = { paths: {}, components: { schemas: { Far: { $ref: 'other.json#/x' } } } };
  assert.throws(() => apiSource(external), /#\/components\/schemas\/Far\/\$ref/);
});

test('api: path, query and header parameters and a request body become method arguments', () => {
  const bundle = {
    servers: [{ url: '/ocudocket/api' }],
    security: [{ token: [] }],
    paths: {
      '/v1/things/{uid}': {
        post: {
          operationId: 'changeThing',
          parameters: [
            { name: 'uid', in: 'path', required: true, schema: { type: 'string' } },
            { name: 'dry', in: 'query', schema: { type: 'boolean' } },
          ],
          requestBody: { content: { 'application/json': { schema: { type: 'object', properties: { n: { type: 'integer' } }, required: ['n'] } } } },
          responses: { 200: { description: 'ok', content: { 'application/json': { schema: { type: 'array', items: { oneOf: [{ type: 'string' }, { type: 'null' }] } } } } } },
        },
      },
    },
    components: { schemas: {} },
  };
  const content = apiSource(bundle);
  assert.match(content, /changeThing\(uid: string, body: \{ n: number \}, query\?: \{ "dry"\?: boolean \}\): Promise<\(string \| null\)\[\]>/);
  assert.match(content, /encodeURIComponent\(uid\)/);
});

test('areas: routes, slots, view entries and guide steps of every folder with an area.ts, in folder-name order', (t) => {
  const web = makeWeb();
  cleanup(t, web);
  const app = path.join(web, 'src', 'app');
  put(path.join(app, 'shell', 'area.ts'), '');
  for (const folder of ['b-area', 'a-area']) put(path.join(app, folder, 'area.ts'), '');
  put(path.join(app, 'a-area', 'routes.ts'), '');
  put(path.join(app, 'b-area', 'guide.ts'), '');
  const source = areasSource(web);
  assert.ok(source.indexOf("'../app/a-area/area'") < source.indexOf("'../app/b-area/area'"));
  assert.match(source, /export const areaRoutes: AreaRoute\[\] = \[\n {2}\.\.\.routesOf\(area0, routes0\),\n\];/);
  assert.match(source, /export const guideSteps: AreaGuideStep\[\] = \[\n {2}guideOf\('b-area', area1, guide1\),\n\];/);
  assert.match(source, /export const homeSlots: HomeSlot\[\] = sortSlots\(/);
  assert.match(source, /export const viewEntries: AreaViewEntry\[\] = sortEntries\(\[\n {2}\.\.\.entriesOf\('a-area', area0\),\n {2}\.\.\.entriesOf\('b-area', area1\),\n\]\);/);
  assert.match(source, /import \{ entriesOf, guideOf, routesOf, slotsOf, sortEntries, sortSlots \} from '\.\.\/app\/shell\/area';/);
  assert.doesNotMatch(source, /\{ (area|routes|guide) as \w+ \} from '\.\.\/app\/shell\//);
});

test('areas: a folder with routes.ts or guide.ts but no area.ts exits 1 naming it', (t) => {
  for (const file of ['routes.ts', 'guide.ts']) {
    const web = makeWeb();
    const root = makeRoot();
    cleanup(t, web, root);
    put(path.join(web, 'src', 'app', 'lonely', file), '');
    const result = runGenerate(web, root);
    assert.equal(result.status, 1, file);
    assert.match(result.stderr, /web\/src\/app\/lonely/, file);
  }
});

test('examples: the part of the one found case of the recorded answers, as const', (t) => {
  const root = makeRoot();
  cleanup(t, root);
  const real = JSON.parse(fs.readFileSync(path.join(realRoot, 'expected', 'supplied', '2026-12-11', 'step-1-engine.json'), 'utf8')).figures['next-expiring.found.part'];
  const { name, content } = generateExamples({ root })[0];
  assert.equal(name, 'examples.ts');
  assert.match(content, /^\/\/ Generated by web\/tools\./);
  assert.ok(content.includes(`export const nextExpiringExample = { part: ${jsonAscii(real)} } as const;`), content);
});

/** Rewrites the found part's line in every recorded file that holds it. */
function rewritePart(files, replacement) {
  for (const file of files) {
    const text = fs.readFileSync(file, 'utf8');
    fs.writeFileSync(file, text.replace(/"next-expiring\.found\.part": "[^"]*"/, replacement));
  }
}

for (const [name, change, message] of [
  ['no file holds the part', (files) => rewritePart(files, '"next-expiring.other.part": "X"'), /no expected\/supplied\/\*\/step-1-engine\.json holds next-expiring\.found\.part/],
  ['two files hold a part', (files, root) => put(path.join(root, 'expected', 'supplied', 'zz-second', 'step-1-engine.json'), '{"figures":{"next-expiring.found.part":"OTHER"}}'), /is in 2 files/],
  ['the value is no text', (files) => rewritePart(files, '"next-expiring.found.part": 7'), /is not text/],
  ['the value is empty', (files) => rewritePart(files, '"next-expiring.found.part": ""'), /is not text/],
  ['a file is not JSON', (files, root) => put(path.join(root, 'expected', 'supplied', 'zz-second', 'step-1-engine.json'), '{'), /is not JSON/],
]) {
  test(`examples: ${name}, so the generator fails and names the cause`, (t) => {
    const root = makeRoot();
    cleanup(t, root);
    const folder = path.join(root, 'expected', 'supplied');
    const files = fs.readdirSync(folder).map((day) => path.join(folder, day, 'step-1-engine.json')).filter((file) => fs.existsSync(file));
    change(files, root);
    assert.throws(() => examplesSource(root), (error) => message.test(error.message));
  });
}

test('examples: no file of web/src outside src/generated, and no browser spec, states the example\'s part or its lot uid (AD-21)', () => {
  const found = exampleParts(realRoot);
  assert.equal(found.length, 1, 'one found case');
  const stated = [found[0].part, found[0].figures['next-expiring.found.uid']];
  assert.ok(stated.every((text) => typeof text === 'string' && text !== ''), 'the part and the uid are text');
  const escape = (text) => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const words = stated.map((text) => new RegExp(`(?<![\\w-])${escape(text)}(?![\\w-])`));
  const generated = path.join(realRoot, 'web', 'src', 'generated');
  const stating = [];
  const walk = (folder) => {
    for (const entry of fs.readdirSync(folder, { withFileTypes: true })) {
      const file = path.join(folder, entry.name);
      if (entry.isDirectory()) {
        if (file !== generated) walk(file);
      } else if (/\.(ts|html|css|json)$/.test(entry.name)) {
        const text = fs.readFileSync(file, 'utf8');
        stating.push(...words.filter((word) => word.test(text)).map((word) => `${path.relative(realRoot, file)}: ${word.source}`));
      }
    }
  };
  walk(path.join(realRoot, 'web', 'src'));
  walk(path.join(realRoot, 'web', 'browser'));
  assert.deepEqual(stating, []);
});

test('drift: an output that differs from a fresh run exits 1 naming the file', (t) => {
  const web = makeWeb();
  const root = makeRoot();
  cleanup(t, web, root);
  assert.equal(runGenerate(web, root).status, 0);
  const current = runGenerate(web, root, '--check');
  assert.equal(current.status, 0, current.stderr);
  edit(path.join(root, DESIGN_PATH), "  ink: '#102840'", "  ink: '#102841'");
  const result = runGenerate(web, root, '--check');
  assert.equal(result.status, 1);
  assert.match(result.stderr, /src\/generated\/tokens\.css/);
  assert.doesNotMatch(result.stderr, /strings\.ts/);
  assert.deepEqual(drift({ webDir: web, root }), ['src/generated/tokens.css']);
  fs.rmSync(path.join(web, 'src', 'generated', 'strings.ts'));
  assert.deepEqual(drift({ webDir: web, root }), ['src/generated/tokens.css', 'src/generated/strings.ts']);
});

test('tokens: cssRgb writes a #RRGGBB color as the text of a computed color', () => {
  assert.equal(cssRgb('#102840'), 'rgb(16, 40, 64)');
  assert.equal(cssRgb('#FFFFFF'), 'rgb(255, 255, 255)');
});
