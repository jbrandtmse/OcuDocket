---
title: 'Story 10.2: Keep the decision log, with the copy of each settled decision'
type: 'feature'
created: '2026-12-06'
status: 'done'
baseline_revision: '59a7546fcfd62314c9cffabe120f58e5e652d4d3'
baseline_commit: '59a7546fcfd62314c9cffabe120f58e5e652d4d3'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: >-
      The scope check (ci/tests/log-scope.test.sh) matches the spellings the spec names and can be bypassed by other forms of reaching the log table.
    evidence: |-
      Not matched: an opened entry edited and saved (`%OpenId` then `%Save`), a direct Set or Kill of the data globals `^OcuDocket.Store.DecisionLogD` and `I`, a `$ClassMethod` whose class name is in a variable, a multi-line DELETE, and a command that extends an intermediate class of Flow.Command. No such caller exists today.
    location: >-
      ci/tests/log-scope.test.sh:41-49
    severity: low
  - summary: >-
      A command that writes the log inside its own transaction loses the failure entry when it rolls back; the writer does not check the transaction level.
    evidence: |-
      DecisionLog.Write saves in the caller's transaction. Story 10.5 and the later commands that call it must write a failed or not-put-back entry after their rollback. The counter number is spent either way.
    location: >-
      src/OcuDocket/Store/DecisionLog.cls (Write)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** The product records nothing about who approved, confirmed or changed what, so OcuDocket needs its own decision log. Every action of Epics 10 to 16 must have one place to write an entry, and the API must have one call that reads it. A settled decision must stay readable exactly as it was served when it was approved (FR-23, FR-10, AR-50, AR-55, AR-59, AD-9, AD-13, UX-DR103).

**Approach:**
- Add a new `OcuDocket.Store.DecisionLog` table. Its `Write` method is the table's one writer. A settled decision's copy is built through a new `OcuDocket.Flow.Shape.Copy`.
- Add a new `OcuDocket.Api.Log` area with prefix `log` that serves `GET /v1/log` as `contract/log.json` defines it. This resolves DW-226.
- Add a `log` catalog in `OcuDocket.Text.Log` for the log's sentences.
- No command writes an entry yet. The Approve, Confirm and minimum-days commands of Stories 10.5, 10.6 and 16.2 will be the first callers.

## Boundaries & Constraints

**Always:**
- There is one writer, `DecisionLog.Write`. Only commands running in the change item (classes that extend `OcuDocket.Flow.Command`) and the tests call it. A tier 1 scope check enforces this.
- Every time on an entry comes from `OcuDocket.Core.Clock.Now`. Either the caller passes in the instant it read there, or the writer reads it when none is given.
- A sentence comes from a catalog through `Renderer`, and every figure comes from `Formatter` (AD-15). A clock time never appears inside a sentence.
- The copy comes from the one shape class (AD-28). It holds the decision's figures, options and notes, never its rows. It is never worked out again after it is written.
- The plan's record (such as a pack list) is kept and served byte for byte as JSON. It is never read field by field.
- Over-length text is refused with a stated cause and is never cut. A refused write leaves no entry.
- A restore empties the log (AD-12). Nothing outside the saved copy holds a log entry.
- Tests that write entries run only on throwaway `ci/stack.sh` stacks, never on slot B. A test deletes the entries it wrote by id, or the script restores the stack.
- ObjectScript follows the pre-write checklist, and non-ASCII characters are written as escapes (Rule 14).

**Never:**
- Never edit a contended path: `Flow/Changes.cls`, `Command.cls`, `Feed.cls`, `Outcome.cls`, `Reconcile.cls`, `Reconciler.cls`, `Weather.cls`, `Recompute.cls`, `Api/Feeds*`, `Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**sample*`, `demo/**`, and the decision, feeds and strip paths under `web/src/**`.
- Never edit `contract/`. The record's shape is added later by Epic 22's contract story (AD-28).
- Never add an Approve, Confirm or minimum-days command, the `Decisions` area, or a log view. Those belong to Stories 10.4, 10.5, 10.6, 16.2 and 17.x.
- Never add paging or an Undo, and never call the product.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Decision approved | `Write` gets a result of `done`, a test decision uid in state open, and `chosenOption` naming one of its options. The who is "Demo visitor" and the channel is `screen`. | **Stored copy:** `Shape.Copy` builds a `SettledDecision`. It has no `rows`, its `state` is `settled`, and it carries `chosenOption`, `approvedBy` = who, `channel`, `approvedAt` = the entry's `at`, and `logEntry` = the new id. `Settled(uid)` returns this copy. **Served entry:** `decision` = uid. `byLine` reads "By Demo visitor. Channel: Sam's screen." | `id` `log-NNNN`, status OK |
| Chosen option unknown, or decision missing | `chosenOption` is not among the decision's options, or no record has the uid | Nothing is written | error status, `cause` names it |
| Settings change (channel `API`) | The texts come from `log.setting.*` with days 21 → 14 and stock 53,123 → 70,248 units | The entry is served with `title` "Minimum days", `choice` "Change to 14 days" and `effect` "Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units." `byLine` ends "Channel: API." and `decision` is null. | none |
| Job confirmed (channel `mcp`) | The texts are given and there is no decision | `byLine` ends "Channel: MCP server." and `decision` is null | none |
| Failed, nothing changed | The result is `failed`. A decision uid may be given. | No copy is kept. The entry is served with `result` `not-done`, `effect` "The action failed. Nothing was changed.", `figures` [] and `decision` null. | none |
| Failed, not put back | The result is `not-put-back`, and changes are stopped | It is written while changes are stopped. It is served with `result` `not-done` and `effect` "The action failed and could not be put back." | none |
| Record attached | `record` is a test-only nested object with strings, integers, booleans, null and arrays | `Settled(uid)` and the log call both return it under `record`, with the same JSON text. An entry with no record has no `record` key. | A record that is not an object is refused |
| Invalid entry | An unknown result or channel, an empty who, title, choice or effect, a malformed `at`, malformed figures, or text over its length | Nothing is written | error status with cause |
| Error partway (AD-7) | `Shape.Copy` fails or the save fails after a number was taken | No entry is written. An id number may be skipped. | error status |
| Order and paging | Three entries are written in the same second, and the log is otherwise empty | The log call serves all of them, newest first (by number, descending). An empty log serves `data` []. | none |
| Step 2a off | `^OcuDocket.Config("steps")` = "0" | `/v1/log` is not-found, and `log` is not a feature | not-found |
| No sign-in, then a restore | The log call is made with no credentials, and then after `ci/stack.sh restore` | The call without credentials gets a bare 401 with an empty body. After the restore, the log serves `data` []. | 401 |
| Repeated install | The class is loaded or compiled again over existing entries | The entries are kept. No installer step names the table. | none |

