// The entry: read the configuration, sign in, then serve MCP on stdio. Run as `node src/server.ts` from mcp/ (not through npm, which
// writes to stdout). Nothing is written to stdout but the protocol. A configuration or sign-in failure is one line on stderr and exit
// code 1. The generated client (`node tools/generate.mjs`) and the packages (`npm ci`) must be in place before the server starts: a
// missing client is the first thing checked, before the configuration is read, and says so in one line (CLIENT_MISSING).
import fs from 'node:fs';
import { McpServer } from '@modelcontextprotocol/server';
import { serveStdio } from '@modelcontextprotocol/server/stdio';
import { readConfig } from './config.ts';
import { CLIENT_MISSING } from './lines.ts';
import type { Session } from './session.ts';
import { registerTools } from './tools.ts';

async function main(): Promise<void> {
  if (!fs.existsSync(new URL('../generated/api.ts', import.meta.url))) {
    process.stderr.write(`${CLIENT_MISSING}\n`);
    process.exitCode = 1;
    return;
  }
  // session.ts imports the generated client, so it is loaded only once the client is known to be there.
  const { Session } = await import('./session.ts');
  let session: Session;
  try {
    session = new Session(readConfig(process.env));
    await session.start();
  } catch (error) {
    process.stderr.write(`${error instanceof Error ? error.message : String(error)}\n`);
    process.exitCode = 1;
    return;
  }
  const client = session.client;
  await serveStdio(() => {
    const server = new McpServer({ name: 'ocudocket', version: '1.0.1' }, { capabilities: { tools: {} } });
    registerTools(server, client);
    return server;
  });
}

await main();
