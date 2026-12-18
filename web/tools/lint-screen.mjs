// Tier 1 lints of the screen's source (web/src), standard library only:
//   - no code outside src/generated/ reaches the network: fetch(, XMLHttpRequest, HttpClient, EventSource, WebSocket,
//     sendBeacon and the API's path are the generated client's alone;
//   - no literal text in a template: an .html text node, or a title, alt, placeholder or aria-label value, holding a letter
//     outside {{ }}; a bound one ([title], [attr.aria-label] ...) whose expression holds a quoted literal with a letter and does
//     not pass it through ocuText; and no inline `template:` (a template lives in an .html file; its words come from the
//     catalogs);
//   - the look (every .css, .ts and .html under src/ outside src/generated/): no hex color and no color function (rgb(, hsl(,
//     hwb(, lab(, lch(, oklab(, oklch(, color-mix( ): a color is a generated --color-<key> token; the raw --colors-<key> only as
//     --colors-brand-orange, only in src/app/shell/brand.component.css, only in its .docket rule, and brand-navy, brand-teal and
//     brand-offwhite nowhere; no px or other absolute unit in a stylesheet; no `height` or `block-size` (min-height instead) set
//     to a bar, row, pill or control size; flat (no box-shadow unless it is one layer in var(--color-shadow), no text-shadow,
//     filter, backdrop-filter, blur( or gradient(, vendor-prefixed forms included); a :hover or :active rule sets only
//     background-color and border-color; no text-decoration style but solid; no inline `styles:`, no innerHTML, outerHTML,
//     insertAdjacentHTML, document.write or DomSanitizer bypass; lucide imported only by src/app/shell/icon.component.ts; and
//     none of the mockups' leftovers (data-theme, theme-control, their stylesheet);
//   - the never rules of the shared components: no text-overflow: ellipsis, line-clamp or overflow (any axis) auto, scroll or
//     overlay in a stylesheet, no listener for hover or a gesture (mouseenter, mouseover, mouseleave, mouseout, mousemove, dblclick,
//     touch events, contextmenu, drag events, drop, wheel, pointerenter, pointerover, pointerleave, pointerout, pointermove) in a
//     template (as (event)=, on-event= or onevent=), a @HostListener, a host key, an addEventListener, listen( or fromEvent( call or
//     an on<event> property; and
//     one formatter of dates and times: Intl.DateTimeFormat, Intl.RelativeTimeFormat, the toLocale*String, toDateString,
//     toTimeString and toUTCString methods, DatePipe and formatDate( only in src/app/shell/clock-time.ts, and no `| date` in a
//     template; and no formatter of numbers at all (the API formats every figure, AD-15): Intl.NumberFormat, toFixed(,
//     toPrecision(, toExponential(, DecimalPipe, PercentPipe, CurrencyPipe, formatNumber(, formatPercent( and formatCurrency( in a
//     .ts, and `| number`, `| percent`, `| currency` and toFixed( (or toPrecision(, toExponential() in a template; and
//   - no orientation lock: `orientation.lock` in any .ts (spec files included), because the screen works in either orientation; and
//   - the session is the shell's alone: a 401 literal, a `.status` compared (===, ==, !== or !=) with anything but a string
//     literal, and sessionStorage in a .ts (spec files included) outside src/app/shell/ and src/generated/, and localStorage in
//     any .ts that is not a spec file; the guide's service (src/app/guide/guide-state.ts) alone keeps two keys of its own, its
//     progress in sessionStorage and the reader's choice to hide it in localStorage, so neither rule applies to it, and the guide's
//     spec (src/app/guide/guide.spec.ts) may stub sessionStorage.
// Usage: node tools/lint-screen.mjs [<web folder>]   Prints one line per finding, file and line, and exits 1 on any.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const NETWORK = [/\bfetch\s*\(/, /\bXMLHttpRequest\b/, /\bHttpClient\b/, /\bEventSource\b/, /\bWebSocket\b/, /\bsendBeacon\b/, /\/ocudocket\/api/];
const TEXT_ATTRIBUTES = ['title', 'alt', 'placeholder', 'aria-label'];

