---
title: 'Story 29.2: Approve a decision through MCP, naming the option and its amount'
type: 'feature'
created: '2026-12-10'
status: 'done'
baseline_revision: '9efa3da45b7ccc1696107e1024e357d04661da08'
baseline_commit: '9efa3da45b7ccc1696107e1024e357d04661da08'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Story 29.1's MCP server only reads. A developer's assistant cannot approve a decision, and nothing stops a careless request from approving the wrong option or an amount the person never saw (FR-43).

**Approach:** Add a sixth tool, `approve_decision`, beside the five read tools. It refuses, before any call, a request that lacks the option or the amount; it reads the decision with the contract's `getDecision` to check the named option and the repeated amount against what the API serves; then it sends the contract's `approveDecision` (the screen's call, same body) and returns the API's answer unchanged. A refusal by the API comes back with the current decision list.

## Boundaries & Constraints

**Always:**
- Input schema (zod): `uid` string (required), `optionId` string (optional), `amountShown` string or null (optional). The names and the descriptions are the contract's: the tool description is `approveDecision`'s summary word for word, `uid` has `approveDecision`'s path parameter description, `amountShown` has `ApproveRequest.amountShown`'s description; `optionId` has none (the contract gives none). "States it has none" is `amountShown: null`, the contract's own meaning.
- Checks, in this order, each failure an MCP tool error (`isError: true`) with one text block holding the line of the Matrix and nothing applied: (1) `uid` is `''`, `.` or `..` -> no request at all; (2) `optionId` absent or `''`, and/or `amountShown` absent (undefined) -> no request at all, the text names every missing part; (3) one `getDecision(uid)`: an API error is returned as the read tools return it (the API's body), no POST; (4) no served option has `id === optionId`; (5) the amount does not equal the option's served amount, which is `option.amount?.value ?? null` (exactly what the screen sends, `approve-press.ts:113`), compared as strings, null equal only to null.
- A request that passes: ONE `approveDecision(uid, { optionId, amountShown })`, the body exactly the screen's, through the generated client (Bearer token, `X-OcuDocket-Channel: mcp`, the 29.1 transport). Its 200 answer (`outcome` applied or failed) is returned as one text block, `JSON.stringify(answer)`, not an error.
- A POST answered with code `not-open` (the API's refusal: approved elsewhere, amount no longer holds, press in flight): one `listDecisions()` more; the tool error holds two text blocks: the API's error body as served, then `JSON.stringify` of the list answer (or, when the list call fails, that failure's text as the read tools give it). Any other API error from the POST (`changes-stopped`, `not-found`, `invalid-request`, `no-outcome`, `internal`) is returned as the read tools return errors, with no list.
- The tool's own lines live in `mcp/src/lines.ts` with the server's other lines. Source ASCII (Rule 14).

**Never:**
- No edit to `contract/**`, any ObjectScript class, any existing file under `web/browser`, `web/components` or `web/src`, `ci/tier.sh`, `ci/install-tier.sh`, `ci/install-tier/*`, `.github/**`, root `.gitignore`, `module.xml`, `Dockerfile`, compose files, `install.sh`; no new npm package in `mcp/` or `web/`.
- No retry of a POST except the transport's one repeat after a 401 (a 401 means the press was not taken). No second POST, no read after a success.
- The guard lines never state the option's served amount or list the options (the person must repeat what they were shown). No rule, sentence or figure of the server's own in an answer; the read tools are unchanged.
- No stack test on a dev slot or port 52773; at most one stack of this worktree at a time.

## I/O & Edge-Case Matrix

The tool's lines (new public text): U = `The uid of the decision is missing or is not a uid.`; O = `The option is missing.`; A = `The amount is missing: repeat the option's amount, or send null for an option that has none.`; every guard text ends with ` Nothing was approved.`

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Bad uid | uid `''`, `.` or `..` | error `U Nothing was approved.`; zero requests | |
| Missing parts | no `optionId`; no `amountShown`; both | `O ...`; `A ...`; `O A Nothing was approved.`; zero requests | `amountShown: null` is NOT missing |
| Unknown option | `optionId` not served | one GET; `The option <id> is not an option of this decision. Nothing was approved.`; no POST | |
| Wrong amount | option has amount, `amountShown` another string | one GET; `The amount is not the amount of the option <id>. Nothing was approved.`; no POST | |
| None for an amount | option has amount, `amountShown: null` | one GET; `The option <id> has an amount: repeat it. Nothing was approved.`; no POST | |
| Amount for none | option's amount null (leave-as-is or other), `amountShown` a string | one GET; `The option <id> has no amount: send null to state that it has none. Nothing was approved.`; no POST | the API would accept it for leave-as-is; the tool must not |
| Valid, amount | `cancel`, `"343457.50"` = served value | GET then POST body `{"optionId":"cancel","amountShown":"343457.50"}`; text = the API's answer unchanged | |
| Valid, none | option amount null, `amountShown: null` | POST body `{"optionId":"keep","amountShown":null}`; answer unchanged | |
| Failed outcome | POST 200, `outcome: failed` | answer unchanged, not an error | |
| Approved elsewhere | POST 409 `not-open` | error, two blocks: the API's body, the list answer; requests GET, POST, GET list | list fails: second block is its error text |
| Other POST error | 409 `changes-stopped`, 503 `no-outcome`, 400 `invalid-request` | error, one block: the API's body; no list | |
| GET error | unknown uid -> 404 `not-found` | error, the API's body; no POST | |
| Integration (Rule 1) | fresh stack, steps 1 and 2a, Sam's screen open in Chromium | consumer Sam's screen (`web/browser/mcp-approve.spec.ts`): row gone, count one lower, no message, no "Changed"; an open decision read-only at the next check; a press before that check refused with the one refusal message | |

</intent-contract>

## Code Map

- `contract/decisions.json` -- READ ONLY. `approveDecision` POST `/v1/decisions/{uid}/approve` (summary "Approve an option of an open decision, resting on the option and the amount shown."; path param `uid` "The uid of the decision."; body `ApproveRequest` `{optionId, amountShown}`, both required, no extra keys; `amountShown` "The amount the reader was shown, as a decimal string with two places; null states that the option has none."); answer `PressAnswer` (`outcome` applied|failed, `sentence`, `effect`, `moved`, `remaining`, `logEntry`, `stateVersion`). `Option.amount` is a Figure `{text, value}` or null. Contract examples: `cancel`/`defer` 343457.50, `keep` (leave-as-is) null, `keep-21` (recommended, leave-as-is) null, `relax-*` with amounts.
- `contract/codes.json` -- `not-open` 409 covers "not open", "amount shown no longer holds", "changed elsewhere first"; `invalid-request` 400 covers a bad body AND an unknown option: the API cannot tell the parts apart, which is why the tool checks them.
- `src/OcuDocket/Api/Decisions.cls` (held, read only) -- `Approve`/`ReadPress`/`Pressed`: order changes-stopped, body, not-found, unknown option (invalid-request), not open, amount (not-open; a leave-as-is option checks NO amount), lock `^OcuDocket.Press("approve", uid)`.
- `src/OcuDocket/Api/Log.cls` + `src/OcuDocket/Text/Log.cls` (held, read only) -- `byLine` = `log.by.mcp` "By {who}. Channel: MCP server." when the press helper stored channel `mcp`. No server change is needed.
- `src/OcuDocket/Ops/Installer.cls:366` -- the account a local install creates has full name "Sam"; `OcuDocket.Core.Config.FullName(name)` returns the recorded full name (read it on the stack, never hard-code).
- `web/src/app/decisions/approve-press.ts:113` (held, read only) -- the screen's body `{ optionId: option.id, amountShown: option.amount?.value ?? null }`; refusal = `not-open` or `not-found` -> home view with the notice `common.error.not-open`.
- `mcp/src/tools.ts` -- `registerTools(server, client)`, `answerWith`, `text`. EXTEND with `approve_decision` (Rule 2: same error mapping via `ApiError.text`).
- `mcp/src/lines.ts` -- the server's own lines; ADD the guard lines here.
- `mcp/src/transport.ts`, `session.ts` -- reuse unchanged (one 401 re-sign-in, channel header). `mcp/generated/api.ts` -- `getDecision(uid)`, `approveDecision(uid, body)`, `listDecisions()`, uid encoded with `encodeURIComponent` (does not encode `.`; `''`/`.`/`..` fold the path).
- `mcp/test/support.mjs` -- `startStub`, `tokenPair`, `serverEnv`, `startServer` (stdio client), `textOf` (one block only; the refusal has two). `mcp/test/tools.test.mjs:44` pins "exactly the five tools"; `mcp/test/stack/reads.mjs:83` check "tools: the five tools are listed" and `mcp/test/reads-script.test.mjs:73` pins that PASS line.
- `ci/tier3/mcp-reads.test.sh` -- PATTERN for the new tier 3 script (own stack `--env 'OCUDOCKET_STEPS=1 2a'`, tier-tree copy under `OCD_TIER_STACK`, `attempt=1`, account from `.env`, `npm ci` + generate in `mcp/`, trap `down`). `ci/stack.sh restore --name N` runs the stack's `./reset.sh` (11 to 17 s; every decision open and listed again); `ci/stack.sh session --name N SC` runs ObjectScript lines. `ci/tier3/stop-buying.test.sh:87` `validate()` -> `python3 -I ci/contract.py validate contract/<file> <operationId> 200 <answer file> <root>`.
- Supplied dataset, steps 1 and 2a: exactly two decision kinds exist (`python/ocudocket/kinds/stop_buying.py`, `shipping_rule.py`), so a fresh install lists two decisions: `stop-buying__all` (cancel, defer with amounts; keep leave-as-is, null) and the shipping rule's (keep-<default> recommended + leave-as-is, null; relax-* with amounts). Each is raised once between resets.
- `web/playwright.config.ts` -- testDir `browser`, Chromium, one worker; no server started. Convention: each stack spec skips unless its own variable is set; `ci/install-tier/default.sh:146` runs EVERY spec in `web/browser` (only gated ones skip), other modes run one file by path. `web/browser/stack.ts` (held, importable) -- `signIn(page)`, `root`; `web/browser/watch.ts` -- `watchProblems`; `web/browser/task-steps.ts` -- strings via `runCi(root, 'catalogs.py', ['dump', root])`.
- Screen DOM (from `decision-list.spec.ts`, the decisions templates): rows `ocu-decision-row button`; count `ocu-decision-count h1`; "Changed" `ocu-decision-count ocu-status-pill` (`kpis.tile.changed`); notice `ocu-approve-notice ocu-result-notice` (refusal: tone warning, text `common.error.not-open`); detail `ocu-decision-detail`; per option `ocu-option-block` with `input.radio` (absent when read-only), `.name`, Approve `ocu-button-primary button`, chosen pill text `decision-detail.option.chosen`; settled `.approved-line`; large-amount step `ocu-large-amount-step dialog`, agree `ocu-button-primary button`. The frame reads the status at least every 5 s; a moved state version refetches the open view in place.
- `.github/workflows/ci.yml` (held) -- the `tier3` job runs `npm ci` in `web/` (so `web/node_modules/.bin/playwright` exists) but installs NO browser; `ci/tier.sh 3` runs every `ci/tier3/*.test.sh` with `OCD_TIER_ROOT` = the checkout.

## Tasks & Acceptance

**Execution:**
- `mcp/src/lines.ts` -- add the guard lines of the Matrix (constants and small functions taking the option id) -- one home for the server's own words.
- `mcp/src/tools.ts` -- register `approve_decision` per Boundaries (checks 1-5, one POST, refusal + list); update the header (five read tools and one Approve) -- AD-25, FR-43.
- `mcp/test/approve.test.mjs` -- NEW, stub-backed: every Matrix row but Integration, asserting the exact text, `isError`, the block count, and the recorded requests (count, method, path, JSON body deep-equal to the screen's shape, Bearer, channel `mcp`); a 401 on the POST signs in once and repeats the POST once; the tool's description and input schema equal the contract's (summary, `uid` description, `amountShown` description, `required` = `['uid']`).
- `mcp/test/tools.test.mjs` -- the list test asserts exactly the six names (shared surface).
- `mcp/test/stack/reads.mjs` + `mcp/test/reads-script.test.mjs` -- the tool-list check becomes "tools: the six tools are listed" with the six names (shared surface).
- `mcp/test/stack/approve.mjs` -- NEW, not a `*.test.mjs`, the shape of `reads.mjs` (env `OCUDOCKET_MCP_URL`/`_USER`/`_PASSWORD`, `OCD_MCP_FULL_NAME`, `OCD_MCP_ANSWER_FILE`; PASS/FAIL lines; `mcp_approve_fails=<n>`; exit 1 when n > 0; direct reads with plain `fetch` + HTTP Basic, 120 s limit). On a fresh install, needing two listed decisions D1, D2, each with an option with an amount and one with none (else FAIL, non-vacuous): (a) on D1 the six guard rows (missing option, missing amount, unknown option, wrong amount, null for an amount, an amount for a none option) each give the Matrix text, and afterwards D1 is still open in GET `/v1/decisions` and GET `/v1/log` has as many entries as before; (b) D2 approved directly (POST with HTTP Basic, header `X-OcuDocket-Channel: screen`, its none option, null) answers applied; then the tool on D2 with the same option and null gives an error whose first block equals the body of a direct repeat POST (`not-open`) and whose second block's `data` deep-equals GET `/v1/decisions` `data` (retry once when the state versions differ, as `reads.mjs` does); (c) the tool on D1 with an amount option and its served value answers not-error, `outcome` applied, writes the answer to `OCD_MCP_ANSWER_FILE`; GET `/v1/log` holds the entry `logEntry` with `byLine` = the catalog's `log.by.mcp` with `{who}` = `OCD_MCP_FULL_NAME` (catalog via `ci/catalogs.py dump`, never a literal), and GET `/v1/decisions/{D1}` reads `settled`.
- `mcp/test/approve-script.test.mjs` -- NEW: runs `stack/approve.mjs` against a stub API (as `reads-script.test.mjs` does, with `TMPDIR`): passes on a consistent stub; fails by name and exits 1 when the log's byLine says "Channel: API.", when the refusal comes without the list, and when a guard case reaches the POST.
- `web/browser/mcp-approve.spec.ts` -- NEW, skipped unless `OCD_MCP_STACK` is set (with `OCD_MCP_SCREEN_URL` = the screen's address with trailing slash, `OCD_SCREEN_USER`/`OCD_SCREEN_PASSWORD` for `signIn`). `mcp/test/support.mjs` and the catalog are loaded with dynamic `import()` inside the gated tests, so collection in `default.sh`'s run loads nothing of `mcp/`. Serial, 1024 by 768. `beforeEach`: `bash ci/stack.sh restore --name $OCD_MCP_STACK`, then wait (at most 300 s) until GET `/v1/decisions` (HTTP Basic) answers 200 with at least one open decision that has a none option; each test starts the server over stdio (`startServer(serverEnv(origin, user, password))`) and closes it. The tool approves the decision's none option with `amountShown: null`. Tests: (1) home view shown, a window marker set; the tool approves the first listed decision; within 15 s the row with its title is gone, `ocu-decision-count h1` equals the API's new `count.text`, the API's `count.value` is one lower than before, no `ocu-approve-notice ocu-result-notice`, no "Changed" pill, the marker is still set (no reload); (2) the decision opened on the screen; the tool approves it; within 15 s the opened view shows `.approved-line`, the chosen pill on that option, no `input.radio` and no Approve button, the marker still set; (3) the decision opened; every GET `/v1/status` is held with `page.route` from then on; the tool approves it (answer applied); the screen selects the same option and presses Approve (agreeing if the large-amount step opens); the home view shows exactly one `ocu-approve-notice ocu-result-notice` with the text `common.error.not-open`; then the held routes continue. No page error or console error in any test (`watchProblems`, minus Chromium's line for the 409).
- `ci/tier3/mcp-approve.test.sh` -- NEW, tier 3 by convention, from `ci/tier3/mcp-reads.test.sh`: own stack `mcpapprove<pid>` (`--env 'OCUDOCKET_STEPS=1 2a'`, tier-tree copy under `OCD_TIER_STACK`, `attempt=1`), trap `down`; account from the stack `.env` or `sam`/`ocudocket`; full name via `ci/stack.sh session` `OcuDocket.Core.Config.FullName(<user>)`, FAIL when empty; `npm ci` + generate in `$root/mcp`; `npm ci --ignore-scripts` in `$root/web` only when `web/node_modules/.bin/playwright` is missing; `web/node_modules/.bin/playwright install chromium` (with `--with-deps` only when `GITHUB_ACTIONS=true` on Linux); phase A `node test/stack/approve.mjs`, then `validate decisions.json approveDecision` on the answer file; phase B `playwright test browser/mcp-approve.spec.ts` with the gate variables, passing only when exit 0, the file named, 3 passed and nothing skipped. The password is masked in every printed line. Prints `mcp_approve_install_seconds=`, `mcp_approve_seconds=` (the whole run) and `mcp_approve_fails=<n>`; exit non-zero when n > 0.

**Acceptance Criteria:**
- Given Story 29.1's server, when `approve_decision` is called without an option, without the amount, or with an amount that differs from the option's (an amount for an option that has none included), then it applies nothing and its text says which part is missing or wrong (`approve.test.mjs`; on the stack, `approve.mjs` (a)).
- Given a request that names the option and repeats its amount (`null` for an option with none), when the tool is called, then it sends the screen's `approveDecision` with the same body and returns the API's answer unchanged (`approve.test.mjs`), and on a stack the answer validates against `approveDecision` and the log entry's `byLine` reads "By <the account's full name>. Channel: MCP server." (`approve.mjs` (c)).
- Given a decision already approved elsewhere, when the tool tries to approve it, then the API's refusal body is returned with the current decision list (`approve.test.mjs`; `approve.mjs` (b)).
- Given `ci/tier3/mcp-approve.test.sh` with Sam's screen open in Chromium, when a decision is approved through the tool, then with no reload the row is gone and the count one lower with no message and no "Changed" mark; an opened decision turns read-only at the next check; an Approve pressed before that check is refused with the one refusal message (`mcp-approve.spec.ts` tests 1-3).

### Review Findings

Code review 1 (2026-12-10, full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's Rule 2 check). 32 rows, 10 entries kept (high 0, med 1, low 9), 18 rows rejected. Each entry: severity / fix-risk / footprint / spec-status.

- [x] [Review][Patch] (low / low / in-story / clear) `approve.mjs` (a) checked "still open" as "still listed"; a listed row may be `failed` (contract `DecisionRow.state` enum) [mcp/test/stack/approve.mjs:126] (acceptance-auditor) -- applied: the row's `state` must read `open` (`listedRows()`); new departure "the decision is listed as failed after the guard cases".
- [x] [Review][Patch] (low / low / in-story / clear) Comments contradict the code: the `lines.ts` header says every other line is the API's, the `tools.ts` header says the server holds no sentence of its own, and the `reads.mjs` header says "the five tools" [mcp/src/lines.ts:1, mcp/src/tools.ts:6, mcp/test/stack/reads.mjs:1] (blind-hunter+acceptance-auditor) -- applied: the three headers say what the files hold.
- [x] [Review][Patch] (low / low / in-story / clear) No test pins a press whose connection drops: one press, the no-answer line, no list (the spec's "no retry of a POST but the 401 one") [mcp/test/approve.test.mjs, mcp/test/support.mjs:27] (blind-hunter) -- applied: `startStub(...).drop()` and the test "a press whose connection drops".
- [x] [Review][Patch] (low / low / in-story / clear) The browser spec passed over Chromium's 401 and 409 lines in all three tests; the spec allows only the 409 line, in the refusal test [web/browser/mcp-approve.spec.ts:95] (acceptance-auditor+blind-hunter+edge-case-hunter) -- applied: tests 1 and 2 expect no console problem at all; test 3 passes over the 409 line only.
- [x] [Review][Patch] (low / low / in-story / clear) Browser test 2's title and the file header claim "who approved it", but the test checks that the approved line shows [web/browser/mcp-approve.spec.ts:16,178] (blind-hunter+edge-case-hunter) -- applied: the title and the header name the approved line (who decided is pinned by `approve.mjs` (c)).
- [x] [Review][Patch] (low / low / in-story / clear) `String.replace` with the full name expands `$&`, `$'` and `$$`, so check (c) builds a wrong expected by-line for such a name [mcp/test/stack/approve.mjs:165] (edge-case-hunter) -- applied: `replace('{who}', () => fullName)`; the stub run's full name is `Stub $& Sam`.
- [x] [Review][Patch] (low / low / in-story / clear) Rule 19: AC4's recorded mutation went red inside `approve()` (`outcome` undefined) before any screen assertion ran; a mutation whose press still answers applied must turn the screen assertions red [web/browser/mcp-approve.spec.ts] (verification-gap) -- closed in this pass: the AC4 `mutation:` line below (one stack run).
- [x] [Review][Defer] (med / low / out-of-footprint / clear) The spine's AD-25 does not record the reading taken with the owner (one read before the press, a list after not-open, the guard lines); later reviews read the tool as an AD-25 violation (this review's acceptance layer did) [ARCHITECTURE-SPINE.md:474] — deferred: DW-566 `escalated owner=burndown`; the lead writes the reading into the spine (Rule 20)
- [x] [Review][Defer] (low / med / in-story / spec-bound) A transport failure on the press returns only "OcuDocket did not answer at <origin>." with no hint that the press may have applied (the implement stage's rejected finding, judged here) [mcp/src/tools.ts:70-72] — deferred: DW-567 `wontfix-accepted`. Judged against AD-9/AD-10 and the screen: the API's press record decides, and a repeat press is refused `not-open` with the list, so nothing applies twice and the next call shows the state; the realistic slow press ends at the API's 45 s deadline with `no-outcome`, whose body already carries the screen's sentence ("The decision log shows whether your action was applied."); only a dropped connection lacks it, and the line claims nothing about the outcome (only guard lines say "Nothing was approved."). A hint would be new public text of the server's own (AD-25, veto window). The new drop test pins the current behavior.
- [x] [Review][Defer] (low / med / out-of-footprint / clear) Rule 2: `ci/tier3/mcp-approve.test.sh` repeats the own-stack setup of `ci/tier3/mcp-reads.test.sh` (about 70 lines), a setup that recurs in eight tier 3 scripts, most held by Epic 17; weak reason (the folder's convention) [ci/tier3/mcp-approve.test.sh:20-137] — deferred: DW-568 `wontfix-accepted`

**Rejected:**
- acceptance-auditor, the tool departs from AD-25/AD-15: `false`. The AD-25 reading, the seven lines, `null` for none and the uid refusal were recorded with the owner in the veto window; refusing an amount for a none option is AC1 ("state that it has none"). The header wording is the comments patch above.
- acceptance-auditor, unmasked log tails in the tier 3 script: `false`. `up.log`, the npm and browser logs and the generator line never receive the password; `ci/stack.sh` prints none.
- acceptance-auditor, "the refusal comes without the list" tests a failing list: `false`. Check (b) asserts two blocks, and QA's mutation (`return refusal(own)`) turned `approve-script.test.mjs` red.
- acceptance-auditor, the browser spec calls `call.mjs` and approves the first decision with a none option: `false`. Recorded in Design Notes, intent kept; the fix would edit this spec.
- blind-hunter, a `not-found` press gets no list although the screen counts it a refusal: `low`, spec-bound (Boundaries list `not-found` without a list; the AC names a decision approved elsewhere).
- blind-hunter, the amount schema lacks the contract's pattern: `low`, spec-bound (Matrix "another string" gives the wrong-amount line; the tool never sends a string the API did not serve).
- blind-hunter, `mode: 'serial'` skips later tests after a failure: `low`, spec-bound ("Serial").
- blind-hunter + edge-case-hunter, the hook budget (240 s + 300 s) can pass the 480 s test timeout: `low`. The test still fails, as a timeout; restore measured 11-17 s; raising the timeout lengthens a hung tier 3 job (DW-562).
- edge-case-hunter, a settled or failed decision with a wrong option or amount gets the guard line, not the refusal: `low`, spec-bound (the checks precede the press; the API alone decides openness, AD-25).
- edge-case-hunter, a 200 read with no `options` gives a TypeError text: `false`. `options` is required in `OpenDecision`, `SettledDecision` and `FailedDecision`.
- edge-case-hunter, `approve-script.test.mjs` fails opaquely without python3: `false`. The suite's generator needs python3 too, and the failure is loud.
- edge-case-hunter, `call.mjs` prints a stack for an unparseable URL: `false`. Its one caller passes `new URL(...).origin`.
- edge-case-hunter, `process.exit` may cut a result over the pipe buffer: `low`. The answers are under 64 KiB; letting the loop drain risks a hang.
- edge-case-hunter, the default password `ocudocket` masks `/ocudocket/` in printed paths and breaks parsing: `false` for parsing (`mcp_approve_fails=`, the file name and `3 passed` hold no `ocudocket`); the cosmetic part is `low`, and its fix adds branches.
- edge-case-hunter, `hasText` substring locators may hit several rows or blocks: `false` on the supplied dataset. The strict `check()` and `click()` passed on the stack run.
- verification-gap, `approve.mjs` needs a fresh install: `false`. The unit is `mcp-approve.test.sh`, which installs that stack and takes it down; elsewhere it fails closed at setup.
- verification-gap, the browser spec needs `mcp/node_modules`: `false`. Its only runner (the one that sets `OCD_MCP_STACK`) installs it; everywhere else it skips.
- verification-gap, QA's test files are uncommitted: `false`. The lead commits them with the review patches.

## Spec Change Log

## Review Triage Log

### 2026-12-10 — Review pass
- verdicts: 19 findings — high 0, medium 1, low 13, false 4, maybe-false 1
- findings:
  - `[low]` `reject` Blind: the tier 3 script leaves its scratch folder in TMPDIR — same as the sibling `mcp-reads.test.sh`, under the harness-cleaned TMPDIR; a recursive removal in a script adds a path to police for no user harm.
  - `[low]` `reject` Blind: `optionId` has no description — the contract gives none and the spec fixes the descriptions as the contract's (`by-design`).
  - `[low]` `reject` Blind: no test for a 401 on the read before the press — the re-sign-in is the shared 29.1 transport, pinned by `sign-in.test.mjs` and by the 401-on-press test here; the read tool path is the same code.
  - `[low]` `reject` Blind and Edge: a transport failure on the press says only the failure text — a new public line outside the Matrix (veto-window text); a repeat press returns `not-open` with the list, so nothing is applied twice.
  - `[low]` `patch` Blind: `tools.test.mjs` header comment did not mention the six-tool list — comment reworded.
  - `[low]` `reject` Blind: unchecked `spawnSync` and unused `fromTool` parameters in `approve-script.test.mjs` — the file would fail loudly at import; no user harm.
  - `[low]` `reject` Blind: the browser spec needs `mcp/node_modules` and the generated client — only the tier 3 script runs it, and it prepares both; a missing one fails with the call's message.
  - `[false]` `reject` Blind: the spec's "Mutations, to record" heading is stale — the fix is to edit this build's spec; the measured lines follow it.
  - `[false]` `reject` Blind: the mutations on `transport.ts` leave no record — each was restored with `cp` and compared byte-identical; the test names and counts are recorded.
  - `[false]` `reject` Blind: `tools.test.mjs` comment muddled — duplicate of the patched row above.
  - `[medium]` `patch` Verification-gap: the number-for-the-amount test caught a throw and set `isError` itself, so its assertion could not fail — measured the server's answer (an `isError` result with the SDK's validation text) and the test now asserts that text with no catch.
  - `[low]` `reject` Verification-gap: mutation lines cover one mutation for AC1 and AC3 — Rule 19 asks one demonstrated mutation per AC; the other branches have exact-text and request-count assertions.
  - `[maybe-false]` `reject` Verification-gap: browser test 3 never asserts that a status read was held — the screen may not have asked yet, which still is the premise; if the screen turned read-only first, the following `input.radio` check fails the test. A held-count assertion would fail on a valid run.
  - `[low]` `patch` Edge: `JSON.parse` inside the `execFile` callback throws outside the promise — now rejected with a line.
  - `[low]` `patch` Edge: `?? error.message` never falls back on an empty stderr line — now `||`.
  - `[low]` `reject` Edge: `process.exit` after `console.log` on a pipe may cut output — the output is one short line; every run so far was whole (maybe-false, low).
  - `[low]` `reject` Edge: the scratch folder is not removed — duplicate of the first row.
  - `[low]` `reject` Edge: the Tasks text names a dynamic `import()` while the spec calls `call.mjs` — the Design Notes record the change; editing the spec is not a fix.
  - `[false]` `reject` Intent alignment (descriptive, no defect): the audit found the diff implements the tool plus the end-to-end proof; the browser tests approve none options by the spec's design; no divergence from the intent.

## Design Notes

**ADs:** AD-25 (the server; one contract call per tool, read below), AD-9 (the API's checks come first; the tool adds a pre-check and relays), AD-10 (every Approve carries the amount, on every channel; one refusal message on the screen), AD-14 (generated client only), AD-15 (sentences are the API's; the guard lines are the tool's, below), AD-16 (tokens, channel `mcp`, who decided), AD-22 (tier 1 `mcp/**/*.test.mjs`; the stack and Chromium check as tier 3). No AC contradicts an AD under the reading below.

**AD-25 reading (veto window: it reads an AD; HALT not taken).** "Each tool wraps one call of the contract": `approve_decision` wraps ONE action, `approveDecision`. It also reads `getDecision` first because the contract offers no other way to know the option's amount: `ApproveRequest` has no check-only mode, the API answers a wrong amount with `not-open` (the same code as "already approved") and an unknown option with `invalid-request` (the same code as a bad body), and it checks no amount for a leave-as-is option, so the API alone can neither say which part is wrong nor refuse an amount on an option that has none, as FR-43 requires. After a `not-open` it reads `listDecisions`, which the AC itself requires. The tool compares the request with values the API served and holds no product rule (AD-25's "Prevents: a second copy of a rule"); the API still decides. Alternative (rejected): POST first and read on refusal only; it cannot refuse an amount for a leave-as-is option.

**Decided in-stage (veto-window items flagged):**
- (veto: public text) The tool's lines in the Matrix; they never state the served amount, so a person must repeat what they saw.
- "States it has none" = `amountShown: null`, the contract's own field and meaning; absent = missing. Simplest option, no new vocabulary.
- Input names `optionId`, `amountShown` and their descriptions are the contract's; tool name `approve_decision`; the description is the contract summary word for word (as 29.1).
- A wrong JSON type (e.g. a number amount) gets the SDK's own validation text, as in 29.1.
- The refusal is the API's body as served (it holds the plain `message`), as every 29.1 error; the list is a second text block. The list rides only with `not-open`, the API's refusal code.
- `''`, `.`, `..` uids are refused before any call (a folded path would post elsewhere); the read tools stay as 29.1 closed them.
- Browser AC placement: a NEW spec gated by its own variable `OCD_MCP_STACK` (no existing runner sets it; `default.sh`'s run-all sees it skipped) and a NEW tier 3 script that ensures Chromium itself, because the `tier3` CI job installs none. No held file is edited. Optional for the lead (held `ci.yml`, not required): a step `npx playwright install --with-deps chromium` in `web/` of the `tier3` job would make the script's install a no-op.
- The browser spec calls the tool through `mcp/test/stack/call.mjs` (new, in the footprint: starts the server over stdio with `startServer`, one tool call, prints the result as one JSON line), not through a dynamic `import()` of `mcp/test/support.mjs`: Playwright's loader, which has already loaded `web/tools/common.mjs`, fails on the generator's import of that file ("does not provide an export named GENERATED_HEADER", measured). The server is started for each call; the tests make one call each.
- Each browser test restores the stack first (only two decisions exist and each is raised once between resets), so the three tests pass in either order; `approve.mjs` runs first on the fresh install.
- The browser tests approve none options (leave-as-is), which move no figure, so "one lower" is exact.

**Integration ACs (Rule 1):** the Matrix's Integration row. **Consumed-by:** Story 29.3 (the canned request lists the tools: six). **Consumes:** `approveDecision`, `getDecision`, `listDecisions`, `listLogEntries` (contract), 29.1's session, transport, generated client and `mcp/test/support.mjs`, `ci/stack.sh` (up, info, session, restore, down), `web/browser/stack.ts`, `watch.ts`, `ci/catalogs.py dump`, `ci/contract.py validate`.

**Rule 2:** the tool extends `tools.ts`/`lines.ts`; `approve.mjs` and `approve-script.test.mjs` follow `reads.mjs`/`reads-script.test.mjs`; the tier 3 script follows `mcp-reads.test.sh`; the spec reuses `stack.ts`, `watch.ts` and the stdio client.

**Dependencies:** none added (the 29.1 lockfile and web's Playwright).

**Footprint extensions (report):** `ci/tier3/mcp-approve.test.sh` (new), `web/browser/mcp-approve.spec.ts` (new).

**Tier 3 time (DW-562):** measured `mcp_approve_seconds=183` on one local run (install 104 s of it), then 184 s (install 105 s) and 238 s (install 136 s, other epics' stacks running beside it). The estimate of about 6 min was too high. A run while four `ocd-*` stacks existed refused at the stack cap and waited the 300 s install limit; the passing rerun used `OCD_STACK_CAP=8`.

**Split, if needed (F-13):** 29.2a (tool, tier 1 tests, `approve.mjs`, script phase A) and 29.2b (the spec and script phase B), no AC dropped.

**Ledger inbox:** none.

## Verification

**Commands:** (`TMPDIR=<tmp>/claude-501/s/423686950931/scratchpad` exported; `timeout: 600000` each; one stack at a time)
- `bash ci/mcp-tests.sh` (loop) -- expected: `PASS mcp: <n> tests`.
- `(cd web && node_modules/.bin/playwright test browser/mcp-approve.spec.ts)` (loop; `npm ci --ignore-scripts` in `web/` first if missing) -- expected: 3 skipped, 0 failed, nothing of `mcp/` loaded.
- `bash ci/tests/mcp-tests.test.sh`, `bash ci/static-checks.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/mcp-package.test.sh`, `bash ci/tests/package-files.test.sh` (read only), `bash ci/tests/tier.test.sh` (once, one per call) -- expected: exit 0 each.
- `bash ci/tier.sh 3 --list` (once) -- expected: lists `ci/tier3/mcp-approve.test.sh` and `ci/tier3/mcp-reads.test.sh`; starts nothing.
- `docker compose ls -a | grep ocd-epic-29; bash ci/tier3/mcp-reads.test.sh > "$TMPDIR/mcp-reads.log" 2>&1; echo rc=$?` (once) -- expected: rc=0, `mcp_reads_fails=0`, grep empty before and after.
- `docker compose ls -a | grep ocd-epic-29; bash ci/tier3/mcp-approve.test.sh > "$TMPDIR/mcp-approve.log" 2>&1; echo rc=$?` (once, after the previous one ended) -- expected: rc=0, `mcp_approve_fails=0`, 3 passed; grep empty before and after. Over 180 s: wait for the completion notice; never a second copy.

**Mutations (Rule 19), to record:** AC1 the amount check removed -> `approve.test.mjs` red; AC2 the body's `amountShown` dropped or the channel changed -> `approve.test.mjs` and `approve-script.test.mjs` red; AC3 the list call removed -> `approve.test.mjs` red; AC4 the tool skips its POST -> `mcp-approve.test.sh` red at phase B (one stack run).

- mutation: AC1 (guard), `if (served !== amountShown) {` in `mcp/src/tools.ts` changed to `if (false) {` -> `approve.test.mjs` red (3 failed: wrong amount, null for an amount, an amount for none); reverted with cp, tree byte-identical (cmp).
- mutation: AC2 (body and channel), the body's `amountShown` dropped from the `approveDecision` call -> `approve.test.mjs` and `approve-script.test.mjs` red (3 failed in all); the body's `amountShown` changed to `'0.00'` for a string -> `approve.test.mjs` red (1 failed); the channel header in `mcp/src/transport.ts` changed from `mcp` to `api` -> `approve.test.mjs` red (1 failed, the valid-amount press) and `approve-script.test.mjs` red (1 failed, the log's by-line); each reverted with cp, byte-identical.
- mutation: AC3 (list after a refusal), `return refusal(own, JSON.stringify(await client.listDecisions()));` changed to `return refusal(own);` -> `approve.test.mjs` and `approve-script.test.mjs` red (3 failed in all); reverted with cp, byte-identical.
- mutation: AC4 (the screen), the tool's `approveDecision` call replaced by `getDecision` (the tool skips its press) -> one stack run of `ci/tier3/mcp-approve.test.sh`: `mcp_approve_fails=4`, red at (b) and (c) of `approve.mjs`, at the answer's contract check, and at phase B (`mcp-approve.spec.ts` did not pass 3 tests); reverted with cp, byte-identical, stack down.

- (QA) tests added: `mcp/test/call-script.test.mjs` (new: `stack/call.mjs` against a stub, 4 tests); `mcp/test/approve.test.mjs` (4 tests more: uid checked before the missing parts, an empty amount is a stated amount for an option with and without one, an amount without its trailing zero); `mcp/test/approve-script.test.mjs` (2 departures more: the log changes during the guard cases, the decision is no longer listed after them). `bash ci/mcp-tests.sh` passes 103.
- (QA) mutation: AC1 (guard) `if (served !== amountShown) {` -> `if (false) {` in `mcp/src/tools.ts` -> `approve.test.mjs` red (6 failed); reverted with cp, byte-identical.
- (QA) mutation: AC2 (body) the press body's `amountShown` replaced by `null` -> `approve.test.mjs` red (1 failed); reverted with cp, byte-identical.
- (QA) mutation: AC3 (list after a refusal) `return refusal(own, JSON.stringify(await client.listDecisions()));` -> `return refusal(own);` -> `approve.test.mjs` red (2 failed); reverted with cp, byte-identical.
- (QA) mutation: check order, the part check moved before the uid check -> `approve.test.mjs` red (1 failed, "the uid is checked first"); reverted, byte-identical.
- (QA) mutation: missing amount read as falsy (`!amountShown` in place of `amountShown === undefined`) -> `approve.test.mjs` red (11 failed, the null and empty-amount rows among them); reverted, byte-identical.
- (QA) mutation: `stack/approve.mjs` (a), the log-unchanged assertion removed -> `approve-script.test.mjs` red (the log-changes departure); the still-open assertion removed -> `approve-script.test.mjs` red (the not-listed departure); each restored with cp, byte-identical.
- (QA) mutation: `stack/call.mjs` prints `result.content` only -> `call-script.test.mjs` red (2 failed); restored with cp, byte-identical.
- (QA) AC4 (the screen): the implement stage's one stack run (above) stands as its demonstrated mutation; no new stack run.
- (CR) tests added or changed: `mcp/test/approve.test.mjs` (a press whose connection drops: the no-answer line, the press sent once, no list; `startStub(...).drop()` in `mcp/test/support.mjs`); `mcp/test/approve-script.test.mjs` (departure: the decision is listed as failed after the guard cases; the stub run's full name is `Stub $& Sam`); `mcp/test/stack/approve.mjs` ((a) reads the row's state; (c) builds the by-line with a replacer); `web/browser/mcp-approve.spec.ts` (tests 1 and 2 expect no console problem, test 3 passes over the 409 line only; test 2's title). `bash ci/mcp-tests.sh` passes 105.
- (CR) mutation: `approve.mjs` (a), the state check put back to "the uid is listed" -> `approve-script.test.mjs` red (1 failed: the decision is listed as failed after the guard cases); restored with cp, byte-identical (cmp).
- (CR) mutation: the transport repeats a request once after a network error (`send()` calls `once()` again in a catch) -> `approve.test.mjs` red (1 failed: a press whose connection drops); restored with cp, byte-identical.
- (CR) mutation: check (c)'s expected by-line built with `replace('{who}', fullName)` -> `approve-script.test.mjs` red (1 failed: the agreeing run, full name `Stub $& Sam`); restored with cp, byte-identical.
- (CR) mutation: AC4 (the screen), `approve()` in `web/browser/mcp-approve.spec.ts` presses the other listed decision (the press still answers applied) in place of the one the screen shows, and serial mode is off so each test reports -> one stack run of `ci/tier3/mcp-approve.test.sh`: phase A passed, phase B 3 failed at the screen assertions (test 1 the row is still there, `toHaveCount(0)` received 1; test 2 no `.approved-line`; test 3 no refusal notice), `mcp_approve_fails=1`, `mcp_approve_seconds=241`; restored with cp, byte-identical (cmp); stack down; no `ocudocket` value in the Playwright error contexts but the route pattern.
- (CR) after the review patches: `ci/tier3/mcp-approve.test.sh` rc=0, every check PASS, 3 passed, `mcp_approve_fails=0`, `mcp_approve_seconds=182` (install 104 s); `docker compose ls -a | grep ocd-epic-29` empty before and after each run. The spec without the gate variable: 3 skipped. `bash ci/tests/python-unit.test.sh` PASS (1216 tests; a first run failed once on another process's dataset fetch in the shared host cache, a `.part` file, and passed on the rerun), `bash ci/static-checks.sh` exit 0, `bash ci/tests/mcp-package.test.sh` exit 0.

**Shared surfaces:** the tool list (five -> six: `tools.test.mjs`, `reads.mjs`, `reads-script.test.mjs`); `ci/mcp-tests.sh`'s count; `ci/tier.sh 3 --list` (one script more); `web/browser` specs run by `ci/install-tier/default.sh` (the new spec skips there); `ci/static-checks.sh`'s scans of `mcp/`, `ci/`, `web/`. Every test added or changed passes on a fresh environment, in either order; the stack script creates and removes its own stack, and each browser test restores it first.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** the MCP server has a sixth tool, `approve_decision`. It refuses a missing option or amount, an unknown option and a wrong amount (an amount for an option with none included) with the Matrix lines and no press; after one `getDecision` it sends the contract's `approveDecision` once with the screen's body and returns the answer unchanged; a `not-open` refusal comes back with the current decision list as a second block.

**Files changed:**
- `mcp/src/lines.ts`, `mcp/src/tools.ts`: the guard lines and the tool.
- `mcp/test/approve.test.mjs`, `mcp/test/approve-script.test.mjs`: stub-backed Matrix tests and the stack script's own test.
- `mcp/test/stack/approve.mjs`, `mcp/test/stack/call.mjs`: the stack script, and one tool call over stdio for the browser spec.
- `mcp/test/tools.test.mjs`, `mcp/test/reads-script.test.mjs`, `mcp/test/stack/reads.mjs`: the tool list is six.
- `web/browser/mcp-approve.spec.ts` (new, gated by `OCD_MCP_STACK`), `ci/tier3/mcp-approve.test.sh` (new).

**Review:** patches applied 4 (one medium, three low), deferred 0, rejected 15 with the reasons in the triage log. Follow-up review recommended: false (one medium patched).

**Verification:** `bash ci/mcp-tests.sh` PASS 93 tests; the spec shows 3 skipped without the gate variable; `ci/tests/mcp-tests.test.sh`, `ci/static-checks.sh`, `ci/tests/mcp-package.test.sh`, `ci/tests/package-files.test.sh`, `ci/tests/python-unit.test.sh` (1216 tests) and `ci/tests/tier.test.sh` exit 0; `ci/tier.sh 3 --list` lists both MCP scripts; `ci/tier3/mcp-reads.test.sh` rc=0, `mcp_reads_fails=0`; `ci/tier3/mcp-approve.test.sh` rc=0, 3 passed, `mcp_approve_fails=0` (after the review patches: `mcp_approve_seconds=238`). `docker compose ls -a | grep ocd-epic-29` printed nothing before and after each run.

**Footprint extensions:** `ci/tier3/mcp-approve.test.sh` and `web/browser/mcp-approve.spec.ts` (both new, granted); `mcp/test/stack/call.mjs` is inside `mcp/**`.

**Residual risks:** the tier 3 script installs Chromium itself (the CI `tier3` job installs none); a transport failure on the press returns only the failure text. Tier 3 time: see Design Notes.
