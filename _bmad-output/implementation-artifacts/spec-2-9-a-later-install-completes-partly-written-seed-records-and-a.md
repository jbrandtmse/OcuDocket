---
title: 'Story 2.9: A later install completes partly written seed records, and a refusal says what remains'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: 'a9ea103be34358bb64dcde5ef8bd2fda776b5022'
baseline_commit: 'a9ea103be34358bb64dcde5ef8bd2fda776b5022'
review_loop_iteration: 0
followup_review_recommended: false
context: []
warnings: [oversized]
deferred:
  - summary: >-
      Holds and Inspect branches without a test: a missing key, an object or array value, a not-found read and another failed read.
    evidence: |-
      Only string values and a numeric form are exercised; the other branches need a fault on a live data API.
    location: >-
      src/OcuDocket/Ops/SeedDeclaration.cls (Holds, Inspect)
    severity: medium
  - summary: >-
      The declared flag and the IsOurs guard of the remains sentence have no executed refusal test.
    evidence: |-
      InstallerTest pins the source text; a refusal at a gate while the residue of an earlier refusal exists, and a foreign account of the service account's name, are not run on a stack.
    location: >-
      src/OcuDocket/Ops/Installer.cls (Install, WithRemains)
    severity: medium
  - summary: >-
      A partly written seed may be refused if the product normalizes a stored value (Numeric scale, NULL against an empty string).
    evidence: |-
      Not measured; no shipped seed has such a key yet. Settle it by writing and reading back a seed record with those values when Story 7.1 ships its first seed.
    location: >-
      src/OcuDocket/Ops/SeedDeclaration.cls (Holds)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** `SeedDeclaration.Apply` creates a seed file's records one by one through the data API, outside the package's rollback, so a seed that stops partway leaves some records, and every later install then stops with `OtherStateMessage` (R-17). A first install refused after the declarations ran can also leave the service account, the custom object `OcuSetting` and its records, and its message does not say so (DW-27).

**Approach:** A seed object that holds some of its file's records, each with the file's values, is completed by the next install; every other partial state still stops it. A first install refused once the declarations began appends one sentence to its stop: what may remain, that running the install again completes it, and, on Docker, that one can start again on a new volume. AD-12's order and the wider U-10 limit stand (owner ruling U-34).

## Boundaries & Constraints

