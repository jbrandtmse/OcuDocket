---
title: "Story 1.16: The install fetches the supplied dataset from its pinned upstream commit and checks every file's hash"
type: 'feature'
created: '2026-12-02'
status: 'done'
baseline_revision: '72ad11d8e7511c745eea56de3dac3fa30e647f1b'
baseline_commit: '72ad11d8e7511c745eea56de3dac3fa30e647f1b'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The repository and the IPM package carry a byte-for-byte copy of the contest's 17 CSV files (Story 1.9). The owner reversed that (U-7): the staff asked entrants to keep the data out of the repository, and fetching from a pinned commit protects OcuDocket if the upstream dataset changes.

**Approach:** At the dataset step the installer fetches each file from `https://github.com/isc-chlangle/sc-developer-contest-setup` at commit `90f15b90705043aab2cd79092db925acc3604a62`, checks its SHA-256 against `data/supplied/manifest.json`, writes the bill of materials fix itself, and loads only after all 17 match. Otherwise it stops with a plain message naming the file. The 17 CSV files leave git. The manifest and the upstream `LICENSE` stay.

## Boundaries & Constraints

**Always:**
- One fetch for both install paths: `ocudocket_io.dataset_fetch` (Python standard library only: `urllib.request`, `hashlib`, `os`), called by `OcuDocket.Product.Dataset` through `OcuDocket.Rules.Bridge.Call` (AD-1). It runs in the installer's read-only gate (`Dataset.Check`, through `Decide`) before any declaration. It runs only when the plan loads something, so a plan of `none` (a reload, a repeated run) fetches nothing.
- Each manifest entry gains `path` (the upstream path, e.g. `dataset/BOM.csv`) and `sha256` (64 lowercase hex characters, the hash of the upstream bytes). The URL is `<source.repository>/raw/<source.commit>/<path>`. The fetch refuses, before any request, a repository that is not `https://github.com/<owner>/<repo>`, a commit that is not 40 lowercase hex characters, a `path` with an empty or `..` segment, and a `file` holding a slash.
- TLS verification is never turned off. Integrity rests on the SHA-256: a file is used only when its bytes match.
- Files land in `<manager dir>ocudocket/fetched/<id>/`:
  - `upstream/<path>` holds the verified upstream bytes. A file already there whose hash matches is reused without a request.
  - `load/<file>` holds what the product's loader reads: the 16 main files byte for byte, and `bom.csv` written from `dataset/BOM.csv` by `fix_bom`.
- A file is written under a temporary name and renamed only after its hash matches.
- `RemoveStale` never prunes `fetched/`: it is not a `Copies` target. `RemoveCopies` and `RemoveRoot` remove it, because they remove the whole `ocudocket/` folder.
- `fix_bom` applies exactly Story 1.9's three fixes:
  - the lowercase file name `bom.csv`;
  - header names without spaces, each word after the first capitalized (`Parent Item Id` becomes `ParentItemId`, `Unit of Measure` becomes `UnitOfMeasure`, `Is Alternate` becomes `IsAlternate`);
  - `YES` and `NO` in `IsAlternate` written as `1` and `0`.

  Every other byte stays as it was, CR LF included. On the pinned `BOM.csv` its output has the SHA-256 of Story 1.9's committed file, `e24ed488adc54e3230d7025a3615bc1d87504df2c9c6f3930eaf9d0cdf4b61ed` (measured).
- The U-7 public text stays as it is: every existing message, the `CHECK` line protocol and the existing sentences of `docs/readme/40-ipm.md`. `Plan`, `FirstDifference`, `FirstFileMismatch` (now run on `load/`) and the three IPM cases keep their behavior.

**Never:**
- No fallback to any other copy. No file in the repository, the release tree, the image or the package, and no other commit or URL.
- No new third-party dependency (`requests` is not used), no IRIS SSL configuration, and no change in `%SYS`.
- No environment value that names a cache. Installs on test stacks fetch for real. The out-of-git cache is host-side only, for tier 1 and for install-tier fixtures (U-7: "may").
- No edit to `release/steps`, to the root `README.md` or to `.github/`.
- No retry of a hash mismatch. A mismatch is final.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Clean install, network up | empty tables, no `fetched/` | 17 requests; `load/` holds 17 files; the gate passes; the 17 `CHECK` lines appear as before | none |
| Repeat in the same install | `Check` fetched, then `Load` calls `Decide` again | `upstream/` is reused: no second request | none |
| Reload or repeated run | every table at its count (plan `none`) | no fetch, no file read | none |
| `bom` plan | main tables full, bill of materials empty | the fetch and checks run as for `all`; only `LoadBOM` loads | none |
| Hash mismatch | the manifest's `sha256` for `salesOrders.csv` changed | the dataset step stops naming `dataset/salesOrders.csv` and its URL; no `CHECK` line; no loader call; that file is not in `load/` | `HashMessage`; the gate fails, so nothing of OcuDocket remains |
| Fetch fails | `source.commit` set to 40 zeros (404), no `fetched/` | the dataset step stops naming the first file in manifest order, `dataset/carriers.csv`, and its URL | `FetchFailedMessage` after 3 tries (30 s timeout each, 2 s apart) |
| Response too large | a body over 16 MiB | the fetch fails | `FetchFailedMessage` |
| Unsafe manifest | bad repository, commit, `path` or `file` | refused before any request | `ManifestError` text through the bridge; the install stops |
| Host cache | `ci/dataset.py fetch` with a cached file whose bytes differ | that file is fetched again and replaced; the others are reused | its FAIL line names the file |

</intent-contract>

## Code Map

