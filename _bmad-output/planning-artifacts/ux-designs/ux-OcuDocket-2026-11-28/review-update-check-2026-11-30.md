# Check of the UX update of 2026-11-30

An independent check of the uncommitted edit to `EXPERIENCE.md` and `DESIGN.md`, which applied `upstream-changes.md` (architecture folder), section 2, and then reconciled the two documents with each other and with their mockups.

**What was read.** Both documents in full, and their diff. `upstream-changes.md`, `simplifications.md` and `ARCHITECTURE-SPINE.md` in full. Both rulings of the Contest Planner. The PRD as updated today, in full, and sections 3 to 7 of its addendum. The four key-screen mockups were opened only to confirm what each cited section draws. Nothing under `irislib/` or `irissys/` was opened. No file but this one was changed.

**Result.** One High finding, five Medium findings and 19 Low findings. All 27 rows of section 2 landed. The search for leftovers found none of the things the decisions removed. Every link and anchor resolves, and every mockup section that a "→ Mockups:" line or a Mockup cell cites exists and draws what the line says. The findings are knock-on effects: places where a new rule meets a sentence that was written for the old one, or a case the new rule opens and no sentence covers.

Grades: High means a builder would build the wrong thing, or a juror would see something wrong. Medium means a builder has to guess, or two sources disagree in a way a test would meet. Low is the rest.

Line numbers are those of the files at the time of the check.

| | Finding | Files |
| --- | --- | --- |
| H-1 | A confirmed "Chase overdue shipments" stays in the strip, against PRD FR-21. A job that leaves the strip with its own Confirm has no place for its notice | Both |
| M-1 | What counts as a change on the online demo is not what PRD FR-37 says (the known gap, confirmed) | EXPERIENCE |
| M-2 | With a job as the named item, a Confirm on the closed row leaves the guide on step 1 | EXPERIENCE |
| M-3 | The finish has no sentence for a result that names no figure before and after | EXPERIENCE |
| M-4 | A failed warning has a look in DESIGN and no state and no wording in EXPERIENCE | EXPERIENCE |
| M-5 | The result of an Approve does not name the option chosen (PRD FR-8) | EXPERIENCE |

## 1. Landing

Nothing failed to land. Each of the 27 rows was checked at the place it names and wherever else either document speaks of the same thing.

Four rows landed and left something open. Each is a finding below:

| Row of section 2 | What is open | Finding |
| --- | --- | --- |
| Header (S2); Online demo against local install | The line about a fresh list rests on "a change", and the documents do not say that a failed action counts and a refused press does not | M-1 |
| The guide (S4) | The fixed order now names jobs. Two cases follow that no sentence covers | M-2, M-3 |
| Opened decision (S11), "It can fail two ways" | The same holds for a warning, and EXPERIENCE gives it no wording | M-4 |
| Task check 4 and the dashboard; Online demo against local install | The account line stands beside the dashboard's link in task check 4 only, not beside the "Dashboards" entry | L-3 |

One point is not a defect. The row for the guide says that on a local install the line for nothing open "names the reset command". EXPERIENCE says "The README says how to reset.", which is what PRD FR-47 now asks, and it promises no command.

## 2. Against the PRD

### H-1. "Chase overdue shipments" after its Confirm (High)

**The defect.** PRD FR-21, as it reads today: "A chased shipment shows as chased, with the time, wherever it is listed, and leaves the job's list. The job leaves the strip when no overdue shipment is left unchased." Confirm now marks every listed shipment, so the job leaves the strip with its own Confirm. EXPERIENCE says the opposite: the job is marked "confirmed" and stays, and the editors' notes assume that "the shipments stay listed, each marked chased". EXPERIENCE also contradicts its own sentence two lines down (line 514): "A confirmed job stays in the strip until a reset, or until its condition no longer holds, when it leaves by itself (AD-27)."

A second gap follows, and it is wider than this job. A job's `result-notice` shows "inside the row", and a refusal shows "in the row". When the job leaves the strip with its Confirm, there is no row. By AD-27 that also happens to "Remove expired stock" on data with no packaging lot, such as the second dataset. Built as written, the reader presses Confirm, sees progress, and then the row and its result are gone.

