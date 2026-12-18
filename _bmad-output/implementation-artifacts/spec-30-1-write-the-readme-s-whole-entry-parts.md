---
title: "Story 30.1: Write the README's whole-entry parts (remainder: the 1.0.0 version pin, the dataset and Embedded Python rows, part 12, DW-777, DW-446)"
type: 'chore'
created: '2026-12-15'
status: 'done'
baseline_revision: '560aadbb61e822291706d639a20609d17b12f6cc'
baseline_commit: '560aadbb61e822291706d639a20609d17b12f6cc'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      No case pins the NEAR_FLOOR boundary of 100 in ci/readme.py: every near-miss mutant is 1000 or more and the only accept case below the floor is 3.12.
    evidence: |-
      Changing NEAR_FLOOR to 1000, or >= to >, leaves ci/tests/readme.test.sh green; a three-digit hand-worked figure off by one would pass. The shipped figures are mostly four digits or more and the measured false hits with the floor were 0.
    location: >-
      ci/readme.py NEAR_FLOOR; ci/tests/readme.test.sh
    severity: low
  - summary: >-
      A saved or captured volume built at package 0.1.0 is refused by after-start.sh once the package is 1.0.0; the release run must rebuild or recapture any such volume (the demo host's restore copy included).
    evidence: |-
      The addendum (E-83) and docker/after-start.sh:43-54 refuse a volume built by a different package version. Whether the demo host's volume or any saved copy was built at 0.1.0 was not checked (outside this story's files). (unverified)
    location: >-
      docker/after-start.sh:43-54; demo/deploy.sh
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** OcuDocket's package and every place that shows or checks its version still say 0.1.0, though the owner ruled the entry starts at release 1.0.0 (`epic-30-version-sco` (1)). The Bonus Table lacks the Build Your Own Dataset and Embedded Python rows now that Epic 21 has merged (DW-790); part 12 does not say the dataset setting is read at the first install only (DW-718); the not-built baskets show rounded beside revenue worked from the exact count (DW-777); and `ci/readme.py check` reads no figure in the shipped tree (release/steps is `0`, 240 markers skipped) and cannot see a hand-worked figure that is off by one (DW-446).

**Approach:** Move every OcuDocket version to 1.0.0 and pin them equal in `ci/tests/package-files.test.sh`; place the two rows word for word from the owner-approved snapshot; add the U-267 sentence to part 12; say "about" / "(rounded)" where a rounded basket count stands beside exact money; and extend `ci/readme.py` and `ci/tests/readme.test.sh` so the whole README is checked with every step on and a near-miss figure fails.

## Boundaries & Constraints

