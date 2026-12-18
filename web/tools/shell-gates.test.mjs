// Story 1.6 (QA): the lint as a command, the gallery's static server, and the gallery's separation from the production build.
// Each test makes its own temporary folders and removes them; none depends on another test or on a build output.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { test } from 'node:test';

import { put, realRoot, realWeb, tempFolder } from './fixture.mjs';
import { serveDist } from './serve-dist.mjs';

function cleanup(t, ...folders) {
  t.after(() => folders.forEach((folder) => fs.rmSync(folder, { recursive: true, force: true })));
}

const LINT = path.join(realWeb, 'tools', 'lint-screen.mjs');

function lint(web) {
  return spawnSync(process.execPath, [LINT, web], { encoding: 'utf8' });
}

// ---- the lint as a command: "lint exits 1 naming the file and line" ------------------------------------------------------------

test('lint command: a clean web folder exits 0 and says the look held, with no finding on stderr', (t) => {
  const web = tempFolder('ocd-gate-clean');
  cleanup(t, web);
  put(path.join(web, 'src', 'app', 'x', 'x.component.css'), '.a { color: var(--color-ink); }\n');
  const run = lint(web);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, '');
  assert.match(run.stdout, /one date and time formatter/);
});

for (const [name, file, text, line, expected] of [
  ['toLocaleTimeString( in a component', 'src/app/x/x.component.ts', "const a = 1;\nconst b = new Date().toLocaleTimeString();\n", 2, /a date or time formatted outside src\/app\/shell\/clock-time\.ts/],
  ['Intl.DateTimeFormat in a service', 'src/app/x/x.service.ts', "// one\n// two\nexport const f = new Intl.DateTimeFormat('en-US');\n", 3, /a date or time formatted outside/],
  ['a date pipe in a template', 'src/app/x/x.component.html', '<p>{{ a }}</p>\n<p>{{ b | date }}</p>\n', 2, /a date pipe/],
  ['text-overflow: ellipsis in a stylesheet', 'src/app/x/x.component.css', '.a { color: var(--color-ink); }\n.b { text-overflow: ellipsis; }\n', 2, /text-overflow: ellipsis/],
  ['overflow: scroll in a stylesheet', 'src/app/x/x.component.css', '.a {\n  overflow: scroll;\n}\n', 2, /overflow auto or scroll/],
  ['(mouseenter) in a template', 'src/app/x/x.component.html', '<p>{{ a }}</p>\n<button (mouseenter)="go()"></button>\n', 2, /a hover or gesture listener in a template/],
  ['addEventListener of wheel in a .ts', 'src/app/x/x.component.ts', "const a = 1;\nelement.addEventListener('wheel', go);\n", 2, /a hover or gesture listener/],
  ['a status === 401 outside the shell', 'src/app/x/x.service.ts', "const a = 1;\nif (error.status === 401) {}\n", 2, /a 401 literal/],
  ['sessionStorage outside the shell', 'src/app/x/x.service.ts', "const a = 1;\nconst t = sessionStorage.getItem('k');\n", 2, /sessionStorage; src\/app\/shell\/ alone keeps the session/],
]) {
  test(`lint command: ${name} exits 1 and names the file and line`, (t) => {
    const web = tempFolder('ocd-gate-bad');
    cleanup(t, web);
    put(path.join(web, file), text);
    const run = lint(web);
    assert.equal(run.status, 1, run.stdout + run.stderr);
    assert.match(run.stderr, new RegExp(`^lint: ${file.replaceAll('/', '\\/').replaceAll('.', '\\.')}:${line}: `, 'm'));
    assert.match(run.stderr, expected);
    assert.doesNotMatch(run.stdout, /one date and time formatter/);
  });
}

test('lint command: the one formatter file may format, and the same text in another file is red', (t) => {
  const web = tempFolder('ocd-gate-formatter');
  cleanup(t, web);
  const text = "export const f = (d: Date) => new Intl.DateTimeFormat('en-US').format(d);\n";
  put(path.join(web, 'src', 'app', 'shell', 'clock-time.ts'), text);
  assert.equal(lint(web).status, 0);
  put(path.join(web, 'src', 'app', 'shell', 'clock-times.ts'), text);
  const run = lint(web);
  assert.equal(run.status, 1);
  assert.match(run.stderr, /src\/app\/shell\/clock-times\.ts:1: a date or time formatted outside/);
  assert.doesNotMatch(run.stderr, /clock-time\.ts:1/);
});

