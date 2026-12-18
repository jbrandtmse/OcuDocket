---
title: "Say that the second dataset's figures were checked, now that S-7 is recorded"
type: 'feature'
created: '2026-12-14'
status: 'done'
baseline_revision: 'b473dd2e62b263a690adc32f9df62ba1cca7aca8'
baseline_commit: 'b473dd2e62b263a690adc32f9df62ba1cca7aca8'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-21-context.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** S-7 is recorded (the specs of Stories 21.5 and 21.6, Spec Change Log, 2026-12-14: both review sheets approved by the Contest Planner on the owner's explicit instruction, on an independent recompute from `data/second`'s CSV files). The README part still says only where the figures are, and the `NoClaim` tier 1 test still forbids any line that calls the second dataset's figures checked or reviewed.

**Approach:** Change the one sentence about `expected/second/2026-12-11/` in `docs/readme/12-second-dataset.md` so it also carries the recorded wording (lead ruling, inbox U-257). Narrow `NoClaim` so that exactly that wording, in the README's own text only (its parts under `docs/readme/` and the assembled `README.md`), passes, and a "by hand" claim fails everywhere. Update the README test's pin on the part.

## Boundaries & Constraints

**Always:**
- The new sentence, word for word (one sentence, US spelling, replacing "Its figures, worked by the same rules, are in `expected/second/2026-12-11/`."): "Its figures, worked by the same rules, are in `expected/second/2026-12-11/` and were checked against the CSV files by an independent recompute and a review."
- The recorded wording is the phrase "were checked against the CSV files by an independent recompute and a review". The test files build it from parts, as `CLAIM` is built today, so no test or helper line holds the claim words. No new line in any scanned file may match `CLAIM`, except the part's line.
- `NoClaim` keeps `CLAIM`, `_DATASET`, `_VERB` and `CLAIM_SKIP` unchanged. A line that matches `CLAIM` passes only if all four hold:
  - the file is a README part (`docs/readme/*.md`) or `README.md` (lead gate amendment 2026-12-14: Story 30.1's Bonus Table may use the same wording, and the release assembles `README.md` from the parts);
  - the line holds the recorded wording;
  - the line no longer matches `CLAIM` once that wording is removed;
  - the line does not say "by hand".
  Any line that names the second or generated dataset and says "by hand" fails, in every scanned file.
- The rest of the part is byte-identical. The part says "by hand" nowhere and holds "reviewed" nowhere. It holds "checked" once, inside the recorded wording.

**Never:**
- Say "by hand" in the part.
- Edit any of the following: `README.md` (the release assembles it); the Bonus Table or any other README part (Story 30.1, Epic 30); `expected/**`; `data/**`; either review sheet; `python/tests/second_expected.py`; `ci/readme.py`; any held file.
- Regenerate any expected file or sheet.
- Take on DW-777 (Story 30.1).
- Start a stack or use slot B (nothing here runs on an instance).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Recorded claim in its part | the tree after this story | `NoClaim` passes; `test_readme_second_dataset` passes and pins the new sentence | -- |
| The same claim in another file | the recorded sentence added to another tracked or untracked file | `NoClaim` fails, naming `<file>:<line>` | -- |
| A "by hand" claim in the part | ", and by hand" added to the part's sentence | `NoClaim` fails, naming `docs/readme/12-second-dataset.md:3` | -- |
| A "by hand" line elsewhere | a line naming the second dataset with "by hand", but no verb | `NoClaim` fails, naming the line | -- |
| Wording changed in the part | the phrase is reworded, e.g. "were checked against the data by a review" | `NoClaim` fails, naming `docs/readme/12-second-dataset.md:3`; the README test's sentence pin fails | -- |
| A second claim on the part's line | the recorded wording plus "the second dataset's figures were reviewed" | `NoClaim` fails: the line still matches `CLAIM` once the wording is removed | -- |

</intent-contract>

## Code Map

- `docs/readme/12-second-dataset.md:3` -- the paragraph line that ends "Its figures, worked by the same rules, are in `expected/second/2026-12-11/`.". It begins "The repository holds a second dataset", so after the edit the line matches `CLAIM` (measured). Nothing else in the part changes.
- `python/tests/test_second_dataset.py`:
  - :173-177 are `_DATASET`, `_VERB`, `CLAIM` and `CLAIM_SKIP` (`_bmad-output/`, `_bmad/`, `.claude/`).
  - :180-202 are `NoClaim` and its one test: `git ls-files --cached --others --exclude-standard`, skipping binary files.
  - The docstring says "AC 2: no repository text claims ..."; restate it as the new contract.
- `python/tests/test_readme_second_dataset.py`:
  - :1-9 is the docstring.
  - :115-119, `test_the_part_claims_no_check_or_review_and_no_other_dataset_installs`, asserts no "checked|reviewed" anywhere in the part. This goes red after the edit, so restate it.
  - :92-97 pin the expected folder; they still hold.
  - `from tests import dataset_cache` shows the import style for `from tests.test_second_dataset import ...`.
- Measured at planning, with the current `NoClaim` listing over this tree:
  - 0 lines match `CLAIM`.
  - 0 lines name the second or generated dataset together with "by hand".
  - 2 lines have a verb and "by hand" without a dataset: `ci/tests/addendum.test.sh:202` and `:400` ("Safari and Firefox are checked by hand"). The by-hand rule therefore needs the dataset phrase on the line.
  - The new line matches `CLAIM`, and with the wording removed it does not.
- Read only and unaffected:
  - `ci/readme.py` (no marker, no 3-digit number in the sentence);
  - `ci/tests/readme.test.sh`;
  - `ci/tests/release-tree.test.sh` (it copies `docs/readme/*.md`);
  - `ci/static-checks.sh:136-152` (absolute paths and ci-run markers).
  - No other test reads `12-second-dataset.md` or the old sentence (`git grep`).

## Tasks & Acceptance

**Execution:**
- `python/tests/test_second_dataset.py` -- next to `CLAIM`, add these constants:
  - `CLAIM_PLACES`, the README's own text: a path under `docs/readme/` ending `.md`, or `README.md`;
  - `RECORDED`, the recorded wording built from parts (for example `"were " + "check" + "ed against the CSV files by an independent recompute and a review"`);
  - `BY_HAND`, a case-insensitive line pattern: `_DATASET` with "by" + " hand" on one line, either order.

  In `NoClaim`:
  - Flag a line that matches `CLAIM` unless `allowed(name, line)` is true. `allowed` means: `name` is one of `CLAIM_PLACES`, `RECORDED in line`, `not CLAIM.search(line.replace(RECORDED, ""))`, and no "by hand".
  - Flag every `BY_HAND` line.
  - Keep one test method, renamed to say the claim is allowed only in the README's text and only in the recorded wording.
  - Restate the class docstring as the contract.
  - No line of this file may match `CLAIM` or `BY_HAND`.
- `docs/readme/12-second-dataset.md` -- replace the last sentence of line 3 with the sentence under Always. No other byte changes.
- `python/tests/test_readme_second_dataset.py`:
  - Import `RECORDED` from `tests.test_second_dataset` (one owner of the wording; Rule 2).
  - Add `SENTENCE = "Its figures, worked by the same rules, are in `expected/second/2026-12-11/` and " + RECORDED + "."`. Add a test that the part holds it once, and that the paragraph line ends with it.
  - Restate :115-119 (renamed) as follows:
    - the part holds "check"+"ed" exactly once, inside `SENTENCE`;
    - it holds no "review"+"ed" and no "by"+" hand";
    - keep the other-dataset-installs and ASCII assertions.
  - Update the docstring's list of pins.

- [x] [Review] U-257 (owner answer at=2026-12-15T02:42:53Z#795, KEEP with E21R-6's scope made true) -- `docs/readme/12-second-dataset.md:3` -- the part's sentence about the expected figures must read exactly: "Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review." (it replaces the earlier clause "... and were checked against the CSV files by an independent recompute and a review"; keep the sentence before it that names `expected/second/2026-12-11/` if it still reads true, so the folder stays named). Update the recorded wording everywhere it is pinned (`RECORDED` in `python/tests/test_second_dataset.py`, `RULED` in `python/tests/test_second_dataset_claim.py`, `test_readme_second_dataset.py`), built from parts as today so no test line holds the claim words; NoClaim allows exactly the new sentence in the README's own text and still forbids "by hand" (and the old wording, now nowhere). Show one mutation red per changed pin and record it under `## Verification`. Epic 30's Bonus Table row uses the same sentence; it is not this story's.

**Acceptance Criteria:**
- Given S-7 is recorded in the specs of Stories 21.5 and 21.6, when a reader opens `docs/readme/12-second-dataset.md`, then the sentence about `expected/second/2026-12-11/` is exactly the sentence under Always. The part says "by hand" nowhere. `git diff` of the part shows only that sentence changed.
- Given the tree after this story, when `NoClaim` runs:
  - it passes;
  - the recorded sentence copied into another file fails it, naming that file's line;
  - a "by hand" claim fails it, including in the part with the recorded wording;
  - a changed wording in the part fails it, naming `docs/readme/12-second-dataset.md:3`.
- Given the tree after this story, when `test_readme_second_dataset`, `python3 -I ci/readme.py check` and `bash ci/tests/readme.test.sh` run, then all pass. `README.md` and every other `docs/readme/` part are unchanged.

### Review Findings

Code review 1 (2026-12-14, full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 28 raw findings: 15 kept in 8 entries (2 medium, 6 low), all patched; 0 decision-needed; 0 deferred; 13 rejected (Audit 4's synonym half is rejected below, its suffix half kept). Fix-risk is low for every entry (tier 1 test code only; each change pinned by a table case and a recorded mutation). Footprint: in-story.

- [x] [Review][Patch] (medium) The recorded wording with "by hand" passes in README text when the line does not name the dataset (`flagged` returned False for `docs/readme/05-bonus.md` "Its figures " + RECORDED + ", by hand"; S-7 says never "by hand") [python/tests/test_second_dataset.py:238]
- [x] [Review][Patch] (medium) The recorded wording outside the README's text is caught only as a byte-exact copy on one line: recased, re-spaced or line-wrapped copies (a wrapped code comment) pass `NoClaim` (AC 2, "the recorded sentence copied into another file fails it") [python/tests/test_second_dataset.py:245]
- [x] [Review][Patch] (low) A suffix glued to the recorded wording ("a review" + "ed", "a review" + "er") passes in README text: `line.replace` erases the verb of a second claim, and the drifted wording counts as recorded [python/tests/test_second_dataset.py:233]
- [x] [Review][Patch] (low) The by-hand rule misses "by-hand", "by  hand" and "by<tab>hand" (QA's own check already uses `by\s+hand`) [python/tests/test_second_dataset.py:212]
- [x] [Review][Patch] (low) `allowed`'s recorded-wording clause is an equivalent mutant through `flagged` (no test can see it removed) [python/tests/test_second_dataset.py:231]
- [x] [Review][Patch] (low) Two QA assertions cannot fail on a product change: the ASCII and US-spelling test reads only its own literal `LAST_SENTENCE`, and `assertNotRegex(RECORDED, by\s+hand)` is implied by `assertEqual(RECORDED, RULED)` just above it [python/tests/test_second_dataset_claim.py:30]
- [x] [Review][Patch] (low) The README test holds the claim word literally (docstring "that its figures were check" + "ed", method name `..._were_check` + `ed_...`), against Always ("no test or helper line holds the claim words"); a re-wrap that puts the dataset's name on the line would turn `NoClaim` red [python/tests/test_readme_second_dataset.py:6]
- [x] [Review][Patch] (low) The module docstring of `test_second_dataset.py` still states the old contract ("no repository text makes the claim that AD-21 (c) forbids") [python/tests/test_second_dataset.py:6]

Rejected:
- `low` Edge+Audit+VG: in README text the recorded wording can be attached to another subject (the supplied dataset, another seed, the simulation outputs) -- tying the wording to its subject needs new guards; part 12's subject is pinned by `SENTENCE`, and Story 30.1's owner-approved row names the second dataset.
- `low` Audit: a second claim with a synonym verb ("verified") passes -- the contract keeps `CLAIM` unchanged.
- `low` Blind+Audit: For the lead (i) and (ii), Shared surfaces ("one part, one wording") and the matrix still describe the claim place before the lead's gate amendment; Auto Run Result "Files changed" omits the QA file and gives 2010 tests (QA: 2019) -- the fix edits the spec under review. For the lead: the gate amendment governs; the recorded wording may stand in any `docs/readme/*.md` part and in `README.md`, and fails everywhere else.
- `low` Blind: QA's own mutation showed the review's `[false]` verdict on the circular `SENTENCE` pin was wrong -- the fix edits the spec. QA closed the gap with `RULED`, a deliberate second literal of the wording (Rule 2: the copy exists so that a change of `RECORDED` together with the part still goes red).
- `low` Blind: the handoff to Story 30.1 names only the Bonus Table -- the fix edits the spec or the epic context. For the lead: any other public text kept in the repository (listing text, an article draft) that holds the recorded wording fails `NoClaim` by design; keep such text out of the repository or amend `CLAIM_PLACES`.
- `low` Blind: the cycle log's `report_error` row is not self-contained -- the cycle log is the lead's; this stage writes no cycle-log entries.
- `false` VG: AC 1's "only that sentence changed" and AC 3's "unchanged" clauses have no pinning test -- AC 1 and AC 3 have recorded mutations; the "unchanged" clauses are diff facts, verified at this review (`git diff --stat fd137f32` over the protected paths: only `docs/readme/12-second-dataset.md`, 1 line).
- `false` VG: the scan reads untracked files, so a stray local file can turn it red -- the matrix asks for "another tracked or untracked file"; behavior unchanged since 21.3.
- `false` VG: Story 30.1's Bonus Table row passes only once its Status column is dropped -- the owner's rules already drop that column; no defect in this story.
- `false` VG+Audit: the QA file is untracked and the spec still says NoClaim keeps one test method -- the lead commits QA's file; the second method is the first review's table-test patch.
- Merged into the kept entries above (same root cause): Edge 2 and 6 and Audit 2 (exact copies only); Edge 1 and Audit 1 (by hand in README text); Edge 3 and Audit 4 (suffix); Edge 5 and Audit 5 (by-hand variants); Blind 4 and VG 1 and 2 (QA assertions); Blind 5 and Audit 6 (literal claim words).

Code review 2 (2026-12-15, the U-257 rework re-review, `b473dd2e..dac6f3f3`; full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). The U-257 item is confirmed fixed: part 12's sentence is the owner's word for word, after the unchanged folder sentence, in plain ASCII and US spelling; the pins are built from parts; the retired wording fails; each changed pin has a recorded mutation. 23 raw rows (21 findings and 2 context notes) went into 7 entries (4 medium, 3 low): 6 patched, 1 deferred (routed), 0 decision-needed; 8 rejected. Fix-risk is low for every patch: tier 1 test code and this spec's `## Verification` only, each change pinned by a mutation. Footprint: in-story, except the deferred entry.

- [x] [Review][Patch] (medium) The retired-wording guard only matches from "were" onward. So the retired claim passes `NoClaim` on a line that does not name the dataset, in README text and elsewhere, in two cases: without "were", as Story 30.1's AC on `OCD-epic30` (`epics.md:7347`, `epic-30-context.md:30`) prescribes it; or cut short before "and a review" [python/tests/test_second_dataset.py:190]
- [x] [Review][Patch] (medium) The value of `RETIRED` is pinned only by itself. Every assertion that reaches `RETIRED_ANY` builds its input from `RETIRED`, so a typo in it silently turns the "old wording nowhere" guard off (Rule 19) [python/tests/test_second_dataset.py:190]
- [x] [Review][Patch] (medium) `allowed()` pins the recorded phrase, not the owner's sentence (U-257: "NoClaim allows exactly the new sentence"). In README text, a line that does not name the dataset passes in four cases: with another subject ("The supplied dataset's figures " + the phrase); with an added recompute claim (", and then all of them by a recompute"); with "most" changed to "all"; or with the wording wrapped and the hand words on its second line [python/tests/test_second_dataset.py:198]
- [x] [Review][Patch] (low) Two comments say the new wording is what the S-7 record allows. The record allowed the retired wording; U-257 fixed the new one [python/tests/test_second_dataset.py:183, python/tests/test_second_dataset_claim.py:15]
- [x] [Review][Patch] (low) No Verification command runs `test_second_dataset_claim.py`, the module that holds the one independent pin of the wording (`RULED`) [spec `## Verification`, Commands]
- [x] [Review][Patch] (low) The README test no longer pins the folder sentence once (the old `SENTENCE` held it), so a repeated folder sentence on line 3 passes both pins [python/tests/test_readme_second_dataset.py:118]
- [x] [Review][Defer] (medium) The S-7 record and the planning text still give the retired wording as the public one. U-257's scoping lives only in the cycle log and this spec. The places: Story 21.7's AC (`epics.md:6525`); `epic-21-context.md:24`; the S-7 record (`spec-21-5…md:165`, `spec-21-6…md:178`, "Public wording allowed from now on"), which also does not itemize enough to back "most" on its own; and Story 30.1's AC and context on `OCD-epic30`. Collateral written outside the repository (an article, the listing) could quote the retired wording [_bmad-output/planning-artifacts/epics.md:6525] — deferred: out of this stage's footprint (planning text and other specs); DW-787 `routed owner=burndown`

Patched (code review 2). Each change has a recorded mutation under `## Verification`; python-unit passes (2025 tests); `ci/static-checks.sh` gives rc=0; `ci/readme.py check` gives rc=0.
- `RETIRED` is now the retired wording's core, built from parts. It fails with or without "were" and "and a review", in every file.
- `RETIRED_CORE` in the QA module pins `RETIRED` independently.
- `RECORDED_SENTENCE` (the owner's whole sentence) is what `allowed()` requires in the README's text. On such a line, no other recompute word may stand.
- The two comments now name U-257.
- The Commands block runs `test_second_dataset_claim.py`.
- The README test pins the folder sentence as appearing once.

For the lead:
- Add a Spec Change Log line that names the clauses U-257 supersedes: Always ¶1 and ¶2, the Execution example of `RECORDED`, AC 1's "the sentence under Always", Decided in-stage 1 ("one sentence") and For the lead (iii). The rejection below leaves this spec's intent text alone.
- DW-787 names the lead's part: amend Story 21.7's AC in `epics.md` (Rule 5, apply and report), add a dated U-257 line to the S-7 records of 21.5 and 21.6, and re-run the epic-context compile. It also names the orchestrator's part: Story 30.1's AC and `epic-30-context.md` quote the retired phrase. After this review, `NoClaim` fails that phrase in any form in every scanned file.

Rejected (code review 2):
- `low` Blind: the spec's Always, AC 1, Execution, Decided in-stage 1 and For the lead (iii) still state the retired sentence. The fix edits this spec's intent text (see For the lead). Shared surfaces and Commands sit under `## Verification` and are patched.
- `low` Blind: the term "the week-by-week simulation's results" is defined in no other part, and the folder sentence and the new sentence read as two sets of figures. The wording is the owner's, word for word (U-257), and is not re-opened.
- `low` Blind: the `dev_complete` cycle-log row says `review_loop_iteration=1` against the frontmatter's 0, and drops fields. The cycle log is the lead's, and the frontmatter is the build's machine state.
- `low` Edge: outside README text, the recorded wording written with an HTML entity for the apostrophe, or as "simulations", passes the repository scan. No HTML or entity-escaped copy of README text is committed. The fix adds regex complexity for an unlikely case.
- `low` Edge: a form feed, lone CR, U+0085 or U+2028 before a retired-wording line makes `flagged_lines` report one violation under two line numbers. The test is red either way; only its message differs.
- `false` VG: `len(re.findall("checked", SENTENCE)) == 1` reads a constant. It goes red when `RECORDED` gains or loses the verb, and it is the premise that puts the part's one "checked" inside `SENTENCE`.
- `low` VG: AC 1's "only that sentence changed" and AC 3's "unchanged" have no pinning test. They are diff facts (rejected in code review 1): `git diff --stat b473dd2e` over the protected paths shows only part 12, 1 line.
- `low` VG: the scan reads untracked files. This behavior predates this diff and was rejected twice.

## Spec Change Log

- 2026-12-15 (lead, after the rework re-review): U-257 supersedes the earlier sentence wherever this spec still quotes it (Always, AC 1, Execution, Decided in-stage 1, For the lead (iii)); the governing text is the owner's sentence in the [Review] item, and the old wording is now refused everywhere (`RetiredWording`).

- 2026-12-15 (U-257 rework): the part's sentence about the figures now reads "Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review." after the unchanged folder sentence; the pins and the Verification mutation lines above follow it. Test counts: `test_second_dataset` 20, `test_readme_second_dataset` 17, `test_second_dataset_claim` 10.

- 2026-12-15 (lead): re-opened for one rework iteration, trigger owner_answer U-257 (KEEP, with the retro's E21R-6 scope made true: the simulation's results were reviewed, not recomputed). Only the [Review] item above is open.

- 2026-12-14 (lead, after review): where "For the lead" (i)/(ii), Shared surfaces and the Auto Run Result still say "one part, one wording" or 2010 tests, the lead's spec-gate amendment above governs: the recorded wording may stand in any `docs/readme/*.md` part and in `README.md`, exactly; it fails everywhere else (any case, spacing or line wrap), and "by hand" fails on any line that names the dataset or holds the wording. QA added `python/tests/test_second_dataset_claim.py` (9 tests); python-unit after review: 2020 tests PASS. For Story 30.1: a Bonus Table row may use the wording, and must not put "by hand" on the same line.

- 2026-12-14 (lead, spec gate): the place where the recorded claim may stand is widened from part 12 alone to the README's own text (`docs/readme/*.md` and `README.md`), because the orchestrator's S-7 condition 1 lets the Bonus Table (Story 30.1, Epic 30) use the same wording and the release assembles `README.md` from the parts. The wording, the "by hand" ban everywhere and the rest are unchanged. Add a matrix row and a mutation: the recorded wording in a file outside the README's text (for example a `docs/` file not under `docs/readme/`) fails `NoClaim`; in another `docs/readme/` part it passes. This resolves For-the-lead (i) and (ii).

## Review Triage Log

### 2026-12-14 -- Review pass
- verdicts: 18 findings -- high 0, medium 2, low 6, false 10, maybe-false 0
- findings:
  - `[false]` `[reject]` Blind: the README claim cannot be verified from the repo -- the wording is fixed by the lead's ruling U-257 and the recorded S-7 specs; the intent contract forbids changing it.
  - `[low]` `[reject]` Blind: the claim is not tied to the expected-file pins -- the story fixes the sentence only; a coupling test is new scope, and the sentence is a one-time record.
  - `[low]` `[reject]` Blind: `CLAIM` and `BY_HAND` are line-based and miss synonyms -- the contract keeps `CLAIM` unchanged; the fix adds machinery.
  - `[false]` `[reject]` Blind: `CLAIM_PLACES` is wider than part 12 -- the intent and the lead's 2026-12-14 gate amendment widen it to the README's own text.
  - `[false]` `[reject]` Blind: the `_HAND` clause in `allowed` is redundant -- the intent's four conditions name it; kept as written.
  - `[false]` `[reject]` Blind: the README test imports `RECORDED` from the other test -- Decided in-stage 4 (one owner of the wording); both import cleanly.
  - `[medium]` `[patch]` Edge: the recorded sentence alone, copied into another file, matches neither `CLAIM` nor `BY_HAND` and passes -- AC 2 and the matrix row fail it; patched: `flagged` also flags `RECORDED` outside `CLAIM_PLACES`.
  - `[low]` `[reject]` Edge: "a reviewed" after the recorded wording passes in another README part -- needs a README part that Epic 30 owns; part 12 is pinned by the README test; the fix adds a boundary regex for no reachable case.
  - `[false]` `[reject]` Edge: `CLAIM_PLACES` allows every README part -- the lead's gate amendment.
  - `[low]` `[reject]` Edge: `BY_HAND` is line-based and needs the dataset on the line -- Decided in-stage 3 (the two browser lines in `addendum.test.sh` must stay green).
  - `[medium]` `[patch]` Verification gap: `allowed()` is exercised only against a tree with one passing line, so dropping a clause ships green -- patched: a table test of `flagged` and `allowed`; three mutations recorded, each red.
  - `[false]` `[reject]` Verification gap: AC 3 has no mutation line -- AC 3's "unchanged" half is the diff-stat command; a fix would only edit this spec.
  - `[false]` `[reject]` Other: the `_HAND` clause of `allowed` is an equivalent mutant -- kept as the intent's fourth condition.
  - `[low]` `[reject]` Other: one assertion examines only constants -- harmless; the surrounding assertions read the part.
  - `[false]` `[reject]` Other: `SENTENCE` is built from `RECORDED`, a circular pin -- Decided in-stage 4; the owner-approved text is pinned by the part's sentence test against the literal part.
  - `[low]` `[reject]` Other: `NoClaim` skips outside a git tree -- pre-existing, unchanged by this story.
  - `[false]` `[reject]` Other: import coupling of the README test -- same as the Blind import finding.
  - `[false]` `[reject]` Intent audit: the checked-in `README.md` is a stub and the assembled README is not tested -- the intent forbids editing `README.md`; the release story owns assembly (For the lead (i)).

### 2026-12-15 -- Review pass (U-257 rework)
- verdicts: 9 findings (layers' duplicates merged into one row each) -- high 0, medium 1, low 7, false 1, maybe-false 0
- findings:
  - `[medium]` `[patch]` Edge+Blind+VG: the retired wording passes `NoClaim` on a line that does not name the dataset (README text and elsewhere) -- patched: `RETIRED_ANY` fails it in every file, also over several lines; two table assertions and one `flagged_lines` assertion; two mutations recorded, each red.
  - `[low]` `[patch]` Edge: the punctuation-free copy of the recorded wording is asserted only against a non-README file -- patched: asserted for the part, `README.md`, another file and a code file.
  - `[low]` `[patch]` VG: the new table assertions have no mutation line -- patched: the two mutations above.
  - `[low]` `[reject]` Blind+VG+Edge: the spec's Always, Design Notes, AC 1 and Auto Run Result still quote the old sentence or old counts -- the fix edits this build's spec; the `[x]` U-257 item and the Spec Change Log supersede them.
  - `[low]` `[reject]` Blind: the Commands block does not run `test_second_dataset_claim.py` -- fix edits the spec; the run is recorded in the Commands line's note and the Auto Run Result.
  - `[low]` `[reject]` Blind: `RECORDED_ANY` splits "simulation's" at the apostrophe, so "simulations results" would not match -- a reworded variant is not the recorded wording; no reachable harm.
  - `[low]` `[reject]` VG: the repo scan reads untracked files and skips outside git -- pre-existing since 21.3, rejected in code review 1.
  - `[low]` `[reject]` VG: the recorded mutation reverts cannot be re-run by a read-only reviewer -- not a defect; the patch's own mutations were run here.
  - `[false]` `[reject]` Intent audit (descriptive, 5 observations): the assembled `README.md` is not exercised -- the intent forbids editing `README.md`; the release assembles it, and `ci/readme.py check` and `readme.test.sh` pass.

## Design Notes

**Governing ADs.**
- AD-21:
  - Check (c): "a person has reviewed once (S-7)". The claim describes that recorded event.
  - Prevents: "a claim of an independent check that the tests do not make". The sentence claims no test. It states the one-time S-7 recompute and review, which the specs of 21.5 and 21.6 record. `NoClaim` keeps any other claim out.
  - No AC contradicts the Rule.
- AD-22: tier 1 only.
- Conventions row "README parts": the part is edited; `README.md` is not.

**Integration (Rules 1 and 2).** No new service or module. Integration ACs do not apply.
- Consumes: the S-7 record (21.5 and 21.6 Spec Change Logs), the 21.3/21.5 `NoClaim` and the 21.5 README test.
- Consumed-by: Story 30.1 (Bonus Table: see For the lead) and the release's assembled `README.md`.
- Extend, don't copy: `NoClaim` is extended in place. The README test imports `RECORDED` instead of restating the wording.

**Decided in-stage.**
1. The sentence stays one sentence: "... are in `expected/second/2026-12-11/` and were checked against ...". This is the smallest change that "also says" the claim in the ruled words.
2. "Only in the recorded wording" is tested as follows: the line holds the phrase, and once the phrase is removed the line is no longer a claim. A second claim on the same line still fails. The rest of the part's line is pinned by the README test.
3. The by-hand rule needs `_DATASET` on the line. This keeps the two legitimate browser lines in `addendum.test.sh` green (measured). A by-hand claim on the part's own claim line also fails through `allowed`.
4. `RECORDED` lives with `NoClaim`, its guard, and the README test imports it.

**Held files.** None needed. `test_second_dataset.py`, `test_readme_second_dataset.py` and part 12 are not in `held-files.txt` (checked 2026-12-14).

**Footprint extensions (not held).** Two existing files in `python/tests/` (Epic 33's footprint, not held), both Epic 21's own test files: `python/tests/test_second_dataset.py` and `python/tests/test_readme_second_dataset.py`. Part 12 is in Epic 21's footprint.

**Ledger inbox.** None.

**For the lead.**
- (i) **Release.** `README.md` is empty in the repository; `ci/release-tree.sh` assembles it in the release tree. If an assembled `README.md` is ever committed to a git tree, `NoClaim` flags its copy of the part's line. The AC allows the claim only in the part, so this story does not widen the list. Recommend that the release story (Epic 30) either keeps `README.md` uncommitted or gets the lead's amendment to allow the line in `README.md` when it is byte-identical to the part's line.
- (ii) **Story 30.1.** A Bonus Table proof that calls the second or generated dataset's figures checked or reviewed fails `NoClaim`. The row should point to part 12 instead of restating the claim.
- (iii) **Scope of the claim.** The S-7 record says the week-by-week simulation outputs were not independently recomputed (the review covered them). "an independent recompute and a review" is the ruled wording (U-257) and is used unchanged.

## Verification

Run each command in its own foreground call with `timeout: 600000`.
- `SCRATCH` is the session scratchpad. Files are named `e21-7-*`.
- `PY` is `python3.12`.
- No stack. No `rm -r`, and no `rm` on a computed path.

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p test_second_dataset.py` -- expected: OK (20 tests).
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p test_second_dataset_claim.py` -- expected: OK (12 tests after code review 2).
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p test_readme_second_dataset.py` -- expected: OK (17 tests).
- (loop) `python3 -I ci/readme.py check; echo rc=$?` -- expected: rc=0.
- (loop) `git diff --stat HEAD -- README.md docs/readme expected data _bmad-output/implementation-artifacts/review-sheet-second-dataset.md _bmad-output/implementation-artifacts/review-sheet-second-dataset-delta-chase.md python/tests/second_expected.py ci` -- expected: only `docs/readme/12-second-dataset.md`, 1 line changed.
- (once) `bash ci/tests/readme.test.sh` -- expected: no FAIL.
- (once) `bash ci/tests/python-unit.test.sh > "$SCRATCH/e21-7-python-unit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$SCRATCH/e21-7-python-unit.log"` -- expected: PASS. Name any DW-578 flake; do not fix it.
- (once) `bash ci/static-checks.sh > "$SCRATCH/e21-7-static.log" 2>&1; echo rc=$?` -- expected: rc=0.

**Shared surfaces:**
- `NoClaim`'s allowed set (as of code review 2): the README's own text (`docs/readme/*.md` and `README.md`); the one recorded sentence (`RECORDED_SENTENCE`); no other claim, recompute word or hand words on its line. The retired wording is allowed nowhere. `NoClaim` reads every tracked and unignored file, so any story that adds a claim line elsewhere fails it. Story 30.1's owner-approved Bonus Table row passes once its Status column is deleted.
- `test_readme_second_dataset`'s pinned sentences of part 12.
- The assembled `README.md` (release tree only).
- Standing criterion: every test added or changed passes on a fresh environment, in either order. Both files read only the repository; mutations are temporary edits, reverted with `git checkout --` or `cp`, and `git status --short` is confirmed unchanged after each.

**Planned mutations (Rule 19), one per AC part, each reverted:**
- AC 1: the old sentence restored in the part -> the README test's sentence pin red.
- AC 2 (elsewhere): a comment line `# The second dataset's figures ` + the recorded wording appended to `python/tests/second_expected.py` -> `NoClaim` red, naming `python/tests/second_expected.py:<n>`.
- AC 2 (by hand, no verb): a comment line `# the second dataset, by hand` appended to the same file -> `NoClaim` red (the `BY_HAND` branch).
- AC 2 (by hand): ", and by hand" inserted before the final period of the part's sentence -> `NoClaim` red naming `docs/readme/12-second-dataset.md:3`; the README test red.
- AC 2 (wording): "an independent recompute" changed to "a recompute" in the part -> `NoClaim` red naming `docs/readme/12-second-dataset.md:3`; the README sentence pin red.
- Rule 19 results (2026-12-14, each reverted by `cp` from the scratchpad; `git status --short` showed only the intended edits):
  - mutation: the old sentence restored in the part -> `test_readme_second_dataset` red (the sentence pin and the one-claim test).
  - mutation: a comment line `# The second dataset's figures ` + the recorded wording appended to `python/tests/second_expected.py` -> `NoClaim` red, naming `python/tests/second_expected.py:1059`.
  - mutation: a comment line `# the second dataset, by hand` appended to the same file -> `NoClaim` red, naming `python/tests/second_expected.py:1059` (the `BY_HAND` branch).
  - mutation: ", and by hand" inserted before the final period of the part's sentence -> `NoClaim` red naming `docs/readme/12-second-dataset.md:3`; the README test red (2 tests).
  - mutation: "an independent recompute" changed to "a recompute" in the part -> `NoClaim` red naming `docs/readme/12-second-dataset.md:3`; the README sentence pin red.
  - mutation: the recorded sentence in a new `docs/` file outside `docs/readme/` -> `NoClaim` red naming that file's line 1; the same line in a new `docs/readme/` part -> `NoClaim` green.
  - mutation: "the second dataset's figures were reviewed" added to the part's sentence -> `NoClaim` red naming `docs/readme/12-second-dataset.md:3`.
  - mutation: `flagged` stops flagging the recorded wording outside the README's text (the last line returns False) -> `test_flagged_confines_the_claim_to_the_readmes_text_and_the_recorded_wording` red.
  - mutation: `allowed` drops its `CLAIM_PLACES` clause (replaced by True) -> the same test red.
  - mutation: `allowed` drops its second-claim clause (replaced by True) -> the same test red.
- (U-257 rework) The recorded wording is now "were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review", after the part's unchanged folder sentence ("Its figures, worked by the same rules, are in `expected/second/2026-12-11/`."), as "Its expected figures " + wording + ".". `RECORDED` (`test_second_dataset.py`), `RULED` and `LAST_SENTENCE` (`test_second_dataset_claim.py`) and `SENTENCE` and `FOLDER_SENTENCE` (`test_readme_second_dataset.py`) hold it built from parts; `RECORDED_ANY` now parts the words by any punctuation; the table test adds the old wording (flagged) and a punctuation-free copy (flagged). Rule 19 results (2026-12-15, each reverted by `cp` from the scratchpad; `sha256` of the four touched files matched the pre-mutation tree after each, and `git status --short` showed only the intended edits):
  - mutation: "most" changed to "all" in the part -> `NoClaim` red naming `docs/readme/12-second-dataset.md:3`; the README sentence pin red; two `test_second_dataset_claim` tests red.
  - mutation: "most" changed to "all" in the part AND in `RECORDED` together -> `test_second_dataset` and `test_readme_second_dataset` green (as designed); `test_second_dataset_claim` `test_recorded_is_the_ruled_wording` and two more red (`RULED` pin).
  - mutation: ", and by hand" before the final period of the part's sentence -> `NoClaim` red naming `docs/readme/12-second-dataset.md:3`; the README sentence pin and the no-other-claim test red.
  - mutation: the folder sentence dropped from the part -> the README sentence pin red (it ends with `FOLDER_SENTENCE` + `SENTENCE`); two claim-test pins red.
  - mutation: "and the second dataset's figures were reviewed" added to the part's sentence -> `NoClaim` red naming `docs/readme/12-second-dataset.md:3`; two README tests red.
  - mutation: the old wording ("... by an independent recompute and a review") appended to the part as a sentence about the second dataset -> `NoClaim` red naming `docs/readme/12-second-dataset.md:3`; two README tests red.
  - mutation: the new sentence in an untracked `docs/` file outside `docs/readme/` -> `NoClaim` red naming `docs/<file>:1`.
  - mutation: `RECORDED_ANY` back to parting only by spaces -> `test_flagged_confines_the_claim_to_the_readmes_text_and_the_recorded_wording` red (the punctuation-free copy passes).
- (U-257 rework, review patch) `test_second_dataset.py` gains `RETIRED` and `RETIRED_ANY` (the replaced wording, built from parts): `flagged` and `flagged_lines` fail it in every file, README text included, also over several lines. Rule 19 results (2026-12-15, each reverted by `cp` from the scratchpad; `shasum` and `git status --short` matched the patched tree after each):
  - mutation: `flagged` stops testing `RETIRED_ANY` -> `test_flagged_confines_the_claim_to_the_readmes_text_and_the_recorded_wording` red.
  - mutation: `flagged_lines` drops its whole-file `RETIRED_ANY` search -> `test_flagged_lines_finds_the_recorded_wording_over_two_lines_outside_the_readmes_text` red.
- AC 3: covered by the AC 1 and AC 2 mutations; `ci/readme.py check` and `readme.test.sh` run as evidence.
- (QA) `python/tests/test_second_dataset_claim.py` (new, 9 tests): pins the ruled wording by its own literal (apart from `RECORDED`), the anchored README-text path pattern, and the by-hand rule in both orders and any case. Rule 19 results (2026-12-14, each reverted by `cp` from the scratchpad; `git status --short` showed only the new test file after each):
  - mutation (AC 1): the sentence cut back to the old one in the part -> `test_readme_second_dataset` red (2 tests) and 2 QA tests red.
  - mutation (AC 1, wording owned twice): "an independent recompute" changed to "a recompute" in the part AND in `RECORDED` together -> `test_readme_second_dataset` and `test_second_dataset` stayed green (the gap); the QA wording tests went red (3 tests).
  - mutation (AC 2, place): `CLAIM_PLACES` unanchored (`README\.md|docs/readme/.*\.md`) -> `test_second_dataset` stayed green (the gap); the QA path tests went red (2 tests).
  - mutation (AC 2, by hand): `BY_HAND` keeps one word order only -> `test_second_dataset` stayed green (the gap); the QA by-hand test red.
  - mutation (AC 2, elsewhere): the sentence copied into an untracked `docs/` file outside `docs/readme/` -> `NoClaim` red naming `docs/<file>:1`.
  - mutation (AC 2, by hand in the part): ", and by hand" before the final period -> `NoClaim` red naming `docs/readme/12-second-dataset.md:3`; two README tests red.
  - mutation (AC 3): a figure marker naming no plug-in added to the part's line -> `python3 -I ci/readme.py check` rc=1, naming `docs/readme/12-second-dataset.md:3`.
- (code review 1) `test_second_dataset.py` now has `HAND`, `RECORDED_EXACT`, `RECORDED_ANY` and `flagged_lines`; `NoClaim` scans with `flagged_lines` (20 tests). Rule 19 results (2026-12-14, each reverted by `cp` from the scratchpad; `shasum` and `git status --short` matched the patched tree after each):
  - mutation (AC 2, by hand in README text): `flagged` sends only `CLAIM` lines through `allowed` and passes recorded-wording lines in README text -> `test_flagged_confines_the_claim_to_the_readmes_text_and_the_recorded_wording` red (`docs/readme/12-second-dataset.md`: the recorded wording with the hand words).
  - mutation (AC 2, elsewhere, wrapped): `flagged_lines` drops its whole-file search -> `test_flagged_lines_finds_the_recorded_wording_over_two_lines_outside_the_readmes_text` red (`[] != [2]`).
  - mutation (AC 2, elsewhere, case and spacing): `RECORDED_ANY` made the exact, case-sensitive wording -> the table test and the `flagged_lines` test red.
  - mutation (AC 2, wording): `RECORDED_EXACT` loses its `(?!\w)` end -> the table test red (a "review" + "ed" suffix allowed in a README part).
  - mutation (AC 2, wording): `allowed`'s exact-wording clause replaced by True -> the table test red (the recased wording allowed in a README part).
  - mutation (AC 2, by hand): `HAND` back to the literal two words with one space -> the table test red (`by-hand`).
  - mutation (AC 1, US spelling): "catalog" changed to "catalogue" in the part -> `test_second_dataset_claim` `test_the_paragraph_line_is_plain_ascii_in_us_spelling` red.
  - mutation (AC 1, by hand in the part): "by-hand" inserted in the part's line 3 -> `test_readme_second_dataset` `test_the_part_makes_no_other_claim_and_no_other_dataset_installs` red (the `HAND` assertion; the old literal missed the hyphen).
- (code review 2) Changes, and what they replace:
  - `test_second_dataset.py`:
    - `RECORDED_SENTENCE` is "Its expected figures " + `RECORDED` + ".". `RECORDED_EXACT` now matches that whole sentence, and its closing period replaces the `(?!\w)` end.
    - `RECOMPUTE`: in the README's text, the recompute word stands only inside that sentence. It is a trigger in `flagged` and a clause of `allowed` on the rest of the line.
    - `RETIRED` is cut to the retired wording's core, "against the CSV files by an independent recompute", built from parts. So the retired wording fails with or without "were" and "and a review".
  - `test_second_dataset_claim.py` pins `RETIRED` by its own literal, `RETIRED_CORE` (12 tests).
  - `test_readme_second_dataset.py` imports `RECORDED_SENTENCE` and pins the folder sentence as appearing once.

  Rule 19 results (2026-12-15). Each mutation was applied by a driver in the session scratchpad, all three modules were run, and the file was restored by copy. After each, the `sha256` of both touched files and `git status --short` matched.
  - mutation: `RETIRED` back to the rework's "were ... and a review" value -> `test_second_dataset_claim` `test_retired_is_the_core_of_the_retired_wording` and `test_the_retired_wording_is_flagged_with_or_without_its_first_and_last_words_in_every_file` red.
  - mutation: `RETIRED` drifts ("files" to "file") -> the same two tests red. `test_second_dataset` stays green, because its assertions are built from `RETIRED`.
  - mutation: `RECORDED_EXACT` back to the bare phrase -> `test_flagged_confines_the_claim_to_the_readmes_text_and_the_recorded_wording` red.
  - mutation: `allowed` drops its recompute-in-rest clause -> the same test red.
  - mutation: `flagged` drops the README-text recompute trigger -> the same test and `test_flagged_lines_finds_the_recorded_wording_over_two_lines_outside_the_readmes_text` red.
  - mutation: the folder sentence repeated in the part -> `test_readme_second_dataset` `test_the_part_holds_the_recorded_sentence_once_at_the_end_of_its_paragraph` red.
  - Re-run after the patch, still red:
    - `flagged` stops testing `RETIRED_ANY`;
    - `flagged_lines` drops either of its whole-file searches;
    - `allowed` drops its `CLAIM_PLACES` clause, its second-claim clause or its hand-words clause.
  - Equivalent: `allowed` dropping its exact-sentence clause turns no test red. In the README's text, a line without the exact sentence keeps the recompute word in its rest. The clause is kept as the intent's second condition, as code review 1 kept the `_HAND` clause. This line replaces code review 1's "`allowed`'s exact-wording clause replaced by True -> the table test red" line.

## Auto Run Result

Status: done
Blocking condition: none

**Summary (U-257 rework pass).** Part 12's expected-figures sentence now reads "Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review." after the unchanged folder sentence. `RECORDED`, `RULED`, `SENTENCE` and `FOLDER_SENTENCE` follow it, built from parts. `NoClaim` allows exactly that wording in the README's own text, and fails the retired wording and "by hand" in every file.

**Files changed.**
- `docs/readme/12-second-dataset.md`: line 3 (one line).
- `python/tests/test_second_dataset.py`: `RECORDED`, `RECORDED_ANY` (any punctuation), `RETIRED` and `RETIRED_ANY`; table and `flagged_lines` assertions.
- `python/tests/test_readme_second_dataset.py`: `FOLDER_SENTENCE`, `SENTENCE`, the ending pin.
- `python/tests/test_second_dataset_claim.py`: `RULED` and `LAST_SENTENCE`.
- This spec (the item, Verification mutation lines, triage log).

**Review.** 9 findings: 3 patched (1 medium, 2 low), 0 deferred, 6 rejected with reasons in the triage log. Follow-up review recommended: false (no high patched).

**Verification.** `test_second_dataset` OK (20); `test_readme_second_dataset` OK (17); `test_second_dataset_claim` OK (10); `ci/readme.py check` rc=0; `ci/tests/readme.test.sh` rc=0, no failing line; `git diff --stat` over the protected paths shows only part 12 (1 line); `ci/tests/python-unit.test.sh` PASS (2023 tests); `ci/static-checks.sh` rc=0.

**Residual risks.** None known. Epic 30's Bonus Table row must use the same sentence, or the retired wording fails `NoClaim`.
