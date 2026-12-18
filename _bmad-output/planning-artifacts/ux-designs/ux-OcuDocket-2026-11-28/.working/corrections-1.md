# Corrections, round 1 (2026-11-28)

For the two writers of `DESIGN.md` and `EXPERIENCE.md`. Both documents were drafted, reviewed, and ruled on by the owner. This file lists what must change. The two writers work at the same time on their own files, so the shared details are fixed here: where both documents must describe the same thing, follow this file, and they will agree.

Paths are relative to the run folder.

## Read first

1. `.memlog.md` from the entry "Spines drafted" to the end: every owner ruling made after the drafts. The owner's rulings win over the drafts, the reviews and this file.
2. The four review files, in full. Apply every finding that falls on your document, unless section A below rules otherwise or the finding needs an owner decision that has not been made (then keep it as an open item):
   - `review-rubric.md` (42 findings; the "thin" verdict on bloat matters: both documents are too long)
   - `review-judge-walk.md` (23 findings and a list of cheapest changes)
   - `reconcile-logo.md` (14 findings)
   - `reconcile-references.md` (carried, weakened and dropped ideas; its eight questions are now ruled, see section A)

## A. Owner rulings since the drafts

Write each as decided, cite it as "(owner)", and remove any text that says otherwise.

| # | Ruling | Draft items it settles |
| --- | --- | --- |
| 1 | A decision in the list is one row of two text lines (title, deadline and money at risk; then the recommended option). This meets PRD FR-3; the PRD's wording should become "in one row". | DESIGN PRD change 2 |
| 2 | Short labels and pills are 16 px. Sentences and figures are 18 px or more. The PRD's "body text" means sentences and figures. | UX-D7; DESIGN PRD change 3 |
| 3 | Typefaces: Inter (regular, semibold) and Montserrat (bold, extra bold), bundled with the app, never loaded from a network. | UX-D6 |
| 4 | A decision opens as the mock shows: its own view over the main column with the "Decision list" back link, the recommended option selected on arrival, Approve inside the selected option. | UX-E3, UX-E4, UX-D11 |
| 5 | A change to the minimum days made in Settings has the same safeguards as the shipping rule decision: it asks for agreement when the amount it puts in play is at or above the large amount, and it can be undone from the decision log while it is the most recent action (Undo arrives with build step 2b). | Overrides UX-E32 ("no question") and UX-E30 ("no Undo") |
| 6 | Guide steps 5 to 8 land on a task check: the README's expected answer beside the figure on the screen, marked in words. Task 2 has "Run the example" (the real call), the address to copy, and the full response one tap away. That full response is the one stated exception to FR-3's "no internal identifiers". | UX-E14, UX-E15 |
| 7 | The guide is on by default on every install: online demo, local Docker, and an install from the IPM package. | Overrides part of UX-E13 |
| 8 | All remaining small defaults are accepted as working defaults: UX-D1 to D5, D8 to D10, D12 to D21; UX-E1, E2, E5 to E7, E16 to E31, E33 to E43. (D4 and E5 are then partly overridden by rulings 15 and 11.) | The rest |
| 9 | The guide names the decision a judge opens: "Stop buying parts that are already covered", in every build state. Step 1 reads "Open the largest decision: …". If that decision is already settled, the guide takes the next open decision whose recommended option changes a figure, and a leave-as-is decision only when nothing else is left. PRD FR-36 should say "the decision the guide names" in place of "the first decision". | Judge-walk F1; rubric route-climax finding |
| 10 | The guide's button opens views and never approves. For the decision log (step 4) and the four task checks (steps 5 to 8) it reads "Open it" and opens the view directly; the step labels for steps 5 to 8 do the same. At step 4, while the result notice shows, the notice's own link to the decision log is the marked target. Where the target is already in view (steps 1 to 3) there is no button, only the "Next step" marker on the target. The guide never approves, confirms or agrees to anything. | Overrides part of UX-E8; judge-walk F6 |
| 11 | While the guide is on and its strip has scrolled out of view, one line stays pinned under the header: "Step n of 8 · Next: …", with the button when there is one. It exists only while the guide is on. Every view opens scrolled to the top. | Overrides part of UX-E5; judge-walk F5 |
| 12 | With the guide on, the strip opens with one introduction sentence saying who the reader is and what the list is. Working wording: "You are Sam, a warehouse manager, on the morning of Friday, December 11, 2026. These are the decisions your data needs from you." (the date is the as-of date). The guide's finish states once that every recommendation comes from stated rules, with no AI model. Follow the PRD's public-text rule: OcuDocket is never said to contain a model. | Judge-walk F7 |
| 13 | The online demo stays one shared instance. The screen softens the effects: (a) task checks compare the README's expected answer with the figures recorded at the last install or reset, and show the figure now beside it with the action that changed it; the finish counts matches as of the last reset; (b) when a timed reset is under about 6 minutes away and the judge has not yet approved, the guide says so and starts the judge on the four tasks; (c) the reset offer says when it will return; (d) a settled decision can be opened read-only from its decision log entry; (e) the finish can show for Part 2 alone when Part 1 was not possible. PRD FR-37's rule that the timed reset is never held back stays. The API contract (FR-41) grows by the calls these need. | Judge-walk F2, F3, F4 |
| 14 | The judge's 5-minute clock starts at the first view of Sam's screen: on arrival at the online demo, after the sign-in on a local install. The install keeps its own PRD target. The rehearsal times the clean route and one route with a reset. | Judge-walk F10 |
| 15 | Each figure an action changed gets a brief highlight: a soft background that fades over about two seconds, plus a small "Changed" label so color is not the only signal. With reduced motion, the label shows without the fade. Two things may now move: the progress line and this fade. | Overrides UX-D4 |

