// Writes mcp/generated/api.ts: the client of the contract, from the screen's own generator (web/tools/gen-api.mjs) with the MCP
// server's transport in place of the screen's. The root is OCD_ROOT when set, else the parent of mcp/. Run alone, it prints one line.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { GeneratorError, writeAtomic } from '../../web/tools/common.mjs';
import { generateApi } from '../../web/tools/gen-api.mjs';

const MCP_DIR = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

/** The transport text the generated client is built on: the server's own, imported rather than written into the file. */
export const TRANSPORT = "import { ApiTransport } from '../src/transport.ts';\n";

/** Generates the client into <mcpDir>/generated; returns the file written. */
export function generate({ root = process.env.OCD_ROOT ? path.resolve(process.env.OCD_ROOT) : path.resolve(MCP_DIR, '..'), mcpDir = MCP_DIR } = {}) {
  const [{ name, content }] = generateApi({ root, transport: TRANSPORT });
  const file = path.join(mcpDir, 'generated', name);
  if (!fs.existsSync(file) || fs.readFileSync(file, 'utf8') !== content) writeAtomic(file, content);
  return file;
}

if (process.argv[1] && fs.realpathSync(process.argv[1]) === fs.realpathSync(fileURLToPath(import.meta.url))) {
  try {
    const file = generate();
    console.log(`generate: wrote ${path.relative(MCP_DIR, file)}`);
  } catch (error) {
    if (!(error instanceof GeneratorError)) throw error;
    console.error(error.message);
    process.exitCode = 1;
  }
}
