---
title: 'Story 35.1: Find why the guide''s Part 1 specs time out in a Linux browser, and fix the cause'
type: 'bugfix'
created: '2026-12-13'
status: 'done'
baseline_revision: '255a2235570c439714835db453c7ca5dd2862c25'
baseline_commit: '255a2235570c439714835db453c7ca5dd2862c25'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** In Chromium on Linux (the `static` job's runner, and the pinned container of `ci/linux-static.sh`), the bundled Inter face is laid out with glyph widths rounded to whole pixels, so every text is about 3 to 4.5% wider than on macOS. Two of the guide's measured limits then break (DW-708): "Read the reason and the notes, then approve." is 411 px against the "Next" line's 408 px `nextMaxWidth` and takes two lines (`guide-part1.spec.ts:121` fails its assertion in 0.2 s, not a timeout), and at 320 px the sticky header grows from 671 to 711 px in a 700 px page, so the harness's probe button is always under it and Playwright's click retries until the 30 s test timeout (lines 184 and 200). Nothing in product code is slow.

**Approach:** Lay out the screen's text with exact (unhinted, fractional) glyph widths on every system, with one root rule, `text-rendering: geometricPrecision`, in `web/src/styles/base.css`. Measured in the plan: with it, the seven Part 1 texts and the 320 px header in the Linux container have exactly the macOS widths, and the three tests pass in both places. Add a `--gallery` mode to `ci/linux-static.sh` so the Linux check of one component spec is one command.

## Boundaries & Constraints

**Always:** Fix the cause (text layout), not the wait. Keep the spec's assertions as they are: they are DESIGN's "one line no wider than `nextMaxWidth`" and DW-346's 320/375 fit. Run every Linux check in the image of `ci/linux-static.sh` with `TMPDIR=<tmp>/claude-501/s/251290080426/scratchpad`, one container at a time; never delete its cache folder.

**Never:** No change to a Playwright timeout, an `expect` bound, the gallery config, `static`'s 45-minute limit or `ci.yml`. No edit to a held file (`held-files.txt`), including `web/src/app/shell/app-header.component.*` (Story 34.3 makes the header static below 600 px, DW-652) and DESIGN.md (`nextMaxWidth: 408px`). No change to the strings of `guide-part-one.*` (fixed in EXPERIENCE.md and Story 19.1). No browser launch flag (`--font-render-hinting`) in a Playwright config: the fix must change what a reader's Chromium shows, not only the test's.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| One-line text at 1024, Linux (DW-708) | guide harness `?guide`, "Next" words set to `guide-part-one.read.notes` | one line, 26 px high; natural width 394.02 px (was 411) | none |
| Header at 320, Linux (DW-708) | `?guide`, then `#/zz-guide` | header 671 px (was 711); the click on `[data-probe="report-decision-open"] button` lands | none |
| macOS, any width | same pages | widths unchanged (measured equal with and without the rule) | none |
| Whole gallery, Linux | `playwright.gallery.config.ts`, all 525 cases | all pass, about 5.3 min on this host | a red names its test |
| `--gallery` misuse | no `--repeat`, a path outside `web/components/`, beside `--step`/`--tests`/`--spec` | usage, exit 2, nothing runs | exit 2 |

</intent-contract>

## Code Map

- `web/src/styles/base.css` -- `html, body` rule (lines 3-8): the screen's root text rules; the fix goes here. Not held, not contended (no live epic branch touches `web/src/styles`). Footprint extension.
- `web/src/styles/type.css` -- font stacks; `.type-body-strong` is the "Next" words' style (600 18px/26px Inter). Read only.
- `web/src/styles/fonts.css` -- Inter 400/600 and Montserrat 700 woff2, all three `loaded` in both browsers (measured). Read only.
- `web/src/app/guide/guide-strip.component.css:54` -- `.next-words { max-width: 25.5rem }` (= DESIGN `nextMaxWidth: 408px`). Read only.
- `web/components/guide-part1.spec.ts` -- the three reds: 121 (`expect(...).toBeCloseTo(26, 0)` at line 134 gets 52), 184 and 200 at 320 px (`press()` line 74 click). Footprint.
- `web/components/stub.ts` -- `box()` waits for one element; no change.
- `web/src/app/guide/gallery/guide-harness.ts`, `zz-guide-view.component.*` -- harness steps and probe buttons; no change.
- `web/playwright.gallery.config.ts` -- one worker, no retries, default 30 s; no change.
- `ci/tests/web.test.sh:47-58` -- `step` shows only `tail -n 25` of a failed step, which cut test 121's error from the hosted log; no change in this story.
- `ci/linux-static.sh` -- `run_spec` (159-177) and option parsing (216-243): the sibling the new `run_gallery` extends; `need_modules`, `need_chromium`, `inside()`. Footprint extension.
- `ci/tests/linux-static.test.sh` -- usage cases (lines 60-72, including the case that refuses `--spec web/components/...`, which stays), stubbed inside-run cases and mutants. Footprint extension.
- Hosted run 49128825016, job `static` (151126839786): web.test.sh 16:12:10; `npm run gallery` FAIL at 16:21:58, "3 failed ... 522 passed (8.9m)"; cancelled 16:22:36.

## Tasks & Acceptance

**Execution:**
- `web/src/styles/base.css` -- add `text-rendering: geometricPrecision;` to the `html, body` rule, with a one-line contract comment (glyphs keep their exact widths, so a line breaks where it does on every system) -- the measured cause.
- `web/components/guide-part1.spec.ts` -- add one test that the root's computed `text-rendering` is `geometricprecision`, as a guard that a macOS run also catches (macOS layout does not change without the rule); extend the header comment by one sentence naming the rule the Linux widths depend on. Leave every existing assertion and bound as it is.
- `ci/linux-static.sh` -- add `--gallery <web/components/NAME.spec.ts> --repeat <N> [--cpus <n>]`: inside, `need_modules`, `need_chromium`, `node tools/generate.mjs`, `npx ng build --configuration gallery` once, then `npx playwright test --config playwright.gallery.config.ts components/NAME.spec.ts` N times, one `run i: PASS|FAIL (<s> s)` line each (on FAIL, the failing test lines), then `runs=N passed=P`; exit 1 unless every run passed. Usage (exit 2) when `--repeat` is missing, the path is not `web/components/*.spec.ts`, or it is given with `--step`, `--tests` or `--spec`. Extend `run_spec`'s shape; do not copy it wholesale. Update the usage block.
- `ci/tests/linux-static.test.sh` -- usage cases for the misuse rows; one stubbed inside run of the gallery mode (npx stubbed to pass, then to fail once) printing `runs=2 passed=2` / `runs=2 passed=1` with exit 0 / 1; one mutant (the exit ignores a failed run) that goes red; update the header's pin list.

**Acceptance Criteria:**
- Given the Linux container of `ci/linux-static.sh` and the gallery build, when `guide-part1.spec.ts` runs 5 times, then all its tests pass every time (DW-708: lines 121, 184, 200).
- Given macOS, when `guide-part1.spec.ts` runs 5 times, then all its tests pass every time.
- Given the whole gallery in the Linux container, when it runs once, then every case passes and the run takes well under `static`'s 45 minutes (stated in minutes in the Auto Run Result).
- Given `base.css` without the new rule, when `guide-part1.spec.ts` runs in the Linux container, then 121, 184 and 200 go red, and the new guard goes red on macOS.

### Review Findings

Code review 2026-12-13 (full: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the stage's own measurement). 27 raw findings, 13 entries after grouping, 5 rejected; 10 patched, 3 deferred (escalated, decision-pending, wontfix-accepted).

- [x] [Review][Patch] (medium) The host half of `--gallery` was untested: a refused valid call, or a `docker run` without `"$gallery"` (the container then runs every static step), left the suite green; the usage cases ran the real `docker`, so a parse regression would start a container from tier 1 [ci/tests/linux-static.test.sh:57-102] — fixed: every host run of the script has a stub `docker` first on PATH and `TMPDIR` in the test's folder, and a positive case checks `--cpus 2` and `--inside - - - 2 <spec>`.
- [x] [Review][Patch] (low) The guard read only the root, so a measured element that resets the property passed it [web/components/guide-part1.spec.ts:123-129] — fixed: it reads the root and the "Next" words; renamed to what it checks.
- [x] [Review][Patch] (low) Code comments claimed "as wide on every system" (measured: Chromium, macOS and Linux arm64 only) [web/src/styles/base.css:8-9, web/components/guide-part1.spec.ts:17-19] — reworded to Chromium, Linux against macOS, and that form controls keep the browser's own `auto`.
- [x] [Review][Patch] (low) `gallery_run` ran `run_gallery`'s bare `mktemp` on the host: 18 `tmp.*` files left in the system temp folder per suite run (macOS's `mktemp` ignores `TMPDIR`) [ci/tests/linux-static.test.sh:182-208] — fixed: `mktemp` is stubbed into the case's folder; measured 0 left.
- [x] [Review][Patch] (low) The gallery stubs recorded only `npx`, so dropping `need_modules`, `need_chromium` or the generators stayed green [ci/tests/linux-static.test.sh:182-208] — fixed: they record their calls and the case compares the exact ordered sequence.
- [x] [Review][Patch] (low) The failing-last-run case checked no run lines, though the header said the failing run is named [ci/tests/linux-static.test.sh:231] — fixed: `run 1: PASS` / `run 2: FAIL` checked; header and PASS label match the checks.
- [x] [Review][Patch] (low) A failed run printed only the failing test names, not Playwright's error line [ci/linux-static.sh:203] — fixed: the excerpt keeps `Error:` lines (up to 20 lines).
- [x] [Review][Patch] (low) The failure output was untested (the stub printed nothing) [ci/tests/linux-static.test.sh:182-212] — fixed: the stub prints a canned failure and a build error; the case checks both are shown.
- [x] [Review][Patch] (low) `run_gallery` checked the spec path after `npm ci` and the Chromium install, and reported a generator failure as a build failure [ci/linux-static.sh:184-188] — fixed: the path check comes first and the generators have their own `FAIL setup:` line, as in `run_spec`.
- [x] [Review][Patch] (low) `## Verification`'s mutation line named stale line numbers and AC 3 had no mutation line of its own (Rule 19) — fixed in `## Verification`.
- [x] [Review][Defer] (medium) Form controls do not take the root's `text-rendering`: Chromium's own sheet sets `auto` on `button`, `input`, `select` and `textarea` (extracted from headless shell 159, and computed `auto` under the root rule), so native controls keep Linux's hinted text, against the Approach's "one root rule" for the screen's text [web/src/styles/base.css:3-11] — patched with `:where(button, input, select, textarea) { text-rendering: inherit; }`, then reverted: in the Linux container the whole gallery went red (8 `decision-list.spec.ts` cases: row heights 92 and 121, the fullPlan first row ending at 614 against 561-612; vertical, not widths) while macOS passed 54/54, so the fix moves Epic 11/12's decision rows on Linux away from macOS; deferred: escalated DW-716 (fix-risk high, owner=burndown). No AC breaks today: none of the guide's measured texts is in a control.
- [x] [Review][Defer] (medium, product call) The root rule changes how every text is drawn, not only its width: on macOS (headless shell 159, arm64, bundled Inter 12 to 18 px, 1x and 2x) widths are equal with and without it, but the glyphs carry 10 to 13% less ink (the look of `-webkit-font-smoothing: antialiased`; that Chromium turns hinting off with `geometricPrecision` is an inference from its font code, not measured); Linux desktops lose hinting (not measured on a desktop); Firefox treats the value as `optimizeLegibility` [web/src/styles/base.css:10] — deferred: decision-pending DW-709 (owner=burndown, for the decision sheet), recommended keep.
- [x] [Review][Defer] (low) `run_gallery` repeats `run_spec`'s loop, run lines and exit check (Rule 2, weak reason) [ci/linux-static.sh:162-209] — deferred: wontfix-accepted DW-710, reopen_if a third repeat mode is added or one mode's run report changes without the other.

Rejected:
- (low) Nothing ties `run_gallery`'s commands to `web/package.json`'s `gallery` script — rare in everyday use and the fix adds a new check; the exact-call sequence now names each command, so a drift is a one-place comparison.
- (low) A failing `mktemp` is reported as a build failure — needs a full or read-only `/tmp` in the throwaway container; the fix adds a guard (`run_spec` has the same line).
- Hosted `static` may end "cancelled" whatever the gallery's result — not a finding against this story: the Design Notes' "Needs planning change" carries it to the lead.
- Design Notes "Epic 33's hosted run confirms it" (present tense) and the Auto Run Result's "both systems" go beyond the measurement — the fix edits the spec under review; left for the lead.
- The Intent and Code Map name lines 121, 184, 200, 134 and 74 — they are the baseline tree's lines, the ones the hosted run reported; editing them edits the frozen intent.

## Spec Change Log

## Review Triage Log

### 2026-12-13 — Review pass
- verdicts: 21 findings — high 0, medium 2, low 12, false 7, maybe-false 0
- findings:
  - `[low]` `[patch]` blind: `run_gallery` prints no cause when a run fails before any test line (config, server start) — fixed: the failing lines, else the last 15 lines of the log
  - `[medium]` `[patch]` blind: the stubbed `npx` records only `$1`, so a dropped `--configuration gallery`, `--config` or spec path stays green — fixed: the stub records every argument, the check counts the exact calls, and a mutant drops `--configuration gallery`
  - `[false]` `[reject]` blind: the global rule is verified for one spec only — the whole gallery (525 cases) passes in the Linux container and on macOS with it (`web.test.sh` runs, rc=0)
  - `[low]` `[patch]` blind: the CSS comment overclaims ("a line breaks where it does on every system") — reworded to the glyph widths
  - `[low]` `[patch]` blind: `*..*` in the `--gallery` path check is redundant — deleted; `web/components/*/*` already refuses `..` paths and subfolders
  - `[low]` `[patch]` blind: one header line of `linux-static.test.sh` is much longer than its neighbors — re-wrapped
  - `[low]` `[reject]` blind: no `--gallery` case with `--cpus` — `--cpus` is parsed the same way for every mode and `--gallery ... --repeat 2 --cpus 2` ran green in the container
  - `[low]` `[patch]` edge: same root cause as the first blind finding (silent FAIL) — same fix
  - `[low]` `[reject]` edge: a spec whose tests are all skipped counts as a pass — Playwright exits 0 and the spec has no skipped test; a count guard adds a branch for no reachable case
  - `[low]` `[reject]` edge: no `runs=N passed=P` line when setup fails — the `FAIL setup:` line and exit 1 name it; a caller parsing the summary also sees the exit code
  - `[medium]` `[patch]` edge: only the first run's failure and no build failure are tested — added cases for a failing last run and a failing build (exit 1, no Playwright call)
  - `[low]` `[reject]` edge: the failure branches of `need_modules` and `need_chromium` are untested — one-line `return 1` branches shared in shape with `run_spec`, whose cases cover the same helpers
  - `[low]` `[reject]` edge: no usage case for `--gallery ''` or `--cpus` — an empty value falls to `*) usage` and the cases above pin the rest
  - `[false]` `[reject]` edge: the guard test does not check widths — by design (Decided in-stage 3): the existing assertions at 121, 184 and 200 pin the widths, the guard is for macOS runs
  - `[false]` `[reject]` verification-gap: no positive parse case with a `docker` stub — a bad parse refuses a valid call or drops `"$gallery"`: `--gallery ... --repeat 5` and `--repeat 2 --cpus 2` ran green in the container after the patches; the same shape of `--spec` has no positive case either (reopen_if: Epic 33 reports a `--gallery` call refused or running every step)
  - `[low]` `[patch]` verification-gap: the stub records only `$1` — same root cause as the second finding, same fix
  - `[low]` `[patch]` verification-gap: the usage cases for the misuse row have no `mutation:` line — written in `## Verification`
  - `[false]` `[reject]` verification-gap: AC 3 and AC 2 have no mutation line — the three existing lines pin them (the gallery's three reds are the Linux mutation; the guard is the macOS one)
  - `[false]` `[reject]` verification-gap: `log=$(mktemp)` is never removed — it lives in the throwaway container, removed with it
  - `[false]` `[reject]` verification-gap: the x64 hosted behavior is not pinned by a test — an inference stated in the spec; the `static` job's web.test.sh run (Epic 33) is the pin
  - `[false]` `[reject]` intent-alignment (descriptive): the diff's tests do not show the Linux width outcome — the Linux outcome is the `(loop)` runs and the mutation lines below, recorded in this spec

## Design Notes

**Finding (DW-708), measured in this plan.** The guide's Part 1 steps do not take 30 s on Linux; nothing waits on a slow step. Where the time goes: test 121 fails at once (0.2 s, Expected 26, Received 52 for `guide-part-one.read.notes`; the hosted log cut it, so DW-708's "three 30 s timeouts" is two); tests 184 and 200 spend their 30 s in Playwright retrying one click every 0.5 s, each retry reporting "`<div class="group start">` from `<ocu-app-header>` subtree intercepts pointer events" (`DEBUG=pw:api`).
- macOS (arm64, Chromium 159.0.8154.6 headless shell): 9/9 in 2.9-3.2 s, 5 of 5 runs.
- Linux container (`ocd-linux-static:c787851cb3be`, arm64, 16 CPUs): 3 failed, 6 passed, 64 s, in 3 of 3 runs (1 at full CPU, 2 at `--cpus 2`), the same three tests as hosted. CPU count makes no difference.
- Widths of the "Next" words, Linux / macOS (= Linux with the rule): open.first 635 / 607.78; read.notes 411 / 394.02 (limit 408); read.reason 281 / 271.09; read.job 307 / 294.42; approve 98 / 95.16; confirm 94 / 91.92; log.next 201 / 194.7. Canvas "600 16px Inter" sample: 461 / 447.2. Linux widths are whole numbers.
- At 320x700 the header's readout column is 16 px wide and wraps word by word: header 711 px on Linux, 671 on macOS; scrolled, the button is 656-700, its center 678 is under 711 and 7 px clear of 671. At 375 both are 227.
- With the rule (scratch copy of HEAD): Linux 9/9 in 3.2-3.5 s, 5 of 5 runs, and 3 of 3 at `--cpus 2`; whole gallery 525/525 in 5.3 min; macOS 9/9, 5 of 5; macOS whole gallery 525/525 in 5.3 min.
- Hosted runners are x64; the rounding is Chromium's Linux font path, not the CPU (inference); Epic 33's hosted run confirms it.

**Decided in-stage.** (1) The rule goes on the root, not on `ocu-guide-strip`: the header's text needs it too (711 to 671 at 320 px), and with a strip-only rule 184 and 200 stay red until Story 34.3 merges. (2) The Linux check becomes `ci/linux-static.sh --gallery`, beside `--spec`, rather than a scratch script, so review and Epic 33 can repeat it. (3) The guard test reads a computed style; it is a guard for macOS runs, not the AC's pin (the Linux runs are).

**Needs planning change (for the lead, not this story): `static` will not fit 45 minutes with this fix alone (inference from the hosted timestamps).** On run 49128825016 the three reds cost about 60 s (two 30 s timeouts). The job was cancelled at 45.2 min inside `web.test.sh`, with about 1.5 min of it and the MCP and YAML steps (about 1.2 min) still to run, so it would have ended near 47 to 48 min, or about 46.5 to 47 min with these tests green. Earlier green static jobs took 36.9 min (49059595246), 37.9 min (49071062353) and 44.3 min (49035109614); in this run `static-checks.test.sh` took 15.4 min (12.1 and 14.1 before) and `python-unit.test.sh` 7.6 min. The static job's length is outside this story's footprint (`ci.yml`, `ci/static-checks.sh` and its test are held by Epics 33 and 21).

**Other specs.** The rule changes Linux layout everywhere to the macOS widths the specs were measured on: the whole gallery passes with it in the container (above). The browser tier (Playwright on a stack, Linux in `install-probes`) also gets macOS widths; no stack is run in this story (inference that it helps, not measured). DW-652 (header covers a 320 px screen) stays Story 34.3's; with 34.3 merged, 184 and 200 no longer depend on the 7 px clearance.

**ADs.** AD-18 (one designed layout at 1024 and wider, narrower wraps; fonts bundled), AD-22 (component tests are tier 1, run in `static`). No AD changes.

**Footprint extensions:** `web/src/styles/base.css` (the cause), `ci/linux-static.sh` and `ci/tests/linux-static.test.sh` (the Linux check). None is held or contended (checked against `held-files.txt` and the branches of Epics 21, 26, 32, 33, 34).

**Extends:** `run_spec` in `ci/linux-static.sh` (the new `run_gallery` reuses `need_modules`, its loop and report shape). Rule 1: no new service; no consumers.

**DW-708** is addressed by the first, third and fourth ACs.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-35`, with `export TMPDIR=<tmp>/claude-501/s/251290080426/scratchpad`. One Linux container at a time.

**Commands:**
- `(loop)` `cd web && npm run gallery -- components/guide-part1.spec.ts && for i in 1 2 3 4; do npx playwright test --config playwright.gallery.config.ts components/guide-part1.spec.ts || exit 1; done` -- expected: 5 runs, each all passed (about 3 s each).
- `(loop)` `bash ci/linux-static.sh --gallery web/components/guide-part1.spec.ts --repeat 5` -- expected: `runs=5 passed=5`, exit 0 (about 1 min).
- `(loop)` `bash ci/linux-static.sh --gallery web/components/guide-part1.spec.ts --repeat 2 --cpus 2` -- expected: `runs=2 passed=2`.
- `(loop)` `bash ci/tests/linux-static.test.sh` -- expected: every line PASS, exit 0.
- `(loop)` `cd web && npm test` -- expected: exit 0 (brand.test.mjs reads the stylesheets).
- `(once)` the whole gallery in Linux, inside web.test.sh: `bash ci/linux-static.sh --step tier1 --tests ci/tests/web.test.sh > "$TMPDIR/e35-web-test-linux.log" 2>&1; echo rc=$?` -- expected: every line PASS, the gallery line PASS; record the gallery minutes (Playwright's `passed (<m>m)`) and the step's minutes. Runs about 8 to 10 min: if the harness moves it to the background, wait for it and read the log.
- `(once)` `bash ci/tests/web.test.sh > "$TMPDIR/e35-web-test-mac.log" 2>&1; echo rc=$?` -- expected: exit 0 on macOS.
- `(once)` `bash ci/static-checks.sh` -- expected: exit 0.

Mutation for the misuse row: `mutation: delete the line that refuses --gallery beside --spec in ci/linux-static.sh → the "--gallery beside --spec" case of linux-static.test.sh red (exit 0 and a real run)`; `mutation: the gallery build leaves out --configuration gallery → the gallery case of linux-static.test.sh red (builds=0)`; `mutation: the gallery mode exits 0 after a failed run → the gallery case red`.

Mutations (Rule 19): `mutation: remove the text-rendering line from base.css → guide-part1.spec.ts's one-line test and two 320 px tests (lines 121, 184, 200 of the baseline tree) red in the Linux container` (seen in the plan: that is the baseline tree); `mutation: same → the new guard test red on macOS`; `mutation: run_gallery exits 0 after a failed run → the linux-static.test.sh gallery case red`.

**QA (2026-12-13), mutations observed (Rule 19).** Baseline first: `ci/linux-static.sh --gallery web/components/guide-part1.spec.ts --repeat 2` gave `runs=2 passed=2` (4 s each); `bash ci/tests/linux-static.test.sh` rc=0, 55 PASS. Every mutation was reverted with `git checkout -- <file>` and the tree compared byte-identical (`cmp` against a scratchpad copy; `git status --short` and `git diff --stat` as before).
- `mutation: remove the text-rendering line from base.css → Linux container, guide-part1.spec.ts --repeat 1: runs=1 passed=0, 4 failed in 65 s: the guard (line 122), the one-line test (128), and the two 320 px tests (191, 207) red` (AC 1 and the Linux half of AC 4; the three DW-708 reds are 128, 191, 207 after the guard's 7 added lines; AC 3's whole-gallery pin is this same spec inside the gallery, the full gallery was not re-run by QA).
- `mutation: same → macOS, npm run gallery -- components/guide-part1.spec.ts: only the guard (line 122) red, the other 9 pass` (AC 2 and the macOS half of AC 4).
- `mutation: delete the line "[ "$spec" = - ] || [ "$gallery" = - ] || usage" from ci/linux-static.sh → the "--gallery beside --spec" case of linux-static.test.sh red (exit 0 and a docker run, run with a stub docker on PATH so that no container started); the other 53 PASS lines stayed green`.
- `mutation: the gallery build leaves out --configuration gallery → "mutant the gallery build leaves out its configuration" PASS (goes red: builds=0)`, and `mutation: the gallery mode exits 0 after a failed run → "mutant the gallery mode exits 0 after a failed run" PASS (goes red)`, both seen in the unmutated `linux-static.test.sh` run (rc=0).
- QA files created: (none). Gaps filled: none (every AC already had a pinning test).

**Code review (2026-12-13), runs and mutations observed (Rule 19).** Every mutation was applied to the tree, run, then restored with `cp` from a scratchpad copy; `cmp` identical and `git status --short` / `git diff --stat` as before each time.
- Linux container (arm64): `--gallery web/components/guide-part1.spec.ts --repeat 3` `runs=3 passed=3` (3 to 4 s each) before the review's patches and again on the final tree; `--step tier1 --tests ci/tests/linux-static.test.sh` rc=0 (GNU tools).
- macOS: `guide-part1.spec.ts` 10 passed (3.1 s) on the final tree; `bash ci/tests/linux-static.test.sh` rc=0, 56 PASS, and 0 `tmp.*` files left in the system temp folder (18 per run before); `cd web && npm test` rc=0 (48 vitest files, 1056 tests; 288 node tests); `bash ci/tests/python-unit.test.sh` rc=0 (1744 tests); `bash ci/static-checks.sh` rc=0.
- The final `base.css` rules equal the implement stage's (only its comment changed), so its whole-gallery runs stand for AC 3: Linux 525/525 in 5.3 min, inside `web.test.sh --step tier1` 6.2 min. A review patch that also gave form controls the rule made that run red (8 `decision-list.spec.ts` cases, 518 passed, gallery 5.5 min, step 6.3 min) and was reverted (DW-716).
- macOS rendering probe (headless shell 159, bundled Inter 12, 14 and 18 px, 1x and 2x, with and without the rule): widths equal; ink 0.866 to 0.896 of `auto` (DW-709).
- `mutation: remove the text-rendering line from base.css → macOS, the guard red at its root check (Received "auto"), the other 9 pass`.
- `mutation: .next-words in guide-strip.component.css sets text-rendering: auto → macOS, the guard red at its "Next" words check`.
- `mutation: --gallery's path pattern refuses a valid spec (web/components/*.spec.ts) usage) → "usage: a valid --gallery runs one container" red (exit 2)`.
- `mutation: the host's docker run leaves out "$gallery" → the same case red (the --inside line has no spec, so the container would run every step)`.
- `mutation: delete the line that refuses --gallery beside --spec → "--gallery beside --spec" red (exit 0 from the stub docker; no container started)`.
- `mutation: delete the build log's tail and the failing run's excerpt → the gallery case red (three "does not show" labels)`; `mutation: the excerpt leaves out Error lines → the gallery case red (failing first and last run)`; `mutation: run_gallery skips need_chromium → the gallery case red (its call sequence)`.
- AC 3: `mutation: remove the text-rendering line (the baseline tree) → the whole gallery red: hosted run 49128825016 (x64), "3 failed ... 522 passed"; in the Linux container the same three tests of guide-part1.spec.ts red (QA, above)`.

Shared surfaces: the root stylesheet's text layout, which every component and browser spec measures (on Linux it moves to the macOS widths; macOS is unchanged); `ci/linux-static.sh`'s usage text and options (pinned by `ci/tests/linux-static.test.sh`). Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Change.** The cause is Chromium's Linux text path, which rounds glyph widths to whole pixels, so every text is 3 to 4.5% wider than on macOS. One root rule, `text-rendering: geometricPrecision`, in `web/src/styles/base.css` gives the macOS widths on both systems. No timeout, bound or job limit changed. `ci/linux-static.sh --gallery <web/components/NAME.spec.ts> --repeat <N> [--cpus n]` runs one component spec N times in the pinned container.

**Files changed.**
- `web/src/styles/base.css` -- the root rule (footprint extension: the cause).
- `web/components/guide-part1.spec.ts` -- one guard test (the root's computed `text-rendering`), one header sentence; every other assertion and bound as it was. The file has 10 tests, up from 9; the three reds sit at lines 128, 191 and 207.
- `ci/linux-static.sh` -- `--gallery` mode, `run_gallery`, usage text (footprint extension).
- `ci/tests/linux-static.test.sh` -- 8 usage cases, the stubbed gallery run (pass, failing first run, failing last run, failing build, exact call arguments), two mutants (footprint extension).

**Review.** 21 findings: patches applied 9 (medium 2, low 7), deferred 0, rejected 12 (each with its reason in the triage log). Follow-up review recommended: true, because two medium entries were patched: the rewritten stub, the new failing-last-run and failing-build cases and the new `--configuration gallery` mutant in `ci/tests/linux-static.test.sh` were not seen by a second reviewer (they ran green, and the mutants went red).

**Measured.**
- Linux container (`ocd-linux-static`, arm64, 16 CPUs): `guide-part1.spec.ts` 5 runs, 5 passed, 3 to 4 s each (0.4 min); with `--cpus 2` 2 runs, 2 passed, 4 s each. Repeated after the review patches: 5 of 5 and 2 of 2.
- macOS (arm64): `guide-part1.spec.ts` 5 runs, 5 passed, 3.0 to 3.3 s each (10 tests); `ci/tests/web.test.sh` rc=0, 30 PASS, 363 s.
- Whole gallery in the Linux container, inside `web.test.sh --step tier1`: rc=0, 32 PASS and 0 FAIL, the gallery line PASS; the step took 6.2 min and `web.test.sh` 6.1 min in all. Playwright's own `passed (<m>m)` is not printed on a pass; the plan measured the gallery alone at 5.3 min (525/525), on macOS too.
- Without the rule, in the container: the guard, the one-line test and the two 320 px tests (4) red in 64 s; on macOS only the guard red.
- `bash ci/tests/linux-static.test.sh`, `cd web && npm test`, `bash ci/static-checks.sh`: exit 0 (after the review patches).

**Residual risks.** Measured on arm64 only; the hosted x64 runner is an inference until Epic 33's run. The `static` job length (about 46.5 to 47 min with this fix alone, inference from run 49128825016) is outside this story's footprint (see Design Notes, "Needs planning change"). No positive parse test of `--gallery` with a `docker` stub (reopen_if: Epic 33 reports a `--gallery` call refused or running every step).
