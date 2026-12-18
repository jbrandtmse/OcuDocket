# Epic 34 Context: Release readiness: small fixes

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Close the small defects that the Planner's audit of the completed epics, and the Epic 32 retrospective, found with no home, before the release run. These are: presses (a minimum-days change, Approve, Confirm) that could quote stale figures after a failed recompute; notices a screen reader may not announce; a header that covers a phone's screen; empty press answers that could look like success; and the open-ended holds in Story 32.1's re-raise recovery. The scope is exactly these five stories, and nothing joins without the Planner's answer. The merge target is Monday, December 14, evening Pacific, so that Epic 30 (the release) is not pushed back. If the date threatens Epic 30, cut Story 34.5 first, then 34.2. Story 34.4 is on the core press path and is never cut.

## Stories

- Story 34.1: Check the recompute's status before a minimum-days change states its figures
- Story 34.2: List the notices inserted with their text already in their live region, and fix the cheap ones
- Story 34.3: Keep the header from covering a phone's screen, and guard the press answers
- Story 34.4: Handle a failed recompute after Approve and Confirm, and guard the settings press's answer
- Story 34.5: Bound the re-raise recovery and its pending press (Epic 32 retro A-10)

## Requirements & Constraints

- **All or nothing (FR-10).** An action completes in full or leaves the data as it was. A failure is stated in plain words on Sam's screen and recorded in the decision log.
- **Never state a figure the action did not produce.** Story 34.1 settled the pattern: when the recompute after a change fails, the change stays applied (outcome `applied`), the after-read is skipped, and the press record, the log entry and the answer state the action alone, with no figure moved. This uses existing catalog keys, and the recompute's own failure logging stays. Story 34.4 applies the same handling to Approve and Confirm: the press stays applied, no stale figure is stated, and the wording never suggests the action failed or was put back (public-text review). Red-first.
- **No answer is never success.** An empty 2xx answer to a press shows the existing no-answer notice ("The decision log shows whether your action was applied." with "Open the decision log"). Story 34.3 guarded Approve and Confirm. Story 34.4 guards the Settings press (DW-698) with the same helper. Red-first.
- **Announcements (Story 34.2).** List in the spec every notice, failure notice and progress line inserted with its text already in its `role=status` host (component, file, how it is inserted). Fix only the cheap ones, each with a browser test that the text is announced, and give the reason for each one left. The banners in `root.component.html` (DW-696) join the list. Nothing announced takes focus. The README makes no screen-reader claim.
- **Recovery bounds (Story 34.5), each red-first:** R-1, a test for an analysis still running past the 120 s `ReadyWithin`. R-3, a bound for a listed re-raised record whose new analysis never becomes ready. R-4, an age limit on the pending-press hold in the recovery. R-2, the related messages worded and reviewed. DW-684: measure the recovery's four product calls (two status writes, `closeissue`, `runissueanalysis`), and name them in the spine's "Reconcile bounds" row with each call's timeout, the worst-case sum and its basis. If the sum can exceed what the reconcile run or the press lock allows, put a `Spent` check before each recovery call. Build no resumable recovery. Before the plan, check the footprint against the live epics.
- The repo goes public: no attack details in committed text. Use US spellings.

## Technical Decisions

- **Commands (AD-10).** Every press is a command class extending `OcuDocket.Flow.Command`, run one at a time by the `OcuDocket Changes` item. The press record is written first, and the API answers from it. There is one recompute (`RecomputeAfter`), and every command that recomputes calls it.
- **Executor (AD-11).** The executor is the only code that applies a plan or puts one back. Add no second rollback path. A failed recompute therefore means "applied, no figures", never "put back".
- **Sentences (AD-15, AD-13).** Answer and log sentences come from the existing catalog keys through `OcuDocket.Text`. `Log` and `Fill` stay the only writers of the entry and the record. The "Press answer sentence" convention governs what an Approve or Confirm answer says.
- **Press answer guard.** `pressAnswer` in `web/src/app/decisions/approve-press.ts` (Story 34.3) extends FE-7's `isStatusAnswer` shape check. An answer that is not an envelope with a `data` object is a call with no answer. Reuse it, and add no second helper.
- **Cheap notice fix (Story 32.6 / U-192).** Announce through a live region already in the page from the first render, using Story 32.6's `quiet` input on `status.component.ts`. The visible copy stays where it is and is in no second live region. Never add `aria-live` outside `status.component.ts`, use CDK `LiveAnnouncer` or a region on `body`, or insert a region at the moment of the announcement.
- **Reconciler (AD-7, amended under U-221).** The reconciler is the only caller of `kpiissues`, `runissueanalysis` and `closeissue`, and the only writer of issue status. It gives the product 120 s from `runissueanalysis`. It re-raises a product-closed `noLongerValid` issue that no press names at most 3 times. The re-raise count comes from `WarnRaised`'s event-log warnings, so any change to that text is reviewed against the bound.
- **Reconcile bounds.** After `Budget` = 5 s, a run starts no further kind or analysis. The bound sum (5 s + one product call's 30 s + the decision call's 5 s + `OutsideWait`) stays under the 45 s press deadline. The recovery currently checks `Spent` once per record and then makes up to four calls. Do not change the press deadline, `PressLock`'s 65 s or `OutsideWait` here.
- **Held files.** Check the epic's held-files list before editing. At compile time it held `Flow/Action.cls`, `Flow/Press.cls`, `Test/Flow/ApproveTest.cls`, `ConfirmTest.cls`, `ReconcileRulesTest.cls` and `web/src/app/shell/press-lock.ts`, among others.

## UX & Interaction Patterns

- Success notices state the action and, when the recompute succeeded, the moved figures (for example "Minimum days: 21 → 14. Shippable stock: …"). After a failed recompute, the notice states the action alone.
- The failure notice reads "OcuDocket could not load or do that." with "Try again". "Try again" never repeats a press. "Nothing was changed." is said only when it is known to be true.
- Below 600 px (`37.5rem`), the header wraps and is not sticky. Nothing changes at 1024 px and wider.

## Cross-Story Dependencies

- Stories 34.1 and 34.3 are done. Story 34.4 builds on both: it uses 34.1's handling and 34.3's `pressAnswer`. It goes first now that Epic 32 has merged.
- Story 34.2 was waiting for Story 32.6's `quiet` input. Epic 32 has merged, so its draft spec resumes with DW-696 added.
- Story 34.5 builds on Story 32.1's recovery (`Reconcile.Recover`, `ReraiseTest`, `DecisionPlanCase`), which is merged. It is the first cut if Epic 30 is at risk.
- Epic 30 (the release) follows this epic.
