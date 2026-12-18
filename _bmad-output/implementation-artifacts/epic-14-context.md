# Epic 14 Context: The "remove expired stock" job

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Sam confirms, in one press from the "To do and watch" strip, the removal of every expired lot from stock on hand, while the one Packaging-category lot (most likely a data error) stays listed with a note and is never acted on. The epic adds the first real job on top of the step 2a machinery Epics 9-11 already built (the decisions contract, the candidate writer, the executor and journal, Confirm through the change item, the strip and the Approve/Confirm screen flow), so it is a plug-in story: new files found by convention, with the Story 10.3 test-only job as the worked example.

## Stories

- Story 14.1: List expired stock, leave the packaging lot out, and remove the rest on Confirm

## Requirements & Constraints

- **Figures, supplied dataset, as of 2026-12-11:** 8 expired lots, 5,091 units, $24,600.50, each row with part, units, value and expiry date. The Gift Basket & Wrap Set lot (Packaging, 1,766 units, $5,298.00) is marked left out, listed last, outside the total, with the note "Packaging with an expiry date may be a data error." The job's figures, total row and amount are what Confirm removes: 7 lots, 3,325 units, $19,302.50. Row sentence: "1 packaging lot is left out."
- **Monday date (2026-12-14):** 10 lots, 7,691 units, $34,520.50 listed; 9 lots, 5,925 units, $29,222.50 removed. Both dates' figures live only in `expected/`; tests, the README check and task checks read them from there.
- **Confirm:** acts on the whole list (no row selection). $19,302.50 is over the large-amount setting, so the screen asks first with "Agree to remove $19,302.50"; declining changes and logs nothing. Every Confirm carries the amount shown, on every channel.
- **After Confirm:** expired stock falls 5,091 to 1,766 units; answer "Done. You confirmed "Remove expired stock". Expired stock: 5,091 units → 1,766 units."; log entry "Confirmed: 7 lots" with that effect. The job stays in the strip as confirmed, with no Confirm, still listing the packaging lot with its note, its figures reading 0 lots, 0 units, $0.00. A second Confirm is refused (409 `not-open`).
- **All or nothing:** a forced failure partway must leave every lot reading back as before (tier 2, through the executor directly). A failed Confirm is stated plainly, logged, and the job stays marked failed.
- **Task check 4:** once the job is confirmed, the expired-stock row reads "Changed since the last reset", not "Differs from the README".
- **Product writes:** only through the product's documented data API; no direct table write. The lot change is one of the two the data API test proved (quantity set to 0, or delete and recreate with the same uid); the story chooses one and records why. Setting quantity to 0 through the executor has already been exercised; a lot of quantity 0 is not stock to any cube, KPI or rule.
- **Tests:** tier 1 (rules core, both dates, against `expected/`), tier 2 (executor put-back), tier 3 (one Confirm on a fresh list). Tests assert states, not sentences, except Fixed wording.

## Technical Decisions

- **Plug-in files only.** Add `python/ocudocket/jobs/remove_expired_stock.py` with `KIND = "remove-expired-stock"`, `STEP = "2a"`, `detect` and `plan`; a catalog class under `OcuDocket.Text`; a declaration class (its issue KPI subclasses `OcuDocket.Ops.CandidateKpiDeclaration` over the shared head cube, filtered by kind); an `expected/supplied/<as-of>/remove-expired-stock.json` per date; a `docs/readme/` file; and tests. Nothing goes in `contract/`, `OcuDocket.Api` or `web/`, and no shared list is edited (`contract/strip.json` already names `remove-expired-stock__all` and its example; `Flow.Lists` already orders it first among jobs).
- **Identity and life:** one candidate, uid `remove-expired-stock__all`. The candidate writer owns the record; after Confirm the state is confirmed and is updated in place while `detect` still returns it (the packaging lot remains, so it stays in the strip). State is never a plan row or a `detect` input.
- **Rules core is pure** (standard library only, no clock/file/env). Expired-stock quantities come from the existing engine stock functions; the job adds no new quantity implementation. The lot expiring on the as-of date is not expired.
- **Item shape:** stored `detail` holds catalog keys and typed values only (`money` as two-place strings, `count`, `date`; `text` only in row cells, which are never stored; no floats). Rows are worked when read: total first, totals equal the main number, the excluded row marked. The job may state `effect` lines (before/after expired units); its catalog supplies `.job.title`, `.job.figures`, `.job.sentence`, `.job.agree`, `.job.progress`, `.job.confirmed`, and optionally `.job.result`.
- **Plan:** one `set` or `delete` row per removed lot (none for the packaging lot), uids of the product's lots, checked by `items.check_plan`; computed when the command runs, never stored. The executor journals each row's before-state and puts back in reverse on failure.
- **Issue flow:** the job's issue is raised by the product's KPI with an analysis and no workflow task; Confirm is a command to the change item and never uses `completeissueworkflow`.
- **Server writes every sentence and formats every number;** the screen compares nothing. The answer's moved KPI figures come from the change item reading KPI values before and after.

## UX & Interaction Patterns

- The strip row and Confirm flow already exist (Epic 11). Closed row: "Job" pill, "Remove expired stock", "7 lots · 3,325 units · $19,302.50"; action line with the muted sentence, "See the lots", and Confirm on the right. In progress: "Removing 7 lots…". On success: the done notice above the restored action line, a "confirmed" pill in Confirm's place, moved KPI figures marked as changed.
- The guide later names "Open the next job: Remove expired stock." in its fixed order (after the decisions, before chase overdue shipments).

## Cross-Story Dependencies

- Builds on Epic 9 (contract, `OcuCandidate`, plug-in interface, stock engine), Epic 10 (executor/journal, Confirm command, decision log, reconciler; Story 10.3's test-only job `zz-test-job` and `ci/tier3/confirm.test.sh` as the pattern), Epic 11 (strip and Confirm on screen) and Epic 8 (the expired-stock KPI and task check 4 marks).
- Epics 12, 13 and 15 run in parallel as separate plug-ins; the recompute after this Confirm moves their figures but no file is shared. Epic 15's pack-first list uses the same next-expiring engine and also lives in the strip.
- Epic 19 (guide Part 1) and Epic 26's UJ-1 end-to-end walk rely on this job's Confirm figures.
