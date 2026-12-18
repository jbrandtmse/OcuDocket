// The contrast check: every pairing of DESIGN.md's two contrast tables, computed from the front matter's colors in both modes
// (WCAG 2.1 relative luminance). A text pairing needs 4.5, a large text, boundary or mark pairing 3, and the ratio the table
// prints must be the computed one to two decimals. A color with an alpha channel (scrim, shadow) is not paired.
import { parseFrontMatter } from './gen-tokens.mjs';

/** The grounds and soft fills that "any ground or soft fill" stands for. */
export const GROUNDS = ['canvas', 'surface', 'sunken', 'header', 'action-soft', 'success-soft', 'warning-soft', 'neutral-soft'];

function channel(byte) {
  const value = byte / 255;
  return value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4;
}

/** The relative luminance of a 6-digit hex color. */
export function luminance(hex) {
  const [r, g, b] = [1, 3, 5].map((at) => channel(Number.parseInt(hex.slice(at, at + 2), 16)));
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

export function ratio(foreground, background) {
  const [high, low] = [luminance(foreground), luminance(background)].sort((a, b) => b - a);
  return (high + 0.05) / (low + 0.05);
}

/** The rows of the two contrast tables: [{ floor, text, foreground, backgrounds: [name], light, dark, lowest }]. */
export function contrastRows(designText) {
  const start = designText.indexOf('\n### Contrast');
  if (start < 0) throw new Error('contrast: DESIGN.md has no Contrast section');
  const end = designText.indexOf('\n## ', start);
  const rows = [];
  let floor = null;
  for (const line of designText.slice(start, end < 0 ? undefined : end).split('\n')) {
    const header = /^\| (?:Text pairing|Large text, boundary or mark) \(floor ([\d.]+):1\)/.exec(line);
    if (header) {
      floor = Number(header[1]);
      continue;
    }
    const row = /^\| (.+?) \| ([\d.]+) \| ([\d.]+) \|$/.exec(line);
    if (!row || floor === null) continue;
    const names = [...row[1].matchAll(/`([\w-]+)`/g)].map((match) => match[1]);
    const lowest = row[1].includes('any ground or soft fill');
    if (names.length < (lowest ? 1 : 2)) throw new Error(`contrast: cannot read the pairing "${row[1]}"`);
    rows.push({ floor, text: row[1], foreground: names[0], backgrounds: lowest ? GROUNDS : [names[1]], light: Number(row[2]), dark: Number(row[3]), lowest });
  }
  if (rows.length < 20) throw new Error(`contrast: only ${rows.length} rows read from the Contrast section`);
  return rows;
}

/** A line per pairing that falls under its floor or whose printed ratio is not the computed one; empty when all hold. */
export function contrastFindings(designText) {
  const colors = new Map(parseFrontMatter(designText).colors);
  const value = (name, mode) => {
    const hex = mode === 'dark' && colors.has(`${name}-dark`) ? colors.get(`${name}-dark`) : colors.get(name);
    if (!/^#[0-9A-Fa-f]{6}$/.test(hex ?? '')) throw new Error(`contrast: ${name} is not an opaque 6-digit color`);
    return hex;
  };
  const findings = [];
  for (const row of contrastRows(designText)) {
    for (const mode of ['light', 'dark']) {
      const ratios = row.backgrounds.map((background) => ratio(value(row.foreground, mode), value(background, mode)));
      const computed = Math.min(...ratios);
      const label = `${row.foreground} on ${row.lowest ? 'any ground or soft fill (the lowest)' : row.backgrounds[0]}, ${mode}`;
      if (computed < row.floor) findings.push(`${label}: ${computed.toFixed(2)} is under ${row.floor}`);
      if (Math.abs(computed - row[mode]) > 0.011) findings.push(`${label}: DESIGN.md prints ${row[mode]} and the colors give ${computed.toFixed(2)}`);
    }
  }
  return findings;
}
