---
name: 'OcuDocket'
type: architecture-spine
purpose: build-substrate
altitude: feature
paradigm: 'Ports and adapters (hexagonal): a pure-Python rules core, an ObjectScript shell, one product adapter, plug-ins found by convention, and every change a production message'
scope: "OcuDocket as a whole, build steps 0 to 6: the application inside the product's instance, Sam's screen, the install and the restore, the online demo, and the MCP server"
status: final
created: '2026-11-29'
updated: 2026-12-13
binds: [FR-1, FR-3..FR-44, FR-47, FR-48, UJ-1..UJ-5, 'PRD section 5', 'PRD section 6', 'PRD section 9']
sources:
  - _bmad-output/planning-artifacts/prds/prd-OcuDocket-2026-11-28/prd.md
  - _bmad-output/planning-artifacts/prds/prd-OcuDocket-2026-11-28/addendum.md
  - _bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md
  - _bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md
  - docs/handoff/ocudocket-bmad-handoff.md
companions:
  - addendum.md
  - simplifications.md
  - upstream-changes.md
  - docs/architecture.md
---

# Architecture Spine: OcuDocket

This document fixes the decisions that keep separately built parts of OcuDocket consistent. It states decisions, not reasons. It uses the PRD's vocabulary (PRD section 3): "the product" is Supply Chain Orchestrator, and OcuDocket is never called the product.

Three files beside this one go with it:

- `addendum.md` holds the tested facts these decisions rest on (cited here as E-1, E-2 and so on), what was not tested, and what was chosen and turned down.
- `simplifications.md` holds the requirements that were simplified on 2026-11-30 to cut build time (cited here as D-1 to D-4 and S-1 to S-21).
- `upstream-changes.md` lists what those decisions changed in the PRD and the UX documents. The changes were applied to both on 2026-11-30. Where one of them still disagrees with this spine, this spine wins.

## Design Paradigm

**Ports and adapters.** The rules are a core that knows nothing of the product. One adapter is the only code that calls the product. Everything that varies (a decision kind, a job, a KPI, an API area, a command) is a plug-in found by convention.

