---
title: 'Story 29.4: Epic 29 burn-down'
type: 'chore'
created: '2026-12-10'
status: 'done'
baseline_revision: '8df2f4f7ed6a521c54f1393e9b67a7eb26832715'
baseline_commit: '8df2f4f7ed6a521c54f1393e9b67a7eb26832715'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** `docs/readme/45-mcp.md` tags its two command blocks `ci-run: mcp-packages` (`cd mcp` / `npm ci`) and `ci-run: mcp-canned` (the env-var line plus `node canned-request.mjs`), but nothing runs them: `run_block` of the held `ci/install-tier/lib.sh` is never called for them, `ci/static-checks.sh` checks the marker only and `mcp/test/readme-part.test.mjs` compares text (DW-579; owner answer U-186: close it before Story 30.2). The retrospective also left four small MCP fixes (action item 4).

**Approach:** On the fresh install `ci/tier3/mcp-reads.test.sh` already makes, `mcp/test/stack/reads.mjs` takes both blocks out of `docs/readme/45-mcp.md` in the stack's own folder (a copy of the tree), puts the stack's address and account in place of the README's, runs them in one `bash -e -c` shell from that folder, and compares what is printed with GET `/v1/decisions`, as the canned check does. A new module holds the extraction and the substitution; a stub-level test pins it in the static job. The four retro fixes ride along.

## Boundaries & Constraints