- `data/supplied/manifest.json` -- add `path` and `sha256` to every entry, keeping the order (BOM last). Rewrite `source.changes` to say that the install fetches the 17 files at the commit and writes `bom.csv` from `dataset/BOM.csv` with the three fixes. Measured hashes (16 are identical to the committed copies):
  - `BOM.csv` (`dataset/BOM.csv`) `840d398e22e3787031881cc6ba788cf7108c64499f54f41ca6bff1e911a77c16`
  - `carriers` `d695064972435872dfd46cdd3e29888eba22b99d1dc3c247952b970f65859d34`
  - `customers` `b81852662e326fd924b3231fe566041f185a6e4264d051e755691530128526f3`
  - `demandPlan` `a2dba63922291d3984ebfdd737bc74f3830248ce4d3fb9bd367d3c8c4fcd95d3`
  - `inventoryThresholds` `43ce0abefbb8a17e045eb98ae79722fa1f2767dc8fde9300d0399d1c90497047`
  - `locations` `d11d1ab784af399a3680ebda2fd6a6583256a9888f6579a7f300c7bbad6e6b45`
  - `productInventory` `18791bc28acfb60d9817953a66834a31b1417be0d794702c0a09ca5274315104`
  - `products` `f94d761d56e7a3d0efee4edc5bdb36565413592c5e1f941d370077978b98de52`
  - `purchaseOrderLines` `7a3a2ff748127ff2f2e4744740a2c31e927806a5fd913aa55aa6a8753246de08`
  - `purchaseOrders` `86835e24850b17af4c3d89dbeb044234d479276cff82198ef716b465b89788a3`
  - `salesOrderLines` `3f3366b587f2eb19a53517fe208662f3e0b62023d812f618ec6ce438ece23496`
  - `salesOrders` `c69f348703a51cf5eddb7a8397734d513f77bf786a12e9806473c65badaad0f1`
  - `salesShipmentLines` `77244e2237fb9b971f25c6221fa4e8ae69796a2efd84e772ec76907fd8731c53`
  - `salesShipments` `36029ccddf1173d4a2b91f51c79fbbd0cdad23180e7912ed8c4f27e4f24dc705`
  - `suppliers` `dcda6dc4e0ec31760853ec4651e1a1b28d5cb7ed8fd6bd1bbfe87755a12d7db9`
  - `supplyShipmentLines` `74df38c647adc75e397775025e56079981e613de021ce441bb2d8fe25ae28967`
  - `supplyShipments` `e36b47be75ba9384c4f289753d9b31daa949ffcf823e5a4809be90283b7cdf88`

  Re-verify with `ci/dataset.py fetch`.
- `data/supplied/*.csv` (17 files) -- removed with `git rm`, each path written out in full. `LICENSE` stays.
- `src/OcuDocket/Product/Dataset.cls` -- `Folder(id)` (manifest, LICENSE) is unchanged.
  - `Decide` (~l.245): add `Fetch` before `FirstFileMismatch` on the branch where the plan is not `none`, and point `FirstFileMismatch` at `FilesFolder(id)`.
  - `Load` (~l.277): `LoadData` and `LoadBOM` take `FilesFolder(id)`.
  - `Fill` (~l.180): also fills `{path}` and `{url}` from the object it is given.
  - `RemoveRoot` already covers `fetched/`.
- `src/OcuDocket/Rules/Bridge.cls` -- read-only. Its `TargetPattern` already admits `ocudocket_io.dataset_fetch:fetch`. An error raised in `ocudocket_io.manifest` passes through as plain text.
- `src/OcuDocket/Ops/Installer.cls:80-104` -- read-only. `Install` calls `Dataset.Check` first, then `RemoveStale`, then `Load`, so the files are fetched once and survive `RemoveStale`.
- `python/ocudocket_io/` -- the home of I/O (`manifest.py`, `csv_files.py`, `tables.py`). Add `dataset_fetch.py`. `csv_files.read` gains `files=None`, meaning the folder the CSV files are read from (default: `folder`).
- `python/tests/test_readers.py`, `test_tree.py` -- read the CSV files from the host cache's `load/` (filled through `dataset_fetch.fetch`) instead of `data/supplied/`. Add `dataset_fetch.py` to the expected `ocudocket_io` files.
- `ci/dataset.py` -- `KEYS` and `SOURCE_KEYS` stay. Each file entry gains `path` and `sha256`.
  - Add `fetch [data-dir] [--to DIR]`. It imports `ocudocket_io` after putting `<root>/python` on `sys.path`, because `-I` drops the script's folder. The default `DIR` is `${OCD_DATASET_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/ocudocket/dataset}/<commit>`.
  - `check` keeps the manifest checks and adds: no CSV file in a dataset folder; the hash and path formats; and the file checks (rows, lowercase BOM name, header without spaces, `IsAlternate` 0/1) on `DIR/load/` after a `fetch`. `--files DIR` names that folder, for offline mutants.