// ---- the gallery's server: serveDist ---------------------------------------------------------------------------------------------

function request(url, pathName, method = 'GET') {
  const base = new URL(url);
  return new Promise((resolve, reject) => {
    const req = http.request({ host: base.hostname, port: base.port, path: pathName, method }, (response) => {
      let body = '';
      response.setEncoding('utf8');
      response.on('data', (chunk) => (body += chunk));
      response.on('end', () => resolve({ status: response.statusCode, type: response.headers['content-type'] ?? '', body }));
    });
    req.on('error', reject);
    req.end();
  });
}

async function served(t) {
  const parent = tempFolder('ocd-gate-serve');
  cleanup(t, parent);
  const folder = path.join(parent, 'dist');
  put(path.join(folder, 'index.html'), '<p>index</p>');
  put(path.join(folder, 'main.js'), 'main();');
  put(path.join(folder, 'styles.css'), 'a{}');
  put(path.join(folder, 'font.woff2'), 'font');
  put(path.join(folder, 'icon.png'), 'png');
  put(path.join(folder, 'favicon.ico'), 'ico');
  put(path.join(folder, 'robots.txt'), 'txt');
  put(path.join(folder, 'sub', 'page.html'), '<p>sub</p>');
  put(path.join(parent, 'secret.txt'), 'outside the folder');
  const server = await serveDist(folder);
  t.after(() => server.close());
  return server;
}

test('serveDist: listens on 127.0.0.1 on a port the system picks, and the address ends with /ocudocket/', async (t) => {
  const [a, b] = [await served(t), await served(t)];
  const [first, second] = [new URL(a.url), new URL(b.url)];
  assert.equal(first.hostname, '127.0.0.1');
  assert.match(first.pathname, /^\/ocudocket\/$/);
  assert.notEqual(first.port, second.port, 'each server takes its own port');
  for (const url of [first, second]) {
    assert.ok(Number(url.port) > 0, url.port);
  }
});

test('serveDist: answers a file under /ocudocket/ with its content type', async (t) => {
  const { url } = await served(t);
  const expected = {
    'main.js': ['text/javascript', 'main();'],
    'styles.css': ['text/css', 'a{}'],
    'font.woff2': ['font/woff2', 'font'],
    'icon.png': ['image/png', 'png'],
    'favicon.ico': ['image/x-icon', 'ico'],
    'robots.txt': ['text/plain', 'txt'],
    'sub/page.html': ['text/html', '<p>sub</p>'],
  };
  for (const [file, [type, body]] of Object.entries(expected)) {
    const answer = await request(url, `/ocudocket/${file}`);
    assert.equal(answer.status, 200, file);
    assert.ok(answer.type.startsWith(type), `${file}: ${answer.type}`);
    assert.equal(answer.body, body, file);
  }
});

test('serveDist: the base path and a missing route answer index.html; a missing file with an extension is a 404', async (t) => {
  const { url } = await served(t);
  for (const route of ['/ocudocket/', '/ocudocket/index.html', '/ocudocket/some/route', '/ocudocket/sub']) {
    const answer = await request(url, route);
    assert.equal(answer.status, 200, route);
    assert.equal(answer.body, '<p>index</p>', route);
    assert.ok(answer.type.startsWith('text/html'), route);
  }
  for (const missing of ['/ocudocket/missing.js', '/ocudocket/sub/missing.woff2', '/ocudocket/gone.css']) {
    assert.equal((await request(url, missing)).status, 404, missing);
  }
});

test('serveDist: anything outside /ocudocket/, any method but GET, and an escape from the folder are a 404', async (t) => {
  const { url } = await served(t);
  for (const outside of ['/', '/index.html', '/ocudocket', '/other/main.js', '/api/x']) {
    const answer = await request(url, outside);
    assert.equal(answer.status, 404, outside);
    assert.doesNotMatch(answer.body, /index/, outside);
  }
  assert.equal((await request(url, '/ocudocket/main.js', 'POST')).status, 404);
  for (const escape of ['/ocudocket/%2e%2e/secret.txt', '/ocudocket/..%2fsecret.txt', '/ocudocket/sub/%2e%2e/%2e%2e/secret.txt', '/ocudocket/%2e%2e%2fsecret.txt']) {
    const answer = await request(url, escape);
    assert.equal(answer.status, 404, escape);
    assert.doesNotMatch(answer.body, /outside the folder/, escape);
  }
});

