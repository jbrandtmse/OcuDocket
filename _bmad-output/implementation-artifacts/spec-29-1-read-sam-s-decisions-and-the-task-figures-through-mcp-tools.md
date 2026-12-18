---
title: 'Story 29.1: Read Sam''s decisions and the task figures through MCP tools'
type: 'feature'
created: '2026-12-10'
status: 'done'
baseline_revision: 'd974da601e02320fcff3930099659078b6d599e3'
baseline_commit: 'd974da601e02320fcff3930099659078b6d599e3'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** A developer has no way to read OcuDocket's decisions and task figures from their own MCP client; `mcp/` holds only `.gitkeep`. Epic 29 needs a thin, rule-free MCP server over the API contract so an assistant sees exactly what Sam's screen sees.

**Approach:** A Node 26 package in `mcp/`, built directly on `@modelcontextprotocol/server` 2.4.0 over stdio, written in erasable-syntax TypeScript that Node runs as is. Its client is generated from `contract/` by the screen's own generator (`web/tools/gen-api.mjs`, extended to take another transport); it signs in with the platform's `login` call, sends `X-OcuDocket-Channel: mcp` on every call, signs in again once on a 401, and offers five read tools that each make ONE contract call and return the API's answer as served.

## Boundaries & Constraints

**Always:**
- Each tool makes exactly one contract call through the generated `ApiClient` and returns the API's JSON answer (the whole envelope: `asOf`, `asOfText`, `dataset`, `stateVersion`, `data`) as one text block, `JSON.stringify(answer)`, unchanged. The one exception is the on-time tool, which keeps only the KPI whose `id` is `OcuOnTime` in `data` (still an array; empty when the install has none).
- An API error answer is returned as an MCP tool error (`isError: true`) whose one text block is the API's error body `{code, message}` as JSON, unchanged.
- Tool input schemas only type the arguments (`uid`, `part` strings; `asOf` a plain string; `minimumDays` a plain number). Every value check is the API's, so an invalid date or minimum days gets the API's code and message, never the SDK's.
- Configuration from the environment only: `OCUDOCKET_MCP_URL` (any http or https address of the install; its origin is used), `OCUDOCKET_MCP_USER`, `OCUDOCKET_MCP_PASSWORD`. No default account. The password is never written to stdout, stderr, a log or a committed file.
- At start, before serving stdio, the server signs in with the generated client's `login` (`POST /ocudocket/api/login`, body `{user, password}`), then keeps the access token and sends it as a Bearer token. On a 401 from any call but `login` it signs in once more and repeats the call once; refused again, the call fails plainly. Calls refused together share one sign-in.
- Every request the server makes carries `X-OcuDocket-Channel: mcp`.
- Dependencies pinned exactly in `mcp/package.json`; `mcp/package-lock.json` committed; `node_modules/` and `mcp/generated/` never committed (nested `mcp/.gitignore`).
- Source is ASCII; non-ASCII only as escapes (Rule 14).

