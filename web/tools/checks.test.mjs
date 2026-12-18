// Tests of the lint and of the license check, on fixtures made in temporary folders that each test removes.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

import { checkLicenses, allowedExpression } from './licenses.mjs';
import { lintScreen, lookFindings, textFindings } from './lint-screen.mjs';
import { put, realRoot, realWeb, tempFolder } from './fixture.mjs';
import { DESIGN_PATH, parseFrontMatter } from './gen-tokens.mjs';

function cleanup(t, ...folders) {
  t.after(() => folders.forEach((folder) => fs.rmSync(folder, { recursive: true, force: true })));
}

test('lint: the screen as committed has no finding', () => {
  assert.deepEqual(lintScreen(realWeb), []);
});

for (const [name, text] of [
  ['fetch(', "const x = fetch('/x');\n"],
  ['XMLHttpRequest', 'new XMLHttpRequest();\n'],
  ['HttpClient', 'inject(HttpClient);\n'],
  ['EventSource', 'new EventSource(url);\n'],
  ['WebSocket', 'new WebSocket(url);\n'],
  ['sendBeacon', 'navigator.sendBeacon(url);\n'],
  ['the API path', "const p = '/ocudocket/api/x';\n"],
]) {
  test(`lint: ${name} outside src/generated/ is a finding with file and line`, (t) => {
    const web = tempFolder('ocd-lint');
    cleanup(t, web);
    put(path.join(web, 'src', 'app', 'x', 'x.ts'), `// one\n${text}`);
    put(path.join(web, 'src', 'generated', 'api.ts'), text);
    const findings = lintScreen(web);
    assert.equal(findings.length, 1, findings.join('\n'));
    assert.match(findings[0], /^src\/app\/x\/x\.ts:2: /);
  });
}

test('lint: literal text in a template is a finding; interpolations, control flow and entities are not', () => {
  assert.equal(textFindings('a.html', '<p>Hello</p>\n').length, 1);
  assert.match(textFindings('a.html', '<div>\n\n  <p>Hello</p>\n</div>')[0], /^a\.html:3: /);
  assert.equal(textFindings('a.html', '<button title="Close" type="button">{{ x }}</button>').length, 1);
  for (const attribute of ['alt', 'placeholder', 'aria-label']) assert.equal(textFindings('a.html', `<img ${attribute}="Words">`).length, 1, attribute);
  assert.match(textFindings('a.html', '<p>\n<button [attr.aria-label]="\'Close\'"></button>')[0], /^a\.html:2: the bound aria-label attribute holds literal text/);
  assert.equal(textFindings('a.html', `<img [title]="ok ? 'Yes' : 'No'">`).length, 1);
  assert.deepEqual(textFindings('a.html', `<b [attr.aria-label]="'shell.failure.try-again' | ocuText" [title]="t()" [alt]="'x' | ocuText: { a: 1 }"></b>`), []);
  assert.deepEqual(textFindings('a.html', "<p>{{ 'shell.failure.try-again' | ocuText }}</p>\n@if (a() && b(c)) {\n  <p [title]=\"t\" title=\"{{ t }}\">&nbsp;{{ x }}</p>\n} @else {\n}\n@for (e of es(); track e.id) {\n<i></i>\n}\n@let y = 1;\n"), []);
});

// The session is the shell's alone: one passing case inside src/app/shell/ and one failing case for each pattern outside it.
for (const [name, text] of [
  ['a 401 literal', 'const refused = 401;\n'],
  ['a status comparison with ===', 'if (error.status === 7) {}\n'],
  ['a status comparison with ==', 'if (error.status==7) {}\n'],
  ['a status comparison with !==', 'if (error.status !== 7) {}\n'],
  ['sessionStorage', "const t = sessionStorage.getItem('k');\n"],
]) {
  test(`lint: ${name} in a .ts outside src/app/shell/ is a finding with file and line, and passes inside it`, (t) => {
    const web = tempFolder('ocd-lint');
    cleanup(t, web);
    put(path.join(web, 'src', 'app', 'shell', 'inside.ts'), `// one\n${text}`);
    put(path.join(web, 'src', 'generated', 'api.ts'), text);
    assert.deepEqual(lintScreen(web), []);
    put(path.join(web, 'src', 'app', 'x', 'x.ts'), `// one\n${text}`);
    put(path.join(web, 'src', 'app', 'x', 'x.spec.ts'), `// one\n${text}`);
    const findings = lintScreen(web);
    assert.equal(findings.length, 2, findings.join('\n'));
    assert.match(findings[0], /^src\/app\/x\/x\.spec\.ts:2: /);
    assert.match(findings[1], /^src\/app\/x\/x\.ts:2: /);
  });
}

test('lint: localStorage in a .ts is a finding with file and line, in the shell too, and passes in a spec file', (t) => {
  const web = tempFolder('ocd-lint');
  cleanup(t, web);
  const text = "// one\nconst t = localStorage.getItem('k');\n";
  put(path.join(web, 'src', 'app', 'shell', 'session.spec.ts'), text);
  assert.deepEqual(lintScreen(web), []);
  put(path.join(web, 'src', 'app', 'shell', 'inside.ts'), text);
  const findings = lintScreen(web);
  assert.equal(findings.length, 1, findings.join('\n'));
  assert.match(findings[0], /^src\/app\/shell\/inside\.ts:2: localStorage/);
});

