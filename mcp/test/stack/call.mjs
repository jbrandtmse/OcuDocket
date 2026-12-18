// One tool call through the server over stdio, for a caller that cannot load the server's test support itself (the browser spec's
// loader): it starts the server with the account of the environment, calls the tool once, and prints the tools/call result as one JSON
// line. Not a *.test.mjs: it needs a stack.
//   OCUDOCKET_MCP_URL=<address> OCUDOCKET_MCP_USER=<name> OCUDOCKET_MCP_PASSWORD=<password> node test/stack/call.mjs <tool> '<arguments as JSON>'
// Exits 0 with the result on stdout (an error result included), or 1 with one line on stderr.
import { serverEnv, startServer } from '../support.mjs';

const { OCUDOCKET_MCP_URL: address, OCUDOCKET_MCP_USER: user, OCUDOCKET_MCP_PASSWORD: password } = process.env;
const [tool, args] = process.argv.slice(2);
if (!address || !user || !password || !tool || args === undefined) {
  console.error('OCUDOCKET_MCP_URL, OCUDOCKET_MCP_USER and OCUDOCKET_MCP_PASSWORD must be set, and a tool and its arguments given.');
  process.exit(2);
}

const server = startServer(serverEnv(new URL(address).origin, user, password));
let code = 0;
try {
  await server.initialize();
  console.log(JSON.stringify(await server.callTool(tool, JSON.parse(args))));
} catch (error) {
  const said = server.output().stderr.trim().split('\n').pop() ?? '';
  const why = error instanceof Error ? error.message : String(error);
  console.error(said !== '' && !said.includes(password) ? `${why}; the server said: ${said}` : why);
  code = 1;
} finally {
  await server.close();
}
process.exit(code);