- `ci/tests/dataset.test.sh`, `ci/static-checks.sh` (l.22, 56-57, 172), `ci/tests/static-checks.test.sh` (l.89-94) -- rework for the new layout. The `.gitattributes` CSV line and its CRLF exemption go. Static-checks instead fails, naming the file, when git tracks a CSV under `data/`.
- `ci/release-check.sh` -- add: FAIL on any `*.csv` under the tree's `data/`. Add a mutant in `ci/tests/release-check.test.sh`.
- `ci/install-tier.sh` -- it builds trees with `/tmp/ocudocket/data/supplied/*.csv` (l.2397, 2423), and its `--rules` probe uses `csv_files.read(PackageFolder()_"data/supplied")` with path checks (l.911-956, 1078). Point both at the new folders: the fixtures come from the host cache's `load/`, copied into the bare container. Add `--ipm` cases `hash` and `unreachable` to the usage line, the case list and the default `ipm_cases`.
- `ci/tests/addendum.test.sh:80` -- the range moves to `range(89, 119)` for the new row E-118.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- add row E-118 after E-117.
- `docs/readme/10-install.md`, `docs/readme/40-ipm.md`, `THIRD-PARTY-NOTICES.md` (dataset section), `.gitattributes`, `.dockerignore` -- see the tasks.
- `src/OcuDocket/Test/Product/DatasetTest.cls` -- its pure tests and `Write` helper pattern are what the new methods extend.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket_io/dataset_fetch.py` -- NEW.
  - `fetch(manifest_folder, target_folder, opener=None, pause=2)`:
    - It validates first (as above), then works in manifest order. For each entry it uses verified bytes from `upstream/`, else fetches them: up to 3 tries, 30 s timeout, at most 16 MiB.
    - It stops at the first entry whose bytes cannot be fetched or do not match, and returns `{"file","path","url","problem":"fetch"|"hash"}`. When every file matches it writes `load/` and returns `None`.
    - It never raises for network or file errors. An unsafe manifest raises `manifest.ManifestError`.
  - `fix_bom(data: bytes) -> bytes`.
  - The `opener` (`url -> bytes`, raising on failure) and `pause` exist for tests.
- `python/ocudocket_io/csv_files.py` -- add the `files=None` argument.
- `python/tests/test_dataset_fetch.py` -- NEW, offline, with a fake opener and small manifests in a temporary folder, for every matrix row:
  - success writes `upstream/` and `load/`;
  - a reused file makes no request;
  - a mismatch returns `hash`, and the file is in neither folder;
  - three failed tries return `fetch`;
  - the first bad file in manifest order is the one named;
  - each unsafe manifest is refused with no request;
  - `fix_bom` on a sample with spaced headers, `YES` and `NO`, and CR LF;
  - the golden hash `e24ed488...` of `fix_bom` over the pinned `BOM.csv`, from the host cache. A missing cache fails and says to run `python3 -I ci/dataset.py fetch`.
- `python/tests/test_readers.py`, `test_tree.py` -- read through the cache helper. Expect `dataset_fetch.py`.
- `ci/tests/python-unit.test.sh` -- run `python3 -I ci/dataset.py fetch` first. It reuses the cache, and a FAIL names the file.
- `src/OcuDocket/Product/Dataset.cls`:
  - add `FetchFolder(id)` (`Root()_"fetched/"_id_"/"`) and `FilesFolder(id)` (its `load/`);
  - add `Fetch(id) As %Status` (one `Bridge.Call`). A bridge error is returned as is. A problem becomes `HashMessage` or `FetchFailedMessage`, through `Fill`;
  - add the parameters `FetchFailedMessage` = "OcuDocket was not installed: the dataset file {path} could not be fetched from {url}. The install needs internet access to github.com." and `HashMessage` = "OcuDocket was not installed: the dataset file {path} fetched from {url} is not the file the dataset's manifest names (its SHA-256 differs), so nothing was loaded.";
  - make the `Decide`, `Load` and `Fill` edits named in the Code Map. Update the doc comments.
- `src/OcuDocket/Test/Product/DatasetTest.cls` -- add pure tests: `FilesFolder` and `FetchFolder` sit under the manager directory's `ocudocket/fetched/<id>/`, and `Fill` puts `path` and `url` into both new messages.
- `data/supplied/manifest.json`, then `git rm` of the 17 CSV files -- as in the Code Map.
- `ci/dataset.py`, `ci/tests/dataset.test.sh` -- as in the Code Map. Keep a mutant for every check. Add mutants for a CSV file in the folder, a `sha256` one character off (FAIL names the file), a bad `path`, and a missing `sha256`. The file mutants work on a copy of the cache, passed with `--files`.
- `ci/static-checks.sh`, `ci/tests/static-checks.test.sh`, `.gitattributes` -- drop the `data/**/*.csv -text` line, its check and its CRLF exemption. Add the tracked-CSV check and its mutant. Add a check, with its mutant, that `docs/readme/10-install.md` and `40-ipm.md` each say "internet access to github.com".
- `.dockerignore` -- add `data/**/*.csv`.
- `ci/release-check.sh`, `ci/tests/release-check.test.sh` -- the CSV refusal and its mutant.
- `ci/install-tier.sh`:
  - the default run (the README install, a real fetch) keeps its 17-`CHECK` assertions, and checks that `/durable/iris/mgr/ocudocket/fetched/supplied/load/` holds 17 CSV files and that `data/supplied/` holds none;
  - `--ipm clean` fetches for real on the IPM path;
  - new `--ipm hash`: the tree copy's `salesOrders.csv` hash changed. Expect `Activate FAILURE`, the `HashMessage` start and `dataset/salesOrders.csv`, no `CHECK` line and no loader line, every product table empty, and `nothing_remains`;
  - new `--ipm unreachable`: `source.commit` set to 40 zeros. Expect the same assertions with the `FetchFailedMessage` start and `dataset/carriers.csv`;
  - `--ipm loaded` and `--ipm other` build their fixture from the host cache;
  - the `--rules` probe passes `FilesFolder` to `csv_files.read`;
  - update the header comment.
- `ci/tests/addendum.test.sh`, `addendum.md` -- add row E-118, with a `has(118, ...)` pin. It records:
  - the fetch from the instance's own process: Embedded Python 3.12.3, `urllib`, the system CA store `/usr/lib/ssl/cert.pem`, OpenSSL 3.0.13;
  - that `github.com/.../raw/<commit>/...` answers 302 to `raw.githubusercontent.com`;
  - the measured hashes against the manifest;
  - the measurement in a terminal session (Docker) and inside the package manager's transaction (`--ipm clean`).
- `docs/readme/10-install.md` -- add after the image sentence: "The install needs internet access to github.com: it fetches the supplied dataset's 17 files from the contest's GitHub repository at a pinned commit (from github.com and raw.githubusercontent.com), and checks each file's SHA-256 against the dataset's manifest before it loads anything."
- `docs/readme/40-ipm.md` -- keep every sentence. Add "The install needs internet access to github.com: it fetches the dataset's files at a pinned commit and checks each file's SHA-256 before it loads anything." before the CHECK paragraph. After the stop-message paragraph, add: "If a file cannot be fetched, or differs from the manifest, the install stops with a message that names the file, and nothing is installed."
- `THIRD-PARTY-NOTICES.md` -- the dataset's "Use:" says that OcuDocket fetches it at install from `https://github.com/isc-chlangle/sc-developer-contest-setup` at commit `90f15b90705043aab2cd79092db925acc3604a62`, that `data/supplied/manifest.json` describes it, and that its files are not part of the repository, the release tree, the image or the package.

**Acceptance Criteria:**
- Given the release tree on a clean Docker host with internet access, when the README's `install` block runs, then the install fetches and checks the 17 files, shows the 17 `CHECK` lines in manifest order, and becomes ready within 300 s. The instance's `fetched/supplied/load/` holds 17 CSV files, and its `data/supplied/` holds none. This is the consumer AC: `Installer.Install` consumes `Dataset.Fetch` and `ocudocket_io.dataset_fetch` through the bridge.
- Given `--ipm clean`, `hash` and `unreachable`, when each runs the README's IPM blocks, then `clean` succeeds with 17 `CHECK` lines. `hash` and `unreachable` each fail with their message naming the file, load nothing and leave nothing of OcuDocket.
- Given the pinned upstream `BOM.csv`, when `fix_bom` writes `bom.csv`, then its SHA-256 equals `e24ed488adc54e3230d7025a3615bc1d87504df2c9c6f3930eaf9d0cdf4b61ed`, and `SC_Data.BOM` holds 39 rows after the install.
- Given the repository and a release tree, when they are checked, then `ci/static-checks.sh` passes, `ci/dataset.py check` passes, and `ci/release-check.sh` passes. A CSV file in `data/` makes each of them FAIL. The manifest records `path` and `sha256` for all 17 entries, and `LICENSE` is present.
- Given a host cache with one tampered file, when `ci/dataset.py fetch` runs, then only that file is fetched again, and every file then matches its hash.
- Given the release README, when it is read, then both its install part and its IPM part say that the install needs internet access to github.com, and every earlier sentence of `40-ipm.md` is unchanged.