The accepted choice that a confirmed "Chase overdue shipments" keeps its list's figures has no case left if FR-21 stands. So this needs one decision. The fix below follows the PRD and the spine. The other way is given after it.

**Fix 1.** `EXPERIENCE.md`, Component Patterns, "To do and watch", table "What each row lists, and what follows a Confirm", row "Chase overdue shipments (PRD FR-21)", last cell. Now: `Every listed shipment is marked "chased", with the date and time. The job is marked "confirmed"`. Replace with:

> Every listed shipment is marked "chased", with the date and time, wherever it is listed, and leaves the job's list. No overdue shipment is then left unchased, so the job leaves the strip with its Confirm (PRD FR-21; AD-27)

**Fix 2.** Same section, table "Confirm in a `job-row`", row "After the press". Now: `A progress-line in place of the action line, then a result-notice inside the row. The job then stays in the strip with the "confirmed" pill and no Confirm (AD-19).` Replace with:

> A `progress-line` in place of the action line, then a `result-notice` inside the row. A job whose condition still holds then stays in the strip with the "confirmed" pill and no Confirm (AD-19). A job whose condition no longer holds leaves the strip with its Confirm (AD-27). Its notice then stands in the strip, in the place the row had, until the next action starts.

**Fix 3.** `EXPERIENCE.md`, State Patterns, "To do and watch" (S7, S21), row "Done", first sentence. Now: `A result-notice in the row.` Replace with:

> A `result-notice` in the row, or in the place the row had where the job has left the strip with its Confirm.

**Fix 4.** Same table, row "Conflict", add at the end of the second cell:

> Where the job has left the strip, the message stands in the place the row had.

**Fix 5.** `EXPERIENCE.md`, "Where the mockups differ", the row that starts `A confirmed "Chase overdue shipments" keeps the figures of its list`. Replace the row with:

> | A confirmed "Chase overdue shipments" stays in the strip and keeps the figures of its list (To do, section 5c) | The job leaves the strip with its Confirm, because no overdue shipment is then left unchased (PRD FR-21) |

**Fix 6.** `DESIGN.md`, "After an action", table "Held by / Where the two stand", row `job-row`, add at the end of the cell:

> Where the job leaves the strip with its Confirm, the notice stands alone in the strip, in the place the row had.

**The other way.** If the confirmed row is to stay, as To do, section 5c draws it, the change belongs in PRD FR-21: its last two sentences become "A chased shipment shows as chased, with the time, wherever it is listed. The job is then marked as confirmed and stays in the strip until a reset." EXPERIENCE then has to ask for it under "Changes this document asks of the PRD", which now says "Nothing is left to ask" and "the two agree". Fixes 2, 3, 4 and 6 are needed either way, because of "Remove expired stock" on other data.

### M-1. What counts as a change on the online demo (Medium)

**The defect.** PRD FR-37: "A change is an Approve, a Confirm, or a change to the minimum days in the settings, whether its action succeeded or failed. One that is refused (FR-11) is not a change." AD-12 counts "presses whose outcome is applied or failed". EXPERIENCE says only what a change is. A builder who reads "Nothing was changed." after a failed action would not start the clock, and the header would read "Not due" while the server holds a time.

**Fix 1.** `EXPERIENCE.md`, The Guide, "On the shared online demo", first paragraph. Now: `A change is an Approve, a Confirm, or a change of the minimum days in Settings. While nobody has changed anything, nothing is due.` Replace with:

> A change is an Approve, a Confirm, or a change of the minimum days in Settings, whether its action succeeded or failed. A press that is refused is not a change (PRD FR-37; AD-12). While nobody has changed anything, nothing is due.

**Fix 2.** `EXPERIENCE.md`, State Patterns, "The whole screen and the header (S2)", row "The next reset (online demo)". Now: `Until a change is made, nothing is due (PRD FR-37; owner)`. Replace with:

> Until a change is made, nothing is due. A press whose action failed is a change, and a refused press is not (PRD FR-37; owner)

### M-5. The result of an Approve does not name the option chosen (Medium)

**The defect.** PRD FR-8, in a consequence written today: "Sam's screen then shows the decision's result: the option chosen and its stated effect, with each figure of that effect before and after." The `result-notice` gives the effect and not the option. "Done. Value on order for covered parts: $415,894.50 → $72,437.00. 4 decisions left." is the same sentence after "cancel" and after "defer", because both move that figure by the same amount (PRD FR-14). The leave-as-is notice does name the choice ("You kept the 3-week rule."), so the two forms differ.

