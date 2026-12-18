# Epic 15 Context: The pack-first list

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Sam sees which lots to pack first this week: the lots that leave shippable stock within the next seven days, in the order they leave it, with how much of them this week's need will use. The list must use exactly the same can-ship rule as the next-expiring-lot API, so the two never disagree. It is a list only: it has no Confirm, changes no stock and writes no log entry. The epic adds it as a job plug-in with no `plan`, on top of the Epic 9 contract, the Epic 10 server and the Epic 11 strip. It also carries a fix inserted by an owner ruling: every humidity figure is rounded down to a whole percent wherever it shows, so one stored reading never shows two numbers.

## Stories

- Story 15.1: List the lots to pack first this week, by the next-expiring-lot rule
- Story 15.2: Show humidity rounded down on every screen

## Requirements & Constraints

**Pack-first list**
- Holds the lots whose last day to ship under the current minimum days is the as-of date or one of the next 6 days, ordered by that day; each row has part, units, value and that day.
- For any part, the first lot of that part on the list is the lot the next-expiring-lot function returns at the current minimum days (a tier 1 test compares them). The list adds no rule of its own.
- States how many of its units this week's need is expected to use, worked from the engine's need (Epic 9).
- Reference figures live only in `expected/`; no test, catalog or README states one. As of 2026-12-11: 5 lots, 4,457 units, $28,178.00, need uses 308. As of the Monday date 2026-12-14: 14 lots, 12,897 units, $86,743.00, need uses 3,424.
- The 14-day figures are worked from the rules core in a tier 2 test (minimum days set to 14 by an applied plan) and recorded in `expected/` once reviewed, under figure names that carry the minimum days (like `stock.shippable.14.units` for the eighth KPI), so Epic 13's same-command check can compare them.
- Returned on every recompute, even with no rows, so it is never withdrawn; with no qualifying lot the strip shows "0 lots".
- No Confirm, and a Confirm naming it is refused. It changes no stock and has no log entry. It is backed by one product issue, raised by its KPI, with an analysis and no workflow task.
- Follows every action: after the minimum days changes (shipping-rule decision, Settings) it shows its new values in the same command.
- A `docs/readme/` file describes the list and its rule and says it uses the same rule as the next-expiring-lot API; the README check finds its figures equal to `expected/`. Public text quotes the engine's figures as the screen shows them, never a hand-worked figure.

**Humidity rounding (owner ruling U-128, closes DW-423)**
- Every humidity percentage the server formats is rounded down (floored) to a whole percent through one formatter method in `OcuDocket.Text`; no humidity format rounds half up. Every other percentage (shares, on-time) keeps rounding half up.
- A stored 95.6 reads 95% everywhere it shows: the storm warning's title and facts, the humidity tile, task check 3's rows, the humidity KPI's served figure, the README answer row, and the MCP answer where one exists. A test fails if any place shows 96%.
- Update `expected/` and README text wherever a figure changes; the stated-figure scan must pass. The spine and UX humidity rows already read "rounded down everywhere"; close DW-423 with the story's evidence.

## Technical Decisions

- **Plug-in by convention:** one module `python/ocudocket/jobs/pack_first_list.py` with `KIND = "pack-first-list"`, `STEP = "2a"`, `detect` and no `plan`. Add a catalog class, a declaration class (an issue KPI subclassing the candidate KPI declaration over the shared head cube, filtered by kind), an expected-answers file per dataset and as-of date, a README file and tests. Add nothing to `contract/`, `OcuDocket.Api` or `web/`, and edit no shared list.
- **Candidate uid** is `pack-first-list__all`: one candidate, subject `all`.
- **One implementation per quantity:** the can-ship rule, the next-expiring-lot function and need/supply all live in `ocudocket/engine/`; the job calls them and adds none. A lot of quantity 0 is never stock. A lot expiring on the as-of date cannot ship at any minimum days.
- **Rules core purity:** standard library only; reads no clock, file, network or environment value; money is `Decimal` in the core and a two-place decimal string across boundaries, never a float; returns message keys and numbers, never prose.
- **Item shape:** `detect` returns items through `items.fields`. Stored `detail` is canonical JSON of catalog keys and typed values; rows are never stored and are worked at read time from the rules core, total row first. Job catalog keys: `<kind>.job.title`, `.job.figures`, `.job.sentence`.
- **Expected answers:** only at `expected/<dataset>/<as-of>/<owner>.json` as `{"figures": {...}}`, owner = the plug-in id. Checks read the files of loaded plug-ins only. A rounded figure may differ by at most 1 only when its name matches the engine owner's `ROUNDED` pattern; everything else compares exactly.
- **Candidate life:** the candidate writer is the only writer of the record. A job with no `plan` is refused on Confirm by the existing Epic 10 path; the strip serves it without Confirm.
- **Server writes every sentence and formats every number** (`OcuDocket.Text` renderer and formatter). Dollars always show cents.
- **Context:** the as-of date, horizon and settings are loaded once per command; a settings change reloads the context before the recompute.

## UX & Interaction Patterns

- The strip row is already built by Epic 11: a job-row with a "List" pill, the title "Pack these lots first this week", figures such as "5 lots · 4,457 units · $28,178.00", the muted sentence "This week's need is expected to use 308 of these units." and "See the lots". No Confirm and nothing in its place; only the states closed and open.
- With no lot to pack, the figures read "0 lots", the row stays and the sentence is hidden.
- In the strip it sits second, after "Remove expired stock". The guide's "Next" line skips it, and the vocabulary calls it a list, not a job.

## Cross-Story Dependencies

- Builds on Epic 2 (can-ship rule, next-expiring-lot function, step 1 `expected/`), Epic 9 (contract, item shape, need and supply engine), Epic 10 (candidate writer, Strip area, Confirm refusal for a job with no plan) and Epic 11 (strip row, fixtures).
- Epic 13's tier 3 test of the 14-day option checks the pack-first list's 14-day values from its `expected/` file once loaded. Epic 16 (Settings) also moves it.
- Epic 19's guide route needs the pack-first list merged.
- Story 15.2 is independent of 15.1. It touches the humidity formatter and figures built by Epics 7 and 20 (Story 20.4 added the rounded-down form beside a "{n}% or more" rule).