test('lint: the guide\'s service alone may use localStorage and sessionStorage, its spec sessionStorage, and any other .ts is a finding', (t) => {
  const web = tempFolder('ocd-lint');
  cleanup(t, web);
  const text = "// one\nconst a = localStorage.getItem('k');\nconst b = sessionStorage.getItem('k');\n";
  put(path.join(web, 'src', 'app', 'guide', 'guide-state.ts'), text);
  put(path.join(web, 'src', 'app', 'guide', 'guide.spec.ts'), text);
  assert.deepEqual(lintScreen(web), []);
  put(path.join(web, 'src', 'app', 'guided', 'other.ts'), text);
  put(path.join(web, 'src', 'app', 'guide', 'part1-steps.ts'), text);
  put(path.join(web, 'src', 'app', 'guide', 'gallery', 'harness.spec.ts'), text);
  const findings = lintScreen(web);
  assert.equal(findings.length, 5, findings.join('\n'));
  for (const [file, line, word] of [['guided/other', 2, 'localStorage'], ['guided/other', 3, 'sessionStorage'], ['guide/part1-steps', 2, 'localStorage'], ['guide/part1-steps', 3, 'sessionStorage'], ['guide/gallery/harness.spec', 3, 'sessionStorage']]) {
    assert.ok(findings.some((finding) => finding.startsWith(`src/app/${file}.ts:${line}: ${word}`)), `${file}:${line} ${word}\n${findings.join('\n')}`);
  }
});

test('lint: a .status compared with a string literal is no finding outside the shell', (t) => {
  const web = tempFolder('ocd-lint');
  cleanup(t, web);
  put(path.join(web, 'src', 'app', 'x', 'x.ts'), "if (row.status === 'open' || row.status !== \"closed\" || row.status==`x` || row.status != 'y') {}\n");
  assert.deepEqual(lintScreen(web), []);
});

test('lint: a 401 or a sessionStorage in a comment or in a stylesheet is no finding', (t) => {
  const web = tempFolder('ocd-lint');
  cleanup(t, web);
  put(path.join(web, 'src', 'app', 'x', 'x.ts'), '// a 401 and sessionStorage in a comment\n/* and error.status === 401 here */\nexport const x = 1;\n');
  assert.deepEqual(lintScreen(web), []);
});

test('lint: an inline template is a finding', (t) => {
  const web = tempFolder('ocd-lint');
  cleanup(t, web);
  put(path.join(web, 'src', 'app', 'x', 'x.component.ts'), "@Component({ selector: 'ocu-x', template: '<p></p>' })\nclass X {}\n");
  assert.match(lintScreen(web)[0], /x\.component\.ts:1: an inline template/);
});