**Fix 1.** `EXPERIENCE.md`, Component Patterns, "Asking, progress and results", `result-notice`, Shows. Now: `After an action that worked: a lead word, "Done" or "Recorded", then what happened, in numbers where there are any (PRD-Add §7; record mock, section 6)`. Replace with:

> After an action that worked: a lead word, "Done" or "Recorded", then the option chosen or the job confirmed, and its stated effect, with each figure of that effect before and after (PRD FR-8; AD-4; PRD-Add §7; record mock, section 6)

**Fix 2.** `EXPERIENCE.md`, State Patterns, "An opened decision (S11) and the large-amount step (S24)", row "Done", wording. Now: `"Done. Value on order for covered parts: $415,894.50 → $72,437.00. 4 decisions left."` Replace with:

> "Done. You canceled 172 purchase order lines. Value on order for covered parts: $415,894.50 → $72,437.00. 4 decisions left."

**What follows from the fix.** The same sentence stands in "The decision count and the decision list (S5, S6)", row "After an Approve" (the pattern becomes "Done. {what was chosen}. {figure}: {before} → {after}. {n} decisions left."), in UJ-1 step 8, and in the mockups (Decision, section 4; Tasks, section 6). DESIGN measures the notice at two lines, 84 px. A longer sentence has to be measured again. This is the Medium with the most to redo, and the least urgent.

### Low findings against the PRD

- **L-1. PRD FR-31 is cited for the "stale" pill.** FR-31 is now the health view only. The 3-hour rule is FR-30's. Places: `EXPERIENCE.md` line 532 (rules for single tiles, Humidity), line 569 (`health-view`, "For Sam it comes down to the one "stale" pill … (PRD FR-31)"), line 707 and line 717 (State Patterns). Fix: write "PRD FR-30" in each place.
- **L-2. "The PRD's demo script says "the first decision"; the guide names this one (owner)."** (`EXPERIENCE.md`, UJ-4, step 1.) The PRD says "the decision the guide names" in FR-36 and in UJ-4. Fix: delete the sentence.
- **L-3. The account line is beside one of the dashboard's two links.** AD-16 and the row of section 2 put the shared account's name and password "beside its link" if the dashboard needs a second sign-in. EXPERIENCE gives the line in task check 4 only. The "Dashboards" entry under Other views opens the same dashboard, shows with the guide hidden, and is where the finish sends a juror. Fix: in `view-entry` (line 564), after `"Dashboards" adds the words "Opens in a new tab."`, add: `If the dashboard has to ask for a sign-in of its own, the line about its account stands under the entry too, in the words task check 4 gives.`
- **L-4. The pack-first list's row leaves out a consequence of PRD FR-20.** "The list says how many of its units this week's need is expected to use." (308 units, PRD-Add §3.) The state row "The pack-first list", written today, lists the row's content and has no such sentence. Fix: add to its first cell `and one sentence on how many of its units this week's need is expected to use`, and to its wording `"This week's need is expected to use 308 of these units."`
- **L-5. With the guide hidden, one message names the README.** PRD FR-48: with the guide hidden, "no text on Sam's screen names the contest, the README, or a task by its number". "No decision left, local install" reads "The README says how to reset." with the guide on or hidden. Fix: add to that row's first cell `With the guide hidden the last sentence is left out.`
- **L-6. Two citations point at places that no longer say it.** "(PRD §9.2; PRD-Add §6, §7; AD-14)" stands behind "absent, never disabled" at line 628 and line 901. Those notes of the addendum were about build step 2b and went with it, and §9.2 is now the cut order. Fix: cite "(PRD §9; AD-14)" in both places.

## 3. Against the spine

No contradiction was found on the points the brief names:

- **The five states (AD-27).** Open, settled, confirmed, withdrawn and failed are all described, and each behaves as AD-27 and AD-19 say. H-1 is the one place where "confirmed" and "withdrawn" are mixed up, and M-4 the one state with no wording.
- **The answer to a press (AD-4).** The highlight follows the KPI figures the answer lists, the count is marked after the reader's own Approve, a change made elsewhere is not marked, and the screen compares nothing.
- **The refusal (AD-9, AD-10).** One message, for every press on something that is no longer open or whose amount no longer holds.
- **The sign-in (AD-14, AD-16).** One tab. A reload keeps the sign-in and the view. A new tab asks again and then opens the address it was asked for. A lost sign-in comes back by itself on the demo and returns to the `sign-in` on a local install.
- **The guide (AD-18), the health view (AD-20), the proxy's pages and the daily install (AD-24).** As the spine has them.

Two Low findings:

- **L-7. The restore notice.** `EXPERIENCE.md`, "The banner slot (S3)", order 2: "This tab was signed in across a reset. It shows once for each reset". AD-14's rule is by the reset number the tab has stored: no number stored, nothing shown; a different number, the notice once. So a tab that signed out before the reset and signs in after it also sees the notice, and three resets under a tab in the background give one notice, not three. Fix: `This tab had the screen open before a reset and sees it again after one. It shows once, however many resets lie between, and never in a tab that opens the screen for the first time. On the online demo and on a local install alike (PRD FR-34, FR-37; AD-14)`.
- **L-8. "Empty" cannot happen.** `todo-strip` keeps the state "Empty" ("Nothing to do or watch right now."). By AD-27 the pack-first list is never withdrawn, and by AD-19 the recorded storm warning never leaves, so from build step 2a the strip always holds two rows. What the pack-first list shows with no lot is not said. Fix: drop the state from `todo-strip` and from the State Patterns table, and add to the row "The pack-first list": `With no lot to pack first, its figures read "0 lots", and the row stays.`

## 4. The two documents against each other

Clean, apart from M-4 and L-9:

- All 34 components of EXPERIENCE have a front-matter entry and a body entry in DESIGN, and DESIGN has no other.
- Every state key in the front matter is named in DESIGN's body. Every token that either document cites exists.
- The 20 pill words are the same in both.
- Every state that a component names in EXPERIENCE is a label of State Patterns, word for word.
- The on-screen wording that DESIGN quotes is EXPERIENCE's.

### M-4. A failed warning (Medium)

**The defect.** `DESIGN.md` gives `warning-row` a state "Failed", with the pill under the row's other pills and "one `body` sentence under the title" that "says how it failed". `EXPERIENCE.md` does not list the state under `warning-row`, and its only words on it are the last sentence of the job's "Failed" row: "A warning whose issue was not made ready is marked the same way". The job's two sentences do not fit a warning ("It cannot be confirmed before the next reset."). A live storm warning is raised while the demo runs, and AD-7 gives the product 120 seconds, so the state can happen in voting week. The builder would have to invent the sentence.

**Fix 1.** `EXPERIENCE.md`, Component Patterns, "To do and watch", `warning-row`, States. Now: `Storm warning, live; recorded; The weather source cannot be reached; No humid period. Own: both at once; …` Replace the first part with:

> Storm warning, live; recorded; The weather source cannot be reached; No humid period; Failed. Own: both at once; without the soft goods figure, before build step `soft-goods`

**Fix 2.** `EXPERIENCE.md`, State Patterns, "To do and watch" (S7, S21), row "Failed". Replace the last sentence of the second cell, `A warning whose issue was not made ready is marked the same way`, with:

> A warning whose issue was not made ready stays in the strip too, until a reset. It keeps its line, its start, its source and its assumption note, and carries the "Failed" pill under its other pills and one sentence under its title

and add to the wording of that row:

> "This warning could not be made ready."

### L-9. An unavailable button with no case (Low)

`button-primary` keeps "unavailable, with the reason in words beside it" in EXPERIENCE and `button-primary-disabled` in DESIGN. No state of either document uses it, and no reason is worded. The one place it may be meant is Settings: what "Change to {n} days" does while the chosen value is the current one is not said. As written, a press there would log "Minimum days: 21 → 21" and, on the demo, count as a change. Fix, in `EXPERIENCE.md`, "The minimum days in the `settings-panel`", row "The control", add: `While the chosen value is the current one, the button is unavailable, with "Choose another value." beside it.` Or drop the state from both documents.

## 5. Leftovers

