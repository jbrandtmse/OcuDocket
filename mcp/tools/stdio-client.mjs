// The one MCP client over stdio: it starts the server as a person's client would (`node src/server.ts` in the mcp folder, with the
// environment given) and speaks newline-delimited JSON-RPC on its stdio. The tests (test/support.mjs) and the canned request
// (canned-request.mjs) both use it. It generates nothing and calls no network itself.
import { spawn } from 'node:child_process';
import path from 'node:path';
import readline from 'node:readline';
import { fileURLToPath } from 'node:url';

const MCP_DIR = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

/** The message of the error that every call still waiting gets when the server exits. */
export const SERVER_EXITED = 'the server exited';

/**
 * Starts the server with `env` and returns the client: `initialize()`, `listTools()`, `callTool(name, args)`, `close()`, `exited` (resolves
 * the exit code) and `output()` ({ stdout, stderr } so far). `clientName` is what the client calls itself in `initialize`.
 */
export function startStdioServer({ env, clientName }) {
  const child = spawn(process.execPath, ['src/server.ts'], { cwd: MCP_DIR, env, stdio: ['pipe', 'pipe', 'pipe'] });
  let stdout = '';
  let stderr = '';
  const pending = new Map();
  let nextId = 1;
  child.stderr.setEncoding('utf8');
  child.stderr.on('data', (chunk) => {
    stderr += chunk;
  });
  child.stdout.setEncoding('utf8');
  child.stdout.on('data', (chunk) => {
    stdout += chunk;
  });
  // A message written after the server has exited is dropped (EPIPE); the exit rejects every call still pending.
  child.stdin.on('error', () => {});
  readline.createInterface({ input: child.stdout }).on('line', (line) => {
    let message;
    try {
      message = JSON.parse(line);
    } catch {
      return;
    }
    if (message.id !== undefined && pending.has(message.id)) {
      const { resolve } = pending.get(message.id);
      pending.delete(message.id);
      resolve(message);
    }
  });
  const exited = new Promise((resolve) => {
    child.on('close', (code) => {
      for (const { reject } of pending.values()) reject(new Error(SERVER_EXITED));
      pending.clear();
      resolve(code);
    });
  });
  const send = (message) => child.stdin.write(`${JSON.stringify(message)}\n`);
  const request = (method, params) =>
    new Promise((resolve, reject) => {
      const id = nextId++;
      pending.set(id, { resolve, reject });
      send({ jsonrpc: '2.0', id, method, params });
    });
  return {
    exited,
    output: () => ({ stdout, stderr }),
    async initialize() {
      const answer = await request('initialize', { protocolVersion: '2025-06-18', capabilities: {}, clientInfo: { name: clientName, version: '0.0.0' } });
      send({ jsonrpc: '2.0', method: 'notifications/initialized' });
      return answer.result;
    },
    async listTools() {
      return (await request('tools/list', {})).result.tools;
    },
    /** The tools/call result: { content, isError? }. With no args the message has no `arguments` key. */
    async callTool(name, args) {
      const answer = await request('tools/call', { name, arguments: args });
      if (answer.error) throw new Error(`${name}: ${answer.error.message}`);
      return answer.result;
    },
    async close() {
      child.stdin.end();
      const timer = setTimeout(() => child.kill(), 5000);
      const code = await exited;
      clearTimeout(timer);
      return code;
    },
  };
}
