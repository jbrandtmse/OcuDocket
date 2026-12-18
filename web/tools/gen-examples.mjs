// Examples: the README's example call of the next-expiring-lot API, read from the recorded answers of the install's dataset
// (expected/supplied/<date>/step-1-engine.json). The screen shows the example's part before any call is made, and no source file
// states it: the one `next-expiring.found.part` across those files is written to a generated file.
import fs from 'node:fs';
import path from 'node:path';

import { GENERATED_HEADER, GeneratorError, jsonAscii } from './common.mjs';

export const OUTPUT = 'examples.ts';

const FIGURE = 'next-expiring.found.part';
const FOLDER = path.join('expected', 'supplied');
const FILE = 'step-1-engine.json';

/**
 * Every found case of the recorded answers under root, by date folder in name order: { day, part, figures }, with the file's
 * figures. Throws a GeneratorError when a file is not JSON; `examplesSource` refuses none, several and a part that is no text.
 */
export function exampleParts(root) {
  const base = path.join(root, FOLDER);
  const days = fs.existsSync(base) ? fs.readdirSync(base, { withFileTypes: true }).filter((entry) => entry.isDirectory()).map((entry) => entry.name).sort() : [];
  const found = [];
  for (const day of days) {
    const file = path.join(base, day, FILE);
    if (!fs.existsSync(file)) continue;
    let figures;
    try {
      figures = JSON.parse(fs.readFileSync(file, 'utf8')).figures;
    } catch (error) {
      throw new GeneratorError(`examples: ${FOLDER}/${day}/${FILE} is not JSON: ${error.message}`);
    }
    if (figures !== null && typeof figures === 'object' && Object.hasOwn(figures, FIGURE)) found.push({ day, part: figures[FIGURE], figures });
  }
  return found;
}

export function examplesSource(root) {
  const found = exampleParts(root);
  if (found.length === 0) throw new GeneratorError(`examples: no ${FOLDER}/*/${FILE} holds ${FIGURE}`);
  if (found.length > 1) throw new GeneratorError(`examples: ${FIGURE} is in ${found.length} files (${found.map(({ day }) => day).join(', ')}), and the example needs exactly one`);
  const { day, part } = found[0];
  if (typeof part !== 'string' || part === '') throw new GeneratorError(`examples: ${FIGURE} of ${FOLDER}/${day}/${FILE} is not text`);
  return `${GENERATED_HEADER}\nexport const nextExpiringExample = { part: ${jsonAscii(part)} } as const;\n`;
}

export function generateExamples({ root }) {
  return [{ name: OUTPUT, content: examplesSource(root) }];
}
