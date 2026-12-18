import { inflateSync } from 'node:zlib';

// The text of each page of a PDF that Chromium prints, with no dependency: the objects are read with regular expressions, a stream
// that is FlateDecode is inflated with node:zlib, each font's ToUnicode CMap (bfchar and bfrange) maps the glyph codes a text
// operator shows to characters, and the text operators of a page's content are read in order. It reads only what Chromium writes: a
// PDF with no object streams, fonts that carry a ToUnicode map, and text shown with Tj, TJ, ' and ", or named by the ActualText of the
// marked-content span around the glyphs. A caller compares text with its whitespace removed, because the kerning of a run can split a
// word.

interface PdfObject {
  readonly dictionary: string;
  readonly stream: Buffer | null;
}

const OBJECT = /(?:^|[\r\n\s])(\d+) (\d+) obj\b/g;

// A stream's /Length: a direct number, or "N 0 R" (the number is the body of object N). A key such as /Length1 is not it.
const LENGTH = /\/Length(?![0-9A-Za-z])\s+(\d+)(?:\s+(\d+)\s+R\b)?/;

/** The /Length of the stream of object `id`, or a thrown error naming the object. The data is exactly that many bytes, so a deflate
 * stream whose last byte is 0x0d or 0x0a keeps it. */
function streamLength(id: number, dictionary: string, bodies: Map<number, string>): number {
  const match = LENGTH.exec(dictionary);
  if (match === null) throw new Error(`the stream of object ${id} has no /Length`);
  if (match[2] === undefined) return Number(match[1]);
  const body = bodies.get(Number(match[1]));
  const value = body === undefined ? null : /^\s*(\d+)\s*$/.exec(body);
  if (value === null) throw new Error(`the /Length of the stream of object ${id} (object ${match[1]}) is not a number`);
  return Number(value[1]);
}

function readObjects(pdf: Buffer): Map<number, PdfObject> {
  const text = pdf.toString('latin1');
  const objects = new Map<number, PdfObject>();
  const bodies = new Map<number, string>();
  const streams: Array<{ id: number; dictionary: string; from: number }> = [];
  const starts: Array<{ id: number; at: number; body: number }> = [];
  for (const match of text.matchAll(OBJECT)) starts.push({ id: Number(match[1]), at: match.index, body: match.index + match[0].length });
  for (const [index, start] of starts.entries()) {
    const limit = index + 1 < starts.length ? starts[index + 1].at : text.length;
    const streamAt = text.indexOf('stream', start.body);
    const hasStream = streamAt >= 0 && streamAt < limit && /^stream\r?\n/.test(text.slice(streamAt, streamAt + 8));
    if (!hasStream) {
      const body = text.slice(start.body, text.indexOf('endobj', start.body));
      objects.set(start.id, { dictionary: body, stream: null });
      bodies.set(start.id, body);
      continue;
    }
    streams.push({ id: start.id, dictionary: text.slice(start.body, streamAt), from: streamAt + (text[streamAt + 6] === '\r' ? 8 : 7) });
  }
  // Second pass: an indirect /Length names an object that may stand after the stream.
  for (const { id, dictionary, from } of streams) {
    let bytes = pdf.subarray(from, from + streamLength(id, dictionary, bodies));
    if (/\/FlateDecode/.test(dictionary)) bytes = inflateSync(bytes);
    objects.set(id, { dictionary, stream: bytes });
  }
  return objects;
}

const references = (text: string): number[] => Array.from(text.matchAll(/(\d+) \d+ R/g), (match) => Number(match[1]));

/** The text between the matching `<<` `>>` that follows `key` in the dictionary text, or an empty string. */
function nested(dictionary: string, key: string): string {
  const at = dictionary.indexOf(key);
  if (at < 0) return '';
  const open = dictionary.indexOf('<<', at);
  if (open < 0) return '';
  let depth = 0;
  for (let index = open; index < dictionary.length - 1; index += 1) {
    const pair = dictionary.slice(index, index + 2);
    if (pair === '<<') {
      depth += 1;
      index += 1;
    } else if (pair === '>>') {
      depth -= 1;
      index += 1;
      if (depth === 0) return dictionary.slice(open, index + 1);
    }
  }
  return '';
}