## B. Fixes directed by the facilitator (no owner decision needed)

Apply these; they follow from the owner's intent or correct an error.

**Logo (from `reconcile-logo.md`)**

1. "Docket" in the wordmark is the logo's one orange-red, `brand-orange`, in both color modes. It is not a per-mode token. (The owner's logo keeps one orange-red; `brand-orange` meets the 3:1 floor for large text on every header ground. State the ratios.)
2. The wordmark's weight: choose between Montserrat 700 and 800 by which is nearer the logo's lettering (the reconcile measured it nearer 700), and say why. Keep both files bundled only if both are used.
3. The tagline "Decision list for Supply Chain Orchestrator" goes in the browser tab title, after the name. It stays off the screen itself.
4. Give a file-by-file table for the favicon, the app icons and the header mark; fix the clear-space rule so it can be met in a 64 px header; correct the two color rules that forget the mark shows teal and orange-red in the header; name the home link "OcuDocket, home" and make the two-tone wordmark read as one word; preload the wordmark's font file.
5. Keep as an open item, marked "owner to supply": the mark alone with a transparent ground or as a vector file, in its light and dark versions. Until then the header uses the app icon on its navy square in both modes, and `sign-in` on a dark ground needs a stated treatment that works with the opaque file.

**The guide (from `review-judge-walk.md` and `review-rubric.md`)**

6. Step 2 completes on Approve only (drop the 2-second timer). While the named decision is open and not yet approved, the "Next" line asks the reader to read the recommended option, its reason and its assumption notes, then approve. Word it from the open decision, so it names a note only where there is one. The demo script keeps four steps.
7. Step 3 completes on the Approve call's success. Give step 3 a target when no decision is open (the named `decision-row`). Add the sub-states the walk-through lists: settled elsewhere while open; outcome not yet known.
8. Hold every "Next" line to about 45 characters, so the strip never changes height. Longer sub-state messages go to a `banner` or the `result-notice`.
9. Specify the finish state fully, and make it fit: a short sentence that restates what was seen with the before-and-after figure, the task checks count as of the last reset, the rules statement of ruling 12, "More to try" with exactly three items, each with one "look for" line (the rows behind a figure; one job in "To do and watch"; and the assistant demonstration on the online demo or Undo on a local install), and "Run again". Drop the decision log sentence after a reset.
10. Mark the judge's own entry in the shared decision log "Your choice". Clear the guide's markers when the server reports an install or reset the browser has not seen. On the online demo, raise the "changed elsewhere" banner only for the decision the reader has open.
11. Time budget table: add "Arrive" (0:15) and the dashboards' sign-in on a local install; state the totals per ruling 14; revise the per-step times for ruling 10.
12. Task check 3: add the state "the issue is being raised from the recorded sample" (up to 2 minutes after an install or reset), and show the rule that raised the issue and the time it was raised.
13. Dashboards: link straight to the one dashboard whose figures agree with the KPIs, and name it in the link; on a local install show the account's name beside the link.
14. With the guide off, the heading over the ways into the four tasks reads for Sam (for example "Checks"); the README wording stays inside the checks.
15. Fix the contradiction in "One button": the button returns to the home view only if the target is not in the open view.

