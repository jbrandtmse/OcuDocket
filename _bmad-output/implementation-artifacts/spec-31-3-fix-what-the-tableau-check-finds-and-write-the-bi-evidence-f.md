---
title: 'Story 31.3: Fix what the Tableau check finds, and write the BI evidence for the README (part 2: the README part)'
type: 'bugfix'
created: '2026-12-09'
status: 'done'
baseline_revision: 'd5d3c9444b0f75e5733053adf71dbc65e455c167'
baseline_commit: 'd5d3c9444b0f75e5733053adf71dbc65e455c167'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-31-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      The workbook's Supplier control is a fixed list of six names, so a supplier added to the data later does not appear in it.
    evidence: |-
      bi/tableau/OcuDocket.twb parameter Supplier is param-domain-type list with six members; the README part says only "Pick a supplier in the Supplier control". Pre-existing in the workbook (part 1), not changed here.
    location: >-
      bi/tableau/OcuDocket.twb:27-36
    severity: low
  - summary: >-
      The part says to change the port in the connection of each data source; the workbook stores the port in both the jdbcurl and a port attribute, and which field Tableau honors was not checked.
    evidence: |-
      Unverified (maybe-false, if true medium). The Planner's check (U-171) set the port in both data sources, but the finding is that the wording does not name the field. A second Tableau check, or the Planner's note on which field the connection dialog shows, would settle it.
    location: >-
      docs/readme/16-tableau.md (the paragraph that opens the workbook)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Story 31.3 part 1 (the fault fix for inbox U-169; workbook commit 4f2b4efa, story commit cdf2cf63, its full spec in git at cdf2cf63) is done. The Contest Planner's second check (inbox U-171, Tableau Desktop 2026.3, 2026-12-09) answered "works": the workbook at 4f2b4efa loaded with no schema or field error and connected after the password was entered; on open (Golden Oven Bakery) and after picking North Pole Confections both tables re-queried with the picked name and showed the rows a direct JDBC count gives. DW-534 is closed on that evidence. What is left of the story is its second and third acceptance criteria: the epic's own `docs/readme/` BI part, for Story 30.1 to assemble, and tearing down the stack kept for the check.