**Never:**
- No rule, sentence, number formatting, sorting, sum or field of the server's own in a tool answer (AD-4, AD-15, AD-25). Nothing hand-written calls `fetch` except `mcp/src/transport.ts`; no path literal of the API outside the generated client.
- No code of the owner's existing MCP servers (`@iris-mcp/*` or any other); no MCP client SDK package; no Approve tool (Story 29.2); no canned-request script or README part (Story 29.3).
- No edit to `contract/**`, `module.xml`, `Dockerfile`, `docker-compose.yml`, `docker/**`, `install.sh`, `ci/tier.sh`, `.github/**`, root `.gitignore`, or any file Epic 17 or 18 holds; no ObjectScript change.
- No tool, test or script on a dev slot or port 52773; a stack only through `ci/stack.sh`.
- No HTTP Basic from the server (tokens only, AD-16).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Start | env set, API accepts `login` | one `login` with the env's user and password, before any MCP message is read; then serves stdio | none |
| Missing config | one of the three variables unset or empty | nothing served; stderr `<NAME> is not set.`; exit 1 | password never printed |
| Bad URL | `OCUDOCKET_MCP_URL` not http(s) | stderr `OCUDOCKET_MCP_URL is not an http or https address.`; exit 1 | |
| Sign-in refused at start | `login` answers 401 | stderr `The sign-in to OcuDocket was refused (HTTP 401).`; exit 1 | |
| API unreachable | connection refused | at start: stderr `OcuDocket did not answer at <origin>.`, exit 1; in a tool: tool error with that line | |
| Decision list | `list_decisions` {} | the `listDecisions` answer, unchanged | |
| One decision | `get_decision` {uid} | the `getDecision(uid)` answer (options, reasons, numbers), unchanged | unknown uid: API's `not-found` body as tool error |
| Next-expiring lot | `get_next_expiring_lot` {part, asOf?, minimumDays?} | the `getNextExpiringLot` answer, unchanged; arguments passed as the query | unknown part: API's `unknown-part` body; bad date: API's `invalid-date` body |
| On-time share | `get_on_time_share` {} | the `listKpis` answer with `data` = the entries whose `id` is `OcuOnTime` (`[]` when none) | |
| Storm warning | `get_storm_warning` {} | the `getHumidity` answer, unchanged (a warning's `softGoods` passes through when served) | |
| Token expired | a read answers 401 once | one new `login`, the read repeated once, its answer returned | |
| Refused twice | read 401, `login` ok, read 401 again | tool error `The sign-in to OcuDocket was refused (HTTP 401).`; no third request | no loop |
| Error with no body | non-2xx, body not `{code, message}` | tool error `OcuDocket answered HTTP <status>.` | |
| Integration (Rule 1) | a fresh stack of the supplied dataset, steps 1 and 2a on | consumer `ci/tier3/mcp-reads.test.sh`, an MCP client over stdio, gets from each tool the same `asOf`, `dataset` and `data` (decisions, order, figures) as the direct API call | errors equal the API's bodies |

</intent-contract>

## Code Map

- `contract/*.json` -- READ ONLY (Epic 22 holds it). Operations: `listDecisions` GET `/v1/decisions`; `getDecision` GET `/v1/decisions/{uid}`; `getNextExpiringLot` GET `/v1/lots/next-expiring` (query `part` required, `asOf` date, `minimumDays` integer); `listKpis` GET `/v1/kpis` (Kpi `id`; the on-time KPI's id is `OcuOnTime`, `src/OcuDocket/Ops/OnTimeKpi.cls` `KpiName`); `getHumidity` GET `/v1/humidity` (Humidity: readings, `warnings[]`, each Warning's optional `softGoods`); `login` POST `/login` in `common.json` (servers url `/ocudocket/api`, body `{user, password}`, answer TokenPair `access_token`, `refresh_token`, `sub`, `iat`, `exp`). Errors: body `{code, message}`; `unknown-part` 404, `invalid-date` 400, `not-found` 404.
- `ci/contract.py bundle <file> <root>` -- bundles the contract (servers `/ocudocket/api`, paths `/login`, `/v1/...`); what the generator reads.
- `web/tools/gen-api.mjs` -- `apiSource(bundle)` emits types + `CLIENT_BASE` (the screen's `ApiError`/`ApiTransport`) + `class ApiClient extends ApiTransport` with one method per operationId calling `this.send<T>({ method, path, auth, body?, query?, header? })`; `generateApi({ root })`. EXTEND: optional transport text argument (default `CLIENT_BASE`, output byte-identical). Measured 2026-12-10: Node 26.8.1 refuses the screen's api.ts (`ERR_UNSUPPORTED_TYPESCRIPT_SYNTAX`, parameter properties; `--experimental-transform-types` is gone), and its `ApiError` drops the API's `message`.
- `web/tools/common.mjs` -- reuse `runCi`, `writeAtomic`, `GeneratorError`, `GENERATED_HEADER`.
- `web/tools/generators.test.mjs` -- 30 tests pin `apiSource` (run with `node --test tools/generators.test.mjs` in `web/`, no node_modules, 1.6 s).
- `web/tools/licenses.mjs` -- `checkLicenses(dir, root)` reads `<dir>/package.json`, `package-lock.json`, `license-exceptions.json`; reuse as is.
- `ci/mcp-tests.sh` / `ci/tests/mcp-tests.test.sh` -- runs `mcp/**/*.test.mjs` with `node --test` from `mcp/`, `npm ci --ignore-scripts` first when the lockfile exists; static job, no instance.
- `ci/tier.sh` (held, read only) -- runs every `ci/tier3/*.test.sh` with `OCD_TIER_STACK`, `OCD_TIER_URL`, `OCD_TIER_ROOT`; its own stack has steps 0 only (no decision, KPI or warning: useless for a comparison).
- `ci/tier3/settled-reset.test.sh` -- PATTERN for a script with a stack of its own: copy `ci/stack.sh info --name $OCD_TIER_STACK` `dir=` tree without `.env`, `up --name <own> --from <copy>`, fail unless `attempt=1` (DW-192), `info` for `url=`, trap `down`.
- `ci/install-tier/settings.sh` -- steps on with `--env 'OCUDOCKET_STEPS=1 2a'`. `ci/stack.sh info` prints `url=http://127.0.0.1:<port>/ocudocket/api`; a stack's account is the install default `sam` / `ocudocket` (`docs/readme/10-install.md`) unless its `.env` sets `OCUDOCKET_USER`/`OCUDOCKET_PASSWORD`.
- `expected/supplied/2026-12-11/step-1-engine.json` -- `next-expiring.found.part` = `PART001` (a part with a lot) for the stack comparison.
- `module.xml` (one Resource, seven FileCopy, none for `mcp/`), `Dockerfile` (eight COPY sources, none `mcp/` or `.`), `docker-compose.yml`, `docker/*`, `install.sh` -- read only; no `mcp` mention today. `ci/tests/package-files.test.sh` (held) pins them; run it read only.
- `ci/static-checks.sh` -- requires the path `mcp`; scans `mcp/` in the flag check and every untracked, unignored file in the license-spelling check (so `mcp/generated/` must be ignored).
- `ci/linux-static.sh` (held) -- copies the tree into the container, then `bash ci/mcp-tests.sh`; nothing to change.
- SDK 2.4.0 (spike, scratchpad, 2026-12-10): `McpServer` and `registerTool(name, { description, inputSchema: z.object(...) }, handler)` from `@modelcontextprotocol/server`; `serveStdio(() => server)` from `@modelcontextprotocol/server/stdio`; a hand-written newline-delimited JSON-RPC client (initialize `2025-06-18`, `notifications/initialized`, `tools/list`, `tools/call`) is served; a schema miss answers `isError` with the SDK's text. `tsc` 6.0.3 with `erasableSyntaxOnly` passed on a generated client that imports an MCP transport, and `node src/x.ts` ran it.

## Tasks & Acceptance

**Execution:**
- `web/tools/gen-api.mjs` -- give `apiSource(bundle, transport = CLIENT_BASE)` and `generateApi({ root, transport })` an optional transport text placed where `CLIENT_BASE` goes; nothing else changes -- the MCP client comes from the screen's generator (Rule 2); the screen's output stays byte-identical.
- `mcp/package.json` -- `"name": "ocudocket-mcp"`, `"private": true`, `"type": "module"`, `"engines": {"node": ">=26"}`, dependencies `@modelcontextprotocol/server` `2.4.0`, `zod` `4.6.7`; devDependencies `typescript` `6.0.3`, `@types/node` `26.6.12`; script `"generate": "node tools/generate.mjs"`. Then `npm install --ignore-scripts` in `mcp/` to write `mcp/package-lock.json` (commit it; it must hold exactly the six packages of the table in Design Notes).
- `mcp/.gitignore` -- `generated/` and `node_modules/`.
- `mcp/license-exceptions.json` -- `{"description": "...no exception for the MCP server...", "packages": {}}` so `checkLicenses` reads mcp/ as it reads web/.
- `mcp/tsconfig.json` -- strict, `module`/`moduleResolution` `nodenext`, `target` `es2024`, `noEmit`, `allowImportingTsExtensions`, `erasableSyntaxOnly`, `verbatimModuleSyntax`, `types: ["node"]`, include `src` and `generated`.
- `mcp/tools/generate.mjs` -- bundle the contract and write `mcp/generated/api.ts` through `generateApi({ root, transport })` with the transport text `import { ApiTransport } from '../src/transport.ts';`; root = OCD_ROOT or the parent of `mcp/`; exports a function the tests call; one stdout line when run alone.
- `mcp/src/transport.ts` -- `ApiTransport` (erasable syntax only: no parameter properties) with `protected send<T>(request)`: absolute URL = origin + path + query; headers `X-OcuDocket-Channel: mcp`, `Content-Type` for a body, `Authorization: Bearer` for `auth` requests; the one-retry 401 re-sign-in through an injected sign-in function; `ApiError` carrying `status`, `code`, `message` and the raw body; a refused connection becomes the "did not answer" failure.
- `mcp/src/config.ts` -- reads and checks the three variables; failures are the fixed lines of the Matrix.
- `mcp/src/session.ts` -- builds the generated `ApiClient`, signs in with `client.login({ user, password })`, holds the token, and is the transport's sign-in function.
- `mcp/src/tools.ts` -- registers the five tools of Design Notes on an `McpServer`; each handler: one client call, `JSON.stringify(answer)` (on-time: `data` filtered by `id === 'OcuOnTime'`), errors mapped as the Matrix says. The fixed lines live in one module.
- `mcp/src/server.ts` -- entry: config, sign-in at start (exit 1 with the line on failure), then `serveStdio` with the McpServer factory. Run as `node src/server.ts` from `mcp/` (never through `npm run`, which writes to stdout).
- `mcp/test/support.mjs` -- `ensureGenerated()` (runs the generator in-process; atomic write), a stub API (`node:http` on 127.0.0.1:0, records each request's method, path, query, headers and body, answers scripted per path), and a stdio client (spawns `node src/server.ts` with an env, speaks newline-delimited JSON-RPC, `initialize`/`listTools`/`callTool`/`close`).
- `mcp/test/generate.test.mjs` -- the generated file has one `ApiClient` method per contract operationId (count from the bundle), the types, the import of `../src/transport.ts` and none of the screen's `CLIENT_BASE`.
- `mcp/test/typecheck.test.mjs` -- after `ensureGenerated()`, `node node_modules/typescript/bin/tsc -p tsconfig.json` exits 0.
- `mcp/test/sign-in.test.mjs` -- the Matrix rows Start, Missing config, Bad URL, Sign-in refused, API unreachable, Token expired, Refused twice; every recorded request carries `X-OcuDocket-Channel: mcp`; reads carry the Bearer token; the password appears in no stdout or stderr byte.
- `mcp/test/tools.test.mjs` -- `tools/list` holds exactly the five names; each description equals Design Notes (the four contract summaries read from `contract/*.json`); each tool makes exactly one request to its operation's path (arguments in the query or path, uid encoded) and its text parses to the stub's answer deep-equal; on-time filtering and `[]`; `softGoods` passes through; error rows (`unknown-part`, `invalid-date`, `not-found`, a non-JSON 502) as the Matrix says.
- `mcp/test/licenses.test.mjs` -- `checkLicenses(mcpDir, root)` has no finding; on a scratch copy a `^` version and a `GPL-3.0-only` lockfile entry each give a finding.
- `mcp/test/source-rules.test.mjs` -- no `fetch(` in `mcp/src` outside `transport.ts`; no `/ocudocket/api` literal in `mcp/src`; `package.json` dependencies are exactly the pinned set (no `@iris-mcp/` or other MCP server package, no `@modelcontextprotocol/client`); every source byte is ASCII.
- `mcp/test/stack/reads.mjs` (not a `*.test.mjs`) -- against `OCUDOCKET_MCP_URL`/`_USER`/`_PASSWORD`: through the stdio client calls each tool and, with its own plain `fetch` and HTTP Basic, the screen's call for the same thing (`/v1/decisions`; `/v1/decisions/{uid}` for every decision the list names; `/v1/lots/next-expiring?part=PART001`; `/v1/kpis` entry `OcuOnTime`; `/v1/humidity`); requires equal `asOf`, `dataset` and deep-equal `data`, reading the API before and after each tool call and retrying once when the two `stateVersion`s differ; non-vacuous: the list has at least one decision, `OcuOnTime` has supplier rows, the lot answer names a lot; errors: part `ZZ-NO-SUCH-PART` and `asOf=2026-13-45` give tool errors equal to the API's bodies. Prints `PASS`/`FAIL` lines and `mcp_reads_fails=<n>`; exit 1 when n > 0.
- `ci/tier3/mcp-reads.test.sh` -- tier 3 by convention. Under `ci/tier.sh` (`OCD_TIER_STACK` set): copy the tier stack's tree as settled-reset does; run alone: `ci/stack.sh up` assembles the tree itself. Its own stack `mcpreads<pid>` with `--env 'OCUDOCKET_STEPS=1 2a'`, fail unless `attempt=1`, `npm ci --ignore-scripts --no-audit --no-fund` in `$OCD_TIER_ROOT/mcp` (default root: the script's repository), generate, run `node test/stack/reads.mjs` with the stack's `url=` and account (install default `sam`/`ocudocket`, or the stack `.env`'s `OCUDOCKET_USER`/`OCUDOCKET_PASSWORD`), trap `down` on every exit. Prints `mcp_reads_install_seconds=`.
- `ci/tests/mcp-package.test.sh` -- tier 1, hermetic, beside the held `package-files.test.sh`. Pins: no `module.xml` Resource, FileCopy or Invoke names `mcp`, and no FileCopy Name is the tree root or a prefix of `mcp/`; no `Dockerfile` COPY/ADD source is `.`, `./`, `mcp` or under `mcp/`, and no non-comment Dockerfile line names `mcp`; no non-comment line of `docker-compose.yml`, `docker/*`, `install.sh` or `reset.sh` names `mcp`; `mcp/generated/x` and `mcp/node_modules/x` are ignored and nothing under them is tracked. Then on scratch copies each planted mutant goes red naming its file: FileCopy `mcp/`, FileCopy `./`, `COPY mcp/ ...`, `COPY . ...`, a compose `command: node mcp/src/server.ts`, an after-start line starting the server, an `install.sh` line starting it.

**Acceptance Criteria:**
- Given the merged feature head (Epics 1-16, 20, 31; Epic 17 relaxed by owner ruling `deps-17-relaxed`), when `mcp/` is built on `@modelcontextprotocol/server` 2.4.0 over stdio for Node 26, then it uses no code of the owner's MCP servers and calls the API only through the client generated from `contract/` by `web/tools/gen-api.mjs` (`generate.test.mjs`, `typecheck.test.mjs`, `source-rules.test.mjs`).
- Given the account in `OCUDOCKET_MCP_USER`/`OCUDOCKET_MCP_PASSWORD`, when the server starts, then it signs in with the platform's `login`, every call carries `X-OcuDocket-Channel: mcp`, and on a 401 it signs in again once (`sign-in.test.mjs`).
- Given the five read tools, when a client calls them over stdio, then each makes one contract call and returns the API's answer, its sentences and display figures, with no rule and no wording of its own (`tools.test.mjs`).
- Given a running stack of the supplied dataset with steps 1 and 2a on, when `ci/tier3/mcp-reads.test.sh` calls each read tool and the screen's API call for the same thing, then the decisions, their order and their figures are the same for the same as-of date.
- Given an unknown part or an invalid date for `get_next_expiring_lot`, when the tool is called, then it returns the API's plain error message and code (`tools.test.mjs`; on the stack, `reads.mjs`).
- Given the package, when the install (the image) or the IPM package is built, then neither includes nor starts the MCP server (`ci/tests/mcp-package.test.sh`).

### Review Findings

Code review 1 (2026-12-10, full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 50 raw rows -> 16 entries (high 0, medium 2, low 14) and 22 rejected. Fields: severity / fix-risk / footprint / spec-status.

- [x] [Review][Defer] The tier 3 CI job's time limit has no term for `ci/tier3/mcp-reads.test.sh` (its own install of steps 1 and 2a, `npm ci`, the reads) [.github/workflows/ci.yml:154] -- deferred: medium / low (one number and one comment line) / out-of-footprint (held by Epics 17 and 18) / clear. DW-562 `escalated owner=burndown`: measured once here, 126 s (install 118 s); the edit: `timeout-minutes: 131` -> 136 with the comment line "Story 29.1 added ci/tier3/mcp-reads.test.sh ... 126 s locally (install 118 s): twice is 252 s, 4.2 min, rounded up to 5". Sources: blind-hunter, verification-gap.
- [x] [Review][Defer] The server cannot start on a person's machine without `npm ci` and `node tools/generate.mjs`, and the generator needs `python3` and `ci/contract.py`; without the generated client Node stops with an `ERR_MODULE_NOT_FOUND` stack trace before `main()` [mcp/src/session.ts:3] -- deferred: medium / low / in-epic / clear. DW-563 `routed owner=29-3-run-the-canned-request-with-one-command-and-no-model`: its one command and its README part ("needs Node.js") must generate the client or name the prerequisites. Source: blind-hunter.
- [x] [Review][Patch] A success with an empty body: the transport returned `undefined`, so the tools named HTTP 200 whatever the status, and the on-time tool and the sign-in at start failed with an engine TypeError text [mcp/src/transport.ts:109] -- low / low / in-story / clear. Sources: acceptance-auditor, blind-hunter, edge-case-hunter.
- [x] [Review][Patch] Two lines of the server's own outside the spec's list and `lines.ts` (`The call failed.`, `The server could not start.`) [mcp/src/tools.ts:28, mcp/src/server.ts:15] -- low / low / in-story / clear. Sources: acceptance-auditor, blind-hunter.
- [x] [Review][Patch] The header of `server.ts` promises one stderr line for every start failure; a missing module is not one [mcp/src/server.ts:2] -- low / low / in-story / clear. Source: blind-hunter.
- [x] [Review][Patch] `TOOL_NAMES` is exported and used nowhere [mcp/src/tools.ts:15] -- low / low / in-story / clear. Source: blind-hunter.
- [x] [Review][Patch] The on-time description test pins a literal, so a changed `listKpis` summary stays green [mcp/test/tools.test.mjs:53] -- low / low / in-story / clear. Source: blind-hunter.
- [x] [Review][Patch] `reads.mjs` drops the server's own stderr line when the server stops [mcp/test/stack/reads.mjs:135] -- low / low / in-story / clear. Sources: blind-hunter, edge-case-hunter. (The stdio client now drops a write after the server's exit instead of crashing; its test needs it.)
- [x] [Review][Patch] `reads.mjs`'s direct reads have no time limit, so a silent install hangs the tier 3 script with its stack up [mcp/test/stack/reads.mjs:29] -- low / low / in-story / clear. Source: edge-case-hunter.
- [x] [Review][Patch] The stack's storm-warning check can compare two empty warning lists [mcp/test/stack/reads.mjs:119] -- low / low / in-story / clear. Source: verification-gap.
- [x] [Review][Patch] `reads-script.test.mjs` starts `reads.mjs` without `TMPDIR`, so its generator writes under the system temp [mcp/test/reads-script.test.mjs:54] -- low / low / in-story / clear. Sources: edge-case-hunter, verification-gap.
- [x] [Review][Patch] `mcp-package.test.sh` plants no mutant for a module.xml `Invoke`, a Dockerfile `RUN` or `reset.sh` [ci/tests/mcp-package.test.sh:189] -- low / low / in-story / clear. Source: blind-hunter.
- [x] [Review][Patch] `generate.test.mjs`'s `bundle()` leaves its folder when the bundle step throws [mcp/test/generate.test.mjs:12] -- low / low / in-story / clear. Source: edge-case-hunter.
- [x] [Review][Patch] The "no arguments object" test always sent `arguments: {}` (the stdio client's default parameter) [mcp/test/support.mjs:126] -- low / low / in-story / clear. Source: verification-gap.
- [x] [Review][Patch] The late-refusal test releases its 401 on the stub's login counter, not on a signal that the server stored the new token [mcp/test/sign-in.test.mjs:187] -- low / low / in-story / clear. Source: verification-gap.
- [x] [Review][Patch] "for ever" (US spelling: "forever") in a comment [mcp/test/support.mjs:139] -- low / low / in-story / clear. Source: reviewer.

Rejected:
- `low` get_decision with a uid of `''`, `.` or `..` reaches another route (the URL parser folds dot segments; `''` and `.` land on the API's own list route `/v1/decisions/`): read-only and the API's own answer; a guard is a rule of the server's own and the spec types `uid` as a plain string (spec-bound, by-design; already in the triage log). Story 29.2's Approve takes a uid the same way. (acceptance-auditor, edge-case-hunter)
- `low` The `OCD_TIER_STACK` branch of `mcp-reads.test.sh` has not run: its commands are settled-reset's, which runs in CI; a local run needs two stacks of this lane. (acceptance-auditor, verification-gap)
- `low` `npm ci` and the generator write into the tree under test: ignored paths, same lockfile; a scratch-copy rework is more than a direct fix. (blind-hunter, edge-case-hunter)
- `low` `fetch` follows redirects: the configured origin already receives the password; real only if an https install answered `/login` with a cross-origin 307/308 (wontfix-theoretical; a credential-handling change is a veto-window item). (blind-hunter, edge-case-hunter)
- spec edit: the Never rule's "nothing hand-written calls fetch" is wider than the `reads.mjs` task (acceptance-auditor); the Auto Run Result's "44 tests" (55 after QA) (verification-gap).
- `false` tsconfig `skipLibCheck` and package.json `version`/`license`/`description`: no defect (acceptance-auditor). Extra mutation lines for AC1/AC2: each AC already has a demonstrated mutation (Rule 19 is per AC) (verification-gap). A server request id colliding with a client id: the test client declares no capability, so the server sends no request of its own (edge-case-hunter).
- `low`, already adjudicated in the triage log: scratch folders left; quoted `.env` values; glob/ONBUILD COPY sources; network reached other than by `fetch(`; test client EPIPE after exit. (edge-case-hunter)
- `low`, theoretical, each fails safe or needs a file that does not exist: a stub handler that throws (only in an already-failing test); a closed stub's port taken by another test; a CSPApplication path or `src/..` FileCopy; a Dockerfile ending in a backslash; files in `docker/` subfolders (`docker/ipm/` holds the IPM release); `.cos` comment prefixes; a compose override file; `head`/`options` verbs in the contract. (edge-case-hunter, verification-gap)

## Spec Change Log

## Review Triage Log

### 2026-12-10 - Review pass
- verdicts: 25 findings - high 0, medium 4, low 21, false 0, maybe-false 0
- findings:
  - `[low]` `patch` Blind: nothing pins the generator's new transport argument -- added a test to `mcp/test/generate.test.mjs` (default keeps the screen's transport; another is placed before the client).
  - `[low]` `reject` Blind: `get_decision` uid of `..` or empty changes the route -- spec-bound (the spec makes every value check the API's; schemas only type); by-design.
  - `[low]` `reject` Blind: argument-type failures untested -- spec-bound: the SDK's own text for a wrong type is the specified behavior; not worth added surface.
  - `[low]` `reject` Blind: no readOnlyHint annotations -- adds public surface the spec does not name.
  - `[low]` `reject` Blind: start-up can wait up to 120 s on a silent API -- an operational limit; the fix adds a parameter and a test for a case no one met.
  - `[low]` `reject` Blind: package guard misses glob sources -- the Dockerfile and module.xml name explicit lists today and the guard pins them; a glob guard is more than a direct correction.
  - `[low]` `reject` Blind: temp folders left by tier 3 script and a generate test -- scratch space only; the generate test's folder is now removed in the same pass as the test patch (cheap), the tier script's tree copy is left as the settled-reset pattern does.
  - `[low]` `reject` Blind: source guard checks only `fetch(` -- the spec names exactly that rule.
  - `[low]` `patch` Blind: drift -- the tools.ts comment now says the on-time description is the one exception; `mcp/.gitkeep` removed with `git rm`; version duplicate and plain-http note rejected (no harm named).
  - `[medium]` `patch` Edge: success with no body gives an undefined answer -- `answerWith` returns the fixed `OcuDocket answered HTTP 200.` line; test added (shared root cause with the verification-gap row on 2xx non-JSON).
  - `[low]` `reject` Edge: on-time tool with a non-array `data` -- the API's contract promises an array; a TypeError text still reaches the client as a tool error.
  - `[low]` `reject` Edge: empty uid -- same row as the Blind uid finding (spec-bound).
  - `[low]` `reject` Edge: empty part or asOf -- spec-bound, the API's values checks.
  - `[low]` `reject` Edge: login answer with no access_token -- the contract's TokenPair requires it.
  - `[low]` `reject` Edge: test client EPIPE when the server exits at start -- test-only, no run met it; the stdio client closes in `t.after`.
  - `[low]` `reject` Edge: tier 3 scratch folder left behind -- same row as Blind temp folders.
  - `[low]` `reject` Edge: quoted values in the stack `.env` -- the install writes unquoted values; no case reaches it.
  - `[low]` `reject` Edge: Dockerfile glob sources -- same row as Blind package guard.
  - `[low]` `reject` Edge: other module.xml elements and compose names -- same row as Blind package guard.
  - `[low]` `reject` Edge: every fetch failure is "did not answer" -- the spec's one fixed line.
  - `[low]` `reject` Edge (claim): parse then stringify can reorder integer-like keys or reformat numbers -- spec-bound (`JSON.stringify(answer)` is the specified return); the API serves display figures as strings.
  - `[low]` `reject` Edge (claim): a path in OCUDOCKET_MCP_URL is dropped -- spec-bound ("its origin is used").
  - `[medium]` `patch` Verification gap: the `list_decisions` fixture had one group so a group reversal stayed green in tier 1 -- fixture now holds two groups, later deadline first; mutation observed red in `tools.test.mjs`.
  - `[medium]` `patch` Verification gap: the stale-token guard in `session.ts` was unpinned -- gated-stub test added to `sign-in.test.mjs` (the stub handler may now be async); removing the guard turns it red.
  - `[medium]` `patch` Verification gap: a 2xx that is not JSON and the empty 2xx had no test -- test added to `tools.test.mjs` (shared root cause with the Edge no-body row).
- intent alignment: no findings (the audit is descriptive: the diff implements API-contract parity, tested mostly at a stub, with `ci/tier3/mcp-reads.test.sh` as the real-stack check).

## Design Notes

**ADs:** AD-25 (the server), AD-14 (one contract, generated client), AD-16 (token sign-in, channel header), AD-22 (tiers: `mcp/**/*.test.mjs` static; stack check as tier 3), AD-4 and AD-15 (no figure or sentence of its own), AD-28 (warning shape with optional soft goods), AD-17 (one package: `module.xml` untouched). No AC contradicts an AD.

**Dependencies (Rule 5; lockfile dry run and `npm view`, 2026-12-10; all allowed, none needs an exception):**

| Package | Version | License | Kind |
|---|---|---|---|
| @modelcontextprotocol/server | 2.4.0 | Apache-2.0 | direct |
| @modelcontextprotocol/core | 2.4.0 | Apache-2.0 | transitive (server) |
| zod | 4.6.7 | MIT | direct (tool input schemas; the SDK's `^4.2.0` dedupes to it) |
| typescript | 6.0.3 | Apache-2.0 | dev, direct (the web's version; the type check) |
| @types/node | 26.6.12 | MIT | dev, direct |
| undici-types | 8.9.0 | MIT | dev, transitive (@types/node) |

**Rule 2 (extend, don't copy):** the generator extends `web/tools/gen-api.mjs` (one optional argument) and reuses `web/tools/common.mjs`; the license check reuses `web/tools/licenses.mjs` `checkLicenses`. `mcp/src/transport.ts` is a sibling of the screen's `ApiTransport` (`CLIENT_BASE`) kept separate on purpose: Node 26 cannot run the screen's parameter properties, and the server needs an absolute origin, the API's `message` and AD-25's re-sign-in where the screen refreshes. `ci/tier3/mcp-reads.test.sh` follows `ci/tier3/settled-reset.test.sh`; `ci/tests/mcp-package.test.sh` sits beside the held `package-files.test.sh`.

**Integration ACs (Rule 1):** the Matrix's Integration row (the tier 3 consumer). **Consumed-by:** Story 29.2 (the client, sign-in and transport, for Approve), Story 29.3 (the server, `list_decisions`, and the stdio client in `mcp/test/support.mjs` as the canned request's first reader). **Consumes:** `contract/*.json` (Epics 1, 9, 12-16), the platform's `login` (AD-16), `web/tools/gen-api.mjs`, `common.mjs`, `licenses.mjs`, `ci/stack.sh`, `ci/tier.sh`'s tier 3 convention, `ci/mcp-tests.sh`.

**Decided in-stage (veto-window items flagged):**
- Tool names and descriptions (public text). `list_decisions`, `get_decision`, `get_next_expiring_lot`, `get_storm_warning`: each description is its operation's contract `summary`, word for word, and an argument's description is the contract parameter's. `get_on_time_share`: "The KPIs at the install's as-of date, each with its figure, rows and definition. Only the KPI OcuOnTime, the on-time share by supplier, is kept."
- The on-time tool selects by the fixed id `OcuOnTime` (the KPI's name, `OnTimeKpi.KpiName`) from `listKpis` rather than returning every KPI: the AC names one subject, and Sam's screen shows it as one tile. Alternative: return the whole list.
- The storm-warning tool returns the whole `getHumidity` answer, readings included: the contract has no narrower call, and no field is added or removed.
- The server's own lines (public text): `<NAME> is not set.`, `OCUDOCKET_MCP_URL is not an http or https address.`, `The sign-in to OcuDocket was refused (HTTP 401).`, `OcuDocket did not answer at <origin>.`, `OcuDocket answered HTTP <status>.` They are operational, not product wording.
- Variable names `OCUDOCKET_MCP_URL`, `_USER`, `_PASSWORD`, distinct from the install's `OCUDOCKET_USER`/`OCUDOCKET_PASSWORD`, so a shell that exports them never changes an install (docker compose reads the shell before `.env`). No default account (safe default).
- "Includes" means the image and the IPM package: the release tree is the repository's tracked files and carries `mcp/` source, which is how the server reaches a person's machine (AD-25).
- TypeScript run by Node's type stripping, checked by `tsc --noEmit` in the static job ("the server compiles its own generated types"); no build output.
- The stack comparison reads the API with HTTP Basic in test code only (an independent path); the server itself uses tokens only.

**Footprint extensions (report to the lead):** `web/tools/gen-api.mjs` (edit, one optional argument), `ci/tier3/mcp-reads.test.sh` (new), `ci/tests/mcp-package.test.sh` (new).

**Split, if needed (F-13):** the story is one coherent package; if the implement stage cannot finish, 29.1a (package, tools, static tests, package test) and 29.1b (`reads.mjs` and the tier 3 script) split cleanly, with no AC dropped.

**Ledger inbox:** none.

## Verification

**Commands:** (run with `TMPDIR=<tmp>/claude-501/s/423686950931/scratchpad` exported; `timeout: 600000` each)
- `bash ci/mcp-tests.sh` (loop) -- expected: `PASS mcp: <n> tests`, n > 0.
- `bash ci/tests/mcp-package.test.sh` (loop) -- expected: every line PASS, exit 0.
- `(cd web && node --test tools/generators.test.mjs)` (loop) -- expected: 30 pass, 0 fail.
- `bash ci/tests/mcp-tests.test.sh` (once) -- expected: exit 0.
- `bash ci/static-checks.sh` (once) -- expected: exit 0.
- `bash ci/tests/python-unit.test.sh` (once) -- expected: exit 0.
- `bash ci/tests/package-files.test.sh` (once, read only) -- expected: exit 0.
- `bash ci/tests/tier.test.sh` (once) -- expected: exit 0.
- `bash ci/tests/linux-static.test.sh` (once) -- expected: exit 0.
- `bash ci/tier.sh 3 --list` (once) -- expected: lists `ci/tier3/mcp-reads.test.sh`; starts nothing.
- `docker compose ls -a | grep ocd-epic-29; bash ci/tier3/mcp-reads.test.sh > "$TMPDIR/mcp-reads.log" 2>&1; echo rc=$?` (once; exactly one stack of this worktree, its own, started and taken down by the script; the grep must print nothing before and after) -- expected: rc=0, `mcp_reads_fails=0`. Over 180 s: wait for the harness's completion notice, never start a second copy.

**Manual checks:**
- The screen's api.ts is byte-identical: write `apiSource(bundle)` with HEAD's `gen-api.mjs` (copied with `common.mjs` into the scratchpad) and with the edited one; `cmp` the two.
- `git status --short` shows no `mcp/node_modules/` or `mcp/generated/` path.

**Mutations (Rule 19), observed red and reverted (tree byte-identical):**
- mutation: AC1 a `fetch(` added in `tools.ts` -> `source-rules.test.mjs` red.
- mutation: AC2 the 401 retry removed -> `sign-in.test.mjs` red; the channel `mcp` changed to `screen` -> `sign-in.test.mjs` red; the stale-token line of `session.ts` removed -> `sign-in.test.mjs` red (the late-refusal test).
- mutation: AC3 a field added to the humidity answer -> `tools.test.mjs` red.
- mutation: AC4 the decision groups reversed in `list_decisions` -> `tools.test.mjs` red (two-group fixture) and `mcp-reads.test.sh` red.
- mutation: AC5 the error `message` replaced -> `tools.test.mjs` red.
- mutation: AC6 the ten planted mutants inside `mcp-package.test.sh` (three added at code review: a module.xml `Invoke`, a Dockerfile `RUN`, a `reset.sh` line), each red naming its file.

**QA stage (2026-12-10):** the implement stage's ACs each had a pinning test and a demonstrated mutation; the gaps were the stack script's own power to fail (only run against a real stack), a falsy argument, non-ASCII answers, an API error through the on-time filter, and a non-401 failure of the sign-in at start.
- (QA) `mcp/test/reads-script.test.mjs` (new, 7 tests) -- runs `mcp/test/stack/reads.mjs` against a stub: passes with 9 PASS lines when tools and direct calls agree; fails by name and exits 1 when the groups are reordered, a field is added, the on-time rows are lost, an error message differs, the install has no decision, or the state version moves on every read.
- (QA) `mcp/test/tools.test.mjs` -- three tests added: `minimumDays: 0` reaches the API as `0`; non-ASCII words and figures pass byte for byte; `get_on_time_share` returns an API error body unchanged.
- (QA) `mcp/test/sign-in.test.mjs` -- one test added: a 500 or 502 from `login` at start prints `OcuDocket answered HTTP <status>.`, exit 1, one request, no password.
- Tier 3 tree check (QA): `git archive HEAD` extracted into the scratchpad holds `mcp/`, `web/tools/{gen-api,common,licenses}.mjs`, `ci/contract.py` and `contract/`; `node mcp/tools/generate.mjs` there wrote `generated/api.ts` (rc 0). `ci/tier.sh` runs a tier 3 script with `OCD_TIER_ROOT` = its source or `--from` tree, which is such a tree: no change needed.
- mutation: AC3 `minimumDays` falsy value skipped in `transport.ts` -> `tools.test.mjs` red (the 0-days test).
- mutation: AC3 non-ASCII removed from the answer text in `transport.ts` -> `tools.test.mjs` red (the byte-for-byte test).
- mutation: AC5 tool error returns the API's `message` instead of its body -> `tools.test.mjs` red (on-time error test and the existing error tests).
- mutation: AC2 start failure prints one constant line in `server.ts` -> `sign-in.test.mjs` red (server-error-at-start test).
- mutation: AC4 `reads.mjs` data comparison removed -> `reads-script.test.mjs` red (reordered groups, added field); the error-body comparison removed -> red (another sentence); the state-version guard removed -> red; the non-vacuity check removed -> red; and a real tool bug (groups reversed in `tools.ts`) -> `reads-script.test.mjs` red (clean-run test and the reorder test).

**Code review 1 (2026-12-10):** patches in `transport.ts` (a success is JSON; an empty body is `OcuDocket answered HTTP <status>.` with its own status), `tools.ts`, `server.ts`, `reads.mjs`, the tests and `mcp-package.test.sh` (see Review Findings). After the last patch: `bash ci/mcp-tests.sh` PASS 57 tests; `ci/tests/mcp-package.test.sh` 0 failed (ten mutants); `ci/tests/mcp-tests.test.sh` exit 0; `ci/static-checks.sh` exit 0; `ci/tests/python-unit.test.sh` exit 0 (1216 tests); `ci/tier3/mcp-reads.test.sh` once, alone: rc=0, `mcp_reads_fails=0`, 126 s (install 118 s), the storm warning list non-empty on the real install, no `ocd-epic-29` stack before or after. The screen's api.ts stays byte-identical (HEAD's generator against the edited one).
- mutation: AC3 the empty-body special case put back in `transport.ts` -> `tools.test.mjs` red (on-time `204` test) and `sign-in.test.mjs` red (empty `200` from `login` at start).
- mutation: AC2 the stale-token line of `session.ts` removed -> `sign-in.test.mjs` red 5 of 5 (the late-refusal test, now released by the decision list's repeat with the new token and checking that the storm warning first went with the old one); restored, green 3 of 3.
- mutation: AC4 `reads.mjs` stops printing the server's own line -> `reads-script.test.mjs` red (the server-stops-at-start test); the non-empty warnings check removed -> red (the no-warning test).

**Shared surfaces:** `ci/mcp-tests.sh`'s count (0 -> n); `ci/tier.sh 3 --list` (one script more); `ci/static-checks.sh`'s scans of `mcp/`; `web/tools/gen-api.mjs` output for the screen (unchanged, `generators.test.mjs`); `module.xml`, `Dockerfile`, compose (unchanged, `package-files.test.sh`); `docs/readme/`: none. Every test added or changed passes on a fresh environment, in either order; the tier 3 script creates and removes its own stack and writes nothing to it.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** A Node 26 package in `mcp/` (erasable TypeScript run as is) on `@modelcontextprotocol/server` 2.4.0 over stdio. Its client is generated from `contract/` by the screen's generator, extended with one optional transport argument. It signs in with `login`, sends `X-OcuDocket-Channel: mcp`, signs in again once on a 401 (calls refused together share one sign-in), and offers `list_decisions`, `get_decision`, `get_next_expiring_lot`, `get_on_time_share`, `get_storm_warning`; each makes one contract call and returns the API's answer unchanged, an API error as a tool error with the API's body.

**Files changed.** `web/tools/gen-api.mjs` (optional transport argument; the screen's output is byte-identical, 30 generator tests pass); new `mcp/package.json`, `package-lock.json` (six packages, all allowed licenses), `tsconfig.json`, `.gitignore`, `license-exceptions.json`, `tools/generate.mjs`, `src/{lines,config,transport,session,tools,server}.ts`, `test/{support,generate,typecheck,sign-in,tools,licenses,source-rules}` and `test/stack/reads.mjs`; new `ci/tier3/mcp-reads.test.sh` and `ci/tests/mcp-package.test.sh`; `mcp/.gitkeep` removed.

**Footprint extensions.** `web/tools/gen-api.mjs` (edit), `ci/tier3/mcp-reads.test.sh` (new), `ci/tests/mcp-package.test.sh` (new): all granted. No other path outside `mcp/`.

**Review.** Patches applied: 6 rows (generator-argument test; comment and `mcp/.gitkeep`; no-body success guard with test; two-group decision fixture; stale-token test; 2xx non-JSON test). Deferred: none. Rejected: 19, each with its reason in the triage log. Follow-up review recommended: false (no high patched; four medium patches are test additions and one guard, all with observed-red mutations).

**Verification.** After the last patch: `bash ci/mcp-tests.sh` PASS 44 tests; `ci/tests/mcp-package.test.sh` 0 failed; generators 30 pass; `ci/tests/mcp-tests.test.sh`, `ci/static-checks.sh`, `ci/tests/python-unit.test.sh` (1216 tests), `package-files`, `tier`, `linux-static` all exit 0; `ci/tier.sh 3 --list` lists `ci/tier3/mcp-reads.test.sh`; `ci/tier3/mcp-reads.test.sh` once: rc=0, `mcp_reads_fails=0`, its stack down, `docker compose ls -a | grep ocd-epic-29` empty before and after. The screen's api.ts is byte-identical (HEAD generator against the edited one).

**Residual risks.** `ci/tier3/mcp-reads.test.sh` ran alone, not under `ci/tier.sh 3`; in that mode it copies the tier stack's tree and expects `mcp/`, `web/tools` and `ci/contract.py` in the assembled tree. The server does not shorten the 120 s answer limit at start. Value checks (empty uid, a dot segment) are the API's by the spec.