**Always:**
- The seed rule, by the number of rows the object's table holds: none, every file record is created (as today); exactly the file's number, left as it is, no record read (as today); some, fewer than the file's, and every row's uid is a file uid whose stored record holds the file's value for every key the file's record names: only the missing file records are created, in file order, then the count is checked as today (`CountMessage`); any other state stops with `OtherStateMessage` and creates nothing.
- Values are compared through the data API (`DataApi.Get`, the way the records were written); keys the product adds (times, ids) are not compared; two values that are both valid numbers compare as numbers (so 90 and 90.00 agree), others as strings. A held uid the data API answers not-found for counts as a record that is not the file's; any other failed read stops the install with that read's error.
- The remains sentence is appended (one space after the stop's text) only when all hold: the install failed, no earlier install has ended, the run reached the declaration step, and the service account exists and is OcuDocket's (`ServiceAccount.IsOurs()`), checked before the failure path's own clean-up. A refusal before the declarations, a refused repeat, and a conflict on the account name keep their message unchanged.
- The sentence names the account from `ServiceAccount.#Name` and the custom objects of the loaded custom-object declarations (step on), in class-name order: "the custom object OcuSetting with its records" for one, "the custom objects A, B and C with their records" for several.
- Message texts are class parameters beside their siblings, plain and factual, US spelling. Both new texts are veto items (public text); propose exactly these, which the lead puts to the owner:
  - `SeedDeclaration.OtherStateMessage` keeps its first sentence and gets this second one: "A later install adds the missing records only when each record already there is one of the file's, with the file's values."
  - `Installer.RemainsMessage` = "The install stopped after it began writing to the product, so the service account {account} and {objects} may remain. Running the install again completes them; on Docker, you can instead start again on a new volume."
- The Docker path's `RESULT FAILED` line carries the whole stop with the sentence: the cut in `docker/after-start.cos` moves from 500 to 1000 characters.
- Destructive and install-level checks (a partial seed, a refused install) run only on throwaway stacks that the check starts and removes (`ci/stack.sh`, `ci/install-tier.sh`), never on slot A.

**Never:**
- Change AD-12's order (gates that write nothing, then declarations, then the dataset load), or add a delete of custom objects, records or the account to the failure path.
- Read, change or delete a record of a full seed set (count equals the file's), or replace or delete any record in a partial one.
- Edit `demo/**`, `README.md` or `docs/readme/**` (the README makes no claim this story changes).
- Change `ci/seams.txt`, `SeedDeclaration.Apply`'s signature or the text `..RunDeclarations()` in `Install()` (`InstallerTest` finds it by that text).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Empty seed | 0 rows, file of N | N created | as today |
| Full seed | N rows | left; no record read | as today |
| Partial, all match | k (0<k<N) rows, each a file uid with the file's values | the N-k missing created in file order; N rows after | `CountMessage` if the count is not N afterwards |
| Partial, foreign uid | k<N rows, one uid not in the file | nothing created | `OtherStateMessage` (the existing Carrier test) |
| Partial, other value | k<N rows, one file uid with another value | nothing created | `OtherStateMessage` |
| More than the file | rows > N | nothing created | `OtherStateMessage`, as today |
| First install refused after declarations (IPM, Docker) | figure differs after the load | stop text, then the remains sentence (account, `OcuSetting` with its records) | install refused, as today |
| Run again after that refusal (IPM) | residue of the refusal, cause removed | install succeeds; `OcuSetting` holds `minimum-days` 21 in one record; the account holds its two roles | none |
| Refused before the declarations | `--ipm manifest` | message unchanged, no remains sentence | as today |
| Refused repeat after declarations | earlier install ended, seed with another value | `OtherStateMessage` via `Declaration.FailedMessage`, no remains sentence | as today |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/SeedDeclaration.cls:1-46` -- class doc (the none/exact/other rule), `OtherStateMessage` L19, `Apply` L28-46 (count branches at L33-35; creation loop L38-41; `CountMessage` check L43-44); `Count()` by SQL L74-80; `Fill` L83-89. The change lives in `Apply` plus one private helper; `Records()` is unchanged.
- `src/OcuDocket/Ops/SettingDeclaration.cls:31-41` -- reuse pattern: `DataApi.Get(path, uid, .record)`, `CodedError.CodeOf(sc) = "not-found"`; `Defaults()` L19-28 is the pattern for walking `Subclasses.Loaded(<base>)` and `$Parameter`.
- `src/OcuDocket/Product/DataApi.cls:10-37` -- `Get`, `Create`, `Delete`, `PathOf`.
- `src/OcuDocket/Ops/Installer.cls:62-123` -- `Install()`: doc comment L62-69 (states the E-107 limit; restate it), `RunDeclarations` call L90, failure path L99-121 (`ServiceAccount.Remove()` at L100; the append goes before L99). Message parameters L29-33 are the siblings for `RemainsMessage`.
- `src/OcuDocket/Ops/ServiceAccount.cls:12, 96-108, 140` -- `#Name`, `Remove()`, `IsOurs()`.
- `src/OcuDocket/Ops/CustomObjectDeclaration.cls:13-14` -- `ObjectName` of each custom-object declaration (step 0 ships only `OcuSettingObject`; step 1 adds three).
- `src/OcuDocket/Core/Declaration.cls:18, 69-81` -- `FailedMessage` wraps a declaration's stop (`the declaration {class} failed.`); `ApplyOne` strips a repeated "OcuDocket was not installed: " start: the precedent for rebuilding a stop from `GetOneStatusText`.
- `docker/after-start.cos:6` -- `$Extract(why,1,500)` on the `RESULT FAILED` line.
- `src/OcuDocket/Test/Product/SeedDeclarationTest.cls` -- tier 2; probe made at run time from XData with `ClassFixture.Source/Create/Remove`; its one test asserts the first sentence of `OtherStateMessage` (stays valid).
- `src/OcuDocket/Test/Product/SettingDeclarationTest.cls:58-80` -- precedent for `zz-` records in `OcuSetting`, removed with `DataApi.Delete`.
- `src/OcuDocket/Test/Ops/InstallerTest.cls:59-100` -- order pins by source text (`..RunDeclarations()` at L71).
- `ci/install-tier/adapter.sh` -- probe object `OcuZzSeed` and seed `ZzSeed` of three records (L36-80); `state_lines` L84-96; the refused-repeat block L254-305 is where the new seed rows go, before the restore (L307).
- `ci/install-tier/ipm.sh:568-592` -- `case_figures` (`write_figures_probe`, `ipm_blocks`, `nothing_remains figures "service=1 custom=2"`); `case_manifest` L356; the clean case's settings and roles reads L190-225 (`RES roles`) and `step1_state` (`lib.sh:738-760`) to reuse for the rerun; header L1-57.
- `ci/install-tier/stops.sh:55-80` -- `stops_figures`: `stops_state figures "<exact failed text>"` (L79) and the RESULT line check (L77); header L1-19.
- `ci/install-tier/lib.sh:857-882` -- `installer_text` reads any parameter of `Installer`, `Figures`, `AfterInstall` and fills `{name}=value` pairs.
- Spine `ARCHITECTURE-SPINE.md:558` (Declarations row); addendum E-107 (L211), E-124 (L242), section 3 line (L265), section 6 row (L339); last E row is E-130. `ci/tests/addendum.test.sh` pins rows with `has(<n>, ...)` and a mutant each (L202, L394-405).

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Ops/SeedDeclaration.cls` -- add the partial branch of the rule (the first two Always rules): uids by SQL `SELECT uid FROM SC_Data.<ObjectName>`, each checked against the file and read with `DataApi.Get`; create only the missing file records; amend `OtherStateMessage`'s second sentence; restate the class doc -- R-17, DW-27.
- `src/OcuDocket/Ops/Installer.cls` -- `Parameter RemainsMessage`; a class method that fills `{account}` and `{objects}` (walks `Subclasses.Loaded("OcuDocket.Ops.CustomObjectDeclaration")` like `SettingDeclaration.Defaults`); in `Install()` set a flag in the same statement that calls `..RunDeclarations()`, and before the failure path rebuild the error as its `GetOneStatusText` plus one space plus the sentence when the third Always rule holds; restate the doc comment's limit -- DW-27.
- `docker/after-start.cos` -- `RESULT FAILED` cut 500 to 1000 -- the stop with the sentence fits (DW-27, Docker path).
- `src/OcuDocket/Test/Product/SeedDeclarationTest.cls` -- two tests over `OcuSetting` with run-time probes whose `Records()` returns every row the table holds (uid and `settingValue` by SQL) plus new `zz-seed-` records: (a) two missing records are created and read back with the file's values, the count rises by two; (b) one held row given another value in the file, one `zz-` record missing: `Apply` stops with `OtherStateMessage` and creates nothing. Each test deletes its `zz-` records and its probe whatever happens; header updated -- tier 2 pins of AC 1 and AC 2.
- `ci/install-tier/adapter.sh` -- after the refused-repeat block: (1) `zz-seed-1`'s `zzLabel` changed and `zz-seed-3` deleted through the data API, `Installer.Install()` returns the stop naming `OcuZzSeed` with `OtherStateMessage` and no remains sentence, the seed is `2|zz-seed-1,zz-seed-2`; (2) the label put back, `Install()` returns 1 and the seed is `3|zz-seed-1,zz-seed-2,zz-seed-3`; header updated -- end-to-end pins of AC 1, AC 2 and AC 5 (repeat).
- `ci/install-tier/ipm.sh` -- `figures`: the output also holds `installer_text RemainsMessage account=ocudocket_service "objects=the custom object OcuSetting with its records"`; then `write_figures_probe "$sdir" match` and the README blocks again: `Activate SUCCESS`, 17 CHECK lines, `OcuSetting` one record `minimum-days` 21, the account exactly its two roles (print `figures_rerun_seconds=`); `manifest`: the output holds no remains sentence; header updated -- AC 3, AC 4, AC 5.
- `ci/install-tier/stops.sh` -- `figures`: `failed` equals `OcuDocket could not be installed: the package did not load: <figure stop> <remains sentence>` and the one `RESULT FAILED` line holds both whole; header updated -- AC 3 on Docker.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md` (Declarations row), `.../addendum.md` (same folder), `ci/tests/addendum.test.sh` -- the row says a later install completes a partly written seed set and a refusal after the declarations ran says what may remain (`[AMENDED 2026-12-03, Story 2.9, U-34]`, `lint_spine.py` ok); one new addendum row (the next free E number, E-131 at planning) with what this story measured (the two seed cases, both messages and their lengths, the rerun and its seconds); section 6's row cites it; E-107, E-124 and section 3 stay as measured history; `addendum.test.sh` gets a `has(<n>, ...)` and one mutant for the new row -- Rule 20 record.

**Acceptance Criteria:**
- AC 1: Given a seed object holding some of its file's records, each with the file's values, when a later install runs (`Installer.Install()`), then it creates only the missing records and succeeds, and the object holds exactly the file's records (DW-27, R-17).
- AC 2: Given a seed object holding fewer records than its file, one of them not the file's or with another value, when the install runs, then it stops with `OtherStateMessage` and the object is unchanged.
- AC 3: Given a first install refused after the declarations ran (a figure that differs, on IPM and on Docker), when it reports the refusal, then the stop is followed by the remains sentence naming `ocudocket_service` and the custom object `OcuSetting` with its records, saying that running the install again completes them, or, on Docker, to start again on a new volume; on Docker `failed`, install.sh's line and the `RESULT FAILED` line carry it whole (DW-27).
- AC 4: Given the IPM refusal of AC 3, when the README's blocks run again with the cause removed, then the install succeeds with one `minimum-days` record of 21 and the account holding exactly its two roles.
- AC 5: Given a refusal before the declarations (`--ipm manifest`) or a refused repeat (AC 2 on the adapter stack), when it reports, then its message carries no remains sentence.
- [Lead] Rule 20: append the memlog decision for the Declarations row (`memlog.py append ... --type decision`) in the bookkeeping commit; put both proposed message texts to the owner as the veto item.

### Review Findings

Code review 2026-12-03 (first review; full tier: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 41 raw findings, 9 entries kept, 1 deferred, the rest rejected below).

- [x] [Review][Patch] (med, fix-risk low: one parameter, every check reads it from source) The remains sentence's "Running the install again completes them" sits after a stop whose own advice is a clean instance (the figure stop) or whose cause a rerun repeats (the seed's `OtherStateMessage`): a refused user reads two next steps, and the rerun it suggests fails the same way; the Docker clause names no command. Reworded within U-48 (plain, factual, only what AC 4 measured): "A later install that succeeds on this instance completes them; on Docker, you can instead start again on a new volume (docker compose down -v, then ./install.sh)." The first sentence is unchanged. The `## Boundaries & Constraints` quote of the old words is superseded; the veto item U-48 should carry these. [src/OcuDocket/Ops/Installer.cls:37]
- [x] [Review][Patch] (med, fix-risk low: one assertion) `InstallerTest` pins the declaration-step flag only before `RunDeclarations()`: moved above the gates, the local account or IRIS BI it passes every test, and a gate refusal over an earlier refusal's residue would carry the sentence. Added `flag > analytics`. [src/OcuDocket/Test/Ops/InstallerTest.cls:117]
- [x] [Review][Patch] (med, fix-risk low: test only) `Apply`'s stop on a failed read (`If $$$ISERR(sc) Quit sc` after `Inspect`) has no test: removed, `Apply` creates the missing records over a failed read. Added a tier 2 probe whose `Inspect` fails after marking a row held, and `TestAFailedReadStopsTheSeedAndCreatesNothing`. [src/OcuDocket/Ops/SeedDeclaration.cls:43]
- [x] [Review][Patch] (med, fix-risk low: one check) AC 4's rerun does not check that the refusal left what the sentence names: `nothing_remains figures "service=1 custom=2"` passes with no residue, so a delete added to the failure path (the spec's Never) leaves AC 4 green. `--ipm figures` now requires `RES service 1` and `RES custom 2` before the rerun. [ci/install-tier/ipm.sh:600]
- [x] [Review][Patch] (low, fix-risk low: test only) The comma list of three or more objects in `Installer.Remains()` never runs (one object on IPM and Docker, two on the adapter). Added `InstallerTest.TestRemainsListsEveryLoadedCustomObject` with two step-0 probe declarations, never applied. [src/OcuDocket/Ops/Installer.cls:160]
- [x] [Review][Patch] (low, fix-risk low) The "no remains sentence" checks can pass vacuously: the adapter hard-codes the sentence's start, `--ipm manifest` greps the output of `installer_text` even when it failed, and `first_foreign` / `first_gate` do not confirm that the install-ended record is gone (so `'earlier` could keep the sentence off instead of the guard each row tests). The start now comes from the source with a non-empty check, and both cases print and require `RES ended 0`. [ci/install-tier/adapter.sh, ci/install-tier/ipm.sh:382]
- [x] [Review][Patch] (low, fix-risk low) The spine's Declarations row reads as if an empty or full seed set stops ("stops on any other state"); the code leaves a full set unread and fills an empty one. Restated within the row's 500 characters. [ARCHITECTURE-SPINE.md:558]
- [x] [Review][Patch] (low, fix-risk low) E-131 is stale: it says the numeric branch is not run (two tier 2 tests run it), calls the flag's role inference (the adapter's gate case measures it), omits QA's four `Holds`/`Inspect` tests and three first-install refusals, and its message lengths change with the reword. Updated, with `addendum.test.sh`'s `has(131, ...)`. [addendum.md:249]
- [x] [Review][Patch] (low, fix-risk low) `Inspect`'s "The table of ... could not be read." is a literal, while the spec puts message texts in class parameters beside their siblings. Moved to `Parameter ReadMessage`, same words. [src/OcuDocket/Ops/SeedDeclaration.cls:69]
- [x] [Review][Defer] A seed value the product stores in another form (a `Numeric` rounded to its scale of 2, E-130; an empty value) never matches the file, so a partial seed holding it is refused [src/OcuDocket/Ops/SeedDeclaration.cls:94] — deferred: the root cause is DW-124 (wontfix-accepted, reopen_if a partial seed with the file's values is refused); occurrence appended. Settled by Story 7.1 writing and reading back its first seed's values.

Rejected:
- false: `Get` answering a body that is not JSON escapes as `<INVALID OREF>` — `Declaration.ApplyOne` catches it and stops the install with the declaration's message.
- false (as a hermeticity defect): the adapter's partial-seed row expects `minimum-days 14` from an earlier row — the adapter case is one ordered scenario on its own stack, like the refused-repeat rows before it.
- low, spec-bound: numbers compare as numbers for String attributes too ("007" and "7"), wider than U-34's "same value" — the spec's second Always rule states it.
- low, spec-bound: `OtherStateMessage`'s second sentence also shows when the object holds more than the file, and names no blocking uid — the text is the spec's (veto); naming the uid adds plumbing for a seed that does not ship yet.
- low, spec-bound: AC 4 reruns the `ipm-package` block only — Design Notes record it; the second `ipm-manager` "failure" is the harness's own `Activate SUCCESS` check.
- low, spec-bound: section 3's "No test forces either refusal" — the spec keeps section 3; inside the package manager's transaction no test forces either refusal.
- low, spec-bound: the README does not mention the sentence — the spec's Never; after the reword the README's "says to install on a clean instance" stays true.
- low, spec-bound: `WithRemains` keeps only the first error's text and code 5001 — the spec says to rebuild it from `GetOneStatusText`.
- low, theoretical: the sentence names an account the clean-up then removes, outside a transaction — every first install runs inside the package manager's transaction, which keeps the account (E-124).
- low, theoretical: a seed file listing a uid twice; a row fetch failing mid-scan; a row with an empty uid; no custom-object declaration loaded — none reachable with the shipped declarations and the product's uid key.
- low: the stop plus the sentence over 1000 characters on Docker — install.sh's line measured 755 after the reword (step 0; the sentence is 56 characters longer with step 1's four objects); reopen if a `RESULT FAILED` line is measured at 1000.
- maybe-false, would be low: a demo-host first install refused after the declarations may leave the shared account, which the sentence does not name — the demo starts on a new volume.
- low: the spec's frontmatter deferrals and Auto Run Result are stale against QA's tests, and DW-122 and DW-123 are still open — build-auto's sections and the lead's adjudication; QA's four tier 2 tests and three adapter refusals are the evidence.

## Spec Change Log

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 26 findings (blind 11, edge 8, verification-gap 7), grouped into the rows below by root cause — high 0, medium 3 groups, low 10 groups, false 0, maybe-false 1 group
- findings:
  - `[low]` `[patch]` InstallerTest flag-order assertion passes when the flag line is missing (`$Find` 0) (blind, edge, gap) — added `flag > 0` assertion.
  - `[medium]` `[patch]` `Holds` numeric branch has no pinning test (blind, gap, intent) — added `SeedDeclarationTest.TestNumbersAgreeAsNumbersWhateverTheirForm` with a mutation line, red observed.
  - `[medium]` `[defer]` `Holds` missing-key, object/array and `Inspect` not-found and other-read-failure branches untested (blind, gap, intent) — deferred; needs a fault on a live data API.
  - `[medium]` `[defer]` the `declared` flag and the `IsOurs()` guard have no executed refusal test (a gate refusal with residue present; a foreign account of the name) (gap, intent) — deferred; `InstallerTest` pins the text, the manifest row cannot show it (E-131).
  - `[maybe-false]` `[defer]` the product may normalize a stored value (Numeric scale rounding, a NULL or empty key omitted) so a genuine partial seed is refused (edge, blind) — deferred; unmeasured, no shipped seed has such a key yet.
  - `[low]` `[reject]` plural and zero-object `Remains()` wording untested; zero objects unreachable (step 0 always ships `OcuSetting`) (blind, edge, gap, intent) — covered by the first shipped step 1 install; a guard adds code for an unreachable state.
  - `[low]` `[reject]` figure stop's clean-instance advice beside "running the install again completes them" (blind) — spec-bound (Design Notes, decided in-stage); public text is a veto item for the lead.
  - `[low]` `[reject]` Docker rerun never run (blind, intent) — spec-bound (Design Notes: Docker runs the same installer, AD-17).
  - `[low]` `[reject]` numbers compare as numbers for String attributes too ("007" and "7") (blind, edge, gap) — the spec's Always rule states it.
  - `[low]` `[reject]` adapter negative check names a fragment of the sentence (blind) — the check follows a positive check of the same line's stop text, so it cannot pass vacuously.
  - `[low]` `[reject]` `WithRemains` rebuilds the status as a general error from its one text (blind, edge, intent) — the spec says to rebuild it so; the only consumers read the text.
  - `[low]` `[reject]` an equal row count skips the value check (blind) — spec-bound ("no record read").
  - `[low]` `[reject]` a fetch error mid-scan, a duplicated uid in the file, and a stop plus sentence longer than 1000 characters (edge) — not reachable on measured data (the longest stop is 690 characters).
  - `[low]` `[reject]` the spec's Auto Run Result and the mutation block's heading and last line were stale or garbled (blind, gap) — the Auto Run Result is rewritten at finalize and the mutation block now has its heading.
  - intent-alignment layer: descriptive only; its divergences (AC 4 reruns the `ipm-package` block only; the sentence words are checked through `installer_text`; a failure after `Install()` returns carries no sentence) match the choices recorded in Design Notes and E-131.

## Design Notes

**Governing ADs:** AD-12 (installer order stands; refusal behavior), AD-17 (one installer on both paths, safe to repeat: "creates only what is missing"; `after-start.cos`), AD-2 (declarations found by subclass; the objects list walks them), AD-13 (records written only through the data API), AD-22/AD-23 (tier 2 and the install tier on throwaway stacks). Conventions row "Declarations" (spine:558), amended here (Rule 20).

**Ledger inbox:** DW-27 addressed by the SeedDeclaration, Installer, after-start.cos, adapter, ipm and stops tasks and AC 1, AC 3, AC 4 (owner U-34: wider limit accepted, AD-12 order stands, R-17 completion AC).

**Decided in-stage:**
- Count equal to the file's stays untouched and unread: a seed record changed after the install is the app's to change, and reading every record on each repeat buys nothing the AC asks for.
- "Same value" means every key of the file's record, through `DataApi.Get`; numbers compare numerically (inference: the product answers a Numeric attribute as a JSON number; the implement stage confirms on its stack and records it in the new E row).
- The sentence says "may remain": E-124 measured the account and the class remaining; the records' survival after IPM's rollback is inference (addendum section 3). It lists every custom object whose declaration is on, which on the shipped install (step 0) is `OcuSetting` alone, matching the owner's wording; with step 1 on it names the three step 1 objects too.
- "Running the install again completes them": the residue (account, objects, records, a partial seed) is what a later install completes, true whatever the cause of the refusal; the figure stop's own clean-instance advice stays. AC 4 proves it on IPM; the Docker path runs the same installer (AD-17), so no second, slower Docker rerun is added.
- The `ServiceAccount.IsOurs()` guard keeps the sentence off a refusal caused by a foreign account of that name, which the run never wrote.
- The negative pin for a refusal before the declarations is `--ipm manifest` (a bare stack, about 30 s), not a new case.
- The flag that marks the declaration step is set on its own line, `If $$$ISOK(sc) Set declared = 1`, just before `If $$$ISOK(sc) Set sc = ..RunDeclarations()`: `InstallerTest` pins that second line's full text, so the call keeps its line and the flag stands on the line before it, with the same guard.
- The append is `Installer.WithRemains(sc)` (the `IsOurs()` check and the rebuilt status), called from one line of `Install()` before the clean-up; `Installer.Remains()` fills the two slots. `InstallerTest` pins the line, its place before `ServiceAccount.Remove()` and the flag's place before the declarations.
- `--ipm manifest` cannot show the declaration-step flag: the service account does not exist before the declarations, so `IsOurs()` alone keeps the sentence off that refusal. The flag is pinned by `InstallerTest` (mutation below) and matters for a second first install refused at a gate while the residue of a refused one is still there (inference).
- The IPM rerun runs the README's `ipm-package` block only: the `ipm-manager` block run a second time reported a load failure on the same stack (`the package manager did not load`), and the manager is already loaded.
- `Holds` compares every key of the file's record, `uid` included; a key the stored record lacks is a difference; an object or array value agrees as its JSON text.

**Integration ACs:** no service or module is introduced. Consumes: Stories 1.11 (`SeedDeclaration`, `ServiceAccount`), 1.14 (figure stop), 2.0 and 2.6 (installer repeat and install tier). Consumed-by: Story 7.1 (first shipped seed, the recorded weather sample), Story 18.5 (the daily demo install on a new volume). Extends `SeedDeclaration.Apply` and `Installer.Install` (no copy); the tier 2 probes follow `SeedDeclarationTest` and `SettingDeclarationTest`.

**Footprint extensions:** `src/OcuDocket/Ops/`, `src/OcuDocket/Test/Product/`, `docker/after-start.cos`, `ci/install-tier/{adapter,ipm,stops}.sh`, `ci/tests/addendum.test.sh`, the spine and its addendum. Nothing under `demo/**`.

## Verification

Export `TMPDIR` as the stage's session scratchpad. Each command is its own foreground call with `timeout: 600000`, one test runner at a time; a run the harness backgrounds writes to its log, and the stage waits for its completion notice. Temporary folders come from `mktemp -d "$TMPDIR/ocd.XXXXXX"` and are never removed (Rule 22). Fresh tree for an install-tier call:
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-29-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands:**
- (loop) `bash ci/static-checks.sh` -- exit 0.
- (loop) `bash ci/stack.sh up --name s29 > "$TMPDIR/s29.log" 2>&1; echo rc=$?`, then one `ci/stack.sh session --name s29 SC` per class (`Set ^UnitTestRoot = "/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")`): `OcuDocket.Test.Product.SeedDeclarationTest`, the same again, `OcuDocket.Test.Product.SettingDeclarationTest`, `OcuDocket.Test.Ops.InstallerTest` -- all pass, each count equal to its `Test` methods; then `bash ci/stack.sh down --name s29` and `ci/stack.sh ls` lists no `s29`. Mutation: the partial branch replaced by the old `If count '= 0` stop → (a) red; the value comparison reduced to uids → (b) red.
- (loop) Fresh tree: `bash ci/install-tier.sh --tree "$D" --adapter > "$TMPDIR/adapter.log" 2>&1; echo rc=$?` -- rc=0, the new rows pass. Mutation: the remains guard without `'earlier` → the repeat row "no remains sentence" red.
- (loop) Fresh tree: `bash ci/install-tier.sh --tree "$D" --ipm figures manifest > "$TMPDIR/ipm.log" 2>&1; echo rc=$?` -- rc=0. Mutations: the append removed → figures' sentence row red; the guard without the declaration-step flag → `InstallerTest.TestInstallRecordsItsEndLast` red (`--ipm manifest` stays green: no account exists yet, so `IsOurs()` alone keeps the sentence off); `CustomObjectDeclaration.Apply` refusing an existing object → the rerun row red.
- (loop) Fresh tree: `bash ci/install-tier.sh --tree "$D" --stops figures > "$TMPDIR/stops.log" 2>&1; echo rc=$?` -- rc=0. Mutation: the cut back at 500 → the RESULT line row red.
- (loop) `bash ci/tests/addendum.test.sh` -- exit 0; `uv run --no-cache .claude/skills/bmad-architecture/scripts/lint_spine.py --workspace _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29` -- `"ok": true`, no findings.
- (once) `bash ci/tier.sh 2 > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- PASS, methods equal to `Test` methods.
- (once) Fresh tree: `bash ci/install-tier.sh --tree "$D" --down > "$TMPDIR/default.log" 2>&1; echo rc=$?` -- rc=0 (a first install that succeeds is unchanged).
- (once) The tier 1 files in two calls: `for t in ci/tests/[a-m]*.test.sh; do bash "$t" || echo "RED $t"; done` and the same for `[n-z]*` -- no RED.

**Shared surfaces:** `SeedDeclaration.OtherStateMessage` (its first sentence, which `SeedDeclarationTest` asserts); the failed and `RESULT FAILED` text of a refused first install (`stops.sh` exact match, `ipm.sh` substring); the `RESULT` cut in `after-start.cos`; `OcuSetting`'s records (tier 2 tests add and remove `zz-seed-` records); the adapter stack's seed rows; the spine's Declarations row and the addendum rows `addendum.test.sh` pins. Every test added or changed passes on a fresh environment, in either order.


Mutations (Rule 19):

mutation: SeedDeclarationTest.TestTheMissingRecordsOfAPartlyWrittenSeedAreCreated -- the partial branch of `Apply` replaced by the old `Quit` with `OtherStateMessage` when the count is not 0: red (the declaration stops, no record is created); reverted.
mutation: SeedDeclarationTest.TestAHeldRecordWithAnotherValueStopsAndCreatesNothing -- `If ..Holds(stored, ...)` in `Inspect` replaced by `If 1` (uids only): red (the declaration does not stop, two records are made); reverted.
mutation: adapter.sh partial seed rows -- the remains guard `If $$$ISERR(sc) && declared && 'earlier` without `'earlier`: red ("the refused repeat carries the remains sentence"); reverted.
mutation: ipm.sh figures sentence row -- the `WithRemains` line removed from `Install()`: red (the stop is not as expected); reverted.
mutation: ipm.sh figures rerun rows -- `CustomObjectDeclaration.Apply` quitting with an error when the object exists: red (the rerun did not succeed, the roles row); reverted.
mutation: stops.sh figures RESULT row -- the cut in `after-start.cos` back at 500: red (the stop, the RESULT line and `failed` rows); reverted.
mutation: InstallerTest.TestInstallRecordsItsEndLast -- the guard without `declared`: red (the line's text is not found, and the tail check); reverted. The same mutation does not turn `--ipm manifest` red (Design Notes).
mutation: SeedDeclarationTest.TestNumbersAgreeAsNumbersWhateverTheirForm -- the numeric branch of `Holds` replaced by `ElseIf 0`: red (21 and 21.0 disagree, the declaration stops); reverted.
mutation: addendum.test.sh E-131 -- the row lost, moved before E-130, without the Docker cut, without `ServiceAccount.IsOurs()`: each red.

QA stage (DW-122, DW-123):

- (QA) `src/OcuDocket/Test/Product/SeedDeclarationTest.cls` -- four tests added (8 in all): `TestHoldsComparesEveryKeyOfTheFilesRecord`, `TestInspectMarksEveryRowThatHoldsTheFilesValues`, `TestInspectDoesNotCompleteWhenARowIsNotTheFilesOrIsNotFound`, `TestInspectStopsOnAReadThatFailsOrATableThatCannotBeRead`; two probes (`HoldsSource` XData) expose the private `Holds` and `Inspect`; they only read.
- (QA) `ci/install-tier/adapter.sh` -- the adapter tree copy also holds the figure probe `zz-figures`; three first-install refusals (the record that an install ended removed, a restore after each): after the declarations with OcuDocket's account (the remains sentence, account removed by the clean-up), after them with another's account of that name (no sentence, the account left), at a gate with OcuDocket's account present (no sentence).

mutation: SeedDeclarationTest.TestHoldsComparesEveryKeyOfTheFilesRecord -- `If 'stored.%IsDefined(key)` replaced by `If 0` in `Holds`: red ("an empty value in the file is not the same as a key the stored record lacks"); reverted (the mutant was a copy of the release tree, the working tree was not touched).
mutation: SeedDeclarationTest.TestHoldsComparesEveryKeyOfTheFilesRecord -- the object/array branch of `Holds` set to `Set same = 1`: red (four object and array rows); reverted.
mutation: SeedDeclarationTest.TestInspectDoesNotCompleteWhenARowIsNotTheFilesOrIsNotFound -- the not-found branch of `Inspect` without `Set sc = $$$OK`: red ("a uid the data API does not find is not a failed read"); reverted.
mutation: SeedDeclarationTest.TestInspectStopsOnAReadThatFailsOrATableThatCannotBeRead -- the `If $$$ISERR(sc) Quit` after the read removed from `Inspect`: red (the failed read falls into `Holds`, `<INVALID OREF>`); reverted.
mutation: SeedDeclarationTest.TestInspectStopsOnAReadThatFailsOrATableThatCannotBeRead -- the SQL check of `Inspect` replaced by `If 0`: red (the table that cannot be read is not an error, and says nothing); reverted.
mutation: adapter.sh first install with another's account -- `WithRemains` without its `IsOurs()` check (`If 1`): red ("the stop carries the remains sentence"); reverted.
mutation: adapter.sh first install refused at a gate -- the failure path's `declared` removed (`If $$$ISERR(sc) && 'earlier`): red ("the stop carries the remains sentence"); reverted.

Code review (2026-12-03), each mutant in a copy of the release tree (`ci/stack.sh reload --from`, or `ci/install-tier.sh --tree`), the working tree untouched:

mutation: InstallerTest.TestInstallRecordsItsEndLast -- `If $$$ISOK(sc) Set declared = 1` moved above `If $$$ISOK(sc) Set sc = ..EnableAnalytics()`: red ("and after the gates, the local account and IRIS BI"), no other assertion; reverted.
mutation: InstallerTest.TestRemainsListsEveryLoadedCustomObject -- the join in `Installer.Remains()` reduced to `$Select(index = 1: "", 1: " and ")`: red ("OcuSetting and OcuZzRemainsA and OcuZzRemainsB"); reverted.
mutation: SeedDeclarationTest.TestAFailedReadStopsTheSeedAndCreatesNothing -- `If $$$ISERR(sc) Quit sc` after `..Inspect(...)` in `Apply` removed: red (the declaration does not stop and creates `zz-seed-1`); reverted.
mutation: ipm.sh figures residue row -- the failure path also starts a job that deletes `ocudocket_service` once the package manager's rollback has removed the installer class: red ("the refusal did not leave what the remains sentence names: RES custom 2 RES service 0"), the only red row (`nothing_remains` and the rerun rows stay green, as the layer predicted); reverted.

- (review) tier 2 on a throwaway stack (`ci/stack.sh up --name cr29`, reloaded with the patched tree, removed after): `InstallerTest` 17 of 17, `SeedDeclarationTest` 9 of 9 (twice; no `zz-` record or probe class left), `SettingDeclarationTest` 4 of 4. Fresh trees: `--ipm figures manifest` rc 0 (17 PASS, `figures_residue=custom=2,service=1`, `figures_rerun_seconds=12`), `--stops figures` rc 0 (install.sh's line 755 characters, whole on the `RESULT FAILED` line), `--adapter` rc 0 (48 PASS, `adapter_seconds=127`); `static-checks.sh`, `addendum.test.sh`, `tier-checks.test.sh` rc 0; `lint_spine.py` ok.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `SeedDeclaration.Apply` completes a partly written seed (every held row a file uid holding the file's values; only the missing records are created, in file order) and stops on any other state. A first install refused after the declarations began, with no earlier install ended and the service account OcuDocket's, ends its stop with the `Installer.RemainsMessage` sentence (account and custom objects named). The Docker `RESULT FAILED` cut is 1000 characters. Spine Declarations row amended, addendum row E-131 added. Both new message texts (`OtherStateMessage`'s second sentence, `RemainsMessage`) are veto items for the owner.

**Files changed.** `src/OcuDocket/Ops/SeedDeclaration.cls` (partial branch, `Inspect`, `Holds`, message), `src/OcuDocket/Ops/Installer.cls` (`RemainsMessage`, `WithRemains`, `Remains`, the `declared` flag), `docker/after-start.cos` (cut 1000), `src/OcuDocket/Test/Product/SeedDeclarationTest.cls` (three new tests), `src/OcuDocket/Test/Ops/InstallerTest.cls` (pins the new lines; outside the spec's task list because its tail check forbids new calls after the end record), `ci/install-tier/{adapter,ipm,stops}.sh`, `ci/tests/addendum.test.sh`, the spine's Declarations row and addendum E-131.

**Review.** One pass, four layers: patches applied 2 (the vacuous flag assertion; a numeric-branch pinning test with its mutation), deferred 3 (see frontmatter), rejected 10 groups with reasons in the triage log. Follow-up review recommended: false (no HIGH patched, one MED patched).

**Verification.** static-checks rc 0; tier 2 on a throwaway stack: SeedDeclarationTest (4 tests), SettingDeclarationTest, InstallerTest (16 of 16) all passed; `--adapter` rc 0; `--ipm figures manifest` rc 0 (rerun 12 s); `--stops figures` rc 0; `addendum.test.sh` rc 0; `lint_spine.py` ok. The (once) lines: `ci/tier.sh 2` PASS (38 classes, 296 methods); `--down` default install rc 0 (98 PASS); the tier 1 files in both halves, no RED.

**Residual risks.** The `declared` flag is pinned by source text only (the manifest refusal cannot show it); the numeric branch's product-side answer is inference from E-130; the remains sentence next to the figure stop's clean-instance advice reads two ways (owner veto item).