</intent-contract>

## Code Map

- `contract/log.json`: READ ONLY. It defines `GET /v1/log` with `listLogEntries`.
  - `LogEntry` has `additionalProperties: false`. Its required fields, in order, are `id`, `at`, `asOf`, `asOfText`, `result` (enum `done` or `not-done`), `title`, `choice`, `effect`, `figures` (`EffectLine[]`), `byLine` and `decision` (a uid or null).
  - It answers 401 with the bare `Unauthorized`.
  - The example ids look like `log-0006`. In the example, a failed entry has the failure sentence as `effect`, `figures` [] and `decision` null.
- `contract/decisions.json`: READ ONLY. `SettledDecision` (around L957) is `OpenDecision` without `rows`, plus `chosenOption`, `approvedBy`, `channel` (`screen`, `mcp` or `API`), `approvedAt` and `logEntry`. `EffectLine` is `{name, before: Figure, after: Figure}`.
- `src/OcuDocket/Api/Area.cls`:
  - `Resolve` L56 maps one `Prefix` per class, so `/v1/log` needs its own class (DW-226).
  - `Reply` L39 writes the envelope.
  - `Prefixes` L48 gives the features.
- `src/OcuDocket/Api/Lots.cls` L1-35 is the pattern for an area class: `Prefix`, `Step`, `UrlMap` and `Reply`.
- `src/OcuDocket/Flow/Shape.cls` is not contended.
  - `Item` L268, `ItemOf` L295 and `ReadRow` L233 (private).
  - `DecisionOf` L384 already shapes the `settled` state from the extras `{chosenOption, approvedBy, channel, approvedAt, logEntry}`. `Copy` reuses it by shaping the row with `state` set to `settled`.
  - The class doc (L1-60) must name `Copy`.
- `src/OcuDocket/Store/Journal.cls` and `Store/Press.cls`: the `%Persistent` pattern, with a stream property for JSON and the `$Increment(^OcuDocket.Store.JournalRun)` counter.
  - `Press.Who` holds the full name, else the account name (AD-16).
  - `Press.Channel` holds `screen`, `mcp` or `API`.
  - `Press.LogEntry` (MAXLEN 128) is filled by Story 10.5.
- `src/OcuDocket/Core/Clock.cls` `Now`: the one clock read. `ci/clock.py` bans any other.
- `src/OcuDocket/Core/Context.cls`: `AsOf`.
- `src/OcuDocket/Text/Formatter.cls`: `Date` L80 ("Friday, December 11, 2026"), `Count` L38 and `Change` L95 (the arrow is U+2192).
- `src/OcuDocket/Text/Renderer.cls`: `Render` L8.
- `src/OcuDocket/Text/Items.cls`: the pattern for a step 2a catalog. `ci/catalogs.py check` requires keys of the form `<prefix>.<thing>.<part>`, no clock time, no banned words and a unique prefix.
- `src/OcuDocket/Flow/Executor.cls`: `Apply(plan, at, .result, .cause)`. Its results are `done`, `failed`, `not-put-back` and `refused`. The log takes the first three, and `refused` is not logged.
- `python/ocudocket/items.py` `check_plan` L475: the plan's `logRecord` is a non-empty object of plain data, or None.
- `src/OcuDocket/Test/Flow/ShapeTest.cls` has the helpers to reuse: `WriteDecision` L230, `DecisionUid`, `Context` L218 and `Clean` L138. It uses the fixture `Test/Product/CandidateKpiFixture.cls` (`Attach`, `Detach`, `DecisionItem`, `RecordItem`). The steps it switches on are "0 1 2a".
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls`: the pattern for saving and restoring the step list, and for `Capture.Dispatch(path, "GET", .status, .type)`.
- `ci/tier2/step-one.test.sh` and `executor.test.sh`: the patterns for a session, the 401 check with curl, saving and restoring steps, and `ci/stack.sh restore` in a trap.
- `ci/contract.py`: `validate contract/log.json listLogEntries 200 <file>` and `validate-schema contract/decisions.json SettledDecision <file>`.
- `ci/tests/executor-scope.test.sh`: the pattern for a hermetic scope pin with mutants.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Flow/Shape.cls`: add `Copy(uid As %String, context As OcuDocket.Core.Context, settled As %DynamicObject, Output copy As %DynamicObject) As %Status`.
  - It reads the `OcuCandidate` row the way `Item` does, and requires group `kinds` and state `open` or `settled`. Otherwise it refuses with not-found, or with internal and the text.
  - It shapes the row with `state` set to `settled` through `ItemOf`.
  - It refuses a `chosenOption` that is not one of the item's option ids.
  - Update the class doc to describe `Copy`.
