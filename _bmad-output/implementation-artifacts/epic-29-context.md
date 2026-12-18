# Epic 29 Context: The MCP server and the canned request

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

A developer reaches the same decisions Sam's screen shows from their own MCP client. They read the decision list and its figures, approve a decision by naming the option and repeating its amount, and run one command, with no model and no API key, that shows the server working. The MCP server is a thin, rule-free layer over OcuDocket's REST API contract, so the screen, the API and an assistant always see the same decisions, order, figures and wording. The closing burn-down makes the README's MCP commands proven by a test, not only written down, before the assembled README is checked for release.

## Stories

- Story 29.1: Read Sam's decisions and the task figures through MCP tools
- Story 29.2: Approve a decision through MCP, naming the option and its amount
- Story 29.3: Run the canned request with one command and no model
- Story 29.4: Epic 29 burn-down

## Requirements & Constraints

- **Six tools over the contract:** the decision list; one decision with its options, reasons and numbers; the next-expiring lot for a part; the on-time share by supplier; the storm warning (with the soft goods block when the API serves one); and Approve. Tools return the API's sentences and display figures. They add no rule and no wording of their own, apart from the Approve guard lines.
- **Same answer everywhere:** for the same as-of date, each read tool returns the same decisions, order and figures as the call the screen uses. An unknown part or an invalid date returns the API's plain error message and code.
- **Approve guard:** the tool applies nothing unless the request names the option and repeats its amount. For an option with no amount, the request must name the option and state that it has none. A valid request goes through the screen's Approve call, carrying the amount. A decision already approved elsewhere returns the API's refusal with the current decision list. The log entry reads "Channel: MCP server", with the account's full name.
- **Canned request:** `node canned-request.mjs` in `mcp/` (or `node mcp/canned-request.mjs` from the repository's folder). It reads `OCUDOCKET_MCP_URL`, `OCUDOCKET_MCP_USER` and `OCUDOCKET_MCP_PASSWORD`, and there is no default account. It checks the packages, always brings the generated client up to date, starts the server, lists the tools, calls `list_decisions` and prints the answer as served. With the fresh-install account (`sam` / `ocudocket`), the printed list equals `GET /v1/decisions`. No password ever reaches stdout or stderr.
- **Prerequisites (DW-563, resolved in 29.3):** the server starts only after `npm ci` and client generation, and generation needs Python 3 (`python3`, `ci/contract.py`). The canned request stops with a plain line when the packages are missing (line P) or the generator fails (line G). The README names Node.js 26 and Python 3.
- **Not shipped with the product:** the install does not start the server, and the image and the IPM package do not include it. It has no container and is not on the online demo.
- **README part `docs/readme/45-mcp.md`:** it holds two fenced blocks tagged `ci-run: mcp-packages` (`cd mcp` then `npm ci`) and `ci-run: mcp-canned` (the env-var line plus `node canned-request.mjs`, run in `mcp/`). It never calls the server the first ("we found none as of November 28, 2026" where compared) and never says OcuDocket contains a model. The README check must pass. Wording corrections proposed by review (DW-577) are the owner's call and are not part of 29.4.
- **Burn-down (29.4, DW-579, owner answer U-186):** no check runs the two `ci-run` blocks today, and DW-579 must close before Story 30.2 checks the assembled README. On a fresh install of the supplied dataset, on the stack the tier 3 MCP test already installs, a test takes both blocks from the README file and runs them in one shell, in order, from the repository's folder of a copy of the tree. It changes only the address and the account to the stack's. Both blocks must exit 0, and the printed list must equal the decision-list call, so a broken README block turns the test red. No held file changes.
- **Retro fixes riding in 29.4 (action item 4):** (a) starting `node src/server.ts` directly without `generated/` prints one plain stderr line, not a raw `ERR_MODULE_NOT_FOUND` stack trace; (b) narrow the stdout password check in `mcp/test/stack/reads.mjs` so a legitimate `/ocudocket/` in an answer cannot fail it; (c) the header of `ci/tier3/mcp-reads.test.sh` names the canned request (and now the README blocks); (d) the `mcp/package.json` description names the approve tool.
- **Public text:** every committed file becomes public. Use US spellings, name no other contest entry, never quote InterSystems reference source, never commit credentials, and never describe how an account or the image could be attacked.

## Technical Decisions

- **Package:** Node package in `mcp/`, stdio, `@modelcontextprotocol/server` 2.4.0, Node.js 26 LTS. It is new code and uses none of the owner's existing MCP servers. `src/` is six files, and `transport.ts` is the only module that calls `fetch` (pinned by `mcp/test/source-rules.test.mjs`). Every `.mjs` is ASCII.
- **Contract-first client:** generated from `contract/` by `mcp/tools/generate.mjs`, which reuses `web/tools/gen-api.mjs` and `web/tools/common.mjs`. So the server runs only from a full repository checkout. Generated files and `node_modules` are never committed. A new call goes into the contract first.
- **API shape:** base `/ocudocket/api/v1`, envelope with `asOf`, `dataset`, `stateVersion` and `data`; errors carry `code` and `message`; money is a two-place decimal string.
- **Sign-in:** tokens only, via the platform's token call. It sends `X-OcuDocket-Channel: mcp` on every call and signs in again once on a 401.
- **Approve tool reading (veto ruling U-181, DW-566 open):** it reads the decision before the press and lists the decisions after a `not-open` refusal, so it makes more than one call. The server-side press path is unchanged. A refusal is a 409, a failed press is a 200 with `outcome: failed`, and no outcome within 45 s is a 503 `no-outcome`.
- **Stdio client:** one module, `mcp/tools/stdio-client.mjs`, shared by the tests and the canned request. Extend it; never copy it.
- **Tests:** `mcp/**/*.test.mjs` run under `ci/mcp-tests.sh` (`node --test`) in Epic 1's static job. They are stub-backed and run with an environment of PATH (plus TMPDIR) and the three variables only. Real-stack proof of the canned request runs inside `ci/tier3/mcp-reads.test.sh` (ruling U-183), which installs its own stack (steps 1 and 2a) through `ci/stack.sh`, runs `npm ci --ignore-scripts` and the generator, then `mcp/test/stack/reads.mjs`, and prints `mcp_reads_fails=<n>`. The 29.4 ruling places the README-block run in that script, which this epic owns. Stacks start only through `ci/stack.sh`, never on a dev slot or port 52773. This epic adds no CI job.
- **Held files (read and run, never edit):** `.github/workflows/ci.yml`, `ci/tier.sh`, `ci/install-tier/lib.sh` (its `run_block` runs ci-run blocks but is held by Epics 17 and 18), `ci/static-checks.sh` (it checks only that each block has its marker), `ci/tests/package-files.test.sh`, `ci/linux-static.sh`, and the server's API, log and screen sources. The tier 3 job's time limit in held `ci.yml` has no term for the MCP scripts yet (DW-562). Adding work to `mcp-reads.test.sh` lengthens that run.

## UX & Interaction Patterns

- **UJ-5, "Riley's assistant":** Riley runs the canned request and compares it with Sam's screen, then connects an assistant and approves through the tool. On Sam's screen, with no reload, the row is gone and the count is one lower, with no message and no "Changed" mark. A decision open on the screen turns read-only at the next status check, and an Approve pressed before that check gets the one refusal message.

## Cross-Story Dependencies

- Stories 29.1 to 29.3 are done (29.1: package, client, sign-in, read tools; 29.2: Approve; 29.3: canned request, its tests, README part).
- 29.4 builds on 29.3's canned request, README part and tier 3 stack check. It must land before Story 30.2's assembled-README check (U-186). The README wording corrections (DW-577) and the spine's AD-25 reading (DW-566) stay with the owner and the orchestrator.