None. Both documents were read in full and then searched for each item on the brief's list: Undo; a switch of the as-of date; the assistant demonstration; a control for light and dark; an upright tablet layout; the pinned line; "More to try"; a countdown, a warning before a reset and a reset offer; "getting ready" and "being raised"; "Every place in use"; the "Your choice" pill; checkboxes and selection in a job; Confirm on the pack-first list; paging; an age shown as a length of time; a tile for the value on order for covered parts, and nine tiles; a task check with the guide hidden; "Approve it again"; a promise to run a reset command; build steps 2b, 4, 5 and 6; `theme-control`; a dotted underline; a web app manifest.

Each remaining hit is the new rule itself ("no control for it", "Nothing warns before the list starts fresh"), a row of "Not taken", or another meaning of the word (guide steps 4 to 8, the selection of an option).

No requirement that has gone (FR-2, FR-45, FR-46) is cited.

## 6. What the edit broke

Checked and clean:

- **Links.** Every link to a heading or a file resolves, in both documents, the two cross-document anchors included.
- **Mockup citations.** Every section number cited exists (Home 1, 2, 3, 6, 7, 8; Decision 1 to 7, 6b and 9; Tasks 1 to 6 and 8; To do 1 to 9 and 11), and its caption matches what the citing line says.
- **Surfaces.** S1 to S25, without S19, each have their components and their states, and each is reached by a Key Flow.
- **Timing.** The judge's route adds up to 4:15, Part 1 to 2:00, and the reserve to 0:45. The list starts fresh 5 minutes after the Approve at 1:40, so it cannot fall inside the clean route.
- **DESIGN's budget.** The first view figures add up in all four measured states, and so do the two figures for a one-line banner.
- **Formats.** No on-screen sentence holds a clock time. No dollar amount is without cents and no date without its year. The only clock time shown without its date is "10:19 AM EST", the time the list starts fresh.

Two Key Flow defects, both from the guide's new order:

### M-2. A Confirm on the closed row leaves the guide on step 1 (Medium)

**The defect.** On a used list in the must-ship state, the guide names the job "Remove expired stock". Its row carries the marker, and Confirm stands on the closed row: "Confirm acts on the job's whole list, whether or not the rows are open". Step 1 is done only when "the rows of a job" are open, and "Part 1 runs in order". So a juror who presses Confirm without opening the rows completes nothing. The job is then no longer open, the guide names the shipping rule, and the finish reports a choice that "kept things as they are". That is the case the fixed order was ruled to prevent (P-2), on a route that is tested in full and timed.

**Fix 1.** `EXPERIENCE.md`, The Guide, "The eight steps", step 1, "Done when". Now: `A decision-detail is open, or the rows of a job. The guide points at the item it names; anything the reader opens counts`. Replace with:

> A `decision-detail` is open, or the rows of a job are open, or Confirm is pressed in a job whose rows are closed. Confirm needs no open rows, so that press completes steps 1 and 2 together. The guide points at the item it names; anything the reader opens counts

**Fix 2.** `EXPERIENCE.md`, The Guide, Mechanics, row "Order". Now: `Part 1 runs in order.` Replace that sentence with:

> Part 1 runs in order, with the one exception that step 1 gives: a Confirm pressed in a closed job completes steps 1 and 2 together.

### M-3. The finish has no sentence for a result with no figure before and after (Medium)

**The defect.** The finish says "You approved "{title}". {Figure} went from {before} to {after}." or "You confirmed "{title}". {Figure} went from {before} to {after}." Two items of the guide's order have no such figure in their result: "short today" ("The pack list is recorded: 131 lines ship, 8 wait.") and "Chase overdue shipments" ("18 shipments are marked as chased."). In the full plan "short today" is second in the order, so it is the item of the route that starts on a used list.

**Fix.** `EXPERIENCE.md`, The Guide, "The finish state", row "What was seen". After the sentence for a leave-as-is choice, add:

> Where the result names no figure before and after, the second sentence is the result's own: "You approved "Candy canes are short today". The pack list is recorded: 131 lines ship, 8 wait. The choice is in the decision log."; "You confirmed "Chase overdue shipments". 18 shipments are marked as chased. It is in the decision log." Where the result names more than one figure, the finish gives the first.

### L-10. UJ-1 cites a drawing of the online demo (Low)

