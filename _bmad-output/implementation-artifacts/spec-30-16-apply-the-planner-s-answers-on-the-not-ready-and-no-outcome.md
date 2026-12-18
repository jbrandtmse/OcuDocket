---
title: "Story 30.16: Apply the Planner's answers on the not-ready and no-outcome texts, part 12 and the install's give-up line"
type: 'bugfix'
created: '2026-12-16'
status: 'done'
baseline_revision: '30a275059effbe6434b132e83644a947aa7b5884'
baseline_commit: '30a275059effbe6434b132e83644a947aa7b5884'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['oversized']
deferred:
  - summary: >-
      Pin the state cap of 370 with a deterministic test: a state of 351 to 359 characters is returned whole, ends with one period and not "...".
    evidence: |-
      LanguageServer.State is private, and LanguageServerTest builds its state from real activity-log lines, so a revert of the cap to 350 stays green when the lines are short. The container-scripts pin pads to the cap it reads, so it follows any cap. Needs a seam (a public wrapper) or seeded log records.
    location: >-
      src/OcuDocket/Ops/LanguageServer.cls State; src/OcuDocket/Test/Ops/LanguageServerTest.cls
    severity: low
  - summary: >-
      Route to Story 30.3 (30-3-rehearse-the-install-on-clean-machines-and-check-the-browser), U-256 (2): GONE OPTION in web/browser/full-plan.spec.ts has eight 30 s waits with no measured basis, so none carries a Story 3.5 basis comment.
    evidence: |-
      The waits are at lines 677 and 693-698 and 702 of the spec at this story's baseline (the failure notice before Try again, the option area, the radios, the names, Approve in the selected block, the no-failure-notice check). The repository holds only whole-test times (the 26.3 spec: GONE OPTION alone 15-17 s, and 28, 41 and 42 s at 0.3 CPU) and no hosted run of the fixed test; Story 3.5's rule (guide-route.ts LARGEST_APPROVE_NOTICE_MS) needs the slowest measured time of each wait. Missing: per-wait times at 0.3 CPU locally and on a hosted run.
    location: >-
      web/browser/full-plan.spec.ts GONE OPTION (the eight 30 s waits); web/browser/guide-route.ts (the basis comment's house form)
    severity: low
---

<intent-contract>

## Intent

**Problem:** Five public texts say more or less than is true. The not-ready refusal tells a demo visitor to run an ObjectScript command (DW-795, U-266). The 503 `no-outcome` answer on the API and the MCP channel opens with "could not load or do that" for a press that may still apply (DW-805, U-268). Part 12 has a terse "(data lost)" line where the owner gave two sentences (U-267, U-269 (2)). The install's give-up sentence "When it gave up" reads as if the server gave up (U-265). Also, the 2000-character RESULT cut is not pinned at the worst case's full length (U-271), the addendum test has no pin for 2000 (DW-813), and Epic 26's GONE OPTION test does not record its ruling or the basis of its waits (U-256).

**Approach:** Place the owner's words exactly, in the catalog, the README parts and `LanguageServer.State`. Move the readiness check into the README's IPM part, with one new sentence. Make every pin follow the new words, red first. Re-check the RESULT cut with the longer words and pin the worst case at full length. Add the comments and the ledger request that U-256 asks for.

## Boundaries & Constraints

**Always:**
- Owner texts, word for word:
  - `common.error.not-ready`: "Not applied. OcuDocket has not finished its install or its restart, so your press changed nothing. Wait, then press again."
  - `common.error.no-outcome`: "Not known yet. The action has not finished, and it may still be applied."
  - Part 12, the two sentences: "The install reads this setting only the first time. An instance that is already installed keeps its dataset: to change it, run `docker compose down -v`, which deletes the instance and all its data, then run `./install.sh` again."
  - The state sentence opens: "When the installer stopped waiting, its Java process ..."
- Every test that pins an old text moves to the new one, red first.
- Codes and HTTP statuses do not change (409 `not-ready`, 503 `no-outcome`). The screen's `press.notice.no-outcome` (Story 30.14) does not change.
- The RESULT line keeps the whole worst-case stop, ending with RemainsMessage's remedy "(docker compose down -v, then ./install.sh).".
- Plain US English. Never "undo". No figure of the data.

**Never:**
- Edit planning artifacts (`epics.md`, the spine, addendum E-131): the lead edits them.
- Edit the 26.3 spec, `install.sh`, `docker-compose.yml`, `.env.example` or `README.md`.
- Touch `demo/units.sh`, `demo/capacity-test.py`, `demo/tests/capacity.test.sh`, or the compose projects `ocudocket-newcomer-1` and `-2`.
- Measure the GONE OPTION waits in this story. U-256 says: write the basis if one exists, else file a DW to 30.3.
- Change the order of the GONE OPTION test.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Not-ready press (DW-795) | Approve, Confirm or settings press while `IsReady()` is 0 | 409 `{code: not-ready, message}`. The message ends "Wait, then press again." and holds no `##class`, `IsReady` or `Write`. The screen notice shows the same words. | No record is written (unchanged) |
| No-outcome press, API (DW-805) | a press whose command has not finished at the 50 s deadline | 503 body `{"code":"no-outcome","message":"Not known yet. The action has not finished, and it may still be applied."}` | Still applied later (unchanged) |
| No-outcome press, MCP | the same 503 body through `approve_decision` | one tool error block holding the API's body as it is (pass-through) | — |
| Docker install stop, worst case (U-271) | the language server never answered: a 4-digit second count, a 54-character cause, a state at its cap, all 5 custom objects named | the RESULT text is 1023 characters or less, under the 2000 cut, and its cut copy equals the whole text and ends with the remedy | — |

</intent-contract>

## Code Map

- `src/OcuDocket/Text/Common.cls:1-4,17,24` -- the class doc ("it names the check ..." becomes "it says to wait and press again"), `common.error.not-ready`, `common.error.no-outcome`.
- `src/OcuDocket/Test/Api/NotReadyTest.cls:45-46` -- the `Golden` parameter. `:161-168` -- the Golden test, which renders the catalog. 6 Test methods.
- `src/OcuDocket/Test/Api/ErrorWriterTest.cls:59-61` -- pins the full no-outcome body and the assertion text "the failure notice and the log se...". 7 Test methods.
- `DecisionsAreaTest.cls:547`, `StripAreaTest.cls:386`, `SettingsAreaTest.cls:407` -- compare with `Render("common.error.not-ready")`. They follow the catalog with no edit. They are run once.
- `python/tests/test_not_ready_text.py` -- holds `CHECK` and the "ends with the check" test. It is rewritten (task 2).
- `web/tools/contract-examples.mjs:203,205` -- the `notReady` and `noOutcome` literals. `contract-examples.test.mjs:220-223` pins them equal to the catalog (`ci/catalogs.py dump`).
- `web/browser/no-outcome.spec.ts:83` -- `answered` is the real 503 response from the stack. Only its status is asserted today.
- Web unit and gallery specs read `strings[...]`, so they follow with no edit:
  - `decision-detail-approve.spec.ts:814`, `strip-confirm.spec.ts:654`, `strip-announce.spec.ts:101-103`, `settings-panel.spec.ts:311`
  - `components/decision-detail.spec.ts:1198`, `components/strip.spec.ts:780`, `components/settings.spec.ts:270`
- `mcp/test/approve.test.mjs:241-247` -- pass-through rows with stand-in messages. Rows `:243` and `:244` take the catalog's new words (task 5).
- `contract/codes.json:52-54` -- the no-outcome description. Its last sentence is "The screen says that the outcome is not known yet.". `:22-23` (not-ready) names no command and stays as it is.
- `ci/tests/contract-step-2a.test.sh:21,315-325,422-423` -- pin (g), its header line and the mutant list. `text_of` and `pin` are its helpers.
- `docs/readme/40-ipm.md:38` -- the IPM part already gives the check and its 1/0 meaning ("To see whether it has passed, run `Write ##class(OcuDocket.Core.SavedCopy).IsReady()` in the `SC` namespace: it prints 1 once it has, and 0 while it has not."). The `afterInstall` remedy sentence follows it.
- `ci/tests/wording-readme.test.sh:21-23,154-161,296-300` -- `check_ipm`, its required texts and its IPM mutants (`I=docs/readme/40-ipm.md`).
- `python/tests/test_readme_whole_entry.py:563` -- only checks that `IsReady()` is in 40-ipm. Unchanged.
- `docs/readme/12-second-dataset.md:9-13` -- the `.env` code block, then line 13, the old line to replace.
- `python/tests/test_readme_second_dataset.py:31,119-128,136-143` -- `KEEPS_ITS_DATASET` and its paragraph test, plus the no-claim test ("checked" once, no "reviewed", no "by hand", ASCII only).
- Evidence for part 12:
  - `Config.cls:130-133` -- `Dataset()` prefers `^OcuDocket.Config("dataset")`, which the install records.
  - `after-start.sh` -- a volume that holds a saved copy installs nothing.
- `src/OcuDocket/Ops/LanguageServer.cls`:
  - `:132-139` -- State's doc, with the numbers 350, 332, 1003 and "about 1050".
  - `:150` -- the opening words.
  - `:154` -- the cap, `If $Length(text) > 350 Set text = $Extract(text, 1, 347) _ "..."`.
  - `Records` (`:222-234`) -- at most 2 records, each a time and at most 80 characters.
- `src/OcuDocket/Test/Ops/LanguageServerTest.cls` (10 Test methods):
  - `:399` -- the state literal, which holds the opening.
  - `:440` -- `$Piece(answer, ". When it gave up, ", 2, *)`.
  - `:446-447` -- the sentence prefix and the 350 bound.
  - `:444-445` -- the 2000 bound, which stays.
- `ci/tests/container-scripts.test.sh`:
  - `:19` -- the header line.
  - `:617-658` -- the DW-792 pin. It builds the worst case from source templates, with a state of `"s" * cap`, and checks only `len <= cut`.
- `docker/after-start.cos:6` -- `$Extract(why,1,2000)`, the cut. Unchanged.
- `ci/install-tier/stops.sh:83` -- already says 2000. Unchanged.
- `ci/tests/addendum.test.sh`:
  - `:64-66` -- the header ("the Docker cut at 1000 characters").
  - `:218` -- `has(131, ...)`, which pins "1000 characters instead of 500".
  - `:577-580` -- E-131's mutants.
  - The addendum's E-131 holds "[AMENDED 2026-12-16, Story 30.15 (DW-792): the cut is now 2000 characters; ...]".
- `web/browser/full-plan.spec.ts:625-712` -- GONE OPTION.
  - `:677` -- the failure notice wait, before Try again: U-256 (1) holds.
  - `:687-691` -- the comment above the Try again click.
  - 30 s waits at `:677,693,694,695,696,697,698,702`.
  - `guide-route.ts:32-36` -- `LARGEST_APPROVE_NOTICE_MS` is the house form of a Story 3.5 basis comment.

## Tasks & Acceptance

**Execution:**
1. Red first: tests only. Change no product file yet.
   - (a) `NotReadyTest.cls` -- `Golden` becomes the new not-ready text.
   - (b) `ErrorWriterTest.cls:61` -- the body message becomes the new no-outcome text. The assertion's words become "no-outcome: the not-known-yet message".
   - (c) `web/tools/contract-examples.mjs` -- `notReady` and `noOutcome` take the new texts, and the doc comment is unchanged.
   - (d) `python/tests/test_not_ready_text.py` -- rewrite it to pin:
     - the catalog sentence equals the Golden text, so it ends with "Wait, then press again.";
     - it holds none of `##class`, `IsReady`, `Write ` or `namespace`;
     - it still starts "Not applied. ", still holds "so your press changed nothing", and still has no undo, reset or 3-digit number;
     - 40-ipm's joined words hold "To see whether it has passed, run Write ##class(OcuDocket.Core.SavedCopy).IsReady() in the SC namespace: it prints 1 once it has, and 0 while it has not. If it keeps printing 0, the install did not finish: install again on a clean instance of the image."
     Rewrite the docstring to match.
   - (e) `ci/tests/wording-readme.test.sh` `check_ipm` -- add the required text 'If it keeps printing 0, the install did not finish: install again on a clean instance of the image.'. Add a mutant that removes it. Update header item 5.
   - (f) `ci/tests/contract-step-2a.test.sh` (g):
     - Pin that `common.error.no-outcome`, read from `src/OcuDocket/Text/Common.cls` by regex, equals "Not known yet. The action has not finished, and it may still be applied.".
     - Pin that the description holds "The message and the screen say that the outcome is not known yet.".
     - Add a mutant for each, and update header (g).
   - (g) `python/tests/test_readme_second_dataset.py`:
     - `KEEPS_ITS_DATASET` becomes the second owner sentence, and a new `FIRST_TIME` holds the first.
     - The test pins each whole sentence once, as one paragraph, first sentence first, as the first paragraph after the paragraph holding `OCUDOCKET_DATASET=second`.
     - Rename the test to say so, and update its comment (`Config.Dataset`, `after-start.sh`, `down -v`).
   - (h) `LanguageServerTest.cls`:
     - `:399`, `:440` and `:446` take "When the installer stopped waiting, ".
     - The bound at `:447` becomes 370, with the message "the state is at most 370 characters".
   - (i) `ci/tests/container-scripts.test.sh`, the DW-792 pin, for U-271:
     - Read the state's opening from `LanguageServer.cls` with the regex `Set text = "(When [^"]+, )its Java process "`, and fail when it is missing.
     - Build the state as that opening padded with `s` to the cap.
     - Apply the cut as `after-start.cos` does: `text[:cut]`.
     - Pass only when the cut text equals the whole text, ends with "(docker compose down -v, then ./install.sh).", and the opening is "When the installer stopped waiting, ".
     - Print the full length.
     - Update the header `:19` and the comment `:617-621`.
   - (j) `ci/tests/addendum.test.sh` (DW-813):
     - `has(131, ...)` gains "the cut is now 2000 characters".
     - Add a mutant: `text.replace('the cut is now 2000 characters', 'the cut is longer')`.
     - The header `:64-66` says "the Docker cut at 1000 characters, amended to 2000 (DW-792)".

   Run the (loop) lines and record each red as `red-first:`. Expected red: (a), (b) and (h) on the stack; (c), (d), (e), (f) (catalog pin), (g) and (i). The new (j) pin is green at once, because the addendum already holds the words. Its evidence is the mutant.
2. `src/OcuDocket/Text/Common.cls` -- the two entries take the owner texts, and the class doc no longer says the sentence names the check (DW-795, DW-805).
3. `docs/readme/40-ipm.md:38` -- after "... and 0 while it has not." insert "If it keeps printing 0, the install did not finish: install again on a clean instance of the image." The rest of the paragraph is unchanged (DW-795, U-266 (3)).
4. `contract/codes.json` no-outcome -- the last sentence becomes "The message and the screen say that the outcome is not known yet." The 50 seconds and the 60 seconds stay (DW-805).
5. `mcp/test/approve.test.mjs:243-244` -- the rows' messages become the catalog's new not-ready and no-outcome texts. Pass-through is unchanged, so this is green before and after: it is MCP-channel evidence, not a red.
6. `web/browser/no-outcome.spec.ts` -- after the 503 status check, read `(await answered).json()` and assert:
   - `code` is `no-outcome`;
   - `message` equals `strings['common.error.no-outcome']`;
   - `message` does not hold `strings['shell.failure.message']`.
   This is the real API surface of AC 2. Its run is (once).
7. `docs/readme/12-second-dataset.md:13` -- replace the line with the owner's two sentences as one paragraph, right after the `.env` code block.
8. `src/OcuDocket/Ops/LanguageServer.cls`:
   - `:150` -- "When the installer stopped waiting, its Java process ".
   - `:154` -- the cap goes to 370, with `$Extract(text, 1, 367) _ "..."`.
   - `:132-139` -- the doc: the state is at most 370 characters; the longest state the template can make is 359 characters (2 records of 80 characters, a 15-character address, a 5-digit port); the worst RESULT text is 1023; there is room for a cause of about 1031 characters. The quoted sentence opens with the new words. (U-265, U-271)
9. `web/browser/full-plan.spec.ts` (U-256):
   - Above the Try again click (`:687`), state the ruling in the contract's terms: "The reads are released after Try again, never before it (owner ruling U-256): released first, both notices clear by themselves and the test could no longer show that Try again re-reads the decision."
   - No basis comment on the 30 s waits. The repository holds only whole-test times (26.3 spec: GONE OPTION alone 15-17 s, and 28, 41 and 42 s at 0.3 CPU), and no hosted run of the fixed test. Story 3.5's rule needs the slowest measured time of each wait.
   - Append a `deferred:` item to this spec's frontmatter for the lead to file, routed to `30-3-rehearse-the-install-on-clean-machines-and-check-the-browser`. It names the eight 30 s waits (`:677,693-698,702`) and what is missing: per-wait times at 0.3 CPU locally and on a hosted run (U-256 (2)).

**Acceptance Criteria:**
- AC 1 (DW-795, U-266): Given OcuDocket is not ready, when a press is refused, then:
  - The API message and the screen notice read the owner's not-ready text.
  - `test_not_ready_text.py`, `NotReadyTest` and `contract-examples.test.mjs` pin it, red before task 2.
  - The IPM part holds the check, its 1/0 meaning and the new sentence, pinned by `test_not_ready_text.py` and `wording-readme.test.sh`, red before task 3.
  - `DecisionsAreaTest`, `StripAreaTest`, `SettingsAreaTest` and the four web unit specs pass unchanged.
- AC 2 (DW-805, U-268): Given a press with no outcome at its deadline, when the API answers 503 no-outcome, then:
  - The body's message is the owner's no-outcome text: `ErrorWriterTest` on the stack, red first, and `no-outcome.spec.ts` on the real API (once).
  - The MCP tool returns that body as it is (`approve.test.mjs`).
  - `codes.json` says the message and the screen say "not known yet" (contract-step-2a (g), red first).
  - `press.notice.no-outcome` is unchanged.
- AC 3 (U-267, U-269 (2)): Given `docs/readme/12-second-dataset.md`, when the README is assembled, then part 12 holds the two sentences, word for word, right after the `.env` block, each pinned whole (`test_readme_second_dataset.py`, red first). "(data lost)" is gone, and `ci/readme.py check` passes.
- AC 4 (U-265, U-271, DW-792): Given the language server never answers, when the install stops, then:
  - State opens "When the installer stopped waiting, its Java process" (`LanguageServerTest`, red first).
  - The worst-case RESULT text, built from source with the new opening, comes through the 2000 cut whole with its remedy (container-scripts pin, red first).
  - `LanguageServerTest`'s 2000 bound passes.
- AC 5 (DW-813): Given the addendum's E-131 amendment, when `addendum.test.sh` runs, then it pins E-131's "the cut is now 2000 characters", its mutant goes red, and its header says 2000.
- AC 6 (U-256): Given Epic 26's GONE OPTION test, when this story checks it, then:
  - GONE OPTION still waits for the failure notice before Try again (`:677`).
  - The ruling is in its comment.
  - The missing wait basis is a `deferred:` item routed to 30.3.

### Review Findings

Code review 1 (2026-12-16, full-opus: blind hunter, edge-case hunter, verification gap, acceptance auditor). 28 raw findings, 6 entries after grouping (medium 1, low 5), 0 decision-needed, 0 deferred, 15 rejected.

- [x] [Review][Patch] `[medium]` LanguageServerStateTest's states depend on the instance and none lands at the cap: `Sentence` and `State` read the instance's real port and address, test 1 relies on the global being unset (the default of 80) and its length is 353 only with a 5-digit port and a 9-character address, `Sentence` writes an empty address where `State` writes "?", and test 2's 200-character records put the state far above the cap, so raising only the threshold (`> 370` to `> 380`, with `$Extract(text, 1, 367)` kept) stays green (blind hunter, edge-case hunter, verification gap; Rule 19 hermeticity and falsifiability; fix-risk low: test class only) [src/OcuDocket/Test/Ops/LanguageServerStateTest.cls:22-50]
- [x] [Review][Patch] `[low]` `catalogText` in the MCP approve test parses `Common.cls` with its own regex (an unescaped key, an undecoded value), while its sibling `approve-script.test.mjs:21` reads the catalogs with `ci/catalogs.py dump` (Rule 2; blind hunter, edge-case hunter, verification gap; fix-risk low) [mcp/test/approve.test.mjs:241-248]
- [x] [Review][Patch] `[low]` the comment above `catalogText` presents a catalog check as the MCP channel's pin: the MCP server holds no copy of the words, the rows prove the pass-through, and the new test pins the catalog (blind hunter, verification gap; fix-risk low: comment) [mcp/test/approve.test.mjs:241-242]
- [x] [Review][Patch] `[low]` the `State` doc's parenthetical "2 records of 89 characters, a time, a space and 80 characters" reads as four items, does not say the 359 assumes an IPv4 address, and runs past the block's wrap; the edited header line of `addendum.test.sh` runs past its wrap too (blind hunter, acceptance auditor; fix-risk low: comments) [src/OcuDocket/Ops/LanguageServer.cls:132-139; ci/tests/addendum.test.sh:65]
- [x] [Review][Patch] `[low]` the header of `no-outcome.spec.ts` does not name the new checks on the 503 body or the third catalog key it needs (Rule 14; blind hunter, acceptance auditor; fix-risk low: comment) [web/browser/no-outcome.spec.ts:5-15]
- [x] [Review][Patch] `[low]` the `endswith("Wait, then press again.")` assertion follows `assertEqual(sentence, GOLDEN)` and cannot fail (verification gap; fix-risk low: one line) [python/tests/test_not_ready_text.py:38]

Rejected:
- `low` BindToIPAddress longer than 26 characters (IPv6, a host name) would push a state past 370, cut with "..." (edge-case hunter): the shipped image's `%Java Server` binds to 127.0.0.1 and nothing of ours sets it; the 370 cut still keeps the RESULT line and its remedy whole; a guard would add a branch for an address no install of the image has. Reopen if an install shows a state ending "...".
- `low` contract-step-2a reads `common.error.no-outcome` by regex (edge-case hunter): task 1(f) names the regex read; the owner text holds no quote or escape.
- `low` a non-JSON 503 would end `no-outcome.spec.ts` with a bare SyntaxError (edge-case hunter): the test is red either way, and the press deadline (50 s) answers before the gateway's 60 s (30.14 measured `no_outcome_seconds=50.3`); a guard adds a branch.
- `low` `paragraphs[setting + 1]` raises IndexError when the setting is the section's last paragraph (edge-case hunter): the test errors, which is red; the part has paragraphs after the setting; a guard adds an assertion for a layout that does not exist.
- `low` the spec's `deferred:` item, Review line and Residual risks still call the 370 cap unpinned, and Files changed omits QA's two classes and stack `e3016q` (blind hunter x2, acceptance auditor, verification gap): the fix edits the spec under review (the Auto Run Result is build-auto's); DW-816's closure is the lead's adjudication, with `LanguageServerStateTest` as its evidence.
- `low` the new IPM sentence gives no time for "keeps printing 0" and stands before the `afterInstall` sentence (blind hunter): the AC gives the meaning (U-266 (3)) and task 3 the place; a figure would be new public text beyond what the texts need. The sentence is already a veto-window item under Design Notes.
- `low` the matrix's "1023 characters or less" has no pin (acceptance auditor): Decided in-stage (c) pins the cut keeping the whole text, not a typed length.
- `low` a cause longer than about 1031 characters would push the remedy past the cut (acceptance auditor): before this story (Story 30.15, DW-792); the measured last answer is 54 characters; a cut of the cause would be new behavior.
- `low` the 30.3 deferred item describes six of the eight waits it numbers (acceptance auditor): the fix edits the spec; DW-815's summary says eight.
- `low` LanguageServerTest's `:447` bound of 370 and `:445` bound of 2000 cannot fail in that scenario (verification gap): task 1(h) and AC 4's third bullet specify them; the cap is pinned by `LanguageServerStateTest` and the cut by the container-scripts pin.
- `low` `toBe(strings['common.error.no-outcome'])` in `no-outcome.spec.ts` checks the key mapping, not the words, so the earlier triage's "redundant" for `not.toContain(FAILURE_WORDS)` is wrong (verification gap): the fix edits the spec; the words are pinned by ErrorWriterTest and contract-step-2a (g), and the header patch above names the failure-words check as the real-API guard against the old text.
- `low` AC 6 and "`press.notice.no-outcome` is unchanged" have no mutation (verification gap): AC 6 is comments and a ledger request (the spec says no mutation), and AD-22 has tests name a state, not its sentence, except wording marked Fixed; the diff does not touch `Press.cls`.
- `low` the new MCP test is one more copy of the owner's words (blind hunter): the AC asks for pins of the owner texts on each channel; the comment patch above says what it pins.
- `low` `catalogText` throws at module load, so a missing key fails the whole file (edge-case hunter, blind hunter): the file goes red with the key named; the dump patch above reads the catalogs once at load, as its sibling does.
- `low` the probe's "length is fixed (353 here ...)" in the QA notes is not fixed (blind hunter): the fix edits the spec; the test patch above makes the lengths independent of the instance.

## Spec Change Log

## Review Triage Log

### 2026-12-16 - Review pass
- verdicts: 16 findings - high 0, medium 1, low 15, false 0, maybe-false 0 (several reviewers reported the same root cause; each report has its own row or a shared one)
- findings:
  - `[low]` `patch` the `NotStartedMessage` doc still says "at most 350 characters" (blind hunter, edge-case hunter) - changed to 370 in `LanguageServer.cls`.
  - `[low]` `patch` the longest-state figure 360 in the `State` doc and the notes: a recount gives 359 (the 23-character ", and its activity log ") (blind hunter, edge-case hunter) - doc and implement note now say 359, as task 8 did.
  - `[medium]` `defer` raising the cap to 370 has no deterministic pin: `State` is private and the stop test uses real log lines (verification gap) - the red-first run and the container-scripts pin cover the opening and the cut; a seeded-records test needs a seam. Deferred (see `deferred:`), severity low.
  - `[low]` `patch` the new `no-outcome.spec.ts` assertions were never run (verification gap) - the lead ran them on the real API after the last patch: rc 0, recorded under `once:` above.
  - `[low]` `reject` `not.toContain(FAILURE_WORDS)` is redundant after the `toBe` (blind hunter, verification gap) - task 6 requires the three assertions; it documents the DW-757 contract and costs nothing.
  - `[low]` `reject` the container-scripts pin types the remedy and the opening and folds three checks into one flag (blind hunter) - task 1(i) names exactly these three checks; a reworded remedy should turn the pin red.
  - `[low]` `reject` the spec's `Status:` line reads ready-for-dev while the frontmatter says in-review (blind hunter) - finalize writes both.
  - `[low]` `reject` the IPM paragraph repeats "install again on a clean instance" (blind hunter, intent audit) - the owner's text and the AC give the new sentence; the existing one answers a failed step, the new one a check that keeps printing 0.
  - `[low]` `reject` the deferred item's line numbers are at the baseline, two comment lines shift them (blind hunter, verification gap) - the item says "at this story's baseline", and names the wait kinds.
  - `[low]` `reject` the E-131 note still says 1003 (blind hunter, verification gap) - addendum E-131 is the lead's; the spec's "For the lead" names it.
  - `[low]` `reject` AC 6 has no mutation and the ruled order is pinned by a comment only (verification gap) - the spec says no mutation, and forbids changing the order or the waits.
  - `[low]` `reject` the MCP rows are green before and after (verification gap, intent audit) - the spec says so (task 5, Design Notes (e)): pass-through evidence, not a red.
  - Intent audit: no finding; it describes the diff as the source-level reading plus the real-API spec, and notes the cap rise to 370 follows the owner's 1023 figure (4 descriptive rows, rejected as not defects).

## Design Notes

**ADs:** AD-14 (one contract: `codes.json` and the example bodies follow the catalog), AD-15 (the server writes every sentence: `Common.cls`), AD-22 (tests in tiers; browser specs read catalog keys), AD-25 (the MCP server passes the API's body through), AD-12 and AD-17 (readiness, `SavedCopy.IsReady`, the IPM install has no reset). The spine's Conventions rows "Errors on the wire" and "Step 2a calls and the press deadline" name codes and statuses only. Nothing in them changes, and no AC contradicts an AD.

**Integration ACs:** No service is introduced. Consumers read the changed texts: the screen, by catalog key; the MCP channel, by pass-through (AC 2); and the README assembly (`ci/release-tree.sh`). No sibling is copied (Rule 2): each edit changes existing text in place.

**Ledger inbox (Rule 17):** DW-795 → task 1(d,e), 2, 3, AC 1. DW-805 → task 1(b,c,f), 2, 4, 5, 6, AC 2. DW-813 → task 1(j), AC 5.

**New public text (veto window, with evidence):**
- `docs/readme/40-ipm.md`: "If it keeps printing 0, the install did not finish: install again on a clean instance of the image." The AC gives its meaning, not its words.
  - Evidence: on IPM, `IsReady()` is `AfterInstallOutcome() = "passed"` (`SavedCopy.cls:42-47`). A step that failed is not retried (DW-795's evidence), so a check that keeps printing 0 means the step after the install has not passed.
  - The remedy is the part's own words at `:38` and `:42`.
- `contract/codes.json` no-outcome, last sentence: "The message and the screen say that the outcome is not known yet." It is true once task 2 lands: the catalog message opens "Not known yet.", and the screen's notice says so (`Press.cls:26`).
- The owner texts are placed as given. "only the first time" in part 12 is the owner's wording, not a comparison with another entry.
  - Evidence: `Config.Dataset()` reads the value recorded at install first.
  - Evidence: `docker compose down -v` removes the durable volume.

**Decided in-stage:**
- (a) The readiness check stays in the IPM part. That part already gives it, and the lead's prompt names it. The Docker part (`10-install.md`) gets no check: `install.sh` waits until the instance is healthy.
- (b) The state cap rises from 350 to 370. With the 19 more characters of the new opening, the longest state the template can make is 359. The longest state measured (about 332 with the old opening, so about 351 now) would be cut with "...", and the cut would break `LanguageServerTest`'s "ends with one period" check. The worst RESULT text becomes 1023, still under 2000. This is reversible, and it is not a product target.
- (c) U-271's "full length" is read as follows. The pin builds the worst-case text with the real opening, applies the cut as `after-start.cos` does, and requires the whole text, ending with the remedy, to survive. A typed length figure is not pinned.
- (d) GONE OPTION has eight 30 s waits. U-256 counted three when it was written, and the review added more. The DW names all eight.
- (e) The MCP rows take the catalog's words, so the MCP test shows the real message passing through. This is an optional strengthening.
- (f) The epic context predates the 30.16 block in `epics.md`, but the prompt says to reuse it. The story block was read from `epics.md` directly.

**Implement stage notes:**
- The longest state the template can make is 359 characters, as task 8 says (the implement pass counted 357 with "was not running" and no final period). Counted from the template: the 36-character opening, "its Java process ", "could not be read" for the Java process, a 5-digit port, a 15-character address, "was in use by another socket", 2 records of 89 characters (an 8-character time, a space, 80 characters) joined by "; ", and the period. The `State` doc says 359, under the cap of 370.
- U-256: no wait basis was measured or written (as the spec says). The ruling sentence is in the comment above the Try again click in `full-plan.spec.ts`; the missing basis is the `deferred:` item routed to Story 30.3.
- `approve.test.mjs` rows 243 and 244 take the catalog's words (green before and after, as the spec says).
- The `no-outcome.spec.ts` assertions are written, and linted and run by the lead (once); they read `strings['common.error.no-outcome']`, which `ci/catalogs.py dump` holds (the catalogs check passes).

**For the lead:**
- Needs planning change: addendum E-131's amendment says the worst RESULT line is 1003 characters. With the state cap at 370 it is 1023. The DW-813 pin pins only "the cut is now 2000 characters".
- U-256 (3) asks the 26.3 spec to record the ruling. The AC puts it in the test's comment (task 9). The 26.3 spec line is the lead's bookkeeping.
- The `deferred:` DW for 30.3 (task 9) is to be harvested.

**Footprint:** No held file. Files outside earlier Epic 30 stories' footprints:
- `ci/tests/addendum.test.sh`
- `ci/tests/contract-step-2a.test.sh`
- `web/browser/full-plan.spec.ts` (Epic 26's)
- `web/browser/no-outcome.spec.ts`
- `mcp/test/approve.test.mjs`
- `src/OcuDocket/Test/Api/ErrorWriterTest.cls`

## Verification

`S=<tmp>/claude-501/s/808540221120/scratchpad; export TMPDIR=$S OCD_STACK_ROOT=$S`. Every file under `$S` starts with `e30-16`. Each command is its own foreground call with `timeout: 600000`. One stack, `e3016`: before `up`, `docker compose ls -a | grep ocd-epic-30` must print nothing. A class run is `bash ~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-30-prompts/one.sh e3016 <class>`, one per call; compare its passed count with the class's Test methods (NotReadyTest 6, ErrorWriterTest 7, LanguageServerTest 10).

Shared surfaces:
- The catalog entries `common.error.not-ready` and `common.error.no-outcome`. They are read by the web unit and gallery specs, `contract-examples.test.mjs`, NotReadyTest, ErrorWriterTest, and the Decisions, Strip and Settings area tests.
- The `codes.json` no-outcome description.
- README parts 12 and 40 (`ci/readme.py`, `wording-readme.test.sh`, `readme.test.sh`, `test_readme_whole_entry.py`).
- State's opening and cap (the container-scripts pin, LanguageServerTest, addendum E-131's figure).

Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `bash ci/stack.sh up --name e3016 > $S/e30-16-up.log 2>&1; echo rc=$?`. Run it on the tree after task 1, for the red. After the product tasks, run `bash ci/stack.sh reload --name e3016 > $S/e30-16-reload.log 2>&1`. Expected: rc 0.
- (loop) `one.sh e3016 OcuDocket.Test.Api.NotReadyTest`, then `one.sh e3016 OcuDocket.Test.Api.ErrorWriterTest`, then `one.sh e3016 OcuDocket.Test.Ops.LanguageServerTest`, one per call. Expected: red before tasks 2 and 8, then all passed.
- (loop) `cd python && python3.12 -I -B -m unittest discover -s tests -t . -p 'test_not_ready_text.py'`, and the same with `-p 'test_readme_second_dataset.py'`. Expected: OK.
- (loop) `python3 -I ci/readme.py check`, `bash ci/tests/wording-readme.test.sh`, `bash ci/tests/readme.test.sh`, `python3 -I ci/catalogs.py check`, `python3 -I ci/contract.py check`, `bash ci/tests/contract-step-2a.test.sh`, `bash ci/tests/contract-content.test.sh`, `bash ci/tests/container-scripts.test.sh`, `bash ci/tests/addendum.test.sh`, one per call. Expected: exit 0 each.
- (loop) `cd web && node tools/generate.mjs > $S/e30-16-gen.log 2>&1 && node --test tools/ > $S/e30-16-tools.log 2>&1; echo rc=$?` and `bash ci/mcp-tests.sh > $S/e30-16-mcp.log 2>&1; echo rc=$?`. Expected: rc 0.
- (once) `one.sh e3016` for `OcuDocket.Test.Api.DecisionsAreaTest`, `OcuDocket.Test.Api.StripAreaTest`, `OcuDocket.Test.Api.SettingsAreaTest` and `OcuDocket.Test.Text.CatalogTest`, one per call. Expected: all passed.
- (once) The real API's 503 body, on e3016, staged as Story 30.14 did:
  - In `bash ci/stack.sh session --name e3016 SC`, run `Set ^OcuDocket.Config("steps") = "0 1 2a"` and `Set sc = ##class(OcuDocket.Test.Tier3.Flow.ApproveFlowTest).Stage(3, 1)`.
  - Run `cd web && OCD_SCREEN_STACK=e3016 OCD_SCREEN_URL=http://127.0.0.1:<port>/ocudocket/ OCD_SCREEN_USER=<the stack's account, as ci/install-tier/log.sh takes it> OCD_SCREEN_PASSWORD=<its password, never printed> npx playwright test browser/no-outcome.spec.ts > $S/e30-16-no-outcome.log 2>&1; echo rc=$?`. Expected: rc 0, with both `=` lines.
  - Then run `Do ##class(OcuDocket.Test.Tier3.Flow.ApproveFlowTest).Unstage()`.
- (once) Run `bash ci/stack.sh down --name e3016`. Then `docker compose ls -a | grep ocd-epic-30` must print nothing.
- (once) `cd web && npx ng test --watch=false --include='src/app/decisions/decision-detail-approve.spec.ts' --include='src/app/strip/strip-confirm.spec.ts' --include='src/app/strip/strip-announce.spec.ts' --include='src/app/settings/settings-panel.spec.ts' > $S/e30-16-unit.log 2>&1; echo rc=$?`. Expected: rc 0.
- (once) `cd web && npx ng build --configuration gallery > $S/e30-16-gal-build.log 2>&1; echo rc=$?`. Then `cd web && npx playwright test --config playwright.gallery.config.ts components/decision-detail.spec.ts components/strip.spec.ts components/settings.spec.ts > $S/e30-16-gal.log 2>&1; echo rc=$?`. Expected: rc 0 for both.
- (once) `cd web && npm run lint > $S/e30-16-lint.log 2>&1; echo rc=$?`. It covers the `full-plan.spec.ts` and `no-outcome.spec.ts` edits. Expected: rc 0.
- (once) `bash ci/tests/python-unit.test.sh > $S/e30-16-pyunit.log 2>&1`, then grep the log for `FAIL:` and `ERROR:`. Expected: none.
- (once) `bash ci/static-checks.sh > $S/e30-16-static.log 2>&1; echo rc=$?`. Expected: rc 0.

**Mutations (Rule 19), one per AC.** Restore each file with `cp` from a scratchpad copy, then confirm that `git status --short` is unchanged.
- AC 1: put the old check clause back at the end of `common.error.not-ready`. Expected red: `test_not_ready_text.py` and NotReadyTest. Then drop the new 40-ipm sentence. Expected red: `wording-readme.test.sh` (`check_ipm`) and `test_not_ready_text.py`.
- AC 2: put the old `common.error.no-outcome` back. Expected red: contract-step-2a (g), `contract-examples.test.mjs` and ErrorWriterTest.
- AC 3: put "(data lost)" back. Expected red: `test_readme_second_dataset.py`.
- AC 4: set the cut in `after-start.cos` to 1000. Expected red: the container-scripts pin. Put the old opening back. Expected red: the container-scripts pin and LanguageServerTest.
- AC 5: the new addendum mutant. Expected red.
- AC 6: comments and the ledger request only, with no behavior: no mutation.

### Implement results

`red-first:` (each pin run against the old text, tests changed and no product file changed yet; stack `e3016`)
- red-first: `test_not_ready_text.py` RED, 3 of 4 (the sentence is not the owner's, it names the check, and 40-ipm lacks the new sentence).
- red-first: `test_readme_second_dataset.py` RED, 1 of 18 (the first paragraph after the setting).
- red-first: `ci/tests/wording-readme.test.sh` RED (`ipm: 40-ipm.md lacks: If it keeps printing 0, ...`).
- red-first: `ci/tests/contract-step-2a.test.sh` RED, both new pins (the no-outcome description sentence; `common.error.no-outcome` is the owner's text).
- red-first: `ci/tests/container-scripts.test.sh` RED (the DW-792 pin: length 1003, whole 0, the old opening).
- red-first: `web/tools` `node --test tools/` RED, 1 failure (`contract-examples.test.mjs`, notReady).
- red-first: `OcuDocket.Test.Api.NotReadyTest` RED (passed=5 failed=2, the catalog's sentence).
- red-first: `OcuDocket.Test.Api.ErrorWriterTest` RED (passed=6 failed=2, "no-outcome: the not-known-yet message").
- red-first: `OcuDocket.Test.Ops.LanguageServerTest` RED (passed=8 failed=5: the last answer and the state, the state's head, the record checks).
- `ci/tests/addendum.test.sh` is green at once (task 1 (j): the addendum already holds the words); its evidence is the mutant.

`loop:` after tasks 2-9 (stack reloaded, rc 0): NotReadyTest 6 passed; ErrorWriterTest 7 passed; LanguageServerTest 10 passed; `test_not_ready_text.py` OK (4); `test_readme_second_dataset.py` OK (18); `ci/readme.py check` rc 0; `wording-readme.test.sh`, `readme.test.sh`, `ci/catalogs.py check`, `ci/contract.py check`, `contract-step-2a.test.sh`, `contract-content.test.sh`, `container-scripts.test.sh` (worst RESULT text 1023 characters, kept whole by the cut of 2000, with its remedy), `addendum.test.sh`: rc 0 each; `generate.mjs` then `node --test tools/` rc 0 (289 passed); `ci/mcp-tests.sh` rc 0 (161 tests). Stack `e3016` taken down (`docker compose ls -a | grep ocd-epic-30` prints nothing).

`mutation:` (each applied, red observed, restored with `cp` from the scratchpad copy; `git status --short` and `git diff --stat` unchanged)
- mutation: AC 1: the old check clause put back at the end of `common.error.not-ready` -> RED: `test_not_ready_text.py` (2 tests) and NotReadyTest (passed=5 failed=2).
- mutation: AC 1: the new 40-ipm sentence dropped -> RED: `test_not_ready_text.py` (the IPM check test) and `wording-readme.test.sh` (`check_ipm`).
- mutation: AC 2: the old `common.error.no-outcome` put back -> RED: contract-step-2a (g) pin "common.error.no-outcome is the owner's not-known-yet text", `contract-examples.test.mjs` (1 failure) and ErrorWriterTest (passed=6 failed=2). Its own mutants also go red: the codes.json last sentence and the old message (`contract-step-2a.test.sh` passes with both).
- mutation: AC 3: "(data lost), then `./install.sh`." put back in part 12 -> RED: `test_readme_second_dataset.py` (1 of 18).
- mutation: AC 4: the cut in `docker/after-start.cos` set to 1000 -> RED: the container-scripts pin (length 1023, cut 1000, whole 0). The old opening "When it gave up, " put back in `LanguageServer.cls` -> RED: the container-scripts pin, and LanguageServerTest (passed=8 failed=5, the same run as the red-first line, since the test's new opening against the old product is the same state).
- mutation: AC 5: `text.replace('the cut is now 2000 characters', 'the cut is longer')` -> RED (the mutant case in `addendum.test.sh` passes, meaning the pin failed on it).
- mutation: AC 6: comments and the deferred item only, with no behavior: no mutation.

`once:` (the lead's lines, run after the last patch; stack `e3016`, then down: `docker compose ls -a | grep ocd-epic-30` prints nothing)
- once: `DecisionsAreaTest` 24, `StripAreaTest` 14, `SettingsAreaTest` 6, `CatalogTest` 3: all passed, none failed. NotReadyTest 6, ErrorWriterTest 7 and LanguageServerTest 10 passed again on the lead's stack.
- once: `no-outcome.spec.ts` on the real API (staged as Story 30.14 did, then unstaged): rc 0, 1 passed, `no_outcome_seconds=50.3`, `late_apply_seconds=71.6`; its new body assertions (code `no-outcome`, message equal to the catalog text, no failure words) held on the real 503.
- once: the four web unit specs rc 0 (179 passed); gallery build rc 0 and the three gallery specs rc 0 (234 passed); `npm run lint` rc 0; `python-unit.test.sh` (2066 tests) no `FAIL:` or `ERROR:`; `static-checks.sh` rc 0, run again after the final comment patch, with `container-scripts.test.sh` rc 0.
- The (loop) lines were run again on the final tree: the two python test files OK; `readme.py check`, `catalogs.py check`, `contract.py check` rc 0; `wording-readme`, `readme`, `contract-step-2a`, `contract-content`, `container-scripts`, `addendum` rc 0; `generate.mjs` and `node --test tools/` rc 0; `mcp-tests.sh` rc 0.
- Run again by the lead: `e30-16` `TestReadyStopsNamedWhenTheServerCannotAnswer` and the rest of LanguageServerTest, 10 passed, after the task 8 edit; the later patches changed comments only.

### QA results

Files (QA):
- `src/OcuDocket/Test/Ops/LanguageServerStateTest.cls` (QA) - 2 Test methods; closes DW-816.
- `src/OcuDocket/Test/Ops/LanguageServerStateProbe.cls` (QA) - the test double: a subclass of LanguageServer that keeps `State` and replaces only the Java-process, port and activity-log readings, so that the private `State` is reachable and its length is fixed (353 here: 2 records of 80 characters, the real 5-digit port and 9-character address). No product file changed.
- `mcp/test/approve.test.mjs` (QA, edited) - the two Planner rows read their message from `Common.cls`, and one new test pins the two owner sentences word for word, so the MCP channel goes red when the API's words drift.

`red-first (QA):` the new class has no product change to fail against; its pin is shown by the mutations below.

- mutation: DW-816, state cap 370 -> 350 (and 367 -> 347) in `LanguageServer.State` -> RED: `LanguageServerStateTest` passed=0 failed=6 (both tests: the 353-character state is cut with "...", and the cut is at 350).
- mutation: DW-816, state cap 370 -> 380 (and 367 -> 377) -> RED: `LanguageServerStateTest` passed=1 failed=3 (`TestAStateAboveTheCapIsCutAtTheCap`: the cut is at 380, not 370).
- mutation: AC 2, MCP channel: `common.error.no-outcome` loses "and it may still be applied" for "and it may be applied" -> RED: `mcp/test/approve.test.mjs`, the new test "the two answers the Planner fixed are the owner's words in the catalog" (pass 36, fail 1).
- mutation: AC 1, contract channel: `notReady` in `web/tools/contract-examples.mjs` loses "Wait, then press again." -> RED: `contract-examples.test.mjs` "each error body carries the message the text catalog has for its code".
- mutation: AC 3, part 12: "and all its data" removed from the second sentence -> RED: `test_readme_second_dataset.py` (the first-paragraph test).
- AC 6: no pin exists and none was added (the spec says comments and a ledger request only, no behavior).
- Each mutation was restored with `cp` from a scratchpad copy; `git status --short` matched the pre-mutation listing.

Channel check (the Planner's words, each with a pin that fails when they drift): screen catalog and API body (`NotReadyTest` Golden, `ErrorWriterTest`, `test_not_ready_text.py`); contract examples (`contract-examples.test.mjs`); `codes.json` (`contract-step-2a.test.sh` (g)); MCP answer (`approve.test.mjs`, new); README part 12 (`test_readme_second_dataset.py`), IPM part (`test_not_ready_text.py`, `wording-readme.test.sh`); the give-up line (`LanguageServerTest`, the container-scripts pin, and `LanguageServerStateTest` for its opening and cap). No old text remains outside the planning artifacts (grep of "When it gave up", "(data lost)" and the old no-outcome and not-ready words).

`once (QA):` `LanguageServerStateTest` 2 passed on stack `e3016q`; `approve.test.mjs` 37 passed; `ci/mcp-tests.sh` 162 passed; `wording-readme`, `contract-step-2a`, `container-scripts`, `addendum` rc 0; `ci/static-checks.sh` rc 0; `python-unit.test.sh` 2066 tests, no `FAIL:` or `ERROR:`. Stack `e3016q` down; `docker compose ls -a | grep ocd-epic-30` prints nothing.

### Code review results

`cr:` (code review 1, after its patches; stack `e3016r`, then down: `docker compose ls -a | grep ocd-epic-30` prints nothing)
- cr: `LanguageServerStateTest` now sets the probe's record length itself (`RecordLength`, from the instance's port and address): test 1 builds a 359-character state (358 or 359 on any instance) and test 2 a 371-character one (371 or 372), just above the cap; `Sentence` writes "?" for an empty port or address, as `State` does. Run on `e3016r`: passed=2 failed=0.
- mutation: DW-816, only the threshold raised (`If $Length(text) > 380 Set text = $Extract(text, 1, 367) _ "..."`, loaded into `e3016r` with `$System.OBJ.Load`) -> RED: `LanguageServerStateTest` passed=1 failed=3 (`TestAStateAboveTheCapIsCutAtTheCap`: the 371-character state is not cut). Before the patch this mutant stayed green.
- mutation: DW-816, cap 370 -> 350 (and 367 -> 347) -> RED: `LanguageServerStateTest` passed=0 failed=6 (both tests). The original class loaded back: passed=2 failed=0. The working tree's `LanguageServer.cls` was not mutated (the mutants were scratchpad copies).
- mutation: AC 2, MCP test after its switch to `ci/catalogs.py dump`: `common.error.no-outcome` loses "still" -> RED: `mcp/test/approve.test.mjs` "the two answers the Planner fixed are the owner's words in the catalog" (pass 36, fail 1); `Common.cls` restored with `cp`, `git status --short` unchanged.
- cr: `test_not_ready_text.py` OK (4); `node --test test/approve.test.mjs` 37 passed; `npm run lint` rc 0 (the `no-outcome.spec.ts` header); `LanguageServer.cls` (doc comment only) compiled in the `e3016r` install.
- cr (F-14, after the last patch): `python-unit.test.sh` 2066 tests, no `FAIL:` or `ERROR:`; `static-checks.sh` rc 0; `wording-readme.test.sh`, `contract-step-2a.test.sh`, `container-scripts.test.sh` (worst RESULT text 1023, kept whole by the cut of 2000 with its remedy) and `addendum.test.sh` rc 0; `ci/mcp-tests.sh` rc 0 (162 tests).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The owner's not-ready and no-outcome texts are in `Common.cls`, the README's part 12 holds the two sentences, part 40 (IPM) holds the readiness check and its new sentence, `LanguageServer.State` opens "When the installer stopped waiting, its Java process" with its cap at 370, and the codes.json description says the message and the screen say "not known yet". Every pin follows the new words, each seen red first. The DW-792 pin builds the worst RESULT text (1023 characters) from the source and requires the 2000 cut to keep it whole with its remedy. The addendum test pins "the cut is now 2000 characters". GONE OPTION's comment holds the U-256 ruling, and the wait basis is a `deferred:` item routed to 30.3.

**Files changed.** `src/OcuDocket/Text/Common.cls`, `src/OcuDocket/Ops/LanguageServer.cls` (the texts and the cap); `contract/codes.json`; `docs/readme/12-second-dataset.md`, `docs/readme/40-ipm.md`; the tests `NotReadyTest`, `ErrorWriterTest`, `LanguageServerTest`, `python/tests/test_not_ready_text.py`, `python/tests/test_readme_second_dataset.py`, `ci/tests/{wording-readme,contract-step-2a,container-scripts,addendum}.test.sh`, `web/tools/contract-examples.mjs`, `mcp/test/approve.test.mjs`, `web/browser/no-outcome.spec.ts`, `web/browser/full-plan.spec.ts` (comment only).

**Review.** 16 findings (medium 1, low 15): 3 patched (the stale 350 in the NotStartedMessage doc, the 359 figure, the recorded real-API run), 1 deferred (a deterministic pin of the 370 cap), 12 rejected with their reasons in the Review Triage Log. Follow-up review recommended: false (no high, and fewer than two medium patched).

**Verification.** See `## Verification` (red-first, loop, once and mutation lines). Everything green; stack `e3016` is down.

**Residual risks.** The cap of 370 has no deterministic pin (deferred). Addendum E-131 still says 1003; the lead amends it to 1023. The GONE OPTION wait basis is missing and routed to 30.3.
