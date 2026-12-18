---
title: 'Commit one generated dataset with its manifest'
type: 'feature'
created: '2026-12-13'
status: 'done'
baseline_revision: 'c063ecb4cbe0480bb69c5a2f24a29cde182162af'
baseline_commit: '16f2723f4b4242577f211120ca6045f9618a0ef4'
review_loop_iteration: 0
followup_review_recommended: false
context: []
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The dataset bonus ("Create your own dataset and use it as input to your application") needs one generated dataset in the repository that Story 21.3 can install, and today nothing generated is committed. Three guards also refuse any CSV file under `data/`, and `ci/dataset.py fetch` would fail on a dataset folder with no `source`. The guards exist so that the supplied dataset's files are fetched and never committed.

**Approach:** Generate seed `1` at snapshot date `2026-12-11` into `data/second/` with Story 21.1's generator. Commit the folder unchanged: 17 CSV files and `manifest.json`, LF line endings. Teach `ci/dataset.py` what a generated dataset is: its manifest has a `generator` block and no `source`, its files sit in its own folder, and nothing is fetched for it. Narrow the two CSV guards to allow exactly the files that a generated dataset's manifest lists. A new tier 1 test pins four things over the committed folder: it is byte-identical to the generator's output, it has no `expected/` folder, the rules core decides on it, and the DW-602 and U-209 conditions hold.

## Boundaries & Constraints

**Always:**
- The dataset:
  - `data/second/` is the generator's output for seed `"1"` and snapshot date `2026-12-11`, never edited by hand.
  - It holds exactly `manifest.json` and the 17 files the manifest lists, UTF-8 with LF endings.
  - The manifest's `name` is `Generated dataset, seed 1`. Its `generator` block is `{"tool": "ocudocket_tools.generator", "seed": "1"}`, its `snapshotDate` is `2026-12-11` and its `horizon` is `2027-01-31`.
  - The dataset id, which is also the folder name and Story 21.3's setting value, is `second`.
- What counts as a generated dataset: a folder `data/<id>/` whose `manifest.json` keys are exactly `name, snapshotDate, horizon, generator, files`, in that order.
  - `generator` is exactly `{tool: "ocudocket_tools.generator", seed: <1 to 9 digits, no leading zero>}`.
  - Each `files` entry has exactly the keys `{file, table, rows, loader}`, and each `file` is a plain name ending in `.csv`, with no `/` and no `..`.
  - The predicate lives in one place, `ci/dataset.py`. The shell guards ask it and never parse JSON themselves.
- Guards keep their intent. A CSV file under `data/` still fails both guards unless it is a file that a generated dataset's manifest lists, directly in that dataset's folder. Each guard keeps its current FAIL text (`CSV file under data/: ...` and `... is a CSV file under data/`), so the existing mutants keep passing.
- The `ci/dataset.py` contract:
  - `check` runs these checks on a generated dataset, each one printed as a PASS or FAIL line:
    - keys and generator block;
    - name and dates;
    - every listed file is in the folder;
    - the folder holds nothing but `manifest.json` and the listed files;
    - each `rows` equals the parsed data rows;
    - exactly one `LoadBOM`, and it comes last;
    - no table listed twice;
    - the `LoadData` files are in name order;
    - the bill of materials file name is lowercase, its header has no space, and `IsAlternate` holds only 0 or 1.
  - `check` never prints a SKIP line for a generated dataset and ignores `--files` for it. It still runs every current check on a dataset that has a `source`.
  - `fetch` prints one PASS line for a generated dataset, saying nothing is fetched, and requests nothing. `--to` counts only datasets that have a `source`.
  - A new `generated [data-dir]` subcommand prints `<id>/<file>`, one line per listed CSV of each generated dataset, sorted, and exits 0.
- US spellings. No repository text may say the second dataset's figures were checked or reviewed. Constant SQL (none is written).

**Never:**
- Write any file under `expected/`.
- Edit `python/ocudocket_tools/generator.py`, `python/ocudocket/**`, `python/ocudocket_io/**`, `src/OcuDocket/Rules/**` or any held file. Held files include `.gitignore`, `ci/install-tier/**`, `ci/tests/package-files.test.sh`, `python/tests/test_lots_source.py` and `FigureGateTest.cls`.
- Delete or skip a guard. Allow CSV files by folder name (for example, hard-coding `second`).
- Edit `.dockerignore`, `module.xml`, `Dockerfile` or the installer. Those belong to the install path (21.3).
- Add the install path, the dataset setting, an install-tier test or a README part (all 21.3).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Committed folder | `data/second/` | byte-identical to `generator.main(["1","2026-12-11",<tmp>])`, same file list | test names the first differing file |
| Check, repo | `ci/dataset.py check data` (with or without cache) | only PASS lines for `second`; `supplied` as today | none |
| Fetch, repo | `ci/dataset.py fetch` | `PASS supplied: ...` as today, plus one `PASS second: ...` line that says nothing is fetched; rc 0 | none |
| Generated, row count off | `second` manifest `rows` changed by one | FAIL `... has N rows, the manifest says M` | rc 1 |
| Generated, unlisted CSV | `data/second/extra.csv` added | FAIL naming `extra.csv`; static-checks and release-check FAIL too | rc 1 |
| Generated, listed file missing | one listed CSV removed | FAIL naming it | rc 1 |
| Generated + source | `source` key added to `second`'s manifest | FAIL on the manifest keys; `generated` lists nothing for it, so its CSVs fail both guards | rc 1 |
| Supplied CSV | a CSV under `data/supplied/` | both guards FAIL as today | rc 1 |
| CSV elsewhere | `data/x.csv`, or `data/second/sub/a.csv` | both guards FAIL | rc 1 |

</intent-contract>

## Code Map

- `python/ocudocket_tools/generator.py` `main(args)` -- read-only. It writes the folder: `[seed, date, folder]`, refuses foreign entries, and rewrites its own 18 names.
- `python/tests/test_generator.py:84-98` `Built`, `:428-453` `RulesCore` -- the sibling of the new test: a temporary-folder generation, and the context `{dataset, asOf, horizon, settings: {"minimum-days": "21"}}` with `plugins.scan(["0","1","2a","3"])`.
- `python/ocudocket/plugins.py:165` `unpriced`, `:230` `detect`. `engine/stock.py:91-112` is the one-price rule (lines of quantity above 0).
- `python/ocudocket/engine/today.py:24` `parts_short_today(tables, as_of, minimum_days)`. `minimum_days` is an `int` and `as_of` is `"YYYY-MM-DD"`. It returns `{"parts": [{"part", ...}]}`.
- `python/ocudocket/engine/deliveries.py`:
  - `:79` `purchase_orders`: `requested` comes from `RequestedDeliveryDate`.
  - `:101` `purchase_order_lines`: a line's own `requested`. The generated header has no date column.
  - `:43` `supply_shipments`: `lines[].orderLine` and `units`.
  - `:120` `on_order`: the lines on order of an `Open` or `PartialShip` order.
- `python/ocudocket/kinds/move_suppliers.py:1-60` (held; read only) -- the plan's U-209 limits: "a date that neither records is left out", and the split line moved by `PurchaseOrderLine` `purchaseOrderId`.
- `ci/dataset.py`:
  - `:30-41`: `KEYS`, `FILE_KEYS`, `LOADERS`.
  - `:81` `check_dataset`. The `source`/`sha256`/fetch checks and `files_dir` are sourced-only. The common `LoadBOM`, table and name-order checks, and the BOM checks, are reused for a generated dataset with `files_dir` = its own folder.
  - `:188` `check`, `:223` `fetch` (the `len(folders) > 1` rule with `--to`), `:254` `main`. The usage line gains `generated`.