- `src/OcuDocket/Text/Log.cls` (new catalog, `Prefix` `log`, `Step` `2a`). Its keys:

  | Key | Text |
  | --- | --- |
  | `log.by.screen` | "By {who}. Channel: Sam's screen." |
  | `log.by.mcp` | "By {who}. Channel: MCP server." |
  | `log.by.api` | "By {who}. Channel: API." |
  | `log.result.done` | "Done" |
  | `log.result.not-done` | "Not done" |
  | `log.failed.nothing-changed` | "The action failed. Nothing was changed." |
  | `log.failed.not-put-back` | "The action failed and could not be put back." |
  | `log.setting.title` | "Minimum days" |
  | `log.setting.choice` | "Change to {days} days" |
  | `log.setting.effect` | "Minimum days: {days}. Shippable stock: {stock}." |

  The parameters `days` and `stock` are `Formatter.Change` pairs, so the arrow comes from `Formatter.Change` (`$Char(8594)`). No catalog text holds a literal non-ASCII byte (`ci/catalogs.py` and Rule 14).
- `src/OcuDocket/Store/DecisionLog.cls` (new, `%Persistent`, SQL table `OcuDocket_Store.DecisionLog`):
  - **Properties:**
    - `Number`, with a unique index.
    - `At`, `AsOf`, `Who` (128), `Channel`, `Result`.
    - `Title` (1024), `Choice` (1024), `Effect` (4096).
    - `Figures`, `Copy` and `Record` as JSON character streams.
    - `Decision` (256), with an index.
  - **`Write(entry As %DynamicObject, context As OcuDocket.Core.Context, Output id As %String, Output cause As %String) As %Status`:**
    - **Entry keys:** `at` (optional), `who`, `channel` (`screen`, `mcp` or `API`), `title`, `choice`, `effect`, `figures`, `result` (`done`, `failed` or `not-put-back`), `decision` and `chosenOption` (optional), and `record` (optional object).
    - Validate every field before any write. The as-of date comes from `context.AsOf`.
    - Take `Number` from `$Increment(^OcuDocket.Store.DecisionLogNumber)`. The id is `log-` followed by the number, zero-padded to 4 digits.
    - **Copy:** when the result is `done` and `decision` is given, build the copy with `Shape.Copy`, using the extras and the new id. Keep `Decision` = uid.
    - Save once. On any error, nothing is kept.
    - It does not refuse while changes are stopped.
  - **`Entries() As %DynamicArray`:** every entry as stored, newest first by `Number` descending. Each holds `id`, `at`, `asOf`, `who`, `channel`, `title`, `choice`, `effect`, `figures`, `result` and `decision`, plus `record` only when there is one.
  - **`Settled(uid As %String, Output copy, Output record, Output id) As %Boolean`:** the newest entry that has a copy for the uid. Story 10.4 consumes it.
- `src/OcuDocket/Api/Log.cls` (new): extends `OcuDocket.Api.Area`, with `Prefix` `log` and `Step` `2a`. Its `UrlMap` routes `GET /` to the list. This addresses DW-226.
  - Each entry of `DecisionLog.Entries()` becomes a `LogEntry` with keys in the contract's order:
    - `asOfText` is `Formatter.Date(asOf)`.
    - `result` is `done`, or `not-done` for both `failed` and `not-put-back`.
    - For `not-done`, `effect` is the matching `log.failed.*` sentence, `figures` is [] and `decision` is null.
    - `byLine` is `Render("log.by.<screen|mcp|api>", {who})`.
    - `record` is included only when the entry has one, as stored.
  - It replies with `Reply` and does no paging.
- `src/OcuDocket/Test/Store/DecisionLogTest.cls` (new, tier 2, stack only, header "STACK ONLY"). It covers the writer and store rows of the matrix:
  - A decision copy, using the `ShapeTest` helpers and fixture. The copy has no `rows`, the extras are equal, and `logEntry` = id.
  - An unknown option and a missing decision.
  - Each failed form.
  - The record round trip, by JSON text equality.
  - Each invalid field.
  - The same-second order by number.
  - `at` read from `Clock.Now` when it is empty.
  - Writing while changes are stopped (`^OcuDocket.State` saved and merged back).
  - It deletes its own entries by id and cleans its candidate records.
  - `ClassMethod Sample() As %DynamicObject` is not a test. It writes one entry of each kind (decision with a copy and a record, settings from the catalog, `mcp` job, failed, not-put-back), cleans the fixture's candidates, and answers `{ids, copy, record}` for the tier 2 script.
- `src/OcuDocket/Test/Flow/ShapeTest.cls`: add tests of `Copy`:
  - An open decision becomes a settled copy that is equal to `Item` of the same record in state settled.
  - An unknown option, a job or a failed decision, and an unknown uid are each refused.
- `src/OcuDocket/Test/Api/LogAreaTest.cls` (new, tier 2):
  - With steps "0 1 2a", `Resolve("/v1/log")` gives `OcuDocket.Api.Log` and `log` is a feature. With "0", the path is unresolved and `log` is not a feature.
  - Through `Capture.Dispatch`, the envelope's `data` holds the `Sample` entries newest first with the exact `byLine`, failure and settings strings.
  - The step list is restored after each test.
- `ci/tier2/log.test.sh` (new, modeled on `step-one.test.sh` and `executor.test.sh`). It saves the steps and restores the stack in a trap.
  1. Switch on "0 1 2a". With no credentials, `/v1/log` answers 401 with an empty body.
  2. Signed in, the log answers 200, `data` is [], and the answer validates against `listLogEntries`.
  3. In a session, `DecisionLogTest.Sample()` writes the entries.
  4. Signed in, `data` holds them newest first. The answer, with `record` removed from the one entry that has it, validates against `listLogEntries`. That entry's `record` JSON equals the sample's. The copy validates against `SettledDecision`.
  5. Run `ci/stack.sh restore`, wait for the status call, and read the log again: `data` is [] and the call without credentials is still 401.
- `ci/tests/log-scope.test.sh` (new, tier 1 hermetic, with mutants). It pins three rules:
  - `DecisionLog).Write(` appears only in `Store/DecisionLog.cls`, in classes whose `Class` line extends `OcuDocket.Flow.Command`, and under `Test/`.
  - SQL writes to `OcuDocket_Store.DecisionLog`, `%New`, `%DeleteId` and `%KillExtent` on the class, and the counter global appear only in the class and under `Test/`.
  - No `Ops` or installer file names the class.