### Review Findings

Code review, 2026-12-02. Full tier (opus). Layers: blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, plus the reviewer's Rule 2 check. There were 41 raw rows. After grouping, 12 are patch, 5 are defer and 17 are rejected.

The review applied all 12 patches. After them, these passed:
- tier 1: `python-unit` (69 tests), `dataset.test.sh` (38 PASS), `static-checks.sh`, `static-checks.test.sh` (55 PASS), `addendum.test.sh` (66 PASS), and the `release-check`, `release-tree`, `layers`, `clock`, `package-files`, `steps`, `contract`, `contract-content` and `catalogs` tests;
- slot A: `DatasetTest`, 20 of 20;
- install tier, each on a fresh tree: `--ipm hash` (before the patches) and `--ipm clean` (after them, 26 PASS).

- [x] [Review][Patch] (medium) A body that ends early comes back short without an error, so a dropped connection becomes a final hash mismatch. `HashMessage` is shown and the file is never tried again. Measured: `Content-Length: 100` with 50 bytes sent returns 50 bytes. [python/ocudocket_io/dataset_fetch.py:80]
- [x] [Review][Patch] (medium) `static-checks.test.sh` runs `static-checks.sh`, which runs `ci/dataset.py check data` against the real host cache. The test's result therefore depends on state it neither creates nor names (Rule 19). [ci/tests/static-checks.test.sh:34]
- [x] [Review][Patch] (low) The `Installer.Install` doc comment still calls the gates read-only, writing "nothing that survives". The dataset gate now fetches into `ocudocket/fetched/`, and a refused run after an ended install keeps those files. [src/OcuDocket/Ops/Installer.cls:72]
- [x] [Review][Patch] (low) `LiveRedirectTest.test_a_real_302_to_https_is_followed` stays green when the redirect is not followed (urllib raises `HTTPError 302`, an `OSError`). [python/tests/test_dataset_fetch.py:309]
- [x] [Review][Patch] (low) In `DatasetTest.TestFetchMessagesNameTheFileAndItsAddress` the problem's URL contains its path, so the "names the path" check passes even when `{path}` is filled wrongly. [src/OcuDocket/Test/Product/DatasetTest.cls:157]
- [x] [Review][Patch] (low) `fetch`'s never-raises contract is untested for the `load/` write. [python/tests/test_dataset_fetch.py]
- [x] [Review][Patch] (low) The spec's "Always" rule, "TLS verification is never turned off", has no test. [python/tests/test_dataset_fetch.py]
- [x] [Review][Patch] (low) The `dataset.test.sh` header says only the first run needs github.com, but the tampered-cache check and the wrong-sha256 check each fetch one file on every run. [ci/tests/dataset.test.sh:3]
- [x] [Review][Patch] (low) The plan-of-none check in `--ipm clean` never asserts that `upstream/` was removed. If the removal failed, the check would pass without testing anything. [ci/install-tier.sh:2366]
- [x] [Review][Patch] (low) `ci/dataset.py check` with no `--files` raises a traceback, with no FAIL line, when `source` is not a full object (`manifest["source"]["commit"]`). [ci/dataset.py:124]
- [x] [Review][Patch] (low) The `ci/dataset.py` docstring says `check` checks "each file's hash". The manifest's `sha256` of the upstream `BOM.csv` is checked only by `fetch`. [ci/dataset.py:16]
- [x] [Review][Patch] (low) E-118 does not say that it replaces E-95's committed copy, so the addendum states both. [_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md:229]
- [x] [Review][Defer] (medium) The spine still describes the committed copy and a read-only gate. The affected text is the Conventions rows "Datasets" (l.550), "Bare stacks" (l.551, four `--ipm` cases) and "Declarations" (l.555), and the `ocudocket_io` lines (l.42, l.675). [ARCHITECTURE-SPINE.md:550] — deferred: Rule 20, the lead amends them together with the spec's "Dataset files" row (ledger).
- [x] [Review][Defer] (low) The CI step is named "The IPM install, its four cases", but `--ipm` now runs six. [.github/workflows/ci.yml:136] — deferred: the spec forbids `.github/` edits in this story (ledger, wontfix-accepted).
- [x] [Review][Defer] (low) An unsafe manifest's refusal text, "The dataset manifest cannot be fetched from: …", reads awkwardly and lacks the "OcuDocket was not installed:" start. [python/ocudocket_io/dataset_fetch.py:38] — deferred: rewording it is a public-text veto item, and only a manifest that fails `ci/dataset.py check` reaches it (ledger, wontfix-accepted).
- [x] [Review][Defer] (low) Rule 2: the host-cache path rule is copied in `ci/dataset.py:cache_folder` and `python/tests/dataset_cache.py:cache_folder`. The stated reason is weak (a drift fails loudly). [python/tests/dataset_cache.py:11] — deferred: ledger, wontfix-accepted.
- [x] [Review][Defer] (low) Rule 2: `bare_cp` repeats `in_bare`'s bare-stack compose addressing. [ci/install-tier.sh:2190] — deferred: an occurrence of DW-21.