**Approach:** Add one README part, `docs/readme/*tableau*.md` (the footprint's name; it sorts after `15-superset.md`, e.g. `16-tableau.md`), in the plain voice of the other parts, and a structural test for it beside the Tableau file checks (`ci/tests/tableau*`). No product code changes: the workbook, the views, the account and the installer stay exactly as committed. The kept stack's tear-down is the lead's step at the story's end, not a task of this spec.

## Boundaries & Constraints

**Always:**
- The part says, for a reviewer with a local install and Tableau Desktop:
  - the three read-only views by name (`OcuDocket_BI_Tableau.Suppliers`, `LateShipments`, `OrdersAtStake`) and what each holds, and that the workbook's two tables read `LateShipments` and `OrdersAtStake` (the workbook does not read the Suppliers view: never write that it does, DW-538);
  - the workbook's path, `bi/tableau/OcuDocket.twb`;
  - how to open it against a local install: put `OCUDOCKET_TABLEAU=1` in `.env` before the first `./install.sh`; the install pins the port (`OCUDOCKET_TABLEAU_PORT`, 1972 or the next free port), publishes it on 127.0.0.1 only, and generates the password of the read-only account `ocudocket_tableau` as `OCUDOCKET_TABLEAU_PASSWORD` in `.env` (never printed); the JDBC driver `intersystems-jdbc-3.10.5.jar` (where a reviewer gets it, and that it goes in Tableau's drivers folder); the URL `jdbc:IRIS://127.0.0.1:<port>/SC`; Tableau's "Other Databases (JDBC)" connection with the `genericjdbc` dialect the workbook holds; the account and where its password is; and that the workbook stores port 1972, so a different pinned port is edited in each data source;
  - in one plain line (owner answer U-170): the workbook has two data sources, so Tableau may ask for the password twice;
  - the decision it helps Sam make: pick a supplier in the Supplier control; the two tables show that supplier's late shipments (shipment, expected and arrival dates, days late) and the sales orders those shipments hold up; decide whom to call.
- Owner-fixed and U-168/U-170 wording stands: the dashboard title "Late shipments and the sales orders they hold up", the worksheet names "Late shipments" and "Sales orders at stake", the control "Supplier", the default pick Golden Oven Bakery.
- US spelling; the UX vocabulary rules; the README conventions `ci/static-checks.sh` and `ci/readme.py` enforce (no absolute machine path, which rules out a `C:\` or `/Users/` path; every fenced sh block needs a `<!-- ci-run: ... -->` marker that a test runs, so prefer inline code; every figure behind an `<!-- expected: ... -->` marker that `ci/readme.py` resolves).
- A test (Rule 19: each check with a demonstrated mutation) pins what the part must say and must not say.

**Never:**
- Write a figure (a row count, a percentage, a date figure) that is not behind an `expected/` marker that resolves; prefer no figures at all.
- Store a screenshot or a clip: the Planner handed over none (window capture failed), and only those the Planner hands over are stored.
- Name any other contest entry or entrant; call the Superset service, or anything, "the BI bonus"; claim more than the workbook does.
- Write a password, a host other than 127.0.0.1 or localhost, a machine path, a user name, or anything from the Planner's check folder.
- Change `bi/tableau/OcuDocket.twb`, the view classes, `TableauReaderRole.cls`, `install.sh`, `.env.example`, `docker-compose.yml`, `bi/tableau/compose.yml`, any Superset (Story 8.5) file, `docs/readme/15-superset.md`, or any contended path. The AD-17 install.sh sentence about the Tableau opt-in is an open owner question (the orchestrator's decision sheet), not this story's.
- Touch the kept stack `ocd-epic-31-planner` or the unattended state folder.

</intent-contract>


## I/O & Edge-Case Matrix

The surface is `ci/tests/tableau-files.test.sh`'s new README section, run on the repository's part.

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| 1 The part as written | `docs/readme/16-tableau.md` with claims C1-C9 | one PASS line per check, no FAIL | -- |
| 2 Part missing | no `docs/readme/16-tableau.md` | FAIL naming the path | the other sections still run |
| 3 A fact drifts from its source | the part's jar, account, password variable, default port, dialect, dashboard, sheet, control or default-pick name differs from the value read out of `tableau.sh`, `TableauReaderRole.cls`, `bi/tableau/compose.yml` or `OcuDocket.twb` | FAIL naming the fact | -- |
| 4 A figure is written | a digit outside the allowed tokens (e.g. "106 late shipments", "1973") | FAIL naming the digits found | -- |
| 5 The workbook said to read Suppliers (DW-538) | `Suppliers` appears more than once in the part | FAIL | -- |
| 6 Forbidden text | "bonus" (any case), "Superset", a fenced block, a host other than 127.0.0.1 in a URL, `PASSWORD=`, or a word of the vocabulary list | FAIL naming it | -- |

## Code Map

- `docs/readme/16-tableau.md` -- NEW, the part. Sorts directly after `15-superset.md`; `ci/release-tree.sh` joins `docs/readme/*.md` in C-locale name order (pinned by `ci/tests/release-tree.test.sh`, which pins no part list). Voice and shape: `docs/readme/15-superset.md` (opt-in service, its account, password in `.env` never printed, "on your computer only", "It supports one decision: ...", "The path with no bash ...").
- `ci/tests/tableau-files.test.sh` -- EXTEND (Rule 2) with a `# The README part (Story 31.3).` section before the final `[ "$fails" -eq 0 ]`, and extend the header comment. Reuse what it already holds: `$views`, `$role`, `$override`, the parsed role names (`names`: account `ocudocket_tableau`, variable `OCUDOCKET_TABLEAU_PASSWORD`). Nearest sibling README check: the `# --- the README part ---` section of `ci/tests/superset-report.test.sh` (lines ~305-320: phrase greps, "no number but the port", vocabulary regex `in transit|alert|\bAI\b|colour|behaviour|centre|organis|favour`); follow its shape.
- Facts read from source by the test (never retyped in the test where a source holds them):
  - `ci/install-tier/tableau.sh:38` `jar=/usr/irissys/dev/java/lib/1.8/intersystems-jdbc-3.10.5.jar` (the jar's path inside the image; measured by every `--tableau` run).
  - `bi/tableau/compose.yml` default port: `${OCUDOCKET_TABLEAU_PORT:-1972}` (extract as `install.sh:329` does).
  - `bi/tableau/OcuDocket.twb`: `dialect='genericjdbc'` and `port='1972'` on both connections (lines 43, 182); `<dashboard name='Late shipments and the sales orders they hold up'`; `<worksheet name='Late shipments'>` and `'Sales orders at stake'`; parameter caption `Supplier`, default `&quot;Golden Oven Bakery&quot;` (line 27).
- Read only, for accuracy: `install.sh:39-45, 322-347, 417-422` (pins the port 1972..2071, generates the password once into `.env` and never prints it, prints `  Tableau:  jdbc:IRIS://127.0.0.1:<port>/SC` and the account line at the end); `.env.example:15-22`; `src/OcuDocket/BI/Tableau/*.cls` class docs (what each view holds; LateShipments uses the on-time KPI's lateness); `src/OcuDocket/Ops/TableauReaderRole.cls` (SELECT on the three views only; account made only when the password variable is set, so the no-bash path has none).
- `ci/static-checks.sh` section 5 (lines 131-145, 204): no `/Users/`, `/home/` or drive-letter path; every fenced `sh` block needs a `ci-run` marker; `ci/readme.py check` must pass. `ci/readme.py` fails a number of 3+ significant digits equal to a loaded figure unless marked; `tableau-views.json` is no plug-in's file, so no marker can cite it: the part states no figure.

## Tasks & Acceptance

**Execution:**
- `docs/readme/16-tableau.md` -- write the part: heading `## Tableau`, then short paragraphs in 15-superset's voice stating claims C1-C9 (Design Notes) and nothing else; inline code only, no fenced block, no figure. -- AC 2 of the story.
- `ci/tests/tableau-files.test.sh` -- add the README section: one PASS/FAIL line per group of matrix rows 1-6 (facts present and equal to their sources; the U-170 sentence verbatim; `Suppliers` exactly once; no digit left after deleting the allowed tokens `docker compose cp iris:<jar path> .`, the jar's file name, `jdbc:IRIS://127.0.0.1:<port>/SC`, `127.0.0.1`, `OCUDOCKET_TABLEAU=1`, the default port and `2026.3`; the forbidden-text list). Update the header comment to list what the section pins. Print nothing from `.env`. -- the falsifiable gate for the part.

**Acceptance Criteria:**
- Given `docs/readme/16-tableau.md`, when `bash ci/tests/tableau-files.test.sh` runs, then the README section passes: the part names the three views, the workbook path, `OCUDOCKET_TABLEAU=1`, `OCUDOCKET_TABLEAU_PORT`, the read-only account and its password variable, the jar and its copy command, `~/Library/Tableau/Drivers`, the URL, "Other Databases (JDBC)", `genericjdbc`, the default port, the U-170 sentence, the dashboard, sheet and control names and the default pick, each equal to the value its source file holds.
- Given the same part, when a figure, "bonus", "Superset", a second `Suppliers`, a fenced block or a non-127.0.0.1 URL is added, then the section FAILs naming it.
- Given the repository with the part, when `python3 -I ci/readme.py check` and `bash ci/static-checks.sh` run, then both pass (no unmarked reference figure, no machine path, no unmarked fenced block).
- Integration (Rules 1-2): given `ci/release-tree.sh`'s name order, when Story 30.1 assembles the README, then the `## Tableau` part follows `## Superset` (`docs/readme/` sorted: `15-superset.md` then `16-tableau.md`), and `bash ci/tests/release-tree.test.sh` still passes with the part among the repository's parts.
- Given this story's change, when it ends, then outside `_bmad-output/` the diff since `baseline_commit` touches only `docs/readme/16-tableau.md` and `ci/tests/tableau-files.test.sh` (the protected files of the Never list are byte-identical).

### Review Findings

Code review of part 2 (2026-12-10, first review of the README part; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 3 decision-needed (resolved), 7 patch (applied), 16 rejected.

- [x] [Review][Decision] Turning Tableau on after the first install publishes the port and prints the account line, but makes no account, and the part does not say so [docs/readme/16-tableau.md:7; install.sh:43-44, 422] — resolved: the same root cause as DW-188 (a reader account is made only on a new volume; `TableauReaderRole` inherits it from `BiReaderRole`): occurrence appended to DW-188, whose routed fix (make the account when the reader is first turned on over a kept volume, or refuse with a plain line) covers it. A README line would be new public text beyond C1-C9 (veto window).
- [x] [Review][Decision] The two Access Denied messages Tableau showed before the password prompt (U-171) are not mentioned [docs/readme/16-tableau.md:11] — resolved: low; new public text beyond C1-C9 and the owner's one plain line (U-170): DW-546 `wontfix-accepted` with `reopen_if`.
- [x] [Review][Decision] No screenshot of the workbook opened and filtered is stored or tracked (the story's user statement) — resolved: closable only by a person: DW-545 `decision-pending` `note=human=` (the Planner hands one over, or the owner rules none is needed).
- [x] [Review][Patch] DW-544: the part did not name the field to edit, and put the port step after the sign-in [docs/readme/16-tableau.md:11] — now "edit the connection of each of its two data sources and change the port in its URL", before "Sign in", and the address is written out instead of "that address". Evidence: Tableau Desktop's help page for "Other Databases (JDBC)" lists URL, dialect, user name, password and an optional properties file, with the port inside the URL and no port field (not run here: inference); `test_tableau_workbook.py:491` pins the `port` attribute equal to the URL's port; U-171: the Planner set the port in both data sources and the workbook connected. A `port field` fact pins the wording. DW-544 `resolved-by` this story.
- [x] [Review][Patch] The test typed the URL and the opt-in line instead of reading them from their source (AC 1, P5) [ci/tests/tableau-files.test.sh:150-152] — both are now read from `install.sh` (the printed `Tableau:` address with `<port>`, and the `env_value OCUDOCKET_TABLEAU` test).
- [x] [Review][Patch] The assembly check required `## Reset` after the part (any part numbered 17-19 would turn it red) and checked only that Superset came somewhere before it [ci/tests/tableau-files.test.sh:240-273] — now the whole Superset part and one blank line directly before, one blank line or the end of the file directly after; line counts by `awk` (a part with no trailing newline counts right).
- [x] [Review][Patch] "It is off by default" had the workbook as its subject [docs/readme/16-tableau.md:3] — "The port and the account it uses are off by default." (C1, unchanged in meaning).
- [x] [Review][Patch] The source FAIL named only the jar, port, dialect and stored port [ci/tests/tableau-files.test.sh:159] — it names every source value now (no secret among them).
- [x] [Review][Patch] "Superset" and "PASSWORD=" matched only in that case [ci/tests/tableau-files.test.sh:224,226] — `-i`.
- [x] [Review][Patch] The header said "none of the words the UX vocabulary rules out", the regex held a few [ci/tests/tableau-files.test.sh:229-230] — UX-DR149's banned words added; "dashboard" stays allowed (it names the workbook's own dashboard, C8).

The late-rule clause (the lead's question) is exactly true and was not changed: `LateShipments.cls` lists a delivered shipment with no or an empty `requestedTimeOfArrival` as late, with `ExpectedDate` and `DaysLate` empty (pinned in `TableauViewsTest`, `ZZ-SH-NULLREQ=none`), and the on-time KPI's `OcuDocket.BI.OnTime.Timeliness` returns Late for it (the Python engine's `on_time_share` raises on one; the supplied data has none). C2 above does not yet list the clause (acceptance-auditor); that spec edit is the lead's.

Rejected:
- low: "run on its own" is unclear - it is the lead-ruled qualifier that makes C4 exactly true; naming the `.env` case would be a new claim.
- false: a default pick holding an XML entity reads empty - the source row then FAILs loudly; the pick is owner-fixed.
- low: no SKIP line when git is missing (four layers) - git is present wherever the repository is; the fix adds a branch.
- low: the release-tree output is discarded on a FAIL - diagnostic only; running the script shows the reason.
- false: AC 5 has no pinning test, and its command names the old baseline - no test pins a later diff; both baselines give the same result outside `_bmad-output/`; the fix edits the spec.
- false: AC 3's `readme.py check` cannot fail here - recorded in its mutation line; the digit rule carries the figure check.
- low: a python3 failure leaves the digit row empty and PASS - python3 is a stated need and the part is UTF-8; the fix adds a guard.
- false: an empty port interleaves spaces in the digit row - the source row FAILs first, naming `port=`.
- false: the URL's port may differ from the `port` attribute - `test_tableau_workbook.py:490-491` pins both.
- false: the workbook could read Suppliers through custom SQL or another relation - `test_tableau_workbook.py:88-92, 536-547` forbid both.
- false: a third data source keeps "two data sources" green - `test_tableau_workbook.py:524-528` pins exactly three (Parameters and two views).
- low: a caller exporting `GIT_DIR` (a hook) - no hook runs `ci/tests`; the sibling `release-tree.test.sh` uses the same `git -C`.
- low: a late shipment with no requested date holds up no order - the supplied data has none; a line would be a new claim.
- low: `COMPOSE_FILE` or `COMPOSE_PROJECT_NAME` exported in the reader's shell - every `docker compose` line of the README has the same reach.
- false: the late-rule clause was added after the C1-C9 ruling - the lead asked for it to be verified; it is exactly true; C2's wording is a spec edit.
- low: a `localhost` URL passes while AC 2 says a non-127.0.0.1 URL fails - the Never list and the lead allow 127.0.0.1 or localhost; the fix edits the spec.

## Spec Change Log

- 2026-12-10 (lead): re-opened for part 2 on the Planner's answer U-171 ("works"; DW-534 closed by=owner) and U-170 ("keep"). The intent contract now covers the README part (AC 2); AC 3 (the stack tear-down) is the lead's step. Part 1's complete spec is in git at cdf2cf63.

## Review Triage Log

### 2026-12-10 - Review pass
- verdicts: 19 findings - high 0, medium 1, low 9, false 5, maybe-false 4
- findings:
  - `[low]` `[patch]` Blind Hunter 1 and Edge Case Hunter 6 (one cause): the part's late rule omits that a delivered shipment with no requested date also counts as late (LateShipments.cls class doc and ViewQuery) - patched: the sentence now adds "a delivered shipment with no requested delivery date also counts as late, with no expected date and no days late".
  - `[low]` `[reject]` Blind Hunter 2 (the part does not say what "holds up" means for OrdersAtStake, nor why Suppliers is not read) - the intent's list says what each view holds in one clause; a fuller scope sentence would add claims C1-C9 do not make and the lead did not rule on.
  - `[low]` `[defer]` Blind Hunter 3 (the Supplier control is a fixed list of six) - true in the .twb (lines 27-36), pre-existing in part 1's workbook; recorded in `deferred:`.
  - `[maybe-false]` `[defer]` Blind Hunter 4 (port in the URL versus a port field) - needs a Tableau check of which field the connection holds; recorded in `deferred:` as medium (unverified).
  - `[false]` `[reject]` Blind Hunter 5a (nothing asserts the no-bash, read-only or never-printed sentences) - the intent asks the test to pin facts equal to their sources; those sentences are checked by hand against install.sh and the role class (Implementation Results) and are not owner-fixed wording.
  - `[low]` `[reject]` Blind Hunter 5b (2026.3 hard-coded) - the twb's source-build is Tableau's build, not the checked version; the checked version comes from U-171 only.
  - `[low]` `[reject]` Blind Hunter 5c and Edge Case Hunter 3 (a stray figure equal to the port or 2026.3 passes the digit rule) - a fix needs per-phrase token allowances; negligible against the part's short fixed text.
  - `[low]` `[reject]` Blind Hunter 5d and Edge Case Hunter 1 (a host with no scheme passes) - the matrix row says a host in a URL; reject.
  - `[false]` `[reject]` Edge Case Hunter 2 (a URL followed by punctuation is flagged) - the part holds no such URL; the check reports on written text, and a failing check names it.
  - `[low]` `[reject]` Edge Case Hunter 4 (the version and Drivers folder facts are hand-pinned in the test) - same as Blind Hunter 5b; both are owner-stated or Tableau-stated, with no source file.
  - `[low]` `[reject]` Edge Case Hunter 5 (jar= quoted in tableau.sh) - the file is committed and unquoted; a change makes the source line fail loudly through the `bad` source check.
  - `[medium]` `[patch]` Verification Gap 1 (the local-only fact `127.0.0.1` is satisfied by the URL alone) - patched: the fact is now the phrase "on your computer only (127.0.0.1)"; mutation recorded below, red.
  - `[false]` `[reject]` Verification Gap 2 (AC 4 and AC 5 have no pinning test) - AC 4 and AC 5 are pinned by their `(once)` Verification commands (the sort and the diff scope), which are the spec's chosen gate; no test class is named for them in the spec.
  - `[false]` `[reject]` Verification Gap 3 (AC 3's `readme.py check` cannot fail here) - recorded in the spec's mutation line; the digit rule in tableau-files.test.sh is the gate for figures.
  - `[low]` `[patch]` Verification Gap 4 (the "workbook reads" sentence is a retyped literal, DW-538) - patched: a check that the workbook's relations are exactly LateShipments and OrdersAtStake; mutation recorded below, red.
  - `[false]` `[reject]` Verification Gap other findings (a contradicting second statement; Suppliers count is case-sensitive) - the digit rule and the exact-sentence facts cover the stated risks; no named harm.
  - `[maybe-false]` `[reject]` Intent Alignment: the gates `ci/readme.py` and `ci/static-checks.sh` are not called by the test - they are Verification commands and ran green; the audit is descriptive.
  - `[maybe-false]` `[reject]` Intent Alignment: figures 1972, 3.10.5, 2026.3 carry no marker - the intent allows the owner-fixed and install-fixed tokens; ci/readme.py check passes.
  - `[maybe-false]` `[reject]` Intent Alignment: extra statements beyond the intent's list (no-bash path, read-only scope, Windows folder, late rule) - claims C1-C9 as ruled by the lead; checked true.

## Design Notes

**Part 1** (the workbook fix: Code Map, D1-D10, triage, results, mutations) is history: the full spec is in git at cdf2cf63.

**AC 3** (tear down the kept stack `ocd-epic-31-planner`) is the lead's step at the story's end. No task here; no stage touches that stack.

**Governing ADs:** AD-21 (no figure is stated outside `expected/`; the part states none); AD-22 (tier 1, no instance; a test names a state, and pins wording only where the owner fixed it: the U-170 sentence); AD-17 and AD-24 untouched (no installer change; local install only).

**New public text (veto window; every sentence of the part maps to one claim below, and no other claim is made).** Source of each claim in brackets.
- C1. OcuDocket ships a Tableau Desktop workbook, `bi/tableau/OcuDocket.twb`, for a local install; it is off by default. [31.2; `.env.example`]
- C2. OcuDocket defines three read-only SQL views (never written as "the workbook reads three views"): `OcuDocket_BI_Tableau.Suppliers` (each supplier's id and name), `OcuDocket_BI_Tableau.LateShipments` (each late supplier shipment: supplier, shipment, expected date, arrival date, days late; late is the rule behind OcuDocket's on-time share: delivered after its requested delivery date; a delivered shipment with no requested delivery date also counts as late, with no expected date and no days late, as `LateShipments.cls` and `OnTime.Timeliness` have it [AMENDED 2026-12-10 by the lead after code review verified it]) and `OcuDocket_BI_Tableau.OrdersAtStake` (each sales order a late shipment holds up: supplier, sales order, customer, requested ship date). [view class docs; 15-superset's late-rule wording]
- C3. The workbook's two tables read `LateShipments` and `OrdersAtStake`. (Never that it reads `Suppliers`, DW-538.) [D2 of part 1]
- C4. To turn it on, put `OCUDOCKET_TABLEAU=1` in `.env` before the first `./install.sh`. The install pins `OCUDOCKET_TABLEAU_PORT` (1972, or the next free one), opens it on your computer only (127.0.0.1), generates the password of the read-only account `ocudocket_tableau` as `OCUDOCKET_TABLEAU_PASSWORD` in `.env` and never prints it, and prints the URL `jdbc:IRIS://127.0.0.1:<port>/SC` at the end. The account reads only the three views. The path with no bash does not set Tableau up. [`install.sh`; `TableauReaderRole`; 31.1 tests]
- C5. The driver is `intersystems-jdbc-3.10.5.jar`, which ships inside OcuDocket's container: in the repository's folder, `docker compose cp iris:/usr/irissys/dev/java/lib/1.8/intersystems-jdbc-3.10.5.jar .` copies it out; put it in Tableau's Drivers folder (on a Mac, `~/Library/Tableau/Drivers`; Tableau's help names the folder on Windows) before starting Tableau Desktop. [`tableau.sh:38`, measured; `docker compose cp SERVICE:SRC_PATH DEST_PATH`, checked with `--help`]
- C6. Open `bi/tableau/OcuDocket.twb` in Tableau Desktop and sign in as `ocudocket_tableau` with the password from `.env`. The workbook connects through "Other Databases (JDBC)" with that URL and the dialect `genericjdbc`. It stores port 1972: if the install printed another port, change the port in the connection of each of its two data sources. [the .twb; U-171: the Planner set the port in both data sources]
- C7. Verbatim (U-170): "The workbook has two data sources, so Tableau may ask for the password twice."
- C8. The dashboard "Late shipments and the sales orders they hold up" opens on Golden Oven Bakery. Pick a supplier in the Supplier control: the tables "Late shipments" and "Sales orders at stake" show that supplier's late shipments and the sales orders they hold up. It supports one decision: which supplier to call about late deliveries. [U-168 names; U-171: both tables re-queried with the picked name]
- C9. It was checked with Tableau Desktop 2026.3. [U-171]

**Decided in-stage:**
- P1 File `docs/readme/16-tableau.md`, heading `## Tableau` (the lead's suggestion; mirrors `## Superset`; sorts right after it).
- P2 The driver comes from the running container (`docker compose cp`, inline code, no `ci-run` block): no account, exact version, the path the install tier already uses. InterSystems' download is not mentioned. The Windows drivers folder is left to Tableau's help (a drive-letter path fails static check 5).
- P3 No figures (the lead's preference; `tableau-views.json` is no plug-in's file, so `ci/readme.py` would reject its marker). The digit rule in the test enforces it.
- P4 The test extends `ci/tests/tableau-files.test.sh` (Rule 2; sibling shape: `superset-report.test.sh`'s README section). A new `tableau-readme.test.sh` was rejected: the `*-readme.test.sh` siblings exist to run `ci/readme.py` over figure markers on a copied root, and this part has none.
- P5 The test reads each fact from its source file (jar, port, dialect, names) instead of retyping it, so a later change to the source fails the part, not the reverse.
- P6 C9 (the Tableau version) and C4's no-bash sentence are included as plain facts a reviewer needs; both are listed for the lead's veto.

**DW-534:** closed by the owner (U-171); nothing here. **DW-538** (`wontfix-accepted`, reopen_if a README part says the workbook reads the Suppliers view): honored by C3 and matrix row 5. No other ledger entry.

**Rule 1-2 linkage:** Consumed-by: Story 30.1 (assembles `docs/readme/*.md` into the README). Consumes: Story 31.1 (views, account, install lines), Story 31.2/31.3 part 1 (the workbook), `ci/install-tier/tableau.sh` (the jar path).

**Footprint:** `docs/readme/16-tableau.md` (`docs/readme/*tableau*`) and `ci/tests/tableau-files.test.sh` (`ci/tests/tableau*`). No extension. `ci/tests/*.test.sh` is the suite glob (`.github/workflows/ci.yml:42`), so the extended file stays discovered (Rule 8).

**Lead's spec-gate rulings (2026-12-10):** C9 ("checked with Tableau Desktop 2026.3") is kept: the story's own user statement asks for a workbook shown opened and filtered in Tableau Desktop, and U-171 is that check. C4's sentence about the path with no bash is kept only if it is exactly true: before writing it, confirm against `install.sh`, `docker-compose.yml` and the instance's install code that `docker compose up -d` alone neither publishes the Tableau port nor makes the account; if either is not so, drop the sentence and record that under the implementation results.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-31` with `export TMPDIR=<tmp>/claude-501/s/910604696282/scratchpad`; one command per foreground call, `timeout: 600000`. No stack is needed.

**Commands:**
- `(loop)` `bash ci/tests/tableau-files.test.sh` -- expected: no FAIL, the README lines PASS
- `(loop)` `python3 -I ci/readme.py check` -- expected: PASS, no FAIL
- `(once)` `bash ci/static-checks.sh` -- expected: exit 0
- `(once)` `bash ci/tests/readme.test.sh` -- expected: no FAIL
- `(once)` `bash ci/tests/release-tree.test.sh` -- expected: no FAIL
- `(once)` `bash ci/tests/python-unit.test.sh` -- expected: PASS
- `(once)` `ls docs/readme | LC_ALL=C sort | grep -A1 -x 15-superset.md` -- expected: `15-superset.md` then `16-tableau.md`
- `(once)` `git status --short -- . ':(exclude)_bmad-output'; git diff --stat de6b9dd0db33363a78da1732de2026a7b05232df -- . ':(exclude)_bmad-output'` -- expected: only `docs/readme/16-tableau.md` and `ci/tests/tableau-files.test.sh`

**Shared surfaces:** `docs/readme/`'s file set (the assembled README gains a part; `release-tree.test.sh` and `readme.test.sh` read every part and must still pass); `tableau-files.test.sh`'s output lines. Every test added or changed passes on a fresh environment, in either order.

**Manual checks:**
- Record one `mutation:` line per AC: (AC 1) the jar version in the part changed to `3.10.4`, and the U-170 sentence dropped -> README section red; (AC 2) "106 late shipments" added, "BI bonus" added, and "and `Suppliers`" added to the C3 sentence -> red each; (AC 3) an unmarked figure equal to a loaded figure (e.g. `292`) -> `ci/readme.py check` red. Restore each with `cp` from a scratchpad backup or `git checkout --`, then confirm `git status --short` (Rule 22: no `rm` on a computed path).
- Read the finished part against C1-C9: every sentence maps to a claim, US spelling, no hype, nothing presenting OcuDocket as AI.

**Mutations (Rule 19, run 2026-12-10; each applied to a scratchpad-backed-up copy of the part, observed red, restored with `cp`, tree byte-identical):**
- mutation: AC 1, the jar in the part changed to `3.10.4` -> `bash ci/tests/tableau-files.test.sh` FAIL "differs from its sources at: jar" and "holds the digits: 3 10 4"; the owner's sentence dropped -> FAIL "lacks the sentence"; the default pick changed to another supplier -> FAIL "differs ... at: default pick"; the part deleted -> FAIL "docs/readme/16-tableau.md is missing"; the jar's version changed in `ci/install-tier/tableau.sh` (restored with `git checkout --`) -> FAIL "differs ... at: jar copy command".
- mutation: AC 2, "106 late shipments" added -> FAIL "holds the digits: 106"; "the BI bonus" added -> FAIL "holds: bonus"; "`Suppliers`" added to the C3 sentence -> FAIL "differs ... at: workbook reads" and "names Suppliers 2 times"; a fenced block, a URL on another host, `PASSWORD=x`, the word Superset and the word "colour" added -> one FAIL each naming it (`fenced-block`, `host(...)`, `PASSWORD=`, `Superset`, `vocabulary(colour)`).
- mutation: AC 3, "with 292 suppliers" added -> `python3 -I ci/readme.py check` stays PASS on the repository as it is (no step is on, so no reference figure is loaded); on a scratchpad copy of the tree with `release/steps` holding step 1 it is FAIL "the number 292 equals a reference figure and has no expected marker"; restored, PASS.
- mutation: review patches, the phrase "and opens it on your computer only (127.0.0.1)" dropped from the part -> FAIL "differs from its sources at: local only"; the workbook's second LateShipments relation (line 172) pointed at `[Suppliers]` -> FAIL "workbook-relations(LateShipments OrdersAtStake Suppliers )"; both restored from scratchpad copies, `git status` shows no change to bi/.

**QA pass 2 (2026-12-10; each mutation applied over a scratchpad-backed-up file, observed red, restored with `cp`, `git status --short` then shows only the QA test change):**
- test added (QA): `ci/tests/tableau-files.test.sh`, one more section: it assembles the repository's own `docs/readme/*.md` with the real `ci/release-tree.sh` in a temporary repository and checks that `README.md` holds the part once, whole, after `## Superset` and before `## Reset` (the Integration AC; `release-tree.test.sh` pins the sort but no part list).
- mutation: AC 1 (re-run), the jar's version in the part changed to `3.10.4` -> FAIL "differs from its sources at: jar copy command" and "holds the digits: 3 10 4 ...".
- mutation: AC 2 (re-run), "106 late shipments in the BI bonus" added -> FAIL "holds the digits: 106" and "holds: bonus"; `Suppliers` added to the sentence on what the workbook reads -> FAIL "differs ... at: workbook reads" and "names Suppliers 2 times".
- mutation: AC 3, an unmarked fenced `sh` block appended to the part -> `bash ci/static-checks.sh` rc 1, FAIL "fenced block without a ci-run marker: docs/readme/16-tableau.md:15"; restored, rc 0 (`python3 -I ci/readme.py check` PASS; its reference-figure mutation stays as recorded above).
- mutation: Integration AC (release tree order), the part loop in `ci/release-tree.sh` itself changed to reverse name order -> FAIL "the assembled README.md does not hold the Tableau part once, whole, after Superset (superset line '378', tableau line '364', next heading '## Superset')"; restored with `cp` from the scratchpad copy (`git status` shows `ci/release-tree.sh` unchanged).
- mutation: scope AC (diff touches only two files) is a command, not a test; checked: `git diff --stat d5d3c944 -- . ':(exclude)_bmad-output'` lists only `docs/readme/16-tableau.md` and `ci/tests/tableau-files.test.sh`. A test cannot pin the diff of a later commit; no mutation applies.

**Code review of part 2 (2026-12-10; each mutation applied over the patched files, observed red, restored with `cp` from scratchpad copies or `git checkout -- install.sh`; both files `cmp`-identical to the patched copies, `git status --short` shows only the two files):**
- mutation: AC 1 (DW-544 wording), the port sentence put back to "change the port in the connection of each of its two data sources" -> FAIL "differs from its sources at: port field".
- mutation: AC 1 (URL and opt-in read from source), `install.sh`'s printed address `/SC` -> `/OCUDOCKET` -> FAIL "at: url"; the opt-in test on `install.sh:272` `= 1` -> `= 2` -> FAIL "at: opt-in line" and "holds the digits: 1".
- mutation: Integration AC (the rewritten assembly check), a `docs/readme/15-zz.md` part added (sorts between Superset and Tableau) -> FAIL "does not hold the Tableau part once, whole, directly after the Superset part"; a `docs/readme/17-zz.md` part instead -> PASS (no tie to the next part); the part with no trailing newline -> PASS; both added parts removed by literal path.
- mutation: AC 2 (forbidden text), "superset" and "password=x" in lower case added -> FAIL "holds: Superset PASSWORD="; "Please pick an issue." added -> FAIL "vocabulary(Please issue )".
- after the patches (F-14): `bash ci/tests/tableau-files.test.sh` rc 0, 21 PASS, no FAIL; `python3 ci/readme.py check` PASS; `bash ci/static-checks.sh` rc 0; `bash ci/tests/python-unit.test.sh` rc 0, PASS (1109 tests); `bash ci/tests/readme.test.sh` rc 0, no FAIL; `bash ci/tests/release-tree.test.sh` rc 0, no FAIL.

## Implementation Results

- Changed: `docs/readme/16-tableau.md` (new, heading `## Tableau`, claims C1-C9, inline code only, no figure but the port 1972, the jar's version, the opt-in line and Tableau 2026.3, which the test names as allowed tokens) and `ci/tests/tableau-files.test.sh` (header comment extended; one README section with five PASS lines: facts equal to their sources, the owner's sentence, `Suppliers` once, no stray digit, no forbidden text; a missing part is one FAIL and the other sections still run). Nothing else outside `_bmad-output/`.
- C4 no-bash check: the sentence "The path with no bash, run on its own, publishes no port for Tableau and makes no account" is kept, and is exactly true. Checked: `docker-compose.yml` names no 1972 and publishes only the web port; the port is published by `bi/tableau/compose.yml`, which only a `COMPOSE_FILE` line in `.env` selects, and only `install.sh` writes that line; `docker-compose.yml` passes `.env` to the instance (`env_file`), and `OcuDocket.Ops.TableauReaderRole` makes the account only when `OCUDOCKET_TABLEAU_PASSWORD` is not empty, a value only `install.sh` generates; `tableau-files.test.sh` also pins the config rows. The sentence is written as "run on its own" because a `.env` left by an earlier `./install.sh` with `OCUDOCKET_TABLEAU=1` would still select both.
- Verified (from the working directory, `TMPDIR` in the scratchpad): `bash ci/tests/tableau-files.test.sh` no FAIL (the five README lines PASS); `python3 -I ci/readme.py check` PASS; `bash ci/static-checks.sh` rc 0; `bash ci/tests/readme.test.sh` rc 0, no FAIL; `bash ci/tests/release-tree.test.sh` rc 0, no FAIL; `bash ci/tests/python-unit.test.sh` PASS (once, via a log); `ls docs/readme | LC_ALL=C sort` gives `15-superset.md` then `16-tableau.md`.
- Left and risks: the Windows Drivers folder is left to Tableau's help, as decided (P2). The part says the workbook "was checked with Tableau Desktop 2026.3" on the strength of U-171. No screenshot stored (none handed over). The kept stack and the tear-down (AC 3) are untouched, the lead's step.

## Auto Run Result

Status: done
Blocking condition: none

- Summary: added the README part `docs/readme/16-tableau.md` (claims C1-C9) and its structural checks in `ci/tests/tableau-files.test.sh`. The C4 no-bash sentence was verified true and kept. No product file changed; footprint extension: none.
- Files: `docs/readme/16-tableau.md` (the `## Tableau` part, new); `ci/tests/tableau-files.test.sh` (README section: facts equal to their sources, the U-170 sentence, `Suppliers` once, the workbook's relations, no digit outside the allowed tokens, no forbidden text); this spec.
- Review: 19 findings; patches applied 3 (the late rule's no-requested-date case; the local-only phrase as its own fact; the workbook-relations check), deferred 2 (the fixed supplier list; the port field wording), rejected 14 with reasons in the triage log.
- Follow-up review recommended: false (one medium patched).
- Verification after the patches: `bash ci/tests/tableau-files.test.sh` no FAIL; `python3 -I ci/readme.py check` PASS; `bash ci/static-checks.sh` rc 0; `bash ci/tests/readme.test.sh` rc 0; `bash ci/tests/release-tree.test.sh` rc 0; `bash ci/tests/python-unit.test.sh` PASS (1109 tests); `15-superset.md` then `16-tableau.md`; outside `_bmad-output/` only the two files differ from the baseline.
- Residual risks: the port-field wording is unverified; "checked with Tableau Desktop 2026.3" rests on U-171.