**Acceptance Criteria:**
- Given `OcuDocket.Store`, when this story merges, then the decision log table holds every field AC 1 lists, as the Execution tasks above define them. `Store.DecisionLog.Write` is its only writer, and `ci/tests/log-scope.test.sh` passes with each mutant red (AD-13).
- Given a settled decision, when its entry is written, then `Settled(uid)` returns the copy as `Shape` serves the decision. The copy has no rows, the chosen option is marked, and `logEntry` is the entry's id. It validates against `SettledDecision` (AD-9, AD-28).
- Given a record attached to an entry, when it is read through the log call and with its settled decision, then it is returned with its JSON text unchanged under `record`, and the log store never reads its fields (tier 2, test-only record).
- Integration: given entries written through the writer by a tier 2 test, when a signed-in caller reads `GET /ocudocket/api/v1/log`, then `OcuDocket.Api.Log` serves every entry newest first in the envelope with no paging. The answer validates against `contract/log.json`, and `byLine`, the failure sentences and the settings strings are exactly the catalog's. `log` is a feature with step 2a on (AD-14, AD-15, AD-16; DW-226).
- Given those entries, when the stack is restored, then the log serves `data` [], and a call without a sign-in gets the platform's bare 401 (AD-12, AD-16).

### Review Findings

Code review 2026-12-06 (cr-1, full mode, the four layers): 41 raw findings, 13 entries after grouping (2 high, 5 medium, 6 low), 16 rows rejected. All 9 patches are applied and verified. Footprint extension from a review patch: `src/OcuDocket/Text/Renderer.cls` (not contended) gains `HoldsClockTime`, and `IsInstant` becomes public so that the log's writer reuses both checks instead of copying them.

