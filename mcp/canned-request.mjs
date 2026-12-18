// The canned request: one command that shows the MCP server working, with no AI model and no API key. It generates the API client from
// the contract, starts the server over stdio with this process's environment, lists its tools, calls list_decisions and prints the
// answer as served.
//   OCUDOCKET_MCP_URL=<address> OCUDOCKET_MCP_USER=<name> OCUDOCKET_MCP_PASSWORD=<password> node canned-request.mjs
// (in the mcp folder, or as node mcp/canned-request.mjs from the repository's folder; the packages are installed once with npm ci).
// stdout: `tools/list`, the tool names one per line in the order the server lists them, `tools/call list_decisions`, and the tool's one
// text block exactly as served (one line of JSON). Nothing is parsed or reworded. Exit 0; exit 1 when the answer is an error (printed
// all the same) or when the packages are missing, the client cannot be generated or the server stops before it answers (stdout is
// empty then and stderr says why). The script makes no network call of its own: the server does.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { GeneratorError } from '../web/tools/common.mjs';
import { CLIENT_NOT_GENERATED, PACKAGES_MISSING } from './src/lines.ts';
import { generate } from './tools/generate.mjs';
import { SERVER_EXITED, startStdioServer } from './tools/stdio-client.mjs';

const MCP_DIR = path.dirname(fileURLToPath(import.meta.url));

// The packages are installed when every dependency of package.json is in node_modules.
const { dependencies = {} } = JSON.parse(fs.readFileSync(path.join(MCP_DIR, 'package.json'), 'utf8'));
if (Object.keys(dependencies).some((name) => !fs.existsSync(path.join(MCP_DIR, 'node_modules', name, 'package.json')))) {
  console.error(PACKAGES_MISSING);
  process.exit(1);
}

try {
  generate({ mcpDir: MCP_DIR });
} catch (error) {
  if (!(error instanceof GeneratorError)) throw error;
  console.error(CLIENT_NOT_GENERATED);
  console.error(error.message);
  process.exit(1);
}

const password = process.env.OCUDOCKET_MCP_PASSWORD ?? '';
const server = startStdioServer({ env: process.env, clientName: 'ocudocket-canned-request' });
let code = 0;
try {
  await server.initialize();
  const names = (await server.listTools()).map((tool) => tool.name);
  const result = await server.callTool('list_decisions', {});
  if (!Array.isArray(result.content) || result.content.length !== 1 || result.content[0].type !== 'text') throw new Error('the answer is not one text block');
  process.stdout.write(`tools/list\n${names.map((name) => `${name}\n`).join('')}tools/call list_decisions\n${result.content[0].text}\n`);
  if (result.isError) code = 1;
} catch (error) {
  // When the server stopped, its own last line says why; after a crash, whose last line is Node's version, the error's line does. It is
  // printed unless it holds the password. Any other failure prints its own message.
  const why = error instanceof Error ? error.message : String(error);
  const lines = why === SERVER_EXITED ? server.output().stderr.trim().split('\n') : [''];
  const last = lines[lines.length - 1];
  const said = /^Node\.js v\d/.test(last) ? (lines.find((line) => /^\w*Error\b/.test(line)) ?? '') : last;
  console.error(said !== '' && !(password !== '' && said.includes(password)) ? said : why);
  code = 1;
} finally {
  await server.close();
}
process.exitCode = code;
