---
title: 'Story 30.6: Make the wording corrections in the install, Superset, MCP and architecture parts'
type: 'chore'
created: '2026-12-13'
status: 'done'
baseline_revision: '9176eb048ce81dfdb15c46e953a80b940eaae813'
baseline_commit: '9176eb048ce81dfdb15c46e953a80b940eaae813'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      The Superset dashboard's own text box states the late rule without the no-requested-date case that the README part now states.
    evidence: |-
      superset/report/dashboards/Late_supplier_shipments_1.yaml (the code text box) says a shipment is late when it was delivered after its requested delivery date; the dataset SQL and OnTime.cls also count a delivery with no requested date. Superset files are outside this story's intent.
    location: >-
      superset/report/dashboards/Late_supplier_shipments_1.yaml:51
    severity: low
---

<intent-contract>

## Intent

**Problem:** Several public texts say more or less than the product does: the IPM part says to sign in right after the install (presses are refused until a background step passes); no install part says the live weather feed calls the National Weather Service every 10 minutes or how to turn it off; the Superset part leaves out a case of its late rule and the ten-supplier limit; the MCP part overstates "as served" and has six owner-recorded corrections pending; `docs/architecture.md` states an unconditional all-or-nothing guarantee, names one REST exception where AD-8 names three actions, and its decision diagram leaves out the wait and the report. No README part introduces the online demo or says what the data supports.

**Approach:** Correct the wording of `10-install.md`, `40-ipm.md`, `15-superset.md`, `45-mcp.md`, `docs/architecture.md` and the MCP canned request's line G (`mcp/src/lines.ts`), and add two new parts (`09-online-demo.md`, `50-what-the-data-supports.md`), each sentence traced to the code in Design Notes; pin the new wording with one new tier 1 test.

## Boundaries & Constraints

**Always:** Plain US English; they/them; every new or changed sentence says only what the code does (evidence in Design Notes, "Public claims"); keep every phrase and block a test pins (listed in Code Map); no figure anywhere this story writes (no count, amount, date-derived number or duration the engine computes) — settings stated as the code sets them (every 10 minutes = `Core/Config.cls` `DefaultWeatherMinutes`); never the word "undo" in a statement of the all-or-nothing behavior, never "guarantee" or "all or nothing" without the limit; the online demo paragraph names exactly the owner's list (BI portal search, a pivot's sorting and paging; Superset Refresh dashboard, reload the page instead; a local install has all of it) and never says "only"; no Approve time for the demo.

**Never:** Edit a held file (`~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-30-prompts/held-files.txt`: e.g. `ci/readme.py`, `ci/static-checks.sh`, `install.sh`, `39-move-suppliers.md`, `52-lots.md`), planning artifacts, `README.md`, `.env.example`, Tableau or Superset files, Stories 30.1-30.5. No product behavior change (the findings in Design Notes go to the lead). No name of another entry or entrant; no quoted InterSystems source. No new fenced `sh`/`objectscript` block (each would need a ci-run marker a tier runs): commands in the new text are inline code.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Gates on the edited tree | `ci/readme.py check`, `ci/static-checks.sh`, `ci/mcp-tests.sh`, the README tests | all PASS, as on the baseline | a red names the pinned phrase; restore it, never edit the held checker |
| New wording test, shipped tree | `bash ci/tests/wording-readme.test.sh` | every PASS, exit 0 | — |
| New wording test, each mutant | a copy with one pinned sentence removed or a figure/forbidden word added | that check FAILs naming the part | a mutant that passes is a FAIL of the test |
| Assembled README | `ci/release-tree.sh` over `docs/readme/*.md` | `09-online-demo.md` sorts after the top parts and before `10-install.md`; `50-...` before `51-on-time.md`; Superset part still directly before Tableau | — |

</intent-contract>

## Code Map

