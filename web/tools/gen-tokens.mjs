// Tokens: the DESIGN.md front matter groups colors, typography, rounded and spacing become CSS custom properties.
// The front matter's subset is parsed here: block mappings by indent, flow mappings, quoted and plain scalars, comments.
import fs from 'node:fs';
import path from 'node:path';

import { GENERATED_HEADER, GeneratorError } from './common.mjs';

export const DESIGN_PATH = '_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md';
export const OUTPUT = 'tokens.css';
const GROUPS = ['colors', 'typography', 'rounded', 'spacing'];
const TYPOGRAPHY_FIELDS = {
  fontFamily: 'font-family',
  fontSize: 'font-size',
  fontWeight: 'font-weight',
  lineHeight: 'line-height',
  letterSpacing: 'letter-spacing',
};

/** The text outside quotes up to an unquoted comment marker. */
function stripComment(line) {
  let quote = null;
  for (let i = 0; i < line.length; i += 1) {
    const c = line[i];
    if (quote) {
      if (c === quote) quote = null;
    } else if (c === "'" || c === '"') {
      quote = c;
    } else if (c === '#' && (i === 0 || /\s/.test(line[i - 1]))) {
      return line.slice(0, i);
    }
  }
  return line;
}

function scalar(text) {
  const t = text.trim();
  if (t.length >= 2 && (t[0] === "'" || t[0] === '"') && t[t.length - 1] === t[0]) return t.slice(1, -1);
  return t;
}

/** Splits `a, b: c` at top-level commas, outside quotes. */
function splitFlow(body) {
  const parts = [];
  let quote = null;
  let start = 0;
  for (let i = 0; i < body.length; i += 1) {
    const c = body[i];
    if (quote) {
      if (c === quote) quote = null;
    } else if (c === "'" || c === '"') {
      quote = c;
    } else if (c === ',') {
      parts.push(body.slice(start, i));
      start = i + 1;
    }
  }
  parts.push(body.slice(start));
  return parts;
}

/** `key: value` with an optionally quoted key; null when the line is not one. */
function keyValue(text) {
  const match = /^('([^']*)'|"([^"]*)"|[^\s:'"][^:]*?)\s*:(?:\s+(.*)|$)/.exec(text);
  if (!match) return null;
  return { key: match[2] ?? match[3] ?? match[1].trim(), value: (match[4] ?? '').trim() };
}

function parseFlow(group, key, text) {
  const inner = text.trim().slice(1, -1);
  const fields = {};
  for (const part of splitFlow(inner)) {
    if (part.trim() === '') continue;
    const pair = keyValue(part.trim());
    if (!pair || pair.value === '') throw new GeneratorError(`tokens: ${group}.${key}: cannot read "${text}"`);
    fields[pair.key] = scalar(pair.value);
  }
  return fields;
}

/** The four groups of the front matter: { group: [[key, value]] }, a value being a string or a flow mapping's object. */
export function parseFrontMatter(text) {
  const lines = text.split('\n');
  if (lines[0].trim() !== '---') throw new GeneratorError('tokens: DESIGN.md has no front matter');
  const end = lines.indexOf('---', 1);
  if (end < 0) throw new GeneratorError('tokens: the front matter of DESIGN.md does not end');
  const groups = {};
  let current = null;
  for (let n = 1; n < end; n += 1) {
    const raw = stripComment(lines[n]).replace(/\s+$/, '');
    if (raw.trim() === '') continue;
    const indent = raw.length - raw.trimStart().length;
    if (indent === 0) {
      const top = keyValue(raw);
      current = top && top.value === '' && GROUPS.includes(top.key) ? top.key : null;
      if (current) groups[current] = [];
      continue;
    }
    if (current === null) continue;
    const pair = keyValue(raw.trim());
    if (!pair || pair.value === '') throw new GeneratorError(`tokens: ${current}: cannot read "${raw.trim()}"`);
    groups[current].push([pair.key, pair.value.startsWith('{') && pair.value.endsWith('}') ? parseFlow(current, pair.key, pair.value) : scalar(pair.value)]);
  }
  for (const group of GROUPS) {
    if (!groups[group]) throw new GeneratorError(`tokens: the front matter has no group ${group}`);
  }
  return groups;
}

/** `#RRGGBB` as the `rgb(r, g, b)` text that a computed color has: how a browser check compares a token's value. */
export function cssRgb(hex) {
  const [r, g, b] = [1, 3, 5].map((at) => Number.parseInt(hex.slice(at, at + 2), 16));
  return `rgb(${r}, ${g}, ${b})`;
}