Rejected:
- (low) `ci/dataset.py check` misses a CSV deeper than a dataset folder: the realistic regression, a file restored into `data/<id>/`, fails all three checks, and `static-checks` and `release-check` catch any depth; the fix adds a tree walk.
- (false) The notice's "Use:" text goes beyond the ruling: U-26 ruled on the changed notice section, and every clause is accurate.
- (low) The unsafe-manifest stop is not pinned at the install boundary: it is reached only with a manifest that fails `ci/dataset.py check`, and the fix adds an install-tier case.
- (false) AC 1 and AC 4 lack `mutation:` lines: each AC has at least one recorded mutation, and Rule 19 asks for one per AC.
- (low) A trickling body can outlast the 30 s timeout: the limits are the spec's, github.com does not trickle, and the fix adds a deadline loop (the same as the implement-stage triage).
- (low) A local disk error is reported as a fetch failure: the spec defines the two problems and their texts.
- (low) The cause of a failed try is discarded: adding it changes the spec's fixed message.
- (low) `.part` files stay after a failed write: that needs a local write failure, the files are never read, and a refused first install removes the folder.
- (low) Stale files in `load/`: that needs a changed manifest on one instance (the same as the implement-stage triage).
- (low) An unreadable cached file makes `check` raise: unlikely in CI, and the fix adds guards.
- (low) `check --files ""` falls back to the cache: nobody passes an empty value.
- (low) Two datasets pinned to the same commit share one cache: one dataset exists, and Epic 21 owns the second.
- (low) `check --files` with two dataset folders checks both against one folder: that needs a second dataset and an explicit `--files`, and the fix adds a guard.
- (false) A failed `bare_cp` passes silently: the loader and table assertions that follow fail.
- (low) `static-checks` prints PASS while the file checks print SKIP: the file checks run in the CI tier-1 loop through `dataset.test.sh` after a fetch.
- (low) The IPM part and `FetchFailedMessage` name only github.com: the spec fixes these texts word for word, so the fix would edit the spec.
- (false) E-118's CA store is misread: measured in a throwaway container of the image, `/usr/lib/ssl/cert.pem` links to `/etc/ssl/certs/ca-certificates.crt`, and `ssl.get_default_verify_paths()` reports it as `cafile`.

## Spec Change Log

## Review Triage Log

### 2026-12-02 - Review pass
- verdicts: 29 findings - high 0, medium 2, low 25, false 2, maybe-false 0 (the intent-alignment layer reported readings, no findings)
- findings:
  - `[low]` `[patch]` Blind: the `--ipm hash` comments say 17 files are fetched and 16 precede `salesOrders.csv`; ten precede it and the fetch stops there - the comments in `ci/install-tier.sh` were corrected.
  - `[low]` `[reject]` Blind: the IPM part and `FetchFailedMessage` name only github.com - the spec fixes these texts word for word (lead ruling: the new text), so the fix edits the spec; the install part names both hosts.
  - `[low]` `[patch]` Blind: a mistyped `--files DIR` passes silently - `ci/dataset.py` now FAILs a `--files` folder that does not exist; `dataset.test.sh` pins it.
  - `[low]` `[reject]` Blind: no ObjectScript unit test for `Fetch` or `Decide` - the spec forbids running them on the slot; the hash and unreachable install-tier cases pin the problem mapping, and the plan-of-none row got its own tier check (see the AC 1 row below).
  - `[low]` `[reject]` Blind: tier 1 tests need the network - the spec says `python-unit.test.sh` and `dataset.test.sh` run the fetch first; the failure is loud and names the command.
  - `[low]` `[reject]` Blind: the cache path rule and the BOM hash are written more than once - a drift fails loudly (missing cache, hash mismatch); a shared module is more than a direct correction.
  - `[false]` `[reject]` Blind: `Manifest`'s doc comment is stale - it lists the four keys that method checks, and says nothing about `path` and `sha256`, which `Dataset.cls`'s class comment and the Python `validate` cover.
  - `[low]` `[patch]` Blind: the retry test does not check the retry - it now asserts that the first URL was asked twice and that `load/` holds the file.
  - `[low]` `[reject]` Blind: `load/` is not cleared before it is written - a leftover needs a changed manifest on one instance, and the loader reads the manifest's names; the fix (a rebuilt folder) is more than a direct correction.
  - `[low]` `[reject]` Edge: a local disk error is reported as a fetch problem - the spec defines the two problems `fetch` and `hash`.
  - `[low]` `[reject]` Edge: a trickling body can outlast the 30 s socket timeout - the limits are the spec's; the 300 s install check bounds it in CI.
  - `[low]` `[reject]` Edge: a stale `load/` - same root cause as the Blind row on `load/`.
  - `[low]` `[patch]` Edge: the repository may be `https://github.com/../x` - `validate` now refuses a `.` or `..` segment of the repository; `UnsafeManifestTest` pins it.
  - `[low]` `[reject]` Edge: two entries with the same file or path - the committed manifest is checked by `ci/dataset.py` ("no file is listed twice").
  - `[low]` `[reject]` Edge: `fix_bom` with no `IsAlternate` column converts nothing - the pinned file is fixed by its golden hash.
  - `[low]` `[patch]` Edge: `check --files` with a missing folder passes - same root cause as the Blind `--files` row.
  - `[low]` `[patch]` Edge: `check --files X` after `fetch --to X` does not compose - the docstring now says `--files` names the `load/` folder.
  - `[low]` `[reject]` Edge: the host cache is keyed by commit alone - one dataset exists today; Epic 21 owns a second.
  - `[low]` `[reject]` Edge: a failed `bare_cp` is not checked - the loader assertion that follows fails, so it is not silent.
  - `[low]` `[reject]` Edge: an ignored CSV under `data/` passes the static check - the tree's `release-check` finds it with `find`.
  - `[low]` `[reject]` Edge: two processes sharing one cache can race - the cache is for one CI job at a time.
  - `[low]` `[patch]` Edge (claim): the `check --files` docstring contradicts the code - same root cause as the `fetch --to` row.
  - `[medium]` `[patch]` Verification gap: a plan of none fetching nothing has no test - the second `ipm-package` run of `--ipm clean` now uses a manifest commit of 40 zeros and removes `upstream/` first; the mutation is red there.
  - `[medium]` `[patch]` Verification gap: `default_opener`'s redirect rule and size cap never run in an offline test - `SecureRedirects` is a module-level class, and `OpenerTest` pins both.
  - `[low]` `[patch]` Verification gap: the never-raises contract for file errors is untested - a target under a regular file is now a test.
  - `[low]` `[patch]` Verification gap: AC 6 has a mutation line for `40-ipm.md` only - the line for `10-install.md` is added; the unchanged earlier sentences are pinned by the diff itself.
  - `[low]` `[reject]` Verification gap: the `test_readers.py` tests depend on the host cache - the spec requires it, and a run without it fails and names the command.
  - `[low]` `[patch]` Verification gap: `test_a_missing_path_or_sha256` removes only `sha256` - it now removes each key.
  - `[false]` `[reject]` Verification gap: the `$Extract` expression in `DatasetTest` may be misread - `DatasetTest` ran 20 of 20 on slot A.

## Design Notes