test('serveDist: close() stops listening', async (t) => {
  const parent = tempFolder('ocd-gate-close');
  cleanup(t, parent);
  put(path.join(parent, 'index.html'), 'x');
  const server = await serveDist(parent);
  assert.equal((await request(server.url, '/ocudocket/')).status, 200);
  await server.close();
  await assert.rejects(request(server.url, '/ocudocket/'));
});

// ---- the gallery stays out of the production build -------------------------------------------------------------------------------

function walk(folder, found = []) {
  for (const entry of fs.readdirSync(folder, { withFileTypes: true })) {
    const full = path.join(folder, entry.name);
    if (entry.isDirectory()) walk(full, found);
    else found.push(full);
  }
  return found;
}

test('gallery separation: no source outside a gallery folder and the specs names the gallery', () => {
  const galleryFolder = path.join(realWeb, 'src', 'app', 'shell', 'gallery') + path.sep;
  const offenders = walk(path.join(realWeb, 'src'))
    .filter((file) => !path.relative(realWeb, file).split(path.sep).includes('gallery') && !file.endsWith('.spec.ts') && !file.endsWith('.d.ts'))
    .filter((file) => /gallery/i.test(fs.readFileSync(file, 'utf8')))
    .map((file) => path.relative(realWeb, file));
  assert.deepEqual(offenders, []);
  assert.ok(fs.existsSync(path.join(galleryFolder, 'main.ts')), 'the gallery entry exists');
});

test('gallery separation: the build options and the production configuration build the screen, only the gallery configuration the gallery', () => {
  const angular = JSON.parse(fs.readFileSync(path.join(realWeb, 'angular.json'), 'utf8'));
  const build = angular.projects[Object.keys(angular.projects)[0]].architect.build;
  assert.equal(build.options.browser, 'src/main.ts');
  assert.doesNotMatch(JSON.stringify(build.options), /gallery/i);
  assert.doesNotMatch(JSON.stringify(build.configurations.production), /gallery/i);
  assert.doesNotMatch(JSON.stringify(build.configurations.development), /gallery/i);
  assert.equal(build.defaultConfiguration, 'production');
  assert.equal(build.configurations.gallery.browser, 'src/app/shell/gallery/main.ts');
  assert.equal(build.configurations.gallery.outputPath.base, 'dist-gallery');
});

test('gallery separation: the gallery output is ignored by git and left out of the test-area copy, and the install tier does not run the gallery spec', () => {
  assert.match(fs.readFileSync(path.join(realRoot, '.gitignore'), 'utf8'), /^web\/dist-gallery\/$/m);
  const script = fs.readFileSync(path.join(realRoot, 'ci', 'tests', 'web.test.sh'), 'utf8');
  assert.match(script, /--exclude=dist-gallery/);
  assert.match(script, /npm run gallery/);
  const install = fs.readFileSync(path.join(realWeb, 'playwright.config.ts'), 'utf8');
  assert.match(install, /testDir:\s*'browser'/);
  const gallery = fs.readFileSync(path.join(realWeb, 'playwright.gallery.config.ts'), 'utf8');
  assert.match(gallery, /testDir:\s*'components'/);
  assert.equal(JSON.parse(fs.readFileSync(path.join(realWeb, 'package.json'), 'utf8')).scripts.gallery.includes('--configuration gallery'), true);
});

test('the install tier\'s browser specs load in a checkout where the generators have not run: no file under web/browser/ imports src/generated', () => {
  const folder = path.join(realWeb, 'browser');
  const specs = fs.readdirSync(folder).filter((name) => name.endsWith('.ts'));
  assert.ok(specs.length > 0);
  for (const name of specs) assert.doesNotMatch(fs.readFileSync(path.join(folder, name), 'utf8'), /from\s+['"][^'"]*src\/generated\//, name);
});