**Closure and consistency**

16. Add Key Flows (or extend existing ones) so that every surface is reached by a flow: one that reaches Settings (a minimum-days change, with the safeguards of ruling 5) and one that reaches the as-of date change (PRD FR-2). Name them after the PRD's own wording where it has any.
17. Upright tablet (768 by 1024): specify the layouts the walk-through found missing: `option-block`, `log-entry`, `task-check`, `figure-rows`; and fold the guide's two step rows into "Step n of 8" with the "Next" line at that width.
18. Remove every `[ASSUMPTION …]` tag that section A settles, inline and in "Open items". "Open items" keeps only what is still open: gaps, things the owner must supply, questions for the architecture, and the list of changes asked of the PRD (updated for section A). Do not keep a list of settled assumptions; the memlog is the record.
19. Length. The rubric rated bloat "thin". Apply its specific cuts: remove restatement of the sources, prose where a table works, and pixel values that a token already carries. Do not remove a decision. In `DESIGN.md`, keep the front matter complete but drop keys that only repeat another key.

## C. Details both documents must share

These are the places the rubric found the two documents apart. Use these names and facts in both.

| Thing | Shared detail |
| --- | --- |
| `guide-strip` | Gains an introduction line (ruling 12), a pinned line (ruling 11; call it "the pinned line" of `guide-strip`, not a new component), a button labeled "Open it" at steps 4 to 8 and no button at steps 1 to 3 (ruling 10), and the finish state (fix 9). At 768 wide the step rows fold into "Step n of 8". |
| The "Next step" marker | A `status-pill` reading "Next step" that sits at the start of the target's first line: before the title of a `decision-row`, before the label of an `option-block`, above the Approve button, before the name of a `task-way` or `view-entry`, before "Run the example". `DESIGN.md` must show it fits: on the longest decision title it may wrap the title to a second line. |
| `job-row` | Closed: the "Job" pill, the title, the figures, the selection sentence when not everything is selected ("7 of 8 lots selected. 1 packaging lot is left out."), a `figure-link`, and Confirm. Opened in place: `figure-rows` with a checkbox per row, "Select at least one." beside an unavailable Confirm, then a `progress-line` and a `result-notice` inside the row. `DESIGN.md` draws all of these states. |
| `task-check` | Three marks, in words, as a `status-pill` plus a sentence: "Matches the README", "Changed since the last reset" (with the figure at the last reset, the figure now, and the action that changed it, per ruling 13), and "Differs from the README". On data other than the supplied dataset, one line replaces all marks. `DESIGN.md` gives each mark its tone: success, neutral, warning. |
| `status-pill` labels | Add "Changed" (ruling 15) and "Your choice" (fix 10) to both documents' lists. |
| Changed-figure highlight | The background uses `action-soft` and fades to none over about 2 seconds; the "Changed" pill stays until the next action or 10 seconds, whichever is later. `DESIGN.md` adds a motion entry for it; `EXPERIENCE.md` says where it applies: `kpi-tile` figures, the `decision-count`, and any figure named in the `result-notice`. |
| `theme-control` | An icon button in the header that opens a small menu whose three choices are in words: System, Light, Dark. Its accessible name is "Color mode". |
| Settings change | The `large-amount-step` is reached from a decision's Approve, a job's Confirm, an Undo, and a change to the minimum days in Settings. Its agree label for Settings: "Agree to change to {n} days". The `log-entry` for a Settings change carries Undo while it is the most recent action. |
| Read-only decision | A settled decision opened from its `log-entry` shows the same `decision-detail` with no Approve, the chosen option marked, and a line saying when it was approved. |
| New component names | None. If you find you cannot avoid one, add it and report it under "Added components". |

## D. When you finish

- Keep `status: draft` and `updated: 2026-11-28`.
- Rerun the Pass 1 checks from the skill's `references/validate.md` on your document. In `DESIGN.md`, confirm the front matter still parses and every token reference resolves.
- Reply with at most 200 words: what you changed in a few lines; the document's new length; anything from sections A to C you could not apply and why; what is still under "Open items"; and "Added components", if any.