- `ci/static-checks.sh`:
  - `:5`: the header bullet.
  - `:80-81`: the CSV guard, `git ls-files --cached --others --exclude-standard -- data`.
  - `:205`: `ci/dataset.py check data`.
- `ci/release-check.sh`:
  - `:8`: the header bullet.
  - `:62-67`: the guard, `find "$tree/data" -iname '*.csv'`. It reaches `ci/dataset.py` as `"$(dirname "$0")/dataset.py"`. `release-tree.sh` and the test both call it from `ci/`.
- `ci/tests/static-checks.test.sh`:
  - `:12`: the header list.
  - `:24-26`: the copy, which includes untracked files, so `data/second` is in it.
  - `:105-106`: the CSV mutants (`data/supplied/...`), which must stay red.
- `ci/tests/release-check.test.sh:6-7,48-50` -- the fixture trees and CSV cases. The `{}` manifest is not generated, so they stay red.
- `ci/tests/dataset.test.sh`:
  - `:1-14`: the header list.
  - `:40-80`: whole-repo cases. These assert no FAIL or SKIP line and parse `^PASS supplied:`.
  - `:90-106`: the mutant helper, which copies only `data/supplied`. Add a sibling helper that copies `data/second`.
- Read-only consumers that must stay green:
  - `ci/tests/python-unit.test.sh:23` and `ci/install-tier/lib.sh:561` (held) run `ci/dataset.py fetch` over every dataset folder.
  - `python/tests/test_lots_source.py:148-155` (held) reads every `data/*/manifest.json`. `second` adds no new table.
- `src/OcuDocket/Core/Config.cls:81-89,129-132` -- the install's default as-of date is the manifest's `snapshotDate` (`ManifestAsOf`). The dataset id is `OCUDOCKET_DATASET`.
- `src/OcuDocket/Api/Marks.cls:11` -- task checks compare only when the dataset is `supplied` and the date is the default, so `second` is "other data" at any date.
- Ships with no list edit:
  - Release tree: `ci/release-tree.sh` runs `git archive`.
  - IPM package: `module.xml:11` copies `data/` whole.
  - Docker image: NOT shipped. `.dockerignore` holds `data/**/*.csv` (see Design Notes, For Story 21.3).

## Tasks & Acceptance

**Execution:**
- `data/second/` (new) -- generate it, from `python/`, with the generator's own entry point: `PYTHONDONTWRITEBYTECODE=1 python3.12 -B -c 'from ocudocket_tools import generator; print(generator.main(["1", "2026-12-11", "../data/second"]))'`. Commit exactly what it writes, with no hand edit.
- `ci/dataset.py` -- the generated-dataset contract in Always:
  - a predicate, for example `generated(manifest)`;
  - `check_dataset` branches: generated checks with `files_dir` = the folder, and every sourced check unchanged;
  - `fetch` skips generated datasets with one PASS line, and `--to` counts sourced datasets only;
  - a new `generated [data-dir]` subcommand;
  - the docstring and the usage line.
- `ci/static-checks.sh` -- the CSV guard drops the paths that `python3 -I ci/dataset.py generated data` prints (prefixed `data/`; an exact-line match, for example `grep -vxF`). The pass text says the listed files of a generated dataset are allowed. Update the header bullet.
- `ci/release-check.sh` -- the same narrowing for `"$tree/data"`, via `python3 -I "$(dirname "$0")/dataset.py" generated "$tree/data"`. Update the header bullet. Keep the FAIL text.
- `ci/tests/dataset.test.sh`:
  - The whole-repo cases now also show `PASS second:` lines and no `FAIL`/`SKIP` for `second`. `fetch` prints one `PASS second:` line.
  - New generated mutants, from a copy of `data/second`: a rows value off by one, an unlisted CSV, a listed file missing, a `source` key added, a seed `"01"`, a `generator.tool` that is another name, an `IsAlternate` of `YES`, and a `file` with a `/`.
  - `ci/dataset.py generated` on the repo prints exactly the 17 `second/<file>` lines.
  - Update the header list.
- `ci/tests/static-checks.test.sh`:
  - The unchanged copy, which holds `data/second`, passes.
  - New mutants: a tracked `data/second/extra.csv` fails; `source` added to `data/second/manifest.json` makes the CSV guard fail (and `ci/dataset.py check`); a CSV at `data/x.csv` fails.
  - The existing `data/supplied` CSV mutants stay red.
  - Update the header list.
- `ci/tests/release-check.test.sh` -- new cases:
  - pass: a tree with a generated folder (a valid generated manifest that lists `a.csv`, plus `a.csv`);
  - fail: an unlisted CSV in that folder;
  - fail: the same folder whose manifest also has `source`;
  - fail: a CSV in a subfolder of the generated folder.
  - Update the header.
- `python/tests/test_second_dataset.py` (new, tier 1; sibling `test_generator.py`, see Design Notes). It reads `data/second` and the constants `SEED = "1"` and `DATE = "2026-12-11"`, and generates once per class into a `tempfile.TemporaryDirectory()`.
  - Folder: the manifest's `generator.seed` and `snapshotDate` equal `SEED` and `DATE`. The file list and every file's bytes equal the fresh generation. Each file is UTF-8 with no BOM, no `\r` and a final `\n`. There is no entry but `manifest.json` and the 17 listed files.
  - No `expected/`: neither `expected/second` nor any path under `expected/` names `second`.
  - Rules core:
    - `csv_files.read(data/second)` raises nothing.
    - `plugins.unpriced == []`.
    - `detect` runs over steps 0, 1, 2a and 3, with `asOf` and `horizon` taken from the manifest and `minimum-days` `21`.
    - It returns at least one `kinds` decision, and the five kinds (measured: one each).
  - DW-602:
    - Worked from the purchase order line rows of quantity above 0, every part has exactly one unit price.
    - No part is both in `today.parts_short_today(tables, DATE, 21)["parts"]` and has two prices.
    - The parts short today are not empty (measured: `PART015`), so the intersection is not vacuous.
  - U-209 (1): every `SC_Data.PurchaseOrder` row has a non-empty `RequestShipDate` and `RequestedDeliveryDate`, and every `deliveries.on_order` line has a `requested` date. No line is left without one of its own or its order's.
  - U-209 (2):
    - No purchase order line is part shipped: the `supply_shipments` units shipping a line are 0 or not below its quantity, and never between 0 and the quantity.
    - No `on_order` line has any supply shipment line.
    - `on_order` is not empty (measured: 63 lines).

**Acceptance Criteria:**
- Given Story 21.1 is merged (it is, on this branch), when seed `1` and snapshot date `2026-12-11` are generated, then `data/second/` holds the generator's output byte for byte: its manifest and 17 files, LF line endings. The seed and the date are recorded in the manifest and in this spec, and the tier 1 folder test is green.
- Given the committed dataset, when `git ls-files expected` and the repository's text are searched, then no `expected/` file exists for it, and `git grep` finds no line that calls the second or generated dataset checked or reviewed (Verification).
- Integration (Rule 1): given the committed folder, when the rules core reads it through `ocudocket_io.csv_files` and `plugins.detect` runs over steps 0, 1, 2a and 3, then it reads with no error and returns at least one decision. All five kinds are raised, and no part is set aside.
- Given the committed dataset, when DW-602's condition is checked, then no part is short today with two purchase prices (tier 1). The result is recorded under Design Notes for the lead to append to DW-602.
- Given U-209's two limits, when the committed dataset is checked, then no purchase order line lacks a requested date of its own and its order's, and no purchase order line is part shipped (tier 1).
- Given the repository with `data/second`, when `ci/static-checks.sh`, `ci/dataset.py check data`, `ci/dataset.py fetch`, `ci/tests/python-unit.test.sh` and `ci/release-check.sh` (on an assembled release tree) run, then each passes. A CSV under `data/` that no generated manifest lists still fails both guards (their tests).