function files(folder, extension) {
  const found = [];
  for (const entry of fs.existsSync(folder) ? fs.readdirSync(folder, { withFileTypes: true }) : []) {
    const full = path.join(folder, entry.name);
    if (entry.isDirectory()) found.push(...files(full, extension));
    else if (entry.name.endsWith(extension)) found.push(full);
  }
  return found.sort();
}

const lineOf = (text, offset) => text.slice(0, offset).split('\n').length;

/** The text with the span [start, end) blanked, newlines kept so that offsets still map to lines. */
function blank(text, start, end) {
  return text.slice(0, start) + text.slice(start, end).replace(/[^\n]/g, ' ') + text.slice(end);
}

function blankAll(text, pattern) {
  let result = text;
  for (const match of text.matchAll(pattern)) result = blank(result, match.index, match.index + match[0].length);
  return result;
}

/** Blanks Angular control-flow blocks' openers (@if (...) {), @let statements and the closing braces they leave. */
function blankControlFlow(text) {
  let result = text;
  const opener = /@(?:else\s+if|if|else|for|empty|switch|case|default|defer|placeholder|loading|error)\b/g;
  for (const match of text.matchAll(opener)) {
    let i = match.index + match[0].length;
    while (/\s/.test(text[i] ?? '')) i += 1;
    if (text[i] === '(') {
      let depth = 0;
      for (; i < text.length; i += 1) {
        if (text[i] === '(') depth += 1;
        else if (text[i] === ')') {
          depth -= 1;
          if (depth === 0) {
            i += 1;
            break;
          }
        }
      }
    }
    while (/\s/.test(text[i] ?? '')) i += 1;
    if (text[i] === '{') i += 1;
    result = blank(result, match.index, i);
  }
  result = blankAll(result, /@let\s[^;]*;/g);
  return result.replace(/\}/g, ' ');
}