- `docs/readme/40-ipm.md:38` -- "Then open `/ocudocket/` ... sign in" right after the install (DW-147). Pinned (static-checks.sh 5b): the phrase 'sign in with the account `sam` and the password `ocudocket`', the two ci-run blocks, the other statements, and NO word "exactly".
- `src/OcuDocket/Ops/Installer.cls:84,102,452-481` -- `Install` records the settings (`Config.Record`), then `ScheduleAfterInstall` jobs `AfterInstallJob`, which waits for IPM's transaction to end, then runs `Ops.AfterInstall.Run` (`AfterInstall.cls:69-97`: starts items, waits for every candidate listed, starts weather; records `^OcuDocket.Config("afterInstall")` = passed/failed with its STEP lines, `:117-126`).
- `src/OcuDocket/Core/SavedCopy.cls:42-47` -- `IsReady()`: on IPM, the step's passed record. `Flow/Changes.cls:51-52` refuses every press `not-open` while not ready (Confirm/settings: 409 `not-open`; Approve: 200 `outcome: failed`, `Api/Decisions.cls:111-126`). No API or screen field shows the step (only the global).
- `docs/readme/10-install.md:23` -- insert the weather sentence after it. Pinned (static-checks.sh 5): WSL note, `` `sam` ``, `` `ocudocket` ``, the address, `./install.sh`, `docker compose up -d`, 'internet access to github.com'; no "tested on", "download time", "<n> GB/MB".
- `src/OcuDocket/Core/Config.cls:20-25,48-71,113-127,219-260` -- `DefaultWeatherMinutes = 10` (`OCUDOCKET_WEATHER_MINUTES`), `DefaultWeatherSource` api.weather.gov (`OCUDOCKET_WEATHER_SOURCE`); absent vs empty told apart; recorded at install, recorded value read first. `Flow/Weather.cls:27-33` -- no attempt when the source is empty or not ready. `docker-compose.yml:6-8` passes `.env`. Run evidence: `ci/install-tier/on-time.sh:100-106` (empty source recorded empty, no feed event).
- `docs/readme/15-superset.md:7` -- the late rule and "ranks the suppliers" (DW-289). Pinned by `ci/tests/superset-report.test.sh:307-321` (not held): the address with the slug, 'no sign-in', 'read-only', 'cannot run SQL of their own', 'which supplier to call about late deliveries', 'delivered after its requested delivery date'; NO digit but 8088; none of in transit/alert/AI/British spellings. `ci/tests/tableau-files.test.sh:250-268`: the Superset part directly before `16-tableau.md`.
- `superset/report/datasets/SCO_data/late_supplier_shipments_1.yaml:17-19` -- late = no requested date OR delivered after it; same rule `src/OcuDocket/BI/OnTime.cls:45`. `superset/report/charts/Late_shipments_by_supplier_1.yaml:12-18` -- sorted by late shipments, `row_limit: 10`.
- `docs/readme/45-mcp.md:3,30,32,34,38` -- DW-577. Pinned by `mcp/test/readme-part.test.mjs` (exact `mcp-packages`/`mcp-canned` blocks; `Node.js 26`, `Python 3`, "The install does not start it, and the IPM package does not install it."; the three variables list; `` `mcp/src/server.ts` ``, `` `contract/` ``; "six tools" exactly 3 times, no other number word before "tools"; the word "first" never; "model" only inside "no AI model"), `mcp/test/readme-blocks.test.mjs:18,45-48`, `mcp/test/stack/readme-blocks.mjs`, `mcp/test/reads-script.test.mjs`. Blocks run by `ci/tier3/mcp-reads.test.sh` (unchanged here).
- `_bmad-output/implementation-artifacts/spec-29-3-run-the-canned-request-with-one-command-and-no-model.md:102` -- the six proposed replacements (a)-(f).
- `mcp/src/tools.ts:16-78,84-131` -- six tools; four re-serialize one call's body (`:31-37`); `get_on_time_share` keeps only KPI `OcuOnTime` (`:118-121`); `approve_decision`: uid/option/amount guards, GET decision, POST approve, on `not-open` also lists the decisions (`:52-78`). `mcp/src/transport.ts:110`, `mcp/tools/generate.mjs:19` (writes the client only when missing or different).
- `mcp/src/lines.ts:56` -- line G `CLIENT_NOT_GENERATED`, printed for every `GeneratorError` (`mcp/canned-request.mjs:30-34`; causes `web/tools/common.mjs:18-24`, `web/tools/gen-api.mjs:16,254`); asserted by constant in `mcp/test/canned-request.test.mjs:140`.
- `docs/architecture.md:56-80,93` -- the decision diagram, step 5 "The change is all or nothing" (DW-526), step 6, and "One thing has no REST call" (DW-365).
- `src/OcuDocket/Flow/Executor.cls:57-102,108-142,301-328,433-482`, `Store/Journal.cls:46-51`, `Store/State.cls:20-24` -- before-state journaled, put-back in reverse order, action logged failed (`Flow/Action.cls:249-260`); a failed put-back stops changes (409 `changes-stopped`) until a restore. The limit: `Product/Client.cls:12` timeout answered as failure, row k re-read at once; a commit after the re-read leaves row k changed (ledger DW-463, wontfix-accepted under U-166). Reference wording: `docs/readme/39-move-suppliers.md:29` (held, read only).
- `src/OcuDocket/Product/Analysis.cls:62-96,193-217` -- analysis record saved as objects (`IssueAnalysis`, `ActionScenario`), task sent; `Report` waits for "workflow action triggered" (`Product/Issues.cls:43`) then `WorkflowActionStatus`. `Flow/Approve.cls:93-114` -- execute, log, settle, `AwaitAction`, recompute (rules, cubes), fill. `Product/Dataset.cls:351,355` -- the loader. Spine AD-8 (:198-209), AD-9 (:211-241).
- `demo/caddy/Caddyfile:2-3,336-379,401-468`, `demo/broker-states.json:211,314` -- allow-list proxy; BI portal search text accepted only empty, pivot sort fixed, Superset chart-data only `"force":false` (Refresh dashboard refused, pinned by `demo/tests/browser/superset.spec.mjs:156-192`). Ledger DW-595, DW-556, DW-555 accepted under U-235.
- `src/OcuDocket/Text/OrderShortParts.cls:41`, `Text/MoveSuppliers.cls:36-37`, `Text/StormWarning.cls:24` -- the product's own notes behind the data-supports points; figures `expected/supplied/2026-12-11/step-2a-engine.json` (`supply.expires-unused.0.value`), `move-suppliers.json` and `order-short-parts.json` (`money-at-risk`).
- `ci/tests/weather-defaults.test.sh` -- the sibling the new test copies its shape from (a check function, run on the shipped file, then on sed mutants that must fail).

## Tasks & Acceptance

**Execution:**
- `docs/readme/40-ipm.md` -- replace line 38 with the DW-147 text and add the IPM weather sentence (B-2), Design Notes "Golden text" -- DW-147, Epic 7 retro B-2.
- `docs/readme/10-install.md` -- add the weather paragraph after line 23 (Golden text) -- Epic 7 retro B-2.
- `docs/readme/15-superset.md` -- line 7: add the no-requested-date case to the late rule, keeping the phrase 'delivered after its requested delivery date'; say the chart ranks the ten suppliers with the most late shipments ("ten" in words); change nothing else -- DW-289.
- `docs/readme/45-mcp.md` -- apply (a), (b), (c), (e) and the retro correction of line 3 (Golden text); keep both blocks, the lead-in of line 23 and every pinned phrase -- DW-577.
- `mcp/src/lines.ts` -- line G: reword `CLIENT_NOT_GENERATED` so it is true for every `GeneratorError` (Golden text); `canned-request.mjs` and its test unchanged -- DW-577 (f).
- `docs/architecture.md` -- step 5 and step 6 (DW-526, Golden text); line 93 names the three actions with no REST call; the diagram adds the wait and the report and marks the analysis record (Golden text) -- DW-526, DW-365.
- `docs/readme/09-online-demo.md` -- NEW: the online demo paragraph (Golden text) -- U-235.
- `docs/readme/50-what-the-data-supports.md` -- NEW: the four points of PRD section 1.1 (Golden text) -- PRD section 1.1.
- `ci/tests/wording-readme.test.sh` -- NEW tier 1 test: each check below on the shipped files, then on a mutated copy that must FAIL: (1) `09-online-demo.md` names BI portal search, sorting and paging, "Refresh dashboard", "reload the page", and that a local install has all of it, and holds no digit, no "only", no "second"; (2) `50-...` holds the four points' key phrases and no digit; (3) `docs/architecture.md` holds "commits late" in the paragraph that says a failed change puts every row back, holds no "all or nothing"/"all-or-nothing" without "commits late" in the same paragraph, no "undo", and line-93's text names the loader, the analysis record and the workflow action's result; no `docs/readme/*.md` paragraph says "all or nothing" or "guarantee" without "commits late"; (4) `10-install.md` and `40-ipm.md` name `OCUDOCKET_WEATHER_SOURCE` and "every <n> minutes" with n read from `Config.cls` `DefaultWeatherMinutes`; (5) `40-ipm.md` names `IsReady()` and `^OcuDocket.Config("afterInstall")`; (6) `45-mcp.md` holds neither "returns the API's answer as served" nor "exactly as the API serves it" and names `get_on_time_share`; (7) `15-superset.md` names the no-requested-date case. Header states what it pins (Rule 14). Discovered by `ci/tier1-files.sh static` (glob).