- [x] [Review] U-240 A-4 (Epic 32 retro A-4, bullet on this story; lead ruling U-242, veto): the generated parts must be named as the catalogs name them. Today `data/second` reuses the supplied part ids PART001-PART016 with generated names, while `OcuDocket.Text.ShortToday` and `OcuDocket.Text.OrderShortParts` hold per-part words keyed by id with the SUPPLIED dataset's names, so every short today / order short parts decision on the second dataset names the wrong part (PART015 "Cranberry Chocolate Bark 8 oz" is shown as chocolate covered pretzels). Fix — `python/ocudocket_tools/generator.py`: the 16 parts keep the supplied dataset's identities (the id and the dataset's own name, exactly as `order-short-parts.<p>.one` spells it, U-201); every product, order, line, lot, shipment, price and quantity stays generated from the seed; keep 21.1's rule that no generated PRODUCT name copies a supplied product name, and narrow the part-name test (the 300-seed test) to products. Regenerate `data/second/` with the same seed 1 and 2026-12-11 (never hand-edit it). Tests — tier 1 (in `python/tests/test_second_dataset.py`, and the generator's tests): the set of parts in `data/second` equals the set holding `order-short-parts.part<nnn>.one` keys in the catalogs (read through `ci/catalogs.py dump`, as Epic 32's `test_part_names.py` does), and each part's `order-short-parts.<p>.one` equals its `Name` in `data/second/products.csv`; also every short-today part key exists for each second-dataset part. Re-measure and record: all five kinds still raise a decision on the committed folder, DW-602 and U-209 still hold, row counts. Not now: `python/tests/test_part_names.py` is on Epic 32's unmerged branch; the lead extends it to `data/second` when Epic 32 merges (integrate-forward).

- [x] [Review] DW-704 (harvested from rework 1; ruling U-242 extended, veto): the baskets (PROD001-PROD008) and suppliers (SUP-0001-SUP-0006) of `data/second` carry generated names, while `OcuDocket.Text.OrderShortParts` (`order-short-parts.prod<nnn>.*`, `order-short-parts.sup-<nnnn>.*`) and `OcuDocket.Text.MoveSuppliers` word them by id with the supplied dataset's names, so those decisions would name the wrong basket or supplier on the second dataset. Fix as for parts: every product and supplier id that a catalog words keeps the supplied dataset's id and name (exactly as the catalog spells the dataset's name; read every catalog for ids it words, through `ci/catalogs.py dump`); generated ids the catalogs do not word (if any) keep generated names that copy no supplied name. Everything else stays generated from the seed. Regenerate `data/second/` (seed 1, 2026-12-11). Tier 1: for every id a catalog words (part, product, supplier, any other kind of id found), `data/second` has a row with that id and the catalog's name equals the row's name (one generic test over the dump, extending `PartNames`). Re-measure: five kinds still raise a decision; DW-602; U-209; row counts.

### Review Findings

Code review 1 (2026-12-13, baseline `16f2723f`, the whole story with reworks 1 and 2; four layers, full-opus).

- [x] [Review][Patch] (high) `ci/tests/release-tree.test.sh` is red: its test repository holds `release-tree.sh` and `release-check.sh` but not the `ci/dataset.py` that `release-check.sh` now asks, so "a tree with web/package.json is built" fails, and "a tree that fails ci/release-check.sh" passes for the wrong reason. The test is a `release-check.sh` consumer that `Shared surfaces:` did not name [ci/tests/release-tree.test.sh:25,130]
- [x] [Review][Patch] (low) `fetch` decides "generated" with `generated()`, while `check` routes on the `generator` key. A near-miss generated manifest (seed `"01"`, or `source` added) is fetched as sourced, gets the raw `'source'` text, and counts for `--to` [ci/dataset.py:320-333]
- [x] [Review][Patch] (low) The `--to` rule counts sourced datasets: with none, `fetch --to` exits 0 and fetches nothing, and no test pins that two sourced datasets still fail [ci/dataset.py:322, ci/tests/dataset.test.sh]
- [x] [Review][Patch] (low) Stale test descriptions:
  - The `dataset.test.sh` header leaves out five generated mutants and says each one fails with its own message.
  - The `test_second_dataset.py` docstring names only the parts, and says it "starts no instance beyond that dump".
  [ci/tests/dataset.test.sh:13-18, python/tests/test_second_dataset.py:1-6]
- [x] [Review][Patch] (low) `release-check.test.sh` lacks the matrix row "CSV elsewhere" for `data/x.csv` [ci/tests/release-check.test.sh:58]
- [x] [Review][Patch] (low) The `static-checks.sh` CSV guard reads git's C-quoted paths, so a CSV under `data/` whose name holds a non-ASCII byte, a quote or a backslash passes it. The bug predates this story, on the line it rewrote [ci/static-checks.sh:83]
- [x] [Review][Patch] (low, Rule 19) AC 3's "no part is set aside" (`plugins.unpriced == []`) has no `mutation:` line [this spec, `## Verification`]
- [x] [Review][Defer] (med) The 16 parts, 8 baskets and 6 suppliers keep their supplied names, but the seed still chooses each basket's contents and family and each part's supplier. Examples from `data/second`:
  - The "Nutcracker Nut Sampler" holds cocoa mix, cookies and the wrap set.
  - The "Gingerbread House Kit Basket" does not hold the kit.
  - Golden Oven Bakery supplies the cashews.
  [python/ocudocket_tools/generator.py] — deferred: by-design under rulings U-242 and U-243 ("every other row and quantity stays generated"); ledgered (DW-705) so that a later review does not file it again.
- [x] [Review][Defer] (low) `NoClaim` also fails a truthful negated line (for example "the second dataset has no reviewed expected answers"). It mirrors the spec's own `git grep`, and a strict pattern is the safe side of AD-21 (c) [python/tests/test_second_dataset.py:173-202] — deferred: wontfix-accepted (DW-706), `reopen_if` a true negated line in Story 21.3's README part or the Bonus Table turns it red.

Rejected:
- `false` Auditor and Edge: a `data/supplied/manifest.json` rewritten in the generated shape would skip the supplied-only checks and let its CSV files pass the guards. Refuted, because the suite and the generator stop it:
  - `dataset.test.sh` needs `PASS supplied: ... in <cache>` and `add up to 30938`.
  - `test_generator.py`'s `supplied()` reads the cache by the manifest's `source` commit.
  - The install fetches by `source`.
  - The generator refuses `data/supplied`, because the folder holds `LICENSE`.
- `low` Blind: a "generated" manifest is not checked against the generator's output, so forged files could pass. The predicate is the spec's own (shape only). The guards stop accidents, not forgery, and the byte test pins `data/second`.
- `low` Blind and Edge: a dataset folder whose name holds a line break splits the `generated` output. This is theoretical: the folder name would have to be built for it. What would make it real: a dataset id other than letters, digits, dot, underscore and hyphen.
- `low` Blind: the two 300-seed name tests repeat seed-independent checks, at about 7 s each. The U-240 A-4 bullet names the 300-seed test.
- `low` Edge: a CSV field over 131072 characters raises `csv.Error` as a traceback. This is unreachable: the generator writes short cells, and the upstream files are pinned by sha256. The traceback still fails the run.
- `low` Edge: `valid_date` takes a date with a trailing line break. This is theoretical and predates this story: the generator writes `isoformat()` through `json.dump`, and the byte test pins the manifest.
- `low` Edge: a generated entry's table name is not checked. Adjudicated in review pass 1.
- `low` Edge and Verification gap: an ignored `.DS_Store` in `data/second` fails `check` and the folder tests. This is spec-bound: the folder holds nothing but `manifest.json` and the listed files, the generator refuses foreign entries, and the FAIL line names the file.
- `low` Edge: `zip` truncates if `SUPPLIERS`, `BASKETS` or `PARTS` changes. Adjudicated in rework review 2: the 300-seed tests go red.
- `low` Edge: an id that only a non-name key words is not checked for a row. Adjudicated in rework review 2.
- `low` Verification gap: in `DW602.test_no_part_is_short_today_and_has_two_prices`, the intersection assertion cannot fail, because `parts_short_today` raises first on a part with two prices. The test still goes red through that error, and AC 4's pinning test is `test_every_part_has_exactly_one_unit_price`.
- `low` Verification gap: the three changed `test_generator.py` tests need the host cache. That is the existing pattern of the file, and a missing cache fails loudly. Adjudicated twice.
- `low` Verification gap: `NoClaim` reads untracked, unignored files, and skips outside a git work tree. This is by design: those files are about to be committed, `static-checks.sh` lists files the same way, and the skip applies only with no work tree.
- `low` Verification gap: the generated cases of `dataset.test.sh` run only after its network fetch. Adjudicated in review pass 1: that is the existing behavior of the test.

## Spec Change Log

- 2026-12-13 (lead): rework iteration 2 for DW-704 (deferred by rework 1): U-242 extended to baskets and suppliers.

- 2026-12-13 (lead): re-opened before code review for the U-240 A-4 bullet added to this story on the feature head (integrated forward at e8e7cbf1); ruling U-242 (veto): parts keep the supplied ids and names; data/second regenerated.

## Review Triage Log

### 2026-12-13 - Review pass
- verdicts: 15 findings (merged duplicates across layers share a row) - high 0, medium 2, low 13, false 0, maybe-false 0
- findings:
  - `[low]` `[patch]` Blind: seed wording in the `ci/dataset.py` docstring says whole number, the predicate wants a string - docstring reworded.
  - `[low]` `[reject]` Blind: the seed rule is duplicated in `ci/dataset.py` and the generator, nothing compares them - the CI script stays standard-library only; the committed manifest is pinned byte for byte, so a drift shows at once; a cross-check adds a test dependency for no observed harm.
  - `[medium]` `[patch]` Blind and Edge: a listed file name may hold a control character and split the `generated` line output - `plain_csv_name` now accepts only letters, digits, dot, underscore and hyphen; mutant "line break in a file name" added.
  - `[low]` `[patch]` Blind and Edge: `release-check.sh` and `static-checks.sh` hid a failing `generated` call behind `2>/dev/null` - both now fail with their own text and show stderr.
  - `[low]` `[reject]` Blind: DW-602 tests repeat the price map and the docstring is looser than the first test - cosmetic; both tests pass for their own reasons.
  - `[low]` `[reject]` Blind: no check that every purchase order line points at an existing order - the line file has no date column, the folder is pinned byte for byte, and the generator's tier 1 tests own referential integrity.
  - `[low]` `[reject]` Blind: `check_generated` does not check horizon is after the snapshot date - the spec's check list says "name and dates"; the committed manifest is pinned byte for byte.
  - `[low]` `[reject]` Edge: table name pattern not checked - the spec defines the predicate exactly; the rules-core test reads the folder through `ocudocket_io`, which rejects a bad table.
  - `[low]` `[reject]` Edge: a mistyped `--files` folder passes when only generated datasets exist - the spec says `--files` is ignored for a generated dataset.
  - `[medium]` `[patch]` Verification gap: no mutant for the generated name, dates and duplicate file - four `gmutant` cases added (empty name, impossible date, file listed twice, line break in a name).
  - `[low]` `[patch]` Verification gap: no generated mutant reaches the shared `check_tail` for a table listed twice - `gmutant` "table listed twice" added.
  - `[low]` `[patch]` Verification gap: missing `mutation:` lines (LF and no BOM test, folder-holds test, the `static-checks.sh` guard, the `release-check.sh` subfolder and unlisted cases) - all four mutations applied, observed red and recorded above.
  - `[low]` `[patch]` Verification gap: `NoExpected` passes if `expected/` is gone - asserts `expected/supplied` is a folder; mutation recorded.
  - `[low]` `[reject]` Verification gap: the rules-core test never asserts about a part set aside beyond `unpriced == []`; the DW-602 second test repeats the first - `unpriced` is the engine's own set-aside list, and the duplicate costs nothing.
  - `[low]` `[reject]` Verification gap: `dataset.test.sh` hard-codes two PASS lines and needs internet before the generated cases - both are existing behavior of that test (it fetches the supplied dataset by design).
  - Intent alignment audit: descriptive. It names the Python-core-only rules check, the untouched `.dockerignore` (Story 21.3, in the spec's Design Notes) and the seed string form as divergences from the widest readings; none is a finding against the spec.

### 2026-12-13 - Review pass (rework 1, U-240 A-4)
- verdicts: 18 findings - high 0, medium 1, low 16, false 1, maybe-false 0
- findings:
  - `[medium]` `[defer]` Blind: baskets (and suppliers, per the intent audit) still carry generated names while the catalogs word them by id - pre-existing and outside ruling U-242, which names parts only; recorded in `deferred:`.
  - `[low]` `[patch]` Blind and Verification gap: category and family of the parts are not pinned against the supplied rows - the 300-seed test now compares id, name, category and family.
  - `[low]` `[patch]` Blind: the `test_second_dataset.py` docstring did not name the catalog dump - reworded.
  - `[low]` `[patch]` Blind and Edge and Verification gap: the basket count 8 was hard-coded - now `generator.BASKETS`.
  - `[low]` `[reject]` Blind: raw row indexes in the new generator test - the generated rows have no header; the layout is the generator's own.
  - `[low]` `[reject]` Blind: one long docstring line in `generator.py` - cosmetic.
  - `[low]` `[reject]` Blind: `PART_ROWS` copies the supplied part rows - the copy is the point of U-242, and the 300-seed test ties it to the supplied dataset.
  - `[low]` `[reject]` Edge: no module-level guard that `PART_ROWS` has `PARTS` rows - the 300-seed test fails on any other length.
  - `[false]` `[reject]` Edge: a basket could be named like a part - baskets are built from the `BASKET_FIRST` and `BASKET_LAST` words only, which no part name uses.
  - `[low]` `[reject]` Edge: the catalogs dump has no timeout - a local script that returns at once.
  - `[low]` `[reject]` Edge (3 rows): stale PART015, 63-line and 612-order figures in earlier spec text - a finding whose fix edits the spec; the Design Notes mark the earlier figures superseded and give the new ones.
  - `[low]` `[patch]` Verification gap: the second and third `PartNames` tests pass on an empty part set - `setUpClass` now fails unless `products.csv` holds `generator.PARTS` parts.
  - `[low]` `[reject]` Verification gap: no mutation removes one short-today key - the test reads the real catalog, and the `PART017` case shows it red.
  - `[low]` `[reject]` Verification gap: tests read the cached supplied dataset - the existing pattern of `test_generator.py`.
  - Intent alignment audit: descriptive. Reading A (parts only, names equal the catalog words) is implemented; reading B (baskets and suppliers) is the deferred item.

### 2026-12-13 - Review pass (rework 2, DW-704)
- verdicts: 15 findings - high 0, medium 1, low 14, false 0, maybe-false 0
- findings:
  - `[low]` `[reject]` Intent audit: descriptive; the tests pin the CSV files against the catalog dump, no test renders a decision - the intent's text asks for exactly that test (a tier 1 test over the dump); rendering is the Text classes' own tests.
  - `[medium]` `[patch]` Blind: the DW-602 and U-209 result blocks and the Auto Run Result still held the earlier figures (`PART002`, 591, 939, 61) - the two result blocks now read `PART011`, 586, 931, 58, and the Auto Run Result covers this pass.
  - `[low]` `[reject]` Blind: no verification record for this pass - the Auto Run Result and the commands at finalize record it.
  - `[low]` `[patch]` Blind, Edge and Verification gap: the unknown-id check flags only letters plus 3 or more digits, but its wording says any other kind - wording now states the shape; no catalog key has another shape (measured with the dump).
  - `[low]` `[reject]` Blind: `.many` plurals are not checked against the names - the catalogs word the name by `.one` and `.name`; the AC asks for the name only.
  - `[low]` `[reject]` Blind: the set test is misnamed, counts parts again and has no docstring - cosmetic; both tests pass for their own reasons.
  - `[low]` `[reject]` Blind and Edge: `zip` over the name tuples truncates if `SUPPLIERS` or `BASKETS` changes - the 300-seed test compares every row with the supplied rows and goes red; a guard adds a branch for no reachable harm.
  - `[low]` `[reject]` Edge: an id that only a non-name key words (for example `.many`) passes - every worded id has a `.one` or `.name` key in the dump.
  - `[low]` `[reject]` Edge: `locations.csv` names are not checked against supplied names - no catalog words a location, and the DW-704 text names product and supplier ids only.
  - `[low]` `[reject]` Edge: the U-240 A-4 text still says no generated product name copies a supplied one - a finding whose fix edits the spec; DW-704 supersedes it for baskets and says so.
  - `[low]` `[reject]` Verification gap: the two name tests read the cached supplied dataset - the existing pattern of `test_generator.py`; a missing cache fails loudly.
  - `[low]` `[reject]` Verification gap: the id-shape blind spot - same row as the patched wording.
  - `[low]` `[reject]` Verification gap (no gaps): all changed tests have a `mutation:` line.
  - `[low]` `[reject]` Intent audit: the generator edit is outside the original boundary - the lead's rulings U-240 and U-242 reopen it.
  - `[low]` `[reject]` Intent audit: the mutation record has none on rendered output - same as row 1.

## Design Notes

**Decided in-stage:**
- Seed `1`, snapshot date `2026-12-11`, folder and id `second`. Measured at planning on this branch (Python 3.12, the rules-core helper of `test_generator.py`):
  - All five kinds raise one decision each.
  - Both jobs are raised.
  - `unpriced` is `[]`.
  - Short today: `PART015`.
  - 63 lines on order.
  - Seed `1` is also a `test_generator.py` case.
- The snapshot date equals the owner-fixed default as-of ("The as-of date is set at install only. The default is Friday, December 11, 2026."):
  - `Config.ManifestAsOf` makes an install's default as-of its manifest's `snapshotDate`. With this date, Story 21.3's install needs no as-of value, its as-of default is the owner-fixed date for either dataset, and a reset keeps both (they are in the saved copy).
  - The horizon equals the supplied one (`2027-01-31`).
  - `Marks.cls` still treats `second` as other data, because it compares the dataset id too.
  - A later snapshot date would have made the install's default as-of differ from the owner-fixed text, and would have put the clock-related views far from the demo's dates.
  - Cost, for 21.3: the "Data as of" header and the status envelope's date read the same as the supplied dataset's. 21.3's test must tell the datasets apart by the dataset id or the decision list, not by the date alone.
- Ships in the release tree (`git archive`) and the IPM package (`module.xml` copies `data/` whole). No file list changes.
  - `ci/tests/package-files.test.sh` (held) pins the copies, not their content, so it needs no edit and no grant.
- One predicate, in `ci/dataset.py`. Both shell guards ask `ci/dataset.py generated`, so a CSV is allowed only when a valid generated manifest lists it, and a folder name never allows one. A manifest that has `source` is never generated, so `data/supplied` can never become allowed.
- No CLI in the generator: the one-line `python3.12 -B -c` call to `generator.main` is the generation command. It is the tool's existing entry point; 21.1's tier 2 test proved that host and instance give the same bytes.

**DW-602 result (for the lead to append):** 2026-12-13, seed 1 at 2026-12-11 (`data/second`):
- Each of the 16 parts has one purchase price (lines of quantity above 0), so no part has two prices.
- The part short today is `PART011` (re-measured after DW-704; it was `PART015`, then `PART002`).
- No part is both. The reopen condition is not met.
- `test_second_dataset.py` pins it.

**Measured again at implement (2026-12-13), before the U-240 A-4 regeneration (superseded by the figures below):** 612 purchase orders, 969 purchase order lines, 16 priced parts with one price each, part short today `PART015`, 63 lines on order, all five kinds raised. These match the planning values.

**Re-measured after U-240 A-4 (2026-12-13), `data/second` regenerated with seed 1 at 2026-12-11 (the generator names the 16 parts as the supplied dataset does):**
- Row counts: carriers 3, customers 10, demandPlan 48, inventoryThresholds 16, locations 17, productInventory 87, products 24, purchaseOrderLines 939, purchaseOrders 591, salesOrderLines 2685, salesOrders 1341, salesShipmentLines 2302, salesShipments 1164, suppliers 6, supplyShipmentLines 878, supplyShipments 549, bom 36.
- All five kinds still raise one decision each; `unpriced` is `[]`.
- DW-602: each of the 16 parts has one purchase price. The part short today is now `PART002` (it was `PART015`: the seed's draws moved when the part names stopped using them). No part is both short today and priced twice, so the reopen condition is still not met.
- U-209: all 591 purchase orders have both requested dates; none of the 939 lines is part shipped; the 61 lines on order (63 before) have no shipment line.
- The 16 parts are `PART001`-`PART016` with the supplied names, category and family. The tier 1 `PartNames` tests read the catalogs through `ci/catalogs.py dump`: the part set equals the set holding `order-short-parts.part<nnn>.one` keys, each `.one` equals the part's `Name` in `data/second/products.csv`, and every `short-today.<part>.{many,needed,one,per-unit,title}` key exists.
- The supplier names still differ from the catalogs' supplier words (`order-short-parts.sup-0006.name` and the like); the ruling covers the parts only. (Closed by DW-704, below.)

**Re-measured after DW-704 (2026-12-13), `data/second` regenerated with seed 1 at 2026-12-11 (the generator names the 8 baskets and 6 suppliers as the supplied dataset does):**
- The catalogs word three kinds of id, read through `ci/catalogs.py dump`: `part001`-`part016`, `prod001`-`prod008` (`order-short-parts.<id>.one`) and `sup-0001`-`sup-0006` (`.name` in `order-short-parts` and `move-suppliers`). No other kind. Customers, carriers and locations stay generated.
- Row counts: carriers 3, customers 10, demandPlan 48, inventoryThresholds 16, locations 17, productInventory 87, products 24, purchaseOrderLines 931, purchaseOrders 586, salesOrderLines 2770, salesOrders 1384, salesShipmentLines 2377, salesShipments 1203, suppliers 6, supplyShipmentLines 873, supplyShipments 548, bom 38.
- All five kinds still raise one decision each; `unpriced` is `[]`. DW-602: one price per part; the part short today is now `PART011` (it was `PART002`; the draws moved again). U-209: all 586 orders have both dates, none of the 931 lines is part shipped, the 58 lines on order have no shipment line.
- The 300-seed generator test keeps every seed's basket and supplier id and name equal to the supplied rows. `PartNames` has one test over the whole dump: every key that words a name has a row with that id and the same `Name`, and an id-shaped segment of any other kind fails it.

**U-209 result:**
- (1) Every one of the 586 purchase orders has both requested dates, and the line file has no date column. No line lacks a date.
- (2) None of the 931 purchase order lines is part shipped, and none of the 58 lines on order has a shipment line.
- The dataset never produces either limit. The plan is unchanged, and the tier 1 test pins both.

**For Story 21.3 (no change here):**
- `.dockerignore` holds `data/**/*.csv`, so the Docker image's `COPY data/` leaves out `data/second/*.csv`. 21.3's Docker install needs a narrowing negation, for example `!data/second/*.csv`, or another way to supply the files. `.dockerignore` is not held, and `ci/instance-changed.sh` lists it.
- `OcuDocket.Product.Dataset` fetches by `source`, so a generated dataset's files must be taken from its folder (epic context).

**Governing ADs:**
- AD-12: a dataset is a folder under `data/` with a manifest. The dataset and the as-of date are part of the saved copy.
- AD-17: `module.xml` copies `data/`.
- AD-21 (amended): `second` has no `expected/` folder, and no text calls its figures checked.
- AD-1: the test reads through `ocudocket_io` and the engine; no core file changes.
- AD-22: tier 1 only, with no instance.
- AD-23: the generator keeps `STEP = "second-dataset"`, and `release/steps` is untouched. A data folder is not a plug-in.

**Rule 1/2:**
- Consumers in this story:
  - `ci/static-checks.sh` and `ci/release-check.sh` read `ci/dataset.py generated`.
  - `ci/tests/python-unit.test.sh` and `ci/install-tier/lib.sh` read `fetch`.
  - The rules core reads the folder (the Integration AC).
- Consumed-by:
  - Story 21.3 installs `second`. Its install-tier test compares the in-instance generator's output with `data/second`.
  - Story 30.1's Bonus Table row cites the seed and the setting.
- Consumes:
  - Story 21.1's `generator.main`.
  - `ocudocket_io.csv_files`.
  - `ocudocket.plugins` and `engine.today`/`deliveries` (tests only).
- Siblings:
  - `test_second_dataset.py` extends the pattern of `test_generator.py` (`Built`/`RulesCore`). It is a new file rather than a new class there, because its subject is the committed folder, its `asOf`/`horizon` come from that manifest, and `test_generator.py` stays about the tool.
  - The generated mutant helper in `dataset.test.sh` is a sibling of its `mutant()`, which hard-codes `data/supplied` and `--files`.

**Footprint:**
- In the epic's footprint: `data/second/**` and `python/tests/test_second_dataset.py`.
- Footprint extensions (existing, not held at planning; Epic 33's `ci/**` area):
  - `ci/dataset.py`
  - `ci/static-checks.sh`
  - `ci/release-check.sh`
  - `ci/tests/dataset.test.sh`
  - `ci/tests/static-checks.test.sh`
  - `ci/tests/release-check.test.sh`
- Re-read `held-files.txt` before editing. If any of these is held by then, stop with `intent gap: held file`.

**Ledger inbox:** none owned. DW-602 and U-209 are story-block bullets, addressed above.

## Verification

Each command runs in its own foreground call with `timeout: 600000`. `SCRATCH` is the session scratchpad, and its files are named `e21-2-*`. `PY` is `python3.12`. No stack is needed. `docker compose ls -a | grep ocd-epic-21` stays empty.

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p 'test_second_dataset.py'` -- OK.
- (loop) the same with `-p 'test_generator.py'` and with `-p 'test_lots_source.py'` -- OK.
- (loop) `python3 -I ci/dataset.py check data; echo rc=$?` and `python3 -I ci/dataset.py generated data` -- rc=0 with no FAIL, and 17 `second/` lines.
- (loop) `bash ci/tests/release-check.test.sh` -- no FAIL.
- (loop) `bash ci/tests/static-checks.test.sh > "$SCRATCH/e21-2-static-test.log" 2>&1; echo rc=$?; grep '^FAIL' "$SCRATCH/e21-2-static-test.log"` -- rc=0, no FAIL.
- (once) `bash ci/tests/dataset.test.sh > "$SCRATCH/e21-2-dataset-test.log" 2>&1; echo rc=$?; grep '^FAIL' "$SCRATCH/e21-2-dataset-test.log"` -- rc=0 (it needs github.com).
- (once) `bash ci/tests/python-unit.test.sh > "$SCRATCH/e21-2-python-unit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$SCRATCH/e21-2-python-unit.log"` -- PASS. Name any DW-578 flake, and do not fix it.
- (once) `bash ci/static-checks.sh > "$SCRATCH/e21-2-static.log" 2>&1; echo rc=$?` -- rc=0.
- (once) Run the release check on an assembled tree of the working tree, in ONE call (shell variables do not outlive a call):
  - `export GIT_INDEX_FILE=$SCRATCH/e21-2.index; git read-tree HEAD && git add -A && T=$(git write-tree); unset GIT_INDEX_FILE`
  - then, in the same call: `TMPDIR=$SCRATCH bash ci/release-tree.sh "$SCRATCH/e21-2-tree" --ref "$T" > "$SCRATCH/e21-2-tree.log" 2>&1; echo rc=$?`
  - The temporary index stays in the scratchpad.
  - expected: rc=0 and `release-check: ok` in the log. `$SCRATCH/e21-2-tree/data/second/` holds the 17 CSVs. The log goes to a file because the build may run past 180 s.
- (once) `git grep -n -i -E '(second|generated) dataset.*(checked|reviewed)|(checked|reviewed).*(second|generated) dataset' -- . ':(exclude)_bmad-output' ':(exclude)_bmad' ':(exclude).claude'` -- no line.
- (once) `git status --short expected` and `ls expected` -- only `supplied`.
- (once) `git diff --stat 81c0624059adbb4e2aad3289f5fc7d0a86670f76 -- python/ocudocket_tools python/ocudocket python/ocudocket_io src/OcuDocket .dockerignore module.xml Dockerfile .gitignore` -- empty.

**Shared surfaces:**
- Changed:
  - `ci/dataset.py`'s check and fetch output (read by `dataset.test.sh`, `static-checks.sh`, `python-unit.test.sh` and the held `install-tier/lib.sh`), and its new `generated` subcommand.
  - The CSV guards of `static-checks.sh` and `release-check.sh`, and their tests.
  - The set of `data/*/manifest.json` (read by the held `test_lots_source.py`; no new table).
  - The release tree's and the IPM package's content.
- Unchanged: the `expected/` list, `FigureGateTest`, `ci/readme.py`, `ci/layers.py`, seams, steps, `release/steps`, and the package or release file lists.
- Every test added or changed passes on a fresh environment, in either order. The tier 1 test writes only to its own temporary folder. The ci tests use their own `mktemp` folders.

**Results (2026-12-13, implement):**
- Generated with the Verification command from `python/` (Python 3.12): `data/second/` holds `manifest.json` and 17 CSV files, LF, seed `1`, snapshot date `2026-12-11`. `git ls-files expected` has only `supplied`.
- `test_second_dataset.py`: 12 tests OK. `test_generator.py`: 39 OK. `test_lots_source.py`: 15 OK.
- `ci/dataset.py check data` rc 0 with no FAIL or SKIP; `generated data` prints the 17 `second/` lines; `fetch` prints `PASS second: ...` and rc 0.
- `ci/tests/release-check.test.sh` and `ci/tests/dataset.test.sh` (rc 0, 49 PASS) have no FAIL. `ci/tests/python-unit.test.sh` PASS (1795 tests). `ci/static-checks.sh` rc 0.
- Release tree of the working tree (temporary index, tree `616fe2d7`): `release-check: ok`, and `data/second/` holds 18 files (the manifest and 17 CSVs).
- The `git grep` for "checked/reviewed" finds no line. `git diff --stat 16f2723f...` over the protected paths is empty. `docker compose ls -a | grep ocd-epic-21` is empty.

**Planned mutations (Rule 19).** Back up to `$SCRATCH` first, restore with `cp` or `git checkout --`, and confirm that `git status --short` is unchanged. Never `rm -r`; move a mutant file away with `mv`.
- AC 1: change one cell of `data/second/carriers.csv` → the folder byte test is red. Set the manifest seed to `"2"` → the seed test and the byte test are red.
- AC 2: create the file `expected/second` → the no-`expected/` test is red. Move it to `$SCRATCH` afterward.
- AC 3: keep only the header line of `data/second/salesOrders.csv`, `salesOrderLines.csv`, `salesShipments.csv` and `salesShipmentLines.csv` → the rules-core five-kind assertion is red. Measured at planning on a copy: only move-suppliers, order-short-parts and stop-buying remain. Restore afterward.
- AC 4: raise the `Value` of one `PART015` purchase order line by 1 → the DW-602 test is red.
- AC 5:
  - Blank one open order's `RequestedDeliveryDate` → U-209 (1) is red.
  - Add a supply shipment line that ships half of one line on order → U-209 (2) is red.
- AC 6:
  - In `ci/dataset.py`, make `generated` also list sourced datasets → `release-check.test.sh` and `static-checks.test.sh` "source added" cases are red.
  - Skip the generated rows check → the `dataset.test.sh` rows mutant is red.
  - Make `fetch` treat `second` as sourced → `python-unit.test.sh` and `dataset.test.sh` fetch are red.

**Mutations run (Rule 19):**
- mutation: one cell of `carriers.csv` changed -> `Folder.test_the_folder_is_the_generators_output_byte_for_byte` red (names `carriers.csv`).
- mutation: manifest seed `"2"` -> `Folder.test_the_manifest_records_the_seed_and_the_snapshot_date` and the byte test red.
- mutation: file `expected/second` created -> `NoExpected.test_no_expected_file_exists_for_the_dataset` red (file moved out afterward).
- mutation: only the header line left in `salesOrders.csv`, `salesOrderLines.csv`, `salesShipments.csv`, `salesShipmentLines.csv` -> `RulesCore.test_the_rules_core_decides_all_five_kinds_and_sets_no_part_aside` red (also the byte test and the DW-602 non-vacuous test).
- mutation: `Value` of one `PART015` purchase order line raised by 1 -> `DW602.test_every_part_has_exactly_one_unit_price` red (and `test_no_part_is_short_today_and_has_two_prices` errors with the two-prices ValueError).
- mutation: one open order's `RequestedDeliveryDate` blanked -> `U209.test_every_purchase_order_has_both_requested_dates` and `U209.test_every_line_on_order_has_a_requested_date` red.
- mutation: a supply shipment line shipping half of one line on order added -> `U209.test_no_purchase_order_line_is_part_shipped` and `U209.test_no_line_on_order_has_a_supply_shipment_line` red.
- mutation: `generated_files` lists every manifest with `files` (sourced ones too) -> `release-check.test.sh` "the listed CSV file of a manifest that also has a source" red. Same mutation in a scratchpad copy of the tree with `source` added to `data/second/manifest.json` (the recipe of the `static-checks.test.sh` mutant) -> `static-checks.sh` prints the CSV guard PASS, so the mutant "a generated dataset's manifest with a source added makes its CSV files fail" (expects `CSV file under data/: data/second/`) goes red; the mutant was observed red on that copy by its guard text (the CSV guard prints PASS).
- mutation: the `static-checks.sh` CSV guard allows the whole `data/second` folder by name, with a tracked `data/second/extra.csv` -> the guard prints PASS where `static-checks.test.sh` expects `CSV file under data/: data/second/extra.csv`, so that mutant goes red.
- mutation: the `release-check.sh` allow list is every CSV under `data/second` -> `release-check.test.sh` "unlisted CSV", "listed CSV of a manifest that also has a source" and "CSV in a subfolder" red.
- mutation: a CR added to `carriers.csv` -> `Folder.test_every_file_is_utf_8_with_no_bom_and_lf_endings` red. A stray `data/second/stray.txt` -> `Folder.test_the_folder_holds_the_manifest_and_the_17_listed_files_only` red. `expected/` moved away -> `NoExpected.test_no_expected_file_exists_for_the_dataset` red.
- mutation: `PLAIN_CSV` accepts any name without `/` or backslash -> `dataset.test.sh` "line break in a file name" red.
- mutation: the generated rows check skipped (`wrong = []`) -> `dataset.test.sh` "row count off by one" and "YES in IsAlternate" generated mutants red.
- mutation: `fetch` treats every folder as sourced -> `dataset.test.sh` ("the dataset fetch: FAIL second: 'source'") and `python-unit.test.sh` ("the dataset fetch failed") red.
- Every file restored from a copy in the scratchpad; `git status --short` showed only this story's files afterward.

**QA additions (Rule 19, 2026-12-13):**
- (QA) `python/tests/test_second_dataset.py` (extended): `NoClaim.test_no_text_calls_the_second_or_generated_dataset_checked_or_reviewed` pins AC 2's text search over tracked and unignored files (skips outside a git work tree); the manifest test also pins `horizon` (`2027-01-31`) and the manifest key order.
- (QA) `ci/tests/release-check.test.sh` (extended): the committed `data/second` copied whole passes; a `release-check.sh` with no `ci/dataset.py` beside it prints its own FAIL line and does not pass a CSV file.
- (QA) `ci/tests/static-checks.test.sh` (extended): mutant "a ci/dataset.py that cannot answer generated" expects `ci/dataset.py generated failed on data`.
- mutation: manifest `horizon` set to `2027-02-01` -> `Folder.test_the_manifest_records_the_seed_and_the_snapshot_date` and the byte test red.
- mutation: an untracked text file holding "The second dataset is reviewed." -> `NoClaim.test_no_text_calls_the_second_or_generated_dataset_checked_or_reviewed` red, naming the file and line (file moved out afterward).
- mutation: `PLAIN_CSV` accepts lowercase names only -> `release-check.test.sh` "the committed data/second folder" red (16 files named in FAIL lines).
- mutation: `|| fail "ci/dataset.py generated failed on ..."` removed from `release-check.sh` -> "a ci/dataset.py that cannot answer" case red.
- mutation: the same removal in `static-checks.sh`, with a `ci/dataset.py` that exits 3, on a scratchpad copy -> no `generated failed` FAIL line, so the new `static-checks.test.sh` mutant goes red.
- mutation (closes the earlier AC 6 note): `generated_files` lists any manifest that has `files`, with `source` added to `data/second/manifest.json`, on a scratchpad copy -> the `static-checks.sh` CSV guard prints PASS where the unmutated predicate prints `FAIL CSV file under data/: data/second/...`, so the `static-checks.test.sh` "source added" mutant goes red.
- Results: `release-check.test.sh` no FAIL; `static-checks.test.sh` rc 0, 101 PASS, no FAIL; `test_second_dataset.py` 13 tests OK. Every mutated file was restored with `git checkout --` or moved out; the tree holds only the three QA edits.

**Mutations run for U-240 A-4 (2026-12-13):**
- mutation: the generator's first part name changed to `Candy Canes (13 ct)` -> `test_generator.Manifest.test_every_seed_names_the_16_parts_as_the_supplied_dataset_does` red (the narrowed name-columns test stays green, as intended). Restored from a scratchpad copy.
- mutation: the generator's first basket named `Peppermint Lovers Basket` (a supplied product name) -> `Manifest.test_no_seed_gives_a_basket_the_name_of_a_supplied_product` and `Manifest.test_the_name_columns_copy_no_supplied_name` red. Restored from a scratchpad copy.
- mutation: `PART015`'s name in `data/second/products.csv` changed to `(9 oz)` -> `PartNames.test_each_part_is_named_as_the_order_short_parts_catalog_names_it` and the byte test red.
- mutation: the `PART016` row removed from `data/second/products.csv` -> `PartNames.test_the_parts_are_the_parts_the_catalogs_word` and the byte test red.
- mutation: a `PART017` row added to `data/second/products.csv` -> `PartNames.test_the_parts_are_the_parts_the_catalogs_word`, `PartNames.test_every_part_has_its_short_today_words` and `PartNames.test_each_part_is_named_as_the_order_short_parts_catalog_names_it` (error on the missing key) and the byte test red.
- Every mutated file was restored with `cp` from the scratchpad, `data/second` compared identical, and `git status --short` was unchanged.
- Results: `test_generator.py` 40 OK, `test_second_dataset.py` 16 OK, `test_lots_source.py` 15 OK, `ci/dataset.py check data` rc 0 with no FAIL or SKIP and 17 `generated` lines, `release-check.test.sh` no FAIL, `python-unit.test.sh` PASS (1800 tests).
- mutation (review pass): the packaging part's category in `PART_ROWS` changed to `Snacks` -> `Manifest.test_every_seed_names_the_16_parts_as_the_supplied_dataset_does` red (seed 1). Restored from a scratchpad copy.
- mutation (review pass): `Part` replaced by `Piece` in `data/second/products.csv` -> `PartNames` fails in `setUpClass` ("products.csv holds 0 parts, not 16"), so no `PartNames` test passes on an empty part set. Restored from a scratchpad copy; `git status --short` unchanged.

**Mutations run for DW-704 (2026-12-13):**
- mutation: the generator's second basket named `Peppermint Lovers Hamper` -> `Manifest.test_every_seed_names_the_8_baskets_and_6_suppliers_as_the_supplied_dataset_does` and `Folder.test_the_folder_is_the_generators_output_byte_for_byte` red.
- mutation: the generator's last supplier named `Ribbon and Box Packaging` -> the same two tests red.
- mutation: the generator's `CARRIERS` all `UPS` (a supplied carrier name) -> `Manifest.test_the_name_columns_copy_no_supplied_name` red.
- mutation: `PROD003`'s name in `data/second/products.csv` changed to `Chocolate Deluxe Hamper` -> `PartNames.test_every_id_a_catalog_words_is_a_row_of_the_dataset_with_the_catalogs_name` and the byte test red.
- mutation: `SUP-0004`'s name changed to `Harvest Hollow Nut Company` -> the same two tests red.
- mutation: the `SUP-0006` row removed from `suppliers.csv` -> that test, `PartNames.test_the_baskets_and_suppliers_are_those_the_catalogs_word` and the byte test red.
- mutation: the `PROD008` row removed from `products.csv` -> the same three tests red.
- mutation: a key `order-short-parts.cust001.one` added to the dump in `PartNames.setUpClass` (an id kind the test does not know) -> the whole-dump test red.
- Every mutated file was restored with `cp` from the scratchpad, compared identical, and `git status --short` was unchanged.

**Code review 1 (2026-12-13):**
- Shared surface added by review: `ci/tests/release-tree.test.sh`. It copies `release-check.sh` into a test repository, so it also copies the `ci/dataset.py` that `release-check.sh` asks. Command (loop): `bash ci/tests/release-tree.test.sh` -- no FAIL.
- mutation: `ci/dataset.py` left out of `release-tree.test.sh`'s `build()` (the state before the patch) -> "a tree with web/package.json is built" red.
- mutation: `release-check.sh`'s missing-licenses FAIL text changed -> `release-tree.test.sh` "a tree that fails ci/release-check.sh fails the release tree" red ("failed for another reason").
- mutation: `fetch` splits the folders with `generated()` again, and `--to` takes `> 1` again -> two `dataset.test.sh` cases red: "fetch of a refused generator block is one FAIL line" (`FAIL second: 'commit'`) and "fetch --to on gonly".
- mutation: `generated` prints bare file names, with no `<id>/` -> `release-check.test.sh` "a CSV file directly under data/ with the name a generated dataset lists" red (and the generated-folder cases).
- mutation: the `static-checks.sh` CSV guard without `-z`, on a scratchpad copy holding a CSV whose name ends in a non-ASCII byte -> the guard prints PASS, where the new `static-checks.test.sh` mutant "an untracked CSV file whose name holds a non-ASCII byte" expects `CSV file under data/: data/supplied/caf...`. With `-z` the same copy prints that FAIL line.
- mutation (AC 3, no part set aside): the `Value` of purchase order line `aa2360ef-...-10` (`PART012`) changed from 779.0 to 780.0 -> `RulesCore.test_the_rules_core_decides_all_five_kinds_and_sets_no_part_aside` red on `unpriced` (`[{'part': 'PART012', 'reason': 'two-prices'}] != []`).
- Every mutated file was restored with `cp` from the scratchpad and compared identical. `git status --short` then showed only the review's edits.
- Results after the patches:
  - `release-tree.test.sh`: rc 0, 24 PASS. Before the patch it was rc 1, with "a tree with web/package.json is not built".
  - `release-check.test.sh`: rc 0, 29 PASS.
  - `dataset.test.sh`: rc 0, 57 PASS.
  - `static-checks.test.sh`: rc 0, 102 PASS, no FAIL.
  - `test_second_dataset.py`: 18 OK. `test_generator.py`: 40 OK. `test_lots_source.py`: 15 OK.
  - `python-unit.test.sh`: PASS (1802 tests).
  - `static-checks.sh`: rc 0.
  - `ci/dataset.py check data`: no FAIL or SKIP line, and `generated` prints 17 lines.
  - `expected/` holds only `supplied`. No `ocd-epic-21` stack is up.

## Auto Run Result

Status: done
Blocking condition: none

Pass: rework 2, DW-704 (the item is ticked). `python/ocudocket_tools/generator.py` holds fixed `SUPPLIER_NAMES` and `BASKET_NAMES`: the 6 suppliers and 8 baskets keep the supplied dataset's ids and names as the catalogs spell them; every other name and figure still comes from the seed. `data/second/` was regenerated with seed 1 at 2026-12-11 through `generator.main` (16 paths changed, none by hand). Re-measured (Design Notes): five kinds raised, `unpriced` empty, `PART011` short today with one price per part, 586 orders and 931 lines (none part shipped), 58 lines on order.

Files changed: `python/ocudocket_tools/generator.py`, `data/second/**` (regenerated), `python/tests/test_generator.py` (basket and supplier names over 300 seeds), `python/tests/test_second_dataset.py` (`PartNames`: one test over the catalog dump, one set test), this spec.

Review: 4 layers, 15 findings (high 0, medium 1, low 14, false 0). Patches: 2 (stale DW-602 and U-209 figures in this spec; the id-shape wording in the test). Rejected 13 rows, reasons in the triage log. Follow-up review recommended: false (no high patched).

Verification: `test_second_dataset.py` 18 OK, `test_generator.py` 40 OK, `test_lots_source.py` 15 OK; `ci/dataset.py check data` rc 0 with no FAIL or SKIP, `generated` prints 17 lines; `release-check.test.sh`, `static-checks.test.sh` and `dataset.test.sh` rc 0 with no FAIL; `python-unit.test.sh` PASS (1802 tests); `static-checks.sh` rc 0; release tree of the working tree `release-check: ok` with 18 files in `data/second/`; the checked/reviewed `git grep` finds nothing; `expected/` holds only `supplied`; no `ocd-epic-21` stack. Footprint extension: none.

Residual risks: the id-shape guard in `PartNames` flags only segments of letters and 3 or more digits.