**Always:**
- **Extraction** follows `block()` of `ci/install-tier/lib.sh` (read, never sourced, never edited): the line exactly `<!-- ci-run: NAME -->`, blank lines allowed after it, then a line exactly ` ```sh `, then the block's lines up to a line exactly ` ``` `. A missing marker, a renamed marker, another fence language, an unclosed fence or an empty block is an error that names the block.
- **Substitution** (only in `mcp-canned`; `mcp-packages` is run word for word): for each of `OCUDOCKET_MCP_URL`, `OCUDOCKET_MCP_USER`, `OCUDOCKET_MCP_PASSWORD`, the assignment `NAME=<value>` (value = the run of non-blank characters after `=`) must occur exactly once in the block, else an error naming the variable; its value is replaced by the stack's: the URL by the stack's origin (`new URL(OCUDOCKET_MCP_URL).origin`, e.g. `http://127.0.0.1:24123`), the user and password by the account `reads.mjs` already uses. A value made only of `[A-Za-z0-9_./:@%+,=-]` is inserted as is; any other value is single-quoted for the shell (`'` + value with each `'` as `'\''` + `'`). **Not changed:** every other character of both blocks (`cd mcp`, `npm ci` with no added flag, `node canned-request.mjs`, the line order and breaks), the shell (`bash -e -c`, as `run_block` does), the order (packages block, a newline, canned block, in ONE shell, so block 2 runs in the folder `cd mcp` left).
- **Where it runs:** cwd = the stack's own folder (`dir=` of `ci/stack.sh info --name <stack>`): the assembled release tree the install was made from (the repository's tracked files plus `README.md`; no `mcp/node_modules`, no `mcp/generated/`), removed with the stack by `down --name`. `mcp-reads.test.sh` passes it to `reads.mjs` as `OCD_README_ROOT`; `reads.mjs` refuses to start without it (exit 2, like a missing variable), so the check cannot be skipped silently.
- **Environment of the README shell:** `reads.mjs`'s own environment minus `OCUDOCKET_MCP_URL`, `OCUDOCKET_MCP_USER`, `OCUDOCKET_MCP_PASSWORD`, `OCD_ROOT` and `OCD_README_ROOT`, so the only account the canned request can see is the one the block sets, and the generator uses the copy's own contract. `HOME` and `PATH` pass through (npm needs them).
- **The check** `README blocks: mcp-packages then mcp-canned print the tools and GET /v1/decisions` (in `reads.mjs`, after the canned check): exit 0 (under `-e`, so every command of both blocks exited 0); the lines from the first line `tools/list` on are exactly the canned format (names = the server's `tools/list` names in order, then `tools/call list_decisions`, then one answer line); lines before `tools/list` are npm's and are not judged; the answer's `asOf`, `dataset`, `data` equal GET `/v1/decisions` (screen channel), with the same before/after state-version read and one retry as the canned check, and a non-empty list. stderr is not required to be empty (npm may warn) but never holds the password.
- **Password check (retro finding 5, both checks):** the password must not occur in stderr, nor on any stdout line other than the answer line (the one line after `tools/call list_decisions`). The answer line is covered by its deep equality with the API's own answer, so a legitimate `/ocudocket/` in an API answer passes and a leak outside the answer still fails. One function holds these assertions for both checks (Rule 2).
- **`node src/server.ts` without `generated/api.ts` (finding 3):** before anything else (before the configuration is read), the server prints line C on stderr, nothing on stdout, and exits 1; no stack trace. `session.ts` is imported only after the check (dynamic import; a type-only import keeps the `Session` type). Line C lives in `mcp/src/lines.ts`.
- Source is ASCII (Rule 14); comments state the contract, not history.

**Never:**
- No edit to held or contended files: `ci/install-tier/lib.sh`, `ci/static-checks.sh`, `ci/tier.sh`, `.github/**`, `contract/**`, other `ci/tier3/*` files, `ci/tests/*.test.sh`. No edit to `docs/readme/45-mcp.md` (DW-577 is the owner's): if a block cannot run as written, record it in this spec as evidence for DW-577 instead of changing the text.
- No new npm package, no new CI job, no new tier 3 script; `ci/tier.sh 3 --list` unchanged.
- No password in any printed line, log or FAIL message (the README shell's text holds it; never echo the script).
- No stack on a dev slot or port 52773; at most one stack of this worktree at a time.

## I/O & Edge-Case Matrix

Line C (new public text): `The API client is missing: run the canned request or node tools/generate.mjs in the mcp folder.`

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Real README extracted | `docs/readme/45-mcp.md` as it stands | `mcp-packages` = `cd mcp\nnpm ci`; `mcp-canned` = the one line; the same text `lib.sh`'s `block()` prints for both names | |
| Substitution | the real canned line; origin `http://127.0.0.1:24123`, user `sam`, password `ocudocket` | `OCUDOCKET_MCP_URL=http://127.0.0.1:24123 OCUDOCKET_MCP_USER=sam OCUDOCKET_MCP_PASSWORD=ocudocket node canned-request.mjs`; with the three values put back, the script equals the two blocks joined by a newline | |
| Quoted value | password `p'w $x` | inserted as `'p'\''w $x'`; the canned request receives `p'w $x` | |
| Block missing / marker renamed / not sh / empty | fixture part | error naming the block; nothing runs | `FAIL README blocks: ...` in `reads.mjs` |
| Variable not exactly once | canned block without, or with two, `OCUDOCKET_MCP_USER=` | error naming `OCUDOCKET_MCP_USER`; nothing runs | FAIL |
| Packages block exits non-zero | fixture `cd mcp` / `false` | shell exit non-zero; the canned block never runs | `FAIL README blocks:` names the exit code and stderr's last line (no password) |
| One shell, in order | fixture: block 1 `cd mcp`, block 2 prints its cwd and the three variables | cwd = `<root>/mcp`; values = the stack's, not the README's | |
| Password printed by a block | fixture block 1 prints the password | `FAIL README blocks:` (leak outside the answer) | |
| `/ocudocket/` in an answer | stub list holds a `/ocudocket/...` string; password `ocudocket` | canned and README checks PASS | |
| Direct start without client | copy of `mcp/` with no `generated/`, `node src/server.ts`, the three variables | stderr = C + `\n`; stdout empty; exit 1; no request | |
| Integration (Rule 1) | fresh stack (steps 1, 2a), the stack's account | `ci/tier3/mcp-reads.test.sh` prints `PASS README blocks: ...` and `mcp_reads_fails=0`; both blocks exit 0; the printed list equals GET `/v1/decisions` | state version moved: retry once, then FAIL |

</intent-contract>

## Code Map

- `ci/install-tier/lib.sh:31-51` -- HELD (Epic 18), read only. `block()` (awk: marker, blanks, ` ```sh `, lines, ` ``` `) and `run_block()` (`cd <dir> && bash -e -c "$text"`). Not safe to source from a tier 3 script: it sets `trap cleanup EXIT`, whose `cleanup` reads `$down`, `$nobash`, `$copy`, `$custom` (unbound under `set -u`) and runs `rm -rf "$scratch"`, replacing `mcp-reads.test.sh`'s own trap (stack down). So the convention is ported to Node, and a test compares the port with `block()` (function text taken with `sed -n '/^block() {/,/^}/p'` and evaluated in a throwaway `bash`, no `rm`).
- `ci/tier3/mcp-reads.test.sh` -- Epic 29's own (created by 29.1; not on the held lists). `sdir` (line 77) is the stack's folder; line 113 runs `reads.mjs` with the three variables: ADD `OCD_README_ROOT="$sdir"`. Lines 2-11: header names only the five read tools (finding 6): REWRITE to name the canned request (FR-44, Story 29.3) and the README blocks (Story 29.4, DW-579), and that the blocks run in the stack's folder.
- `mcp/test/stack/reads.mjs` -- `cannedRequest()` (:70), the canned check (:92-120; password check :103 = finding 5), `direct()`, `check()`. ADD the README check after the canned check; MOVE the canned check's output assertions into one function used by both checks; require `OCD_README_ROOT` (:12-16); header (:1-7) names the README check and the variable.
- `mcp/test/reads-script.test.mjs` -- runs `reads.mjs` against a stub; agreeing run pins PASS names (shared surface: one more PASS line). Logins: 1st the script's server, 2nd the canned request's; the README run's server is the 3rd. Its spawn env (:59) must add `OCD_README_ROOT` = a fixture root under `TMPDIR`: `docs/readme/45-mcp.md` = the real part with the `npm ci` line of `mcp-packages` replaced by a stand-in that exits 0 (no install in the static job), and `mcp` a symlink to `MCP_DIR`.
- `mcp/test/readme-part.test.mjs:13-18` -- its own regex `block(name)`: REPLACE with the new module's extraction (Rule 2); its assertions stay. Header :1-3 says the blocks are now run by the stack check.
- `mcp/src/server.ts:1-8` -- static `import { Session } from './session.ts'` loads `../generated/api.ts` (`session.ts:3`) before any code: the raw `ERR_MODULE_NOT_FOUND`. `tools.ts:11` imports `ApiClient` as a type only (erased): no change there.
- `mcp/src/lines.ts` -- home of the server's words: ADD line C.
- `mcp/test/canned-request.test.mjs:50-62` -- `copyOfMcp(t, { packages })`: a copy of `mcp/` without `generated/` (reuse for the direct-start test).
- `mcp/test/support.mjs` -- `runNode`, `serverEnv`, `MCP_DIR`, `ROOT`, `startStub`, `tokenPair`.
- `mcp/test/source-rules.test.mjs` -- `src/` stays six files; ASCII for every `.mjs`/`.ts` (covers the new module).
- `mcp/package.json:7` -- description "read tools" (finding 7). No test pins it (`grep` of `mcp/test`, `ci/tests/mcp-package.test.sh`).
- `mcp/package-lock.json` -- no `hasInstallScript`: the README's plain `npm ci` runs no install script.
- `ci/stack.sh` -- `info` prints `dir=` and `url=http://127.0.0.1:<port>/ocudocket/api`; `down --name` removes the folder. `ci/release-tree.sh` -- the tree is the tracked files + `README.md` + the contract bundle + the built screen (its `node_modules` removed): `mcp/`, `web/tools/`, `ci/contract.py`, `contract/`, `docs/readme/45-mcp.md` are in it.

## Tasks & Acceptance

**Execution:**
- `mcp/test/stack/readme-blocks.mjs` -- NEW: `readmeBlock(markdown, name)` (lib.sh's convention), `withStack(cannedText, { origin, user, password })` (the substitution), `readmeScript(markdown, account)` (packages + `\n` + substituted canned), `runReadmeBlocks({ root, account, env })` (reads `<root>/docs/readme/45-mcp.md`, spawns `bash -e -c <script>` with cwd `root`, resolves `{ code, stdout, stderr }`); header: what it pins, the lib.sh reason for the port -- DW-579, Rule 2.
- `mcp/test/readme-blocks.test.mjs` -- NEW, static job: every Matrix row but Direct start and Integration, the real part and fixtures under `TMPDIR`; the parity test with lib.sh's `block()` -- the stub-level pin U-186 asks for.
- `mcp/test/stack/reads.mjs` -- the README check, the shared output assertions, the narrowed password check, the required `OCD_README_ROOT`, header -- DW-579, finding 5.
- `mcp/test/reads-script.test.mjs` -- fixture root in every run; agreeing run expects `PASS README blocks: ...`; departures: (a) the fixture part has no `mcp-canned` marker -> `FAIL README blocks:`, exit 1; (b) the fixture packages block exits 1 -> `FAIL README blocks:` with the exit code, no password; (c) the fixture packages block prints the password -> `FAIL README blocks:`; (d) the stub's list holds `/ocudocket/` and the password is `ocudocket` -> canned and README checks PASS; (e) no `OCD_README_ROOT` -> exit 2.
- `mcp/test/readme-part.test.mjs` -- use `readmeBlock` -- Rule 2.
- `mcp/src/lines.ts` -- line C -- finding 3.
- `mcp/src/server.ts` -- the client check first, dynamic import of `session.ts`, header -- finding 3.
- `mcp/test/canned-request.test.mjs` -- test `node src/server.ts without generated/ prints one line and exits 1` on `copyOfMcp(t, { packages: true })` (Matrix row Direct start) -- finding 3.
- `ci/tier3/mcp-reads.test.sh` -- `OCD_README_ROOT="$sdir"` on the `reads.mjs` line; header -- DW-579, finding 6.
- `mcp/package.json` -- description `The OcuDocket MCP server: read tools and the approve tool over the API contract, on stdio.` -- finding 7.
- `mcp/test/source-rules.test.mjs` -- one test: the description of `package.json` names `approve` -- pins finding 7.

**Acceptance Criteria:**
- Given a fresh install of the supplied dataset on the stack `ci/tier3/mcp-reads.test.sh` installs, when the test takes the `mcp-packages` and `mcp-canned` blocks of `docs/readme/45-mcp.md` and runs them in one shell, in order, from the stack's folder, changing only the address and the account to the stack's, then both blocks exit 0 and the printed decision list equals GET `/v1/decisions` (`PASS README blocks: ...`, `mcp_reads_fails=0`) (DW-579).
- Given a README part whose block is missing, renamed, not `sh`, or exits non-zero, or whose canned block lacks one of the three assignments, when the static job's `readme-blocks.test.mjs` and `reads-script.test.mjs` run, then they are red as the Matrix says, and the real part passes extraction and substitution.
- Given `node src/server.ts` in a copy of `mcp/` with no `generated/`, when it starts, then stderr is line C alone, stdout is empty, the exit is 1.
- Given an API answer that legitimately holds `/ocudocket/` and the password `ocudocket`, when `reads.mjs` runs, then the canned and README checks pass; given a block that prints the password, then the README check fails.
- Given `mcp/package.json`, when `source-rules.test.mjs` runs, then its description names the approve tool as well as the read tools.

### Review Findings

Code review 1 (2026-12-10, full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own Rule 2 check). Each line: severity, fix-risk, footprint.

- [x] [Review][Patch] The default password `ocudocket` is in the stack folder's name on the hosted lane and on the main checkout (`ocd-ocudocket-mcpreads<pid>`), so a README failure whose stderr names that folder is reported as "the password is in stderr", which hides the exit code and its reason, and a warning naming the folder would be a false red; the leak check ignores the folder's own path (med, fix-risk low, in-story) [mcp/test/stack/reads.mjs:assertNoLeak]
- [x] [Review][Patch] The environment test cannot fail for the three account variables: the canned block's inline assignments mask them; the packages block now prints them (Rule 19; med, low, in-story) [mcp/test/readme-blocks.test.mjs:131]
- [x] [Review][Patch] The README check's before/after state-version read is unpinned: removing it leaves every test green; the moves-on-every-read test now also requires `FAIL README blocks` (Rule 19; med, low, in-story) [mcp/test/reads-script.test.mjs:271]
- [x] [Review][Patch] Rule 2: `runReadmeBlocks` repeats `runNode`'s spawn-and-collect body (`mcp/test/support.mjs:83-93`) with no stated reason; both now use one `runCommand` (med, low, in-epic file `support.mjs`, patched here as the epic's last story) [mcp/test/stack/readme-blocks.mjs:runReadmeBlocks]
- [x] [Review][Patch] Rule 2: `printedAndApi` repeats `both()`'s two-attempt steady read of the API (`mcp/test/stack/reads.mjs`) with no stated reason; both now use one `steadily()` (med, low, in-story) [mcp/test/stack/reads.mjs:printedAndApi]
- [x] [Review][Patch] A spawn failure of the README shell is an uncaught `error` event: `reads.mjs` dies without `mcp_reads_fails=`, and Node prints the error's `spawnargs`, which hold the script and so the password, into the tier 3 log; the runner now rejects, and the check prints the message only (low, low, in-story) [mcp/test/stack/readme-blocks.mjs:runReadmeBlocks]
- [x] [Review][Patch] An answer line that is not JSON reaches `JSON.parse`, whose error quotes the line, and the answer line is exempt from the leak check, so the password could reach a FAIL line (the narrowed check opened this path); the parse now fails with a fixed message (low, low, in-story) [mcp/test/stack/reads.mjs:assertPrinted]
- [x] [Review][Patch] The FAIL line of a failing packages block is not checked for stderr's last line (Matrix row "Packages block exits non-zero"); the departure now writes a line to stderr and requires it (low, low, in-story) [mcp/test/reads-script.test.mjs:185]
- [x] [Review][Patch] A marker at the end of the part (no fence after it) is reported as "has no closing fence"; it is now "is not followed by an sh fence", with a parity case against `block()` (low, low, in-story) [mcp/test/stack/readme-blocks.mjs:readmeBlock]
- [x] [Review][Patch] The tier 3 header says the README check runs "Last" (it is the third check) and calls two different folders "the tree" (low, low, in-story) [ci/tier3/mcp-reads.test.sh:2-15]
- [x] [Review][Patch] AC2's extraction rules have no `mutation:` line (Rule 19 LOW, closed in this pass) [spec ## Verification]
- [x] [Review][Defer] No timeout on the README shell (low, fix-risk med: a kill of bash leaves npm and node holding the pipes) [mcp/test/stack/readme-blocks.mjs:runReadmeBlocks] — deferred: DW-586 `wontfix-accepted`, reopen_if an mcp-reads tier 3 log shows no README blocks PASS/FAIL line 10 min after its install line; a stall ends red at the job's limit, never a false pass.
- [x] [Review][Defer] The fresh folder is not asserted (low, low) [ci/tier3/mcp-reads.test.sh:117] — deferred: DW-587 `wontfix-theoretical`; `npm ci` deletes `node_modules` and the canned request regenerates the client on every run, so a warm folder cannot make a broken block pass; real if the packages block stops being `npm ci` or the canned request skips generation.

All 11 patches applied by the reviewer. Tests added to existing files: `reads-script.test.mjs` (`a folder whose name holds the password is not a leak ...`; `an answer line that is not JSON and is the password ...`; departure (b) now writes a stderr line; the moves-on-every-read test requires `FAIL README blocks`); `readme-blocks.test.mjs` (`a shell that cannot be started is a rejection with the message only ...`; the environment test's packages block; the parity case `a marker at the end of the part`). Run after the last patch: `ci/mcp-tests.sh` PASS mcp: 158 tests; `ci/static-checks.sh`, `ci/tests/python-unit.test.sh` (1216), `ci/tests/readme.test.sh`, `ci/tests/mcp-package.test.sh`, `ci/tests/mcp-tests.test.sh` exit 0; `ci/tier.sh 3 --list` unchanged (10 scripts). `ci/tier3/mcp-reads.test.sh` not run in review (no finding needed a stack; the stub run of `reads.mjs` covers every changed path).

**Rejected:**
- `low` (Blind + Edge) `withStack` takes `\S+` as the value, so a quoted or `&&`-joined value would be mangled instead of refused: the spec defines the value as the run of non-blank characters, and the canned line is pinned word for word by `readme-part.test.mjs` and `readme-blocks.test.mjs`, which go red first; a refusal adds a guard.
- `low` (Edge) `node src/server.ts` without `node_modules` keeps Node's own error: spec-bound (Design Notes: finding 3 covers the missing client only; reopen_if a person reports it).
- `low` (Edge) A stale `generated/api.ts` that no longer exports what `session.ts` imports gives Node's trace: the README says to run the canned request again after an update, and a line for it would be new public text.
- `low` (Edge) The answer line's fields that `assertPrinted` does not compare (`asOfText`, `stateVersion`) are exempt from the leak check: the line is the API's answer as served (AD-25); real if a tool or the canned request added a field of its own.
- `false` (Verification) The symlinked `mcp/` in the reads-script fixture is not a hermeticity break: the rewrite of `mcp/generated/api.ts` is atomic and only on a change, as in the existing canned tests; the spec sentence about copies would be a spec edit.
- `low` (Verification) The once-moved README retry test keys on the 4th API read and could stop exercising the README retry if a read were added before it: `moved === 1` plus the PASS line hold today; a sturdier key needs per-run tracking in the stub.

## Spec Change Log

## Review Triage Log

### 2026-12-10 — Review pass
- verdicts: 20 findings — high 0, medium 2, low 12, false 4, maybe-false 2
- findings:
  - `[low]` `[reject]` Blind: the README run could pass on a warm `mcp/` folder (no guard) — the folder passed is the stack's assembled tree, fresh by construction (Design Notes); a guard would need a second fixture shape and an opt-out for the stub run; not worth the branch.
  - `[medium]` `[patch]` Blind: no test for a README list that disagrees with the API — added the departure `the README blocks' server is answered another order of decision groups` in `reads-script.test.mjs`.
  - `[low]` `[patch]` Blind: `assertNoLeak` with no `tools/call list_decisions` line exempts line 0 — `answerAt` is now -1 when the marker is absent (same root cause as the edge-case finding below).
  - `[low]` `[reject]` Blind: no timeout on the README shell — the sibling `runNode` has none either; npm bounds its own fetches; reopen_if a hung `mcp-reads` run is seen.
  - `[false]` `[reject]` Blind: README stderr is never checked — the spec says stderr need not be empty (npm warns); the password check covers it.
  - `[low]` `[reject]` Blind: the description test is weak — the spec pins "names approve" and "read tools"; a tool-name check adds nothing the spec asks.
  - `[low]` `[patch]` Edge: `assertNoLeak` marker -1 — patched with the Blind finding above.
  - `[low]` `[reject]` Edge: no timeout in `runReadmeBlocks` — see the Blind timeout row.
  - `[low]` `[reject]` Edge: unhandled spawn `error` — `bash` is on every host that runs the script; the sibling helpers have the same shape.
  - `[low]` `[reject]` Edge: no `dir=` guard in `mcp-reads.test.sh` — an empty `sdir` already ends as a FAIL with `mcp_reads_fails` unset; the script reports it.
  - `[false]` `[reject]` Edge: raw module-not-found without packages — the spec (Design Notes) limits finding 3 to the missing client; the README orders `npm ci` first.
  - `[maybe-false]` `[reject]` Edge (claim): the client check is first only inside `main()` — it is the first start step; with the packages missing the README says to run `npm ci`; low if true.
  - `[maybe-false]` `[reject]` Edge (claim): an npm warning holding `ocudocket` could fail the password check — not reachable in the measured run; a false red would name itself; low if true.
  - `[medium]` `[patch]` Verification-gap: the password in stderr is not pinned by any test — added `a packages block that writes the password to stderr and exits 0`; mutation recorded below.
  - `[low]` `[reject]` Verification-gap: nothing asserts the README folder is fresh — same root cause and reason as the first Blind row; low in practice (the stack folder is made by the install).
  - `[low]` `[patch]` Verification-gap: the order of the client check before the configuration read is unpinned — added `without generated/ and without its variables` in `canned-request.test.mjs`; mutation recorded below.
  - `[low]` `[reject]` Verification-gap: line C's literal is not pinned — the sibling lines are pinned by constant too; the literal is in the spec's Matrix.
  - `[low]` `[reject]` Verification-gap: the environment-filter test has no mutation line — not an AC.
  - `[false]` `[reject]` Verification-gap: symlinked fixture cleanup — `fs.rmSync` removes the link, not its target.
  - `[false]` `[reject]` Intent auditor: report only, no finding; it names the stack run as the surface of AC1, which the tier 3 run covered (PASS README blocks, rc=0).

## Design Notes

**ADs:** AD-25 (the canned request is one script in `mcp/`; the test runs the same script, now through the README's own command; no wording of its own beyond line C, a start-up line like the existing ones in `lines.ts`), AD-22 (stub pin tier 1 in the static job; the real run in tier 3), AD-16 (the stack's account, tokens), AD-14 (the client generated from the copy's contract). No AC contradicts an AD.

**F-13 (U-186 becomes the AC):** checked against AD-25 (consistent: the automated test runs the same script, by the README's line) and the held paths (`lib.sh`, `static-checks.sh`, `tier.sh`, `ci.yml` are read or run only; `mcp-reads.test.sh` is Epic 29's own, not on `epic-17-held-files.txt` or `epic-18-held-files.txt`). No conflict, no intent gap.

**Decided in-stage (veto-window items flagged):**
- (veto: public text) Line C.
- The blocks run in the stack's own folder, not a further copy: it already is the copy of the tree the install used, it holds no `node_modules` or `generated/` (a fresh checkout's state), and `down --name` removes it, so nothing is left behind and no extra copy time is spent.
- The README check lives in `reads.mjs`, reusing its API reads, retry and comparison; the extraction and substitution are a module so the static job can pin them without a stack.
- `lib.sh` is read, not sourced (Code Map reason); the Node port is a copy with that stated reason, kept in step by the parity test.
- Quoting only for values outside the safe set keeps the README's defaults byte-identical after substitution.
- `OCD_README_ROOT` is required, so a tier 3 script that forgets it fails rather than skips.
- npm's lines before `tools/list` and npm warnings on stderr are not judged; the password check covers them.
- Finding 3 covers the missing client only; a direct start without `node_modules` keeps Node's own error (the README orders `npm ci` first). `reopen_if`: a person reports it.

**Rule 2:** extraction ported from `lib.sh` `block()` (reason above); `readme-part.test.mjs`'s regex helper is replaced by the module; the README check reuses `direct()`, the retry and one shared output-assertion function with the canned check; the direct-start test reuses `copyOfMcp`.

**Integration ACs (Rule 1):** the Matrix Integration row. **Consumes:** 29.3's canned request, README part, `reads.mjs` and the tier 3 run; `ci/stack.sh info`. **Consumed-by:** Story 30.2 (the assembled README's MCP commands are now proven by a test). The new module is consumed by `reads.mjs`, `readme-part.test.mjs` and `readme-blocks.test.mjs`.

**Ledger inbox:** DW-579 is addressed by the README check, its module and its stub pins (Tasks, Matrix, AC1-AC2).

**Dependencies:** none added.

**Footprint extensions:** none (`mcp/**` and Epic 29's own `ci/tier3/mcp-reads.test.sh`).

**Tier 3 time (DW-562):** the README run adds a fresh `npm ci` in the stack's `mcp/` (from the npm cache the earlier `npm ci` warmed), one generation and one canned request. The implement stage measures the added seconds (the `mcp-reads` total before: 113-118 s) and records them here.

Measured: `ci/tier3/mcp-reads.test.sh` took 125 s in total on the one stack run (install 115 s), against 113-118 s before: the README run adds about 7 to 12 s (one fresh `npm ci` in the stack's folder, one generation, one canned request); the script prints no timing of its own for that step, so the figure is the difference of the totals and carries the run-to-run spread of the install.

## Verification

**Commands:** (`TMPDIR=<tmp>/claude-501/s/423686950931/scratchpad` exported; `timeout: 600000`; one per call)
- `bash ci/mcp-tests.sh` (loop) -- expected: `PASS mcp: <n> tests`, n above 132.
- `bash ci/static-checks.sh` (once) -- exit 0.
- `bash ci/tests/python-unit.test.sh` (once) -- exit 0.
- `bash ci/tests/readme.test.sh` (once) -- exit 0.
- `bash ci/tests/mcp-package.test.sh` (once) -- exit 0.
- `bash ci/tests/mcp-tests.test.sh` (once) -- exit 0.
- `bash ci/tier.sh 3 --list` (once) -- the same list as before; starts nothing.
- `docker compose ls -a | grep ocd-epic-29; bash ci/tier3/mcp-reads.test.sh > "$TMPDIR/mcp-reads-29-4.log" 2>&1; echo rc=$?; docker compose ls -a | grep ocd-epic-29` (once, alone; `OCD_STACK_CAP=8` if the cap refuses) -- rc=0, `PASS README blocks: ...`, `PASS canned request: ...`, `mcp_reads_fails=0`, both greps empty; record the total seconds against 113-118 s. Over 180 s: wait for the completion notice; never a second copy.

**Mutations (Rule 19), to record:**
- AC1: the README check runs `node canned-request.mjs` in `MCP_DIR` instead of the blocks -> `reads-script.test.mjs` red at departures (a) and (b) (a missing block and a failing packages block would pass); then the clean stack run.
- AC2: the substitution also rewrites the text after the three values (e.g. replaces the whole line), or drops the exactly-once check -> `readme-blocks.test.mjs` red (substitution and variable rows); `bash -c` without `-e` -> the packages-exits-non-zero row red.
- AC3: the client check in `server.ts` removed -> the direct-start test in `canned-request.test.mjs` red.
- AC4: the password check reverted to `stdout.includes(password)` -> departure (d) red; the check limited to stderr -> departure (c) red.
- AC5: the description back to "read tools" -> `source-rules.test.mjs` red.

**Mutation results (recorded):**
- mutation: AC4, the `run.stderr.includes(password)` assertion removed -> `reads-script.test.mjs` red (`a packages block that writes the password to stderr and exits 0`); reverted (byte-identical).
- mutation: AC3, `readConfig(process.env)` first in `main()` of `server.ts` -> `canned-request.test.mjs` red (`without generated/ and without its variables`); reverted.
- mutation: AC1, the `data` comparison of `assertPrinted` removed -> `reads-script.test.mjs` red (`the README blocks' server is answered another order of decision groups`, with the canned one); reverted.
- mutation: AC1, the README check runs `node canned-request.mjs` (the canned check's runner) instead of the blocks -> `reads-script.test.mjs` red at departures (a) missing marker, (b) packages block exits 1, and (c) packages block prints the password; reverted (byte-identical).
- mutation: AC2, the exactly-once check of `withStack` disabled -> `readme-blocks.test.mjs` red (variable row and the cannot-be-taken-out row); reverted.
- mutation: AC2, `bash -c` without `-e` -> `readme-blocks.test.mjs` red (packages-exits-non-zero row); reverted.
- mutation: AC2, `withStack` also drops text after the three values (` node canned-request.mjs`) -> `readme-blocks.test.mjs` red (substitution row and quoted-value row); reverted.
- mutation: AC3, the client check in `server.ts` disabled -> `canned-request.test.mjs` red (`node src/server.ts without generated/ prints one line and exits 1`); reverted.
- mutation: AC4, the password check as `stdout.includes(password)` over the whole stdout -> `reads-script.test.mjs` red at departure (d); reverted.
- mutation: AC4, the password check limited to stderr -> `reads-script.test.mjs` red at departure (c); reverted.
- mutation: AC5, the description back to "read tools over" -> `source-rules.test.mjs` red; reverted.

**QA additions (QA):** (tests added to existing files; no stack started)
- `mcp/test/reads-script.test.mjs` (QA): `npm's own lines before tools/list are not judged: a packages block that prints some still passes the README check`; `a state version that moves once during the README check is read again: the README check passes on its second reads`.
- `mcp/test/readme-blocks.test.mjs` (QA): `the tier 3 script hands the stack's own folder (dir= of stack.sh info) to reads.mjs as OCD_README_ROOT`.
- mutation: AC1, the README check judges from line 0 instead of the first `tools/list` -> `reads-script.test.mjs` red (`npm's own lines before tools/list are not judged`); reverted (byte-identical).
- mutation: AC1, the README check makes one attempt (no retry on a moved state version) -> `reads-script.test.mjs` red (`a state version that moves once during the README check is read again`); reverted.
- mutation: AC1, `OCD_README_ROOT="$sdir"` removed from the `reads.mjs` line of `ci/tier3/mcp-reads.test.sh` -> `readme-blocks.test.mjs` red (`the tier 3 script hands the stack's own folder ...`); reverted.
- mutation: AC2, `OCD_ROOT` dropped from the variables the README shell does not inherit -> `readme-blocks.test.mjs` red (`the shell does not inherit the three variables, OCD_ROOT or OCD_README_ROOT ...`); reverted.

**Code review 1 mutations (reviewer; each reverted, checksums identical):**
- mutation: AC2, `OCUDOCKET_MCP_URL`, `_USER`, `_PASSWORD` dropped from `NOT_INHERITED` -> `readme-blocks.test.mjs` red (`the shell does not inherit the three variables, ...`); reverted.
- mutation: AC2, `readmeBlock` accepts any fence language after the marker (`startsWith` a fence) -> `readme-blocks.test.mjs` red (`the port prints what lib.sh block() prints, ...`); reverted.
- mutation: AC2, the end-of-part check (`state === 1`) removed -> `readme-blocks.test.mjs` red (`the port prints what lib.sh block() prints, ...`: wrong reason); reverted.
- mutation: AC4, `runCommand` rejects with Node's own spawn error (which carries the script) -> `readme-blocks.test.mjs` red (`a shell that cannot be started is a rejection with the message only ...`); reverted.
- mutation: AC1, the README check passes `steady: true` to `assertPrinted` -> `reads-script.test.mjs` red (`a state version that moves on every read fails the comparison ...`); reverted.
- mutation: AC2, stderr's last line dropped from the README FAIL message -> `reads-script.test.mjs` red (`a packages block that exits 1: ... stderr's last line ...`); reverted.
- mutation: AC4, the leak check on the raw output (folder path left in) -> `reads-script.test.mjs` red (`a folder whose name holds the password is not a leak ...`); reverted.
- mutation: AC4, the parser's own error back in `assertPrinted` -> `reads-script.test.mjs` red (`an answer line that is not JSON and is the password ...`); reverted.

**Run results:** `bash ci/mcp-tests.sh` PASS mcp: 152 tests after the review patches (132 before); `ci/static-checks.sh`, `ci/tests/python-unit.test.sh`, `ci/tests/readme.test.sh`, `ci/tests/mcp-package.test.sh`, `ci/tests/mcp-tests.test.sh` exit 0; `ci/tier.sh 3 --list` the same list (no tier 3 class or script added or removed); `ci/tier3/mcp-reads.test.sh` rc=0 with `PASS README blocks: ...`, `PASS canned request: ...`, `mcp_reads_fails=0`, 125 s; `docker compose ls -a | grep ocd-epic-29` empty before and after. Both README blocks ran as written against the stack (no evidence for DW-577).

**Manual checks:** `git diff --name-only` holds no held file (`ci/install-tier/lib.sh`, `ci/static-checks.sh`, `ci/tier.sh`, `.github/**`, `contract/**`, `docs/readme/45-mcp.md`); the `mcp-reads.test.sh` header names the canned request and the README blocks.

**Shared surfaces:** `ci/mcp-tests.sh`'s count (one new file); `reads-script.test.mjs` PASS count (+1) and names; `reads.mjs`'s required environment (`OCD_README_ROOT`, set by `mcp-reads.test.sh` and `reads-script.test.mjs`, its only callers); `readme-part.test.mjs` (same assertions); `source-rules.test.mjs` (`src/` six files, ASCII); `ci/tests/mcp-package.test.sh`; `ci/static-checks.sh`; `ci/tests/readme.test.sh`; `ci/tier.sh 3 --list` (unchanged). Every test added or changed passes on a fresh environment, in either order: the stub tests make their own stubs, fixtures and copies under `TMPDIR`; the stack run uses the stack its script installs and takes down.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** the README's `mcp-packages` and `mcp-canned` blocks are now run by `ci/tier3/mcp-reads.test.sh` (through `mcp/test/stack/reads.mjs`) in one `bash -e -c` shell from the stack's own folder, with the stack's address and account, and what they print is compared with GET `/v1/decisions` (DW-579). The retrospective's fixes ride along: the missing-client line on `node src/server.ts`, one shared password check, the `package.json` description, the tier 3 header.

**Files changed:** `mcp/test/stack/readme-blocks.mjs` (new: extraction ported from `block()`, substitution, runner); `mcp/test/readme-blocks.test.mjs` (new: static pins and the parity test with `lib.sh`); `mcp/test/stack/reads.mjs` (README check, shared assertions, required `OCD_README_ROOT`); `mcp/test/reads-script.test.mjs` (fixture root, README departures); `mcp/test/readme-part.test.mjs` (uses `readmeBlock`); `mcp/src/lines.ts`, `mcp/src/server.ts`, `mcp/test/canned-request.test.mjs` (line C and its tests); `mcp/package.json`, `mcp/test/source-rules.test.mjs` (description); `ci/tier3/mcp-reads.test.sh` (`OCD_README_ROOT`, header).

**Review:** 20 findings from four layers: 5 patched rows (README answer-order test, stderr password test, client-check order test, and the `assertNoLeak` marker edge, which two layers filed), 0 deferred, the rest rejected with reasons in the triage log. Patched by verdict: medium 2, low 3. Follow-up review recommended: false.

**Verification:** `ci/mcp-tests.sh` PASS mcp: 152 tests; `ci/static-checks.sh`, `python-unit`, `readme`, `mcp-package`, `mcp-tests` exit 0; `ci/tier.sh 3 --list` unchanged (10 scripts); `ci/tier3/mcp-reads.test.sh` after the patches rc=0, 130 s total (install 120 s), `PASS README blocks`, `PASS canned request`, `mcp_reads_fails=0`; no `ocd-epic-29` stack before or after. Seconds the README run adds: about 7 to 17 s over the 113-118 s before (125 s and 130 s measured).

**Residual risks:** no timeout on the README shell (a stalled `npm ci` would hold the tier 3 script); the fresh-folder property rests on the stack's tree, not on an assertion; no footprint extension.