**Acceptance Criteria:**
- Given the edited tree, when a juror reads `40-ipm.md`, then it says the install ends before a background step has passed, that until it passes every press is refused and nothing changes, how to see the outcome (`IsReady()` prints 1; `^OcuDocket.Config("afterInstall")` shows `passed` or `failed` with the step's lines), and that a failed step means installing again on a clean instance (DW-147).
- Given `10-install.md` and `40-ipm.md`, when read, then each says the live feed asks the National Weather Service every 10 minutes by default and how to turn it off on that path (Epic 7 retro B-2).
- Given `15-superset.md`, when read, then it says only what opens and the decision it supports, its late rule matches the dataset's, and `bash ci/tests/superset-report.test.sh` passes (DW-289).
- Given `45-mcp.md` and line G, when read, then the seven corrections are applied or declined with the reason recorded below, and `bash ci/mcp-tests.sh` passes (DW-577).
- Given `docs/architecture.md`, when read, then step 5 names the one limit and never says all or nothing unconditionally, line 93 names three actions with no REST call, and the diagram shows the wait for "workflow action triggered" and the report (DW-526, DW-365).
- Given the assembled README, when read, then a part introduces the online demo with the owner's list and nothing more, and a part gives PRD 1.1's four points, with no figure in either (U-235, PRD 1.1).
- Given the whole tree, when the Verification commands run, then every one passes, as on the baseline (all green, tier 1 1771 tests).

### Review Findings

Code review 2026-12-13, tier full-opus (Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor): 44 raw findings, 18 entries after grouping (high 2, medium 5, low 11), every patch applied in the review pass. Fields: severity / fix-risk / footprint / spec-status.

- [x] [Review][Patch] The Superset part said the report ranks "the ten suppliers"; the supplied data has six suppliers and the chart's `row_limit: 10` is a cap. Now "ranks the suppliers with the most late shipments, at most ten of them" [docs/readme/15-superset.md:7] -- high / low, one sentence / in-story / Golden text corrected so its claim holds (blind, acceptance)
- [x] [Review][Patch] Step 5 said every failed call puts back every row, and that changes stop only when a row cannot be put back. When the re-read of the failed row fails, or the journal cannot be read, `Executor.Apply` puts back nothing and stops changes (`RowKChanged`, `PutBack`), and feeds go on (AD-11). Now "If OcuDocket cannot put every row back, or cannot tell whether the failed row changed, the screen and the API accept no further change" [docs/architecture.md:82] -- high / low / in-story / clear (acceptance, edge)
- [x] [Review][Patch] "Documented calls" said OcuDocket works with the product's data through REST and then closed the list at three exceptions, while AD-1 lets any layer read a product table by SQL (`Issues.StatusOf`, `Analysis.ReadIssue`). Now "changes the product's data, KPIs, and issues, and reads its KPI values, through the product's documented REST calls", AD-8's scope [docs/architecture.md:96] -- medium / low / in-story / clear (blind, edge)
- [x] [Review][Patch] The data part said the data has "no humidity readings", beside `53-humidity.md` and the humidity KPI, which show the weather source's readings. Now "no humidity reading from inside the warehouse", the product's own `storm-warning.warning.assumption` [docs/readme/50-what-the-data-supports.md:8] -- medium / low / in-story / clear (blind, acceptance)
- [x] [Review][Patch] Step 6 kept "every KPI", which Epic 30's fixed wordings forbid; the recompute builds only OcuDocket's own cubes. Now "the KPIs of the contest's tasks" [docs/architecture.md:83] -- medium / low / in-story / clear (acceptance)
- [x] [Review][Patch] The data part's dollar point and cause point rested on engine figures that nothing checked, and Story 33.8 can change them. `check_data` now reads `expected/supplied/2026-12-11/`: the stock that expires unused is at least twice the money at risk of moving suppliers and of ordering short parts, and `move-suppliers.lateness.new-short` is 0, with four mutants [ci/tests/wording-readme.test.sh] -- medium / low / in-story / clear (blind)
- [x] [Review][Patch] Clauses of AC 1, AC 2 and AC 6, and step 6's wait, had no pin: a copy that says "set to any value" passed 56 of 56. Pins and mutants added for the install's end before ready, the background step, "prints 1", `passed` or `failed`, the clean instance after a failed step, the National Weather Service and "by default" in both parts, the empty value, the demo paragraph word for word, step 6's wait, "the result of the workflow action", the REST scope, and "every KPI" in any part [ci/tests/wording-readme.test.sh] -- medium / low / in-story / clear (verification-gap, blind, edge)
- [x] [Review][Patch] The off-switch mutant failed on the variable check, so the off-switch pin was never seen red, and `mutant` ignored a failed sed. The mutant now writes `OCUDOCKET_WEATHER_SOURCE=off`, `mutant` fails on a sed error, and the IPM part's variable has a mutant [ci/tests/wording-readme.test.sh] -- low / low / in-story / clear (verification-gap, blind, edge)
- [x] [Review][Patch] The README's supplier limit and no-requested-date case were not tied to the chart or the dataset. `check_superset` now reads the chart's `row_limit` (in words) and the `IS NULL OR` branch of the dataset SQL, with a mutant on each yaml copy; the Superset files are read, never edited [ci/tests/wording-readme.test.sh] -- low / low / in-story / clear (verification-gap, edge)
- [x] [Review][Patch] The diagram check read only `->>` and `-->>` messages. It now reads every arrow form, with mutants for a `#` and for an open arrow [ci/tests/wording-readme.test.sh] -- low / low / in-story / clear (edge)
- [x] [Review][Patch] The IPM part said "every 10 minutes" without "by default", though the zpm session's `OCUDOCKET_WEATHER_MINUTES` applies (`Config.Record`) [docs/readme/40-ipm.md:40] -- low / low / in-story / clear (blind, edge)
- [x] [Review][Patch] Line G said "the next line says why", but a `runCi` GeneratorError puts the reason after a first line that names the script (`web/tools/common.mjs`). Now "the message below says why"; the QA test and the wording pin follow [mcp/src/lines.ts:56, mcp/test/canned-request.test.mjs:148] -- low / low / in-story / clear (blind, acceptance, edge)
- [x] [Review][Patch] Step 6's "Separately" was loose: the report follows the change item's answer to the Approve (`Analysis.Approved`, after `Approve.Run` has recomputed and filled). Now "Then," [docs/architecture.md:83] -- low / low / in-story / clear (blind)
- [x] [Review][Patch] The IPM part gave no answer for a step that is still running. `IsReady()` now "prints 1 once it has, and 0 while it has not" [docs/readme/40-ipm.md:38] -- low / low / in-story / clear (blind)
- [x] [Review][Patch] The pinned refusal phrase read "until it has passed every press"; a comma is added, and its pin and mutant follow [docs/readme/40-ipm.md:38] -- low / low / in-story / clear (acceptance)
- [x] [Review][Patch] "The scenario's three problems" and "the supply gap" were defined nowhere in the README. Now "the contest scenario's" and "(the parts that will run short)" [docs/readme/50-what-the-data-supports.md:3,7] -- low / low / in-story / clear (blind)
- [x] [Review][Defer] The IPM sentence that the install reads `OCUDOCKET_WEATHER_SOURCE` from the zpm session's environment is inferred from code (`Installer.Install`, `Config.Record`) and was never run on an IPM install [docs/readme/40-ipm.md:40] -- deferred: occurrence on DW-386 (routed to Story 30.3: the IPM lane never reads the recorded weather source) -- low / low / out-of-footprint (`ci/install-tier/`) / clear (blind, acceptance)
- [x] [Review][Defer] "A local install has all of them" is not true of an IPM install, or of a Docker install with `COMPOSE_PROFILES=`, neither of which has Superset [docs/readme/09-online-demo.md:3] -- deferred: DW-762 by-design (owner-fixed U-235 wording "a local install has all of it"; the default Docker install has Superset) -- low / low / in-story / spec-bound (edge)

Rejected:
- Blind 3 (steps 5 and 6 assume a reset that IPM lacks): low. "Stands until a reset" is the owner's wording, step 5 limits the reset to the Docker install, and `40-ipm.md` says there is no reset. The banner is DW-752.
- Blind 4, first half (`10-install.md` does not name `OCUDOCKET_WEATHER_MINUTES`; ".env.example lists every value"): low. This is Decided in-stage (7), and the `.env.example` gap is F7, already filed.
- Blind 6, second half (the diagram draws the poll as a message): low and cosmetic.
- Blind 8, second half (how to set the variable for the zpm session): low and not met in everyday use; it needs a command tested in a run (see the DW-386 occurrence).
- Blind 10, second half (pointers to the parts behind each point): low. Each point now names its decision or KPI, and Story 30.1 places the part.
- Edge 4 (a repeat install keeps an earlier `passed`): low. The part requires a clean instance, and `IsReady()`, stated first, is the readiness answer.
- Edge 5 (no job starts when `$TLevel` is 0): false. `zpm "load"` installs inside a transaction (`ScheduleAfterInstall`), which is the path `ci/install-tier/ipm.sh` runs.
- Edge 7 (no report when the issue never reads triggered): false. The sentence is conditional ("once the issue reads").
- Edge 8 (a withdrawn decision gets no list): false. The sentence is about a refused press, and a failed read before the press is not one.
- Edge 9 (a log write fails after the apply): low and theoretical. `Action.Check` checks the entry before anything is applied.
- Edge 13 (the dashboard's text box): duplicate of DW-761.
- Edge 14 (a tie for tenth place): false for the supplied data, which has six suppliers, and "at most ten of them" stays true.
- Edge 15 (catch every Error in the canned request): low. It is a behavior change in a wording story, and an error that is not a GeneratorError is a fault that fails loudly.
- Edge 16 (the commit message leaves out the new parts): low. History is not rewritten, and the spec lists both parts.
- Acceptance 4 (QA added a test to a file the Task calls unchanged): not a defect, because QA adds tests. `mcp/test/canned-request.test.mjs` is a footprint extension for the lead to list.
- Acceptance 5 (Task (6) names `get_on_time_share`): spec-bound. The part names no tool by its name (the pinned "six tools"), and the implement-pass reason stands.
- Acceptance 8 (`docs/architecture.md:40` leaves out the Superset report): duplicate of DW-754 (F5).
- Acceptance 9, third part (the assembled README opens with the demo part until Story 30.1): by design, Decided in-stage (1).
- Verification Gap other 1 (`ci/tests/superset-report.test.sh` pins the old text box): no new defect. DW-761's reopen_if names the edit that would meet it.
- Verification Gap other 2 and 3 (AC 5 and the Golden text, stale counts in this spec): the fix would edit the spec under review.

Rule 3: wording only. The one CLI line it changes, line G, is exercised by `mcp/test/canned-request.test.mjs`, which runs the canned request without python3 and asserts its stderr. The README parts have no runtime. Rule 6: step 5 now matches AD-11 (no further change through the screen or the API, while feeds go on), and the REST sentence matches AD-8's scope. Public claims this review changed or added, each traced above: the at-most-ten limit, the stop on an unknown row state, the REST scope, "no humidity reading from inside the warehouse", "the KPIs of the contest's tasks", "Then", "0 while it has not", "by default" on IPM, "the message below says why", and "(the parts that will run short)".

## Spec Change Log

## Review Triage Log

### 2026-12-13 - Review pass
- verdicts: 16 findings - high 0, medium 5, low 11, false 0, maybe-false 0
- findings:
  - `[low]` `[defer]` Blind 1: the Superset dashboard's text box still has the old late rule - real (dashboard yaml line 51) but a Superset file, which the intent excludes; in `deferred:`.
  - `[low]` `[patch]` Blind 2: prose and diagram differ on what is saved without REST - same root cause as Edge 3: the diagram label said the task for a person is saved directly; the task is sent with SendRequestAsync, only the options and the recommendation are saved (`Analysis.cls:62-96`); label reworded.
  - `[low]` `[reject]` Blind 3: the "Three things have no REST call" sentence is hard to parse - it reads as three items; rewriting the Golden text is not worth it.
  - `[low]` `[reject]` Blind 4: no recovery text for a failed put-back on IPM - the omission is not a false claim; the banner and the limit are the lead's finding F2.
  - `[medium]` `[patch]` Blind 5: the report is ordered differently in step 6 and the diagram - same root cause as Edge 1: step 6 and the diagram said the recompute waits for workflow action triggered; the code waits for the issue to leave the workflow status (`Flow/Action.cls` `AwaitAction`, capped) and the analysis process waits for workflow action triggered before it reports (`Analysis.cls` `Report`); step 6 and the diagram now say each.
  - `[medium]` `[patch]` Blind 6: the MCP corrections and others were unpinned - same root cause as Verification gap and Edge 7: checks and 11 mutants added to `wording-readme.test.sh`, the mutation line updated.
  - `[low]` `[reject]` Blind 7: brittle test details (`undo` substring, multi-character `RS`, non-local loop variables) - no failure reachable: the test passes on bash, macOS awk and the CI awks, and "undocumented" is not in the parts it reads.
  - `[medium]` `[patch]` Edge 1: the wait claim (see Blind 5) - fixed as Blind 5.
  - `[low]` `[patch]` Edge 2: the report sentence ties the visible change to the report - step 6 now makes the report a separate sentence.
  - `[low]` `[patch]` Edge 3: the diagram label covers the task - fixed as Blind 2.
  - `[low]` `[reject]` Edge 4: the test does not hold the tool name `get_on_time_share` - the part names no tool by its name (pinned count of "six tools"); the check pins the behavior sentence the Golden text gives.
  - `[low]` `[reject]` Edge 5: multi-character `RS` in awk - as Blind 7.
  - `[low]` `[reject]` Edge 6: the diagram `;`/`#` check reads only message lines - the diagram has only message lines; no reachable miss.
  - `[medium]` `[patch]` Edge 7: the weather off switch and the no-call statement unpinned - checks and mutants added, as Blind 6.
  - `[medium]` `[patch]` Verification gap: parts of the ACs had no pinning check or mutant (diagram report, IPM refusal, weather off switch, MCP corrections) - added, as Blind 6; the mutation line now covers 49 mutants.
  - `[low]` `[reject]` Intent alignment (descriptive): the test pins wording, not truth - truth is traced in Design Notes "Public claims", as the intent asks.


## Design Notes

**Governing ADs:** AD-8 and AD-9 (the REST exceptions, the wait and the report: DW-365), AD-11 (one executor, put-back, changes stopped: DW-526), AD-17 (IPM install, readiness: DW-147), AD-20 (feeds: every 10 minutes, a configuration value), AD-21 (figures only from `expected/`: no figure here), AD-24 (the online demo), AD-25 (MCP tools and guard lines in `mcp/src/lines.ts`). No AC contradicts an AD.

**Golden text** (the implementer uses these sentences; small wording changes keep every claim and pin):
- 40-ipm.md, replacing line 38: "The install ends before OcuDocket is ready: one last step runs in the background after `zpm` returns, and until it has passed every press is refused and changes nothing. To see whether it has passed, run `Write ##class(OcuDocket.Core.SavedCopy).IsReady()` in the `SC` namespace: it prints 1 once it has. `zw ^OcuDocket.Config("afterInstall")` shows `passed` or `failed` and the step's lines; after a failed step, install again on a clean instance of the image. Once it has passed, open `/ocudocket/` on the instance's web server, for example `http://localhost:52773/ocudocket/`, and sign in with the account `sam` and the password `ocudocket`."
- 40-ipm.md, after that: "Once OcuDocket is ready, its live weather feed asks the US National Weather Service for the warehouse's forecast and latest readings every 10 minutes. The install reads the weather source from the environment variable `OCUDOCKET_WEATHER_SOURCE` of the session that runs `zpm`; with that variable set to an empty value, the feed makes no call."
- 10-install.md, after line 23: "OcuDocket's live weather feed asks the US National Weather Service for the warehouse's forecast and latest readings every 10 minutes by default. To install without it, put the line `OCUDOCKET_WEATHER_SOURCE=` in `.env` before you install; the feed then makes no call."
- 15-superset.md: "A shipment is late when it was delivered after its requested delivery date, or delivered with no requested delivery date: the rule behind OcuDocket's on-time share. The report ranks the ten suppliers with the most late shipments, counts ..."
- 45-mcp.md line 3, from "Each tool": "Each tool calls OcuDocket's API, so the client gets the same decisions, order and figures as Sam's screen. The tools that read return the API's answer as JSON, except that the on-time share tool keeps only the on-time share by supplier. The Approve tool applies nothing unless the request names one of the decision's options and repeats its amount (null for an option with no amount); when OcuDocket refuses the press because the decision is no longer open, the tool also returns the current decision list." Line 30 (a): "If your install uses another port, account or password, use yours." Line 32 (b): "... the decision list in JSON, as the API serves it: the same decisions ...". Line 34 (c): "Each run also brings the API client that the MCP server uses up to date with the contract in `contract/`; that step needs Python 3. ..." Line 38 (e): "... This writes the API client that the MCP server needs. Run `npm ci` and the canned request again after you update the repository."
- `mcp/src/lines.ts` line G (f): `'The API client could not be generated from the contract; the next line says why. Generating it needs Python 3 (python3 on the PATH).'`
- architecture.md step 5: "5. **A failed change puts every row back.** The rules turn the chosen option into a list of single-row changes. OcuDocket records each row's earlier state and then makes the change through the data API. If any call fails, OcuDocket puts back every row it changed, in reverse order, and logs the action as failed. This has one limit: a write that times out and that the product commits late can leave one row changed. If a row cannot be put back, OcuDocket accepts no further change; on the Docker install a reset starts changes again." Step 6: "6. **The list updates.** OcuDocket records in its decision log who decided, when, and the effect before and after; a decision stands until a reset. It waits until the product shows the issue as workflow action triggered, runs the rules again, rebuilds its cubes, and reports the result of the workflow action to the product, so every open decision and every KPI reflects the change."
- architecture.md line 93: replace "One thing has no REST call: loading a dataset at install, which uses the product's own loader." with "Three things have no REST call: loading a dataset at install, which uses the product's own loader; and, in OcuDocket's analysis process, saving the analysis record with its options, and reporting the result of the workflow action."
- architecture.md diagram (no `;` or `#` in a message: Mermaid ends a statement at `;`): line 66 becomes `O->>P: Options, recommended option, a task for a person (saved directly, not by REST)`; line 71 becomes `O->>O: Decision log entry`; then `O->>P: Wait until the issue reads workflow action triggered`, `O->>O: Rules run again, cubes rebuilt`, `O-->>S: The list is shorter and the figures have changed`, `O->>P: Report the result of the workflow action` (Sam's answer can arrive before the report: `Api/Decisions.cls:121-125`).
- `09-online-demo.md`: "## The online demo\n\nOn the online demo, `https://demo.ocudocket.com/`, some controls are switched off. In the IRIS BI portal, search is off, and so are a pivot's sorting and paging. In Superset, Refresh dashboard is off: reload the page instead. A local install has all of them."
- `50-what-the-data-supports.md`: "## What the data supports\n\nThe supplied data does not support the scenario's three problems equally, and it holds a fourth that the scenario does not name:\n\n- Expiring stock is the main problem, by a wide margin in dollars.\n- Late suppliers are real as a measurement and small as a cause. The supplier performance KPI measures them, and moving orders away from them only reduces a risk.\n- The supply gap, the fourth problem, exists only against the demand forecast.\n- Humidity has no data behind it: the data has no storage zones, no flag for goods that humidity harms, and no humidity readings. The storm warning reads the weather service's forecast, which is for outdoor air."

**Public claims and evidence (veto window):** IPM step runs after `zpm` returns and refuses presses until passed -- `Installer.cls:452-481`, `Changes.cls:51-52`, `SavedCopy.cls:42-47`; `IsReady()` prints 1 / the global shows passed or failed and lines -- `SavedCopy.cls:42-47`, `AfterInstall.cls:117-126`, used by `ci/install-tier/ipm.sh:142`; every 10 minutes -- `Config.cls:20-21`, `Weather.cls:27-33`, AD-20; forecast and readings -- `AfterInstall.cls:15-17`; empty source makes no call, `.env` read before install -- `Config.cls:48-71,219-260`, `Weather.cls:29`, `docker-compose.yml:6-8`, run `ci/install-tier/on-time.sh:100-106`; IPM source read from the `zpm` session's environment -- `Installer.cls:84`, `Config.cls:48-71` (inference from code: not run on an IPM install); Superset late rule and top ten -- the two yaml files above; MCP tools -- `tools.ts` lines above, `generate.mjs:19`; line G -- `canned-request.mjs:30-34`; put-back in reverse, logged failed, the limit, changes stopped -- Executor/Journal/State/Action lines above, DW-463; decision log effect before and after -- `contract/decisions.json:1240-1255` (`EffectLine`), `Action.cls` `EntryOf`; wait and report -- Approve waits until the issue has left the workflow status, at most a set time (`Approve.cls:101`, `Flow/Action.cls:169-188`), and the analysis process, separately, waits until the issue reads workflow action triggered and then reports (`Analysis.cls:193-217`); three REST exceptions -- AD-8, `Dataset.cls:351,355`, `Analysis.cls:62-96,215`; demo controls -- Caddyfile/broker-states lines above, DW-595/556/555; demo address -- `.github/workflows/demo-check.yml:34`, epics required content; data points -- `Text/MoveSuppliers.cls:36-37`, `Text/OrderShortParts.cls:41`, `Text/StormWarning.cls:24`, `expected/supplied/2026-12-11/*` money-at-risk figures (expiring value about three times either other decision's: inference that Story 33.8 keeps the order).

**Decided in-stage:** (1) New parts: `09-online-demo.md` (sorts just before Install, where a juror who may not install meets the demo; after Story 30.1's top parts) and `50-what-the-data-supports.md` (just before the task parts 51-60 it frames); two files, since they serve different places. Story 30.1 may move them. (2) DW-577 (d) declined: Story 29.4 runs the two blocks as one script from the repository's folder (`mcp/test/stack/readme-blocks.mjs:66-68,80-82`), so `cd mcp` carries into `mcp-canned`; (d) would break three tests and the current lead-in already matches. (3) DW-577 (f) as a wording change of line G that is true for every cause, instead of the proposed split by cause (a behavior change in a wording-only story). (4) DW-526: `36-no-undo.md`, `35-decisions.md` and `55-shipping-rule.md` are not changed: none states the all-or-nothing behavior (grep), and 36's "There is no Undo." is the required No Undo statement that `ci/static-checks.sh:166-168` pins, not a statement of the guarantee. The only public statement is `docs/architecture.md:79`. (5) The PRD's "about ten times the open sales orders" and "Apart from candy canes this week" are left out: figure and date-derived. Its "OcuDocket says so" is left out too: no screen states the first point as such. (6) Commands are inline code, not fenced blocks. (8) Review pass: the Golden text for step 6 and the diagram said OcuDocket waits for workflow action triggered before the recompute; the code waits for the issue to leave the workflow status (`Flow/Action.cls` `AwaitAction`) and the analysis process waits for workflow action triggered before the report. Step 6 and the diagram now say each, and the diagram's task label no longer says the task is saved directly. (7) The 10-install weather sentence does not name `OCUDOCKET_WEATHER_MINUTES` (undocumented setting; B-2 asks only for the interval and the off switch).

**Moves to Story 30.1:** the PRD 1.1 ratio of forecast to open sales orders and the candy-canes clause, because each is an engine figure (`step-2a-engine` `need.forecast.baskets` / `need.open-orders.baskets`) or date-derived claim that Story 33.8 could change; 30.1 may add them behind expected markers. No item moves whole.

**Ledger inbox:** DW-147, DW-365, DW-289, DW-526, DW-577 are each addressed by a task above. No entry declined (DW-577 (d) is declined as one of its seven parts, reason (2)).

**Findings for the lead (product behavior, not edited here):** F1 before the IPM step passes, Approve answers `outcome: failed` ("OcuDocket could not load or do that.") and Confirm/settings answer `not-open`, whose text ("Something changed before your press arrived") gives the wrong reason. F2 on IPM a failed put-back stops changes for good (no reset), but the banner says "A reset starts changes again." F3 in the DW-463 limit case the failed log entry reads "Nothing was changed." F4 with the weather source empty, the live tile reads "The weather source has not answered yet." F5 `docs/architecture.md:40` says the proxy passes only Sam's screen, the API and the BI dashboards, leaving out the Superset report (AD-24). F6 the demo also refuses more than the owner's list (the Analyzer and other portal pages, pivot cancel, other browser languages: DW-640, DW-574); the paragraph does not claim completeness. F7 `OCUDOCKET_WEATHER_MINUTES` is in no `.env.example` line.

**Footprint extensions:** `mcp/src/lines.ts` (line G), `docs/readme/09-online-demo.md`, `docs/readme/50-what-the-data-supports.md` (new Epic 30 parts), `ci/tests/wording-readme.test.sh` (new file in Epic 33's `ci/**` footprint). No held file needs a grant.

**Integration ACs:** no service or shared component is introduced; consumers of the parts are `ci/release-tree.sh` (Story 30.1 assembles) and Story 30.2's check. Consumes: none. Consumed-by: Story 30.1 (places the two new parts), Story 30.2 (checks them). Rule 2: the new test copies the shape of `ci/tests/weather-defaults.test.sh`; a new file because its pins span five parts of different owners and the siblings each pin one part.

## Verification

**Commands** (from the working directory, with `export TMPDIR=<tmp>/claude-501/s/808540221120/scratchpad`; each in its own foreground call, `timeout: 600000`):
- `bash ci/tests/wording-readme.test.sh` (loop) -- expected: every line PASS, exit 0.
- `python3 -I ci/readme.py check` (once) -- expected: exit 0, no FAIL.
- `bash ci/static-checks.sh` (once) -- expected: exit 0, no FAIL line (baseline 45 PASS).
- `bash ci/tests/superset-report.test.sh` (once) -- expected: exit 0.
- `bash ci/tests/tableau-files.test.sh` (once) -- expected: exit 0.
- `bash ci/tests/release-tree.test.sh` (once) -- expected: exit 0.
- `bash ci/tests/readme.test.sh` (once) -- expected: exit 0.
- `bash ci/tests/soft-goods-readme.test.sh`, `bash ci/tests/shippable-readme.test.sh`, `bash ci/tests/warehouse-readme.test.sh` (once, one per call) -- expected: exit 0 each.
- `bash ci/tests/weather-defaults.test.sh` (once) -- expected: exit 0.
- `bash ci/tests/static-checks.test.sh` (once) -- expected: exit 0.
- `bash ci/mcp-tests.sh` (once; runs `npm ci` in `mcp/`, needs the network) -- expected: `PASS mcp: <n> tests`.
- `bash ci/tests/python-unit.test.sh > "$TMPDIR/e30-pyunit.log" 2>&1; echo rc=$?; grep -E '^(FAIL|ERROR):' "$TMPDIR/e30-pyunit.log"` (once; about 3 minutes, so the harness may background it: wait for its notification) -- expected: rc=0, no FAIL/ERROR (baseline 1771 tests).

**Manual checks:** read the Mermaid diagram: participants R, P, O, S only, no `;` or `#` in a message. Grep the changed and new text for a digit that is not a port, an address or the "every 10 minutes" setting.

Mutation lines (the pinning test per AC, filled in by the implement stage): each check of `wording-readme.test.sh` runs against its own sed mutant in the test itself.

mutation: `ci/tests/wording-readme.test.sh`, 78 sed mutants inside the test (49 from the implement stage, listed first, and 29 added by the code review, listed after them), each applied to a copy of the shipped files, observed red (the check FAILs naming the missing or forbidden text), the shipped tree untouched (85 PASS, 0 FAIL, exit 0): demo (search, sorting and paging, Refresh dashboard, reload the page, local-install sentence removed; a digit, "only", "second" added), data (each of the four points removed; a digit added), architecture (commits-late limit removed; "all or nothing", "guarantee", "undo" added to list item 6; loader, analysis record, workflow action result removed; `;` in a diagram message; the wait, the report, and the report's trigger removed from the diagram; "all or nothing" and "guarantee" added to `36-no-undo.md`), weather (variable name, interval, off-switch line and no-call statement removed in each part; interval changed; `DefaultWeatherMinutes` changed in `Config.cls`), ipm (`IsReady()`, the global, the refusal until the step has passed, the sign-in sentence removed), mcp (both old phrases restored, the on-time share note, the null amount note, the refusal's decision list, the port note, the client note and the `npm ci` note reworded back or removed, line G reworded back), superset (no-requested-date case, late rule, supplier limit removed). The first run found two mutants that passed (the list items 5 and 6 of `architecture.md` were one paragraph); `paragraphs` now splits at numbered items and bullets, and all mutants fail. Added by the code review: demo (BI portal and Superset removed; a control added, against the owner's paragraph word for word), data (the humidity reading widened back; in copies of `expected/supplied/2026-12-11/`, the value of the stock that expires unused lowered, the money at risk of moving suppliers and of ordering short parts raised, a new short part from lateness), architecture (the stop reworded back; "every KPI" in step 6 and in a README part; step 6's wait removed; the REST scope reworded back; the no-REST paragraph removed; a `#` and an open-arrow `;` in a diagram message), weather (the weather service removed in each part, the source variable removed in the IPM part, "by default" removed in each part, the off switch changed to `=off`, the empty value reversed), ipm (the end before ready, the background step, what `IsReady()` prints, `passed` or `failed`, the clean instance after a failed step removed), superset (the chart's row limit changed, the dataset's no-requested-date branch dropped). Each mutant's reason names the check it targets; `mutant` fails on a sed error.

Verification run (all exit 0): wording-readme (45 PASS), `ci/readme.py check`, `ci/static-checks.sh` (45 PASS), superset-report, tableau-files, release-tree, readme, soft-goods-readme, shippable-readme, warehouse-readme, weather-defaults, static-checks tests, `ci/mcp-tests.sh` (PASS mcp: 158 tests), python-unit (1771 tests).

Footprint extensions: `mcp/src/lines.ts`, `docs/readme/09-online-demo.md`, `docs/readme/50-what-the-data-supports.md`, `ci/tests/wording-readme.test.sh`. No other README part was edited.

Moves to Story 30.1: as in Design Notes (the PRD 1.1 ratio and the candy-canes clause). No held file needed a grant.

Shared surfaces: the `docs/readme/` listing (two new parts: `ci/release-tree.sh` order, `ci/readme.py` folder scan, the whole-folder pass of `soft-goods-readme.test.sh`), `45-mcp.md`'s "six tools" count of 3 and its two blocks, the `CLIENT_NOT_GENERATED` constant (`mcp/test/canned-request.test.mjs` reads it by import). No runtime state changes; no throwaway stack is needed. Standing criterion: every test added or changed passes on a fresh environment, in either order.

### QA stage (2026-12-13)

Test added (QA): `mcp/test/canned-request.test.mjs`, one test, "line G names Python 3 and claims no single cause" (reads `CLIENT_NOT_GENERATED` by import: names Python 3 and `python3`, points at the generator's own message, no "This needs Python 3", no "only", "because", "missing" or "not installed"). `ci/mcp-tests.sh` now reports 159 tests (158 before). Every other AC already had a pinning check in `ci/tests/wording-readme.test.sh` (including the Mermaid diagram: no `;` or `#` in a message, the wait and the report present); no other file added.

One mutation per AC, each applied to the real file, observed red, and restored (tree identical to before, `git status --short` unchanged):
- mutation: AC 1 (IPM background step), `40-ipm.md` `IsReady()` replaced by "the check" → `wording-readme.test.sh` `FAIL ipm: 40-ipm.md lacks: IsReady()` (observed again by the code review, 2026-12-13)
- mutation: AC 2 (weather feed every 10 minutes), `10-install.md` "every 10 minutes" replaced by "often" → `wording-readme.test.sh` `FAIL weather: 10-install.md lacks: every 10 minutes by default` (observed again by the code review, 2026-12-13)
- mutation: AC 3 (Superset late rule), `15-superset.md` ", or delivered with no requested delivery date" removed → `wording-readme.test.sh` `FAIL superset: 15-superset.md lacks the no-requested-date case`
- mutation: AC 4 (MCP line G), `mcp/src/lines.ts` "; the message below says why" removed (the code review's wording) → `mcp/test/canned-request.test.mjs` "line G names Python 3 and claims no single cause" red, `node --test` exit 1 (and the in-test mutant `FAIL mcp: lines.ts line G lacks: the message below says why`)
- mutation: AC 5 (architecture all-or-nothing limit), `docs/architecture.md` "and that the product commits late" removed → `wording-readme.test.sh` `FAIL architecture: the paragraph that puts every row back lacks: commits late`
- mutation: AC 6 (online demo and the data part), `09-online-demo.md` "Refresh dashboard" replaced by "a button" → `wording-readme.test.sh` `FAIL demo: 09-online-demo.md lacks: Refresh dashboard`; `50-what-the-data-supports.md` "Humidity has no data behind it" replaced → `FAIL data: ... lacks: Humidity has no data behind it`
- mutation: AC 7 (whole tree green, pinned phrases kept), `40-ipm.md` sign-in sentence reduced to "sign in" → `ci/static-checks.sh` `FAIL docs/readme/40-ipm.md lacks: statement(sign in with the account ...)`

QA gates after the added test (each in its own call, all exit 0): `wording-readme.test.sh` (56 PASS), `ci/static-checks.sh` (45 PASS), `python3 -I ci/readme.py check` (PASS), `ci/mcp-tests.sh` (PASS mcp: 159 tests).

### Code review (2026-12-13)

Real-file mutations for the pins the review changed, each applied, observed red, and restored (`git status --short` and the `git diff` checksum identical to before):
- mutation: AC 3 (the supplier limit), `15-superset.md` ", at most ten of them" removed → `wording-readme.test.sh` `FAIL superset: 15-superset.md lacks: ranks the suppliers with the most late shipments, at most ten of them`
- mutation: AC 5 (what happens when OcuDocket cannot put every row back), `docs/architecture.md` the stop sentence reworded back to "If a row cannot be put back, OcuDocket accepts no further change" → `wording-readme.test.sh` `FAIL architecture: the paragraph that puts every row back lacks: If OcuDocket cannot put every row back, ...`
- mutation: AC 6 (the humidity point), `50-what-the-data-supports.md` "no humidity reading from inside the warehouse" → "no humidity readings" → `wording-readme.test.sh` `FAIL data: 50-what-the-data-supports.md lacks: no humidity reading from inside the warehouse`

Gates after the last patch (each in its own call, TMPDIR the session scratchpad, all exit 0): `wording-readme.test.sh` (85 PASS: 7 shipped checks, 78 mutants), `python3 -I ci/readme.py check` (0 FAIL), `ci/static-checks.sh` (45 PASS), superset-report (15 PASS), tableau-files (21), release-tree (24), readme (53), soft-goods-readme (22), shippable-readme (15), warehouse-readme (43), weather-defaults (10), static-checks tests (95), `ci/mcp-tests.sh` (PASS mcp: 159 tests), python-unit (1771 tests, no FAIL or ERROR).

## Auto Run Result

Status: done
Blocking condition: none

Summary: wording corrections in `10-install.md`, `40-ipm.md`, `15-superset.md`, `45-mcp.md`, `docs/architecture.md` and line G of `mcp/src/lines.ts`; two new parts; one new tier 1 test.

Files changed: `docs/readme/10-install.md` (weather feed paragraph), `docs/readme/40-ipm.md` (the background step, IsReady, weather), `docs/readme/15-superset.md` (late rule, ten suppliers), `docs/readme/45-mcp.md` (corrections a, b, c, e and line 3), `mcp/src/lines.ts` (line G), `docs/architecture.md` (steps 5 and 6, the three REST exceptions, the diagram), `docs/readme/09-online-demo.md` and `docs/readme/50-what-the-data-supports.md` (new), `ci/tests/wording-readme.test.sh` (new), this spec.

Review: patches applied 3 entries (architecture step 6 and diagram wait and report; the diagram's task label; test pins and 11 more mutants); deferred 1 (Superset dashboard text box, in `deferred:`); rejected 9 findings, each with its reason in the triage log.

Follow-up review recommended: true. Unverified risk: the reworded step 6 and diagram lines about the wait (`AwaitAction`) and the report (`Report`) were patched after the review layers ran and were not reviewed again.

Verification (after the last patch, all exit 0): wording-readme (56 PASS: 7 shipped checks, 49 mutants), `ci/readme.py check`, `ci/static-checks.sh` (45 PASS), superset-report, tableau-files, release-tree, readme, soft-goods-readme, shippable-readme, warehouse-readme, weather-defaults, static-checks tests, `ci/mcp-tests.sh` (PASS mcp: 158 tests), python-unit (1771 tests, no FAIL or ERROR).

Residual risks: the IPM claim that the weather source is read from the `zpm` session's environment is inferred from code, not run. Findings F1-F7 in Design Notes go to the lead.
