---
title: "Story 30.22: Apply the Planner's last release rulings: the log's figure lines, the lots page, the published contract and the install ceiling"
type: 'bugfix'
created: '2026-12-17'
status: 'done'
baseline_revision: 'a693d4b464f706626f65f7ea4e9fc5f4c60c4507'
baseline_commit: 'a693d4b464f706626f65f7ea4e9fc5f4c60c4507'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['oversized', 'multiple-goals']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Four Contest Planner rulings (the owner's delegate, all ADOPT) are not yet in the tree. (1) DW-838: `docs/details/52-lots.md` still reads as if the next-expiring command were on its page, but Story 30.19 moved the command to "The four tasks". (2) DW-839: the decision log shows a confirmed job's and a minimum-days change's figure twice. Their effect sentence already carries the same before and after. (3) DW-36 (partial): the README's absolute main-branch link to `contract/ocudocket-api.json` needs that bundle in the release tree, and no check refuses a release tree without it. `30-api.md:12` says the contract is "in this folder". (4) DW-835: install.sh's container wait of 3,860 s equals the code's timed waits with no margin. It counts the weather restart's stop update once, although that update waits for the lock and then for the stop, and it has no term for AfterInstall.Run's own production update.

**Approach:** (1) Place QA's approved wording word for word and pin it. (2) Render an entry's figure lines only when the entry names its decision, using the component's existing `decision()`. (3) `ci/release-tree.sh` already bundles the contract into the release tree, so add a refusal of a tree without a valid bundle to `ci/release-check.sh`. Change the README words, and name in Design Notes what Story 30.5 must still do. (4) Raise the default to 4,180 s = 300 + 2 x (60 + 80) x 5 + 2 x 240 + 80 + 2 x 600 + 600 + 120. The basis, the header, the AfterInstall doc, the architecture table and prose, and every pin follow. Red first throughout.

## Boundaries & Constraints

**Always:**
- Copy the approved texts word for word: QA's pointer sentence and "The `data` of its answer gives" (Story 30.19's spec, `### Review Findings`; scratch copy `<tmp>/claude-501/s/521833193175/scratchpad/e30-cr-30-19-qa-52-lots.md`), and "(OpenAPI 3.1) in this repository". Keep every other word of `52-lots.md` and `30-api.md`.
- Show each check or test failing before its fix. Every pin that quotes an old value (3860, 3,860, the 7-row table, the formula, the figure-line browser assertions, release-check fixtures) follows the new one.
- `docs/images/decision-log.png` is not changed. Its only entry is an Approve (a decision entry), and it renders exactly as now: the effect sentence, then the line "Value on order for covered parts: $415,894.50 → $72,437.00", then the by-line.
- `ci/tests/install-sh.test.sh` stays at most 1,000 lines (`ci/static-checks.sh` script limit; it is at 999). Edit lines in place.
- One throwaway stack at a time (`docker compose ls -a | grep ocd-epic-30` empty before you start one and when you return). `TMPDIR` and `OCD_STACK_ROOT` point at the scratchpad. Never `rm` a computed path (Rule 22).

**Never:**
- No new public sentence beyond the rulings' words and the table and header lines listed under Design Notes. No catalog (screen string) change. No change to the API: `/v1/log` keeps serving `figures` for every done entry.
- Do not edit `.gitignore`, `ci/static-checks.sh`, `.github/workflows/*` or the release procedure. Those are Story 30.5's (see Design Notes).
- Do not retake or touch any screenshot. Do not edit planning artifacts or `README.md`.
- No hosted run, no push. Do not use the dev slot for tests.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Decision entry (DW-839) | done entry, `decision` a uid, `figures` non-empty (an Approve) | one `.figures .figure` line per figure, shown "name: before → after" plus the hidden "from … to …" twin, between effect and by-line | — |
| Job entry (DW-839) | done Confirm entry, `decision` null, `figures` served (`log-0005`) | no `.figures` element. `.what` children are head, choice, effect, by, links | — |
| Minimum-days change (DW-839) | done Settings entry, `decision` null, `figures` served (`log-0006`) | no `.figures` element | — |
| Not-done entry | served with `figures: []`, `decision` null | no `.figures` (unchanged) | — |
| Release tree with bundle (DW-36) | tree holding `contract/ocudocket-api.json`, JSON, `openapi` starting "3.1", non-empty `paths` | release-check: no contract FAIL line | — |
| Release tree without bundle | no `contract/ocudocket-api.json` | `FAIL contract/ocudocket-api.json is missing`, exit 1. `release-tree.sh` on a web tree with no contract/ fails | one FAIL line |
| Broken bundle | file present but not JSON, or not OpenAPI 3.1 with paths | `FAIL contract/ocudocket-api.json is not an OpenAPI 3.1 document`, exit 1 | one FAIL line |
| Ceiling (DW-835) | AfterInstall ChangesWait 60, UpdateWait 80, WeatherStopWait 240, CommandWait 600, ListedWait 600, 5 starts, 2 commands, 1 Run update | needed = 4,180 s. The install.sh default is 4180. Header, AfterInstall doc and architecture.md say 4,180 s | a default below the model: install-sh.test.sh FAIL |

</intent-contract>

## Code Map