**Governing ADs:**
- AD-1: the fetch lives in `ocudocket_io`, which may use the standard library; only `Rules.Bridge` imports Python; nothing is installed with pip.
- AD-8: the product's loader stays the one exception, called from one method.
- AD-12: the installer's dataset step; a dataset is a folder under `data/` with a manifest; the plan's three states.
- AD-13: the installer's load is the only writer of business data.
- AD-17: one package and one installer for both paths; the read-only gate before the declarations; `module.xml` still copies `data/` (manifest and LICENSE).
- AD-22 and AD-23: tiers; installs run on throwaway stacks and bare containers only.

No AC contradicts an AD's Rule. Story 1.9's epics AC, "so the IPM install needs nothing beyond the package", is superseded by U-7. That AC is a planning text, not an AD.

**Decided in-stage (reversible):**
- The fetch runs in the read-only gate (`Check`, through `Decide`), so a fetch or hash failure stops the install before any declaration. Its only writes are under `ocudocket/fetched/`, and the gate's existing failure path removes them.
- The fetch uses Python's standard library, not `%Net.HttpRequest`, because the latter needs an SSL configuration in `%SYS`. Measured on slot A, inside the instance's process: `urllib` and `requests` both fetch with verification on, and the slot has no client SSL configuration of OcuDocket's.
- URLs use `github.com/<o>/<r>/raw/<commit>/<path>` (the AC's "github.com ... raw file URLs"). The 302 to `raw.githubusercontent.com` is followed, so the README names both hosts.
- Three tries with a 30 s timeout, 2 s apart; 16 MiB per response. A mismatch is never retried.
- `upstream/` and `load/` stay in the instance after a successful load. On Docker they are inside the saved copy, so a reset never needs the network.
- No cache in the product (product defaults 2 and 4). Test stacks fetch for real. The host cache (`OCD_DATASET_CACHE`) is CI tooling only.
- The BOM fix is a byte transform pinned by the golden hash. It needs no general CSV parser, because the bytes are fixed by their hash before the fix runs.

**For the lead, veto-window items in this story:**
1. Security posture:
   - the install makes outbound HTTPS requests to github.com and raw.githubusercontent.com;
   - SHA-256 per file, with verification on;
   - a mismatch or a failed fetch stops the install with no fallback;
   - the fetched files land in `<mgr>/ocudocket/fetched/<id>/{upstream,load}/` and stay there, in the saved copy on Docker;
   - the size limit and the tries.
2. Public text: `FetchFailedMessage`, `HashMessage`, the README sentences and the notice's "Use:" line, quoted above.
3. Licence and attribution notice: the changed `THIRD-PARTY-NOTICES.md` dataset section.
4. Stored data format: the manifest's new `path` and `sha256` keys, and the new `ocudocket/fetched/` folder.
- No new dependency, privilege, role or `%SYS` change.

**Rule 20 spine item for the lead:** add a Conventions row, "Dataset files". It records:
- the files are fetched at install from the manifest's `source` at its pinned commit;
- each entry's `path` and `sha256`;
- the `fetched/<id>/{upstream,load}/` folders;
- no fallback; the BOM fix at fetch;
- the CI host cache only.

Heads-up for Epic 18: the demo's instance must reach github.com on each new volume, because AD-24 puts it on an internal network. Heads-up for Epic 21: a generated dataset has no upstream, and how its files reach the instance is Epic 21's call.

**Rule 1/2:**
- Integration AC: the first AC, where `Installer.Install` consumes the fetch through `Dataset` and the bridge and the observable effect is the 17 `CHECK` lines plus the files in `load/`. `ci/dataset.py fetch` and the python tests also consume it.
- Consumed-by:
  - 1.14: the reference figures over the loaded tables; `csv_files.read(folder, files)` for the CSV reader;
  - 1.15: the signature test pins `Dataset.Load`, the `CHECK` protocol and `Fetch`;
  - Epic 2: the two-readers check reads `FilesFolder`;
  - Epic 18: a new volume fetches;
  - Epic 21: the second dataset.
- Consumes: 1.9 (`Dataset`, the manifest, the IPM cases, the release tree), 1.10 (`Bridge.Call`, `ocudocket_io.manifest`), 1.3 (stacks, the install tier).
- Extend, don't copy:
  - `Dataset.Decide`, `Load` and `Fill` are extended, not forked;
  - `ocudocket_io.manifest.ManifestError` is reused for unsafe manifests;
  - `csv_files.read` gains an argument;
  - `ci/dataset.py` and `--ipm` extend in place;
  - `ci/dataset.py fetch` calls the same `dataset_fetch.fetch` as the instance. No second fetcher.

**Ledger inbox:** none.

## Verification

Export `TMPDIR` as the stage's session scratchpad. Make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"`, and never remove them (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then check `git status --short`.

A fresh tree:
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-116-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands** (each in its own foreground call with `timeout: 600000`, one test-runner call at a time):
- (loop) `python3 -I ci/dataset.py fetch`. Then one call each: `bash ci/tests/python-unit.test.sh`, `bash ci/tests/dataset.test.sh`, `bash ci/static-checks.sh`, `bash ci/tests/static-checks.test.sh`, `bash ci/tests/release-check.test.sh`, `bash ci/tests/addendum.test.sh`, `bash ci/tests/layers.test.sh`, `bash ci/tests/clock.test.sh`. Expected: exit 0, and every mutant red.
- (loop) Slot A:
  1. `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1;
  2. `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket` (`namespace: "SC"`) show no errors;
  3. one `iris_execute_tests` call for `OcuDocket.Test.Product.DatasetTest`.

  Never run the installer, `Dataset.Load`, `Check` or `Fetch` on the slot.
- (loop) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --down`. Expected: pass (the real fetch, 17 `CHECK` lines, `install_seconds` at most 300).
- (loop) One call each, each on a fresh tree: `--ipm clean`, `--ipm hash`, `--ipm unreachable`, `--rules`. Expected: pass.
- (once) One call each, each on a fresh tree: `--ipm manifest`, `--ipm loaded`, `--ipm other`, `--stack`, `--adapter`, `--changes`, `--screen`, `--no-bash`. Expected: pass.
- (once) Every other `ci/tests/*.test.sh`, one command per file. Expected: pass.

**Shared surfaces:**
- the manifest's entry shape: `ci/dataset.py`, `addendum.test.sh`'s `check.py`, and the install tier's `manifest_rows` and `checks_ok`;
- the contents of `data/supplied/`: `dataset.test.sh`, `static-checks`, `test_readers`, and the install tier's `--rules`, `--ipm loaded` and `--ipm other`;
- the `ocudocket_io` file set (`test_tree.py`);
- `.gitattributes` (`static-checks`);
- the release tree's file list (`release-check`, `release-tree.test.sh`);
- the addendum row range (`addendum.test.sh`);
- the `--ipm` case list.

Standing criterion: every test added or changed passes on a fresh environment, in either order. Destructive and install checks run only on `ci/stack.sh` stacks and bare stacks that the install tier starts and removes, never on slot A.

**Planned mutations** (Rule 19; each observed red, then the tree restored byte for byte, `git status --short` unchanged):
- AC 1: `Decide` skips `Fetch`, so the loader reads an empty `load/`.
  - mutation: `Decide` with `Set sc = ..Fetch(id)` replaced by `Set sc = $$$OK`. Red: `--ipm clean` ended in `Activate FAILURE` with `FileRowsMessage` ("SC_Data.Carrier (carriers.csv) has 0 data rows"), no 17 `CHECK` lines, and the token sign-in refused. It ran on the IPM path, which calls the same `Installer.Install` as the default run.
- AC 1 (a plan of none fetches nothing): `Decide` fetches on every plan.
  - mutation: in a release tree's `Dataset.cls`, `ElseIf plan '= "none" {` replaced by `ElseIf 1 {`. Red: `--ipm clean` ("the second ipm-package run" over a manifest whose commit is 40 zeros, with the instance's `upstream/` files removed, ends in `Activate FAILURE`). The first form of this check, with `upstream/` left in place, stayed green under the same mutation, because a fetch reuses verified files without a request; the `upstream/` removal is what makes it discriminate.
- AC 2: `fetch` skips the hash comparison.
  - mutation: the comparison of the fetched bytes with `sha256` replaced by `if False:`. Red: `test_dataset_fetch` (`test_a_hash_mismatch_names_the_file_and_is_in_neither_folder`, `test_the_first_bad_file_in_manifest_order_is_the_one_named`), and `--ipm hash` (the install went on, 17 `CHECK` lines shown, the tables loaded).
- AC 2: `Decide` ignores a returned problem.
  - mutation: `Set sc = ..Fetch(id)` replaced by `Do ..Fetch(id)`. Red: `--ipm unreachable` shows `FileRowsMessage` instead of the fetch-failed message, and no `dataset/carriers.csv`.
- AC 2 (transport guards of `default_opener`): the redirect rule, the size cap, the repository's segments and a write that fails.
  - mutation: the https test in `SecureRedirects.redirect_request` replaced by `if False:`. Red: `OpenerTest.test_a_redirect_to_plain_http_is_refused`.
  - mutation: the over-the-limit `raise` replaced by `pass`. Red: `OpenerTest.test_a_body_over_the_limit_is_refused_and_one_at_the_limit_is_returned`.
  - mutation: the repository's segment check removed from `validate`. Red: `UnsafeManifestTest.test_a_repository_that_is_not_github` (`https://github.com/../r`).
  - mutation: the `try/except OSError` around the `upstream/` write removed. Red: `FetchTest.test_a_target_that_cannot_be_written_is_a_fetch_problem_and_never_raises`.
- AC 4 (a `--files` folder that does not exist): `check` treats it as no cache.
  - mutation: `elif files_arg:` replaced by `elif False:` in `ci/dataset.py`. Red: `ci/tests/dataset.test.sh` ("a missing --files folder: rc 0").
- AC 3: `fix_bom` keeps `Is Alternate`.
  - mutation: `_header_name` returns the name as it is. Red: `test_the_pinned_bom_gives_the_hash_of_story_1_9s_file` and `test_headers_lose_their_spaces_and_yes_no_become_1_0`, and `--ipm clean` ("SC_Data.BOM (bom.csv) holds 0 rows after the load"). The variant that leaves YES and NO unchanged is red in the same tests.
- AC 4: one CSV file restored to `data/supplied/`.
  - mutation: `carriers.csv` copied into `data/supplied/`. Red: `ci/dataset.py check` ("no CSV file is in the dataset folder (found: carriers.csv)"), `ci/static-checks.sh` ("CSV file under data/: data/supplied/carriers.csv") and `ci/release-check.sh` on a release tree built from it ("data/supplied/carriers.csv is a CSV file under data/").
- AC 5: `fetch` trusts an existing file without hashing it.
  - mutation: `if data is None or _hash(data) != entry["sha256"]:` replaced by `if data is None:`. Red: `test_a_cached_file_whose_bytes_differ_is_fetched_again_and_the_others_are_reused`, and the tampered-cache check of `ci/tests/dataset.test.sh`.
- AC 6: the README sentence removed from `40-ipm.md`.
  - mutation: the sentence "The install needs internet access to github.com: ..." removed from `10-install.md`. Red: `ci/tests/static-checks.test.sh` ("the install part without the internet access statement", `internet-access(docs/readme/10-install.md)`).
  - mutation: the paragraph "The install needs internet access to github.com: ..." removed. Red: `ci/static-checks.sh` ("docs/readme content missing: internet-access(docs/readme/40-ipm.md)").

**QA additions** (Rule 19, each observed red, then the file restored by `cp` and `git status --short` unchanged):
- Tests added (QA): `python/tests/test_dataset_fetch.py` (`LiveRedirectTest` x3, `test_a_main_file_is_loaded_byte_for_byte_even_when_it_looks_like_a_bom`, `test_a_file_is_written_under_a_temporary_name_and_only_renamed_into_place`) and `python/tests/test_readers.py` (`test_the_files_folder_defaults_to_the_manifests_folder_and_is_used_when_given`). `LiveRedirectTest` runs `default_opener` through the real urllib opener against a stand-in `http.server` on 127.0.0.1 (standard library, no new dependency, proxies bypassed).
- AC 2 (a real 302 to plain http): the redirect rule.
  - mutation: the https test in `SecureRedirects.redirect_request` replaced by `if False:` -> `LiveRedirectTest.test_a_real_302_to_plain_http_is_refused_and_the_target_is_never_asked` red (the plain http address was requested), and `OpenerTest.test_a_redirect_to_plain_http_is_refused`.
- AC 3 (the 16 main files are byte for byte): `fetch` applies `fix_bom` to every file.
  - mutation: `fix_bom(data) if entry["loader"] == "LoadBOM" else data` replaced by `fix_bom(data)` -> `FetchTest.test_a_main_file_is_loaded_byte_for_byte_even_when_it_looks_like_a_bom` red. The earlier tests stayed green under it, because their sample main files have nothing for `fix_bom` to change.
- AC 2 (a file is written under a temporary name and renamed after its hash matches): `_write` writes to the final name.
  - mutation: `temporary = "%s.%d.part" % (path, os.getpid())` replaced by `temporary = path` -> `FetchTest.test_a_file_is_written_under_a_temporary_name_and_only_renamed_into_place` red.
- `csv_files.read(folder, files=None)` (AC 1, the readers' default): the default removed.
  - mutation: `files = folder if files is None else files` replaced by `files = files` -> `CsvReaderTest.test_the_files_folder_defaults_to_the_manifests_folder_and_is_used_when_given` red (the default had no test: the other readers tests always pass `files`).

**Code review additions** (Rule 19, 2026-12-02). Each mutation was observed red, then the file was restored by `cp` and `git status --short` was unchanged.
- AC 2 (a body cut before its Content-Length is a failed try, not a hash mismatch): `default_opener` now refuses it.
  - mutation: `if missing:` replaced by `if False:` -> `LiveRedirectTest.test_a_body_that_ends_before_its_content_length_is_refused` red.
- AC 1 (the 302 to `raw.githubusercontent.com` is followed): the live test now asserts that the https address was contacted.
  - mutation: `return super().redirect_request(...)` replaced by `return None` -> `LiveRedirectTest.test_a_real_302_to_https_is_followed` red (before the review, this test stayed green under the same mutation) and `OpenerTest.test_a_redirect_to_https_is_followed` red.
- AC 2 (`fetch` never raises for a file error, the `load/` write included):
  - mutation: the `except OSError` around the `load/` writes replaced by `except ZeroDivisionError` -> `FetchTest.test_a_load_folder_that_cannot_be_written_is_a_fetch_problem_and_never_raises` red.
- Always (TLS verification is never turned off):
  - mutation: `build_opener(SecureRedirects)` given an `HTTPSHandler` with an unverified context -> `OpenerTest.test_certificate_verification_is_never_turned_off` red.
- AC 2 (both stop messages name the path): the test's address no longer contains the path.
  - mutation: in `Fill`, `{path}` filled with `entry.file` -> `DatasetTest.TestFetchMessagesNameTheFileAndItsAddress` red on slot A (19 of 20). Before the review, this test stayed green under the same mutation.
- AC 4 (`ci/dataset.py check` reports a broken source as a FAIL line):
  - mutation: `if not (keys_ok and source_ok and entries_ok):` back to `if not (keys_ok and entries_ok):` -> `ci/tests/dataset.test.sh` ("a source with no commit and no --files: rc 1: Traceback") red.
- Hermeticity: `ci/tests/static-checks.test.sh` now points `OCD_DATASET_CACHE` at an empty folder of its own. With a damaged host cache, the reviewed test passes and the earlier version fails its unchanged-copy run.
- `--ipm clean` now asserts that the instance's `upstream/` files are gone before the plan-of-none run. It is a precondition check, not an AC's pinning test.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The install fetches the supplied dataset's 17 files from the pinned upstream commit through `ocudocket_io.dataset_fetch` (standard library only), checks each file's SHA-256 against the manifest, writes `bom.csv` from `dataset/BOM.csv` with the three fixes, and loads only after all 17 match. `OcuDocket.Product.Dataset.Decide` fetches only when the plan loads something. The 17 CSV files left git (`git rm`, each path literal).

**Files changed.**
- `python/ocudocket_io/dataset_fetch.py` (new): `fetch`, `fix_bom`, `validate`, `SecureRedirects`, `default_opener`.
- `python/ocudocket_io/csv_files.py`: `read(folder, files=None)`.
- `src/OcuDocket/Product/Dataset.cls`, `src/OcuDocket/Test/Product/DatasetTest.cls`: `FetchFolder`, `FilesFolder`, `Fetch`, the two messages, `Decide`, `Load`, `Fill`, and two pure tests.
- `data/supplied/manifest.json`: `path` and `sha256` for every entry. The 17 CSV files are removed.
- `python/tests/test_dataset_fetch.py`, `dataset_cache.py` (new), `test_readers.py`, `test_tree.py`: offline fetch tests and the host-cache helper.
- `ci/dataset.py`, `ci/static-checks.sh`, `ci/release-check.sh`, `ci/install-tier.sh` and their tests, `.gitattributes`, `.dockerignore`: `fetch`, `--files`, the tracked-CSV and release-tree refusals, and the `--ipm hash` and `unreachable` cases.
- `docs/readme/10-install.md`, `40-ipm.md`, `THIRD-PARTY-NOTICES.md`, addendum row E-118 with its pin in `ci/tests/addendum.test.sh`.

**Review.** 29 findings (the intent-alignment layer reported readings only): high 0, medium 2, low 25, false 2. Patched: 12 findings (medium 2, low 10; the two mediums are the plan-of-none tier check and the opener tests). Deferred: none. Rejected: 17 (2 of them false), each with its reason in the Review Triage Log. Follow-up review recommended: true, because two mediums were patched. The unverified risk: the opener tests stub `urllib.request.build_opener` and call the redirect handler directly, so no live redirect to plain http is exercised.

**Verification.** `python3 -I ci/dataset.py fetch`, `python-unit` (60+ tests), `dataset`, `static-checks`, `static-checks.test`, `release-check.test`, `addendum`, `layers`, `clock` and every other `ci/tests/*.test.sh` pass. On fresh trees, the default run (95 PASS, `install_seconds` 49), `--ipm clean`, `hash`, `unreachable`, `--rules`, `manifest`, `loaded`, `other`, `--stack`, `--adapter`, `--changes` and `--screen` pass. `--no-bash` skips because host port 52773 is taken. Slot A: 2026.1 confirmed; `src/OcuDocket` loaded and compiled; `DatasetTest` ran 20 of 20; no installer, `Check`, `Fetch` or `Load` ran there. Every planned and added mutation was observed red and restored.

**Residual risks.** The first run on a clean host needs internet access to fill the host cache. `ci/dataset.py check` prints SKIP and exits 0 when there is no cache and no `--files`. The install is about 10 s slower than before. Four classes (`Store.Press`, `Flow.Command`, `Flow.FullNameLookup`, `Flow.Outcome`) reported `STORAGE_DROPPED` when uploaded to slot A; they are not part of this story. The "Dataset files" Conventions row of the spine is for the lead (Rule 20).