/** The page objects in reading order: the kids of the page tree, depth first. */
function pagesOf(objects: Map<number, PdfObject>): number[] {
  const catalog = Array.from(objects.values()).find((object) => /\/Type\s*\/Catalog\b/.test(object.dictionary));
  const tree = /\/Pages (\d+) \d+ R/.exec(catalog?.dictionary ?? '');
  const walk = (id: number): number[] => {
    const object = objects.get(id);
    if (object === undefined) return [];
    if (/\/Type\s*\/Page\b(?!s)/.test(object.dictionary)) return [id];
    const kids = /\/Kids\s*\[([^\]]*)\]/.exec(object.dictionary);
    return kids === null ? [] : references(kids[1]).flatMap(walk);
  };
  return tree === null ? [] : walk(Number(tree[1]));
}

/** A font's code width in bytes and its code to text map, from its ToUnicode CMap. */
interface FontMap {
  readonly width: number;
  readonly map: Map<number, string>;
}

const unicode = (hex: string): string => {
  let text = '';
  for (let index = 0; index + 4 <= hex.length; index += 4) text += String.fromCharCode(parseInt(hex.slice(index, index + 4), 16));
  return text;
};

function readCMap(cmap: string): FontMap {
  const map = new Map<number, string>();
  const space = /begincodespacerange\s*<([0-9a-fA-F]+)>/.exec(cmap);
  const width = space === null ? 2 : space[1].length / 2;
  for (const block of cmap.matchAll(/beginbfchar([\s\S]*?)endbfchar/g)) {
    for (const pair of block[1].matchAll(/<([0-9a-fA-F]+)>\s*<([0-9a-fA-F]+)>/g)) map.set(parseInt(pair[1], 16), unicode(pair[2]));
  }
  for (const block of cmap.matchAll(/beginbfrange([\s\S]*?)endbfrange/g)) {
    for (const range of block[1].matchAll(/<([0-9a-fA-F]+)>\s*<([0-9a-fA-F]+)>\s*(\[[^\]]*\]|<[0-9a-fA-F]+>)/g)) {
      const low = parseInt(range[1], 16);
      const high = parseInt(range[2], 16);
      if (range[3].startsWith('[')) {
        Array.from(range[3].matchAll(/<([0-9a-fA-F]+)>/g)).forEach((target, offset) => map.set(low + offset, unicode(target[1])));
      } else {
        const first = unicode(range[3].slice(1, -1));
        for (let code = low; code <= high; code += 1) map.set(code, first.slice(0, -1) + String.fromCharCode(first.charCodeAt(first.length - 1) + code - low));
      }
    }
  }
  return { width, map };
}

/**
 * The text of a shown `<hex>` string through the font's map; with no map a code is its own character. A `(literal)` string does not
 * come here: the page reader takes it as written, since Chromium shows its text as hex strings.
 */
function decode(hex: string, font: FontMap | undefined): string {
  const width = font?.width ?? 1;
  let text = '';
  for (let index = 0; index + width * 2 <= hex.length; index += width * 2) {
    const code = parseInt(hex.slice(index, index + width * 2), 16);
    text += font === undefined ? String.fromCharCode(code) : (font.map.get(code) ?? '');
  }
  return text;
}

const TOKEN = /<([0-9a-fA-F\s]*)>|\(((?:\\.|[^\\)])*)\)|\/([^\s/<>[\]()]+)|\[|\]|BT|ET|Tf|TJ|Tj|'|"|T\*|Td|TD|Tm|-?\d*\.?\d+|[A-Za-z*]+/g;

const ESCAPES: Record<string, string> = { n: '\n', r: '\r', t: '\t', b: '\b', f: '\f' };

/** A PDF text string, given as the bytes of a `<hex>` or `(literal)` string: UTF-16BE after its byte order mark, else a byte each. */
function textString(hex: string | undefined, literal: string | undefined): string {
  const bytes =
    hex !== undefined
      ? (hex.replace(/\s/g, '').match(/../g) ?? []).map((pair) => String.fromCharCode(parseInt(pair, 16))).join('')
      : (literal ?? '').replace(/\\([0-7]{1,3}|.)/g, (_, code: string) => (/^[0-7]/.test(code) ? String.fromCharCode(parseInt(code, 8)) : (ESCAPES[code] ?? code)));
  if (!bytes.startsWith('\u00fe\u00ff')) return bytes;
  let text = '';
  for (let index = 2; index + 1 < bytes.length; index += 2) text += String.fromCharCode(bytes.charCodeAt(index) * 256 + bytes.charCodeAt(index + 1));
  return text;
}