- `docs/details/52-lots.md:7-9` -- line 9 "Its `data` gives …" becomes QA's two paragraphs: `With the account of a local install, the command is under "[The four tasks](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)" in the README.`, then a blank line, then "The `data` of its answer gives the lot (…" with the rest of the line unchanged. Diff target: `diff docs/details/52-lots.md <tmp>/claude-501/s/521833193175/scratchpad/e30-cr-30-19-qa-52-lots.md` must print nothing after the edit.
- `docs/readme/30-api.md:12` -- "(OpenAPI 3.1) in this folder." → "(OpenAPI 3.1) in this repository." The link stays (pinned by `test_readme_required_parts.py:104,178`, `test_readme_layout.py:361`, `static-checks.sh:176`).
- `python/tests/test_readme_layout.py` (462 lines) -- `LayoutTest(CopyAndMutant, …)` with `self.edit/red/green`. QA's `check_lots_pointer` and its test are in `<tmp>/claude-501/s/521833193175/scratchpad/e30-cr-30-19-qa-test_readme_layout.py:310-323,507-512`. Reuse them, with `REPO` and `NEXT_EXPIRING` (line 88) already in the module. The folder constants `README` and `DETAILS` exist.
- `ci/tier2/lots.test.sh:290-299`, `python/tests/test_readme_lots.py:163` -- they find the ```text sentence block in 52-lots.md, which is unchanged. No edit.
- `web/src/app/log/log-entry.component.html:16` -- `@if (entry().figures.length > 0)` gates the figure block. `log-entry.component.ts:42-46` -- `decision()` is a uid only for a done entry that names one. Reuse it. Doc comment `:10-20` says the figure lines show "when it has any". Correct that.
- `src/OcuDocket/Api/Log.cls:40-63` -- (read only) a not-done entry is served with `figures: []` and `decision` null, and `decision` is a string only for a done entry. So "names its decision" equals "a decision entry" for every served entry. `Flow/Action.cls:135-141` EntryOf: Confirm and MinimumDays pass uid "" (no decision). Approve passes the uid.
- `web/src/app/log/log-entry-figures.spec.ts` (82 lines) -- 5 tests on the contract's `newest-first` example: `[0]` = Minimum days (`log-0006`, figures 1, decision null), `[1]` = Remove expired stock Confirm (`log-0005`, figures 1, decision null), `[2]` = shipping-rule decision (`decision: "shipping-rule__all"`, figures []), `[3]` = not-done. Tests 1-4 read figures from `[0]`/`[1]`. Re-base them on a decision entry.
- `web/src/app/log/decision-log.spec.ts:150` -- `const middle = data[index].figures.length > 0 ? ['figures'] : [];` must also require `data[index].decision !== null`.
- `web/browser/decision-log.spec.ts:386-420` -- two tests (light, dark) assert a figure line on every entry with served figures (the Confirm and the Settings change), then read the look (place, muted ink, hidden twin) on `withFigures[0]`. On the stack no decision entry serves figures (the staged Approve of `DECISION` = `zz-test-decision__zz-t02` serves `[]`, line 397). The header comment `:11-28` describes the log's three entries. `read()` at :91, `open()` at :146. Sibling for routing an API answer: `web/browser/task-check.spec.ts:144-148` (`page.route` + `route.fetch` + `route.fulfill`).
- `ci/release-tree.sh:62-64` -- (no edit) it already writes `<out>/contract/ocudocket-api.json` via `ci/contract.py bundle` when the tree holds `contract/common.json`, and it runs `ci/release-check.sh` only for a tree with `web/package.json` (:65-79).
- `ci/release-check.sh` (84 lines) -- one `fail` per finding. The screenshot loop `:74-81` is the sibling shape for the new contract check. Header bullets `:2-12`.
- `ci/tests/release-check.test.sh` -- `tree()` fixture `:30-44` (add a minimal bundle written at run time), `expect_pass`/`expect_fail` `:47-56`. Header `:2-13`.
- `ci/tests/release-tree.test.sh` -- r3 `:67-80` copies the contract sources (`contract.py`, `common.json`, `codes.json`, `status.json`, `ErrorWriter.cls`). r5 `:112-131`, the tree with `web/package.json`, has no contract/ and would now fail. Header `:2-9`.
- `ci/tests/web.test.sh:310-335` -- `rel_tree` (production `web/dist` + three PNGs) is run through `release-check.sh` and must pass. Add a bundle (`python3 "$root/ci/contract.py" bundle "$rel_tree/contract/ocudocket-api.json"`).
- `.gitignore:43`, `ci/static-checks.sh:92` -- (read only) the bundle is ignored in the working tree, and static check 3 requires `git check-ignore -q contract/ocudocket-api.json`. Checked in a scratch repo: once the file is tracked, `git check-ignore -q` exits 1 (it exits 0 only with `--no-index`).
- `install.sh:12,14-27,71,91` -- `max_wait=$(secs_of OCUDOCKET_INSTALL_WAIT 3860)` and the header: the exit sentence, the "The 3860 s are …" sum paragraph with the formula `300 + 2 x (60 + 80) x 5 + 240 + 2 x 600 + 600 + 120.`, the no-margin paragraph (24-27), and the override list (71). Keep the measured-basis paragraph (28-36) unchanged.
- `src/OcuDocket/Ops/AfterInstall.cls:22-34` -- UpdateWait doc (26-28 says the weather stop update is "more than its terms count; install.sh's header says where its sum holds that") and WeatherStopWait. Only doc lines change, no parameter value. `Run()` `:93-115`: four starts, then `..UpdateProduction(.report)` (`:109`, the only `..UpdateProduction(` call), commands, WaitListed, StartWeather. All of these fall between the first item start and the capture request.
- `ci/tests/install-sh.test.sh:47-53` (header model), `:697-727` (ceiling: `needed=$((300 + 2 * (changes_wait + update_wait) * item_starts + weather_stop_wait + command_wait * install_commands + listed_wait + 120))`), `:741-757` (`hdr_terms` holds the header formula string).
- `ci/tests/tested-on.test.sh:14-15` (header), `:290-311` (regex for the 8-number formula, `terms` of 6), `:325-329` (7 rows), `:345-355` (`want` rows, "four rows together"), `:376-385` ("The installer's whole wait is"), `:486` (mutant `OCUDOCKET_INSTALL_WAIT 3860`).
- `docs/architecture.md:102-114` -- "## Install time": the prose "one measured cell covers the four rows from the second to the fifth", the 7-row table, "The installer's whole wait is 3,860 s."
- `ci/install-tier/log.sh:1-40,57-110` -- the `--log` case: it builds a stack from a release tree, stages `ApproveFlowTest.Stage(3, 1)` with steps "0 1 2a", and runs `web/browser/decision-log.spec.ts` (then pack-list, no-outcome, full-plan).

## Tasks & Acceptance

**Execution (red first: write each test change, run it, record the FAIL, then fix):**
1. `python/tests/test_readme_layout.py` -- add QA's `LOTS_POINTER` and `check_lots_pointer`, word for word from the scratch copy. Add `check_api_words(root)`: `30-api.md` holds "(OpenAPI 3.1) in this repository." and not "in this folder". Add `test_l_the_lots_page_and_the_api_part_say_where_things_are`: green on both, plus QA's three `red` mutants and one that puts back "in this folder". -- DW-838, DW-36. Run it red.
2. `docs/details/52-lots.md`, `docs/readme/30-api.md` -- make the two text edits (Code Map). -- DW-838, DW-36.
3. `web/src/app/log/log-entry-figures.spec.ts` -- add `decisionEntry(figures)`: newest-first `[2]` (done, `decision: "shipping-rule__all"`) given the figures. Add DW-839 tests: `[1]` (the Confirm, figures served) shows no `.figures`, no `.shown`/`.spoken`, and `.what` children `['head','choice','effect','by','links']`. The same for `[0]` (the minimum-days change). The decision entry with `[1]`'s figures shows "Expired stock: 8 lots → 1 lot" and its spoken twin. Re-base the existing tests 1-4 on `decisionEntry(...)` with the same expected lines. Update the file header. Run it red (the two DW-839 tests fail). -- DW-839.
4. `web/src/app/log/log-entry.component.html` -- gate the block with `@if (decision() && entry().figures.length > 0)`. `log-entry.component.ts` -- the doc comment says the figure lines show for an entry that names its decision. -- DW-839.
5. `web/src/app/log/decision-log.spec.ts:150` -- `middle` also requires `decision !== null`. -- DW-839 (shared surface).
6. `web/browser/decision-log.spec.ts` -- in the two figure-line tests: assert at least two served entries with figures and `decision` null (the Confirm and the Settings change), and that each shows no `.figures`. The per-entry loop expects figure lines only for an entry whose `decision` is a string. For the look checks (place, muted ink, hidden twin), route `**/ocudocket/api/v1/log` (sibling `task-check.spec.ts:144`): fetch the real answer and give the `DECISION` entry the Confirm entry's served figures. Reopen `#/log`, then read the look on that decision row, with the same assertions as today. Update the comments at `:11-28` and `:386-389`. -- DW-839 (Rule 3 real-runtime evidence).
7. `ci/tests/release-check.test.sh` -- `tree()` writes a minimal bundle at run time (`{"openapi":"3.1.0","paths":{"/v1/status":{}}}` to `contract/ocudocket-api.json`). Add `expect_fail` cases: bundle removed → "contract/ocudocket-api.json is missing". Not JSON → "contract/ocudocket-api.json is not an OpenAPI 3.1 document". `openapi` "3.0.0" → same text. Update the header. Run it red. -- DW-36.
8. `ci/tests/release-tree.test.sh` -- r5 gets r3's contract sources. Reuse r3's copy lines through a small helper, not a second copy. Assert `out6/contract/ocudocket-api.json` exists. Add a case: a web tree with no contract/ (r5 without the contract) fails the release tree with the FAIL line naming `contract/ocudocket-api.json`. Update the header. Run it red. -- DW-36.
9. `ci/release-check.sh` -- after the screenshot loop: missing → `fail "contract/ocudocket-api.json is missing"`. Present but not a JSON object with `openapi` starting "3.1" and a non-empty `paths` object (checked with `python3 -I -c`) → `fail "contract/ocudocket-api.json is not an OpenAPI 3.1 document"`. Add a header bullet. -- DW-36.
10. `ci/tests/web.test.sh:310-320` -- `rel_tree` gets a real bundle from `ci/contract.py bundle`. -- DW-36 (shared surface).
11. `ci/tests/install-sh.test.sh` -- model: `needed = 300 + 2*(changes_wait+update_wait)*item_starts + 2*weather_stop_wait + update_wait*run_updates + command_wait*install_commands + listed_wait + 120`, where `run_updates` = `grep -c '\.\.UpdateProduction('` in AfterInstall.cls, folded into an existing line. The pass and fail messages name the new terms. `hdr_terms`' formula becomes `300 + 2 x ($changes_wait + $update_wait) x $item_starts + 2 x $weather_stop_wait + $((update_wait * run_updates)) + $install_commands x $command_wait + $listed_wait + 120.`. Header model `:47-53` reworded in place. At most 1,000 lines. Run it red (3860 < 4180, and the header formula is missing). -- DW-835.
12. `ci/tests/tested-on.test.sh` -- the regex reads the 9-number formula `a + 2 x (b + u) x c + 2 x d + r + 2 x e + f + g.`. `terms = [a, 2(b+u)c, 2d, r, 2e, f, g]`. 8 table rows. `want` rows: package load. Starts with "%d s for these five rows together". "weather item's stop, 2 x %d s" bound 2d. "own production update" bound r, "(above)". Commands, listed, capture, total. The header `:14-15` follows. Mutant `:486` → `OCUDOCKET_INSTALL_WAIT 4180` / `4181`. Add mutant "a changed weather stop bound" (`| 480 s |` → `| 240 s |`, expecting "the bound is"). Run it red. -- DW-835.
13. `install.sh` -- default `4180` (line 91, header lines 12, 71). The sum paragraph says "The 4180 s are …", with the weather stop counted as "2 x 240 s for the weather item's stop (AfterInstall WeatherStopWait: its production update waits that long for the lock on the active production and again for the stop of a job in the middle of an attempt)" and "80 s for AfterInstall's own production update after the reconciler start (AfterInstall UpdateWait)". The formula ends `300 + 2 x (60 + 80) x 5 + 2 x 240 + 80 + 2 x 600 + 600 + 120.`. Replace the no-margin paragraph with: "The sum covers every timed wait of the code, with time to spare (inference, read from the code): a restart's two production updates make no check for a needed update, so each restart but the weather item's leaves about 60 s of its 280 s unused and the weather item's restart about 80 s of its 760 s, the runtime lock of its stop update (up to 30 s) included." The measured-basis paragraph is unchanged. -- DW-835.
14. `src/OcuDocket/Ops/AfterInstall.cls:26-28` -- doc only: install.sh counts the weather item's stop update as 2 x WeatherStopWait, and counts one UpdateWait more for Run's own production update. No parameter changes. -- DW-835.
15. `docs/architecture.md:102-114` -- the prose says "covers the five rows from the second to the sixth". The table has 8 rows: package load 300 s | Five item starts, 2 x (60 s + 80 s) each, 1,400 s, "28 s for these five rows together" / "29 s together" | "The weather item's stop, 2 x 240 s", 480 s, (above) | "The installer's own production update", 80 s, (above) | Two install-time commands 1,200 s | the listed wait 600 s | capture 120 s, 11 s / 15 s | All the installer's waits, 4,180 s, 126 s / 130 s. "The installer's whole wait is 4,180 s." Nothing else changes. -- DW-835.

**Acceptance Criteria:**
- Given the edited `52-lots.md`, when it is compared with QA's scratch copy, then they are identical, and `test_l` is green on the tree and red on each mutant (pointer removed, "Its `data` gives" restored, the command gone from `07-four-tasks.md`).
- Given `30-api.md`, when the README is assembled, then it says "(OpenAPI 3.1) in this repository." with the absolute main-branch contract link, and `test_l` is red when "in this folder" is put back.
- Given the log screen on a stack, when the Confirm and the minimum-days change are logged (both served with figures), then neither shows a figure line, and a decision entry with figures shows its lines with the muted ink and the hidden twin (`web/browser/decision-log.spec.ts`, both schemes). `docs/images/decision-log.png` is byte-identical (`git diff --stat docs/images` is empty).
- Given a release tree assembled by `ci/release-tree.sh` from this repository, when it is checked, then it holds a parsable `contract/ocudocket-api.json` (OpenAPI 3.1). A tree without it is refused by `ci/release-check.sh` with one FAIL line, and so is the `release-tree.sh` run that produced it.
- Given AfterInstall's parameters, when `ci/tests/install-sh.test.sh` and `ci/tests/tested-on.test.sh` run, then both pass with the default at 4180, and both fail with it at 3860. The header formula, the AfterInstall doc, the 8-row table and "The installer's whole wait is 4,180 s." agree.

### Review Findings

Code review 1 (2026-12-17, full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 22 raw findings, 6 entries after grouping (medium 1, low 5), 11 rejected.

- [x] [Review][Patch] (medium, fix-risk low: test data only, in-story) The two jsdom ENTRIES list tests cannot see a figure line. In the contract's `newest-first` example the only decision entry (`[2]`) has `figures: []`, so `middle` and `shownFigures` are always empty, and the "shows each of its served figures" half of their titles is never exercised (the `@if (false)` mutation left them green). Feed them a copy of the example whose decision entry carries `[1]`'s figures, and correct the layout test's stale title [web/src/app/log/decision-log.spec.ts:143-170]
- [x] [Review][Patch] (low, fix-risk low: comment only) The browser comment says the routed Approve gets the Confirm's figures, but `given = jobs[0].figures` and the log is newest first, so it gets the minimum-days change's figures. The look checks are the same either way: correct the comment to say what the code does [web/browser/decision-log.spec.ts:390-392]
- [x] [Review][Patch] (low, fix-risk low: title only) The browser figure-line test's title still claims "an entry with no figure" shows none, but the routed answer's three entries all carry figures, so no such entry is on the page. Drop that clause [web/browser/decision-log.spec.ts:395]
- [x] [Review][Patch] (low, fix-risk low: Rule 14) QA's screenshot test writes the arrow as a literal non-ASCII byte. Use `→` as the file's other tests do [web/src/app/log/log-entry-figures.spec.ts:122]
- [x] [Review][Patch] (low, fix-risk low: doc lines only) The UpdateWait doc now reads as a 30 s shortfall: the weather stop update takes up to 30 + 2 x WeatherStopWait seconds and "install.sh counts that update as 2 x WeatherStopWait", with no word that the runtime lock's 30 s fall inside the restart's own UpdateWait for that update [src/OcuDocket/Ops/AfterInstall.cls:26-28]
- [x] [Review][Defer] (low, fix-risk low) `ci/release-check.sh` passes a bundle whose `openapi` is a JSON number, because `str()` turns 3.1 into "3.1" [ci/release-check.sh:90]. Deferred as DW-849 `wontfix-theoretical`: the bundle comes only from `ci/contract.py bundle`, which copies common.json's string "3.1.0". It becomes real if common.json's `openapi` is ever written as a number.

Rejected:
- (false) verification-gap: AC 3's browser test has no `mutation:` line. AC 3's pinning test is the jsdom pair in `log-entry-figures.spec.ts`, and its mutations are recorded (gate restored, `@if (false)`, inverted). The browser test is the Rule 3 runtime evidence, not the pin.
- (low) verification-gap: "the AfterInstall doc agrees" (AC 5) has no test. The spec records those doc lines as unpinned by design (comment text only), `install-sh.test.sh` is at 999 of 1,000 lines, and AC 5's pinning tests have mutation lines.
- (low) verification-gap: the browser figure-line tests need state made by earlier serial tests. That is unchanged from Story 30.19 and accepted under DW-841 (reopen only if the test fails run alone in CI). It fails loudly at `jobs.length >= 2`, never falsely green.
- (false) verification-gap: the `out6` bundle check reads an earlier case's output. A missing file makes the check print FAIL. It is never silently green.
- (false) blind-hunter + verification-gap + acceptance-auditor: QA's screenshot test is not committed. The QA and review stages may not commit. The lead commits the QA file with this review's patches, and this prompt lists it as QA's uncommitted change.
- (low) blind-hunter + verification-gap: `full-plan.spec.ts:546-557` could check a real, unrouted stop-buying Approve with figures and a Confirm without them. The routed answer keeps the real Approve entry's `decision` and `result` and replaces only its `figures`, so the gate runs on the served shape. The assertions would need a throwaway-stack run of the `--log` case, which this review does not start. The earlier triage's reason ("no staged decision serves figures") holds for decision-log.spec.ts's stack only.
- (false) blind-hunter: QA's test title overclaims "the text of the committed screenshot". The test feeds that text and checks how it is rendered, and claims nothing about a stale screenshot. The overlap of "a decision entry shows the figures a job entry is served" with the spoken-line test does no harm.
- (low) blind-hunter: the browser test's extra `jobs` loop repeats the per-entry `toHaveCount(0)`. It only adds a named message, with no harm.
- (reject: the fix edits the spec under review) blind-hunter: the Verification record's "Not run here (the parent runs them)" line and the Auto Run Result disagree. Both are true of their authors: the handoff did not run them, and the parent did.
- (false) edge-case-hunter: the routed answer copies `content-encoding` onto a decoded body. The `--log` run passed with this route against the stack recipe (rc 0, decision-log.spec.ts PASS), so the stack's answer decodes.
- (low, spec-bound) acceptance-auditor: install.sh's measured-basis paragraph lists what the measured span holds without Run's own production update, while architecture.md now counts five rows. Task 13 keeps that paragraph unchanged, and the sentence is incomplete, not false.

## Spec Change Log

## Review Triage Log

### 2026-12-17 - Review pass
- verdicts: 26 findings - high 0, medium 1, low 12, false 13, maybe-false 0
- findings:
  - `[false]` `[reject]` Blind: figure gate `decision()` differs from "names its decision" for a not-done entry - `Api/Log.cls` serves `decision` only for a done entry and a not-done entry has `figures: []`; Decided in-stage (1).
  - `[low]` `[reject]` Blind: no real-runtime check of a real decision entry with figures - Decided in-stage (2): no staged decision serves figures; the routed answer is by design.
  - `[low]` `[reject]` Blind: release-check hides python3's failure reason - a missing interpreter is not reachable on the release job and the fix adds a branch.
  - `[low]` `[reject]` Blind: `run_updates` counts lines of the whole class - Decided in-stage (4) fixes the count as `..UpdateProduction(` calls; today 1, and a comment mention would only over-count (the safe side).
  - `[false]` `[reject]` Blind: two assignments on one line in install-sh.test.sh - the script limit (999 of 1,000 lines) requires folding into an existing line, per Task 11.
  - `[low]` `[reject]` Blind: the 4,180 s is a model, not a measurement - architecture.md calls the column a bound and the run one measurement; no sentence claims otherwise.
  - `[false]` `[reject]` Blind: the lots pointer link has no anchor - the sentence is the Planner's approved text, placed word for word.
  - `[false]` `[reject]` Blind: the contract check runs only for web trees - Decided in-stage (3); the real release tree has web/.
  - `[low]` `[reject]` Blind: `python3 -c` without `-I` in release-tree.test.sh:144 - same form as its sibling at :85; it reads the test's own output.
  - `[false]` `[reject]` Edge: gate versus spec expressions differ for a not-done entry with a uid - same root as the first Blind finding.
  - `[false]` `[reject]` Edge: the route regex ends in `$`, so a query string escapes it - the generated client calls /v1/log with no query, and a miss fails loudly on the look checks.
  - `[low]` `[reject]` Edge: no decision entry with empty figures in the browser run - the jsdom decision-entry tests cover figures `[]`; a second routed entry adds complexity.
  - `[low]` `[reject]` Edge: grep -c counts lines, not calls - same root as the Blind `run_updates` finding.
  - `[low]` `[reject]` Edge: the count covers the whole class, not Run - same root as the Blind `run_updates` finding.
  - `[false]` `[reject]` Edge: python3 missing is reported as a bad bundle - same as the Blind release-check finding.
  - `[false]` `[reject]` Edge: non-web trees skip the bundle check - same as the Blind web-tree finding; Decided in-stage (3).
  - `[low]` `[patch]` Edge: the browser comment says "real, unrouted answer's entries" for routed data - comment reworded to say those entries reach the page as the real answer served them; applied.
  - `[medium]` `[patch]` Verification-gap: no recorded mutation for the out6 bundle assertion, a second `..UpdateProduction(` in Run, and the 80 s architecture row - the three mutations were applied, observed red and restored; lines recorded under Verification.
  - `[low]` `[reject]` Verification-gap: the browser look checks have not run - they run in the committed `--log` case, once; the gate's pinning test is the jsdom pair with a recorded mutation.
  - `[low]` `[reject]` Verification-gap: the ENTRIES tests lost a positive observation - `log-entry-figures.spec.ts` observes the shown line, and the ENTRIES test keeps its negative observation on the example's job entries.
  - `[false]` `[reject]` Verification-gap: `toHaveText([])` passes with no element - the `toHaveCount(0)` line on the same locator makes the claim falsifiable.
  - `[false]` `[reject]` Verification-gap: the gate is written three ways and no test has a not-done entry with a uid - the API never serves that combination; same as the first Blind finding.
  - `[low]` `[reject]` Verification-gap: `startswith("3.1")` accepts "3.10" - no OpenAPI 3.10 exists; ci/contract.py writes 3.1.0.
  - `[false]` `[reject]` Intent: the browser run fabricates the decision entry's figures - Decided in-stage (2): no staged decision serves figures.
  - `[false]` `[reject]` Intent: the contract refusal applies through the web-tree path - Decided in-stage (3).
  - `[false]` `[reject]` Intent: the ceiling tests are source arithmetic, not measured time - the measured runs are unchanged by design, and the model reads each term from the code.


## Design Notes

**Governing ADs:** AD-14 (one contract, "bundled for publication": the release tree carries the bundle). AD-15 (the server writes every figure: the screen only shows or hides served lines, and it never parses the effect sentence). AD-17 (install.sh holds no install logic, only its wait). AD-18 (the release tree carries what the build branch does not; release-check guards it). AD-22 and AD-23 (tier 1 hermetic tests; one throwaway stack per lane for the browser run). AD-14's S-2 line (a later step never changes a shipped surface) is about build steps. This is the Planner's ruling on a shipped defect, recorded in the epic context, so it is no conflict. Rule 21: the dev slot is not used. AfterInstall.cls changes in doc lines only, and the `--log` run's install compiles it.

**Integration ACs:** no service, module or shared component is introduced. Consumes: `/v1/log` as served (`Api/Log.cls`), `ci/contract.py bundle`, AfterInstall's parameters. Consumed-by: Story 30.5's release run (the release-tree job runs `release-check.sh` on the real tree, every install job installs with the 4180 s default, and the `--log` case runs the browser spec), and the README's contract link once main is published.

**Rule 2 (extend):** the contract check extends `release-check.sh`'s screenshot check (same `fail` shape). `release-tree.test.sh` reuses r3's contract copy lines through one helper. `check_lots_pointer` is QA's function, reused verbatim. The browser routing follows `task-check.spec.ts:144`. The template reuses the component's existing `decision()`, not a second rule.

**Decided in-stage:**
- (1) "Names its decision" is the rule for DW-839. QA recommended it, and it equals "decision entry" for every served entry: `Api/Log.cls` serves `decision` only for a done entry, a not-done entry has no figures, and Confirm and MinimumDays log no decision.
- (2) The browser look checks keep running through a routed `/v1/log` answer. No staged decision serves figures, and staging one is a larger change than this story allows before the feature freeze. The DW-839 negative assertions run on the real, unrouted answer.
- (3) The new contract check sits in `release-check.sh`, not as a separate `release-tree.sh` exit, because `release-tree.sh` already runs it for every tree that carries the screen (the real tree), and its tests already hold fixture trees. A tree with no `web/` (test fixtures only) is still not checked.
- (4) The new architecture table has 8 rows, so that each counted wait is its own row, not folded into a label. The formula's Run term is counted from `..UpdateProduction(` calls, so a second update in Run fails the ceiling test the way a new item start does.
- (5) The browser spec is run once, through the committed `--log` case (the recipe that runs it in CI), and not by hand.

**DW-36: what Story 30.5 must still do (for the lead):**
- (a) When main is published from the release tree, `contract/ocudocket-api.json` must be committed, although the tree's own `.gitignore:43` ignores it, as `web/dist/` (`.gitignore:34`) is. That means `git add -f contract/ocudocket-api.json` in the release step, or a main whose `.gitignore` drops those lines.
- (b) On a main that tracks the bundle, `ci/static-checks.sh` section 3 (`:92`) fails ("not ignored: contract/ocudocket-api.json"). `git check-ignore -q` does not report a tracked path, which was checked in a scratch repo: exit 1 tracked, exit 0 with `--no-index`. Lines 95-96 fail the same way for a tracked `web/dist`. `ci.yml` runs static checks on a push to main, so 30.5 decides how main's CI treats the published build outputs.
- (c) After the release lands on main and the repo is public, 30.5 confirms that https://github.com/jbrandtmse/OcuDocket/blob/main/contract/ocudocket-api.json resolves. This is already in its list of absolute-link checks.

**New ceiling and terms (DW-835):** 4,180 s = package load 300 + five starts 2 x (ChangesWait 60 + UpdateWait 80) x 5 = 1,400 + weather stop 2 x WeatherStopWait 240 = 480 + Run's own production update UpdateWait 80 + two commands 2 x CommandWait 600 = 1,200 + ListedWait 600 + capture restart 120. This is 69 min 40 s, against 3,860 s before. Worst cases read from the code (inference; Story 30.20's review): the weather restart is 2 x (60 + 1) + (30 + 240 + 240) + 50 = 682 s, against 760 s counted. Each other restart is about 222 s, against 280 s. The Run update is at most 80 s, against 80 s. That leaves about 310 s in all. The measured runs are unchanged: 126 s and 130 s of installer waits on hosted run 49778391326.

**Public text (veto-window items, each the rulings' words or a line the ruling says must follow):**
- `docs/details/52-lots.md`: `With the account of a local install, the command is under "[The four tasks](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)" in the README.` and "The `data` of its answer gives" (approved, DW-838). The command is in `docs/readme/07-four-tasks.md`'s `api-next-expiring` block.
- `docs/readme/30-api.md:12`: "(OpenAPI 3.1) in this repository." (the ruling's words).
- `docs/architecture.md`: "covers the five rows from the second to the sixth". Row labels "The weather item's stop, 2 x 240 s" (480 s) and "The installer's own production update" (80 s). "28 s for these five rows together". "4,180 s" twice. Evidence: install.sh's formula, AfterInstall's parameters, and `Run()` `:109` (UpdateProduction between the first start and the capture).
- `install.sh` header: the rewritten sum and margin sentences in Task 13 (comments, public in the repo). `AfterInstall.cls` doc lines. No screen text, catalog or README sentence beyond those above.

**Ledger inbox:** DW-835: Tasks 11-15. DW-838: Tasks 1-2. DW-839: Tasks 3-6. DW-36 (Story 30.5's entry; this story does its tree-and-check part): Tasks 1-2 and 7-10, plus the list above.

**Footprint extensions (for the lead):** `install.sh` is on common.md's shared-file list. The ruling names its edit, and `held-files.txt` is empty, so it is edited here and reported, as Story 30.20 did. Also: `src/OcuDocket/Ops/AfterInstall.cls` (doc), `ci/release-check.sh`, `ci/tests/release-check.test.sh`, `ci/tests/release-tree.test.sh`, `ci/tests/web.test.sh`, `ci/tests/install-sh.test.sh`, `ci/tests/tested-on.test.sh`, `docs/architecture.md`, `docs/details/52-lots.md`, `docs/readme/30-api.md`, `python/tests/test_readme_layout.py`, `web/src/app/log/log-entry.component.html`, `log-entry.component.ts`, `log-entry-figures.spec.ts`, `decision-log.spec.ts`, `web/browser/decision-log.spec.ts`.

## Verification

`S=<tmp>/claude-501/s/521833193175/scratchpad`. Every file you create starts with `e30-22`. Export `TMPDIR=$S` for `ci/` scripts. Run Python tests from `python/` as `python3 -B -m unittest …` (not `-I`). One command per tool call, `timeout: 600000`. A run that goes past about 180 s moves to the background: wait for its notice, and never start a second stateful run. Never `rm` a computed path. Restore mutations with `cp` from a scratchpad copy, then check `git status --short`.

**Red first (once, before each fix; record each FAIL line in this section):** Tasks 1, 3, 7, 8, 11 and 12 are run before Tasks 2, 4, 9, 13-15. Expected: `test_l` FAIL ("does not say", "in this folder"). The two DW-839 jsdom tests FAIL (a `.figures` element found). release-check.test.sh FAILs on the three new contract cases (rc 0). release-tree.test.sh FAILs on "a web tree with no contract/ fails" (it assembles). install-sh.test.sh FAILs "wait ceiling: install.sh waits 3860 s … need 4180 s" and the header-terms line. tested-on.test.sh FAILs "the real tree" (no 9-number formula, 7 rows).

**Commands:**
- `cd web && npx ng test --watch=false --include='src/app/log/*.spec.ts'` (loop) -- all pass. Record the count.
- `cd web && npm run lint` (loop) -- OK.
- `cd python && python3 -B -m unittest tests.test_readme_layout tests.test_readme_whole_entry tests.test_readme_required_parts tests.test_readme_lots tests.test_readme_lots_calendar_ends` (loop) -- OK.
- `python3 ci/readme.py check` (loop) -- PASS, with the figure and definition counts equal to HEAD's (record both).
- `bash ci/tests/wording-readme.test.sh`, `bash ci/tests/readme.test.sh`, `bash ci/tests/release-tree.test.sh`, `bash ci/tests/release-check.test.sh`, `bash ci/tests/install-sh.test.sh`, `bash ci/tests/tested-on.test.sh` (loop, one per call) -- every line PASS. `wc -l ci/tests/install-sh.test.sh` ≤ 1000.
- `diff docs/details/52-lots.md $S/e30-cr-30-19-qa-52-lots.md` and `git diff --stat docs/images` (loop) -- both print nothing.
- `bash ci/tests/web.test.sh > $S/e30-22-web.log 2>&1; echo rc=$?` (once) -- rc=0 (its `rel_tree` passes release-check with the bundle).
- `bash ci/tests/python-unit.test.sh > $S/e30-22-py.log 2>&1; grep -E 'FAIL:|ERROR:' $S/e30-22-py.log` (once) -- nothing.
- `bash ci/static-checks.sh` (once) -- exit 0 (the script limit holds for install-sh.test.sh).
- The `--log` run (once, ONE throwaway stack, after `docker compose ls -a | grep ocd-epic-30` prints nothing). (1) `tree=$(GIT_INDEX_FILE=$S/e30-22-index sh -c 'git read-tree HEAD && git add -A && git write-tree')`. (2) `TMPDIR=$S bash ci/release-tree.sh $S/e30-22-tree --ref $tree > $S/e30-22-tree.log 2>&1; echo rc=$?`: rc=0, `release-check: ok`, and `$S/e30-22-tree/contract/ocudocket-api.json` present. This is the real-tree DW-36 evidence. (3) `TMPDIR=$S OCD_STACK_ROOT=$S bash ci/install-tier.sh --tree $S/e30-22-tree --log --down > $S/e30-22-log.log 2>&1; echo rc=$?`. Expected: the decision-log spec line PASS, with both figure-line tests passing. The other lines are recorded, and a red there is reported, never waived. Afterwards `docker compose ls -a | grep ocd-epic-30` prints nothing.
- `bash ci/tests/static-checks.test.sh > $S/e30-22-static-test.log 2>&1; echo rc=$?` (once, last; 15 to 30 minutes) -- rc=0.

**Shared surfaces:** the log entry's figure block (`log-entry-figures.spec.ts`, `decision-log.spec.ts` jsdom, `web/browser/decision-log.spec.ts`). release-check's required files and FAIL lines (fixtures in `release-check.test.sh`, `release-tree.test.sh` r5, `web.test.sh` `rel_tree`). install.sh's default and header formula (`install-sh.test.sh`, `tested-on.test.sh`). The Install time table's row count, 7 → 8 (`tested-on.test.sh`). `test_readme_layout`'s test count, +1. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19), one per AC. Apply each, observe red, restore by `cp`, confirm `git status --short` unchanged, and record the line here:**
- DW-838: delete the pointer line from `52-lots.md` → `test_l` red ("does not say").
- 30-api words: put back "in this folder" → `test_l` red.
- DW-839: template gate back to `entry().figures.length > 0` → the two DW-839 jsdom tests red. Gate `@if (false)` → the decision-entry test red.
- DW-36: `release-check.sh` without the contract check → the `release-check.test.sh` missing-bundle case and the `release-tree.test.sh` no-contract case red.
- DW-835: `install.sh` default 3860 → `install-sh.test.sh` ceiling FAIL and `tested-on.test.sh` real-tree FAIL. architecture.md weather bound 480 → 240 → `tested-on.test.sh` real-tree FAIL ("the bound is").

**Verification record (Story 30.22 implementation):**

Red first (each run before its fix):
- Task 1: `python3 -B -m unittest tests.test_readme_layout` FAIL (1 of 13): `test_l_the_lots_page_and_the_api_part_say_where_things_are`, first line "52-lots.md: it does not say the command is under The four tasks in the README" and "52-lots.md: 'Its `data` gives' has no command on the page to refer to".
- Task 3: `ng test --include='src/app/log/log-entry-figures.spec.ts'` FAIL (2 failed, 6 passed of 8): "FIGURES: a job entry (the Confirm) is served figures and shows no figure line, its effect sentence carrying them" and "FIGURES: a minimum-days change is served figures and shows no figure line".
- Task 7: release-check.test.sh FAIL (4, rc 0, the tree passed): "FAIL no contract bundle: rc 0, wanted exactly one FAIL with 'contract/ocudocket-api.json is missing': release-check: ok", the same for "a contract bundle that is not JSON", "... that is OpenAPI 3.0" and "... with no paths" (the last is a fourth case beyond the three listed).
- Task 8: release-tree.test.sh FAIL (1): "FAIL a web tree with no contract/ still assembles: release-check: ok".
- Task 11: install-sh.test.sh FAIL (2 of 72): "FAIL wait ceiling: install.sh waits 3860 s by default, but the installer's own waits need 4180 s (300 + 2 x (60 + 80) x 5 + 2 x WeatherStopWait 240 + UpdateWait 80 x 1 + 600 x 2 + 600 + 120) ..." and "FAIL install.sh's header or the ChangesWait doc states a wait that is not the code's (... AfterInstall's terms not in the header: '300 + 2 x (60 + 80) x 5 + 2 x 240 + 80 + 2 x 600 + 600 + 120.' )".
- Task 12: tested-on.test.sh FAIL: "FAIL the tree does not pass: FAIL install.sh does not give the sum of its waits in its header;FAIL the Install time table has 7 rows, not 8;" (and ten mutants red for that reason).

Loop commands after the fixes:
- `ng test --include='src/app/log/*.spec.ts'`: 7 files, 82 tests passed. `npm run lint`: OK.
- `python3 -B -m unittest` on the five readme modules: Ran 54 tests, OK (`test_readme_layout`: 13, with `test_l_...` added). `python3 ci/readme.py check`: PASS, 0 figures and 0 definitions, 242 skipped; the diff of `docs/` adds or removes no `expected:` or `definition:` marker, so the counts are HEAD's.
- wording-readme.test.sh 97 PASS, 0 FAIL. readme.test.sh 65 PASS, 0 FAIL. release-tree.test.sh 26 PASS, 0 FAIL. release-check.test.sh 38 PASS, 0 FAIL. install-sh.test.sh 72 PASS, 0 FAIL (999 lines). tested-on.test.sh 44 PASS, 0 FAIL.
- `diff docs/details/52-lots.md` against the scratch copy prints nothing. `git diff --stat docs/images` is empty.
- Not run here (the parent runs them): web.test.sh, python-unit.test.sh, static-checks.sh, the `--log` run (it runs `web/browser/decision-log.spec.ts`, whose routed look checks have been parsed by `playwright test --list` but never executed), static-checks.test.sh. The web.test.sh `rel_tree` bundle line was checked on its own: `python3 ci/contract.py bundle <file>` writes an OpenAPI 3.1 file with 21 paths.

mutation: DW-838, the pointer line deleted from `docs/details/52-lots.md` -> `test_l` red ("52-lots.md: it does not say the command is under The four tasks in the README"); restored by cp, `git status --short` as before.
mutation: 30-api words, "in this repository." put back to "in this folder." -> `test_l` red ("30-api.md: 'in this folder' says the contract is beside the README ..."); restored by cp, status as before.
mutation: DW-839, template gate back to `@if (entry().figures.length > 0)` -> 4 jsdom tests red (the job entry and minimum-days tests of `log-entry-figures.spec.ts`, and two ENTRIES tests of `decision-log.spec.ts`); restored by cp.
mutation: DW-839, gate `@if (false)` -> 5 jsdom tests red (every decision-entry figure test of `log-entry-figures.spec.ts`); restored by cp, status as before.
mutation: DW-36, the contract check cut out of `ci/release-check.sh` -> release-check.test.sh red on the four contract cases and release-tree.test.sh red on "a web tree with no contract/ still assembles"; restored by cp, status as before.
mutation: DW-835, `install.sh` default 4180 -> 3860 -> install-sh.test.sh red (the ceiling line and the header line) and tested-on.test.sh red ("install.sh's default wait 3860 is not the sum of its terms 4180"); restored by cp, status as before.
mutation: DW-835, `docs/architecture.md` weather bound 480 s -> 240 s -> tested-on.test.sh red ("row 3 of the Install time table: the bound is 240 s, install.sh's term is 480 s"); restored by cp, status as before.

mutation: DW-36, the bundling call cut from `ci/release-tree.sh` (line 63 commented out) -> release-tree.test.sh red on "the release tree has no parsable contract/ocudocket-api.json", "a broken contract still assembles a tree", "a tree with web/package.json is not built" and "the built tree has no OpenAPI 3.1 contract/ocudocket-api.json"; restored by cp, `git status --short` as before.
mutation: DW-835, a second `..UpdateProduction(` call added to `Run` in AfterInstall.cls -> install-sh.test.sh red (ceiling: "need 4260 s ... UpdateWait 80 x 2", and the header line); restored by cp, status as before.
mutation: DW-835, the architecture.md row "The installer's own production update" 80 s -> 60 s -> tested-on.test.sh red ("row 4 of the Install time table: the bound is 60 s, install.sh's term is 80 s"); restored by cp, status as before.
Unpinned by design: the AfterInstall UpdateWait doc lines (comment text only, no parameter change). The browser figure-line tests are the Rule 3 real-runtime evidence for AC 3; the gate's pinning test is the jsdom pair whose mutation is recorded above.

**QA (Story 30.22 QA spawn 1):**
- (QA) `web/src/app/log/log-entry-figures.spec.ts`: added "an approval entry shows the text of the committed screenshot docs/images/decision-log.png": a decision entry shows `.what` children head, choice, effect, figures, by, links, the effect "You canceled 172 purchase order lines." and one figure line "Value on order for covered parts: $415,894.50 \u2192 $72,437.00" with its spoken twin. The job entry and the minimum-days change (existing tests) show none. Log specs: 7 files, 83 tests passed.
mutation: DW-839, the gate inverted to `@if (!decision() && entry().figures.length > 0)` -> 10 jsdom tests red, the new screenshot test among them; restored by cp, `git status --short` as before.
mutation: DW-36, release-check's `startswith("3.1")` loosened to `startswith("3.")` -> release-check.test.sh red on "a contract bundle that is OpenAPI 3.0"; restored by cp, status as before.
mutation: DW-36, release-check's non-empty `paths` test dropped -> release-check.test.sh red on "a contract bundle with no paths"; restored by cp, status as before.
mutation: DW-835, install.sh header formula `2 x 240` -> `240` -> install-sh.test.sh red (header line) and tested-on.test.sh red (real tree, "does not give the sum of its waits in its header"); restored by cp, status as before.
After the QA edit: release-check 38, release-tree 26, install-sh 72, tested-on 44 PASS, 0 FAIL; `python3 ci/readme.py check` PASS; `bash ci/static-checks.sh` rc=0; `bash ci/tests/python-unit.test.sh` rc=0, 2098 tests, no FAIL/ERROR.

**Code review 1 (patches in `### Review Findings`):**
mutation: DW-839, gate `@if (false)` in `log-entry.component.html`, after the two ENTRIES list tests of `web/src/app/log/decision-log.spec.ts` were given a decision entry with figures (`withDecisionFigures()`) -> 8 jsdom tests red: both ENTRIES list tests and the six decision-entry tests of `log-entry-figures.spec.ts`; restored by cp, `git status --short` as before.
After the review patches: `ng test --include='src/app/log/*.spec.ts'` 7 files, 83 passed; `npm run lint` OK; `playwright test --list browser/decision-log.spec.ts` 17 tests, with the retitled figure-line pair; install-sh.test.sh 72 PASS, 0 FAIL; `bash ci/tests/python-unit.test.sh` rc=0, 2098 tests, no FAIL/ERROR; `bash ci/static-checks.sh` rc=0 (47 PASS). The browser spec's edits are a comment and a test title, so no stack run. The AfterInstall edit is to `///` doc lines only.

## Auto Run Result

Status: done
Blocking condition: none

Summary: the four rulings are in the tree. DW-838: `52-lots.md` equals QA's approved copy, pinned by `test_l`. DW-36 (tree part): `ci/release-check.sh` refuses a tree without a valid `contract/ocudocket-api.json` (OpenAPI 3.1, non-empty paths), `30-api.md` says "in this repository", and Story 30.5's remaining work is in Design Notes. DW-839: the log entry shows figure lines only for an entry that names its decision. DW-835: the install ceiling is 4,180 s with its terms, header, AfterInstall doc, 8-row table and pins.

Files changed: `install.sh`; `src/OcuDocket/Ops/AfterInstall.cls` (doc); `ci/release-check.sh`; `ci/tests/{release-check,release-tree,web,install-sh,tested-on}.test.sh`; `docs/architecture.md`, `docs/details/52-lots.md`, `docs/readme/30-api.md`; `python/tests/test_readme_layout.py`; `web/src/app/log/{log-entry.component.html,log-entry.component.ts,log-entry-figures.spec.ts,decision-log.spec.ts}`; `web/browser/decision-log.spec.ts`. One extra edit beyond the Tasks: the ENTRIES figure test in `web/src/app/log/decision-log.spec.ts` follows the gate.

Review: 26 findings (medium 1, low 12, false 13); 2 patched (the missing mutation lines, run and recorded; one browser-spec comment reworded), 0 deferred, 24 rejected with reasons in the triage log. Follow-up review recommended: false (patched: 1 medium, 1 low).

Verification: red-first and the seven plus three mutations are recorded above. Loop commands green: ng test log specs 82 passed; lint OK; five readme unittest modules 54 OK; readme.py check PASS (0 figures, 0 definitions); wording-readme 97, readme 65, release-tree 26, release-check 38, install-sh 72 (999 lines), tested-on 44; diff of 52-lots.md against the scratch copy and `git diff --stat docs/images` empty. Once: web.test.sh rc=0; python-unit 2098 tests, no FAIL/ERROR; static-checks.sh rc=0; static-checks.test.sh rc=0; the release tree from this repository: `release-check: ok` with `contract/ocudocket-api.json` present; `ci/install-tier.sh --log --down` rc=0, decision-log.spec.ts, pack-list, no-outcome and full-plan lines PASS. The stack is down.

Residual risks: Story 30.5 must still publish the gitignored bundle on main and decide how static-checks section 3 treats a tracked bundle (Design Notes, DW-36 a-c). The browser look checks read a routed /v1/log answer, because no staged decision serves figures.
