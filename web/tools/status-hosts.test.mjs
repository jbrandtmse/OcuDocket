// DW-371: the screen's live regions are `ocu-status` hosts that stay in the page; the notice and progress components carry no role.
// This scans every template of web/src/app and every component outside status.component.ts:
//   - each use of ocu-result-notice, ocu-failure-notice, ocu-progress-line, ocu-approve-notice, ocu-confirm-notice and each button
//     with a [progress] binding lies inside an <ocu-status> of its own template, or stands in a component that holds the region for
//     it: the used component's own template wraps its content in <ocu-status> (the buttons, the confirm notice), or the using
//     template is that of a notice component whose own users are checked here (the failure notice and the approve notice hold a
//     result notice);
//   - no <ocu-status> lies inside another one of the same template;
//   - no live role (status, alert or log, written plain, as a host key or as an [attr.role] binding) and no aria-live appears in
//     any template or component outside status.component.ts.
// Run by `node --test tools/`.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

const webDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const appDir = path.join(webDir, 'src', 'app');

const NOTICE_TAGS = ['ocu-result-notice', 'ocu-failure-notice', 'ocu-progress-line', 'ocu-approve-notice', 'ocu-confirm-notice'];
const VOID = new Set(['input', 'br', 'img', 'hr', 'meta', 'link', 'ng-content']);
const TAG = /<(\/?)([a-zA-Z][\w-]*)((?:"[^"]*"|'[^']*'|[^'">])*)>/g;

function files(folder, matches) {
  const found = [];
  for (const entry of fs.readdirSync(folder, { withFileTypes: true })) {
    const full = path.join(folder, entry.name);
    if (entry.isDirectory()) found.push(...files(full, matches));
    else if (matches(entry.name)) found.push(full);
  }
  return found.sort();
}

/** The elements of a template, each with the tags of its open ancestors: `{ tag, attributes, line, ancestors }`. */
export function elementsOf(template) {
  const elements = [];
  const open = [];
  for (const match of template.matchAll(TAG)) {
    const [whole, closing, tag, attributes] = match;
    const line = template.slice(0, match.index).split('\n').length;
    if (closing) {
      const at = open.map((element) => element.tag).lastIndexOf(tag);
      if (at >= 0) open.length = at;
      continue;
    }
    const element = { tag, attributes, line, ancestors: open.map((parent) => parent.tag) };
    elements.push(element);
    if (!whole.endsWith('/>') && !VOID.has(tag)) open.push(element);
  }
  return elements;
}

/**
 * The problems of one template. `wraps(tag)` says whether the component of that tag holds a region of its own around its content;
 * `exempt` says the template's component holds the region for what the template shows.
 */
export function problemsOf(name, template, { wraps = () => false, exempt = false } = {}) {
  const problems = [];
  for (const element of elementsOf(template)) {
    if (element.tag === 'ocu-status' && element.ancestors.includes('ocu-status')) {
      problems.push(`${name}:${element.line} an ocu-status inside another one`);
    }
    const uses = NOTICE_TAGS.includes(element.tag) || /\[progress\]\s*=/.test(element.attributes);
    if (uses && !exempt && !wraps(element.tag) && !element.ancestors.includes('ocu-status')) {
      problems.push(`${name}:${element.line} <${element.tag}> stands outside an ocu-status`);
    }
  }
  return problems;
}

const selectorOf = (source) => /selector:\s*'([^']+)'/.exec(source)?.[1] ?? null;

function components() {
  const found = [];
  for (const ts of files(appDir, (n) => n.endsWith('.component.ts') && !n.endsWith('.spec.ts'))) {
    const source = fs.readFileSync(ts, 'utf8');
    const html = ts.replace(/\.ts$/, '.html');
    found.push({
      ts,
      source,
      selector: selectorOf(source),
      html,
      template: fs.existsSync(html) ? fs.readFileSync(html, 'utf8') : null,
    });
  }
  return found;
}

test('every notice and progress line stands in an ocu-status, and no region stands in another', () => {
  const all = components();
  const wrapping = new Set(all.filter((c) => c.template !== null && /<ocu-status[\s>]/.test(c.template) && c.selector !== null).map((c) => c.selector));
  const noticeComponents = new Set(['ocu-failure-notice', 'ocu-approve-notice']);
  const problems = [];
  for (const c of all) {
    if (c.template === null) continue;
    const exempt = c.selector !== null && noticeComponents.has(c.selector) && !wrapping.has(c.selector);
    problems.push(...problemsOf(path.relative(webDir, c.html), c.template, { wraps: (tag) => wrapping.has(tag), exempt }));
  }
  for (const html of files(appDir, (n) => n.endsWith('.html'))) {
    if (all.some((c) => c.html === html)) continue;
    problems.push(...problemsOf(path.relative(webDir, html), fs.readFileSync(html, 'utf8'), { wraps: (tag) => wrapping.has(tag) }));
  }
  assert.deepEqual(problems, []);
  assert.ok(wrapping.has('ocu-button-primary') && wrapping.has('ocu-button-secondary') && wrapping.has('ocu-confirm-notice'));
});

/** A live role written in a template or a component: `role="status"`, `role: 'alert'`, `[attr.role]="'log'"`, or any aria-live. */
export const LIVE = /role\]?\s*[=:]\s*["'`]+\s*'?(?:status|alert|log)\b|aria-live/;

test('no live role or aria-live stands outside the one status component', () => {
  const problems = [];
  const pattern = LIVE;
  for (const file of files(appDir, (n) => /\.(html|ts)$/.test(n) && !n.endsWith('.spec.ts'))) {
    if (path.basename(file) === 'status.component.ts') continue;
    const lines = fs.readFileSync(file, 'utf8').split('\n');
    lines.forEach((text, index) => {
      if (pattern.test(text)) problems.push(`${path.relative(webDir, file)}:${index + 1} ${text.trim()}`);
    });
  }
  assert.deepEqual(problems, []);
});

test('the scan sees a bare notice, a nested region and a bare progress button, and passes a wrapped notice', () => {
  const none = { wraps: () => false };
  assert.equal(problemsOf('t', '<ocu-result-notice>a</ocu-result-notice>', none).length, 1);
  assert.equal(problemsOf('t', '<ocu-status>@if (a) { <ocu-result-notice>a</ocu-result-notice> }</ocu-status>', none).length, 0);
  assert.equal(problemsOf('t', '<ocu-status><div><ocu-status></ocu-status></div></ocu-status>', none).length, 1);
  assert.equal(problemsOf('t', '<ocu-button-primary [progress]="p()" (press)="go()">x</ocu-button-primary>', none).length, 1);
  assert.equal(problemsOf('t', '<ocu-button-primary [progress]="p()" (press)="go()">x</ocu-button-primary>', { wraps: (tag) => tag === 'ocu-button-primary' }).length, 0);
  assert.equal(problemsOf('t', '<ocu-status></ocu-status><ocu-failure-notice [read]="a > b" />', none).length, 1);
  assert.equal(problemsOf('t', '<ocu-failure-notice [read]="r" />', { exempt: true }).length, 0);
  for (const live of ['<p role="status">', "host: { role: 'status' }", '<div [attr.role]="\'status\'">', '<p role="alert">', '<ol role="log">', '<p aria-live="polite">']) {
    assert.ok(LIVE.test(live), live);
  }
  for (const quiet of ['<li role="listitem">', '<div role="group">', "host: { role: 'region' }"]) assert.ok(!LIVE.test(quiet), quiet);
});