// The look rules: for each, one stylesheet (or template) that passes and one that fails, with file and line.
const SHEET = 'src/app/x/x.component.css';
for (const [name, file, good, bad, expected] of [
  ['a hex color', SHEET, 'a { color: var(--color-ink); }\n', 'a {\n  color: #fff;\n}\n', /^src\/app\/x\/x\.component\.css:2: a hex color/],
  ['a hex color in a .ts', 'src/app/x/x.ts', "const c = 'var(--color-ink)';\n", "// one\nconst c = '#1B696A';\n", /x\.ts:2: a hex color/],
  ['a hex color in a .html', 'src/app/x/x.html', '<a href="#/" style="color: var(--color-ink)"></a>\n', '<p style="color: #1B696A"></p>\n', /x\.html:1: a hex color/],
  ['rgb(', SHEET, 'a { color: var(--color-ink); }\n', 'a { color: rgb(1, 2, 3); }\n', /:1: a raw color function/],
  ['hsl(', SHEET, 'a { color: var(--color-ink); }\n', 'a { color: hsl(1, 2%, 3%); }\n', /:1: a raw color function/],
  ['--colors-brand-navy', SHEET, 'a { color: var(--color-ink); }\n', 'a { color: var(--colors-brand-navy); }\n', /a brand reference color is used nowhere/],
  ['--colors-brand-teal', SHEET, 'a { color: var(--color-ink); }\n', 'a { color: var(--colors-brand-teal); }\n', /a brand reference color is used nowhere/],
  ['--colors-brand-offwhite', SHEET, 'a { color: var(--color-ink); }\n', 'a { color: var(--colors-brand-offwhite); }\n', /a brand reference color is used nowhere/],
  ['--colors-brand-orange outside brand.component.css', SHEET, 'a { color: var(--color-orange); }\n', 'a { color: var(--colors-brand-orange); }\n', /used only in src\/app\/shell\/brand\.component\.css/],
  ['the raw --colors-ink', SHEET, 'a { color: var(--color-ink); }\n', 'a { color: var(--colors-ink); }\n', /--colors-ink is the raw color/],
  ['--colors-brand-orange off the Docket rule', 'src/app/shell/brand.component.css', '.docket { color: var(--colors-brand-orange); }\n', '.ocu { color: var(--colors-brand-orange); }\n', /outside the wordmark/],
  ['a px unit', SHEET, 'a { padding: var(--spacing-8); }\n', 'a {\n  padding: 8px;\n}\n', /:2: a px unit/],
  ['a fractional px unit', SHEET, 'a { padding: var(--spacing-8); }\n', 'a { padding: 0.5px; }\n', /a px unit/],
  ['height: var(--spacing-touch-min)', SHEET, 'a { min-height: var(--spacing-touch-min); }\n', 'a { height: var(--spacing-touch-min); }\n', /a bar, row, pill or control height is a min-height/],
  ['height: var(--spacing-header-height)', SHEET, 'a { min-height: var(--spacing-header-height); }\n', 'a { height: var(--spacing-header-height); }\n', /min-height/],
  ['height: var(--spacing-control-lg)', SHEET, 'a { min-height: var(--spacing-control-lg); }\n', 'a { height: var(--spacing-control-lg); }\n', /min-height/],
  ['a box-shadow in another color', SHEET, 'a { box-shadow: 0 0 var(--spacing-4) var(--color-shadow); }\n', 'a { box-shadow: 0 var(--spacing-hairline) var(--spacing-2) var(--color-ink); }\n', /a box-shadow; only one layer in var\(--color-shadow\)/],
  ['a text-shadow', SHEET, 'a { color: var(--color-ink); }\n', 'a { text-shadow: 0 0 var(--color-ink); }\n', /a text-shadow/],
  ['a filter', SHEET, 'a { color: var(--color-ink); }\n', 'a { filter: none; }\n', /a filter/],
  ['a backdrop-filter', SHEET, 'a { color: var(--color-ink); }\n', 'a { backdrop-filter: none; }\n', /a filter/],
  ['blur(', SHEET, 'a { color: var(--color-ink); }\n', 'a { width: calc(1rem); background: blur(2rem); }\n', /blur\(/],
  ['a gradient', SHEET, 'a { color: var(--color-ink); }\n', 'a { background: linear-gradient(red, blue); }\n', /a gradient/],
  ['a :hover rule setting transform', SHEET, 'a:hover { background-color: var(--color-action-soft); border-color: var(--color-action); }\n', 'a:hover { transform: none; }\n', /a :hover or :active rule sets transform/],
  ['a :hover rule setting color', SHEET, 'a:hover { background-color: var(--color-action-soft); }\n', 'a:hover {\n  background-color: var(--color-action-soft);\n  color: var(--color-ink);\n}\n', /:3: a :hover or :active rule sets color/],
  ['an :active rule setting color inside @media', SHEET, '@media (hover: hover) { a:active { border-color: var(--color-action); } }\n', '@media (hover: hover) { a:active { color: var(--color-ink); } }\n', /sets color/],
  ['data-theme', 'src/app/x/x.html', '<p></p>\n', '<p data-theme="dark"></p>\n', /a leftover of the mockups/],
  ['theme-control', SHEET, 'a { color: var(--color-ink); }\n', '.theme-control { color: var(--color-ink); }\n', /a leftover of the mockups/],
  ['the mockups stylesheet', 'src/app/x/x.ts', 'const a = 1;\n', "const sheet = 'ocudocket.css';\n", /a leftover of the mockups/],
  ['a dotted underline', SHEET, 'a { text-decoration: underline solid; }\n', 'a { text-decoration: underline dotted; }\n', /a text-decoration style other than solid/],
  ['an inline styles:', 'src/app/x/x.component.ts', "@Component({ styleUrl: './x.component.css' })\n", "@Component({ styles: ':host{}' })\n", /an inline `styles:`/],
  ['innerHTML', 'src/app/x/x.component.ts', "el.textContent = 'x';\n", "el.innerHTML = '<b></b>';\n", /innerHTML or a DomSanitizer bypass/],
  ['a DomSanitizer bypass', 'src/app/x/x.component.ts', 'const a = 1;\n', 'sanitizer.bypassSecurityTrustHtml(x);\n', /innerHTML or a DomSanitizer bypass/],
  ['outerHTML', 'src/app/x/x.component.ts', "el.textContent = 'x';\n", "el.outerHTML = '<b></b>';\n", /innerHTML or a DomSanitizer bypass/],
  ['insertAdjacentHTML', 'src/app/x/x.component.ts', "el.textContent = 'x';\n", "el.insertAdjacentHTML('beforeend', x);\n", /innerHTML or a DomSanitizer bypass/],
  ['--colors-brand-orange in a look-alike brand stylesheet', 'src/app/x/sub-brand.component.css', '.x { color: var(--color-ink); }\n', '.docket { color: var(--colors-brand-orange); }\n', /used only in src\/app\/shell\/brand\.component\.css/],
  ['--colors-brand-orange in a selector list holding .docket', 'src/app/shell/brand.component.css', '.docket { color: var(--colors-brand-orange); }\n', '.ocu, .docket { color: var(--colors-brand-orange); }\n', /outside the wordmark/],
  ['--colors-brand-orange in a look-alike .docket class', 'src/app/shell/brand.component.css', '.docket { color: var(--colors-brand-orange); }\n', '.docket-banner { color: var(--colors-brand-orange); }\n', /outside the wordmark/],
  ['an upper-case PX unit', SHEET, 'a { padding: var(--spacing-8); }\n', 'a { padding: 8PX; }\n', /a px unit/],
  ['a pt unit', SHEET, 'a { padding: var(--spacing-8); }\n', 'a { padding: 6pt; }\n', /an absolute unit/],
  ['block-size: var(--spacing-touch-min)', SHEET, 'a { min-block-size: var(--spacing-touch-min); }\n', 'a { block-size: var(--spacing-touch-min); }\n', /a bar, row, pill or control height is a min-height/],
  ['height: calc(var(--spacing-control-lg))', SHEET, 'a { min-height: calc(var(--spacing-control-lg)); }\n', 'a { height: calc(var( --spacing-control-lg)); }\n', /a bar, row, pill or control height is a min-height/],
  ['a two-layer box-shadow', SHEET, 'a { box-shadow: 0 var(--spacing-12) var(--spacing-32) var(--color-shadow); }\n', 'a { box-shadow: 0 0 0 var(--spacing-4) var(--color-focus), 0 0 var(--spacing-2) var(--color-shadow); }\n', /only one layer in var\(--color-shadow\)/],
  ['a -webkit-box-shadow', SHEET, 'a { color: var(--color-ink); }\n', 'a { -webkit-box-shadow: 0 0 var(--spacing-2) var(--color-ink); }\n', /a box-shadow/],
  ['a -webkit-filter', SHEET, 'a { color: var(--color-ink); }\n', 'a { -webkit-filter: none; }\n', /a filter/],
  ['a lucide import outside ocu-icon', 'src/app/x/x.component.ts', "import { Component } from '@angular/core';\n", "import { Bell } from 'lucide';\n", /lucide imported outside ocu-icon/],
  ['text-overflow: ellipsis', SHEET, 'a { text-overflow: clip; }\n', 'a { text-overflow: ellipsis; }\n', /text-overflow: ellipsis; long text wraps/],
  ['line-clamp', SHEET, 'a { color: var(--color-ink); }\n', 'a { line-clamp: 2; }\n', /line-clamp; long text wraps/],
  ['-webkit-line-clamp', SHEET, 'a { color: var(--color-ink); }\n', 'a { -webkit-line-clamp: 2; }\n', /line-clamp; long text wraps/],
  ['overflow: auto', SHEET, 'a { overflow: hidden; }\n', 'a { overflow: auto; }\n', /overflow auto or scroll/],
  ['overflow-x: scroll', SHEET, 'a { overflow-x: visible; }\n', 'a { overflow-x: scroll; }\n', /overflow auto or scroll/],
  ['overflow-y: auto', SHEET, 'a { overflow-y: clip; }\n', 'a { overflow-y: auto; }\n', /overflow auto or scroll/],
  ['overflow: overlay', SHEET, 'a { overflow: visible; }\n', 'a { overflow: overlay; }\n', /overflow auto or scroll/],
  ['overflow-block: auto', SHEET, 'a { overflow-wrap: anywhere; }\n', 'a { overflow-block: auto; }\n', /overflow auto or scroll/],
  ['on-mouseenter in a template', 'src/app/x/x.component.html', '<button on-click="a()"></button>\n', '<button on-mouseenter="a()"></button>\n', /a hover or gesture listener in a template/],
  ['a listen( of mouseenter', 'src/app/x/x.component.ts', "this.renderer.listen(el, 'click', go);\n", "this.renderer.listen(el, 'mouseenter', go);\n", /a hover or gesture listener;/],
  ['a fromEvent( of wheel', 'src/app/x/x.component.ts', "fromEvent(el, 'click');\n", "fromEvent(el, 'wheel');\n", /a hover or gesture listener;/],
  ['an onmouseover property', 'src/app/x/x.component.ts', 'el.onclick = go;\n', 'el.onmouseover = go;\n', /a hover or gesture listener;/],
  ['(mouseenter) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (mouseenter)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(dblclick) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (dblclick)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(touchstart) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (touchstart)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(dragstart) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (dragstart)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(contextmenu) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (contextmenu)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(mouseleave) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (mouseleave)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(mouseout) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (mouseout)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(pointerenter) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (pointerenter)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(pointerover) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (pointerover)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(pointerleave) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (pointerleave)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(drop) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (drop)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(wheel) in a template', 'src/app/x/x.component.html', '<button (click)="a()"></button>\n', '<button (wheel)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['(document:mouseover) in a template', 'src/app/x/x.component.html', '<button (document:click)="a()"></button>\n', '<button (document:mouseover)="a()"></button>\n', /a hover or gesture listener in a template/],
  ['@HostListener of mouseenter', 'src/app/x/x.component.ts', "@HostListener('click')\nonClick() {}\n", "@HostListener('mouseenter')\nonEnter() {}\n", /a hover or gesture listener;/],
  ['addEventListener of touchmove', 'src/app/x/x.component.ts', "element.addEventListener('click', go);\n", "element.addEventListener('touchmove', go);\n", /a hover or gesture listener;/],
  ['a (wheel) host key', 'src/app/x/x.component.ts', "host: { '(click)': 'go()' },\n", "host: { '(wheel)': 'go()' },\n", /a hover or gesture listener;/],
  ['Intl.DateTimeFormat outside clock-time.ts', 'src/app/x/x.component.ts', 'const a = formatInstant(b, c);\n', "const a = new Intl.DateTimeFormat('en-US');\n", /a date or time formatted outside src\/app\/shell\/clock-time\.ts/],
  ['Intl.RelativeTimeFormat outside clock-time.ts', 'src/app/x/x.component.ts', 'const a = 1;\n', "const a = new Intl.RelativeTimeFormat('en');\n", /a date or time formatted outside/],
  ['toLocaleDateString( outside clock-time.ts', 'src/app/x/x.component.ts', 'const a = 1;\n', 'const a = d.toLocaleDateString();\n', /a date or time formatted outside/],
  ['toLocaleString( outside clock-time.ts', 'src/app/x/x.component.ts', 'const a = 1;\n', 'const a = n.toLocaleString();\n', /a date or time formatted outside/],
  ['toLocaleTimeString( outside clock-time.ts', 'src/app/x/x.component.ts', 'const a = 1;\n', 'const a = d.toLocaleTimeString();\n', /a date or time formatted outside/],
  ['toDateString( outside clock-time.ts', 'src/app/x/x.component.ts', 'const a = 1;\n', 'const a = d.toDateString();\n', /a date or time formatted outside/],
  ['toTimeString( outside clock-time.ts', 'src/app/x/x.component.ts', 'const a = 1;\n', 'const a = d.toTimeString();\n', /a date or time formatted outside/],
  ['toUTCString( outside clock-time.ts', 'src/app/x/x.component.ts', 'const a = 1;\n', 'const a = d.toUTCString();\n', /a date or time formatted outside/],
  ['DatePipe outside clock-time.ts', 'src/app/x/x.component.ts', 'const a = 1;\n', "import { DatePipe } from '@angular/common';\n", /a date or time formatted outside/],
  ['formatDate( outside clock-time.ts', 'src/app/x/x.component.ts', 'const a = 1;\n', "const a = formatDate(d, 'x', 'en');\n", /a date or time formatted outside/],
  ['orientation.lock', 'src/app/x/x.ts', "const kind = screen.orientation.type;\n", "screen.orientation.lock('landscape');\n", /orientation\.lock; the screen works in either orientation/],
  ['a date pipe in a template', 'src/app/x/x.component.html', '<p>{{ a || b }}</p>\n', '<p>{{ a | date }}</p>\n', /a date pipe/],
  ['toFixed( in a component', 'src/app/x/x.component.ts', 'const a = kpi.figure.text;\n', 'const a = Number(kpi.figure.value).toFixed(1);\n', /a number formatted on the screen/],
  ['Intl.NumberFormat in a service', 'src/app/x/x.service.ts', 'const a = 1;\n', "const a = new Intl.NumberFormat('en-US');\n", /a number formatted on the screen/],
  ['PercentPipe in a component', 'src/app/x/x.component.ts', 'const a = 1;\n', "import { PercentPipe } from '@angular/common';\n", /a number formatted on the screen/],
  ['a number pipe in a template', 'src/app/x/x.component.html', '<p>{{ a || b }}</p>\n', '<p>{{ a | percent }}</p>\n', /a number formatted in a template/],
  ['toFixed( in a template', 'src/app/x/x.component.html', '<p>{{ kpi.figure.text }}</p>\n', '<p>{{ kpi.share.toFixed(1) }}</p>\n', /a number formatted in a template/],
]) {
  test(`look lint: ${name} is a finding with file and line, and its allowed form is not`, () => {
    assert.deepEqual(lookFindings(file, good), [], 'the allowed form');
    const findings = lookFindings(file, bad);
    assert.equal(findings.length, 1, findings.join('\n'));
    assert.match(findings[0], expected);
    assert.ok(findings[0].startsWith(`${file}:`), findings[0]);
  });
}

test('look lint: comments, a --color- mode property and the generated folder are not findings', (t) => {
  assert.deepEqual(lookFindings(SHEET, '/* #fff rgb( 8px data-theme */\na { color: var(--color-ink); }\n'), []);
  assert.deepEqual(lookFindings('src/app/x/x.ts', '// #fff data-theme\nconst a = "https://x"; /* rgb( */\n'), []);
  assert.deepEqual(lookFindings('src/app/x/x.html', '<!-- #fff --><p></p>\n'), []);
  const web = tempFolder('ocd-lint');
  cleanup(t, web);
  put(path.join(web, 'src', 'generated', 'tokens.css'), ':root { --colors-ink: #102840; --x: 8px; }\n');
  put(path.join(web, 'src', 'app', 'x', 'x.component.css'), 'a { color: var(--color-ink); }\n');
  assert.deepEqual(lintScreen(web), []);
  put(path.join(web, 'src', 'app', 'x', 'y.component.css'), 'a { color: #1B696A; }\n');
  assert.match(lintScreen(web)[0], /^src\/app\/x\/y\.component\.css:1: a hex color/);
});

test('look lint: lintScreen reads a template and a .ts file for the look rules, not only stylesheets', (t) => {
  const web = tempFolder('ocd-lint');
  cleanup(t, web);
  put(path.join(web, 'src', 'app', 'x', 'x.component.html'), '<p data-theme="dark"></p>\n');
  assert.match(lintScreen(web)[0], /^src\/app\/x\/x\.component\.html:1: /);
  put(path.join(web, 'src', 'app', 'x', 'x.component.html'), '<p></p>\n');
  assert.deepEqual(lintScreen(web), []);
  put(path.join(web, 'src', 'app', 'x', 'x.ts'), "export const color = '#1B696A';\n");
  assert.match(lintScreen(web)[0], /^src\/app\/x\/x\.ts:1: a hex color/);
});

// (QA, Story 1.5) Every bar, row, pill and control height of DESIGN's spacing group is refused as a `height` and allowed as a `min-height`.
for (const name of ['row-height', 'row-min-height', 'entry-height', 'header-height', 'touch-min', 'control-lg']) {
  test(`look lint (QA): height: var(--spacing-${name}) is a finding and min-height: var(--spacing-${name}) is not`, () => {
    const spacing = Object.fromEntries(parseFrontMatter(fs.readFileSync(path.join(realRoot, DESIGN_PATH), 'utf8')).spacing);
    assert.ok(name in spacing, `${name} is a spacing token of DESIGN.md`);
    assert.deepEqual(lookFindings(SHEET, `a { min-height: var(--spacing-${name}); }\n`), []);
    const findings = lookFindings(SHEET, `a {\n  height: var(--spacing-${name});\n}\n`);
    assert.equal(findings.length, 1, findings.join('\n'));
    assert.match(findings[0], /:2: a bar, row, pill or control height is a min-height/);
  });
}

// (QA, Story 1.5) Every spelling of a raw color is a finding: the alpha functions and the 4-, 6- and 8-digit hex forms.
for (const [color, expected] of [
  ['rgba(1, 2, 3, 0.5)', /a raw color function/], ['hsla(1, 2%, 3%, 0.5)', /a raw color function/], ['RGB(1 2 3)', /a raw color function/],
  ['#FFFF', /a hex color/], ['#1B696A', /a hex color/], ['#1B696A80', /a hex color/], ['#abc', /a hex color/],
  ['oklch(0.5 0.1 200)', /a raw color function/], ['hwb(1 2% 3%)', /a raw color function/], ['color-mix(in srgb, var(--color-ink), transparent)', /a raw color function/],
]) {
  test(`look lint (QA): ${color} in a stylesheet is a finding with file and line`, () => {
    const findings = lookFindings(SHEET, `a {\n  border-color: ${color};\n}\n`);
    assert.equal(findings.length, 1, findings.join('\n'));
    assert.match(findings[0], expected);
    assert.ok(findings[0].startsWith(`${SHEET}:2: `), findings[0]);
  });
}

test('look lint: clock-time.ts itself and a spec file may name the formatters, and a stylesheet may clip', () => {
  assert.deepEqual(lookFindings('src/app/shell/clock-time.ts', "const f = new Intl.DateTimeFormat('en-US');\n"), []);
  assert.deepEqual(lookFindings('src/app/x/x.spec.ts', "const f = new Intl.DateTimeFormat('en-US'); element.addEventListener('mouseenter', go);\n"), []);
  assert.deepEqual(lookFindings(SHEET, 'a { overflow: hidden; overflow-wrap: anywhere; }\n'), []);
});

test('look lint: a hover rule that sets only the fill and a spec file with a template are allowed', () => {
  assert.deepEqual(lookFindings(SHEET, 'a:hover, a:active {\n  background-color: var(--color-action-soft);\n  border-color: var(--color-action);\n}\n'), []);
  assert.deepEqual(lookFindings('src/app/x/x.spec.ts', "TestBed.overrideComponent(X, { set: { styles: [] } });\n"), []);
  assert.deepEqual(lookFindings('src/app/shell/icon.component.ts', "import { Clock } from 'lucide';\n"), []);
  assert.deepEqual(lookFindings('src/app/shell/brand-icon.spec.ts', "import { icons } from 'lucide';\n"), []);
});

test('licenses: allowed identifiers and their compounds', () => {
  for (const ok of ['MIT', '0BSD', '(Apache-2.0 AND BSD-3-Clause)', 'MIT OR (ISC AND Apache-2.0)', 'BSD-2-Clause']) assert.ok(allowedExpression(ok), ok);
  for (const bad of ['GPL-3.0', 'MIT AND GPL-3.0', 'MIT AND', '(MIT', 'MIT)', 'MIT WITH LLVM-exception', '', undefined, 'MPL-2.0', 'CC-BY-4.0']) assert.ok(!allowedExpression(bad), String(bad));
});

// A copy of the license check's inputs in a folder of its own, changed by mutate; returns its root and web folder.
function licenseTree(t, mutate) {
  const root = tempFolder('ocd-lic');
  cleanup(t, root);
  const web = path.join(root, 'web');
  for (const name of ['package.json', 'package-lock.json', 'license-exceptions.json']) put(path.join(web, name), fs.readFileSync(path.join(realWeb, name), 'utf8'));
  put(path.join(root, 'THIRD-PARTY-NOTICES.md'), fs.readFileSync(path.join(realWeb, '..', 'THIRD-PARTY-NOTICES.md'), 'utf8'));
  mutate?.({
    lock: (change) => {
      const file = path.join(web, 'package-lock.json');
      const lock = JSON.parse(fs.readFileSync(file, 'utf8'));
      change(lock.packages);
      fs.writeFileSync(file, JSON.stringify(lock));
    },
    manifest: (change) => {
      const file = path.join(web, 'package.json');
      const manifest = JSON.parse(fs.readFileSync(file, 'utf8'));
      change(manifest);
      fs.writeFileSync(file, JSON.stringify(manifest));
    },
    notices: (text) => fs.writeFileSync(path.join(root, 'THIRD-PARTY-NOTICES.md'), text),
    exceptions: (change) => {
      const file = path.join(web, 'license-exceptions.json');
      const exceptions = JSON.parse(fs.readFileSync(file, 'utf8'));
      change(exceptions.packages);
      fs.writeFileSync(file, JSON.stringify(exceptions));
    },
  });
  return { root, web };
}

function licenseFixture(t, mutate) {
  const { root, web } = licenseTree(t, mutate);
  return checkLicenses(web, root).findings;
}

test('licenses: the lockfile as committed passes', (t) => {
  assert.deepEqual(licenseFixture(t), []);
});

test('licenses: the command line prints the "licenses:" line on stdout and exits 0, and a finding on stderr with exit 1', (t) => {
  const tool = path.join(realWeb, 'tools', 'licenses.mjs');
  const good = spawnSync(process.execPath, [tool, realWeb], { encoding: 'utf8', env: { ...process.env, OCD_ROOT: realRoot } });
  assert.equal(good.status, 0, good.stderr);
  assert.match(good.stdout, /^licenses: \d+ lockfile packages hold the license rule, every dependency is pinned\n$/);
  assert.equal(good.stderr, '');
  const { root, web } = licenseTree(t, (m) => m.lock((p) => { p['node_modules/tslib'].license = 'GPL-3.0'; }));
  const bad = spawnSync(process.execPath, [tool, web], { encoding: 'utf8', env: { ...process.env, OCD_ROOT: root } });
  assert.equal(bad.status, 1);
  assert.equal(bad.stdout, '');
  assert.match(bad.stderr, /^licenses: package-lock\.json: tslib@2\.9\.1 \(GPL-3\.0\)/);
});

test('licenses: a lockfile that lists no package is a finding, not a pass', (t) => {
  const findings = licenseFixture(t, (m) => m.lock((p) => Object.keys(p).forEach((key) => delete p[key])));
  assert.equal(findings.length, 1, findings.join('\n'));
  assert.match(findings[0], /package-lock\.json: it lists no package to check/);
});

test('licenses: a package outside the allowed licenses, or with no license, is named with its version and license', (t) => {
  const gpl = licenseFixture(t, (m) => m.lock((p) => (p['node_modules/tslib'].license = 'GPL-3.0')));
  assert.equal(gpl.length, 1);
  assert.match(gpl[0], /tslib@2\.9\.1 \(GPL-3\.0\)/);
  const none = licenseFixture(t, (m) => m.lock((p) => delete p['node_modules/tslib'].license));
  assert.match(none[0], /tslib@2\.9\.1 \(no license field\)/);
});

test('licenses: an exception the lockfile does not mark dev, at another version, or uncredited is a finding', (t) => {
  assert.match(licenseFixture(t, (m) => m.lock((p) => delete p['node_modules/caniuse-lite'].dev))[0], /caniuse-lite.*does not mark it dev/);
  assert.match(licenseFixture(t, (m) => m.lock((p) => (p['node_modules/lru-cache'].version = '11.5.5')))[0], /lru-cache@11\.5\.5.*11\.5\.4/);
  assert.match(licenseFixture(t, (m) => m.notices('# Notices\n'))[0], /THIRD-PARTY-NOTICES\.md: caniuse-lite/);
});

test('licenses: a ^, ~, range or tag in package.json is named', (t) => {
  for (const version of ['^1.0.0', '~1.0.0', '>=1.0.0', 'latest', '1.x']) {
    const findings = licenseFixture(t, (m) => m.manifest((manifest) => (manifest.dependencies.rxjs = version)));
    assert.match(findings[0], new RegExp(`rxjs is "${version.replace(/[\\^~.>=]/g, (c) => `\\${c}`)}"`));
  }
});

// Owner ruling U-6, pinned from the other side: the named exceptions are exactly the ruling's, and each one is held to it.
const readJson = (...parts) => JSON.parse(fs.readFileSync(path.join(realWeb, ...parts), 'utf8'));
const PLATFORM_PACKAGES = [
  'android-arm64', 'darwin-arm64', 'darwin-x64', 'freebsd-x64', 'linux-arm-gnueabihf', 'linux-arm64-gnu', 'linux-arm64-musl',
  'linux-x64-gnu', 'linux-x64-musl', 'win32-arm64-msvc', 'win32-x64-msvc',
].map((platform) => `lightningcss-${platform}`);

test('licenses (U-6): the named exceptions are exactly caniuse-lite, lightningcss with its 11 platform packages and lru-cache', () => {
  const { packages } = readJson('license-exceptions.json');
  assert.deepEqual(Object.keys(packages).sort(), ['caniuse-lite', 'lightningcss', ...PLATFORM_PACKAGES, 'lru-cache'].sort());
});

test('licenses (U-6): each exception names its license, its version where the ruling does, build or test use, and the ruling', () => {
  const { packages } = readJson('license-exceptions.json');
  for (const [name, entry] of Object.entries(packages)) {
    assert.equal(entry.use, 'build-or-test', `${name}: use`);
    assert.equal(entry.ruling, 'U-6', `${name}: ruling`);
    assert.equal(entry.date, '2026-12-01', `${name}: date`);
    assert.equal(entry.credit, name === 'caniuse-lite', `${name}: only caniuse-lite is credited`);
    if (name === 'caniuse-lite') {
      assert.equal(entry.license, 'CC-BY-4.0');
      assert.equal(entry.version, undefined, 'the ruling names no version of caniuse-lite');
    } else if (name === 'lru-cache') {
      assert.deepEqual([entry.license, entry.version], ['BlueOak-1.0.0', '11.5.4']);
    } else {
      assert.deepEqual([entry.license, entry.version], ['MPL-2.0', '1.33.0'], name);
    }
  }
});

test('licenses (U-6): the exceptions are the lockfile packages outside the allowed licenses, no more and no fewer', () => {
  const lock = readJson('package-lock.json');
  const outside = new Set();
  for (const [key, entry] of Object.entries(lock.packages)) {
    if (key !== '' && !entry.link && !allowedExpression(entry.license)) outside.add(key.slice(key.lastIndexOf('node_modules/') + 'node_modules/'.length));
  }
  assert.deepEqual([...outside].sort(), Object.keys(readJson('license-exceptions.json').packages).sort());
});

test('licenses (U-6): an exception dropped from the file fails the check, naming the package and its version', (t) => {
  for (const [name, version] of [['lru-cache', '11.5.4'], ['caniuse-lite', '1.0.30001829'], ['lightningcss', '1.33.0'], ['lightningcss-linux-x64-gnu', '1.33.0']]) {
    const findings = licenseFixture(t, (m) => m.exceptions((packages) => delete packages[name]));
    assert.equal(findings.length, 1, `${name}: ${findings.join('; ')}`);
    assert.match(findings[0], new RegExp(`${name}@${version.replace(/\./g, '\\.')} \\(.+\\) is under a license outside the allowed ones and is not a named exception`));
  }
});

test('licenses (U-6): an exception the lockfile holds under another license, or a platform package at another version, is a finding', (t) => {
  assert.match(licenseFixture(t, (m) => m.lock((p) => (p['node_modules/lru-cache'].license = 'ISC-ish')))[0], /lru-cache@11\.5\.4 \(ISC-ish\) is not under BlueOak-1\.0\.0/);
  assert.match(licenseFixture(t, (m) => m.lock((p) => (p['node_modules/lightningcss-darwin-arm64'].version = '1.33.1')))[0], /lightningcss-darwin-arm64@1\.33\.1.*1\.33\.0/);
  assert.match(licenseFixture(t, (m) => m.lock((p) => (p['node_modules/lightningcss'].dev = false)))[0], /lightningcss@1\.33\.0.*does not mark it dev/);
});

test('licenses (U-6): an exception is found by its package name when the package is nested, and a compound with a non-allowed part is refused', (t) => {
  const nested = licenseFixture(t, (m) => m.lock((p) => (p['node_modules/jsdom/node_modules/lru-cache'] = { version: '11.5.9', license: 'BlueOak-1.0.0', dev: true })));
  assert.equal(nested.length, 1);
  assert.match(nested[0], /lru-cache@11\.5\.9.*11\.5\.4/);
  const compound = licenseFixture(t, (m) => m.lock((p) => (p['node_modules/tslib'].license = 'MIT AND MPL-2.0')));
  assert.match(compound[0], /tslib@2\.9\.1 \(MIT AND MPL-2\.0\)/);
});

test('licenses (U-6): a pin is required in devDependencies, optionalDependencies and peerDependencies too', (t) => {
  for (const field of ['devDependencies', 'optionalDependencies', 'peerDependencies']) {
    const findings = licenseFixture(t, (m) => m.manifest((manifest) => ((manifest[field] ??= {}).somepackage = '^1.0.0')));
    assert.match(findings[0], /somepackage is "\^1\.0\.0", not an exact version/, field);
  }
});

test('notices (U-6): caniuse-lite is credited with its license, its links and the statement that it is build-only and not shipped', () => {
  const notices = fs.readFileSync(path.join(realWeb, '..', 'THIRD-PARTY-NOTICES.md'), 'utf8');
  const section = notices.slice(notices.indexOf('## caniuse-lite'));
  for (const text of ['CC-BY-4.0', 'https://creativecommons.org/licenses/by/4.0/', 'https://github.com/browserslist/caniuse-lite', 'only to build', 'not changed', 'not part of the repository, the release tree, the image or the package']) {
    assert.ok(section.replace(/\s+/g, ' ').includes(text), `caniuse-lite section lacks "${text}"`);
  }
  assert.ok(notices.includes('web/dist/3rdpartylicenses.txt') && notices.includes('/ocudocket/3rdpartylicenses.txt'), 'the bundled packages point to 3rdpartylicenses.txt');
});

test('notices (Story 1.5): the two font families and Lucide are credited with their licenses, sources and use', () => {
  const notices = fs.readFileSync(path.join(realWeb, '..', 'THIRD-PARTY-NOTICES.md'), 'utf8').replace(/\s+/g, ' ');
  const section = (title) => {
    const start = notices.indexOf(`## ${title} `);
    assert.ok(start >= 0, `${title} has a section`);
    const next = notices.indexOf(' ## ', start + 1);
    return notices.slice(start, next < 0 ? undefined : next);
  };
  for (const [title, texts] of [
    ['Inter', ['SIL Open Font License 1.1', '/ocudocket/fonts/OFL-Inter.txt', 'web/dist/fonts/OFL-Inter.txt', 'https://github.com/rsms/inter', 'Inter-Regular.woff2', 'Inter-SemiBold.woff2', 'unchanged']],
    ['Montserrat', ['SIL Open Font License 1.1', '/ocudocket/fonts/OFL-Montserrat.txt', 'web/dist/fonts/OFL-Montserrat.txt', 'https://github.com/JulietaUla/Montserrat', 'Montserrat-Bold.woff2', 'unchanged']],
    ['Lucide', ['ISC', 'Feather', 'MIT', 'web/dist/3rdpartylicenses.txt', '1.84.0', 'eight']],
  ]) {
    for (const text of texts) assert.ok(section(title).includes(text), `the ${title} section lacks "${text}"`);
  }
});

test('stack pins (AD-18): the exact versions, the lockfile agreeing with package.json, an exact-saving npm and Node 26 only', () => {
  const manifest = readJson('package.json');
  const lock = readJson('package-lock.json');
  const want = {
    '@angular/cdk': '22.3.0', '@angular/common': '22.3.0', '@angular/compiler': '22.3.0', '@angular/core': '22.3.0', '@angular/forms': '22.3.0',
    '@angular/platform-browser': '22.3.0', '@angular/router': '22.3.0', lucide: '1.84.0', rxjs: '7.8.2', tslib: '2.9.1',
  };
  const wantDev = {
    '@angular/build': '22.3.0', '@angular/cli': '22.3.0', '@angular/compiler-cli': '22.3.0', '@playwright/test': '1.65.1', jsdom: '31.0.1',
    typescript: '6.0.3', vitest: '5.1.2',
  };
  assert.deepEqual(manifest.dependencies, want);
  assert.deepEqual(manifest.devDependencies, wantDev);
  assert.equal(manifest.engines.node, '>=26 <27');
  const root = lock.packages[''];
  assert.deepEqual(root.dependencies, manifest.dependencies, 'the lockfile root names the manifest dependencies');
  assert.deepEqual(root.devDependencies, manifest.devDependencies, 'the lockfile root names the manifest devDependencies');
  assert.deepEqual(root.engines, manifest.engines);
  for (const [name, version] of Object.entries({ ...want, ...wantDev })) assert.equal(lock.packages[`node_modules/${name}`]?.version, version, `${name} resolves to its pin`);
  assert.equal(lock.packages['node_modules/zone.js'], undefined, 'no zone.js: the app is zoneless');
  const npmrc = fs.readFileSync(path.join(realWeb, '.npmrc'), 'utf8').split('\n').map((line) => line.trim());
  assert.ok(npmrc.includes('save-exact=true') && npmrc.includes('engine-strict=true'));
});

test('build (U-6, AD-18): the production build extracts license texts, hashes every output, serves under /ocudocket/ and ships no worker, manifest or SSR', () => {
  const angular = readJson('angular.json');
  const build = angular.projects.ocudocket.architect.build;
  assert.equal(build.builder, '@angular/build:application');
  assert.equal(build.options.extractLicenses, true, 'extractLicenses is on for every configuration that does not name it');
  assert.equal(build.configurations[build.defaultConfiguration].extractLicenses ?? build.options.extractLicenses, true, 'the default (production) configuration extracts');
  assert.equal(build.defaultConfiguration, 'production');
  assert.deepEqual(build.options.outputPath, { base: 'dist', browser: '' });
  assert.equal(build.options.outputHashing, 'all');
  assert.equal(build.configurations[build.defaultConfiguration].outputHashing ?? build.options.outputHashing, 'all', 'the default (production) configuration hashes every output');
  assert.equal(build.options.baseHref, '/ocudocket/');
  for (const option of ['ssr', 'server', 'prerender', 'serviceWorker', 'ngswConfigPath']) assert.equal(build.options[option] ?? build.configurations.production[option], undefined, option);
});
