// Runs the five generators (tokens, strings, api, areas, examples). Output goes to web/src/generated/, which is never committed.
//   node tools/generate.mjs            writes every output
//   node tools/generate.mjs --check    exits 1, naming the file, when an output on disk differs from a fresh run
// The repository root is OCD_ROOT when set, else the parent of the web folder.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { GeneratorError, repositoryRoot, writeAtomic } from './common.mjs';
import { generateApi } from './gen-api.mjs';
import { generateAreas } from './gen-areas.mjs';
import { generateExamples } from './gen-examples.mjs';
import { generateStrings } from './gen-strings.mjs';
import { generateTokens } from './gen-tokens.mjs';

export const GENERATORS = [generateTokens, generateStrings, generateApi, generateAreas, generateExamples];

/** Every output of a fresh run as { name, content }; throws a GeneratorError (nothing is written by this function). */
export function generateAll({ webDir, root }) {
  return GENERATORS.flatMap((generator) => generator({ webDir, root }));
}

/** The names of the outputs that differ from a fresh run, or are missing. */
export function drift({ webDir, root }) {
  const folder = path.join(webDir, 'src', 'generated');
  return generateAll({ webDir, root })
    .filter(({ name, content }) => {
      const file = path.join(folder, name);
      return !fs.existsSync(file) || fs.readFileSync(file, 'utf8') !== content;
    })
    .map(({ name }) => `src/generated/${name}`);
}

export function main(argv, webDir) {
  const root = repositoryRoot(webDir);
  try {
    if (argv.includes('--check')) {
      const drifted = drift({ webDir, root });
      if (drifted.length > 0) {
        console.error(`generate: out of date: ${drifted.join(', ')}`);
        return 1;
      }
      console.log('generate: every output is current');
      return 0;
    }
    const outputs = generateAll({ webDir, root });
    for (const { name, content } of outputs) writeAtomic(path.join(webDir, 'src', 'generated', name), content);
    console.log(`generate: wrote ${outputs.map(({ name }) => name).join(', ')}`);
    return 0;
  } catch (error) {
    if (error instanceof GeneratorError) {
      console.error(`generate: ${error.message}`);
      return 1;
    }
    throw error;
  }
}

if (process.argv[1] && fs.realpathSync(process.argv[1]) === fs.realpathSync(fileURLToPath(import.meta.url))) {
  process.exitCode = main(process.argv.slice(2), path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..'));
}
