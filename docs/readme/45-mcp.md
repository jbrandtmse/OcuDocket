## MCP server

OcuDocket has an optional MCP server, so that an MCP client can read the decision list and approve a decision. Its six tools are the decision list, one decision, the next-expiring lot for a part, the on-time share by supplier, the storm warning, and Approve. Each tool calls OcuDocket's API, so the client gets the same decisions, order and figures as Sam's screen. It runs on your own machine. The install does not start it, and the IPM package does not install it.

<details>
<summary>What the tools return, and how to set the MCP server up</summary>

The tools that read return the API's answer as JSON, except that the on-time share tool keeps only the on-time share by supplier. The Approve tool applies nothing unless the request names one of the decision's options and repeats its amount (null for an option with no amount); when OcuDocket refuses the press because the decision is no longer open, the tool also returns the current decision list.

The MCP server needs Node.js 26 and Python 3 on your machine. It signs in to a running install of OcuDocket with an account of that install, which it reads from three environment variables:

- `OCUDOCKET_MCP_URL`: the address of the install, for example `http://localhost:52773`.
- `OCUDOCKET_MCP_USER`: the account's name, for example `sam`.
- `OCUDOCKET_MCP_PASSWORD`: the account's password, for example `ocudocket`.

### The canned request

The canned request shows the MCP server working with one command, with no AI model and no API key. It starts the MCP server, lists its tools, calls the decision-list tool and prints the answer.

Install the MCP server's packages once, in the repository's folder:

<!-- ci-run: mcp-packages -->
```sh
cd mcp
npm ci
```

Then run the canned request in the `mcp` folder, with OcuDocket installed and running:

<!-- ci-run: mcp-canned -->
```sh
OCUDOCKET_MCP_URL=http://localhost:52773 OCUDOCKET_MCP_USER=sam OCUDOCKET_MCP_PASSWORD=ocudocket node canned-request.mjs
```

If your install uses another port, account or password, use yours.

It prints `tools/list` and the names of the six tools, then `tools/call list_decisions` and the decision list in JSON, as the API serves it: the same decisions, in the same order, with the same figures and the same as-of date as Sam's screen.

Each run also brings the API client that the MCP server uses up to date with the contract in `contract/`; that step needs Python 3. If the packages are not installed, the command says so and stops.

### Connect an MCP client

1. Install the packages and run the canned request once, as above. This writes the API client that the MCP server needs. Run `npm ci` and the canned request again after you update the repository.
2. In your MCP client, add a server that the client starts over stdio, with:
   - the command `node`;
   - one argument: the full path of `mcp/src/server.ts` in the repository's folder;
   - the three environment variables above, with the address and the account of your install.
3. Start the client again. It lists the six tools of the MCP server.

Keep the password in your client's own configuration on your machine, and do not commit it.

</details>
