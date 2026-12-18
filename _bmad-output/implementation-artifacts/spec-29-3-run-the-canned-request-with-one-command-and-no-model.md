---
title: 'Story 29.3: Run the canned request with one command and no model'
type: 'feature'
created: '2026-12-10'
status: 'done'
baseline_revision: 'f7aa63d08c3b833d9770fb0dda507a5c4930018f'
baseline_commit: 'f7aa63d08c3b833d9770fb0dda507a5c4930018f'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** A developer has no way to see the MCP server working without connecting an assistant, and the server starts only after `npm ci` and `node tools/generate.mjs`, a step nothing names (DW-563). The README says nothing about the server beyond "this package does not install it".

**Approach:** Add the canned request, `mcp/canned-request.mjs`: one command that generates the API client from the contract, starts the server over stdio with the person's environment, lists its tools, calls `list_decisions` and prints the answer as served. It reuses the stdio client of `mcp/test/support.mjs`, moved into `mcp/tools/stdio-client.mjs`. The tests run the same script: against a stub API in the static job (`mcp/test/canned-request.test.mjs`), and against a fresh stack inside the existing tier 3 run (`mcp/test/stack/reads.mjs`). A new README part, `docs/readme/45-mcp.md`, gives the command and the steps to connect an MCP client.

## Boundaries & Constraints