| Layer | Home | Holds |
| --- | --- | --- |
| Rules core | `python/ocudocket/` | `engine/`: every quantity the PRD's glossary defines. `kinds/`, `jobs/`, `warnings/`: candidates, options, recommended options, amounts, change plans. Pure Python. |
| Python I/O | `python/ocudocket_io/` | The two dataset readers (the instance's tables, the CSV files), the dataset fetch (`dataset_fetch`) and the weather fetch. [AMENDED 2026-12-02, Story 1.16, U-7] |
| Python tools | `python/ocudocket_tools/` | The dataset generator and the back-test. |
| Bridge | `OcuDocket.Rules` | The only ObjectScript that imports the Python packages. |
| Product adapter | `OcuDocket.Product` | The only code that calls the product: its REST APIs, its loader, its cube builds, its production configuration, the analysis record the analysis process saves for its run, and the workflow action's result it reports [AMENDED 2026-12-05, Story 3.2, owner ruling U-76 under delegation: DW-182] [AMENDED 2026-12-06, Story 10.3, owner ruling U-103 under delegation]. |
| Store | `OcuDocket.Store` | OcuDocket's own tables. |
| Flow | `OcuDocket.Flow` | What runs in the product's production: the analysis process (its analysis record is saved through `OcuDocket.Product`), the change item with its commands, the executor, the candidate writer, the reconciler, the feeds. |
| API | `OcuDocket.Api` | OcuDocket's REST API: a router and one class per area. |
| Text | `OcuDocket.Text` | Catalogs, the renderer, the formatter. |
| BI | `OcuDocket.BI` | Cubes and dashboards. |
| Ops | `OcuDocket.Ops` | The installer. |
| Core | `OcuDocket.Core` | The context, configuration, the clock, the state version, the base class of a declaration. |
| Sam's screen | `web/` | The Angular app. |
| MCP server | `mcp/` | Six tools over the API contract. |

An arrow means "may call". A call against an arrow is a defect. Every ObjectScript layer may call Core, and may read a table by SQL (AD-1).

```mermaid
flowchart TD
  subgraph outside["Outside the instance"]
    web["web/ : Sam's screen"]
    mcp["mcp/ : MCP server"]
  end
  subgraph shell["ObjectScript shell, package OcuDocket"]
    api["Api"]
    ops["Ops"]
    flow["Flow"]
    bi["BI"]
    text["Text"]
    store["Store"]
    product["Product"]
    rules["Rules : the bridge"]
  end
  subgraph py["Python"]
    tools["ocudocket_tools"]
    io["ocudocket_io"]
    kernel["ocudocket : rules core"]
  end
  sco[("The product")]
  web -->|API contract| api
  mcp -->|API contract| api
  api -->|commands| flow
  api --> rules
  api --> store
  api --> text
  api --> product
  ops --> flow
  ops --> product
  ops --> store
  ops --> text
  flow --> rules
  flow --> product
  flow --> store
  flow --> text
  rules --> io
  rules --> kernel
  rules --> tools
  io --> kernel
  tools --> io
  tools --> kernel
  product --> sco
```

## Invariants & Rules

### AD-1: The rules core is pure, and two packages hold the only crossings

- **Binds:** all source; FR-1, PRD section 5 "Same answer everywhere".
- **Prevents:** a rule implemented twice with two answers; each lane handling the product's traps (handoff section 5) on its own.
- **Rule:**
  - `ocudocket` uses the Python standard library only. It imports nothing from `iris`, and reads no clock, file, network or environment value. Its inputs are a dataset, a context and, for weather, the stored readings with their time. Its outputs are plain data.
  - Only `OcuDocket.Rules` imports the Python packages. After the Python packages change on an instance, the instance is restarted. Nothing reloads a module in a running process (E-28).
  - A product class is a class in the `SC` package, and a product table is one of its tables. Only `OcuDocket.Product` calls a product class or a product REST API, and only it writes a product table. A cube in `OcuDocket.BI` may name a product data class as its source. Any layer may read a product table by SQL.
  - Nothing is installed with pip, at install or at run time, on the instance or in its image. Python outside the core may use what the image ships (`requests`, E-25). The one exception is the Superset service's image (`superset/Dockerfile`, owner ruling U-64): at image build it installs exactly `sqlalchemy-iris==0.18.1` and OcuDocket's engine-spec package from `superset/`, each with `--no-deps`, into Superset's own environment, and nothing else; `ci/layers.py` rule (e) exempts only those two lines of that one file. Superset reads `SC_Data` tables by SQL as an external BI tool; it only reads, and AD-8 still governs every write and every KPI value read by OcuDocket. [AMENDED 2026-12-04, Story 8.5, owner ruling U-64 via orchestrator]
  - A CI check scans imports, class references and SQL writes, and fails on a violation.

### AD-2: Plug-ins are found by convention; a story adds files

- **Binds:** every decision kind, job, warning, KPI, cube, command, API area, screen area, catalog, setting, installer declaration and test.
- **Prevents:** a central list or class that every lane edits (in the prior project one REST class reached 2,288 lines and shared lists conflicted on most merges).
- **Rule:** each of these is added as new files that a convention finds. No story appends to a shared list, and no story edits `README.md`.

| What | Added as | Found by |
| --- | --- | --- |
| Decision kind, job, warning | One module under `ocudocket/kinds/`, `jobs/` or `warnings/` exposing `KIND`, `STEP`, `detect` and, where it acts, `plan` | Package scan |
| KPI, cube, custom object, production item, role, setting | One declaration class in `OcuDocket.Ops` for the owning area or kind, plus a cube class in `OcuDocket.BI` when the cube is new | Subclasses of `OcuDocket.Core.Declaration` |
| Command | One class extending `OcuDocket.Flow.Command` (AD-10) | Subclass query |
| API area | One class extending `OcuDocket.Api.Area`, with its path prefix | Subclass query; the router forwards by prefix |
| Catalog entries | One catalog class for each area and each kind | Subclasses of `OcuDocket.Text.Catalog` |
| Screen area | One folder under `web/src/app/`, with its routes file, the home-view slot it fills and the one feature it needs | A generator collects the routes and the slots |
| Guide step | A `guide` file in the screen area's folder: the step's number, its label, its "Next" line, the view its button opens and the event that completes it | The same generator |
| Expected answers | One file for each dataset, as-of date and owner (an area or a kind) under `expected/` | Path pattern |
| README text | One file for each area and each kind under `docs/readme/` (assembled into `README.md`) or, for detail moved out of the README, under `docs/details/` [AMENDED 2026-12-17, Story 30.19 (owner's README pass): the detail parts live under `docs/details/`, one file per moved part, linked from the README's "More detail" list with absolute main-branch links] | Path pattern |
| Tests | Files beside the layer they test (AD-22) | Folder and name pattern |

  - The installer runs declarations by type, in this order: roles, custom objects and attributes, production items, cubes, KPI definitions, settings. Within a type, by name.

### AD-3: One context, and one way to the clock

- **Binds:** FR-1, FR-22, FR-30, FR-31, FR-33, FR-37; every figure.
- **Prevents:** figures that change with the calendar or differ between two parts of one screen.
- **Rule:**
  - The dataset, the as-of date, the horizon and the settings are loaded once per request or command into one context, and passed down. A command that writes a setting reloads the context before it recomputes.
  - The dataset and the as-of date are set at install and nowhere else (D-3), apart from the date a caller gives the next-expiring-lot call (AD-5). The default as-of date is the dataset's snapshot date.
  - The clock is read through two methods in `OcuDocket.Core.Clock`: `Now()` for instants, and `Ticks()` for durations only (never an instant: nothing recorded, shown, compared with a stored time or used in a figure; the executor's 172-row timing test reads it) [AMENDED 2026-12-08, Story 12.5, orchestrator ruling (AD-3 option b)]. The callers of `Now()` are: the feeds (the time of a fetch, the "stale" mark); the reconciler (its 120 seconds and the time in `listedAt`, AD-7); every time OcuDocket records (log entry, press record, feed event, a chased mark); the status call's server time; and the press deadline (`Flow.Press`, AD-10) [AMENDED 2026-12-06, Story 9.1, owner ruling U-99 under delegation: DW-230]. A CI check fails on any other clock read.
  - Nothing computed from the dataset uses the clock. The rules core never receives it.
  - Humidity data carries its own source and time. For weather rules, "now" is the time of the newest stored forecast of that source: the recorded time for the recorded sample, the fetch time for the weather source.

### AD-4: Every figure has one owner, and every quantity one implementation

- **Binds:** FR-4 to FR-7, FR-11, FR-13 to FR-22, FR-24, FR-25, FR-27, FR-28, FR-40, FR-48; the screen, the API, the MCP server.
- **Prevents:** two values for one quantity; each kind's lane writing its own comparison of supply with need; a share that the product's rounding changed; a result with no figure in it.
- **Rule:**
  - A quantity that the PRD's glossary or section 4.4 defines is one function in `ocudocket/engine/`. A kind, a job, a tool and an API call take it from there, and a kind story adds none. The next-expiring-lot call and the pack-first list use the same engine function.
  - A lot with a quantity of 0 is not stock. Every cube, KPI and rule leaves it out.
  - A KPI tile reads the product's KPI value, over OcuDocket's own cubes (AD-5). One class in `OcuDocket.Product` reads a KPI's raw figures; the Kpi area and the change item both call it. A decision, a job and a warning read the rules core. "Value on order for covered parts" is a figure of the "stop buying" decision, not a KPI (S-18).
  - A share is worked by OcuDocket from the KPI's two raw values. The product's rounded percentage is never shown, and no KPI is defined as a percentage (E-34).
  - Each decision and job has one list of rows, from the rules core (AD-28), never from the product's KPI listings (E-35).
  - A row of a task check has one of three marks, worked by one class that the Kpi, Lots and Humidity areas call: it matches the expected answer (AD-21); it differs and an action has been applied since the saved copy, so it reads as changed since the list was last fresh; it differs and none has, so it reads as a mismatch (S-9).
  - The answer to a command carries two things. First, the effect of the chosen option or of the job, before and after, as the candidate stated it when the press was made; the press record holds it and the log entry keeps it. Second, the KPI figures the command moved, which the change item works by reading the KPI values before and after. Nothing else stores either, and the screen never compares figures.

### AD-5: KPIs sit on OcuDocket's own cubes, and OcuDocket builds them

- **Binds:** FR-1, FR-10, FR-11, FR-24, FR-27, FR-29, FR-31; answers PRD open question 1.
- **Prevents:** a KPI that reads the wall clock; a KPI that never follows an action; a cube built before the data it shows.
- **Rule:**
  - Every OcuDocket KPI is defined in the product's KPI framework over a cube in `OcuDocket.BI`. No OcuDocket KPI or dashboard uses a shipped cube (E-36).
  - A cube works its as-of-dependent levels from the context at build time, through source expressions (E-29, E-30). The feed-health cube has none: it counts every stored feed event. A cube never calls the rules core.
  - OcuDocket builds its own cubes with a full build (E-31 to E-33): in every command that recomputes, after the recompute. The product's tasks do not maintain them. The cubes over candidate records are the exception: only the reconcile builds them (AD-7).
  - One method in `OcuDocket.Product` builds cubes, and only the change item calls it.
  - A KPI read serves the install's as-of date only. The next-expiring-lot call takes any date.

### AD-6: Candidates are the truth, and the product's KPI raises every issue

- **Binds:** FR-4, FR-8, FR-11, FR-12, FR-18, FR-22, FR-26, SM-8; answers PRD open questions 7 and 13.
- **Prevents:** two ways of raising issues; a list read from two sources; a decision raised twice.
- **Rule:**
  - The rules core's `detect` returns the candidates: every decision, job and warning that the data calls for now. It knows nothing of what was settled.
  - Candidates are written as records of a custom object that raises issues. There are two: `OcuCandidate` for decisions and jobs, and `OcuHumidPeriod` for the storm warning. Each starts with the same head, fixed here: `uid`, `kind`, `subject`, `state`, `issueUid`, `listedAt`.
  - One issue-raising KPI for each kind, over a cube of those records, makes the product create the issue (E-37). It counts the kind's open and confirmed records; a kind story does not choose. OcuDocket never creates an issue through the data API.
  - Each candidate is raised once between restores (D-4, E-45). Nothing raises it a second time.
  - The decision list and the strip are read from every object that carries the head, as the declarations name them, for the kinds whose feature is present (AD-14). A candidate is listed when its head has `listedAt` (AD-7). There is no "getting ready" state.
  - A decision's title, figures and options come from the candidate. Every issue of one KPI shares the KPI's description (E-38). The product's option records hold the options as raised and are not rewritten.

### AD-7: One reconciler keeps the product's issues in step with the candidates

- **Binds:** FR-10, FR-11, FR-12, FR-32.
- **Prevents:** a candidate with no issue, an issue with no candidate, leftovers in the product, a doubled analysis, and each kind writing its own cleanup.
- **Rule:**
  - The reconciler is a command (AD-10). It is queued after every command that wrote or withdrew a candidate. While an open candidate has no `listedAt`, a timer queues it every 5 seconds.
  - It is the only code that calls `kpiissues`, `runissueanalysis` or `closeissue`, and the only code that writes an issue's status through the data API [AMENDED 2026-12-13, Story 32.1, owner via Contest Planner U-221 (delegation), orchestrator], and the only code that builds the cubes over candidate records.
  - In order: it withdraws the issue of each withdrawn candidate through `closeissue`, in parallel; builds the candidate cubes; calls `kpiissues`; calls `runissueanalysis` for each new issue; has the candidate writer record `issueUid` on each head. A withdrawal of a waiting issue takes about 5 s (E-46).
  - It has the candidate writer set `listedAt` once: when it first finds a decision's issue marked as waiting, or a job's or a warning's analysis ended. One method in `OcuDocket.Product` reads that status. That run moves the state version. The list, the strip, the install's wait and the Approve check read `listedAt` and never the product's tables.
  - It gives the product 120 seconds from `runissueanalysis`. After that, or when the product fails the issue of an open candidate or a close is not the one below, the candidate's state becomes failed, with the cause `product` (AD-27), and it is not raised again. When the product itself closes the issue of an open candidate as `noLongerValid` and no pending press record younger than `Reconcile.PressHold` names the issue (DW-632) [AMENDED 2026-12-15, Epic 34 wording (U-250, U-251), applied after Epic 33's merge, orchestrator], the reconciler ends the analysis the close left waiting (the data API writes the status `workflow`, then `closeissue`) and raises the same issue again (the data API writes the status `open`, then `runissueanalysis`), at most 3 times; the next such close fails it with the cause `product`. Each occurrence is a warning in the event log. [AMENDED 2026-12-13, Story 32.1, owner via Contest Planner U-221 (delegation), orchestrator] A listed decision raised again whose new analysis is not ready 120 s after it was created fails with the cause `product`. [AMENDED 2026-12-15, Epic 34 wording (U-250, U-251), applied after Epic 33's merge, orchestrator]
  - The re-raise bound counts the reconciler's own re-raise warnings in the event log (`WarnRaised`'s words, read by `Reconcile.Raised`): a change to that warning's text, or a task that purges the event log, is reviewed against the bound. [AMENDED 2026-12-13, Epic 32 retro A-6 (U-240), orchestrator]
  - The install waits until every decision, job and warning is listed, which for a decision waits for the product's own task, once a minute (E-43). It stops, naming the check, when any candidate written since the earliest install not yet followed by a passing step is failed [AMENDED 2026-12-05, Story 3.0, owner ruling U-76 under delegation: DW-149]. A stopped install is not repeated on its volume, because its failed candidate stays failed (AD-27) and the product does not raise its issue again (E-45). The message that names the check says to start again on a new volume, and `ci/stack.sh` does that. The saved copy is captured only after the wait (AD-12), so a restore brings every decision back ready (E-55).

### AD-8: Documented calls only, with the exceptions named here

- **Binds:** PRD section 6.1; handoff section 5 (all of its rules are binding); FR-8, FR-38.
- **Prevents:** reliance on product internals; the product and OcuDocket disagreeing about what happened.
- **Rule:**
  - For every write to data, KPIs and the issue flow, and for reading a KPI value, OcuDocket uses the product's documented REST calls and nothing else: the data API, the data model API, KPI definitions and values, `kpiissues`, `runissueanalysis`, `completeissueworkflow`, `closeissue`. It calls no product task class and no product service directly. Reading a table by SQL is AD-1's.
  - A decision is taken only through `completeissueworkflow`, and withdrawn only through `closeissue`.
  - Two things have no REST call and are the only exceptions, each in `OcuDocket.Product`: loading a dataset at install through the product's own loader (`SC.Core.Util.DataLoader`: `LoadData`, `LoadBOM`); and the analysis process saving its own analysis record for the run, with its options (`SC.Core.Data.Internal.IssueAnalysis` and its `ActionScenario` records), and reporting the workflow action's result (`SC.Core.Util.IssueUtil.WorkflowActionStatus`), each through `OcuDocket.Product.Analysis` [AMENDED 2026-12-05, Story 3.2, owner ruling U-76 under delegation: DW-182] [AMENDED 2026-12-06, Story 10.3, owner ruling U-103 under delegation].
  - Reporting the workflow action's result has three conditions [AMENDED 2026-12-06, Story 10.3, owner ruling U-103 under delegation; product defect, public tracker issue #24]: (1) between a decision's arrival and the `WorkflowActionStatus` call, the analysis process opens no `SC.Data.Issue` (no `%OpenId`, `uidIndexOpen` or similar) and does not call `context.getImpactedObject()`: either one makes the call return ERROR #5001 and leaves the issue in 'workflow action triggered'. What the action needs is read before the workflow call (kept in the process or its context) or with SQL. (2) The returned `%Status` is checked, never discarded; a failure is written to the engine log and shown, never swallowed. (3) A test against a running instance shows the issue ends 'closed' after a decision through `completeissueworkflow`, and a static check passes only when `src/OcuDocket/Product/Analysis.cls` is the one class that names `IssueUtil`, it calls only `WorkflowActionStatus`, and nothing in the post-decision path opens an issue or calls `getImpactedObject`.
  - Two shipped settings are changed on every install: `CallInterval` of the production item `Queue Issue Analysis`, to 1 second (E-43), by the step 1 contract story; and IRIS BI turned on for the product's web application `/csp/sc` (E-67), by the skeleton.
  - The product's production class and core package are never edited. Items are added through the production's configuration.
  - On a local install the accounts the image ships are left as shipped. What the online demo does to them, and its two system settings, are AD-16's.

### AD-9: The order of events in a decision

- **Binds:** FR-8 to FR-12, FR-23, FR-43.
- **Prevents:** an action that runs outside the change item; a close that takes 10 seconds by a race; a settled decision rebuilt from today's data.
- **Rule:**
  - Before it calls the product, the API refuses an Approve unless the head is open and listed and the amount shown still holds. Otherwise it writes the press record (AD-10) and then calls the product.
  - If the change item refuses or fails the command after the product was called, the candidate is left failed (AD-27), because the product's issue is spent. Such a press is recorded as failed, with a log entry, and the candidate's cause is `action`.
  - The analysis process binds its analysis to the record the product created for the run. It applies the choice only by sending the Approve command to the change item.
  - The process reads what it needs by SQL. It waits until the issue shows "workflow action triggered" before it reports the action's result (E-40), and it never loads the issue through the product's helper.
  - If a re-run arrives while a choice is pending, the process stops.
  - On a good Approve the log entry keeps the decision as the API served it: its figures, its options and its notes, without its rows (S-17). A settled decision is served from that copy and never worked out again.

```mermaid
sequenceDiagram
  participant S as Sam's screen
  participant A as OcuDocket API
  participant P as The product
  participant F as Analysis process
  participant C as Change item
  S->>A: Approve with candidate uid, option, amount shown
  A->>A: Open, listed, amount holds, press record
  A->>P: completeissueworkflow
  P->>F: Resume with the option
  F->>C: The Approve command
  C->>C: Checks, plan, execute with the journal
  C->>C: Log entry, recompute and write, build cubes, figures moved
  C-->>F: Applied, failed or refused, written on the press record
  F->>P: Report the result
  P-->>A: The call returns after about 5 s
  A-->>S: Outcome from the press record, new state version
```

### AD-10: One command at a time, to one item

- **Binds:** Approve, Confirm, a change to the minimum days, a feed command, a reconcile, the install's first recompute; FR-9 to FR-11, FR-23, FR-33.
- **Prevents:** interleaved changes; each lane inventing its own record of who pressed.
- **Rule:**
  - Everything that changes state while the instance runs is a command: one message class extending `OcuDocket.Flow.Command`, with its own `Run`, sent to the production item `OcuDocket Changes`, which has one job. Its queue is the order of commands. Nothing outside that item writes a reading, a candidate or a setting, builds a cube or applies a plan.
  - There is one recompute: one call of the bridge that runs `detect` of every loaded kind, job and warning over the dataset and the stored readings. Every command that recomputes calls it, a feed command included.
  - A command from a person is a press. It starts with a press record, written by one helper before anything else: who and from which channel (AD-16), the command, what it rests on, the amount shown and the stated effect (AD-4). The change item writes the outcome on it: applied or failed, with the log entry, or refused, with a code. The API answers from the press record. For an Approve, the check of AD-9 comes first, and a press that check refuses has no record. While changes are stopped (AD-11) a press is refused before its record is written, so a stopped press leaves no record; feed commands and the reconcile go on [AMENDED 2026-12-08, owner answer U-132 under the owner's delegation: FR-10 wording, docs only].
  - A press names what it rests on: the candidate's uid and the amount shown (Approve, Confirm), or the old value (a change to the minimum days). The change item refuses it when that no longer holds. The state version is for refetching and is no ground for refusal.
  - Every Approve and Confirm carries the amount, on every channel. The screen asks first at a large amount (FR-9). A change to the minimum days asks nothing.
  - A press on anything that is not open is refused with one code, and one message serves every refusal on the screen (S-10).
  - A feed command and a reconcile are not presses. They have no press record and no log entry.
  - A restore is not a command. It replaces everything since the saved copy (AD-12), a command in flight included.

### AD-11: One executor, one journal

- **Binds:** every action; FR-8, FR-10, FR-13 to FR-21, FR-33; PRD section 6.1.
- **Prevents:** a half-applied action; each action writing its own rollback; a write the product's data API would accept but should not.
- **Rule:**
  - The rules core's `plan` returns a change plan: an ordered list of rows, each one of three operations on one row: set (object, uid, new values), create (object, uid, values), delete (object, uid). A plan is computed when the command runs, never stored ahead.
  - The uid of a created row is worked from the candidate's uid and the row's place in the plan. An order and its lines are separate rows, the order first. A plan may hold the token `@now`; the executor puts the log entry's time in its place.
  - The executor is the only code that applies a plan. After the installer's load, a plan is the only way to change business data, `OcuSetting` or `ocuChasedTime`. For each row the executor checks that every referenced supplier, part and order exists, records the row's before-state in the change journal, and then calls the data API.
  - If a call fails, the executor puts back every row it changed, in reverse order, and the action is logged as failed. If putting back fails, the action is logged as failed and not restored, and no further press is accepted until a restore: a stopped press leaves no record, and feed commands and the reconcile go on [AMENDED 2026-12-08, owner answer U-132 under the owner's delegation: FR-10 wording, docs only]. The status call says that changes are stopped (AD-14), and the screen shows one banner and offers no Approve and no Confirm.
  - There is no Undo (S-5). The journal serves the put-back only.
  - `plan` may also return a record for the log entry, such as a pack list. The change item writes it with the entry (AD-13).
  - Values are worked from lines. The product does not recompute an order's value.

### AD-12: State begins at install and returns by restoring a saved copy

- **Binds:** FR-32, FR-34, FR-35, FR-37, FR-38, FR-39; D-1.
- **Prevents:** a reset that differs from a fresh install; a second way to build state; a restore that leaves the instance unable to start; code that a restore silently removes.
- **Rule:**
  - The instance keeps its data in a durable folder (`ISC_DATA_DIRECTORY`) on a volume. A sibling folder on the same volume holds what a restore must not touch: the saved copy with the time it was taken, the flag, the reset number with the time of the latest restore, and a log (E-58). The container's restart policy is `unless-stopped` (E-59).
  - The installer's steps, on both paths, are: run every declaration (AD-2); load the dataset, the bill of materials and the recorded sample, and check row counts against the dataset's manifest; set the context and the default settings; compare the figures, as the next rule says; once the production is up, send the first recompute and reconcile as commands (AD-10); wait until every candidate is listed (AD-7).
  - The installer compares the figures in `expected/` for the install's dataset and as-of date with what the rules core works from the loaded tables. If one differs it stops with a plain message that names the first figure that differs, and the package is not installed. When the instance already holds business data, the installer loads only what is missing, and replaces and deletes nothing. The dataset's main tables are either all empty, and it loads them, or all at the manifest's row counts, and it leaves them. The bill of materials is loaded when it alone is missing, which is how a load through the product's own loader leaves an instance (E-50). Any other state stops the install. Then the installer makes the same comparison. So an instance that holds the supplied dataset installs, and an instance that holds other data does not. With business data already there and no files to compare it with, the installer stops.
  - The capture and the ready marker are the after-start command's, on the Docker path only. When the installer has finished, the after-start command writes the flag `capture` and signals process 1 to stop, and the restart policy brings the container back (E-59). The saved copy is the whole durable folder, copied while IRIS is stopped (E-52, E-53). Copying less can leave an instance that will not start (E-52).
  - The saved copy is taken once for each install. Nothing is loaded, created or set on an instance after its capture, by any story or script, apart from `ci/stack.sh reload` (AD-17).
  - A restore is the flag `restore`, then a restart. `reset.sh` is the only writer of that flag.
  - On every start the before-start command (the container's `--before`) removes the ready marker and then acts on the flag: for `capture` it copies the durable folder to the saved copy and writes the capture's time and the first reset number, which is that time in seconds; for `restore` it copies the saved copy over the durable folder, adds one to the reset number and writes the time beside it. It removes the flag only after the copy (E-54, E-57). With no flag it copies nothing, the first start included.
  - A copy is made under a temporary name and renamed when it is complete. If a copy fails, the earlier folder and the flag stay, and the failure is written to the log.
  - The before-start command writes nothing to standard error and always exits 0 (E-57).
  - On a local install a restore is one host command, `reset.sh`. On the online demo a host check runs each minute, asks the status call (AD-14), and calls `reset.sh` when the list is due to start fresh: 10 minutes after the latest press and no later than 30 minutes after the first, counting presses whose outcome is applied or failed. A feed command and a reconcile do not count. With the demo setting off, nothing is ever due. [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2]
  - The two intervals are configuration values, in minutes (`OCUDOCKET_FRESH_AFTER`, `OCUDOCKET_FRESH_CAP`). They are not `OcuSetting` records, and the Settings view does not show them.
  - Nothing inside the instance starts a restore. An IPM install on an instance OcuDocket did not start has no restore.
  - The dataset and the as-of date are part of the saved copy. Another dataset or date is another install.
  - A dataset is a folder under `data/` with a manifest: its name, snapshot date, horizon, files and row counts.

### AD-13: Three homes for data, and one writer for each thing

- **Binds:** all persistent data; PRD section 6.1.
- **Prevents:** two owners of one fact; a change to product data kept only in OcuDocket.
- **Rule:**

| Home | What lives there | Who writes it |
| --- | --- | --- |
| The product's business data | Orders, lines, shipments, lots | The installer's load, then the executor only, through the data API |
| The product's custom data | The custom objects and the attribute named under Structural Seed | The writer that table names, through the data API |
| OcuDocket's own tables, `OcuDocket.Store` | Decision log with its copy of each settled decision and its pack list, change journal, press records, instance state | The one class that owns the table |

  - Everything keys on the product's `uid`. No code depends on a row ID or a creation time.
  - A custom object or attribute is permanent on an instance. Its name comes from this spine and its shape from the contract story that owns it. Only the installer creates it, and a change to a declared shape needs a fresh instance.
  - A pack list is kept with its decision log entry, not as product records (S-19).

### AD-14: One API contract, written before both sides

- **Binds:** FR-41, FR-42 to FR-44, FR-47; Sam's screen, the MCP server.
- **Prevents:** the screen and the server guessing each other's shapes; a call outside the contract; a state version that two lanes move differently.
- **Rule:**
  - The contract lives in `contract/`, one OpenAPI file for each area and one common file, bundled for publication. A call is added to the contract before it is built on either side. The common file declares the platform's three sign-in calls as the platform documents them, the refresh call's `grant_type` included, and the channel header (AD-16). The screen's and the MCP server's types are generated from the contract, and neither calls the API except through the generated client.
  - The base path is `/ocudocket/api/v1`. Paths are kebab-case and fields are camelCase.
  - Every response is an envelope stating the as-of date, the dataset and the state version, with the payload under `data`. Every error has one shape: a stable `code` and a plain `message`. The codes that a state of EXPERIENCE depends on are listed once in `contract/`.
  - The state version is the reset number and a change number, compared only for equality. The reset number lives outside the saved copy. It never repeats, on an instance or across the demo's daily installs, because it starts at the capture's time (AD-12). The version moves at the end of every command that changed what a reader can see.
  - The status call states: the state version; the time the saved copy was taken; the number and the time of the latest restore; the instant the list next starts fresh, or that nothing is due; whether changes are stopped (AD-11); the server's time; and the features present. It works the instant from the two intervals and the times of the first and the latest press that counts (AD-12) since the saved copy. No later step adds a field to it.
  - The host check restores when that instant is not later than the server's time in the same answer. It holds no interval and reads no clock of its own.
  - Before sign-in the screen reads `/ocudocket/sign-in.json`, which the installer writes: `demo`, true or false, and, when true, the `name` and the `password` of the shared account (AD-16). The host check, the demo's release test and the scheduled job read the same file.
  - The shell keeps the reset number it last saw in the tab's storage, beside the tokens, and compares it after every sign-in and every status answer. With no number stored, it stores the one it sees and shows nothing. A different number shows the restore notice once. The notice is one line with no button, and it goes away at the reader's next change.
  - When the state version moves, the shell refetches the open view in place. The reader's place on the page does not move, and nothing is refetched while the large-amount question is open (S-10). No area refetches by itself.
  - The features the status call lists are the path prefixes of the loaded API areas, the ids of the loaded kinds, jobs and warnings, and `soft-goods`. The bundle carries every merged area, and the shell drops the routes and slots of an absent feature at run time. A surface whose feature is absent is absent, never disabled.
  - A later step adds surfaces and never changes the wording, content or layout of one already shipped (S-2). The humid period's issue is raised and shown as the storm warning from step 1, and it sits in the strip as soon as the strip exists. Its line on the screen and the product issue's title both contain the word "humidity".
  - A call returns all its rows. There is no paging (S-21).

### AD-15: The server writes every sentence and formats every number

- **Binds:** FR-3, FR-5, FR-6, FR-28, PRD section 5 "Plain language", PRD section 6.3; EXPERIENCE "Voice and Tone" and "Number, date and time formats".
- **Prevents:** the screen, the MCP server and the product's issue records saying different words or figures.
- **Rule:**
  - The rules core returns message keys and numbers, never prose.
  - `OcuDocket.Text` holds one renderer and one formatter. Every sentence and every displayed figure and date is produced there. A key is `<area or kind>.<thing>.<part>`.
  - A sentence is one plain string. A figure that must stand out is its own field, carrying its display text and its raw value (S-6). The screen never parses a sentence, never formats a number or a date, never adds amounts, and never sets HTML from the API.
  - Formats do not depend on context: dollars always show cents, and dates always show the year. Humidity is a whole percent rounded down (floored) wherever it shows, so one stored reading never shows two numbers; every other percentage rounds half up [AMENDED 2026-12-08, owner ruling U-128 under the owner's delegation]. A decision's deadline is the one field with a short form of its own, in its row and in the opened decision: the as-of date reads "Today" with the month and day, and any other date reads as weekday, month and day.
  - A clock time is its own field, an instant in UTC, and a sentence never holds one. One helper in the screen's shell shows it, after a label from the catalog, as an absolute time in the browser's time zone. The helper has one form, the date with the time. The time the list next starts fresh is the one field shown as a time alone, because it is never more than 30 minutes away. Nothing shows a length of time counted from now. The text written to the product's records gives a clock time in UTC and says so.
  - The screen's fixed strings are generated from the same catalogs.
  - Money is decimal in the rules core and a decimal string across every boundary, never a float.
  - The text written to the product's issue and option records comes from the same renderer, cut to the product's field sizes (128, 64 and 512 characters).

### AD-16: One sign-in everywhere, by the platform's tokens

- **Binds:** FR-3, FR-23, FR-29, FR-36 to FR-38, FR-41, FR-44, PRD section 5; D-2; answers PRD open questions 9, 10 and 15.
- **Prevents:** a second mode with no sign-in; sign-in code of our own on the server; a shared account a visitor can break; an account the image ships getting in.
- **Rule:**
  - Every install has the same two applications. `/ocudocket/` serves the screen's files through a dispatch class and is always anonymous (E-10). `/ocudocket/api` uses password authentication with the platform's tokens turned on, and no server session (E-61). It carries a resource that only the role `OcuDocket_User` holds, so no other account can use it.
  - Sign-in, refresh and sign-out are the platform's own calls, at `/ocudocket/api/login`, `/refresh` and `/logout`. OcuDocket writes none of them. The sign-in screen is the Angular app's.
  - A refused sign-in or a missing token is a bare 401. No class overrides the platform's login step, and the web gateway's account is left as shipped (E-62).
  - On a 401 from any call but the sign-in, the shell refreshes once. Refused again, it reads `sign-in.json`: with the demo sign-in on, it signs in with the shared account and repeats the call once; otherwise it shows the sign-in screen. No area handles a 401.
  - A tab that holds no token shows the sign-in screen and calls nothing but `sign-in.json`, on the demo too. The sign-in by itself is only for a tab that had signed in.
  - A refresh token that is used twice ends the whole sign-in (E-68). So the shell keeps the tokens in the tab's storage and shares them with no other tab, and calls that are refused together share one refresh. A reload of the tab finds them, so it keeps the sign-in and the view. After a sign-in, by the screen or by itself, the shell opens the address the tab was asked for.
  - Who decided is the account's full name where it has one, and otherwise its name. The press helper reads it once and stores it on the press record.
  - The channel is the header `X-OcuDocket-Channel`, with the value `screen` or `mcp`. Only the press helper reads it. Any other value, or none, is logged as "API".
  - The account a local install creates comes from the install's configuration and holds one role, `OcuDocket_User`. The API application grants what the API needs through the application role `OcuDocket_App`. Neither role is one of the product's.
  - The online demo is the same install with the demo setting on. Under that setting the installer does all of this before the capture, and nothing else ever sets it: it creates a shared account whose full name is "Demo visitor", with a password it generates; writes its name and password into `sign-in.json`, where they are public by design; gives every account the image ships, apart from the web gateway's, a long random password that it does not keep; turns the brake on wrong passwords off (E-65); and, last, turns on a password rule that refuses a change for the shared account and for every account the image ships (E-64). Every run of the installer under the demo setting lifts the rule first and sets it again last, a reload (AD-17) included.
  - A token sign-in takes no license unit (E-63).
  - A call may also carry the account's name and password as HTTP Basic, which the platform accepts on this application (E-66). The README's and the contract's examples use it, so each runs as one command. On the online demo task check 2 shows such a command in full, with the shared account from `sign-in.json`. The screen's own calls and the MCP server use tokens only.
  - Dashboards open under the product's own application, with IRIS BI turned on (AD-8). `OcuDocket_User` holds the portal's resource they need. Task 4 adds dashboards and edits no role and no application. A dashboard session takes one license unit for each account and address (E-67).
  - If the test named in the Confirm table passes, the API application joins the platform's portal sign-in group, so a dashboard opens with no second sign-in (E-67). If it does not, the dashboard asks for the same account once more, and on the demo the line beside its link gives the shared account's name and password. The skeleton decides this once.
  - OcuDocket calls the product as one service account that is not the superuser, holding `SC_SC_API_CRUD`, `SC_SC_API_Analytics` and select rights on OcuDocket's cubes (E-21). It holds `SC_SC_API_Datamodel_Admin` only while the installer runs (E-22). Its password is generated at install and is never in the repository.

### AD-17: One package, one installer, IPM from build step 0

- **Binds:** FR-32, FR-33, FR-35; the Docker install, the IPM install, every lane's instance.
- **Prevents:** a Docker install and an IPM install that differ; a port that moves; a manual step.
- **Rule:**
  - `module.xml` is the one package: the classes, the two web applications, the copies of the screen's bundle, of the Python packages, of `data/` and of `expected/`, and the calls to the installer (E-7).
  - The Docker path loads the pinned IPM release file offline and then loads the package, in the container's after-start command (its `--after`; E-1, E-6). The IPM path loads the same package. Both run the same installer (AD-12).
  - The installer runs every declaration (AD-2) and is safe to repeat. A repeated run creates only what is missing: it loads the dataset, the bill of materials and the recorded sample only when their rows are not there (AD-12), and it leaves a setting that already has a record. It creates roles before the applications that name them (E-8), and removes stale copied files (E-9). It starts nothing in the production until the package manager's own transaction has ended.
  - The after-start command writes nothing to standard error. On a volume that has a saved copy it loads nothing: a package version that differs from the installed one is refused with a plain message. With the flag `capture` still there, it installs nothing and writes no marker. It writes the ready marker last, on every start that finds a saved copy. The marker lives in the sibling folder (AD-12). The health check reads the marker.
  - One method in `OcuDocket.Core` says whether the instance is ready: on the Docker path the ready marker exists; on the IPM path the installer has ended.
  - `ci/stack.sh reload` is the only way new code, or a newly switched step, reaches an instance that has a saved copy. It restores, loads the package, restarts the instance, runs the whole installer again, and captures again. From that restore until the start after the new capture, the after-start command writes no ready marker, so the weather service makes no fetch and no command runs before the installer's first recompute. On the demo, a release is a new volume.
  - The volume's root must belong to the instance's own user (E-57). The image creates that folder, so a new volume takes its ownership from it.
  - `install.sh` holds no install logic: it checks Docker; picks free host ports once and pins them in `.env` (E-2; the web port, and with Superset its port); on its first run pins `COMPOSE_PROFILES=bi` unless `.env` already sets profiles; generates once, into `.env` and never printed, Superset's secret key, Superset's admin password and the read-only SQL account's password; starts the stack; waits for ready and then for Superset; and prints the addresses (with the trailing slash, E-12) and the accounts. The compose file also starts without `.env`, on a default port, and then without Superset. [AMENDED 2026-12-04, Story 8.5, owner ruling U-64 via orchestrator] With `OCUDOCKET_TABLEAU=1` in `.env` (an opt-in, read on any run) it also pins the Tableau port once (1972, or the next free port up to 2071), generates once the password of the read-only SQL account `ocudocket_tableau` into `.env` (mode 600, never printed), and pins `COMPOSE_FILE` to the `bi/tableau/compose.yml` override, which publishes the instance's superserver port on 127.0.0.1 only; without that line nothing of Tableau is pinned, generated, published or printed. [AMENDED 2026-12-13, Epic 31 decision sheet 2026-12-10, applied by the orchestrator after Epics 17 and 18 merged (veto U-190)]
  - Configuration reaches the installer as environment values with the prefix `OCUDOCKET_`, and as package defaults on the IPM path: the dataset, the as-of date, the account, the demo setting and the two intervals of AD-12.
  - From the skeleton on, CI installs the package the IPM way from a local artifact on a clean container of the required image, on every merge.
  - The Docker install job and the IPM install job end with the same check: sign in, read the status call and, once those features are present, one task figure and the number of open decisions, and compare them with `expected/`.

### AD-18: The screen is an Angular app, built outside the instance and served by it

- **Binds:** FR-3, FR-47, FR-48, PRD section 5; EXPERIENCE and DESIGN.
- **Prevents:** a front-end toolchain for each lane; a release tree CI has never installed; tokens or strings that drift from their sources.
- **Rule:**
  - Angular with the CDK, no component kit. Components are hand-built and named as EXPERIENCE and DESIGN name them. Routes are hash routes. A view's address carries the uid of what it shows and nothing else.
  - One designed layout, for windows 1024 pixels wide and wider. Narrower, the page wraps (S-4).
  - The screen follows the device's light or dark setting. There is no control for it (S-16).
  - Every control is a native control with a visible focus ring, and the large-amount step is a native dialog (S-14).
  - The guide names the first open item in one fixed order, a list in the guide's configuration. Its progress is kept in the browser for the session, and a restore does not clear it (S-3).
  - Five generators run before every build and fail it on drift: the color, type, spacing and radius tokens from the DESIGN front matter (S-20), strings from the catalogs, API types from the contract, the routes and home-view slots from the area folders, and the worked examples from `expected/`. Their outputs are never committed. [AMENDED 2026-12-05, Story 6.2, owner ruling U-67 under delegation: DW-161]
  - Fonts, icons and scripts are bundled, with the fonts' license texts. Nothing loads from another site. There is no web app manifest.
  - Node is needed for build and CI only. The built bundle is not committed on the build branch. The release tree carries it.
  - From the first story, CI assembles the release tree and runs the README's install from it, word for word.

### AD-19: Jobs and warnings

- **Binds:** FR-18 to FR-22.
- **Prevents:** a job waiting on the decision call; kinds disagreeing on what Confirm does.
- **Rule:**
  - A job's issue is raised by the product's KPI and has an analysis with no workflow task (E-47). Confirm is a command to the change item. A job never uses `completeissueworkflow`.
  - Confirm applies to the job's whole list (S-13). A row the job's rule excludes, such as a lot of packaging, stays listed with its note and is not acted on.
  - After Confirm a job's state is confirmed (AD-27). The strip lists open, confirmed and failed jobs, and only an open one has Confirm.
  - The pack-first list is a job with no `plan`: it has a candidate and an issue, and no Confirm.
  - A warning's issue has an analysis with no options and no action. It closes when its condition passes, by the "now" of AD-3. So a warning from the recorded sample never closes.

### AD-20: Feeds

- **Binds:** FR-22, FR-26, FR-30, FR-31.
- **Prevents:** a failed fetch breaking the screen; recorded data read as live; the feed and a press writing at once; a saved copy that holds live weather.
- **Rule:**
  - The weather fetch and its parsing run in Embedded Python, inside a service of the product's production. It retries, and a failure never raises past the service.
  - Each feed attempt, good or failed, is one command to the change item (AD-10). The command stores the readings and the feed event, recomputes, builds the cubes, and moves the state version.
  - The weather service makes no fetch until the instance is ready (AD-17), and makes one as soon as it is. After that it fetches every 10 minutes, a configuration value. So the saved copy holds the recorded sample, no live reading and no feed event, and after a restore the first fetch follows at once.
  - Readings are stored as `OcuHumidityReading` records with their source (weather source or recorded sample) and their time. Live readings never replace the recorded sample.
  - Humid periods are worked by the rules core from the stored readings and written as `OcuHumidPeriod` records by the candidate writer.
  - The health view covers the weather service: errors by type, total errors and total attempts, as a cube, a KPI and a place on Sam's screen (S-21). It says since when it counts, which is the latest restore. It shows counts and no share, so it reads right with one attempt. With no error, or no attempt yet, one line says so, and no empty table shows.
  - The "stale" mark on the humidity tile is task 3's, from step 1.

### AD-21: What backs "same answer everywhere"

- **Binds:** FR-1, FR-28, FR-39, FR-48, SM-4; PRD section 5 "Tested against the real thing".
- **Prevents:** a claim of an independent check that the tests do not make; an expected figure stated in two places.
- **Rule:**
  - The files under `expected/` hold the expected answers, for the snapshot date and for the Monday date. The tests, the README check and the task checks all read them, and nothing else states an expected figure. A check reads the files of the plug-ins that are loaded. A KPI's definition text lives in the catalog, and the README check compares the README with it.
  - The task checks compare only on the supplied dataset on the default as-of date. On any other, the API says that nothing is compared.
  - Check (a): the rules core must reproduce the frozen figures of the PRD's addendum.
  - Check (b): for every quantity that both a cube and the rules core compute, a test asserts they agree on a live instance.
  - Check (c): the second dataset's figures are compared with its files under `expected/`, which a person has reviewed once (S-7). [AMENDED 2026-12-13, owner decision (via the Contest Planner), reversing U-238: the original text restored; the five-kinds check (each kind lists a decision or its own no-decision reason, no 500) stays as an extra]
  - The rules core is also run over the CSV files and over the loaded tables, and the two must agree.

### AD-22: Tests cover the main consequence, in tiers

- **Binds:** every story; PRD section 5; S-1.
- **Prevents:** test time that grows with every story; lanes contending for instances.
- **Rule:**
  - Each requirement has an automated test of its main consequence. A test names a state, not its sentence, except for wording marked Fixed.
  - Tested in full: the reference figures; each action with its all-or-nothing rule; the README's install; the guide's route, also when it starts on a used list and when a restore happens with a browser open.

| Tier | Needs | Covers | Run |
| --- | --- | --- | --- |
| 1 | No instance | The rules core (`unittest`), the generators, component tests | Every story, in seconds |
| 2 | An instance, no issue flow | The adapter, the executor and the journal, API reads, the cross-route checks | Every story that touches them |
| 3 | An instance and the issue flow | One Approve for each decision kind, one Confirm for each job | On merge |
| Browser | A running stack | Playwright in Chromium, by area | On merge |
| Install | A bare container | The README's install from the release tree, timed on x64 Linux; the IPM install; the IPM install on an instance that holds other data, which must stop; the IPM install on an instance that holds the dataset with no bill of materials, which must succeed; a restore; a restore and a capture whose copy fails | On merge |

  - A test of a rule never starts an instance. A tier 2 test applies a plan through the executor directly.
  - A test file that needs a clean state starts from a restore, which took about 7 s on the development host (E-54).
  - Safari on a Mac and on an iPad, and Firefox, are checked by hand at the rehearsal. So is text at 200% on one view.

### AD-23: Parallel building: a skeleton, contract stories, owners, and a switch

- **Binds:** the order of epics and stories; every lane; PRD section 9.
- **Prevents:** two epics that each need the other's first story; two lanes creating one seam differently; a half-merged step in a release; lanes sharing an instance or a lock.
- **Rule:**
  - The skeleton epic (build step 0) is built by one lane. It creates every seam that the table "Seams and their owners" gives it, with its final name, and proves each with one thin working example. A signature test pins the seams.
  - Every later build step opens with a contract story that merges first. It adds the step's API calls to the contract, the shapes of its custom objects and tables, its engine functions and its interface additions. The step's features then fan out.
  - Every package, table, custom object, cube, KPI, production item, command, API area and screen area has exactly one owning story or epic. Only its owner edits it. A later step that must change an owned thing does so in its own contract story, which lists the owned files it edits.
  - Each plug-in names its step in `STEP`. The steps that can be switched are `0`, `1`, `2a`, `health-view`, `second-dataset`, `3`, `soft-goods` and `back-test`, and the scan fails on any other name. One file, `release/steps`, lists the steps that are switched on, and no story edits it. A plug-in of a step that is off is not loaded. An instance may switch on more steps through its configuration, which is how a lane and a test run a step that is not yet released.
  - Each lane has its own instance. The compose project is named after the worktree, and the wrapper picks a free port. There is no machine-wide lock.
  - `ci/stack.sh` is the only way a lane or a test starts a stack, and it caps how many start at once on one machine. The README's install is the one exception. Fixed test ports stay below the ephemeral range.
  - The must-ship lanes come first for runners and instances. The health view's lane opens when task 3 has merged, and its target is to complete with step 2a. Among the planned lanes the order, which is also the order they survive a cut, is: the health view, the second dataset, build step 3, the storm warning's soft goods figure, the back-test, the MCP server.

### AD-24: The online demo

- **Binds:** FR-36 to FR-38; answers PRD open questions 9 and 17.
- **Prevents:** a demo that exposes the product's pages; a demo that stays broken or stale; a setting that the first restore removes.
- **Rule:**
  - Caddy stands in front with automatic TLS. The instance is on an internal network and publishes no port.
  - The proxy passes only `/ocudocket/`, `/ocudocket/api`, the dashboard viewer under `/csp/sc` with the resources it needs, and, to the Superset service alone, the Superset report's page and the resources and calls it needs (FR-49). Every other path answers 404 at the proxy, Superset's sign-in, admin and user screens, SQL Lab, its chart and dataset editors and every API call that changes anything or runs a query other than the report's own included; the Superset passes are exact paths for that one report: its page, its static resources and only the read calls the page makes, with the same limits as the other public reads. Within the report's own read calls, Superset's refusal of a query that is not the report's answers 403. Superset is on the instance's internal network and publishes no port. [AMENDED 2026-12-06, Story 18.10, owner ruling U-64] [AMENDED 2026-12-06, Story 18.10, owner ruling U-105 under delegation]
  - While the instance restarts, the proxy serves a "starting fresh" page that retries by itself. It is served at the address that was asked for, with no redirect, and reloads that address, so the tab returns to the view it was on. During the daily install the host check has the proxy serve a second form of the page, which says roughly how long the install takes. For API paths it passes the error status through and serves no page, and the screen tries again. When no license unit is free for a dashboard, the product's application answers 403 (E-70), or 503 for a page session of the sign-in group (E-236, E-240). On a 403 or a 503 from the viewer's paths the proxy serves a page that says to try again in a minute. [AMENDED 2026-12-06, Story 18.8, owner ruling U-95 under delegation]
  - Until the release, the proxy holds a gate: a page of its own that sets a cookie. It is not HTTP Basic. The `Authorization` header belongs to the platform's token, and the proxy passes it through untouched. On an API path a missing gate cookie answers 403, so a 401 always comes from the platform.
  - The online demo's story owns `demo/` and nothing inside the instance, and it sets nothing on a running instance. What the demo needs inside the instance is the installer's, under the demo setting, before the capture (AD-16).
  - The host check of AD-12 runs each minute, from the host, through the proxy's own network. It also starts the container when it has stopped.
  - Once a day the host check installs again on a new volume, so the demo's saved copy is never more than about a day old. It does so at or after an hour set in the demo's configuration, the next time it finds nothing due or a restore due, and in place of that restore. It keeps the earlier volume until the new one is ready, and goes back to it when the install stops or is not ready in time.
  - The demo's release test tries, from outside and on every path the proxy passes, to sign in as each account the image ships with its shipped password, and to change that account's password. Every attempt must be refused. The test also checks on the demo's host, reading only, that no password of those accounts has changed.
  - A scheduled job in the repository's CI calls the demo from outside. It signs in with `sign-in.json` and reads the status call, the four task checks and the decision list. It alerts the owner when the demo does not answer, when a row of a task check is marked as a mismatch, when the status call says nothing is due and the number of open decisions differs from `expected/`, or when the saved copy is more than 36 hours old.

### AD-25: The MCP server

- **Binds:** FR-42 to FR-44.
- **Prevents:** a second copy of a rule or a sentence.
- **Rule:**
  - The MCP server is a Node package in `mcp/`, over stdio. Each tool wraps one call of the contract. It holds no rule and no wording of its own.
  - One reading is recorded with the owner (Story 29.2): `approve_decision` reads the decision once before its approve call and, after a `not-open` refusal, reads the decision list once and returns it beside the API's body as served; its guard lines (a missing or malformed uid, option or amount, each ending "Nothing was approved.") live in `mcp/src/lines.ts` and never state an option's amount or list the options. These are the tool's only calls and lines beyond the one it wraps. [AMENDED 2026-12-13, DW-566, Epic 29 decision sheet (veto U-181), applied by the orchestrator (veto U-190)]
  - It is new code, built directly on the MCP SDK. It uses no code of the owner's existing MCP servers and changes none of it.
  - It signs in with the platform's token call, with the account in its configuration, sends the channel header with `mcp` on each call, and on a 401 signs in again once.
  - It is not part of the install or of the IPM package. It runs on a person's machine.
  - The canned request is one script in `mcp/`. The automated test runs the same script.
  - There is no assistant demonstration (S-8). A model appears in the video only.

### AD-26: This spine holds invariants only

- **Binds:** this document.
- **Prevents:** a spine that records what was built (the prior project's grew to 654 KB).
- **Rule:** a story never appends as-built detail here. The code and the story records hold it. A change to a rule here is made through the architecture workflow, keeping AD numbers stable.

### AD-27: A candidate's identity and life

- **Binds:** FR-4, FR-10 to FR-12, FR-15, FR-16, FR-19 to FR-22; every kind, the reconciler.
- **Prevents:** a settled decision raised again by the next recompute; a press applied to another part's decision; a recompute of some kinds withdrawing the others.
- **Rule:**
  - A candidate's uid is its kind id and its subject, joined by two underscores. The module gives the subject: `all` for a kind that has one candidate, otherwise the uid of the part, or the humid period's source and start.
  - One class in `OcuDocket.Flow`, the candidate writer, is the only writer of a candidate record. It runs inside the change item after each recompute. Its match takes the one recompute's result (AD-10) and nothing else, and goes by uid. A command and the reconciler set a state, `issueUid` or `listedAt` only through it.
  - A state is one of: open, settled, confirmed, withdrawn, failed. A failed record keeps its cause beside the head: `action` or `product`. State is never a row of a plan and never an input of `detect`.
  - A command sets settled, confirmed or failed on its candidate before the recompute, so the writer's match never finds it open.
  - Returned and not yet a record: written as open.
  - Returned and open, or returned and confirmed: the record is updated in place and keeps its state and its issue.
  - Not returned and open, or not returned and confirmed: withdrawn.
  - Settled, withdrawn or failed, returned or not: nothing is written. It does not come back before a restore.
  - "Not returned" means the kind's condition is false. The pack-first list is returned on every recompute, also with no rows, so it is never withdrawn.
  - A failed decision, job or warning stays on the list or the strip, marked as failed. It is served from its record as it stood when it failed, without its rows, because rows are worked when they are read (AD-4) and would not match the record.

### AD-28: One shape for every decision, job and warning

- **Binds:** FR-5 to FR-7, FR-13 to FR-22, FR-42; the Decisions, Strip and Humidity areas, their components, the MCP tools.
- **Prevents:** each kind's lane adding fields to the contract, routes to an area class and components to another epic's folder; two servers of one warning.
- **Rule:**
  - The step 1 contract story fixes the shape's part for a warning, and the step 2a contract story the rest: the head (AD-6); facts, each a figure with its notes; options, each with a fixed id that is a name, a fixed number for the product, its labels, its effect before and after, its amount or none, its reason and its notes; and one list of rows.
  - The list is the rows behind the item's main number, which the kind's module names, total first, and the total is that number. For a job it is the rows Confirm acts on, with the rows its rule leaves out marked. A row carries the ids of the options that change it, and none where no option does. What an option changes outside this list, such as a setting, is stated in its effect.
  - Three more blocks exist: the two counts beside a share; the week-by-week table, which "order short parts" alone uses; and the pack list, which the step 3 contract story adds. The warning's part holds the soft goods block as optional from step 1 on. The storm warning's module fills it from one engine function when the scan finds that function. The step `soft-goods` adds the function in a module that names its step, with its settings, its catalog entries and its expected answers, and edits no file of step 1.
  - One class turns a record that carries the head into the shape. The Humidity area's warning, the strip, the decision list and a settled decision's copy all come from it.
  - A kind story adds a module, a catalog class, a declaration class, an expected-answers file, a README file and tests. It adds nothing to `contract/`, `OcuDocket.Api` or `web/`. A new block is added only by a step's contract story.

## Consistency Conventions

| Concern | Convention |
| --- | --- |
| ObjectScript | `OcuDocket.<Layer>.<Name>`, one class per file under `src/OcuDocket/`. Tests in `OcuDocket.Test.<Layer>`. Nothing in a `%`, `SC` or `Ens` package. |
| Python | Package `ocudocket`, snake_case modules. Entry points are called through `OcuDocket.Rules` only. |
| Kind ids | `shipping-rule`, `stop-buying`, `short-today`, `order-short-parts`, `move-suppliers`, `remove-expired-stock`, `pack-first-list`, `chase-overdue-shipments`, `storm-warning`. Used as is in the API, catalog keys and test names, and with underscores in module names. |
| Product-side names | Custom objects start with `Ocu`, and custom attributes with `ocu`. KPIs are `Ocu<Name>`. Cubes are `OcuDocket<Subject>`. Production items are `OcuDocket <Name>`. Roles are `OcuDocket_<Name>`. |
| Screen | Component and state names as in EXPERIENCE and DESIGN. Selectors start with `ocu-`. Sizes in rem. No string outside the catalog. |
| Ids | The product's `uid` everywhere. |
| Channels | "Sam's screen", "MCP server", "API". |
| Dates and times | Dates as `YYYY-MM-DD`. Instants as ISO 8601 in UTC with `Z`. Display forms come from the formatter, and clock times from the screen's one helper (AD-15). |
| Money and counts | Decimal strings with two places for money; integers for units and lines. |
| Errors | One error writer. A stable code and a plain message from the catalog. No raw error reaches a caller. One failure notice on the screen, with "Try again" (S-11). |
| State | Changes only through the change item, apart from press records, which the API writes. Reads never change data. |
| Configuration | `OCUDOCKET_` environment values, read by one class in `OcuDocket.Core`. Secrets only in `.env` on the host, never committed. |
| Generated files | Never committed. Line endings are LF. |
| Public text | PRD section 6.3 applies to every file. No product source is quoted; a product class is cited by name. |
| README parts | `README.md` is assembled from `docs/readme/NN-name.md` in name order (`ci/release-tree.sh`). Every block CI runs word for word carries a `<!-- ci-run: <name> -->` marker on the line above it. [ADDED 2026-11-30, Story 1.1] [AMENDED 2026-12-17, Story 30.19 (owner's README pass): the detail parts live under `docs/details/`, one file per moved part, linked from the README's "More detail" list with absolute main-branch links] |
| Sibling folder | Beside the data folder: `flag` (the pending capture or restore verb), `saved/` (the saved copy; `saved.tmp` while it is written), `capture-time`, `reset-number`, `restore-time`, `log`, `started` (the run identity before-start writes at every start, right after it removes `ready` and `failed`: the kernel boot id and process 1's start time in clock ticks, `<boot id>:<ticks>`, a part that cannot be read left empty; `install.sh` counts a `failed` file when `started` equals the identity it reads in the container now, and also when that current identity cannot be read or `started` has an empty part, so a real failure is never hidden; a missing `started`, or one of another run, marks the file as an earlier run's, and it is not printed), and `ready` or `failed` (the outcome the install and reset wait for). Only the before-start and after-start commands write it; `reset.sh` only writes `flag`. [ADDED 2026-11-30, Story 1.1] [AMENDED 2026-12-03, Story 2.8: `started`] |
| State version | The string `<resetNumber>-<changeNumber>`; the reset number comes from the sibling folder, the change number from `OcuDocket.Store.State` (its only writer; `Moved()` is called by Story 1.17's commands and by tests). [ADDED 2026-11-30, Story 1.1] [AMENDED 2026-12-02, Story 1.12] |
| Clock and context | `OcuDocket.Core.Clock.Now()` (instants) and `OcuDocket.Core.Clock.Ticks()` (durations only) are the only clock reads [AMENDED 2026-12-08, Story 12.5, orchestrator ruling (AD-3 option b)], and `ci/clock.py check`, run by `ci/static-checks.sh`, fails on any other. `OcuDocket.Core.Context` (dataset, as-of date, horizon, settings) is loaded once per request by the router and passed down; the envelope takes its as-of date and dataset from it (addendum E-127). [ADDED 2026-12-02, Story 1.12; AD-3, AD-10, AD-14, AD-17] |
| Instance state | `OcuDocket.Store.State` is the only writer of `^OcuDocket.State`: the change number (`Moved()`) and the changes-stopped flag (`StopChanges()`), both cleared by a restore; the status call reads `changesStopped` and the state version from it. [ADDED 2026-12-02, Story 1.12; AD-14] |
| Commands and presses | A command is a class extending `OcuDocket.Flow.Command` with its own `Run` (and `Action` for an action press), found by subclass query. Code outside the production sends only through the gate item `OcuDocket Gate`; the item `OcuDocket Changes` runs commands one at a time. `OcuDocket.Flow.Press` is the one press helper: it writes the `OcuDocket.Store.Press` record first, then sends, and the API answers from the record. Feed commands and reconciles have no press record (addendum E-115 to E-117). [ADDED 2026-12-02, Story 1.17; AD-2, AD-7, AD-10, AD-12, AD-14, AD-16, AD-17] |
| Test classes | `OcuDocket.Test.<Layer>.<Name>Test` classes ship in the IPM package and in every saved copy; tier 2 runs every class ending in `Test` outside `OcuDocket.Test.Tier3.` inside the installed instance. [ADDED 2026-11-30, Story 1.1; DW-3] [AMENDED 2026-12-02, Story 1.15] |
| Test tiers and seams | Tier 2 is every class `OcuDocket.Test.*Test` outside `OcuDocket.Test.Tier3.` plus every `ci/tier2/*.test.sh`; tier 3 is every class `OcuDocket.Test.Tier3.*Test` plus every `ci/tier3/*.test.sh`; both run through `ci/tier.sh 2|3`, which starts and takes down its own stack (tier 3 with no test prints `PASS tier 3: 0 tests`); before each script it prints the disk line of its stack, and after each script it removes any stack the script started (`OCD_STACK_STARTED`) and left behind, and only those, and runs `ci/stack.sh prune` [AMENDED 2026-12-14, Story 33.10, DW-770]. The MCP tests are every `mcp/**/*.test.mjs` outside `node_modules`, run by `ci/mcp-tests.sh` in the static job. Tier 2 runs on every change to instance code (`ci/instance-changed.sh`; an unknown base runs it); tier 3, the browser specs and the install tier run on merge. `ci/signature.py` with `ci/seams.txt` pins the seams, and only a contract story changes or removes a `ci/seams.txt` line; a story that adds a public member to an open seam (such as a `Formatter` method) adds its line in the same change [AMENDED 2026-12-07, Story 20.4, orchestrator ruling on DW-433]. In CI tier 2 runs as two parts, `ci/tier.sh 2 --part 1|2` (the classes and scripts at alternate sorted positions, never a committed class list), each on its own stack with the per-class settle and the unfinished-analysis checks [AMENDED 2026-12-13, Story 33.4, DW-635]. [ADDED 2026-12-02, Story 1.15; AD-22, AD-25, AD-26] |
| Contract files | `contract/common.json` (sign-in calls, the `X-OcuDocket-Channel` header, the envelope, the error shape), one `contract/<area>.json` per area, and `contract/codes.json` (every error code with its `x-http-status`). JSON, checked and bundled by `ci/contract.py` (standard library only) into `contract/ocudocket-api.json` in the release tree. `x-platform` is allowed in `common.json` only. Example calls are `x-codeSamples` on the operation. [ADDED 2026-11-30, Story 1.2] |
| Errors on the wire | The body is `{code, message}`, not enveloped. `not-found` 404, `not-open` 409, `changes-stopped` 409, `not-ready` 409 (a press while `SavedCopy.IsReady()` is 0, refused before its record) [AMENDED 2026-12-15, Story 30.8, DW-751: Contest Planner ruling, a refusal code of its own], `unknown-part` 404, `invalid-date` 400, `invalid-minimum-days` 400, `not-built` 501, `internal` 500, `no-outcome` 503, `invalid-request` 400. `not-found` also answers an unknown or withdrawn item; `not-open` also answers a stale amount shown or old value. A later code adds its `codes.json` entry, its `ErrorWriter` `Codes` entry and status line, and a `common.error.<code>` catalog entry. One writer: `OcuDocket.Api.ErrorWriter`. [ADDED 2026-11-30, Story 1.2; inbox U-4] [AMENDED 2026-12-03, Story 2.4: four codes] [AMENDED 2026-12-05, Story 9.1: two codes, two wider meanings] `invalid-minimum-days` also answers a change of the minimum days to a value other than 21, 14, 7 and 0 (Story 16.4, U-150) [2026-12-09]. |
| Step 2a calls and the press deadline | Four contract files hold the step 2a calls: `decisions.json` (the list, a decision, its rows, Approve), `strip.json` (the strip, a job's rows, Confirm), `log.json` and `settings.json` (the list and the minimum days change). A refused press is the error answer (409 `not-open`, `changes-stopped` or `not-ready` [AMENDED 2026-12-15, Story 30.8, DW-751]); a failed press is a 200 with `outcome: failed`. A press has one deadline, 50 seconds [AMENDED 2026-12-13, Story 33.6, Planner ruling under delegation: DW-676] (it was 45; basis in `Press.cls`: the sum 5 + 30 + 5 + `OutsideWait` 4 = 44 under 50; the cut at 46 - phi s after the press write against the issue's status leaving at 40.04-40.06 s; hosted check 5 at 41.39-43.00 s in 14 runs; the Deadline is at most the gateway's 60 s less 10 s, so 50 is the ceiling while the gateway's 60 s and the 10 s rule stand; the answer comes at most 1 + 50 + 2 = 53 s after the request arrived, 7 s under the gateway's 60 s, where 1 s is the time from the arrival to the record's write (measured about 0.3 s on a hosted runner) and 2 s is the most `Run` exceeds the Deadline by, `PressMarginTest` [AMENDED 2026-12-14, Story 33.10, Epic 33 retro A-7]), in `OcuDocket.Flow.Press.Deadline`, counted from the press record's write to the answer and at least 10 seconds under the web gateway's `Server_Response_Timeout` (60 seconds, measured); a press whose command was not sent or has not finished by then answers `no-outcome` 503, and may still be applied. `PressTest` reads the gateway's `CSP.ini` to pin the Deadline's 10 s margin, and `PressMarginTest` pins the answer's margin. The deadline is counted in whole seconds from `OcuDocket.Core.Clock.Now()`. [ADDED 2026-12-05, Story 9.1; AD-7, AD-10, AD-14, AD-28] On the screen, every press (Approve, Confirm, the minimum days) is sent through `PressLock.run` in `web/src/app/shell/press-lock.ts`, which waits 65 seconds (past the gateway's 60) and then releases the lock, offers the press again and shows the no-answer notice; a late answer is dropped and the press is never re-sent (owner ruling U-104 A-5). [AMENDED 2026-12-08, Story 16.3, DW-370] |
| Items of step 2a | The custom object `OcuCandidate` (step 2a, rank 2, carries the head, groups `kinds jobs`) holds every decision and job: the six head and cause attributes of `OcuHumidPeriod` and one attribute `detail`, a String of at most 32000 characters (measured on a stack: the product accepts it and it comes back whole through the data API and SQL; 32001 is refused), declared once and permanent (its value is updated in place while the record is open or confirmed, AD-27). `detail` is the item as catalog keys and typed values in one canonical JSON text (`python/ocudocket/items.py`: keys sorted, no space, defaults written out, `group` and `acts` added; rows, subject and every sentence are not stored), so no kind or job adds an attribute. A kinds or jobs module returns items of that interface (`items.GROUPS`, `DETAIL_LENGTH`, the typed values `money`, `number`, `count`, `date`, `text` and `at`, where `text` is allowed only in row cells, which are never stored, and is refused in every stored part [AMENDED 2026-12-06, Story 10.0, DW-286, owner condition U-81]; a row cell may also be `key`, `{"key": "<kind>.<thing>.<part>"}`, a catalog key of the item's own kind, allowed only in row cells and rendered into the cell's text and value by `OcuDocket.Flow.Shape` `RowsOf`, so a fixed sentence in a row (an overdue shipment's "longer than any delivery on record") comes from the kind's catalog, never as free text from the rules core [AMENDED 2026-12-11, Story 22.3, DW-569, runner ruling]; a stored parameter may also be `key`, `{"key": "<kind>.<thing>.<part>"}`, a catalog key of the item's own kind (never free text: U-81 stands), rendered by `OcuDocket.Flow.Shape` `Lay`/`TextOfValue` through the kind's catalog, so a stored sentence names its subject (a part's whole title, its unit words) from the kind's catalog, with one generic fallback key of the kind (`<kind>.subject.fallback`) for a title the catalog has no words for, a missing noun word falling back to the kind's own `unit.one`/`unit.many`, an unknown or other-kind key never served raw (no fallback: the item is refused) [AMENDED 2026-12-11, Story 23.1, orchestrator ruling (veto U-194)]; a stored `key` parameter's catalog entry may itself hold placeholders, filled one level deep by `OcuDocket.Flow.Shape` `Lay` from the other parameters of the same object (a typed value or a `key` without placeholders; never another `key` with placeholders, never free text: U-81 stands), and a placeholder whose parameter is missing refuses the item, so a stored sentence can carry the engine's units and day in a clause only some states show [AMENDED 2026-12-13, Story 26.0, runner ruling under U-194's conditions (veto U-220); wording corrected 2026-12-13, DW-657]; a week-table column (the item's `weeks`, the contract's WeekTable) may be a catalog key of the item's own kind or `{"key": "<kind>.<thing>.<part>", "fallback": "<kind>.col.<part>"}`, rendered by `OcuDocket.Flow.Shape` `WeeksOf` as the key when the kind's catalog holds it, else the fallback (a key of the same kind), neither: the item is refused, never a raw key [AMENDED 2026-12-11, Story 24.1, runner ruling under U-194's conditions, DW-612]; a money is a two-place decimal string, a float is refused); `plugins.detect` passes each candidate through `items.fields`, `plugins.plan` checks a plan with `items.check_plan` (operations set, create or delete; the uid of a create is `items.created_uid`, `<candidate uid>__<place>`; no value names a later create), and a plug-in id is at most 32 characters (`candidates.KIND_LENGTH`). The order of the decision list is `engine/deadlines.py` (today first and always, then this-week, then later; money at risk, deadline, uid), worked for the owner `step-2a-engine`. `OcuDocket.Flow.Shape` serves an item (`Item`, `ItemOf`, `DecisionRowOf`, `RowsOf`, `RecordTexts`) with the derived catalog keys, each `<kind>.<thing>.<part>` (AD-15), `<kind>.decision.title`, `.rows.label`, `.weeks.label`, per option `.option.<id>.name`, `.agree`, `.progress`, `.record` (and `.short` and `.reason` for the recommended one), for a job `.job.title`, `.job.figures`, `.job.sentence`, `.job.agree` and `.job.progress`, and `items.failed.<decision|job>-<action|product>`. An issue KPI of a kind subclasses `OcuDocket.Ops.CandidateKpiDeclaration` over the one generated head cube `OcuDocket.BI.OcuCandidateHeads`, filtered by kind (one head cube for each head object). A job may state `effect` lines as an option does (in `detail`, default `[]`, one checker); a job with a plan has `<kind>.job.confirmed` (the log entry's "Confirmed: …" text, rendered with the job's params) [AMENDED 2026-12-07, Story 10.6, lead ruling U-123]. [ADDED 2026-12-05, Story 9.2; AD-1, AD-4, AD-6, AD-13, AD-15, AD-27, AD-28] |
| Press answer sentence | The sentence an Approve's answer serves (UX-DR91: what was chosen) is the kind catalog's optional `<kind>.option.<id>.result` when it holds one, else that option's own label. No kind must supply the key. A Confirm's answer serves the optional `<kind>.job.result`, else `items.confirmed.job` (the contract's `confirmJob` example sentence) [AMENDED 2026-12-07, Story 10.6, U-123]. [ADDED 2026-12-06, Story 10.5, lead ruling; AD-4, AD-10] |
| Decision call path | The API process cannot read the service credential, so an Approve's `completeissueworkflow` call is made inside the production: the decisions area sends a `CompleteCall` command through the gate, and a job of the change item makes the one call (`Api.DecisionsComplete.Run`). A product error sends the `Refusal` command, which writes the outcome, unless the issue's status, re-read after the error answer, shows the decision was taken (`workflow action triggered` or `workflow action error`): the call then counts as made. `Issues.Complete` cuts any comment to 512 characters (inferred limit). [AMENDED 2026-12-07, Story 10.9, DW-431, lead] An Approve's press record is the one `Analysis.Decided` names: the `CompleteCall` whose `Target` is a press record `Pending` accepts for that command and uid, selected by its pending state, never by a message or row ID (AD-13); more than one candidate refuses `not-open`; `PressOf` then matches by press id, as Confirm does. This supersedes Story 10.5's ruling 2 (oldest pending). [AMENDED 2026-12-08, Story 12.4, orchestrator ruling (DW-412 b)] [ADDED 2026-12-06, Story 10.5, veto U-118; AD-8, AD-10] |
| Reconcile bounds | A reconcile catches errors per kind in step 1 and steps 3 to 6 (one kind's error never stops another kind or step 7; a step 2 cube error still stops the run). After `Budget` = 5 s from its start it starts no further kind's steps 3 to 6 or `Analyze` and leaves them to the next reconcile, which starts with the first kind left (no error; a budget-cut run fails no record whose analysis was never started) (5 + one product call's 30 s + the decision call's 5 s + `Action.OutsideWait` stays under the 50 s press deadline [AMENDED 2026-12-13, Story 33.6, Planner ruling under delegation: DW-676], and `Action.AwaitAction` ends by the press deadline less `OutsideWait`; the earliest cut (`Press.Deadline` - `OutsideWait` - 1 s of whole-second rounding = 45 s) stays later than the worst-case status leave (35 s hold + 5 s decision call), pinned in `ReconcileRulesTest` [AMENDED 2026-12-13, Story 33.6, Planner ruling under delegation: DW-676]; measured E-146: 41.03 s, Story 12.0). A kind the budget cut inside its analyses is the next run's first kind. A kind that keeps failing warns, and answers its error, at most once every 600 s; a suppressed repeat answers OK; the rate applies only once `SavedCopy.IsReady()`, so an install's reconcile answers every kind error. The memory (warnings and the next run's first kind) is the change item job's private global, emptied when the item starts. Steps 1, 2 and 7 and a product call already started are outside the budget. [ADDED 2026-12-07, Story 10.7, lead ruling; AD-7, AD-10] [AMENDED 2026-12-08, Story 12.0, unattended ruling (veto; DW-440, DW-436, E10 A-2)] |
| Reconcile bounds: re-raise recovery | The recovery of step 4b (AD-7) makes at most four product calls for a record, each through `Product.Client` with its own `Timeout` = 30 s (`OpenTimeout` unset, so the connect wait is the same; over 127.0.0.1): the data API status write `workflow` (then one read back), `closeissue` (then `EndLeft`'s wait of at most `EndedWithin` = 5 s for the analysis to end), the data API status write `open` (then one read back) and `runissueanalysis` (then `Reraise`'s wait of at most `RaisedWithin` = 5 s). Unbounded, that is 4 x 30 + 5 + 5 = 130 s after the budget (basis: the coded timeouts and waits; single-row reads not counted). Measured: `closeissue` of a waiting analysis answers after about 5 s (`EndLeft` 5.07 s; E-46), the other calls under 0.1 s, so a recovery takes about 5.1 s (Story 34.5). Bound: the first call starts only after `Recover`'s per-record `Spent` check; `closeissue` starts only while the run's budget has seconds left; the status write `open` and `runissueanalysis` start, and `Reraise`'s read-back wait goes on, only while the budget, not counting the close phase (`closeissue` and its wait, about 5 s, which a 5 s budget cannot cover), has seconds left (`Clock.Ticks()`). A recovery stopped between its calls is not resumed: it is a failed recovery, with a warning naming the call not started, and the record fails with the cause `product` in that run. Worst case with a recovery, stated as at most 80 s (veto U-250, kept by the owner's delegate): basis, every call at `Client.Timeout` = 30 s: the run's 5 s budget, inside which the status write `workflow` and the status write `open` must both finish (they share the one budget; `EndLeft` gets the budget left, `Reraise` the budget left plus the close phase), plus the close phase, `closeissue` at its 30 s timeout plus `EndedWithin` 5 s (measured 5.07 s for `closeissue` of a waiting analysis, E-46), plus one `runissueanalysis` call at its 30 s timeout started on the budget's last instant, whose read-back wait ends with the budget: 5 + 35 + 30 = 70 s, two calls (`closeissue`, `runissueanalysis`) at their full timeout plus the budget; 80 s is the safe bound first computed (5 + 5 + 35 + 5 + 30, the budget counted three times; DW-750). Step 7's close comes on top, as in a run without a recovery. That is more than "Reconcile bounds" allows; a press queued behind such a run can reach its deadline (the no-outcome check is DW-757, routed to Epic 33; a measured close-phase budget is DW-758, after the contest). Typical with a recovery: about 10 s (5 s budget at most, the close phase about 5.1 s, the other calls under 0.1 s). For AD-7's "no press names the issue", a pending press record counts only while it is younger than `Reconcile.PressHold` = 90 s (longer than the press deadline and `PressLock`, so that press has ended; an empty `PressedAt` counts as held). A listed decision the reconcile raised again (a re-raise warning names its issue) whose latest analysis is not ready `ReadyWithin` = 120 s after it was created fails with the cause `product` (AD-7's 120 s from `runissueanalysis`), unless such a press holds it; `FailDue` reports it so the timer queues that reconcile. [ADDED 2026-12-13, Story 34.5, owner via Contest Planner U-240 (Epic 32 retro A-10 R-1, R-3, R-4; DW-684), lead; worst case by unattended ruling, veto U-250; AD-7, AD-10, AD-3] |
| Log entry record | A record a plan attaches to a decision log entry (such as a pack list) is kept by `OcuDocket.Store.DecisionLog` and served by the `Log` area, and with a settled decision, under the key `record`, only when the entry has one, unchanged and unread (an opaque block). Epic 22 adds its shape to the contract under that key. A pack list's display text is rendered once by `Text.PackList` at `EntryOf`, then kept unchanged and unread. [ADDED 2026-12-06, Story 10.2; AD-9, AD-13, AD-28] [AMENDED 2026-12-10, Story 22.2, orchestrator ruling (veto U-178)] |
| Catalogs | One class per catalog under `OcuDocket.Text`, extending `OcuDocket.Text.Catalog`, with `Parameter Prefix` and its entries as JSON in `XData Entries`; keys are `<prefix>.<area>.<name>`, and one four-segment form, `<prefix>.option.<id>.<name>`, for the keys a decision kind derives for each of its options. Strings render through `OcuDocket.Text.Renderer`; figures through `OcuDocket.Text.Formatter` only. `ci/catalogs.py check` is the tier 1 lint. Tests pin word for word only Fixed strings. [ADDED 2026-11-30, Story 1.2] [AMENDED 2026-12-05, Story 9.2] |
| Envelope and status | The envelope carries `asOf` and `asOfText` (the display form). The status call's fields: `stateVersion`, `capturedAt`, `resetNumber`, `restoredAt`, `startsFreshAt`, `changesStopped`, `serverTime`, `features` (a flat list of strings). Areas extend `OcuDocket.Api.Area` and are found by subclass query; the router has no static route. [ADDED 2026-11-30, Story 1.2] |
| Flags and outcomes | The sibling folder's `flag` holds `capture`, `restore` or `reload`. `reset.sh` writes only `restore`; `ci/stack.sh reload` alone writes `reload` (and removes a stale `failed`). Before-start restores on `restore` and `reload`, captures on `capture`, and on any failed copy, a missing saved copy, or an empty or unknown flag writes one plain line to `failed` and keeps the flag. After-start runs the whole installer on `reload` and replaces the flag with `capture`. A capture's reset number is the larger of its epoch seconds and the previous number + 1. [ADDED 2026-11-30, Story 1.3; extends AD-12, AD-17] |
| Ready | `OcuDocket.Core.SavedCopy.IsReady()` is the one ready check: the `ready` marker when the sibling folder exists (Docker path), otherwise the step after the install has recorded `passed` for the install that ended last (the after-install record keyed to the `installEnded` record `Installer.Install()` writes in `^OcuDocket.Config`; IPM path), since AD-12 counts the install-time commands and the candidate wait among the installer's steps [AMENDED 2026-12-04, Story 3.0, unattended ruling: was the `installEnded` record alone, Epic 1 retro R-9]. After-start refuses a package version that differs from the installed one. [ADDED 2026-11-30, Story 1.3; extends AD-17] |
| Stacks | `ci/stack.sh` (`up`, `restore`, `reload`, `down`, `session`, `info`, `ls`, `cut` [AMENDED 2026-12-06, Epic 7 merge gate, DW-276: `cut` added, the stack seam line ratified as DW-195 was under U-71], `disk`, `prune` [AMENDED 2026-12-14, Story 33.10, DW-770: `disk` prints one line of disk and memory use for a run's log; `prune` removes dangling images and the build cache only on a GitHub-hosted runner (GITHUB_ACTIONS=true, RUNNER_ENVIRONMENT=github-hosted), never with -a]) is the only way tests start an instance: project `ocd-<worktree>[-name]`, a port from 24000-24999 pinned in `.env`, at most `OCD_STACK_CAP` (4) stacks. Tests never use a dev slot or port 52773. `up --bi` adds Superset. [ADDED 2026-11-30, Story 1.3; AD-22, AD-23] [AMENDED 2026-12-04, Story 8.5, owner ruling U-64 via orchestrator] |
| Datasets | A dataset is a folder `data/<id>/` holding the upstream license and `manifest.json`; its files are fetched at install, never committed. `ci/dataset.py check` checks the manifest. Only `OcuDocket.Product.Dataset` calls the product's loader, and it decides from the table counts whether to load, leave, load only the bill of materials, or refuse (addendum E-118). [ADDED 2026-12-01, Story 1.9; AD-8, AD-13] [AMENDED 2026-12-02, Story 1.16, U-7] |
| Dataset files | The dataset's files are never committed. When rows must be loaded, `OcuDocket.Product.Dataset` runs `ocudocket_io.dataset_fetch` (standard-library Python) through `Rules.Bridge`: each file comes from its manifest `source` at the pinned commit and is kept only when its SHA-256 equals the manifest's. Any failure stops the install before anything of the product is written; there is no fallback copy. A host cache outside git serves only CI's tier 1 tests and fixtures (addendum E-118). [ADDED 2026-12-02, Story 1.16; U-7, U-26] |
| Expected answers | Only at `expected/<dataset>/<as-of>/<owner>.json` as `{"figures": {"<name>": <value>}}`. Owner: a plug-in's id, `step-<n>-engine` (step n's engine), or an area for figures nothing works from the tables (`humidity`, `tableau-views`; for tests and checks, never the install). The install reads the loaded plug-ins' files and the engine file of each step that is on; ObjectScript reads them only through `Rules.Bridge` and works no figure. Figures use the declared default settings (DW-61, U-36; E-124). [ADDED 2026-12-02, Story 1.14; AD-1, AD-2, AD-21, AD-17] [AMENDED 2026-12-03, Story 2.1; DW-61, DW-63] [AMENDED 2026-12-03, Story 2.2; DW-94] [AMENDED 2026-12-05, Story 7.1, unattended ruling: area owner] [AMENDED 2026-12-09, orchestrator ruling: covers the tableau-views owner] |
| Rounded figures | A figure rounded from fractional units or dollars may differ from its expected file by at most 1, as PRD addendum section 1 allows, only when the figure's name matches its engine owner's `ROUNDED` pattern; `expected.check` applies it. Every other figure, and the two readers' agreement, compares exactly. [ADDED 2026-12-06, Story 9.4; AD-21, PRD addendum section 1] |
| Bare stacks | `ci/stack.sh up --bare` starts the required image with nothing installed, for the IPM tier (`ci/install-tier.sh --ipm clean\|manifest\|loaded\|other\|hash\|unreachable`, one case per call). [ADDED 2026-12-01, Story 1.9; AD-23] [AMENDED 2026-12-02, Story 1.16, U-7] |
| Python on an instance | The packages `ocudocket`, `ocudocket_io` and `ocudocket_tools` are copied each to its own folder under the manager directory's `python/` (never over the whole folder: IPM's own pip installs land there). OcuDocket installs nothing with pip and ships no wheel (`ci/layers.py`). ObjectScript reaches Python only through `OcuDocket.Rules.Bridge` (call a function, run a tool, scan plug-ins, list features); a float crossing it is an error. [ADDED 2026-12-01, Story 1.10; AD-1] |
| Step switch | `OcuDocket.Core.Config.Steps()` / `IsOn()` read `OCUDOCKET_STEPS` and the steps recorded at install from `release/steps`; step `0` is always on. ObjectScript plug-ins declare `Parameter Step`, Python modules `STEP`; the one subclass query and the plug-in scan skip switched-off steps, and the scan reads `STEP` without importing the module (AD-1's "reads no file" covers data inputs; inbox U-8). `KIND` equals the module name with hyphens. `ci/steps.py` checks step names. [ADDED 2026-12-01, Story 1.10; AD-2] |
| Stale copies | The installer removes files in its own copy targets (`Installer.Copies`, equal to `module.xml`'s copies) whose counterpart is missing from the module's source folder, and removes every copy after a refused first install; IPM's copy never removes stale files. [ADDED 2026-12-01, Story 1.10] |
| Declarations | A declaration extends one abstract type class in `OcuDocket.Ops` and declares its `Step`. Types run in AD-2's order plus seed records, and within a type by class name. Gates that write nothing run first, then declarations, then the dataset load (AD-12's order). A seed set short of its file's records is completed when every held record has the file's values; otherwise the install stops. A first install refused after declarations began says what may remain (U-10, U-34, DW-27; E-107, E-124, E-131). [ADDED 2026-12-01, Story 1.11; AD-2, AD-12] [AMENDED 2026-12-02, Story 1.16, U-7] [AMENDED 2026-12-03, Story 2.9, U-34] |
| Product adapter | `OcuDocket.Product.Client` is the one loopback HTTP client; `DataApi` and `DataModel` sit on it, keyed on `uid`. A product 404 becomes `not-found`, anything else `internal`; no product message is passed through. `Cubes.Build` is the one full cube build; production items are added through the production's configuration, never by rewriting the product's production class, and are re-checked on every installer run. [ADDED 2026-12-01, Story 1.11; AD-8] |
| Service account | `ocudocket_service` holds `SC_SC_API_CRUD` and `SC_SC_API_Analytics`, and `SC_SC_API_Datamodel_Admin` only while declarations run. Its password is new on every installer run and kept only in the credential store (`OcuDocket Service`); it is never committed, logged or printed. `OcuDocket_User` holds `%Ens_Portal:U` for the dashboards and must get 403 on the credentials page (`--adapter`). [ADDED 2026-12-01, Story 1.11; AD-16; inbox U-9] |
| Settings | Settings are records of the custom object `OcuSetting` (one attribute `settingValue`; the record's `uid` is the key), written by setting declarations only when missing (`minimum-days` = `21`; of step 1: `humidity-threshold` = `90`, `shortest-humid-period` = `12`, `storm-look-ahead` = `48`, whole numbers as text; of step 2a: `large-amount` = `10000.00`, dollars with two places as text, read by `OcuDocket.Flow.Shape` for the asks-first rule; of step 3: `unreliable-share` = `75`, a whole-number percent as text, whose words live in the move suppliers kind's catalog through the declaration's `CatalogKeys` [AMENDED 2026-12-12, Story 25.1, runner (Rule 20)]). [ADDED 2026-12-01, Story 1.11] [AMENDED 2026-12-03, Story 2.3] [AMENDED 2026-12-05, Story 9.2] `OcuDocket.Api.Settings` lists them by each declaration's `Place`, with text from its `CatalogKeys`; only `minimum-days` changes, through the command `OcuDocket.Flow.MinimumDays`. [AMENDED 2026-12-08, Story 16.2] The minimum days take only 21, 14, 7 and 0, the four the screen offers (`MinimumDays.Valid`; owner answer U-150, scope ruling U-153: the stored setting only, not the lots call's what-if `minimumDays`) [Story 16.4, 2026-12-09]. |
| Screen build and serving | The Angular workspace is `web/`; its generators write only to the gitignored `web/src/generated/` before every build and test, and `--check` fails on drift. `ci/release-tree.sh` builds `web/dist/`, the package copies it under the instance manager directory, and the anonymous `/ocudocket` application serves it through `OcuDocket.Api.ScreenFiles` (GET/HEAD of regular files in that folder only; addendum E-109 to E-111). [ADDED 2026-12-01, Story 1.4; AD-18] |
| Third-party licenses | Allowed: MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0, ISC, 0BSD, and compounds made only of these. Named build/test-only exceptions (`web/license-exceptions.json`): caniuse-lite (CC-BY-4.0, credited in `THIRD-PARTY-NOTICES.md`), lightningcss 1.33.0 with its platform packages (MPL-2.0), lru-cache 11.5.4 (BlueOak-1.0.0) — never in the repository, the release tree or the IPM package. The build keeps `extractLicenses`; the release tree carries `3rdpartylicenses.txt` and the fonts' license texts; `ci/release-check.sh` enforces it. Checked by `web/tools/licenses.mjs`. [ADDED 2026-12-01, Story 1.4; owner ruling U-6] [AMENDED 2026-12-05, Story 7.1, owner answer U-82] Data: the recorded weather sample and the live feed come from the US National Weather Service API (api.weather.gov, public domain), credited in `THIRD-PARTY-NOTICES.md`; no Open-Meteo data ships or is fetched. |
| Screen look | Every color is a generated `--color-<key>` property with a dark twin under `prefers-color-scheme: dark` (the generator fails on a missing twin); raw `brand-*` values are read only by `.docket` in `brand.component.css`. Text uses the ten type classes (figures with tabular numerals); icons come only from `ocu-icon` (lucide, imported nowhere else); one focus ring; no hover lift, no extra shadows, no fixed control heights (min-height only). The production build does not inline critical CSS, so a strict Content-Security-Policy can apply. `web/tools/lint-screen.mjs` enforces these. [ADDED 2026-12-02, Story 1.5; AD-18] |
| Shared screen components | The shell owns the shared components in `web/src/app/shell/` (status pill, primary and secondary buttons, the button pair with the no-change button first, figure link with required `controls`, back link, progress line, result and failure notices, banner, empty-state line, clock time, in-place content); views compose them and add none of their own. `clock-time.ts` is the screen's one date and time formatter. A test-only gallery build (`npm run gallery`, served by `web/tools/serve-dist.mjs`, never in the release tree) checks every component in light and dark. [ADDED 2026-12-02, Story 1.6; AD-18, AD-15] |
| Sign-in and session | The installer writes `sign-in.json` beside the screen's files on every run, as `{"demo":false}` or the demo form. The shell keeps the platform's tokens under one `sessionStorage` key; `ShellApi` is the one place a 401 is handled (one shared refresh, then `sign-in.json`), and a tab with no token shows `ocu-sign-in`. Logout is never refreshed, so a logout refused because the access token expired counts as signed out (AD-16; DW-43; addendum E-120). [ADDED 2026-12-02, Story 1.7; AD-16, AD-14, AD-17] |
| Demo setting | `OcuDocket.Ops.DemoSetting`, run by the installer only when `OCUDOCKET_DEMO` is 1, makes the shared account `demo` (only `OcuDocket_User`, a new password on every run) and applies the demo's account settings (U-27, U-31); a run that fails puts them back. Without it the image's accounts and settings are left as shipped. Committed text never says why the demo's settings exist and never carries a generated password (`ci/tests/tier-checks.test.sh`; addendum E-119 to E-123). [ADDED 2026-12-02, Story 1.13; AD-16, AD-24, AD-17] |
| Screen security headers | `OcuDocket.Api.ScreenFiles.SecurityHeaders()` puts a Content-Security-Policy, `X-Frame-Options: DENY` and `Referrer-Policy: no-referrer` on every answer of `/ocudocket/`. `script-src` never relaxes, because it protects the token; `style-src 'unsafe-inline'` and `base-uri 'self'` are the measured minimum for the Angular build (addendum E-113; owner veto items U-19, U-21). [ADDED 2026-12-02, Story 1.7; AD-16, AD-18] |
| App frame | The shell's `Frame` service is the one reader of the status call: it polls through `ShellApi` and once when the tab becomes visible, and gives areas the as-of text, the features, the changes-stopped flag, the state version and the one banner slot (the lowest-numbered banner wins). The last route is `**`, which opens home with banner 3. Browser specs never import `web/src/generated/` (a gate test enforces it; addendum E-128). [ADDED 2026-12-02, Story 1.8; AD-14, AD-16, AD-18, AD-22] |
| Step 1 calls | `contract/kpis.json`, `lots.json` and `humidity.json` hold six step 1 calls; their areas `OcuDocket.Api.Kpi`, `Lots` and `Humidity` answer `not-built` through `Area.NotBuilt()` until a task epic fills them. The next-expiring-lot call's path, parameters and fields and the dashboard's name come from `OcuDocket.Text.Calls`. Skip reasons are kebab-case (`expired`, `too-soon`, `empty`); the count key is camelCase (`tooSoon`). `TwoCounts` and the warning part are declared once in `humidity.json`. [ADDED 2026-12-03, Story 2.4; AD-14, AD-15, AD-28] |
| KPI read path | The Kpi area reads a KPI through one hop in the production: it sends a synchronous read request to a read-only production item that runs as `_Ensemble` (the service credential's reader), and that item calls the one reader `OcuDocket.Product.Kpis`, which uses only the product's documented KPI REST calls. This is how AD-4's "the Kpi area and the change item both call it" is met under AD-8: the API process (`sam`) cannot open the service password, which is kept in `SCSECONDARY`. The read path adds no store, no privilege and no edit under `OcuDocket.Flow` or `OcuDocket.Store`. [ADDED 2026-12-04, Story 4.1, orchestrator ruling U-54] |
| Shares from raw KPIs | AD-4's "the KPI's two raw values" means two raw KPIs, one for the count and one for the total (or one raw KPI expanded over a dimension), because the product answers two raw values only for a percentage KPI. No KPI is defined as a percentage, the product's rounded percentage is never served, and a share's KPI declaration names its total's KPI. [ADDED 2026-12-04, Story 4.1, orchestrator ruling U-54] |
| Soft goods hook | [ADDED 2026-12-05, Story 7.6, unattended ruling] The storm warning module offers `soft_goods(tables, context, steps)`, which answers nothing unless an engine module whose `STEP` is `soft-goods` is found by the scan and that step is on; that engine module exposes `soft_goods(tables, context)`. `detect` never adds the block itself, so the soft goods step (Epic 27, AD-28) edits no step 1 file. [AMENDED 2026-12-06, Story 7.5, unattended ruling] Task check 3 renders the block's fourth row from step 1 catalog keys (`humidity.task.soft-goods`, `.and`, `.exposed`, `.unit(s)`) and compares it with `expected/<dataset>/<as-of>/soft-goods.json` figures `soft-goods.units` and `soft-goods.value`; Epic 27 adds that file and edits no step 1 file. |
| Task-view events | A task check view reports the event its guide step names, with `checkSummary(check)` as the detail, once every call its step's done condition names has answered: `taskCheckLoaded(<task>)` from `ocu-task-check` for a view that loads on opening, or a named event (`taskTwoAnswered`) for a view whose answer needs a press. A failed load reports nothing. [ADDED 2026-12-06, Story 7.5, orchestrator ruling] |
| Test-stack weather pin | Every instance a test, tier or CI job builds sets `OCUDOCKET_WEATHER_SOURCE` to the stand-in source or `https://weather-source.invalid`; only an install for people (README, IPM, demo host) takes the default `https://api.weather.gov`. Present but empty means no fetch. `ci/hermetic.py` checks it. [ADDED 2026-12-06, Story 7.10, Epic 7 retro A-1] |
| KPI grid places | Each KPI declaration's `GridPlace` (the `Api.Kpi` list orders by it, then by class name) is fixed for the whole release: 1 expiring stock, 2 expired stock, 3 late sales orders, 4 overdue shipments, 5 on-time share (the wide tile, UX-DR76), 6 revenue by basket, 7 humidity (Epic 7), 8 shippable stock (Story 16.1, "the eighth KPI"). A new KPI takes the next free place after 8; no two declarations share a place. [ADDED 2026-12-04, Story 5.1, orchestrator ruling] |
| Task check rows | A task check that compares (`compared: true`) and has no rows reads as no data, neither a match nor a mismatch: the server's rule (`task_matches` is `None`) and the screen's summary (`checkSummary` no-data) agree, for every task. The answer keeps `{compared: true, rows: []}`. A reader that alerts on mismatches (Stories 18.6, 18.9) does not count it as one. [ADDED 2026-12-05, Story 8.4; AMENDED 2026-12-08, Story 16.1, DW-285 (owner: no data)] |
| KPI members by key | The product's expanded KPI read returns only `{label, value}`, the label being the member's name (measured 2026-12-06). A KPI whose rows meet an owner's file by key expands over a cube level whose member names are the keys (the on-time read: a `SupplierKey` level of `supplierId`), shows the name through its own lookup, and takes a share's rows from the total's members, a missing count member counting 0. Rows are never matched by name. [ADDED 2026-12-06, Story 10.8; AD-4, AD-21] |
| Rows clock-time field | A row's clock time in the rows answer (`contract/decisions.json` `Row`) is the optional `chasedAt`, an `Instant` in UTC: the chased mark's time, served by step 3 (Story 22.2) and shown by `figure-rows` through the shell's one clock helper after a catalog label (AD-15). A rows link and the week-by-week table may carry an optional served `hideLabel` (the open link's words); until it is served the link keeps its closed words and changes only `aria-expanded`. Both fields are additive and optional, so a step 2a server without them stays valid. [ADDED 2026-12-06, Story 11.3, orchestrator ruling U-102] |

## Stack

Checked on 2026-11-29 and 2026-11-30 against the npm registry, GitHub releases, nodejs.org and the image itself.

| Name | Version |
| --- | --- |
| Supply Chain Orchestrator Community Edition image | `2026.1-1.7.3` (IRIS 2026.1) |
| Embedded Python, in the image | 3.12.3, with `requests` 2.33.0 as shipped |
| InterSystems Package Manager (IPM) | 0.10.10, as a pinned release file |
| Python for tier 1 tests | 3.12 (3.12.16 current), `unittest` only |
| Angular and the CDK | 22.3.0 |
| TypeScript | 6.0.3 (Angular 22.3 accepts 6.0 only) |
| Vitest, for component tests | 5.1.2 |
| Node.js, for build, CI and `mcp/` | 26 LTS (26.13.1 current) |
| Playwright | 1.65.1 |
| OpenAPI, for the contract | 3.1 |
| Inter and Montserrat | The three font files of the mockups, SIL Open Font License 1.1 |
| Lucide icons, inlined | 1.84.0 |
| MCP SDK: `@modelcontextprotocol/server` | 2.4.0 |
| Caddy | 2.11.9 |
| Docker Compose | 5.x (developed on 5.7.1; 5.8.1 current) |

## Structural Seed

### A local install

```mermaid
flowchart LR
  browser["Browser"]
  client["MCP client"]
  weather["Weather source"]
  subgraph container["One container: the required image"]
    apps["Web applications: /ocudocket/ and /ocudocket/api"]
    pkg["OcuDocket package: ObjectScript shell and Python core"]
    prod["The product's production, with OcuDocket's items"]
    sco[("The product: data, cubes, KPIs, issues")]
  end
  subgraph volume["One volume"]
    live["Durable folder: the instance's data"]
    saved["Sibling folder: saved copy, flag, reset number"]
  end
  mcps["mcp/ over stdio"]
  browser --> apps
  client --> mcps
  mcps --> apps
  apps --> pkg
  pkg --> prod
  pkg --> sco
  prod --> sco
  prod --> weather
  sco --- live
  saved -. copied in by the before-start command .-> live
```

### The online demo

```mermaid
flowchart LR
  visitor["Visitor"]
  ci["Scheduled CI job"]
  subgraph server["Demo server"]
    caddy["Caddy: TLS, allow-list, gate, starting-fresh page"]
    inst["The same container, with the demo setting on"]
    check["Host check, each minute: restore when due, start if stopped, install again once a day"]
  end
  visitor --> caddy
  ci --> caddy
  caddy --> inst
  check --> inst
```

### Install, then restore

```mermaid
flowchart LR
  load["Load the dataset and the recorded sample"] --> compute["Recompute, build cubes, reconcile"]
  compute --> wait["Wait until every candidate is listed"]
  wait --> capture["Capture the saved copy, then ready"]
  capture --> run["Running"]
  run -->|a flag and a restart| restore["Before start: copy the saved copy in, reset number plus one"]
  restore --> run
```

### Inside every command from a person

```mermaid
flowchart LR
  run["Execute with the journal"] --> log["Log entry"]
  log --> recompute["Recompute, then write candidates"]
  recompute --> cubes["Build OcuDocket's cubes"]
  cubes --> moved["List the figures that moved"]
  moved --> version["New state version, outcome on the press record"]
  version --> queue["Queue a reconcile if a candidate was written or withdrawn"]
```

### Source tree

```text
/
  module.xml               the one IPM package
  docker-compose.yml       the instance's service on the required image with one volume, and the Superset service (profile `bi`, U-64) with its own volume, built from `superset/` [AMENDED 2026-12-04, Story 8.5, owner ruling U-64 via orchestrator]
  Dockerfile               thin: copies the package and the pinned IPM file, makes the volume's root
  install.sh               wrapper only
  reset.sh                 a local restore: the flag, then a restart
  .env.example
  docker/                  before-start and after-start commands, health check, pinned IPM release file
  superset/                the Superset service image: Dockerfile, superset_config.py, OcuDocket's IRIS engine-spec package [AMENDED 2026-12-04, Story 8.5, owner ruling U-64 via orchestrator]
  src/OcuDocket/           Core Rules Product Store Flow Api Text BI Ops, and Test
  python/ocudocket/        engine/ kinds/ jobs/ warnings/
  python/ocudocket_io/     the two dataset readers, the dataset fetch and the weather fetch
  python/ocudocket_tools/  the dataset generator and the back-test
  python/tests/            tier 1
  contract/                the API contract, one file per area, and the list of codes
  data/                    one folder per dataset, with its manifest; the recorded sample
  expected/                expected answers, by dataset, as-of date and owner
  release/steps            the build steps that are switched on
  web/                     the Angular app, the generators, browser tests by area
  mcp/                     the MCP server and the canned request
  demo/                    the demo host: compose overlay, Caddyfile, pages, the host check
  docs/readme/             README text, one file per area or kind
  docs/details/            detail moved out of the README, one file per moved part (Story 30.19)
  ci/                      stack.sh and the tier scripts
```

### Product-side things: owner and writer

| Name | What it is | Shape fixed by | Written by |
| --- | --- | --- | --- |
| `OcuSetting` | Custom object: one record per setting | Skeleton | The installer; the executor |
| `OcuHumidityReading` | Custom object: one record per reading or forecast hour | Step 1 contract story | The feed command; the installer (the recorded sample) |
| `OcuHumidPeriod` | Custom object with the head of AD-6: one record per humid period | Step 1 contract story | The candidate writer |
| `OcuFeedEvent` | Custom object: one record per attempt of the weather service | Step 1 contract story | The feed command |
| `OcuCandidate` | Custom object with the head of AD-6: one record per candidate decision and job | Step 2a contract story | The candidate writer |
| `ocuChasedTime` | Custom attribute on supplier shipments | Step 3 contract story | The executor |
| `OcuDocket Changes` | Production item, one job (AD-10) | Skeleton | |
| `OcuDocket Analysis` | Production item: the analysis process (AD-9) | Step 1 contract story; the decision half by the step 2a contract story | |
| `OcuDocket Reconciler` | Production item: the timer that queues the reconcile command (AD-7) | Step 1 contract story | |
| `OcuDocket Workflow` | The workflow operation the decision task needs | Step 2a contract story | |
| `OcuDocket Weather` | Production item: the weather service | Step 1, task 3 | |
| `OcuDocket_App`, `OcuDocket_User` | Roles | Skeleton | |

### OcuDocket's own tables and their owners

| Table | Owner |
| --- | --- |
| Instance state: the change number, the context, the times of the first and the latest press that counts (AD-12) since the saved copy, and whether an action has been applied since it | Skeleton |
| Press records | Skeleton |
| Decision log, with each settled decision's copy and pack list; change journal | Step 2a contract story |

### API areas and their owners

```text
/ocudocket/                     the screen's files, and sign-in.json
/ocudocket/api/                 login, refresh, logout: the platform's own
/ocudocket/api/v1/
  status                        Core          skeleton
  kpis                          Kpi           step 1 contract story
  lots/next-expiring            Lots          step 1 contract story; task 2 fills it
  humidity (and its warning)    Humidity      step 1 contract story; task 3 fills it
  decisions                     Decisions     step 2a contract story
  log                           Log           step 2a contract story (split from Decisions, AMENDED 2026-12-06, Story 10.2, DW-226: one prefix per area, AD-14)
  strip                         Strip         step 2a contract story
  settings                      Settings      step 2a
  feeds                         Feeds         the health view's lane
```

### Seams and their owners

| Seam | Created by |
| --- | --- |
| Install, the before-start and after-start commands, capture and restore, the ready marker and the one ready check, configuration, context, clock, state version, dataset manifest and readers | Skeleton |
| Python packages, bridge, plug-in scan, the step switch and `release/steps` | Skeleton |
| Product adapter: service account, data API client, declarations and their order, cube build | Skeleton |
| Change item, the command base class, press records | Skeleton |
| API router, the two applications with token sign-in and the API application's resource, envelope, error writer, status call, contract layout and its common file | Skeleton |
| The demo setting inside the instance: the shared account, `sign-in.json`, the one button, the two system settings, the shipped accounts | Skeleton |
| The way in for dashboards: IRIS BI on `/csp/sc`, the portal's resource in `OcuDocket_User`, the sign-in group if its test passes | Skeleton |
| Text: catalog, renderer, formatter; the screen's clock helper | Skeleton |
| Screen shell, the sign-in screen, the 401 rule, the refetch in place, the five generators [AMENDED 2026-12-05, Story 6.2, owner ruling U-67 under delegation: DW-161], the header with the line on when the list starts fresh, the banner slot, the restore notice, the home-view slots | Skeleton |
| Test tiers, `ci/stack.sh` with its reload, `reset.sh`, CI jobs, the release-tree job, the timed x64 install, the IPM install job | Skeleton |
| Engine: stock, the can-ship rule, the next-expiring lot, on-time share, longest delivery on record | Step 1 contract story |
| KPI plug-in and the one reader of KPI figures, `kpi-tile`, `task-check` with its three marks, the guide strip and the collection of guide steps, expected-answers files | Step 1 contract story |
| Issue seam for a warning: the head, the one recompute, the candidate writer, the analysis item with no task, the reconciler, the queue item's poll interval, the class that turns a head record into the shape; the three humidity shapes; the storm warning's settings | Step 1 contract story |
| Engine: supply against need day by day, cover, short parts | Step 2a contract story |
| Executor and change journal (set, create and delete, each with its put-back) | Step 2a contract story |
| `OcuCandidate`, the shape of AD-28, the decision half of the analysis process, Approve and Confirm, the decision log with its copies, the decision and strip components | Step 2a contract story |
| Engine: order lead time, order-by date, supplier choice | Step 3 contract story |

### What can run side by side

| After this merges | These can run as separate lanes |
| --- | --- |
| Skeleton | The step 1 contract story |
| Step 1 contract story | Task 1; task 2; task 3; task 4 with the dashboards; the step 2a contract story |
| Task 3 | The health view |
| Step 2a contract story | Each decision kind of 2a; each job of 2a; settings; the decision log's views; the online demo; Part 1 of the guide |
| Step 2a | In the order of AD-23: the second dataset, once its bonus is defined; the step 3 contract story, then each kind and the job of step 3; the storm warning's soft goods figure; the back-test; the MCP server |

## Capability → Architecture Map

| PRD feature | Lives in | Governed by |
| --- | --- | --- |
| 4.1 The as-of date | `OcuDocket.Core`, `OcuDocket.BI`, the install | AD-3, AD-5, AD-12 |
| 4.2 Sam's screen and the decision list | `web/`, API areas Decisions and Strip, the candidate records | AD-4, AD-6, AD-14, AD-15, AD-18, AD-27, AD-28 |
| 4.3 Deciding | `OcuDocket.Flow`, `OcuDocket.Store` | AD-7 to AD-11 |
| 4.4 The five decisions | `ocudocket/engine/`, `ocudocket/kinds/` | AD-1, AD-2, AD-4, AD-11, AD-28 |
| 4.5 The strip | `ocudocket/jobs/`, `ocudocket/warnings/` | AD-2, AD-19, AD-28 |
| 4.6 The decision log | `OcuDocket.Store`, API area Decisions | AD-9, AD-10, AD-13 |
| 4.7 The four tasks, task checks | `OcuDocket.BI`, API areas Kpi, Lots, Humidity | AD-4, AD-5, AD-20, AD-21 |
| 4.8 Data feeds and their health | `OcuDocket.Flow`, `OcuFeedEvent` | AD-3, AD-20 |
| 4.9 Install, settings, restore, IPM | `module.xml`, `OcuDocket.Ops`, `docker/`, `OcuSetting` | AD-12, AD-17 |
| 4.10 The online demo | `demo/` | AD-12, AD-16, AD-24 |
| 4.11 Second dataset, back-test | `data/`, `python/ocudocket_tools/` | AD-12, AD-21 |
| 4.12 OcuDocket's REST API | `contract/`, `OcuDocket.Api` | AD-14, AD-16 |
| 4.13 The MCP server | `mcp/` | AD-25 |
| 4.14 The guide | `web/` | AD-14, AD-18, AD-22 |

## Confirm on a running instance before a story relies on it

The skeleton's rows have their results in addendum section 6 (an E-id, or pending: DW-11 for the 36-hour saved copy); rows that name a later story are checked by that story, and its result is added to the addendum. [AMENDED 2026-12-02, Story 1.15] [AMENDED 2026-12-04, Story 3.5]

| Not yet tested | Checked by |
| --- | --- |
| A call with HTTP Basic on the API application: the license units it takes and for how long, also through the demo's proxy. If it holds a unit for more than a moment, the demo does not show the command and the Contest Planner is told | Skeleton; step 2a, online demo |
| A saved copy 36 hours old, which is the bound the demo's daily install sets, and the oldest one the skeleton can reach before the release, for a local install. In each case, what the product's two daily tasks do to it | Skeleton |
| A dashboard rendering in a browser, opened through the proxy's allow-list, the license units that 10 and 30 dashboard sessions take through the proxy, and how long a unit stays held after a session ends. The test records whether sessions that reach the instance from the proxy's one address share a unit, and up to how many | Step 1, task 4; step 2a, online demo |
| The gate's cookie and the token sign-in together in a browser, and what the proxy and the screen see in the seconds of a restart | Step 2a, online demo |
| The weather source's forecast call, its failure rate, and its terms against a fetch every 10 minutes | Step 1, task 3 |
| Two withdrawals in one reconcile, and more than two presses at the same moment | Step 2a contract story; step 2a, online demo |

## Deferred

| Deferred | Why it can wait | Revisit when |
| --- | --- | --- |
| CI runners: hosted or self-hosted, and how many | An operational call for the Contest Planner, sized from the tiers of AD-22; the jobs have hosted x64 run times (addendum E-126) | A hosted run comes near a job's cap (the caps and their basis are in `.github/workflows/ci.yml`) [AMENDED 2026-12-02, Story 1.15] [AMENDED 2026-12-04, Story 3.5] |
| The two restore intervals, 10 and 30 minutes | They are configuration values (`OCUDOCKET_FRESH_AFTER`, `OCUDOCKET_FRESH_CAP`); the code's defaults carry them, and the demo's deploy sets neither | [DECIDED 2026-12-16, owner (`epic-30-demo-reset`), recorded by Story 30.4] The demo resets 10 minutes after the last change and no later than 30 minutes after the first change; nothing is restored while nothing has changed. The rehearsal (two fresh AI browser agents, 2026-12-16) met no reset mid-route. Story 30.2 moved the code default of the first from 5 to 10 |
| The second dataset's stories | No story starts before its bonus is defined | The bonus is published |
| A Windows rehearsal | The README says Windows through WSL 2 is not tested | A Windows machine is found |
| The status of idea DPI-I-772, which the health view's bonus rests on | It must still be Community Opportunity when the work starts | Checked again before the health view's story starts |
| A storm warning from the weather source that one forecast drops and a later forecast brings back with the same start | [AMENDED 2026-12-06, Story 20.4, owner ruling U-110; AMENDED 2026-12-07, built by Story 20.5 (split, U-120)] It is withdrawn only after two good fetches in a row no longer hold its humid period (a failed attempt counts for neither), so one dropping fetch followed by one that holds it again keeps it open (Story 20.5; the stored readings keep the previous good fetch's forecast rows, bounded by FeedRetention); once withdrawn, it does not come back before a restore (AD-27). On the demo a restore or the daily install brings it back | The live warning matters beyond the contest |
| The hour of the demo's daily install (a UTC hour, compared with the status call's `serverTime`; Story 18.5) | It is a value in the demo's configuration | The Contest Planner names it in the release procedure |
| The audit records that refused requests write on the demo (E-73) | A restore clears them, and each release starts a new volume | The online demo's story: the host check watches the volume's free space |
| The shapes of the custom objects and tables | Each belongs to the contract story named under Structural Seed. The names and the head are fixed here. The shapes of step 1's three (`OcuHumidityReading`, `OcuHumidPeriod`, `OcuFeedEvent`) are fixed by Story 2.3 (E-130); the rest wait for their contract story | That contract story |
| The recorded sample's values (PRD open question 16) | They are read from the sample file itself | [DECIDED 2026-12-05, Story 7.1] Recorded 2026-12-05T18:31:22Z from NWS gridpoint CTP/109,38 (forecast update 18:21:05Z, station KCXY): one humid period, start 2026-12-07T02:00:00Z, 12 hours, highest 100; stated in `expected/supplied/2026-12-11/humidity.json` |
| A humid period already under way when the forecast is read | One implementation, in the storm warning's module, so two units cannot diverge | [DECIDED 2026-12-05, Story 7.6, unattended ruling] Humid hours already past that the stored forecast holds count toward the shortest humid period; the period's start and length are those of the whole run; hours before the first hour any stored forecast of the source holds are not known and do not count, so a live period under way keeps its start across fetches (FR-22: a warning leaves the strip only when its period has passed). [AMENDED 2026-12-05, Story 7.3, DW-247] Recorded in `storm_warning.py` and the addendum; the PRD records it |
| Build step 7 | Not specified by the PRD | Each item gets its own specification |
| How the release tree becomes what a juror clones or downloads (e.g. a public default branch that CI commits from the release tree); until decided, a source checkout needs `bash ci/release-tree.sh` first, and `install.sh` says so (DW-36, AD-18) [ADDED 2026-12-01, Story 1.4] | Publishing is the owner's call; the build and the install already work from the release tree | Before the release (Epic 30) or when the owner decides DW-36 |
| Whether a screen reader announces a notice that appears with its text already in its live region (DW-40) [ADDED 2026-12-02, Story 1.6] | Needs a person with a screen reader; the components follow the common live-region pattern | Before the release, or when the owner checks DW-40 |
| How the release tree becomes the repository a juror clones [ADDED 2026-12-03, owner ruling U-35 via DW-36] | Decided: the public default branch is the release tree. CI assembles and checks it (`ci/release-tree.sh`, the tree CI installs from); nothing lands on `main` except as the release step the owner approves each time, and no workflow pushes to `main` by itself (AD-18) | Epic 30's release story (30.5), with the release runbook's procedure, including whether `main` shows only release commits or the full build history |
| Which commit is judged, and what may change after the code freeze [ADDED 2026-12-14, contest staff ruling in the announcement comments, relayed by the Contest Planner] | Decided: the judged code is the repository's latest commit on or before Sunday, December 20, 2026 (code freeze 11:59 PM Eastern, 8:59 PM Pacific), so the release is on the public default branch well before then. After December 20, only README-only commits reach that branch (the completed survey, article and video bonus rows, under the owner's completed-only bonus table rule), until the end of the day on December 27, 2026; no code, test or other file changes | Story 30.5 writes it into the release procedure |
| Whether a failed Approve queues a reconcile (DW-418): AD-7 says a reconcile follows every command that writes a candidate; Story 10.5's failed path queues none, because one closed the issue before it could read 'workflow action error' (measured) | Until the next reconcile a failed decision still counts in its kind's KPI; nothing is lost [ADDED 2026-12-06, Story 10.5] | RESOLVED 2026-12-08, Story 16.3 (DW-418, orchestrator ruling): a failed Approve waits for 'workflow action triggered' (AwaitAction, as the done path does, AD-9) and then queues the reconcile, so the product reads the failure before the issue closes (AD-7 holds unamended) [AMENDED 2026-12-08, Story 16.3] |
| An Approve's moved figures and KPIs over the candidate head cube (DW-417): only the reconcile builds that cube, after the answer, so such a KPI never shows as moved | The KPI is right after the reconcile; only the answer's list of moved figures lacks it [ADDED 2026-12-06, Story 10.5] | Epic 10's decision sheet decides it |