/**
 * The text of a page's content. A marked-content span with an ActualText (`/Span <</ActualText (1)>> BDC ... EMC`) reads as that text
 * in place of the glyphs it shows: Chromium writes one around a glyph that the font's ToUnicode map does not name, such as a
 * tabular numeral or a contextual alternate.
 */
function pageText(content: string, fonts: Map<string, FontMap>): string {
  const lines: string[] = [];
  let line = '';
  let font: FontMap | undefined;
  let name = '';
  const operands: string[] = [];
  let array: string[] | null = null;
  let actualNext = false;
  let actual: string | null = null;
  let depth = 0;
  let replacedAt: number | null = null;
  const show = (hex: string): string => decode(hex.replace(/\s/g, ''), font);
  for (const match of content.matchAll(TOKEN)) {
    const token = match[0];
    const isString = match[1] !== undefined || match[2] !== undefined;
    const valueOfActual = actualNext && isString;
    actualNext = false;
    if (valueOfActual) actual = textString(match[1], match[2]);
    else if (token === '[') array = [];
    else if (token === ']') {
      operands.push(array === null ? '' : array.join(''));
      array = null;
    } else if (match[1] !== undefined) (array ?? operands).push(show(match[1]));
    else if (match[2] !== undefined) (array ?? operands).push(match[2].replace(/\\(.)/g, '$1'));
    else if (match[3] !== undefined) {
      name = match[3];
      actualNext = name === 'ActualText';
    } else if (token === 'Tf') {
      font = fonts.get(name);
      operands.length = 0;
    } else if (token === 'Tj' || token === 'TJ' || token === "'" || token === '"') {
      if (replacedAt === null) line += operands.join('');
      operands.length = 0;
    } else if (token === 'BDC' || token === 'BMC') {
      depth += 1;
      if (actual !== null && replacedAt === null) {
        line += actual;
        replacedAt = depth;
      }
      actual = null;
      operands.length = 0;
    } else if (token === 'EMC') {
      if (replacedAt === depth) replacedAt = null;
      depth = Math.max(0, depth - 1);
      operands.length = 0;
    } else if (token === 'ET') {
      if (line !== '') lines.push(line);
      line = '';
      operands.length = 0;
    } else if (token === 'BT') operands.length = 0;
    else if (/^[A-Za-z*]+$/.test(token)) operands.length = 0;
  }
  if (line !== '') lines.push(line);
  return lines.join('\n');
}

/**
 * The text of each page of the PDF, in page order; the text blocks (BT to ET) of a page are separated by a line feed. A font may draw
 * "fi" or "fl" as one ligature glyph that its ToUnicode map gives as one character (U+FB01): the text is normalized (NFKC) so that it
 * reads as the letters that were written.
 */
export function pdfPages(bytes: Buffer): string[] {
  const objects = readObjects(bytes);
  const maps = new Map<number, FontMap>();
  const mapOf = (id: number): FontMap | undefined => {
    const cached = maps.get(id);
    if (cached !== undefined) return cached;
    const to = /\/ToUnicode (\d+) \d+ R/.exec(objects.get(id)?.dictionary ?? '');
    const stream = to === null ? null : (objects.get(Number(to[1]))?.stream ?? null);
    if (stream === null) return undefined;
    const made = readCMap(stream.toString('latin1'));
    maps.set(id, made);
    return made;
  };
  return pagesOf(objects).map((id) => {
    const page = objects.get(id)?.dictionary ?? '';
    const resources = /\/Resources (\d+) \d+ R/.exec(page);
    const dictionary = resources === null ? page : (objects.get(Number(resources[1]))?.dictionary ?? '');
    const fontDictionary = nested(dictionary, '/Font');
    const fonts = new Map<string, FontMap>();
    for (const font of fontDictionary.matchAll(/\/([^\s/<>[\]()]+) (\d+) \d+ R/g)) {
      const found = mapOf(Number(font[2]));
      if (found !== undefined) fonts.set(font[1], found);
    }
    const contents = /\/Contents\s*(\[[^\]]*\]|\d+ \d+ R)/.exec(page);
    const parts = contents === null ? [] : references(contents[1]);
    const content = parts.map((part) => objects.get(part)?.stream?.toString('latin1') ?? '').join('\n');
    return pageText(content, fonts).normalize('NFKC');
  });
}

/** Text as a caller compares PDF text: normalized (NFKC) with all whitespace removed, because the kerning of a run can split a word. */
export function squash(text: string | null): string {
  return (text ?? '').normalize('NFKC').replace(/\s+/g, '');
}