`EXPERIENCE.md`, UJ-1, step 2 cites Home, section 7 for a local install. That section draws the header of the online demo, with "List starts fresh" over "Not due", which a local install never shows. The header of a local install is on the "not drawn" list. Fix: add after the link `, which draws the online demo's header`.

## 7. The new text itself

The added and changed lines were read against the standard: plain words, short sentences and US spelling. No British spelling was found. The Low findings:

**Sentences that contradict a nearby sentence**

- **L-11.** `EXPERIENCE.md`, Mechanics, "The "Next" line": "Step 1's line is the one stated exception". Two sections on: "The two lines for nothing open may wrap to a second line, as step 1's line does." DESIGN has both. Fix: `Step 1's line and the two lines for nothing open are the stated exceptions (owner): step 1's line keeps the wording …`
- **L-12.** `EXPERIENCE.md`, "Other states of the "Next" line", first row: after "an action failed, was refused", marker and button are "Unchanged". The second row says the marker moves when the named item "was settled elsewhere" or "failed", which is what a failed or a refused Approve leaves. Fix, first row, third cell: `Unchanged, until the next row applies`.
- **L-13.** `EXPERIENCE.md`, `decision-count`: "After the reader's own action it carries the changed-figure highlight". The highlight's own section says "after the reader's own Approve", and by AD-4 the screen cannot know that another action of the reader's moved the count. Fix: `After the reader's own Approve`.
- **L-14.** `EXPERIENCE.md`, `figure-link`: "Each decision and each job has one, to the rows behind its main number", while the same cell gives "order short parts" a second link, "See supply against need by week". `figure-rows` calls the week-by-week table "a second block", which reads as part of the first link. Fix: add after "has one, to the rows behind its main number": `"Order short parts" has a second, which opens the week-by-week table as a block of its own.`

**Sentences that are unclear or say too little**

- **L-15.** `EXPERIENCE.md`, the mark "Changed since the last reset": "A decision or a job has changed the data since the list was last fresh." A change of the minimum days in Settings changes the data too, and is neither. Fix: `A decision, a job or a change in Settings has changed the data since the list was last fresh. The README's answer is for a fresh list.` The mockups draw the sentence (Tasks, sections 4 and 8).
- **L-16.** `EXPERIENCE.md`, the banner for changes that are stopped: "An action could not be completed or put back. A reset starts them again." The sentence is a string of its own, and "them" refers to the lead word, which is another field. Fix: `An action could not be completed or put back. A reset starts changes again.`
- **L-17.** `EXPERIENCE.md`, "Sign-in: checking; wrong name or password; no answer": "Check the account in the README and try again." On the online demo the README's line does not show, and the README does not give the shared account. Fix: add to the first cell `On the online demo the message is its first sentence alone.`

**Sentences that read as change notes**

- **L-18.** `EXPERIENCE.md`: "The numbers S19, which was the date change, and S26, which was the assistant demonstration, are not in use" (line 142); "For the architecture", item 2 ("No longer needed: no visitor can ask for a reset or a change of date") and item 9 ("No longer needed: the health view covers the weather feed only"). Fix: `The numbers S19 and S26 are not in use and are not given to another surface.` Delete items 2 and 9, or reduce each to what the screen now does.
- **L-19.** `DESIGN.md`: "With a time, "10:19 AM EST", the free room was reported as 46 px in … and as 45 px in … The two files draw the same header, and it measures 45.9 px in both." (Widths at 1024, first row.) Fix: `With a time, "10:19 AM EST", 45 px are free (Decision, sections 4 and 6; Tasks, sections 1 to 6 and 8).` And "For the architecture", item 5: "This item went with the manifest: AD-18 says there is none." Fix: delete the item, or `Settled by AD-18: there is none.`

## The three Low findings most worth fixing

1. **L-3**, the account line beside the "Dashboards" entry. If the test of the shared sign-in fails, a juror who follows the finish to "Other views" meets a sign-in with no hint.
2. **L-9**, the unavailable button and "Change to {n} days" on the current value. A builder has to guess, and a press that changes nothing could start the demo's clock.
3. **L-4**, the pack-first list's sentence on this week's need. It is a consequence of PRD FR-20 with no place on the screen.