export function textFindings(file, html) {
  const findings = [];
  let masked = blankAll(html, /<!--[\s\S]*?-->/g);
  masked = blankAll(masked, /\{\{[\s\S]*?\}\}/g);
  masked = blankControlFlow(masked);
  for (const attribute of TEXT_ATTRIBUTES) {
    const pattern = new RegExp(`(?<![\\w\\[.-])${attribute}\\s*=\\s*(?:"([^"]*)"|'([^']*)')`, 'g');
    for (const match of masked.matchAll(pattern)) {
      if (/\p{L}/u.test(match[1] ?? match[2] ?? '')) findings.push(`${file}:${lineOf(html, match.index)}: the ${attribute} attribute holds literal text`);
    }
  }
  const bound = new RegExp(`\\[(?:attr\\.)?(${TEXT_ATTRIBUTES.join('|')})\\]\\s*=\\s*(?:"([^"]*)"|'([^']*)')`, 'g');
  for (const match of masked.matchAll(bound)) {
    const expression = match[2] ?? match[3] ?? '';
    if (/'[^']*\p{L}[^']*'|"[^"]*\p{L}[^"]*"/u.test(expression) && !/\|\s*ocuText\b/.test(expression)) {
      findings.push(`${file}:${lineOf(html, match.index)}: the bound ${match[1]} attribute holds literal text`);
    }
  }
  const outsideTags = blankAll(masked, /<[^>]*>/g);
  const text = blankAll(outsideTags, /&#?\w+;/g);
  for (const match of text.matchAll(/\p{L}+/gu)) {
    findings.push(`${file}:${lineOf(html, match.index)}: a text node holds literal text "${match[0]}"`);
    break;
  }
  const seen = new Set();
  return findings.filter((finding) => (seen.has(finding) ? false : seen.add(finding)));
}

const CONTROL_HEIGHTS = ['row-height', 'row-min-height', 'entry-height', 'header-height', 'touch-min', 'control-lg'];
const BRAND_SHEET = 'src/app/shell/brand.component.css';
const ICON_COMPONENT = 'src/app/shell/icon.component.ts';
const CLOCK_TIME = 'src/app/shell/clock-time.ts';
const GESTURE_EVENT = '(?:mouse(?:enter|over|leave|out|move)|dblclick|touch(?:start|end|move|cancel)|contextmenu|drag(?:start|end|enter|over|leave)?|drop|wheel|pointer(?:enter|over|leave|out|move))';
const SHELL_FOLDER = 'src/app/shell/';
const GUIDE_STATE = 'src/app/guide/guide-state.ts';
const GUIDE_SPEC = 'src/app/guide/guide.spec.ts';
const NEVER_LISTEN = 'nothing on the screen listens for hover or a gesture';

/** The text with every comment blanked (newlines kept) for the file's kind. */
function withoutComments(file, text) {
  if (file.endsWith('.css')) return blankAll(text, /\/\*[\s\S]*?\*\//g);
  if (file.endsWith('.html')) return blankAll(text, /<!--[\s\S]*?-->/g);
  return blankAll(text, /\/\*[\s\S]*?\*\/|(?<![:"'\w])\/\/[^\n]*/g);
}

/** The selector text of the rule that holds the offset: what stands between the previous brace and the rule's opening brace. */
function selectorAt(css, offset) {
  const open = css.lastIndexOf('{', offset);
  if (open < 0) return '';
  return css.slice(Math.max(css.lastIndexOf('}', open), css.lastIndexOf('{', open - 1), css.lastIndexOf(';', open)) + 1, open);
}

/** The rules of a stylesheet's text, innermost blocks only: [{ selector, body, index }]. */
function rulesOf(css) {
  return [...css.matchAll(/([^{}]+)\{([^{}]*)\}/g)].map((match) => ({ selector: match[1], body: match[2], index: match.index + match[1].length + 1 }));
}

/**
 * The look rules for one file of src/ (not src/generated/): `file` is its path relative to the web folder, `text` its content.
 * Returns one line per finding, "file:line: what".
 */
export function lookFindings(file, text) {
  const findings = [];
  const css = file.endsWith('.css');
  const spec = file.endsWith('.spec.ts');
  const relative = file.split(path.sep).join('/');
  const code = withoutComments(file, text);
  const add = (offset, what) => findings.push(`${file}:${lineOf(text, offset)}: ${what}`);
  const each = (pattern, what) => {
    for (const match of code.matchAll(pattern)) {
      const message = typeof what === 'function' ? what(match) : what;
      if (message) add(match.index, message);
    }
  };

  each(/(?<![\w&])#(?:[0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3,4})(?![\w-])/g, 'a hex color; every color is a generated --color-<key> token');
  each(/\b(?:(?:rgb|hsl)a?|hwb|lab|lch|oklab|oklch|color-mix)\s*\(/gi, 'a raw color function; every color is a generated --color-<key> token');
  each(/--colors-brand-(?:navy|teal|offwhite)(?![\w-])/g, 'a brand reference color is used nowhere');
  each(/--colors-(?!brand-navy|brand-teal|brand-offwhite)[\w-]+/g, (match) => {
    if (match[0] !== '--colors-brand-orange') return `${match[0]} is the raw color; components use the mode-switched --color-<key>`;
    if (relative !== BRAND_SHEET) return `--colors-brand-orange is used only in ${BRAND_SHEET}, on the wordmark`;
    return selectorAt(code, match.index).trim() === '.docket' ? null : '--colors-brand-orange is used only in the wordmark\'s .docket rule, not outside the wordmark';
  });
  each(/data-theme|theme-control|ocudocket\.css/g, 'a leftover of the mockups (data-theme, theme-control, their stylesheet): the screen follows prefers-color-scheme alone');

  if (!spec && !css) {
    each(/\b(?:inner|outer)HTML\b|\binsertAdjacentHTML\b|\bdocument\.write(?:ln)?\b|\bbypassSecurityTrust\w*/g, 'innerHTML or a DomSanitizer bypass (or outerHTML, insertAdjacentHTML, document.write); an icon is drawn by its template');
  }
  if (file.endsWith('.html')) {
    each(new RegExp(`(?:\\(\\s*(?:\\w+:)?${GESTURE_EVENT}\\s*\\)|\\bon-?(?:\\w+:)?${GESTURE_EVENT})\\s*=`, 'g'), `a hover or gesture listener in a template; ${NEVER_LISTEN}`);
    each(/(?<!\|)\|\s*date\b/g, `a date pipe; only ${CLOCK_TIME} formats a date or a time`);
    each(/(?<!\|)\|\s*(?:number|percent|currency)\b|\.to(?:Fixed|Precision|Exponential)\s*\(/g, 'a number formatted in a template; the API formats every figure and the screen shows its text');
  }
  if (!spec && file.endsWith('.ts')) {
    each(new RegExp(`@HostListener\\(\\s*['"](?:\\w+:)?${GESTURE_EVENT}['"]|addEventListener\\(\\s*['"]${GESTURE_EVENT}['"]|['"]\\(\\s*(?:\\w+:)?${GESTURE_EVENT}\\s*\\)['"]|\\b(?:listen|fromEvent)\\([^)]*?['"]${GESTURE_EVENT}['"]|\\.on${GESTURE_EVENT}\\s*=(?!=)`, 'g'), `a hover or gesture listener; ${NEVER_LISTEN}`);
    if (relative !== CLOCK_TIME) {
      each(/\bIntl\.(?:DateTimeFormat|RelativeTimeFormat)\b|\.toLocale(?:Date|Time)?String\s*\(|\.to(?:Date|Time|UTC)String\s*\(|\bDatePipe\b|\bformatDate\s*\(/g, `a date or time formatted outside ${CLOCK_TIME}; it is the screen's one formatter`);
    }
    each(/\bIntl\.NumberFormat\b|\.to(?:Fixed|Precision|Exponential)\s*\(|\b(?:Decimal|Percent|Currency)Pipe\b|\bformat(?:Number|Percent|Currency)\s*\(/g, 'a number formatted on the screen; the API formats every figure and the screen shows its text');
  }
  if (file.endsWith('.ts') && !relative.startsWith(SHELL_FOLDER)) {
    each(/\b401\b/g, `a 401 literal; ${SHELL_FOLDER} alone handles a refused call`);
    each(/\.status\s*[!=]==?(?!=)(?!\s*['"`])/g, `a comparison with .status; ${SHELL_FOLDER} alone reads the answer of a call`);
    if (relative !== GUIDE_STATE && relative !== GUIDE_SPEC) each(/\bsessionStorage\b/g, `sessionStorage; ${SHELL_FOLDER} alone keeps the session`);
  }
  if (file.endsWith('.ts')) each(/\borientation\s*\.\s*lock\b/g, 'orientation.lock; the screen works in either orientation and never locks it');
  if (!spec && file.endsWith('.ts') && relative !== GUIDE_STATE) each(/\blocalStorage\b/g, 'localStorage; nothing is kept beyond the tab, and the session is in sessionStorage alone');
  if (!spec && file.endsWith('.ts')) each(/\bstyles\s*:/g, 'an inline `styles:`; a stylesheet lives in a .css file');
  if (!spec && file.endsWith('.ts') && relative !== ICON_COMPONENT) {
    each(/\b(?:from|import)\s*\(?\s*['"]lucide(?=['"/])/g, `lucide imported outside ocu-icon; only ${ICON_COMPONENT} draws the eight icons`);
  }

  if (css) {
    each(/(?<![\w-])text-overflow\s*:[^;}]*\bellipsis\b/g, 'text-overflow: ellipsis; long text wraps and is never cut');
    each(/(?<![\w-])(?:-webkit-)?line-clamp\s*:/g, 'line-clamp; long text wraps and is never cut');
    each(/(?<![\w-])overflow(?:-(?:x|y|block|inline))?\s*:[^;}]*\b(?:auto|scroll|overlay)\b/g, 'overflow auto or scroll; nothing on the screen scrolls inside another region');
    each(/(?<![\w.])(?:\d+\.?\d*|\.\d+)px\b/gi, 'a px unit; sizes come from the generated rem tokens');
    each(/(?<![\w.])(?:\d+\.?\d*|\.\d+)(?:pt|pc|cm|mm|in|q)\b/gi, 'an absolute unit; sizes come from the generated rem tokens');
    each(new RegExp(`(?<![\\w-])(?:height|block-size)\\s*:[^;}]*var\\(\\s*--spacing-(?:${CONTROL_HEIGHTS.join('|')})(?![\\w-])`, 'g'), 'a bar, row, pill or control height is a min-height');
    each(/(?<![\w-])(?:-[a-z]+-)?box-shadow\s*:[^;}]*/g, (match) => {
      const value = match[0].slice(match[0].indexOf(':') + 1);
      const oneShadowLayer = value.includes('var(--color-shadow)') && !value.includes(',') && !/var\(\s*--colors?-(?!shadow\))/.test(value);
      return oneShadowLayer ? null : 'a box-shadow; only one layer in var(--color-shadow) may cast one';
    });
    each(/(?<![\w-])(?:-[a-z]+-)?text-shadow\s*:/g, 'a text-shadow; the screen is flat');
    each(/(?<![\w-])(?:-[a-z]+-)?(?:backdrop-)?filter\s*:/g, 'a filter; the screen is flat');
    each(/\bblur\s*\(/g, 'blur(; the screen is flat');
    each(/\b[\w-]*gradient\s*\(/g, 'a gradient; the screen is flat');
    each(/(?<![\w-])text-decoration(?:-style)?\s*:[^;}]*\b(?:dotted|dashed|double|wavy)\b/g, 'a text-decoration style other than solid');
    for (const rule of rulesOf(code)) {
      if (!/:(?:hover|active)\b/.test(rule.selector)) continue;
      let at = rule.index;
      for (const declaration of rule.body.split(';')) {
        const property = declaration.split(':')[0].trim();
        if (property !== '' && property !== 'background-color' && property !== 'border-color') {
          add(at + declaration.length - declaration.trimStart().length, `a :hover or :active rule sets ${property}; hover and press change only background-color and border-color`);
        }
        at += declaration.length + 1;
      }
    }
  }
  return findings;
}

export function lintScreen(webDir) {
  const source = path.join(webDir, 'src');
  const generated = path.join(source, 'generated') + path.sep;
  const findings = [];
  for (const file of files(source, '.ts')) {
    if (file.startsWith(generated)) continue;
    const text = fs.readFileSync(file, 'utf8');
    const name = path.relative(webDir, file);
    text.split('\n').forEach((line, index) => {
      for (const pattern of NETWORK) {
        if (pattern.test(line)) findings.push(`${name}:${index + 1}: ${pattern.source} is the generated client's alone`);
      }
      if (!file.endsWith('.spec.ts') && /\btemplate\s*:/.test(line)) findings.push(`${name}:${index + 1}: an inline template; a template lives in an .html file`);
    });
  }
  for (const file of files(path.join(source, 'app'), '.html')) {
    findings.push(...textFindings(path.relative(webDir, file), fs.readFileSync(file, 'utf8')));
  }
  for (const extension of ['.css', '.ts', '.html']) {
    for (const file of files(source, extension)) {
      if (!file.startsWith(generated)) findings.push(...lookFindings(path.relative(webDir, file), fs.readFileSync(file, 'utf8')));
    }
  }
  return findings;
}

if (process.argv[1] && fs.realpathSync(process.argv[1]) === fs.realpathSync(fileURLToPath(import.meta.url))) {
  const webDir = process.argv[2] ? path.resolve(process.argv[2]) : path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
  const findings = lintScreen(webDir);
  for (const finding of findings) console.error(`lint: ${finding}`);
  if (findings.length > 0) process.exitCode = 1;
  else console.log('lint: no network call outside the generated client, no literal text in a template, and the look held (tokens only, flat, rem sizes, no theme control, no cut or scrolling text, no hover or gesture listener, one date and time formatter, no number formatter, no orientation lock, and 401s and sessionStorage only in the shell, apart from two keys in the service of the guide)');
}