**Always:**
- The command, run in `mcp/`: `node canned-request.mjs`, with `OCUDOCKET_MCP_URL`, `OCUDOCKET_MCP_USER` and `OCUDOCKET_MCP_PASSWORD` in its environment (29.1's configuration; no default account). It also runs as `node mcp/canned-request.mjs` from the repository's folder (paths are found from the script's own location).
- The steps, in this order: (1) if `<mcp>/node_modules/@modelcontextprotocol/server/package.json` is missing, print line P on stderr and exit 1, with nothing on stdout and no request made; (2) call `generate()` of `tools/generate.mjs`, which writes `mcp/generated/api.ts` when it is missing or differs from the contract. On a `GeneratorError`, print line G and then the error's message on stderr and exit 1; (3) start `node src/server.ts` over stdio with the script's own environment passed through unchanged; (4) `initialize`, `tools/list`, `tools/call list_decisions` with arguments `{}`; (5) print, then close the server and exit.
- stdout, exactly: `tools/list`, then each tool name in the order `tools/list` serves them, one per line, then `tools/call list_decisions`, then the tool result's one text block exactly as served (one line of JSON, the API's answer), each line ending in `\n`. Nothing is parsed, sorted, indented or reworded. Exit 0 when the result is not an error. Exit 1 when the result has `isError` (the same stdout, the API's error body as the last line).
- A server that stops before it answers: nothing on stdout. stderr gets the server's own last stderr line (e.g. `OCUDOCKET_MCP_URL is not set.`, `The sign-in to OcuDocket was refused (HTTP 401).`), or the client's error message when that line is empty, and the script exits 1. No line holding the password is ever printed (the `call.mjs` guard).
- The stdio client is ONE module, `mcp/tools/stdio-client.mjs`: what `startServer` of `mcp/test/support.mjs` does today (spawn, newline-delimited JSON-RPC, `initialize`, `listTools`, `callTool`, `close`, `exited`, `output`), with the client name as a parameter and no generation and no test hook. `support.mjs` keeps `startServer(env, t)` (generate once, then the module, then `t.after(close)`), so every existing test and `test/stack/call.mjs` work unchanged.
- The script's own two lines live in `mcp/src/lines.ts`, the home of the server's own words, and the script imports them. Source is ASCII (Rule 14).
- No model and no key: the script calls no network itself (no `fetch`, no address of its own), reads no key, and every test runs it with an environment of `PATH` (plus `TMPDIR` when set) and the three variables only.

**Never:**
- No edit to `contract/**`, `ci/tier.sh`, `ci/tier3/*.test.sh` (existing files, including `mcp-reads.test.sh`), `ci/static-checks.sh`, `.github/**`, `install.sh`, `module.xml`, `Dockerfile`, compose files, `web/**`, `docs/readme/40-ipm.md` or any other existing README part; no new npm package; no new CI job or tier 3 script.
- The script never runs `npm ci` itself (no download the person did not start); it says what to run.
- No rendering of the answer (no table, no sentence, no pretty-printing: a round trip through `JSON.parse` could change a number's text).
- The README part never calls the MCP server "the first" and makes no comparison with other servers, never says OcuDocket contains a model, names no assistant product and no other contest entry, and uses US spelling.
- No stack on a dev slot or port 52773; at most one stack of this worktree at a time.

## I/O & Edge-Case Matrix

Script lines (new public text): P = `The MCP server's packages are not installed. Run npm ci in the mcp folder, then run this command again.`; G = `The API client could not be generated from the contract. This needs Python 3 (python3 on the PATH).`

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Happy path | packages installed; stub or install answers sign-in and GET `/v1/decisions` | stdout = `tools/list`, the six names in served order (`list_decisions`, `get_decision`, `get_next_expiring_lot`, `get_on_time_share`, `get_storm_warning`, `approve_decision`), `tools/call list_decisions`, the API's answer as one line; stderr empty; exit 0. The API sees one login, then one GET `/v1/decisions` with a Bearer token and `X-OcuDocket-Channel: mcp`, and nothing else | |
| No key | environment = PATH + the three variables | same as happy path | |
| Client missing (DW-563) | a copy of `mcp/` with no `generated/` | `generated/api.ts` written, then happy path | |
| No python3 (DW-563) | PATH holds no `python3` | stderr = G, then the generator's message; stdout empty; exit 1; no request | |
| Packages missing (DW-563) | `node_modules` absent | stderr = P; stdout empty; exit 1; no request | |
| Variable missing | e.g. no `OCUDOCKET_MCP_PASSWORD` | stderr = `OCUDOCKET_MCP_PASSWORD is not set.`; stdout empty; exit 1 | |
| Sign-in refused | login answers 401 | stderr = `The sign-in to OcuDocket was refused (HTTP 401).`; no password anywhere; exit 1 | |
| API error | GET `/v1/decisions` answers 500 `{code:'internal',...}` | stdout as happy path with the error body as its last line; exit 1 | |
| Integration (Rule 1) | fresh stack, steps 1 and 2a, account `sam` / `ocudocket` (the install's) | consumer `mcp/test/stack/reads.mjs` (run by `ci/tier3/mcp-reads.test.sh`) runs the same command; the printed names equal the server's `tools/list` and the printed answer's `asOf`, `dataset` and `data` deep-equal GET `/v1/decisions` read with the screen's channel | the state version moved between the reads: retry once, then FAIL |

</intent-contract>

## Code Map

- `mcp/test/support.mjs:62-140` -- `startServer(env, t)`: the stdio client to MOVE into `mcp/tools/stdio-client.mjs` (Rule 2: the canned request reuses it, never a copy). Keep `startStub`, `tokenPair`, `serverEnv`, `runToExit`, `textOf`, `ensureGenerated`, `MCP_DIR`, `ROOT` in support.mjs; rewrite its header line that promises 29.3 reads through it.
- `mcp/test/stack/call.mjs` -- sibling: one tool call, the password guard on the server's stderr line (lines 22-24). The canned script follows its shape; it is not replaced (it prints any tool's result for the browser spec).
- `mcp/tools/generate.mjs` -- `generate({ root, mcpDir })`: writes `<mcpDir>/generated/api.ts` only when the content differs; root defaults to `OCD_ROOT` or the parent of `mcp/`; mcpDir is the folder of the copy it runs from. It imports `../../web/tools/common.mjs` and `gen-api.mjs` (no node_modules needed). `GeneratorError` comes from `web/tools/common.mjs`. `runCi` turns a missing python3 into `python3 ci/contract.py did not run: ...`. Measured: generation takes 0.08 s.
- `mcp/src/server.ts` -- the entry. Measured: `node <abs>/mcp/src/server.ts` runs from any folder (an empty environment printed `OCUDOCKET_MCP_URL is not set.`, exit 1). It is not changed.
- `mcp/src/lines.ts` -- the server's own lines. ADD P and G as two exported constants. Measured: an `.mjs` module imports `src/lines.ts` under Node 26.8.1 (type stripping).
- `mcp/src/tools.ts:83-135` -- registration order = served `tools/list` order: list_decisions, get_decision, get_next_expiring_lot, get_on_time_share, get_storm_warning, approve_decision. `list_decisions` returns `JSON.stringify(answer)` as one text block.
- `mcp/test/source-rules.test.mjs` -- pins `src/` as six files (unchanged: the new modules are not in `src/`), fetch only in the transport, and ASCII for every `.mjs` under `mcp/` (covers the new files). EXTEND with one test: `canned-request.mjs` and `tools/stdio-client.mjs` call no `fetch` and name no `/ocudocket/api`.
- `mcp/test/stack/reads.mjs` -- the stack comparison (`direct()` with HTTP Basic and channel `screen`, `both()` retry on a moved state version, `check()`). ADD the canned check here.
- `mcp/test/reads-script.test.mjs` -- runs `reads.mjs` against a stub; pins 9 PASS lines and their names (shared surface: becomes 10). Its stub accepts only `Bearer t1`.
- `ci/tier3/mcp-reads.test.sh` -- NOT edited. It installs a fresh stack (steps 1 and 2a, account from the stack's `.env` or `sam`/`ocudocket`), runs `npm ci` and the generator in `mcp/`, then `node test/stack/reads.mjs` with the three variables, and sums `mcp_reads_fails`. `ci/tier.sh 3` runs it by convention (tier 3 CI job).
- `ci/mcp-tests.sh` -- runs every `mcp/**/*.test.mjs` with `node --test` after `npm ci --ignore-scripts`, in the static job (Epic 1's): the new test file is found with no CI edit.
- `docs/readme/` -- parts assembled in C-locale name order by `ci/release-tree.sh`. `40-ipm.md` ends "The MCP server is a separate, optional piece that this package does not install." (pinned by `ci/static-checks.sh`). `10-install.md` gives the account `sam` / `ocudocket` and `http://localhost:52773/ocudocket/`.
- `ci/static-checks.sh:138-145` -- every fenced `sh` block in `docs/readme/` needs `<!-- ci-run: <name> -->` on the line before (blank lines between allowed); line 132 -- no `/Users/`, `/home/` or drive path. `ci/readme.py check` -- a number of 3+ significant digits outside fences that equals a loaded figure fails (52773 and 2026 already stand in other parts).
- `ci/tests/release-tree.test.sh`, `ci/tests/tableau-files.test.sh` -- copy every `docs/readme/*.md` and assemble; a new part after `40-ipm.md` changes neither's assertions. Story 30.2 later checks the README carries "the steps to connect an MCP client (FR-44)" and that working examples run.

## Tasks & Acceptance

**Execution:**
- `mcp/tools/stdio-client.mjs` -- NEW: the stdio client moved from `support.mjs` (`startStdioServer({ env, clientName })` or a like name; cwd = the `mcp/` folder of this module) -- one client for the tests and the canned request (Rule 2).
- `mcp/test/support.mjs` -- `startServer(env, t)` = `ensureGenerated()`, the module's client with `clientName: 'ocudocket-mcp-test'`, `t.after(close)`; header updated -- every existing test unchanged.
- `mcp/src/lines.ts` -- add P and G (Matrix), exported -- one home for the server's words.
- `mcp/canned-request.mjs` -- NEW, the canned request per Boundaries: packages check, `generate()`, start, list, call, print; client name `ocudocket-canned-request`; header states the command, the three variables, what it prints and the exit codes -- FR-44, AD-25, DW-563.
- `mcp/test/canned-request.test.mjs` -- NEW, stub-backed, spawns `node canned-request.mjs` (cwd `mcp/`) as a person would: every Matrix row but Integration. Exact stdout (`tools/list\n<six names in served order>\ntools/call list_decisions\n<JSON.stringify of the stub's body>\n`), exact stderr, exit code, the stub's recorded requests (login, then one GET `/v1/decisions` with Bearer and channel `mcp`; none for the stopped cases). The client-missing case uses a copy of `mcp/` under `TMPDIR` (the script, `src/`, `tools/`, `package.json`; `node_modules` and a `web` beside it as symlinks to the real ones; `OCD_ROOT` = the repository) and asserts `generated/api.ts` exists afterwards. The packages-missing case uses a copy without `node_modules`. The no-python3 case runs in `mcp/` with a PATH of an empty folder under `TMPDIR`. The password never appears in stdout or stderr.
- `mcp/test/source-rules.test.mjs` -- the added test (Code Map).
- `mcp/test/stack/reads.mjs` -- ADD the check `canned request: node canned-request.mjs prints the tools and GET /v1/decisions` (after the tool-list check): spawn the script with cwd `MCP_DIR` and env = PATH + the three variables; exit 0; stdout line 1 `tools/list`; the names until `tools/call list_decisions` equal the server's `tools/list` names in order; exactly one line after it; its parse has the same `asOf`, `dataset` and `data` as GET `/v1/decisions` (direct reads before and after, retry once when the state version moved, as `both()` does); stderr holds no password. Header updated -- AC2, AC3.
- `mcp/test/reads-script.test.mjs` -- the agreeing run expects 10 PASS lines including the canned check; ADD departures: (a) only the canned request's server is answered another order of decision groups (the stub's second login answers token `t2`, and `Bearer t2` gets the reversed groups): `FAIL canned request:` and exit 1; (b) the canned request's sign-in is refused (the second login answers 401): `FAIL canned request:` naming the server's line, no password -- Rule 19, shared surface.
- `docs/readme/45-mcp.md` -- NEW, the README part, exactly the text under Design Notes "README part" -- FR-44, NFR-16, DW-563.
- `mcp/test/readme-part.test.mjs` -- NEW: reads `../docs/readme/45-mcp.md`; pins the `mcp-packages` block (`cd mcp` / `npm ci`) and the `mcp-canned` block (the one command line, which names `canned-request.mjs`, a file that exists in `mcp/`); the part says `Node.js 26` and `Python 3`, "The install does not start it, and the IPM package does not install it."; the word "first" does not occur; every "model" is inside "no AI model" -- AC4.

**Acceptance Criteria:**
- Given Story 29.2's server, when `node canned-request.mjs` runs with the three variables and no key, then it starts the server, lists its tools, calls `list_decisions` and prints the names and the answer as served, and makes no other request (`canned-request.test.mjs`).
- Given a missing client, missing packages or no python3, when the command runs, then it generates the client and goes on, or says plainly what to run and stops with exit 1 (`canned-request.test.mjs`; DW-563).
- Given a fresh install with the account the install creates, when `ci/tier3/mcp-reads.test.sh` runs, then the same command's printed list equals GET `/v1/decisions` (the screen's call) in decisions, order, figures and as-of date (`reads.mjs` canned check, `mcp_reads_fails=0`).
- Given `ci/mcp-tests.sh` in the static job, when it runs, then it finds and runs `canned-request.test.mjs` and `readme-part.test.mjs` with no CI edit, and `ci/tier.sh 3 --list` is unchanged.
- Given `docs/readme/45-mcp.md`, when the README checks run, then `ci/static-checks.sh`, `ci/tests/readme.test.sh` and `readme-part.test.mjs` pass.

### Review Findings

Code review 2026-12-10 (bmad-code-review, full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor).

- [x] [Review][Decision] (resolved: deferred, DW-577 `escalated owner=burndown`, low, fix-risk low: owner-recorded text, not patched by the reviewer) Owner-recorded public text says more or less than the product does — README `docs/readme/45-mcp.md` and line G. Proposed replacements, each the owner's call: (a) "If you changed the port, the account or the password of your install, use yours." → "If your install uses another port, account or password, use yours." (the install itself picks 52773 or the next free port, `10-install.md`); (b) "the decision list in JSON, exactly as the API serves it:" → "the decision list in JSON, as the API serves it:" (the printed line is the server's re-serialization of the parsed answer: same decisions, order, figures and as-of date, not the same bytes); (c) "Each run also writes the API client that the MCP server uses, from the contract in `contract/`;" → "Each run also brings the API client that the MCP server uses up to date with the contract in `contract/`;" (`generate()` writes only when the client is missing or differs); (d) the `mcp-canned` block runs only in `mcp/`, while `run_block` (`ci/install-tier/lib.sh`) runs every ci-run block word for word from the repository's folder: `mcp-packages` → `(cd mcp && npm ci)`, `mcp-canned` → `... node mcp/canned-request.mjs`, lead-in "Then run the canned request in the repository's folder, with OcuDocket installed and running:" (and `readme-part.test.mjs` pins the new lines); (e) "Connect an MCP client" step 1, "Run it again after you update the repository." → "Run `npm ci` and the canned request again after you update the repository."; (f) line G names Python 3 for every `GeneratorError`, also when python3 ran and the contract or bundle failed (the generator's own message follows on the next line): keep G for the `python3 ci/... did not run` case only and print "The API client could not be generated from the contract." otherwise.
- [x] [Review][Patch] (medium) A server that crashes is reported as only Node's version line (`Node.js v26.8.1`), which hides the error (measured: a `server.ts` that throws, and a `node_modules` without `zod`) [mcp/canned-request.mjs:46-49] — patched: when the last line is Node's version line, the crash's error line is printed (password guard kept); STOPS case "crashes".
- [x] [Review][Patch] (medium) A partial install (a dependency of `package.json` missing from `node_modules`) passes the packages check, and the server then crashes instead of line P (DW-563) [mcp/canned-request.mjs:21-24] — patched: every dependency of `package.json` is checked (the server package included, so step (1) still holds); test "with only one of the packages installed". Version comparison not added: theoretical until a pinned dependency changes, and a new dependency is caught.
- [x] [Review][Patch] (medium) The canned check's state-version guard and its retry are not pinned: the existing "moves on every read" test passes on either check alone, no case moves once, and the stack check never asserts an empty stderr [mcp/test/reads-script.test.mjs:161-167, mcp/test/stack/reads.mjs:103-128] — patched: the test names `FAIL canned request` and `FAIL list_decisions`; departure "moves once" must pass; `reads.mjs` asserts an empty stderr.
- [x] [Review][Patch] (medium) Rule 2: the spawn-and-collect helper is copied in `runScript` (canned-request.test.mjs) and `cannedRequest()` (reads.mjs) with no stated reason [mcp/test/canned-request.test.mjs:33-43, mcp/test/stack/reads.mjs:70-81] — patched: `runNode` in `test/support.mjs`, used by both. The older variants in `reads-script`, `approve-script` and `call-script` tests (merged output, arguments) predate this story and are left.
- [x] [Review][Patch] (low) The repository-folder test writes the client itself first, so it never shows where the script writes it (a `generate({ mcpDir: process.cwd() })` stays green) [mcp/test/canned-request.test.mjs:84-91] — patched: it runs on a copy from the copy's top folder and asserts the client is written beside the script, not in the current folder.
- [x] [Review][Patch] (low) Tests assert less than their Matrix rows: the no-key run (stderr, requests), the refused sign-in and the API error (requests) [mcp/test/canned-request.test.mjs:93-101, 164-183] — patched.
- [x] [Review][Patch] (low) The canned check passes on an install with no decision (two empty lists compared) [mcp/test/stack/reads.mjs:103-128] — patched: non-empty guard; the empty-install test names `FAIL canned request` too.
- [x] [Review][Patch] (low) Comments narrate history or say more than the code ("(QA)", "QA:", "Story 29.3", "is run once"), and one header line is unwrapped (Rule 14) [mcp/test/canned-request.test.mjs:185, mcp/test/readme-part.test.mjs:2, 46, mcp/test/stack/reads.mjs:3-4] — patched.
- [x] [Review][Patch] (low) The script recognizes the server's exit by matching the stdio client's message text [mcp/canned-request.mjs:47] — patched: `SERVER_EXITED` exported by `tools/stdio-client.mjs`.

Rejected (17 rows):
- `low` OCD_ROOT in a person's shell steers the generator (blind-hunter): a CI and developer variable, not a person's; the fix changes the copy setup the spec prescribes.
- `low` "Connect an MCP client" does not say how a desktop client finds Node.js 26 (blind-hunter): guidance for owner text, no false claim; the part names Node.js 26.
- `low` a password that occurs in the server's line (an `ocudocket` host) hides the line (edge-case-hunter): safe direction; needs a host name holding the password.
- `low` a non-`GeneratorError` from the generator (unwritable folder) prints a stack (edge-case-hunter): unusual; a fix adds a branch.
- `low` Node older than 26 fails on the `.ts` import before line P (edge-case-hunter): the part and `engines` name Node.js 26; a fix restructures the imports.
- `low` a call after the server's exit never settles (edge-case-hunter): the server exits only before it serves; a fix adds a guard to the moved client.
- `false` a server request whose id collides with a pending call (edge-case-hunter): the server sends no request of its own (no sampling, elicitation or ping).
- `low` `initialize` and `tools/list` error answers are not checked (edge-case-hunter): pinned SDK and protocol version; a fix adds guards.
- `low` no limit on a server that never answers (edge-case-hunter): API calls are bounded by the transport's timeout; a fix adds timers.
- `low` (x2) the stack check's canned run has no TMPDIR (edge-case-hunter, verification-gap): the spec fixes PATH and the three variables; /tmp is writable on every host this runs on.
- `low` two reads without `stateVersion` count as steady (edge-case-hunter): every envelope carries it (AD-14), and a non-200 fails on status.
- `low` an environment read by bracket or destructuring passes the source rule (edge-case-hunter): a fix adds a guard; the script forwards `process.env` and reads one variable.
- `low` a stale tool count written capitalized or as a numeral passes (edge-case-hunter): a changed tool count fails `registered.length === 6` first.
- `false` ACs lack `mutation:` lines (verification-gap): every AC has one (Rule 19 is one per AC); this review's new tests have theirs below.
- `low` the stale-client test reads the shared client, which an exported OCD_ROOT changes (verification-gap): CI exports none; the whole suite shares this premise.
- `low` "the answer is not one text block" is wording outside `lines.ts` (acceptance-auditor): the client's own diagnostic, which the spec allows, on a path `list_decisions` never takes.
- `low` (the other half of a grouped row) no deny-list for assistant products or comparisons in `readme-part.test.mjs` (blind-hunter): a fix adds a guard; the part complies today (acceptance-auditor checked).

## Spec Change Log

## Review Triage Log

### 2026-12-10 - Review pass
- verdicts: 33 findings - high 0, medium 1, low 23, false 9, maybe-false 0
- findings:
  - `[medium]` `[patch]` verification-gap: a stale client (present, differs from the contract) is never shown to be rewritten - patched: test `a client that differs from the contract is rewritten` added to `canned-request.test.mjs`; mutation (generate only when the client is missing) went red there and at the no-python3 test, then restored.
  - `[low]` `[patch]` blind-hunter, edge-case-hunter (x3 rows, one root cause): the catch prints the server's last stderr line for any failure, so an unrelated older line can hide the real message - patched: the line is used only when the error is the server's exit.
  - `[low]` `[patch]` blind-hunter, edge-case-hunter (2 rows): reads.mjs canned check misreports when `tools/call list_decisions` is absent (indexOf -1) - patched: `assert.ok(at > 0)`.
  - `[low]` `[patch]` edge-case-hunter: the stack check looks for the password in stderr only - patched: stdout too.
  - `[low]` `[patch]` verification-gap: `readme-part.test.mjs` header says the commands "are the ones that run" - patched: the header says they are pinned as text and run by canned-request.test.mjs and the stack run.
  - `[low]` `[reject]` blind-hunter, verification-gap, intent-alignment, verification-gap other (4 rows): password-redaction branch and the "not one text block" branch are untested - the server never echoes the password and a test needs a fake server; defensive branches, a fix is more than a direct correction.
  - `[low]` `[reject]` blind-hunter, edge-case-hunter (2 rows): `initialize` JSON-RPC error is not checked - the code is the moved test client unchanged; reachable only on a protocol mismatch.
  - `[low]` `[reject]` blind-hunter, verification-gap other (2 rows): the login order in `reads-script.test.mjs` assumes the server signs in at start - documented in the test header, and a change fails loudly, not vacuously.
  - `[false]` `[reject]` blind-hunter: README lacks an expected-output sample and failure guidance - the README text is fixed word for word by the spec (veto-window text); not a defect of the diff.
  - `[false]` `[reject]` blind-hunter: spec frontmatter `in-progress` next to the result line - finalize writes `done` and the result block.
  - `[false]` `[reject]` blind-hunter: `python-unit.test.sh` failure unproven as environmental - no Python file is in the diff, and the script now exits 0 on this tree after the stack run filled the dataset cache.
  - `[low]` `[reject]` edge-case-hunter (2 rows): no timeout if the server never answers - the transport's API call has `AbortSignal.timeout(ANSWER_LIMIT_MS)`, so a hang is bounded; a guard adds a timer.
  - `[false]` `[reject]` edge-case-hunter: only one package is checked - the spec fixes the check on `@modelcontextprotocol/server/package.json`.
  - `[low]` `[reject]` edge-case-hunter: Node older than 26 fails on the static `.ts` import before line P - the README names Node.js 26; a guard adds a version branch.
  - `[low]` `[reject]` edge-case-hunter: EPIPE on a closed stdout pipe - theoretical.
  - `[false]` `[reject]` edge-case-hunter: an error body with a newline breaks the one-line claim - the text block is the server's `JSON.stringify` of the body, one line.
  - `[false]` `[reject]` edge-case-hunter: a long generator message after line G - the spec says print the error's message.
  - `[false]` `[reject]` edge-case-hunter: the stack run's environment has no TMPDIR - the spec fixes it as PATH and the three variables.
  - `[low]` `[reject]` verification-gap: reads-script departures only observe `data` and the exit code - AC3 has its mutation recorded; more departures not needed.
  - `[low]` `[reject]` verification-gap other: mutation lines read `mutation (ACn):` - content is complete.
  - `[low]` `[reject]` intent-alignment (2 rows): the README's literal commands are not run; the network-free claim is a source pattern - Story 30.2 owns the README run; the stub tests count exactly two requests.
  - `[false]` `[reject]` intent-alignment (2 rows): the copy tests add `OCD_ROOT`; stub versus stack scope - the spec prescribes `OCD_ROOT` for the copies and the stack check runs the real install.

## Design Notes

**ADs:** AD-25 (one script in `mcp/`; the test runs the same script; no rule or wording of its own; not in the install or the IPM package), AD-22 (the stub run is tier 1 in the static job; the stack run is tier 3), AD-16 (the configured account, tokens only), AD-14 (the client is generated from the contract), AD-15 and AD-21 (the screen formats nothing: every figure and sentence of the list is the API's, so the API's answer is what the screen shows), AD-17 (the package is untouched). No AC contradicts an AD.

**Reading of the test-placement AC (veto window: it reads an AC; HALT not taken).** "Runs as a test against a running stack ... and checks the printed list against the decision-list call" is met by the canned check in `reads.mjs`, which `ci/tier3/mcp-reads.test.sh` runs against a fresh install of its own, picked up by `ci/tier.sh 3` as it is today. "CI finds the test under `mcp/` by Epic 1's folder convention and runs it in Epic 1's job with Node" is met by `mcp/test/canned-request.test.mjs`, which `ci/mcp-tests.sh` runs in the static job against a stub of the API. Both run the same command, `node canned-request.mjs`. No CI job, workflow edit or tier 3 script is added, and no third stack install. Alternative (rejected): a new `ci/tier3/mcp-canned.test.sh`, which costs a third install of about 105 s for one more call.

**"Matches Sam's screen".** The screen shows GET `/v1/decisions` as served (AD-15: it never formats a number, a date or a sentence). Story 29.2's browser spec already checks the screen's count against that call. So the check compares the printed answer with that call, read with the screen's channel, as AC3 words it.

**Decided in-stage (veto-window items flagged):**
- (veto: public text) Lines P and G, and the README part below.
- Print format: the MCP method names as two headings, the tool names one per line, then the answer's text block byte for byte (raw JSON as served). A person can pipe it to `python3 -m json.tool`. Pretty-printing was rejected: a `JSON.parse` round trip may change a number's text.
- "One command" is the canned request itself. `npm ci` is a one-time setup step that the script names and never runs itself (safe default: no download the person did not start). The script always calls the generator, which writes only when the client differs. The client therefore follows the contract after an update, and a missing client is written (DW-563).
- The script passes its own environment to the server unchanged. The server reads only the three variables.
- An error answer exits 1 but is still printed, because it is the API's body.
- `ci/tier3/mcp-reads.test.sh` is not edited. The coordination summary lists existing `ci/tier3/*` files as held, and its header stays accurate: it runs `reads.mjs`, which now holds one more check.
- README file `45-mcp.md`: right after the IPM part, whose last sentence names the MCP server, and before the task parts (51 to 60).

**README part (public text, veto window).** `docs/readme/45-mcp.md`, every sentence, exactly (code blocks as shown):

    ## MCP server

    OcuDocket has an optional MCP server, so that an MCP client can read the decision list and approve a decision. Its six tools are the decision list, one decision, the next-expiring lot for a part, the on-time share by supplier, the storm warning, and Approve. Each tool calls OcuDocket's API and returns the API's answer as served, so the client gets the same decisions, order and figures as Sam's screen. The Approve tool applies nothing unless the request names the option and repeats its amount.

    The MCP server runs on your own machine and needs Node.js 26 and Python 3 there. The install does not start it, and the IPM package does not install it. It signs in to a running install of OcuDocket with an account of that install, which it reads from three environment variables:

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

    If you changed the port, the account or the password of your install, use yours.

    It prints `tools/list` and the names of the six tools, then `tools/call list_decisions` and the decision list in JSON, exactly as the API serves it: the same decisions, in the same order, with the same figures and the same as-of date as Sam's screen.

    Each run also writes the API client that the MCP server uses, from the contract in `contract/`; that step needs Python 3. If the packages are not installed, the command says so and stops.

    ### Connect an MCP client

    1. Install the packages and run the canned request once, as above. This writes the API client that the MCP server needs. Run it again after you update the repository.
    2. In your MCP client, add a server that the client starts over stdio, with:
       - the command `node`;
       - one argument: the full path of `mcp/src/server.ts` in the repository's folder;
       - the three environment variables above, with the address and the account of your install.
    3. Start the client again. It lists the six tools of the MCP server.

    Keep the password in your client's own configuration on your machine, and do not commit it.

**Integration ACs (Rule 1):** the Matrix's Integration row (a real install). **Consumes:** 29.1's server, `list_decisions` and configuration, `tools/generate.mjs`, the stdio client of `support.mjs` (moved), `reads.mjs` and `ci/tier3/mcp-reads.test.sh`, `ci/mcp-tests.sh`. **Consumed-by:** Story 30.2 (the README check reads the MCP part and its working examples, FR-44). The stdio client module is consumed by `canned-request.mjs` and `support.mjs` (and through it by every MCP test and `call.mjs`).

**Rule 2:** the stdio client moves into `mcp/tools/stdio-client.mjs` and is not copied. The canned script follows `test/stack/call.mjs` (start, one call, the password guard on the server's line), which stays because it prints any tool's result for the browser spec. The stack check extends `reads.mjs`, and its stub departures extend `reads-script.test.mjs`.

**Dependencies:** none added (29.1's lockfile).

**Ledger inbox:** DW-563 is addressed by the packages check, the generator call and their Matrix rows, and by the README's Node.js 26 and Python 3 lines and its setup steps.

**F-13:** no owner answer is an input to this story.

**Footprint extensions (report):** none. `docs/readme/45-mcp.md` is the epic's own README part, and everything else is under `mcp/`.

**Tier 3 time (DW-562):** one more server start, sign-in and list call in the existing `mcp-reads` run. Measured on the stack run: the canned request (spawn, generator call, server start, sign-in, list call, exit) took 0.325 s (one run, timed around `cannedRequest()` with a temporary print, removed); the whole `ci/tier3/mcp-reads.test.sh` took 113 s and 116 s, of which 105 s are the install. No install is added.

**Split, if needed (F-13):** 29.3a (stdio client move, script, `canned-request.test.mjs`, the `reads.mjs` check) and 29.3b (README part and `readme-part.test.mjs`), with no AC dropped.

## Verification

**Commands:** (`TMPDIR=<tmp>/claude-501/s/423686950931/scratchpad` exported; `timeout: 600000` each; one per call)
- `bash ci/mcp-tests.sh` (loop) -- expected: `PASS mcp: <n> tests`, n above 105.
- `bash ci/tests/readme.test.sh` (loop) -- expected: exit 0.
- `bash ci/static-checks.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/mcp-tests.test.sh`, `bash ci/tests/mcp-package.test.sh`, `bash ci/tests/release-tree.test.sh`, `bash ci/tests/tableau-files.test.sh`, `bash ci/tests/static-checks.test.sh` (held; run, never edit) (once, one per call) -- expected: exit 0 each.
- `bash ci/tier.sh 3 --list` (once) -- expected: the same list as before (`mcp-approve`, `mcp-reads` among them, nothing new); starts nothing.
- `docker compose ls -a | grep ocd-epic-29; bash ci/tier3/mcp-reads.test.sh > "$TMPDIR/mcp-reads.log" 2>&1; echo rc=$?; docker compose ls -a | grep ocd-epic-29` (once, alone; `OCD_STACK_CAP=8` if the cap of 4 refuses) -- expected: rc=0, `PASS canned request: ...`, `mcp_reads_fails=0`, both greps empty. Over 180 s: wait for the completion notice; never a second copy.

**Mutations (Rule 19), to record:** AC1: the script prints the names sorted, or prints the parsed and re-serialized answer -> `canned-request.test.mjs` red. AC2: the packages check or the `generate()` call removed -> `canned-request.test.mjs` red (packages-missing, client-missing). AC3: the script reverses the decision groups before printing -> `reads-script.test.mjs` red at `FAIL canned request:` (it runs `reads.mjs`'s check against a stub), then the clean stack run. AC4: `canned-request.test.mjs` renamed to a name not ending in `.test.mjs` -> the count of `bash ci/mcp-tests.sh` falls by its tests (the convention itself is pinned by `ci/tests/mcp-tests.test.sh`); restored. AC5: the command line in `45-mcp.md` changed -> `readme-part.test.mjs` red.

**Shared surfaces:** `ci/mcp-tests.sh`'s count; `reads-script.test.mjs`'s PASS count (9 -> 10) and names; `source-rules.test.mjs` (one test more; `src/` stays six files); `support.mjs`'s `startServer` (same signature); `docs/readme/*` as read by `ci/static-checks.sh`, `ci/readme.py`, `release-tree.test.sh`, `tableau-files.test.sh` and Story 30.2; `ci/tier.sh 3 --list` unchanged. Every test added or changed passes on a fresh environment, in either order. The stub tests start their own stubs and copies, and the stack check runs on the stack its script installs and takes down.

**Mutations (Rule 19), recorded (each applied, the named test observed red, then restored with `cp` of a backup; the tree byte-identical, `git status` as before):**
- mutation (AC1): the script prints the tool names sorted (`.sort()` after the `tools/list` map) -> `canned-request.test.mjs` red (5 of 9: happy path, the repository-folder run, the no-key run, the client-missing run and the API-error run).
- mutation (AC1): the script prints the answer parsed and pretty-printed (`JSON.stringify(JSON.parse(text), null, 2)`) -> `canned-request.test.mjs` red (the same 5).
- mutation (AC2): the packages check disabled -> `canned-request.test.mjs` red at "without the packages it says to run npm ci" (1 test).
- mutation (AC2): `generate()` called only when the client is missing -> `canned-request.test.mjs` red at "a client that differs from the contract is rewritten" and at the no-python3 test (2 tests).
- mutation (AC2): the `generate()` call removed -> `canned-request.test.mjs` red at "a missing client is generated" and "without python3" (2 tests).
- mutation (AC3): the script reverses the decision groups before printing -> `reads-script.test.mjs` red (the agreeing run, at `FAIL canned request:`, and the departure test whose reversal the mutation cancels); the clean stack run then passes with `PASS canned request: ...`.
- mutation (AC4): `canned-request.test.mjs` renamed to `canned-request.check.mjs` -> `bash ci/mcp-tests.sh` prints `PASS mcp: 112 tests` instead of 121; renamed back.
- mutation (AC5): the command line of `45-mcp.md` ends `node canned.mjs` -> `readme-part.test.mjs` red at "the canned block is the one command".

**QA additions (QA), 2026-12-10 (tests added to existing files; each mutation applied, the named test observed red, then restored with `cp` of a backup, tree as before):**
- (QA) `mcp/test/canned-request.test.mjs`: three tests, a server that stops and says why / says nothing / says a line holding the password (a copy of `mcp/` whose `src/server.ts` is three lines): stderr is the server's last line, `the server exited`, and never the password; stdout empty; exit 1; no request.
- (QA) `mcp/test/source-rules.test.mjs`: the canned request and the stdio client import no network module, name no network object and read no environment variable but `OCUDOCKET_MCP_PASSWORD`.
- (QA) `mcp/test/readme-part.test.mjs`: three tests, the files the part names exist and its three variables are read by `src/config.ts`; "six tools" (three times) equals the six registered tools; the example address and account equal the install part's.
- mutation (QA, AC1): the exit code of an error answer dropped (`if (result.isError) code = 1` removed) -> `canned-request.test.mjs` red at "an API error is printed as served and the exit is 1".
- mutation (QA, AC3): the script prints the tool names sorted -> `reads-script.test.mjs` red (the agreeing run, at the canned request's check of the printed names).
- mutation (QA, AC1/AC3): the script prints one more line after the answer -> `reads-script.test.mjs` red (the agreeing run, "the answer is not exactly one line").
- mutation (QA, no model and no call of its own): `import http from 'node:http'` added to the script -> `source-rules.test.mjs` red.
- mutation (QA, never print the password): the password test removed from the line the script prints -> `canned-request.test.mjs` red at "a server that stops and says a line with the password".
- mutation (QA, the server's own line): the server's last stderr line never used -> `canned-request.test.mjs` red (3 tests).
- mutation (QA, AC5): `mcp/src/server.ts` in the README part changed to `mcp/src/main.ts` -> `readme-part.test.mjs` red at "the files the part names exist ...".

**Code review additions (CR), 2026-12-10 (each mutation applied, the named test observed red, then restored with `cp` of a backup and checked with `cmp`):**
- mutation (CR, AC2 server stops): the crash branch removed (`const said = last;`) -> `canned-request.test.mjs` red at "a server that stops and crashes".
- mutation (CR, AC2 packages missing): the check back to `@modelcontextprotocol/server/package.json` alone -> `canned-request.test.mjs` red at "with only one of the packages installed".
- mutation (CR, Boundaries: paths from the script's own location): `generate({ mcpDir: process.cwd() })` -> `canned-request.test.mjs` red at "it runs from the repository's folder ..., and writes the client beside the script".
- mutation (CR, Integration row: retry once): the canned check's loop to `attempt <= 1` -> `reads-script.test.mjs` red at "a state version that moves once is read again".
- mutation (CR, Integration row: then FAIL): the canned check's `assert.ok(last.steady, ...)` removed -> `reads-script.test.mjs` red at "a state version that moves on every read"; the same for `sameAnswer`'s `assert.ok(pair.steady, ...)`.
- mutation (CR, comparison proves something): the canned check's non-empty guard removed -> `reads-script.test.mjs` red at "an install with no decision fails the list check and the canned request".
- After the last patch: `bash ci/mcp-tests.sh` PASS mcp: 132 tests; `ci/tests/readme.test.sh`, `ci/tests/python-unit.test.sh` (1216 tests) and `ci/static-checks.sh` exit 0. `ci/tier3/mcp-reads.test.sh` not run: the `reads.mjs` changes use the shapes the clean stack run already read (`data.groups[].decisions`, stderr of a successful run), and `reads-script.test.mjs` runs the whole script against the stub.

**Results (this worktree, `TMPDIR` = the session scratchpad):** `bash ci/mcp-tests.sh` `PASS mcp: 121 tests` (was 105 before this story); `ci/tests/readme.test.sh`, `ci/static-checks.sh`, `ci/tests/mcp-tests.test.sh`, `ci/tests/mcp-package.test.sh`, `ci/tests/release-tree.test.sh`, `ci/tests/tableau-files.test.sh` and `ci/tests/static-checks.test.sh` exit 0; `ci/tier.sh 3 --list` unchanged (`mcp-approve`, `mcp-reads` among 10 scripts); `ci/tier3/mcp-reads.test.sh` rc=0 with `PASS canned request: node canned-request.mjs prints the tools and GET /v1/decisions` and `mcp_reads_fails=0`, and no `ocd-epic-29` project before or after. `ci/tests/python-unit.test.sh` exits 1 on two tests of `python/tests/test_agreement.py` that need the host dataset cache (`run python3 -I ci/dataset.py fetch`); no Python file is touched by this story.

## Auto Run Result

Status: done
Blocking condition: none

Summary: `node canned-request.mjs` (in `mcp/`, or `node mcp/canned-request.mjs`) checks the packages, generates the API client, starts the server over stdio, lists the tools, calls `list_decisions` and prints the names and the answer as served; the stdio client moved into `mcp/tools/stdio-client.mjs`; lines P and G are in `mcp/src/lines.ts`; the README part `docs/readme/45-mcp.md` is in.

Files: `mcp/canned-request.mjs`, `mcp/tools/stdio-client.mjs`, `mcp/src/lines.ts`, `mcp/test/support.mjs`, `mcp/test/canned-request.test.mjs`, `mcp/test/readme-part.test.mjs`, `mcp/test/source-rules.test.mjs`, `mcp/test/reads-script.test.mjs`, `mcp/test/stack/reads.mjs`, `docs/readme/45-mcp.md`, this spec. Footprint extensions: none.

Review: 33 findings (medium 1, low 23, false 9); 5 patch entries applied (1 medium, 4 low), none deferred, 28 rows rejected with reasons in the triage log. Follow-up review recommended: false (one medium patched).

Verification (after the last patch): `bash ci/mcp-tests.sh` PASS mcp: 122 tests; `ci/static-checks.sh`, `ci/tests/readme.test.sh`, `ci/tests/python-unit.test.sh` exit 0; `ci/tier.sh 3 --list` unchanged; `ci/tier3/mcp-reads.test.sh` rc=0 with `PASS canned request` and `mcp_reads_fails=0`, no `ocd-epic-29` project before or after. The other held test scripts passed before the patches and the patches touch only `mcp/`.

Residual risks: the README commands are checked as text and by the stack run, not executed by the README check (Story 30.2).