function number(value) {
  return String(Number.parseFloat(value.toFixed(6)));
}

function rem(group, key, value) {
  const match = /^(-?\d+(?:\.\d+)?)px$/.exec(value);
  if (typeof value !== 'string' || !match) {
    throw new GeneratorError(`tokens: ${group}.${key}: "${typeof value === 'string' ? value : JSON.stringify(value)}" is not a size in px`);
  }
  return `${number(Number(match[1]) / 16)}rem`;
}

/**
 * The mode-switched colors of the front matter's `colors` entries: every key that does not start `brand-` has a `-dark` twin
 * and every `-dark` key has its base. Returns { keys, light, dark }, the keys in front matter order; throws a GeneratorError
 * naming the first key that lacks its partner.
 */
export function modeColors(colors) {
  const values = new Map(colors);
  const keys = [];
  for (const [key] of colors) {
    if (key.startsWith('brand-')) continue;
    if (key.endsWith('-dark')) {
      if (!values.has(key.slice(0, -'-dark'.length))) throw new GeneratorError(`tokens: colors.${key}: has no light color named ${key.slice(0, -'-dark'.length)}`);
    } else {
      if (!values.has(`${key}-dark`)) throw new GeneratorError(`tokens: colors.${key}: has no ${key}-dark twin`);
      keys.push(key);
    }
  }
  return { keys, light: Object.fromEntries(keys.map((key) => [key, values.get(key)])), dark: Object.fromEntries(keys.map((key) => [key, values.get(`${key}-dark`)])) };
}

/** The CSS text of tokens.css for a DESIGN.md text; throws a GeneratorError naming the group, key and value of the first bad token. */
export function tokensCss(designText) {
  const groups = parseFrontMatter(designText);
  const out = [];
  for (const [key, value] of groups.colors) {
    if (typeof value !== 'string' || !/^#(?:[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/.test(value)) {
      throw new GeneratorError(`tokens: colors.${key}: "${typeof value === 'string' ? value : JSON.stringify(value)}" is not a 6- or 8-digit hex color`);
    }
    out.push(`  --colors-${key}: ${value};`);
  }
  for (const group of ['rounded', 'spacing']) {
    for (const [key, value] of groups[group]) out.push(`  --${group}-${key}: ${rem(group, key, value)};`);
  }
  for (const [entry, fields] of groups.typography) {
    if (typeof fields !== 'object') throw new GeneratorError(`tokens: typography.${entry}: "${fields}" is not a mapping`);
    for (const [field, value] of Object.entries(fields)) {
      const css = TYPOGRAPHY_FIELDS[field];
      let text;
      if (!css) throw new GeneratorError(`tokens: typography.${entry}.${field}: "${value}" is not a known field`);
      if (field === 'fontSize' || field === 'lineHeight') text = rem(`typography.${entry}`, field, value);
      else if (field === 'fontWeight') {
        if (!/^[1-9][0-9]{2}$/.test(value)) throw new GeneratorError(`tokens: typography.${entry}.${field}: "${value}" is not a weight`);
        text = value;
      } else if (field === 'letterSpacing') {
        if (!/^-?\d+(?:\.\d+)?em$/.test(value)) throw new GeneratorError(`tokens: typography.${entry}.${field}: "${value}" is not a size in em`);
        text = value;
      } else {
        if (value === '') throw new GeneratorError(`tokens: typography.${entry}.${field}: the value is empty`);
        text = value;
      }
      out.push(`  --type-${entry}-${css}: ${text};`);
    }
  }
  const { keys } = modeColors(groups.colors);
  const light = keys.map((key) => `  --color-${key}: var(--colors-${key});`);
  const dark = keys.map((key) => `    --color-${key}: var(--colors-${key}-dark);`);
  return (
    `/* ${GENERATED_HEADER.slice(3).trim()} */\n:root {\n${out.join('\n')}\n}\n` +
    `:root {\n  color-scheme: light dark;\n${light.join('\n')}\n}\n` +
    `@media (prefers-color-scheme: dark) {\n  :root {\n${dark.join('\n')}\n  }\n}\n`
  );
}

export function generateTokens({ root }) {
  const file = path.join(root, DESIGN_PATH);
  if (!fs.existsSync(file)) throw new GeneratorError(`tokens: ${DESIGN_PATH} is missing`);
  return [{ name: OUTPUT, content: tokensCss(fs.readFileSync(file, 'utf8')) }];
}