- [x] [Review][Patch] HIGH: `log.test.sh` needs an empty log but does not start from a restore; `ci/tier.sh` runs every class and then every script on one stack with no restore, so the empty log depends on other tests' cleanup and on `executor.test.sh` sorting first (AD-22: "A test file that needs a clean state starts from a restore"; Rule 19 hermeticity). The build-auto triage's reason for rejecting it ("the tier restores the stack") was wrong [ci/tier2/log.test.sh:110]
- [x] [Review][Patch] HIGH: the tests pin the by-line, failure and settings sentences word for word, though only "Demo visitor" is marked Fixed in EXPERIENCE (AD-22: "A test names a state, not its sentence, except for wording marked Fixed"; Catalogs convention); compare with `Renderer.Render` of the `log.*` keys, which is AC 4's "exactly the catalog's" [src/OcuDocket/Test/Api/LogAreaTest.cls:90; ci/tier2/log.test.sh:187]
- [x] [Review][Patch] MED: `DecisionLog.Invalid` copies the Renderer's private clock-time rule and `IsInstant` (Rule 2, no stated reason); if the Renderer's rule changes, a `who` the writer accepts fails the whole log call again [src/OcuDocket/Store/DecisionLog.cls:215,244]
- [x] [Review][Patch] MED: the served `decision`, `at` and `asOf` are never compared with what was written (type or truthiness only); a `Shown` that served the wrong uid or a read-time instant stays green [src/OcuDocket/Test/Api/LogAreaTest.cls:113; ci/tier2/log.test.sh:195]
- [x] [Review][Patch] MED: AD-9 "never worked out again" has no test: every `Settled` read happens while the decision's record is unchanged, so a `Settled` that rebuilt the copy from the live record passes [src/OcuDocket/Test/Store/DecisionLogTest.cls:124]
- [x] [Review][Patch] MED: the record round trips compare the stored record with itself (`Sample` returns `Settled`'s record) or with the same object passed to `Write` (by reference), so a key dropped in place at the write stays green, and the planned-mutation table's claim that `log.test.sh` goes red for it cannot hold [src/OcuDocket/Test/Store/DecisionLogTest.cls:229; src/OcuDocket/Test/Store/DecisionLogTest.cls:468]
- [x] [Review][Patch] LOW: `IsLine` and `IsFigure` accept extra keys, which `EffectLine` and `Figure` forbid (`additionalProperties: false`), so one such entry makes `/v1/log` fail `listLogEntries` [src/OcuDocket/Store/DecisionLog.cls:261]
- [x] [Review][Patch] LOW: `Shape.Copy` answers invalid-request with the text "has no option ." for extras with no `chosenOption`; its doc says extras that miss a key are internal [src/OcuDocket/Flow/Shape.cls:329]
- [x] [Review][Patch] LOW: the Shape class doc now says `Copy` serves a warning [src/OcuDocket/Flow/Shape.cls:3]
- [x] [Review][Defer] MED: a done action whose entry `Write` refuses after `Executor.Apply` is left with no log entry; the writer offers no check before the plan runs [src/OcuDocket/Store/DecisionLog.cls:94] — deferred: DW-347, routed to 10-5 (Approve checks the entry and the copy before Apply, or logs a failed entry)
- [x] [Review][Defer] LOW: `Entries` and `Settled` walk every number and never read `DecisionIndex` [src/OcuDocket/Store/DecisionLog.cls:142] — deferred: DW-348, wontfix-accepted (reopen_if a log or decisions call takes over 1 s with the demo's entries)
- [x] [Review][Defer] LOW: a not-done entry still serves the plan's `record` [src/OcuDocket/Api/Log.cls:64] — deferred: DW-349, by-design (the spec serves `record` whenever an entry has one; 10.5 decides whether a failed press passes one)
- [x] [Review][Defer] LOW: more ways around the scope check: `NumberIndexDelete`, `TRUNCATE TABLE`, `iris.cls(...).Write`, `..Write` in a subclass, a counter spelling that shares its first 31 characters (IRIS keeps 31 characters of a global name; the counter's name has 33), and no mutant for UPDATE, DELETE, `%DeleteExtent` or `$ZObjClassMethod` [ci/tests/log-scope.test.sh:41] — deferred: occurrence on DW-343 (wontfix-accepted)

**Rejected**
- `low`: `Write` drops `Shape.Copy`'s error code (blind-hunter, edge-case). The cause names the option. A coded status after `Executor.Apply` would read as "refused" under `Flow.Command`'s contract, which is wrong for an applied plan.
- `low`: a second done entry for a settled decision replaces its copy (blind-hunter). AD-9 refuses an Approve unless the head is open, and each decision is raised once between resets.
- `low`: `decision` or `chosenOption` sent as JSON null is refused, and an unknown channel is refused, not logged as API (acceptance, edge-case). The refusal names the field. The matrix refuses an unknown channel, and the press helper maps channels to API (AD-16).
- `low`: `title`, `choice` and `effect` are not checked for a clock time (acceptance, edge-case). They come through the Renderer, which refuses one, from catalogs `ci/catalogs.py` lints.
- `low`: AC 4's settings sentence with the matrix's numbers is never rendered (acceptance). This is the documented deviation in Design Notes 2 (l).
- `low`: the number is taken before the decision and option are checked (acceptance). The matrix row "Error partway" allows a skipped number, and the copy needs the id.
- `low`: `record` is served outside `LogEntry` (edge-case). It is ruled by decision (h).
- `low`: whitespace-only text (edge-case). Callers pass rendered sentences and account names.
- `low`: the empty-log test's kill window loses a concurrent write (edge-case). It runs only on a throwaway stack, and no command writes the log yet.
- `low`: `Write`'s save-failure branch is untested (verification-gap). Checked input cannot reach it; the `Shape.Copy` failure half is pinned.
- `low`: the recompile check cannot fail (verification-gap). The matrix row defines a repeated install as "compiled again", which is what the check does.
- `low`: the gap test assumes no leftover entries for its uid (verification-gap). That only happens after an aborted run on the same throwaway stack.
- `low`: AC 5's bare-401 clause has no `mutation:` line (verification-gap). Rule 19 asks for one demonstrated mutation per AC, and AC 5 has the restore mutation.

## Spec Change Log

- 2026-12-06 (lead, spec gate): Rule 5 tier-1 amendment applied to Story 10.2's AC 4 in epics.md (the `Log` area, prefix `log`; DW-226), and the spine's API areas block split into `decisions` (Decisions) and `log` (Log) (Rule 20). Ruled (decide): the plan-attached record is served under the key `record`, only when an entry has one; Epic 22 adds its shape to the contract.

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 35 findings from four layers, grouped into 19 rows by shared root cause (members named) — high 0, medium 6 rows, low 13 rows, false 0, maybe-false 0
- findings:
  - `[medium]` `[patch]` Sample() returns no ids after a partial failure, so its entries leak into later runs (blind-hunter 1, edge-case 8, verification-gap) — ids is now set on the result before the first write.
  - `[medium]` `[patch]` Served figures of a done entry never asserted (verification-gap 1) — assertions added in `DecisionLogTest` and `LogAreaTest`; the mutation went red.
  - `[medium]` `[patch]` `Settled` newest-copy and skip-no-copy order unpinned (verification-gap 2) — `TestSettledReturnsTheNewestCopyAndSkipsLaterEntriesWithNone` added; the mutation went red.
  - `[medium]` `[patch]` A `who` holding a clock time makes the Renderer refuse and fails the whole log call (edge-case 1) — `Write` refuses it with a cause; case added to the invalid-field test; the mutation went red.
  - `[medium]` `[patch]` The restore resetting the id counter is claimed but not pinned (blind-hunter 5) — `log.test.sh` step 5 checks the counter global is gone.
  - `[low]` `[patch]` `cause [ "at"` cannot tell the field's refusal from others (blind-hunter 3, verification-gap) — the check is now `The field <key> `.
  - `[low]` `[patch]` The repeated-install matrix row had only the static name check (verification-gap) — `log.test.sh` compiles the class again over the entries and compares the answer.
  - `[low]` `[patch]` Missing `mutation:` lines (verification-gap) — written under `## Verification`; the copy-keeps-rows variant was run too.
  - `[low]` `[defer]` Scope pin spellings can be bypassed (blind-hunter 6 and 7, edge-case 12 and 13, verification-gap 3) — the spec names these spellings; recorded in `deferred:`.
  - `[medium]` `[defer]` A write inside a caller's transaction is rolled back with it (edge-case 7) — belongs to the commands of Story 10.5 and later; recorded in `deferred:` (unverified).
  - `[low]` `[reject]` `record` served though `LogEntry` has no such key (edge-case 2 and 15, intent-alignment) — ruled in the Spec Change Log (decision h); Epic 22 adds the shape; tier 2 validates with the key removed.
  - `[low]` `[reject]` The `?` in the LogAreaTest settings effect (blind-hunter 2, verification-gap) — the capture device cannot carry the arrow; `log.test.sh` pins the arrow over HTTP.
  - `[low]` `[reject]` Untested `Invalid()` branches, whitespace-only text, size caps on figures and record (blind-hunter 4, edge-case 5 and 6) — not in the matrix or ACs; no caller can reach them yet.
  - `[low]` `[reject]` `Entries` opens every row, has no paging, and a row deleted between the query and the open (blind-hunter 9, edge-case 3 and 4) — the contract has no paging; demo size; the race needs a delete during a read.
  - `[low]` `[reject]` Scratch directory left on an early exit, tar pipeline status, a long ShapeTest doc line, Detach or Unload throwing (blind-hunter 8 and 10, edge-case 9, 10 and 13) — cosmetic or theoretical.
  - `[low]` `[reject]` The record is re-serialized with `%ToJSON` (edge-case 14) — the matrix asks for the same JSON text, which the round-trip test pins.
  - `[low]` `[reject]` Id numbers may be skipped (edge-case 16) — stated by the matrix row "Error partway".
  - `[low]` `[reject]` The tier 2 script's empty-log precondition depends on earlier tests cleaning up (verification-gap) — the tier restores the stack; the unit tests delete their entries by id.
  - `[low]` `[reject]` Intent-alignment readings A to F (descriptive) — the diff implements reading A; its divergences are the `record` key and the unserved copy, both ruled by the spec.
  - `[low]` `[reject]` The edge-case `claim` rows on counter gaps and the record text (edge-case 14 and 16) are the same two rows above.

## Design Notes

1. **Architecture decisions:**
   - AD-3: one clock.
   - AD-9: the copy, without rows, never worked out again.
   - AD-11: the executor's results, and the plan's record that goes with the entry.
   - AD-12: a restore empties the log.
   - AD-13: an `OcuDocket.Store` table with one writer.
   - AD-14: the contract, the area found by its prefix, the envelope, features and no paging.
   - AD-15: catalog text and the formatter.
   - AD-16: who decided and the channel, and the bare 401.
   - AD-22: tiers.
   - AD-23 and AD-28: only a step's contract story adds a block, so this story does not edit `contract/`.

   No AC contradicts an AD Rule. AC 4 names the `Decisions` area class for the log call. That is resolved by DW-226 (decision a).
2. **Decided in-stage.**
   - (a) **DW-226.** The log call gets its own area, `OcuDocket.Api.Log`, with prefix `log`.
     - `Area.Resolve` maps one `Prefix` per class, and AD-14's features are area prefixes. `/v1/decisions` stays with Story 10.4's `Decisions` area.
     - AC 3's "the `Decisions` area serves it" is met by the log call in this story. Serving with the settled decision belongs to 10.4, through `Settled`.
     - **For the lead:** under Rule 5, amend 10.2's AC 4 to name the `Log` area (apply-and-report). Under Rule 20, change the spine's "API areas and their owners" row from "decisions, log | Decisions" to two rows.
   - (b) The table class is `DecisionLog`, not `Log`, because `LOG` is an SQL function name.
   - (c) Who and the channel are passed in by the calling command from its press record (`Press.Who`, `Press.Channel`). The writer does not open the press record.
   - (d) The caller passes `at`: the instant it gave `Executor.Apply`, so `@now` and the entry agree. When `at` is empty, the writer reads `Clock.Now`.
   - (e) `title`, `choice`, `effect` and `figures` are stored as the command rendered them at the time ("as stated at the time"). The area renders `byLine`, `asOfText` and the failure sentence at read time. The `log.setting.*` keys are for Story 16.2.
   - (f) The writer builds the copy through `Shape.Copy` (Rule 2: it extends `Shape` and reuses `DecisionOf`'s settled branch rather than copying it), so the copy carries the entry's own id.
   - (g) A copy is kept only for `done`. A `not-done` entry serves `decision` null, as the contract example shows.
   - (h) **The record's key.** It is served under `record`, and only when present, so every entry without one validates against the contract as it stands.
     - Epic 22's contract story adds `record`'s shape to `LogEntry`, and to `SettledDecision` for 10.4. This is the same pattern as ruling U-102 (`hideLabel`).
     - **For the lead:** this is a Rule 20 candidate (a Conventions row naming the key), because it binds Epic 22.
   - (i) The id is `log-` and the 4-digit number. Newest first is by number, so entries in the same second keep their order. The counter is inside the saved copy, so a restore resets it with the table.
   - (j) There is no runtime guard on the caller. The scope check enforces "only the change item calls the writer". Tests delete their own entries by id. This is a schema and retention choice for a new table that this story owns.
   - (k) No `ci/seams.txt` seam is added.
3. **Integration ACs and linkage.**
   - In-story integration: AC 4. The log call, `OcuDocket.Api.Log`, reads entries that the tier 2 test wrote through the writer, and serves them over HTTP.
   - No command calls the writer in this story. The first consumer will be Story 10.5.
   - **Consumes:**
     - Epic 1: `Api.Area`, `Router`, `Envelope`, `Core.Clock`, `Core.Context`, `Renderer`, `Formatter`, the meaning of `Store.Press` `Who` and `Channel`, `Capture`.
     - Story 9.1: `contract/log.json`.
     - Story 9.2: `Flow.Shape`, extended here.
     - Story 10.1: the `Executor` results.
   - **Consumed-by:**
     - 10.5: the Approve command writes the entry with its copy and record, and puts its id in `Press.LogEntry`.
     - 10.6: the Confirm entry.
     - 16.2: the minimum-days entry, using the `log.setting.*` keys.
     - 10.4: the `Decisions` area serves a settled decision from `Settled`, including `record`.
     - 17.1 and 17.2: the log views.
     - 22.2: the `record` shape in the contract.
4. **Ledger.** DW-226 is addressed by decision (a), the `Api/Log.cls` task and AC 4.
   - (l) **Implement-stage choices.** Settings figures in the tests and the tier 2 script are 41,210 and 52,430 units, not the matrix's 53,123 and 70,248: `python/tests/test_reference_figures.py` bans a dataset figure in any source file outside its listed examples. `Entries` and `Settled` read through the unique number index (`NumberIndexOpen`, newest number first) and no SQL, because `%ExecDirectNoPriv` is a veto item (U-56, pinned by `python/tests/test_lots_source.py`) and `%ExecDirect` answers 500 for the signed-in caller, who holds no SELECT on the table. `Shape`'s private `Copy(strings)` helper became `Strings` so that the public `Copy` has its name. `Shape.Copy` answers `invalid-request` for an option the decision does not have (the code `contract/codes.json` gives for it). The `who` field is refused when it holds a clock time, because the Renderer refuses such a parameter and one such entry would fail the whole log call.
5. **Footprint extensions to report:** `src/OcuDocket/Api/Log.cls` (the story's log area), `src/OcuDocket/Text/Log.cls`, `src/OcuDocket/Test/Api/LogAreaTest.cls`, `ci/tier2/log.test.sh` and `ci/tests/log-scope.test.sh`. None is contended.
   - No browser or install-tier case is added, so DW-121 does not apply.
   - The `tier2` job grows by one script with one restore.

## Verification

**Setup:** each call exports `TMPDIR` as the session scratchpad. Destructive checks run only on `s102`, never on slot B.

Fresh tree:

```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-102-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

Class call (C is the class):

```
printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")\n' | bash ci/stack.sh session --name s102 SC
```

**Commands:**

Loop (run on every verification pass):
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && bash ci/static-checks.sh`. Expected: PASS.
- (loop) `bash ci/tests/log-scope.test.sh`, `bash ci/tests/catalogs.test.sh` and `bash ci/tests/executor-scope.test.sh`. Expected: only PASS lines, every mutant red.
- (loop) On slot B, compile only:
  - `iris_server_info` (`ocudocket-slot-b`): IRIS 2026.1, web port 52861.
  - `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of each new or changed class. Expected: each compiles clean.
- (loop) `bash ci/stack.sh up --name s102 --from "$D" > "$TMPDIR/s102.log" 2>&1; echo rc=$?`. Expected: rc=0.
- (loop) On `s102`, one class per call: `OcuDocket.Test.Store.DecisionLogTest`, `OcuDocket.Test.Api.LogAreaTest`, `OcuDocket.Test.Flow.ShapeTest`, `OcuDocket.Test.Api.StatusTest`, `OcuDocket.Test.Api.StepOneAreasTest`. Expected: all pass, and each count equals the class's `Test` methods.
- (loop) `OCD_TIER_STACK=s102 OCD_TIER_URL=<url from ci/stack.sh info> OCD_TIER_ROOT="$D" bash ci/tier2/log.test.sh`. Expected: only PASS lines, rc 0.
- (loop) `bash ci/tier2/warning-shape.test.sh` with the same variables. Expected: rc 0.
- (loop) `bash ci/stack.sh down --name s102`. Expected: this session's stack is gone.

Once (run once before the implement stage finalizes):
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?`. Expected: rc=0. Record the seconds. If they exceed 75% of the `tier2` job's cap, raise its `timeout-minutes` in `.github/workflows/ci.yml`.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*`. Expected: no RED line.

**Planned mutations (Rule 19):** apply each to a copy loaded into `s102`, see the named test go red, then revert.

| Mutation | Test that goes red |
| --- | --- |
| The copy keeps `rows`, or loses `chosenOption` | `DecisionLogTest` copy test, and `log.test.sh` `SettledDecision` validation |
| The record is re-serialized with a key dropped | The record round trip in `DecisionLogTest` and `log.test.sh` |
| Oldest first | The order tests |
| `not-put-back` served with the nothing-changed sentence | `LogAreaTest` failure line |
| The `mcp` by-line key used for `API` | `LogAreaTest` by-line |
| An unknown option accepted | `ShapeTest` `Copy` refusal |
| A copy of `log.test.sh` that skips the restore | Step 5 (`data` not empty) |
| A non-Command class calling `Write` | `log-scope.test.sh` |
| `Step` of `Api.Log` emptied | The `LogAreaTest` feature test |

**Mutations observed (Rule 19), each applied to the classes on `s102`, seen red, then reverted with the tree byte-identical:**
- AC 1, one writer: mutation: a non-Command class calls `Write` (and the nine other forms of the three rules) -> `ci/tests/log-scope.test.sh` red with the named pin for each mutant.
- AC 2, the copy: mutation: `Shape.Copy` adds a `rows` key -> `DecisionLogTest` copy test red; mutation: the copy loses `chosenOption` -> `DecisionLogTest` copy test red; mutation: an unknown option accepted -> `ShapeTest` `Copy` refusal red.
- AC 2, the newest copy wins: mutation: `Settled` orders by number ascending -> `DecisionLogTest` newest-copy test red.
- AC 3, the record: mutation: the record re-serialized with a key dropped -> `DecisionLogTest` record round trip red.
- AC 4, the log call: mutation: oldest first -> `DecisionLogTest` and `LogAreaTest` order tests red; mutation: `not-put-back` served with the nothing-changed sentence -> `LogAreaTest` failure line red; mutation: the `mcp` by-line key used for `API` -> `LogAreaTest` by-line red; mutation: `Step` of `Api.Log` emptied -> `LogAreaTest` feature test red; mutation: a done entry's figures served as [] -> `LogAreaTest` figures assertion red; mutation: the clock-time refusal of `who` removed -> `DecisionLogTest` invalid-field test red.
- AC 5, restore: mutation: a copy of `log.test.sh` that skips the restore -> step 5 red (`data` not empty).
- (QA) AC 2 and AC 4, the rewritten index reads: mutation: `Entries` oldest first -> `DecisionLogTest` same-second order test and the gap test red; mutation: `Settled` oldest first -> `DecisionLogTest` newest-copy test, the gap test and the other-decision check red; mutation: `Entries` without its `$IsObject(row)` skip -> the gap test red (`<INVALID OREF>`); mutation: `Settled` without its `$IsObject(row)` skip -> the gap test red; mutation: `Entries` reads the counter without `$Get` -> the empty-log test red; mutation: `Settled` reads the counter without `$Get` -> the empty-log test red. Each was applied to the compiled class on the throwaway stack `q102` and reverted there; the tree was not touched (`git status --short` shows only the QA test file).
- (QA) Test files added to: `src/OcuDocket/Test/Store/DecisionLogTest.cls` (two methods: `TestAnEmptyLogServesNoEntriesAndFindsNoCopy`, `TestADeletedEntryLeavesAGapThatEntriesAndSettledStepOver`; 11/11 and `LogAreaTest` 3/3 green on `q102`).
- (CR) AC 4 and AC 5, a clean log: mutation: a copy of `log.test.sh` without its step-0 restore, run after one entry was left in the log -> red, 4 FAIL lines starting with "data is not []". The patched script after a left entry: 23 PASS, `log_fails=0`.
- (CR) AC 4, the catalog's sentences, now compared with what `Renderer.Render` gives for the `log.*` keys rather than written out: mutation: the `mcp` by-line key used for `API` -> `LogAreaTest` red ("the catalog's by-line of the API channel").
- (CR) AC 4, the served values: mutation: `Shown` serves `entry.id` as `decision` -> `LogAreaTest` red ("the uid of the decision it settled"); mutation: `Shown` serves `Clock.Now` as `at` -> `LogAreaTest` red ("the instant and the as-of date it was written with").
- (CR) AC 2 and AD-9, never worked out again: mutation: `Settled` rebuilds the copy through `Shape.Copy` from the live record -> `DecisionLogTest` done-copy test red once the record is purged. Every other test stayed green under this mutation.
- (CR) AC 3, the record: mutation: `Write` removes a key of the record object in place before it stores it -> `DecisionLogTest` record round trip red (the comparison is now with `Record()` built again), and `LogAreaTest` red ("its record is served as it came in", since `Sample` now returns the record it attached).
- (CR) Invalid figures: mutation: `IsLine` without its key-count check -> `DecisionLogTest` invalid-field test red on the line with an extra key.
- (CR) Invalid `who`, now through the shared `Renderer.HoldsClockTime`: mutation: the refusal removed -> `DecisionLogTest` invalid-field test red ("the field who of 10 characters").
- (CR) `Shape.Copy` with no `chosenOption`: mutation: the guard removed (`HasOption` on an empty id) -> `ShapeTest` refusal test red ("extras with no chosen option are internal too").
- (CR) Each mutation was applied to the class loaded into the throwaway stack `cr102` and reverted there. The real class was loaded back and the tests were green again; the tree was not touched. After the patches, on `cr102`: `DecisionLogTest` 11/11, `LogAreaTest` 3/3, `ShapeTest` 22/22, `RendererTest` 8/8, `log.test.sh` 23 PASS. The static checks, `log-scope`, `catalogs` and the two Python pins were green, and the six changed classes compiled clean on slot B.

**Shared surfaces:**
- The status call's `features`, which gain `log` when step 2a is on. `StatusTest` and `StepOneAreasTest` compute them.
- The catalog prefix `log`, in the `catalogs.py` dump and the generated `strings.ts`, which is not committed.
- The new table `OcuDocket_Store.DecisionLog` and the global `^OcuDocket.Store.DecisionLogNumber`.
- `Shape`'s public methods.
- The sets of `ci/tier2/*.test.sh` and `ci/tests/*.test.sh` scripts.
- `OcuCandidate` records, only the `zz-test-` uids.

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The decision log is in. `OcuDocket.Store.DecisionLog` is the table with `Write` as its one writer, `Entries` (newest first) and `Settled` (the newest copy for a uid). `OcuDocket.Flow.Shape.Copy` builds the settled copy without rows. `OcuDocket.Api.Log` (prefix `log`, step 2a) serves `GET /v1/log`, which resolves DW-226. `OcuDocket.Text.Log` holds the ten `log.*` sentences. No command writes an entry yet.

**Files changed.**
- `src/OcuDocket/Store/DecisionLog.cls` (new): the table, the writer, the readers.
- `src/OcuDocket/Api/Log.cls` (new): the log area.
- `src/OcuDocket/Text/Log.cls` (new): the catalog.
- `src/OcuDocket/Flow/Shape.cls`: `Copy`, `HasOption`, and the private helper renamed to `Strings`.
- `src/OcuDocket/Test/Store/DecisionLogTest.cls`, `src/OcuDocket/Test/Api/LogAreaTest.cls` (new), `src/OcuDocket/Test/Flow/ShapeTest.cls`: the tests.
- `ci/tier2/log.test.sh`, `ci/tests/log-scope.test.sh` (new): the tier 2 script and the tier 1 scope pin.
- Outside the named footprint: none beyond the files above (all listed in Design Notes 5). No contended path, no `contract/`, no `ci.yml`.

**Review findings.** Patches applied: 8 (5 medium, 3 low). Deferred: 2 (the scope pin's spellings; the writer inside a caller's transaction). Rejected: 11 rows, each with its reason in the triage log. The `(once)` tier 1 sweep then found two red tests in `python/` that the review layers could not see: the U-56 pin on `%ExecDirectNoPriv` and the reference-figures ban. Both are fixed (see Design Notes 2 (l)).

**Follow-up review recommended: true.** Five medium findings were patched in the first pass, and the last rewrite of `Entries` and `Settled` (the number index instead of SQL) came after the review layers. Unverified risk: a read that walks every number up to the counter, which is fine at demo size and has no paging.

**Verification.** Static checks, `log-scope`, `catalogs`, `executor-scope` and the `python-unit` sweep green; the tier 1 sweeps `[a-m]*` and `[n-z]*` show no RED line. On `s102`: `DecisionLogTest` 9/9, `LogAreaTest` 3/3, `ShapeTest` 22/22, `StatusTest` 13/13, `StepOneAreasTest` 6/6, `log.test.sh` 21 PASS, `warning-shape.test.sh` rc 0. `ci/tier.sh 2`: rc 0, 63 classes, 552 methods, 11 scripts, 418 s against a 20 minute cap (75% is 15 minutes, so `ci.yml` is unchanged). Mutations are recorded under `## Verification`. `s102` was torn down.

**Residual risks.** Slot B holds the new classes and an empty `OcuDocket_Store.DecisionLog` table from the implement pass (compile only). The `ci/tier2/*.test.sh` scripts need `OCD_STACK_LANE` and the assembled tree, as `ci/tier.sh` provides, so the bare command in `## Verification` does not run them.