**Always:** Red first for every check (shown failing on today's tree before the change). The two rows are the snapshot's Proof cells word for word (snapshot `~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-30-prompts/30.1-texts-owner-approved-2026-12-14.md`, sha256 prefix a9cb7c637c81d4e1, section 2; Status column dropped); the snapshot is never named or linked in public text. Every figure stays behind its `expected` marker; no new figure. US spelling; public-text rules of `common.md`. New screen text goes through the catalog (AD-15) and `web/src/generated/strings.ts` is regenerated, never hand-edited.

**Never:** Tag, release or touch `main` (Story 30.5). Edit planning artifacts (DW-768, DW-787's planning residual), `install.sh`, `docker-compose.yml`, `.env.example`, `README.md`, Tableau or Superset files. Place the IPM or Online Demo rows. Change a figure or an `expected/` file. Rewrite the synthetic 0.1.0/0.2.0 fixture versions in `ci/tests/container-scripts.test.sh`, `install-sh.test.sh`, `reset-sh.test.sh` (they test a mismatch, not the shipped version). Start a stack (no shown version is read from a running install: see Design Notes).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Version pin holds | module.xml 1.0.0, every listed place 1.0.0 | `package-files.test.sh` version case PASS | none |
| One place left behind | a copy with `mcp/src/server.ts` (or one contract file) at 0.1.0 | FAIL naming that file and both versions | test mutant |
| module.xml moved alone | a copy with module.xml 1.0.1 | FAIL naming every place that differs | test mutant |
| Whole README, every step on | repository copy, release/steps = every step of `ci/steps.py` | `readme.py check` exit 0, no SKIP, no FAIL | none |
| Near-miss figure (DW-446) | test root, step 1 on, unmarked `4322` beside figure 4321 | FAIL "within 1 of the reference figure" | test mutant |
| Small number near a figure | unmarked `3.12` (Python version) near 2.19 | no FAIL (guard only for numbers of 100 or more) | none |

</intent-contract>

## Code Map

- `module.xml:6` -- `<Version>0.1.0</Version>`, the package version. Read dynamically (follow with no edit): `docker/after-start.sh:43-54` (version refusal), `docker/after-start.cos:4` (install output `STEP package loaded <VersionString>`), `demo/deploy.sh:449-460` (label `v<Version>`), `ci/install-tier/stack.sh:97-122` (bumps the last part: 1.0.0 -> 1.0.1).
- `contract/{common,decisions,feeds,humidity,kpis,log,lots,settings,status,strip}.json:5` -- `info.version` 0.1.0; `common.json` info is the published bundle's (`ci/contract.py:275`, `contract/ocudocket-api.json` in the release tree, `docs/readme/30-api.md:12`).
- `mcp/src/server.ts:32` -- `new McpServer({ name: 'ocudocket', version: '0.1.0' }...)`, the version the MCP server announces to clients.
- `mcp/package.json:3`, `mcp/package-lock.json:3,9`; `web/package.json:3`, `web/package-lock.json:3,9` -- package versions (root and `packages[""]` of each lock).
- `ci/tests/package-files.test.sh:89-96` -- `module_check` pins `("Version", "0.1.0")`; `check` helper at :70-75; copies in `$tmp` (weather_guard pattern) for mutants.
- `superset/ocudocket_superset/pyproject.toml:7` -- engine-spec package 0.1.0, pinned by `ci/tests/superset-files.test.sh:108` and `ci/install-tier/bi.sh:123`. Left as is (Design Notes).
- `docs/readme/05-bonus-table.md:5-10` -- the table; rows today: BI, Docker, Community Idea, Find a Bug.
- `python/tests/test_readme_whole_entry.py:55-56` (`LATER_ROWS`, `NOT_YET_PLACED`), `:122-156` (`PLACED_ROWS`), `check_placed` :255, `check_bonus` :281, `check_claims` :327 (backticked paths must exist; `(see "...")` must be a heading).
- `python/tests/test_second_dataset.py:173-196` -- NoClaim: `RECORDED_SENTENCE` may stand only in `docs/readme/*.md`/`README.md`; `RECORDED_ANY` matches the wording across spaces, quotes and line breaks in any other file (the full-tree scan `test_the_claim_is_allowed_only_in_the_readmes_text_and_only_in_the_recorded_wording`).
- `docs/readme/12-second-dataset.md:5-15` -- "### Install with it"; line 3 holds the recorded sentence (pinned as the part's third line by `python/tests/test_second_dataset_claim.py:40`); line 13 pinned by `python/tests/test_readme_second_dataset.py:115`.
- `src/OcuDocket/Core/Config.cls:130-133` (`Dataset()` prefers `^OcuDocket.Config("dataset")`), `:254` (recorded at install); `docker/after-start.sh:6-7` (a volume with a saved copy installs nothing) -- evidence for DW-718.
- `python/ocudocket/kinds/order_short_parts.py:284` (`units` = `_units(built)`, half-up whole; `revenue` from exact `built`), `:380-400` (rows: `col.not-built` cell), `:441,477` (order-nothing `notBuilt` = sum of whole units). Measured: supplied PROD008 exact 2642.5 shown 2,643 ($145,311.08 = 2642.5 x 54.99); second PROD002 394.82 shown 395.
- `src/OcuDocket/Text/OrderShortParts.cls:63` (`option.order-nothing.record`), `:69` (`col.not-built` "Not built"); `python/tests/test_order_short_parts_catalog.py:233-237` pins the record sentence; `web/tools/generate.mjs` regenerates `web/src/generated/strings.ts` (drift test `web/tools/generators.test.mjs:300`).
- `docs/readme/39-order-short-parts.md:3` -- "If nothing is ordered, <marker>2,643 Office Party Sharing Trays are not built".
- `ci/readme.py:198-219` (`loaded_figures`), `:283-286` (unmarked-number guard, README parts), module docstring :1-24; `ci/tests/readme.test.sh:46-48` (test root, `release/steps` `0`), mutants :145-184.
- `python/ocudocket_io/recompute.py:36` and `src/OcuDocket/Flow/Recompute.cls:38`, `Flow/Weather.cls:60`, `Ops/Generator.cls:31-36`, `Rules/Bridge.cls:123` (`Language = python`) -- evidence for the Embedded Python row.

## Tasks & Acceptance

**Execution:**
- `ci/tests/package-files.test.sh` -- FIRST (red): change the module pin to `1.0.0` and add a `version_check <root>` case: module.xml Version is `1.0.0`, and each contract file's `info.version`, `mcp/package.json` and `web/package.json` `version`, each lock's root `version` and `packages[""].version`, and the version in `mcp/src/server.ts`'s `McpServer({ name: 'ocudocket', version: '...' })` equal it; print each differing file with both values. Add mutants on copies in `$tmp`: server.ts at 0.1.0; one contract file at 0.1.0; module.xml at 1.0.1. Update the header comment to name the pin. Run it red on today's tree -- the owner's 1.0.0 ruling.
- `module.xml`, `contract/*.json` (10 files, line 5), `mcp/src/server.ts`, `mcp/package.json`, `mcp/package-lock.json`, `web/package.json`, `web/package-lock.json` -- 0.1.0 -> 1.0.0 -- turns the pin green.
- `docs/readme/05-bonus-table.md` -- add `| Build Your Own Dataset | <proof> | + |` above Business Intelligence Visualization and `| Embedded Python | <proof> | + |` between it and Docker Container Usage, each Proof the snapshot's cell word for word -- DW-790.
- `python/tests/test_readme_whole_entry.py` -- first (red) add both rows' words to `PLACED_ROWS` and set `NOT_YET_PLACED = ["IPM Package Deployment", "Online Demo"]`; update the comment above it to the contract (no history). Build the dataset row's words from parts so this file never holds the recorded wording whole (e.g. reuse `tests.test_second_dataset.RECORDED_SENTENCE`, Rule 2) -- DW-790, DW-787.
- `docs/readme/12-second-dataset.md` -- after the `.env` block (line 11), a paragraph with the U-267 words: "An installed instance keeps its dataset: `docker compose down -v` (data lost), then `./install.sh`." -- DW-718. `python/tests/test_readme_second_dataset.py` -- first (red) assert the sentence sits in "### Install with it".
- `python/tests/test_order_short_parts_catalog.py` -- first (red) expect the record "Order nothing: about {:,} ..." and the column heading "Not built (rounded)"; then `src/OcuDocket/Text/OrderShortParts.cls:63,69` -- record "Order nothing: about {notBuilt} {baskets} not built, {lost} of forecast revenue."; heading "Not built (rounded)"; then `cd web && node tools/generate.mjs` -- DW-777.
- `docs/readme/39-order-short-parts.md:3` -- "If nothing is ordered, about <marker>2,643 ..." (word before the marker; marker and figure unchanged) -- DW-777.
- `ci/tests/readme.test.sh` -- first (red) add: the repository's README (copy of docs, expected, python, release, src, ci in `$tmp`) with `release/steps` listing every step of `ci/steps.py` passes with no SKIP and no FAIL; mutant "an unmarked number within 1 of a figure of an engine owner whose step is on" (`There are 4322 units.`, step 1 on) FAILs; accept an unmarked `3.12` -- DW-446.
- `ci/readme.py` -- in `part()`, an unmarked number of 100 or more that differs from a loaded figure by 1 or less (and is not equal) FAILs: "<part>:<line>: the number <token> is within 1 of the reference figure <f> and has no expected marker"; state the guard in the module docstring -- DW-446.

**Acceptance Criteria:**
- Given the tree after the change, when `bash ci/tests/package-files.test.sh` runs, then module.xml's Version is 1.0.0 and every place listed in the Code Map's first five bullets that holds a literal version holds 1.0.0, and a copy with any one place differing fails naming it.
- Given `05-bonus-table.md`, when `test_readme_whole_entry.py` runs, then the rows are Build Your Own Dataset, Business Intelligence Visualization, Embedded Python, Docker Container Usage, Implement an InterSystems Community Idea, Find a Bug in Supply Chain Orchestrator, in that order, the two new Proofs equal the snapshot's words, every backticked path and `(see "A second dataset")` resolve, and `NOT_YET_PLACED` holds only IPM Package Deployment and Online Demo; and the NoClaim full-tree test stays green.
- Given part 12, when read, then "### Install with it" holds the U-267 sentence, and it is true: `Config.Dataset()` prefers the install record and a volume with a saved copy installs nothing, so only a new volume reads `.env` again.
- Given the order-short-parts decision on either dataset, when its rows and its order-nothing option are shown, then the heading says "Not built (rounded)" and the record says "about" before the count; README part 39 says "about" before 2,643; all figures unchanged.
- Given the repository with every step on, when `ci/readme.py check` runs, then all markers are read (no SKIP; today 195 figures and 45 definitions) and it exits 0; an unmarked number of 100 or more within 1 of a loaded figure fails.

### Review Findings

Code review 2026-12-16 (`bmad-code-review`, tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all with no model override; 26 raw findings (24 from the layers, 2 from the reviewer's own checks), 7 entries after grouping, 14 rows rejected). The reviewer re-checked the lead's five questions in the tree: (1) the only 0.1.0 left is the Superset engine spec (the lead's ruling) and the deliberate mutants; the install output (`after-start.cos`), the demo label (`demo/deploy.sh:449`) and `install-tier/stack.sh` read `module.xml` at run time; the bundle and the running MCP server are pinned. (2) Both Proof cells equal the snapshot's section 2 byte for byte (sha256 prefix a9cb7c637c81d4e1), in template order; every proof holds (`data/second/` 17 CSV + manifest seed "1", snapshot 2026-12-11; `generator.py`; 11 files in `expected/second/2026-12-11/`; `Bridge.cls:123` `Language = python`; `Recompute.cls:38`, `Weather.cls:60`, `Generator.cls` `Result`/`Run` through the Bridge). (3) Part 12's sentence is true: `.env` reaches the container by `env_file`, `Config.Dataset()` prefers the install record (`Config.cls:132`, set at :254), a volume with `saved/` installs nothing (`after-start.sh:41-60`), `docker compose down -v` removes the `durable` volume. (4) `readme.test.sh` rc 0, the whole README with every step on 195 figures, 45 definitions, 0 skipped; no unmarked number of 100 or more is within 1 of a figure. (5) Each AC has a mutation line.

- [x] [Review][Patch] The whole-README near-miss case stated the engine figure 10570 (and 10571) in the test, outside `expected/`, against AD-21 ("nothing else states an expected figure"; Rule 6), and appended to part 50 while its comment named part 39's shortfall: it now reads `supply.part008.short` from the copy's `expected/supplied/2026-12-11/step-2a-engine.json` and appends the near number to part 39 [ci/tests/readme.test.sh:257-264] (high).
- [x] [Review][Patch] AC2's "every backticked path resolves" could not fail for a folder path ending in `/`: `check_claims` skipped `data/second/`, `expected/second/2026-12-11/` and `python/` (verification-gap showed `data/third/` passing); the path pattern now takes a closing `/`, `COPIED` holds `data/second/manifest.json`, and `test_d` has a red mutant `data/second/` -> `data/third/` [python/tests/test_readme_whole_entry.py check_claims] (medium).
- [x] [Review][Patch] The Embedded Python row's class names were tied to the tree by no test: a backticked `OcuDocket.<package>.<class>` must be a file under `src/`, and `##class(...).<method>` must also hold that class method; red mutants `OcuDocket.Rules.Bridges` and `.Start` (seed `1` and the setting stay pinned by part 12's own tests and the word-for-word row) [python/tests/test_readme_whole_entry.py check_claims] (low).
- [x] [Review][Patch] `version_check` named the ten contract files by hand, so a new area file at another version passed and a renamed one gave a traceback: it now reads every `contract/*.json` but `codes.json` and `ocudocket-api.json`, as `ci/contract.py` lists them [ci/tests/package-version.test.sh version_check] (low).
- [x] [Review][Patch] `bundle_check` sent `ci/contract.py bundle`'s findings to /dev/null, so its FAIL gave no cause: it now prints them [ci/tests/package-version.test.sh bundle_check] (low).
- [x] [Review][Patch] Parts 12 and 39 gained public text but were not in `EDITED_PARTS`, so no test held them to US spelling and the banned words (neither has a hit today) [python/tests/test_readme_whole_entry.py:62] (low).
- [x] [Review][Patch] Task 1's "update the header comment to name the pin" was not done: the header of `package-files.test.sh` now says module.xml's Version is 1.0.0 and that `package-version.test.sh` pins the other places [ci/tests/package-files.test.sh:3] (low).

Rejected:
- low (edge): an unmarked 99.x beside a figure of 100 to 101 passes. Spec-bound: AC5 and the matrix apply the floor to the stated number, and QA's 99-beside-100 accept case pins it; no loaded figure lies there today.
- low (edge, blind, auditor): the spec and the ledger still show DW-806 open or deferred and the deferred volume item as "(unverified)", though QA closed DW-806 (100/101 and 99/100 cases, mutations shown) and DW-807 says the demo installs on a new volume. The fix edits the spec under review; DW-806's disposition is the lead's `ledger_adjudicated` gate.
- low (edge): the commit message says the guard fails "an unmarked number within 1 of a figure" without the floor. A commit is history; the module docstring states the floor and the README-only scope.
- false (edge): "every OcuDocket version is 1.0.0" while the Superset engine spec is 0.1.0. The lead's ruling, recorded under Design Notes; 30.5's release notes say what they say.
- false (verification-gap): AC3's truth clause has no mutation line. AC3 has one (the sentence removed), and the behavior it describes is pinned by `ci/tests/container-scripts.test.sh` (a saved copy installs nothing).
- false (verification-gap): the lock mutant depends on `"license"` following the root version. Drift fails loudly ("occurs 0 times"); it cannot go falsely green.
- low (blind): part 12's sentence sits before "Then run `./install.sh`". It qualifies the "before the first install" line above it, is conditional ("An installed instance"), names the loss, and its place is the spec's.
- low (blind, auditor): AC1 and Task 1 name `package-files.test.sh` while the version case lives in `package-version.test.sh` (the 1000-line limit). The fix edits the spec under review; for the lead as a Rule 5 apply-and-report correction of the file name.
- low (blind): the footprint records leave out `python/tests/test_readme_order_short_parts.py` and `mcp/test/server-version.test.mjs`. The fix edits the spec and the cycle log; both are listed in this review's closing summary for the lead.
- low (blind): the cycle log's `dev_complete` line has `DW-807outed` (a zsh `:r` modifier ate `:r`) and `files=      29`. The lead's log; a review writes no cycle-log entry.
- low (auditor): the part 39 "about" assertion was not shown red before the text. The demonstrated mutation (delete "about" -> red) is the same observation; nothing to change.
- low (own Rule 2 check): `package-version.test.sh` repeats `package-files.test.sh`'s pass/fail/check helpers (about 12 lines). The reason is stated in the spec (the 1000-line limit of `ci/static-checks.sh`).

## Spec Change Log

## Review Triage Log

### 2026-12-15 -- Review pass
- verdicts: 15 findings (the same claim from two layers shares a row) -- high 0, medium 1, low 8, false 5, maybe-false 1
- findings:
  - `[medium]` `[patch]` Part 39's "about" before 2,643 is pinned by no test (verification-gap) -- real: part 39's sentence was only read by the README checker; patched: `python/tests/test_readme_order_short_parts.py` asserts "If nothing is ordered, about <marker>2,643 ...", mutation (delete "about" in part 39) -> that test red, reverted from a copy.
  - `[low]` `[defer]` NEAR_FLOOR boundary pinned by no case (verification-gap) -- real, low; recorded in `deferred:`.
  - `[low]` `[patch]` Lock-file mutant's wanted text is only the file name (blind-hunter) -- real; patched: it now wants `web/package-lock.json packages[""].version is '0.1.0', not '1.0.0'`.
  - `[maybe-false]` `[defer]` A volume built at 0.1.0 is refused after the bump (blind-hunter) -- depends on the demo host's volumes, outside this story; recorded in `deferred:`.
  - `[low]` `[reject]` Years such as 2026 or 2027 trip the guard if a figure lands within 1 of one (edge-case-hunter, blind-hunter) -- measured 0 hits on the all-steps tree; a figure that close to a year is hypothetical and the fix (an exemption) adds a branch.
  - `[low]` `[reject]` A percent token is compared as a bare number (edge-case-hunter) -- no shipped percent is within 1 of a figure of 100 or more; the fix adds a branch.
  - `[low]` `[reject]` min() names only the lower of two figures within 1 (edge-case-hunter) -- both are real figures; the message still names a true neighbor.
  - `[false]` `[reject]` The near-miss guard does not cover catalog entries (edge-case-hunter, blind-hunter) -- by design: the spec's Design Notes decide README parts only; catalogs keep their equality guard, and the docstring says "In a README part".
  - `[false]` `[reject]` The version case is not in package-files.test.sh (edge-case-hunter, intent-alignment) -- package-files.test.sh stood at 988 lines; the case took it past static-checks.sh's 1000-line limit, so it sits in the new tier 1 file ci/tests/package-version.test.sh, which ci/tier1-files.sh picks up by glob; recorded under Verification.
  - `[false]` `[reject]` The mutant in readme.test.sh pins `50-zz.md:17:` (blind-hunter) -- the neighboring mutant (`50-zz.md:3:`) does the same; the fixture is built in the same file.
  - `[false]` `[reject]` Part 12's sentence is awkwardly placed and omits what down -v removes (blind-hunter) -- the sentence and its place (after the .env block) are the spec's and the owner's words; "(data lost)" says what it removes.
  - `[false]` `[reject]` The LATER_ROWS comment no longer matches the code (blind-hunter) -- LATER_ROWS holds every row a story places or leaves; check (b) needs each title in PLACED_ROWS or NOT_YET_PLACED; the comment says so.
  - `[low]` `[reject]` The shipped-tree `ci/readme.py check` still reads 0 figures (intent-alignment, reading R-b) -- the spec's AC5 and matrix put the every-step-on run on a repository copy; the shipped release/steps is the release's list.
  - `[low]` `[reject]` Part 12's new test pins the sentence but not its truth (verification-gap, other) -- the truth is read from Config.cls and after-start.sh (our own source), recorded in Design Notes.
  - `[low]` `[reject]` Row texts equal the snapshot only through the test's constants (intent-alignment) -- the constants were compared word for word with the snapshot in this pass.

## Design Notes

**Governing ADs:** AD-14 (one contract, bundled for publication: its version), AD-15 (catalog owns every sentence; strings generated), AD-17 (one package; after-start refuses a different package version: every existing local volume must be reinstalled after 1.0.0, which `after-start.sh:54` already says), AD-21 (README check reads `expected/`), AD-22 (tiers; tier 1 only here), AD-25 (MCP server), AD-2 (a story adds tests to existing files, edits no list).

**Where a version is shown or checked (`git grep -n -E '0\.1\.0|[Vv]ersion'`):** literal and changed: `module.xml:6`, `contract/*.json:5` (10), `mcp/src/server.ts:32`, `mcp/package.json:3`, `mcp/package-lock.json:3,9`, `web/package.json:3`, `web/package-lock.json:3,9`, `ci/tests/package-files.test.sh:93`. Read from module.xml, no edit: `docker/after-start.sh:43-54`, `docker/after-start.cos:4`, `demo/deploy.sh:449-460`, `ci/install-tier/stack.sh:97-122`. Not shown anywhere: the screen (`web/src`), the API answers (`src/OcuDocket`), `install.sh`, the README parts (no hit). Synthetic fixtures, unchanged: `ci/tests/container-scripts.test.sh:441-498`, `install-sh.test.sh:757-777`, `reset-sh.test.sh:191`, `demo-deploy-*.test.sh` (1.2.3). Another package's own version: `superset/ocudocket_superset/pyproject.toml:7` with `superset-files.test.sh:108`, `install-tier/bi.sh:123`; Superset's dashboard export format `superset-report.test.sh:52` (1.0.0, unrelated).

**Decided in-stage:**
- The Superset engine-spec package (`ocudocket-superset`) keeps 0.1.0: it is a Superset plug-in's distribution version, shown to no reader, checked only against its own file; moving it needs a Superset image rebuild and an edit to the install tier (`bi.sh`) that this story cannot run. The Planner may overrule (three literal edits).
- `web/package.json` and its lock follow 1.0.0 although not shown: one version across OcuDocket's own manifests, cheap and tier-1 checked.
- No stack `e301`: no shown version needs a running install (the install output reads `VersionString` at run time).
- DW-777: say "about" and "(rounded)" rather than show 394.82 baskets: the smallest true change; showing the exact count would change figures and `expected/`.
- DW-446's guard: within 1, for numbers of 100 or more (measured on the all-steps tree: absolute 1 alone flags "Python 3.12" against 2.19; with the floor, 0 hits). README parts only; catalogs keep their equality guard.
- U-267's words placed as given; backticks around the two commands and the closing period are formatting.

**New public text (veto window, the lead reports each):**
1. `12-second-dataset.md`: "An installed instance keeps its dataset: `docker compose down -v` (data lost), then `./install.sh`." -- evidence `Config.cls:130-133,254`; `after-start.sh:6-7,43-54`; `docker compose down -v` removes the named volume `durable` (`docker-compose.yml` volumes).
2. Catalog `order-short-parts.col.not-built`: "Not built (rounded)" -- `order_short_parts.py:284` rounds half up, revenue from the exact count.
3. Catalog `order-short-parts.option.order-nothing.record`: "Order nothing: about {notBuilt} {baskets} not built, {lost} of forecast revenue." -- same evidence; measured 2642.5 and 394.82.
4. `39-order-short-parts.md:3`: "about" before 2,643 -- measured 2642.5.

**Placed rows, proof checks (tree at fc197090):** Build Your Own Dataset -- `data/second/` (17 CSV + manifest), `python/ocudocket_tools/generator.py`, seed `1` (`data/second/manifest.json` generator.seed "1"; part 12 lines 3, 25, 41), snapshot 2026-12-11 (manifest snapshotDate), "supplied catalog with its own orders, stock, shipments, demand, prices and dates" (part 12 line 3), `OCUDOCKET_DATASET=second` (part 12 line 10; `Config.cls:132`), heading "A second dataset" (part 12 line 1), `expected/second/2026-12-11/` (12 files), the checked sentence = `RECORDED_SENTENCE` (U-257; NoClaim allows it on a README line naming the dataset, `test_second_dataset.py` case "| Build Your Own Dataset |"). Embedded Python -- `python/` packages; `OcuDocket.Rules.Bridge` runs them (`Bridge.cls:123` `Language = python`); every decision, job and warning runs through `Recompute.cls:38` -> `ocudocket_io.recompute.run` (all plug-ins); the weather feed `Flow/Weather.cls:60` -> `ocudocket_io.weather_feed:fetch`; the generator `##class(OcuDocket.Ops.Generator).Run` -> `Bridge.Tool("generator")` (`Generator.cls:31-36,40`). No fact contradicted: no Planner decision needed.

**Ledger inbox:** DW-790 and DW-787 (the row carries the U-257 sentence) -- tasks 3-4. DW-718 -- task 5. DW-777 -- tasks 6-7. DW-446 -- tasks 8-9 (today `ci/readme.py check` reads 0 figures, release/steps `0`; with every step on: 195 figures, 45 definitions, 0 skipped, exit 0; unmarked 3+ digit numbers left: ports 52773 and 8088, `3.12`, `401`, none a figure; part 12 and the new rows state no engine figure). Declined DW-768: the lead's planning amendment. Declined DW-787's residual: Story 30.1's AC and the context on OCD-epic30 give the retired S-7 wording; a planning amendment, the lead's/orchestrator's.

**Rule 1/2:** No service introduced; no consumers. Extends: `package-files.test.sh` `module_check`; `readme.test.sh` mutants; `readme.py` guard beside the equality guard; `test_readme_whole_entry.py` lists; the recorded sentence from `test_second_dataset.RECORDED_SENTENCE`.

**Footprint extensions (none held):** `module.xml`, `contract/*.json`, `mcp/src/server.ts`, `mcp/package.json`, `mcp/package-lock.json`, `web/package.json`, `web/package-lock.json`, `ci/tests/package-files.test.sh`, `ci/readme.py`, `ci/tests/readme.test.sh`, `src/OcuDocket/Text/OrderShortParts.cls`, `web/src/generated/strings.ts`, `python/tests/test_order_short_parts_catalog.py`, `python/tests/test_readme_second_dataset.py`.

## Verification

**Commands:**
- `(loop) bash ci/tests/package-files.test.sh` -- expected: red before the bump (the module pin), then no FAIL.
- `(loop) bash ci/tests/package-version.test.sh` -- expected: red before the bump (the version case names module.xml and each file), then no FAIL. (The version case lives in this new file: `package-files.test.sh` stood at 988 lines and the version case took it past `ci/static-checks.sh`'s 1000-line limit.)
- `(loop) cd python && python3 -I -B -m unittest discover -s tests -t . -p test_readme_whole_entry.py -v` -- expected: red with the rows absent, then OK.
- `(loop) cd python && python3 -I -B -m unittest discover -s tests -t . -p 'test_second_dataset*.py'` -- expected: OK (NoClaim full-tree scan finds nothing in the test file).
- `(loop) cd python && python3 -I -B -m unittest discover -s tests -t . -p test_readme_second_dataset.py` -- expected: red before the sentence, then OK.
- `(loop) cd python && python3 -I -B -m unittest discover -s tests -t . -p test_order_short_parts_catalog.py` -- expected: red before the catalog edit, then OK.
- `(loop) bash ci/tests/readme.test.sh` -- expected: red before the guard (the near-miss mutant passes), then no FAIL.
- `(once) python3 ci/readme.py check` -- exit 0. `(once) bash ci/tests/wording-readme.test.sh` -- no FAIL.
- `(once) cd python && python3 -I -B -m unittest discover -s tests -t . -p test_readme_order_short_parts.py` -- OK.
- `(once) bash ci/tests/contract.test.sh` and `(once) bash ci/tests/contract-content.test.sh` -- no FAIL.
- `(once) bash ci/mcp-tests.sh` -- PASS (npm ci accepts the lock).
- `(once) cd web && node tools/generate.mjs && node --test tools/` -- no drift, OK; `(once) cd web && npx ng test --watch=false` -- OK.
- `(once) bash ci/tests/release-tree.test.sh` -- no FAIL. `(once) bash ci/static-checks.sh` -- no FAIL (read-only).
- `(once)` load and compile `OcuDocket.Text.OrderShortParts` on slot C (`server: ocudocket-slot-c`, namespace `SC`, identity checked first) -- compiles.
- `(once) TMPDIR=<scratchpad> bash ci/tests/python-unit.test.sh > <scratchpad>/e30-1-tier1.log 2>&1; echo rc=$?` then grep `FAIL:`/`ERROR:` -- rc=0.

**Shared surfaces:** module.xml Version (read by `install-tier/stack.sh`, after-start, demo label); the order-short-parts catalog texts and `strings.ts`; the Bonus Table rows and `NOT_YET_PLACED`; `ci/readme.py`'s guard over every README part. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19), one per AC:** AC1 `mcp/src/server.ts` back to 0.1.0 in a copy -> version case red. AC2 one word of the dataset Proof changed -> `test_b` red. AC3 the U-267 sentence removed -> `test_readme_second_dataset` red. AC4 "about" removed from the record -> catalog test red. AC5 the near-miss guard removed from `readme.py` -> `readme.test.sh` near-miss mutant red.

**Red first and mutation lines (implement stage; logs in the session scratchpad `<tmp>/claude-501/s/808540221120/scratchpad/`):**
- red-first: `ci/tests/package-version.test.sh` version case (moved from `package-files.test.sh` for the 1000-line limit) + the module pin in `ci/tests/package-files.test.sh` -- on today's tree FAIL "module.xml Version is '0.1.0', not '1.0.0'" and every contract file, mcp/ and web/ file and server.ts named with both versions -- `<tmp>/claude-501/s/808540221120/scratchpad/e30-1-package-red.log`. Green after the bump: `e30-1-package-green.log`.
- mutation: AC1 `mcp/src/server.ts` set back to 0.1.0 in the repository -> `package-version.test.sh` FAIL "mcp/src/server.ts McpServer version is '0.1.0', not '1.0.0'" (`e30-1-mut1.log`); also pinned inside the test by its copies (server.ts at 0.1.0, `contract/strip.json` at 0.1.0, module.xml at 1.0.1, a lock's `packages[""]` entry at 0.1.0); reverted from a copy, tree identical.
- red-first: `test_readme_whole_entry.py` `test_b_the_placed_texts_are_the_owner_approved_words` -- Bonus rows Build Your Own Dataset and Embedded Python missing -- `e30-1-whole-red.log`. Then `test_d` needed `python/ocudocket_tools/generator.py` in the test's `COPIED` list (added); green: `e30-1-whole-green.log`.
- mutation: AC2 "made by OcuDocket's own dataset generator" changed in the dataset Proof -> `test_b` FAIL (`e30-1-mut2.log`); reverted. The test also holds two copy mutants (seed `2`; "So does the weather feed").
- red-first: `test_readme_second_dataset.py` `test_an_installed_instance_keeps_its_dataset_and_the_part_says_how_to_change_it` -- count 0 != 1 -- `e30-1-second-red.log`.
- mutation: AC3 the U-267 sentence removed from part 12 -> that test FAIL (`e30-1-mut3.log`); reverted.
- red-first: `test_order_short_parts_catalog.py` -- `test_the_cautious_option_and_the_order_nothing_option_state_their_figures` ("about" absent) and `test_the_not_built_count_is_said_to_be_rounded_...` ('Not built' != 'Not built (rounded)') -- `e30-1-catalog-red.log`.
- mutation: AC4 "about" removed from `option.order-nothing.record` in `OrderShortParts.cls` -> both tests FAIL (`e30-1-mut4.log`); reverted.
- red-first: `ci/tests/readme.test.sh` -- on today's `ci/readme.py` four cases FAIL: the 4322 beside 4321 mutant (rc 0), 1233 and $1,235 beside 1234, and the whole-README 10571 beside 10570 (rc 0; the whole README with every step on already passes: 195 figures, 45 definitions, 0 skipped) -- `e30-1-readme-red.log`. Green after the guard: `e30-1-readme-green.log`.
- mutation: AC5 the near-miss branch of `ci/readme.py` disabled -> the same four cases FAIL (`e30-1-mut5.log`); restored with `cp`, tree identical.

**Results of the other lines (all after the last edit):** `ci/tests/package-files.test.sh` rc 0; `ci/tests/package-version.test.sh` rc 0; `ci/tests/readme.test.sh` rc 0; the five Python files above OK; `python3 ci/readme.py check` rc 0 (shipped steps: 0 figures); the whole README with every step on: 195 figures and 45 definitions, 0 skipped, rc 0; `wording-readme`, `contract`, `contract-content`, `release-tree` tests no FAIL; `ci/mcp-tests.sh` PASS 160 tests; `node tools/generate.mjs` then `node --test tools/` 289 pass; `ng test` 1139 pass; `OcuDocket.Text.OrderShortParts` loaded and compiled on `ocudocket-slot-c` / `SC` (IRIS 2026.1 checked first). `web/src/generated/strings.ts` is gitignored: regenerated, not part of the diff. Not run by the implement stage (the parent runs them): `ci/tests/python-unit.test.sh`, `ci/static-checks.sh`.

- mutation: review patch, part 39 -- "about" deleted before the marker in `docs/readme/39-order-short-parts.md` -> `test_readme_order_short_parts.py` `test_the_part_states_the_rule_the_options_the_forecast_and_what_approve_creates` FAIL; restored from a copy, tree identical. (red-first for the same assertion: the sentence did not exist in the test before this pass; it passes on the tree with "about".)

**Code review 2026-12-16, the patched checks (each mutation applied, red observed, restored from a scratchpad copy, tree identical by `git status --short`, `git diff --stat` and checksums; logs `e30-cr301-mut*.log` in the session scratchpad):**
- mutation: AC5 `NEAR_FLOOR = 10 ** 9` in `ci/readme.py` -> `ci/tests/readme.test.sh` "the whole README with an unmarked number one above part 008's shortfall" FAIL (the figure now read from `expected/supplied/2026-12-11/step-2a-engine.json`), with the four fixture near-miss mutants.
- mutation: AC2 the closing `/?` taken out of `check_claims`' path pattern -> `test_readme_whole_entry.py` `test_d_every_path_section_and_link_exists` FAIL (the `data/third/` mutant not found).
- mutation: AC2 the class pattern made to match nothing (`XcuDocket`) -> `test_d` FAIL (the `OcuDocket.Rules.Bridges` mutant not found).
- mutation: "minimise" put into part 12 -> `test_e_the_public_text_rules_hold` FAIL (part 12 and part 39 are now in `EDITED_PARTS`).
- mutation: AC1 an extra `contract/zz.json` at info.version 0.1.0 in a scratchpad copy of the version files -> `ci/tests/package-version.test.sh` version case FAIL naming `contract/zz.json` (the script before this review passed that case on the same copy), and the bundle case's FAIL now carries `ci/contract.py`'s finding instead of a bare "bundle failed".

**Additions beyond the Footprint list:** new file `ci/tests/package-version.test.sh` (the version case and its four mutants; a tier 1 file the list script picks up by glob); `ci/readme.py`'s docstring names no figure value (`python/tests/test_backtest.py` forbids the backtest figures in it); `python/tests/test_readme_whole_entry.py` (`COPIED` gains `python/ocudocket_tools/generator.py`; imports `RECORDED_SENTENCE` from `tests.test_second_dataset`).

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** Every OcuDocket version is 1.0.0 (module.xml, the ten contract files, mcp/ and web/ package files and locks, the version mcp/src/server.ts announces), pinned by the new tier 1 file `ci/tests/package-version.test.sh` and the module pin in `ci/tests/package-files.test.sh`. The Bonus Table has the Build Your Own Dataset and Embedded Python rows word for word; part 12 says an installed instance keeps its dataset; part 39, the catalog record and the "Not built" column say "about" / "(rounded)"; `ci/readme.py` fails an unmarked number of 100 or more within 1 of a loaded figure, and `ci/tests/readme.test.sh` reads the whole README with every step on (195 figures, 45 definitions, 0 skipped).

**Files changed:** `module.xml`, `contract/*.json` (10), `mcp/src/server.ts`, `mcp/package.json`, `mcp/package-lock.json`, `web/package.json`, `web/package-lock.json` (0.1.0 to 1.0.0); `ci/tests/package-files.test.sh` (module pin), `ci/tests/package-version.test.sh` (new), `ci/readme.py`, `ci/tests/readme.test.sh`; `docs/readme/05-bonus-table.md`, `12-second-dataset.md`, `39-order-short-parts.md`; `src/OcuDocket/Text/OrderShortParts.cls`; `python/tests/test_readme_whole_entry.py`, `test_readme_second_dataset.py`, `test_order_short_parts_catalog.py`, `test_readme_order_short_parts.py`.

**Review:** 15 findings: 2 patches applied (part 39's "about" pinned by a test; the lock-file mutant's wanted text), 2 deferred (the NEAR_FLOOR boundary; volumes built at 0.1.0), 11 rejected with reasons in the Review Triage Log. Follow-up review recommended: false (one medium patched, no high).

**Verification (after the last patch):** `package-files.test.sh`, `package-version.test.sh`, `readme.test.sh`, `wording-readme.test.sh`, `release-tree.test.sh` no FAIL; the five Python test files OK; `ci/readme.py check` rc 0; `ci/static-checks.sh` rc 0; `ci/tests/python-unit.test.sh` PASS (2062 tests; scratchpad `e30-1-tier1c.log`); contract, contract-content, mcp-tests, `node --test tools/`, `ng test` and the slot C compile ran in the implement pass with no later change to their inputs.

**Residual risks:** the two deferred items; the package-files/package-version split (the spec named package-files.test.sh; its 1000-line limit forced the new file).

## QA Verification (QA stage)

- (QA) `mcp/test/server-version.test.mjs` (new; found by `ci/mcp-tests.sh`): starts the real MCP server over stdio, as a client would, and reads `serverInfo` from the `initialize` answer: name `ocudocket`, version `1.0.0`, equal to `mcp/package.json`'s version (Rule 3: the announced version, not a grep of `server.ts`). mutation: `mcp/src/server.ts` McpServer version set to 0.1.0 -> that test red (`'0.1.0' !== '1.0.0'`); restored from a copy, tree identical.
- (QA) `ci/tests/package-version.test.sh` gains `bundle_check`: builds the published contract with `ci/contract.py bundle` (the call `ci/release-tree.sh` makes) and reads the built file's `info.version`. mutation: `contract/common.json` info.version set to 0.1.0 -> both the source case and the bundle case FAIL (the bundle case names `the bundle's info.version is '0.1.0'`); restored from a copy.
- (QA) `ci/tests/readme.test.sh` closes DW-806: an unmarked 100 beside a figure 101 FAILs ("within 1 of the reference figure 101", pins the floor itself) and an unmarked 99 beside a figure 100 passes (pins one below the floor). mutation: `NEAR_FLOOR = 1000` -> the 100/101 case red; `>=` changed to `>` -> the 100/101 case red; `NEAR_FLOOR = 99` -> the 99/100 case red; `ci/readme.py` restored from a copy, tree identical.
- (QA) extra mutations for ACs whose implement-stage mutation was a different one: AC2 the Embedded Python and Docker rows swapped in `05-bonus-table.md` -> `test_readme_whole_entry.py` `test_c_the_bonus_table_follows_the_template` red; AC4 the heading "Not built (rounded)" back to "Not built" in `OrderShortParts.cls` -> `test_order_short_parts_catalog.py` `test_the_not_built_count_is_said_to_be_rounded_...` red. Both restored from copies.
