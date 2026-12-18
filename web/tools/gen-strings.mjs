// Strings: every key of the text catalogs (ci/catalogs.py dump) with its text, typed as const.
import { GENERATED_HEADER, GeneratorError, jsonAscii, runCi } from './common.mjs';

export const OUTPUT = 'strings.ts';

export function stringsSource(dumpText) {
  let entries;
  try {
    entries = JSON.parse(dumpText);
  } catch (error) {
    throw new GeneratorError(`strings: the catalog dump is not JSON: ${error.message}`);
  }
  if (entries === null || typeof entries !== 'object' || Array.isArray(entries)) {
    throw new GeneratorError('strings: the catalog dump is not an object of keys and texts');
  }
  const lines = Object.entries(entries).map(([key, text]) => {
    if (typeof text !== 'string') throw new GeneratorError(`strings: ${key}: the text is not a string`);
    return `  ${jsonAscii(key)}: ${jsonAscii(text)},`;
  });
  return `${GENERATED_HEADER}\nexport const strings = {\n${lines.join('\n')}\n} as const;\n\nexport type StringKey = keyof typeof strings;\n`;
}

export function generateStrings({ root }) {
  return [{ name: OUTPUT, content: stringsSource(runCi(root, 'catalogs.py', ['dump', root])) }];
}
