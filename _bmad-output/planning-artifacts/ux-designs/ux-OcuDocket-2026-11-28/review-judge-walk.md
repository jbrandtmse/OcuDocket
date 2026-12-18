# Review: a judge's walk through the route

Reviewed on 2026-11-28: `EXPERIENCE.md` and `DESIGN.md` (both status draft), `mockups/direction-ocu-family.html`, `.memlog.md`, `.working/source-extract.md` and `.working/reference-uis.md`. The mock was opened in a browser and measured at its 1024 by 768 frame; figures marked "measured" come from it. The tab is closed. No other file was changed.

## Verdict

On a clean run the route fits the 5 minutes in all four walks: 4:11 and 4:09 on the online demo on a laptop, 4:29 on an upright tablet, and 4:46 on a local install counted from the sign-in. Time is not its weak point; content and interruption are: in the full plan the guide opens the $499.90 candy cane decision, whose Approve names no figure that moved, and on the shared online demo about one judge in seven meets the timed reset mid-route, while other visitors can remove Part 1 or spoil the task checks. Choose which decision the guide opens, keep the "Next" line in sight, let the guide's button open views, and say in one sentence what the product is, and the route shows the main features with time to spare.

## The four walks against the budget

The judge is a first-time visitor who does what each "Next" line says and reads what it names, and does not explore. The step-by-step walks are in the appendix.

| Walk | Total | Against 5:00 | Against the documents' 4:25 | What sets it apart |
| --- | --- | --- | --- | --- |
| 1. Online demo, full plan, laptop | 4:11 | 0:49 under | 0:14 under | No large-amount step. The result notice names no before and after |
| 2. Online demo, must-ship state, laptop | 4:09 | 0:51 under | 0:16 under | The large-amount step adds 0:04. The strongest version of Part 1 |
| 3. Local Docker install, full plan, from the sign-in | 4:46 (4:24 from the home view) | 0:14 under | 0:21 over | Two sign-ins: 0:22 at the start, and about 0:15 more at the IRIS BI dashboards |
| 4. Online demo, full plan, upright tablet, by touch | 4:29 | 0:31 under | 0:04 over | Taller strip, longer views, a scroll back up to the strip before each "Show me" |

What one mishap does to walk 1 (4:11):

| Mishap | Added | New total |
| --- | --- | --- |
| The decision call takes the full 10 seconds | 0:05 | 4:16 |
| The Approve fails once and is pressed again | 0:15 | 4:26 |
| The timed reset lands during Part 2 | about 1:05 | about 5:16 |
| The timed reset lands during Part 1 | about 1:55 | about 6:06 |
| Another visitor approves the same decision first | about 1:07 | about 5:18 |
| No decision is left and a reset is offered | about 1:10 | about 5:21 |
| No decision is left and a reset is refused | Part 1 cannot be done | The route cannot be finished |
| The weather source is down | none | 4:11 |
| The dashboards cannot be opened | saves about 0:08 | about 4:03, with task 4's dashboards unseen |

## Findings

Counts: 1 critical, 6 high, 8 medium, 8 low.

### Critical

**F1. In the full plan the guide opens the smallest decision, and its Approve moves no figure.**

- Passage: `EXPERIENCE.md`, The Guide, "The eight steps", step 1 ("the first `decision-row`"); "The guide in the must-ship state", closing line ("In the full plan the first decision is 'Candy canes are short today'"); State Patterns, "Done, short today"; "The finish state"; Key Flows, the judge's route, "Climax". Source: `.working/source-extract.md` section 5B, "Short today"; PRD FR-15, FR-36.
- What the judge meets: the first decision is worth $499.90. Its notice reads "Done. The pack list is recorded: 131 lines ship, 8 wait. 1 shipment is marked as chased. 4 decisions left." No figure is named before and after, although the Key Flow promises "a number change, with the old and new values named". There is no large-amount step. The decision has no assumption note in the PRD or in this document, yet step 2's "Next" line says to read "the assumption note beside it", and FR-36's rehearsal asks the reader for "one thing the data could not show". The finish state's sentence "saw {figure name} go from {before} to {after}" has no values to fill for this decision; only the leave-as-is variant is written.
- Why it matters: the product's main claim is that approving changes the data. In the must-ship state the route shows it well ($415,894.50 → $72,437.00, with the large-amount step and three notes). In the full plan, which is the plan, it does not.
- Suggested fix, one of two. (A) The guide names its decision: step 1 reads "Open the largest decision: Stop buying parts that are already covered." whenever that decision is open, in both build states. Part 1 is then the same route in every build state. This asks PRD FR-36 to say "the decision the guide names" in place of "the first decision". (B) Keep "first" and give the candy cane decision the payoff: a before-and-after pair in its notice and in the finish state, from the PRD's own figures (revenue that waits today, $499.90 → $279.92; lines that wait, 10 → 8), and its one stated doubt ("the pack list is a plan; OcuDocket does not record packing or shipping") set as an assumption note beside the option. For the shared demo, add one rule either way: when the named decision is gone, the guide takes the first open decision whose recommended option changes a figure, and falls back to a leave-as-is decision only when nothing else is left.

### High

**F2. The timed reset interrupts about one online judge in seven, and nothing at arrival says so.**

- Passage: `EXPERIENCE.md`, The Guide, "Online demo and local install" ("A reset during the route"); State Patterns, "A reset in 2 minutes" and "Reset in progress"; Sub-states of the "Next" line. PRD FR-37.
- What the judge meets: the route takes 4:10 to 4:30 and the demo resets every 30 minutes, so about 15 in 100 visits cross a reset. The warning comes 2 minutes before, which is shorter than the route. The reset freezes the screen for up to 60 seconds, and if Part 1 was under way it starts again. That is 5:16 to 6:06. A judge who arrives with "in 3 min" in the header is not told to wait or to start elsewhere. (OcuTalon warned 5 minutes before the reset on a 2-minute route.)
- Suggested fix: with no PRD change, when fewer than about 6 minutes remain and step 3 is not done, the "Next" line says "The demo resets in {n} min and clears decisions. Start with the four tasks; a reset does not change them." and "Show me" points at step 5. Show the countdown in the strip as well. A stronger fix needs the owner and the PRD: FR-37 says "The timed reset is never held back by a visitor's actions"; letting it wait up to five minutes for a visitor who has just acted would remove the interruption.

**F3. On the shared demo, other visitors can take Part 1 away, and the refusal does not say when it ends.**

- Passage: `EXPERIENCE.md`, State Patterns, "No decision left, online demo, a reset would be refused"; Sub-states of the "Next" line, "No decision is left, and a reset is refused"; Key Flows, the judge's route, failure paths. `.working/source-extract.md` section 3, UJ-4 edge case.
- What the judge meets: with no decision left and another visitor active in the last five minutes, the judge reads "It resets by itself at {time}, in {n} min", where n can be 29. The refusal itself ends after five quiet minutes, but the screen does not say so. Part 1 cannot be done, so the finish state can never be reached. A milder form is more common: only "Keep or relax the 3-week shipping rule" is left, its recommended option is leave-as-is, and the judge's Approve ends in "Nothing was changed."
- Suggested fix: say when the offer returns ("You can reset it at about {time} if nobody else acts") and turn the line into the button when it does. Let the "Next" line carry the same time. Let a judge open a settled decision from its decision log entry, read only, so that the options, the reason and the notes can still be seen. Let the finish state appear for Part 2 alone when Part 1 was not possible, and say so.

**F4. The task checks compare the README with live, shared data, so a changed row reads as a failed test and cannot be checked again.**

- Passage: `EXPERIENCE.md`, The Guide, "What steps 5 to 8 open", the three marks; "The finish state" ("Task checks: {n} of 4 match the README"); Key Flows, the judge's route, "A check does not match".
- What the judge meets: any visitor's action since the last reset can change a checked figure (removing expired stock changes task 4's expired stock figure, and perhaps its 52.6% share as well). The row then says "Changed by an action since the install", wording that fits a local install, and the finish state reports "3 of 4". The judge cannot reset the demo while decisions remain, so the figure cannot be checked for up to 30 minutes. The route's own order makes this worse: step 3 puts an action in the decision log before the checks, so from then on every difference is labeled "Changed" and never "Differs", and a real defect is hidden. It is also not stated whether the guide's own Approve changes a checked figure: the candy cane decision marks one overdue shipment as chased, and task 4 expects "overdue shipments are 18".
- Suggested fix: record the checked figures at each install and reset, and compare the README with those. A row then reads "At the last reset: 18. Matches the README. Now: 17, changed at 10:14 AM by 'Chase overdue shipments'." The finish line counts what was checked: "4 of 4 match the README as of the last reset." Until then, name the action behind a changed row from the decision log, and say "since the last reset" on the online demo. Test that the guide's own step 3 leaves every checked figure unchanged in both build states.

**F5. The "Next" line scrolls out of sight after about 60 pixels, so steps complete, and the route ends, where the judge cannot see it.**

- Passage: `EXPERIENCE.md`, Information Architecture, "Frame" ("The guide strip scrolls with the page", UX-E5); Component Patterns, `guide-strip`; Accessibility Floor, focus table ("A view opens: the view's title"). `DESIGN.md`, "The first view rule".
- What the judge meets (measured): the strip's first row sits 76 to 124 pixels from the top and the header, 64 pixels, stays in place, so a scroll of about 60 pixels hides the "Next" line and "Show me". In an opened decision (the mock's stop-buying decision, with the header and strip above it) the reason ends about 940 pixels down and Approve about 1,004, so steps 2 and 3 are always done with the strip hidden. In a task check the judge scrolls to the last rows and must scroll back up to find "Show me". Step 8 and the finish state, the route's "second beat", can complete unseen. Where the page is scrolled when a view opens is not specified; if it opens at the view's title, the strip is hidden from the start.
- Suggested fix: while the guide is on and the strip is out of view, pin one line of it under the header: "Step 3 of 8 · Next: Approve it. · Show me". It exists only with the guide on, so Sam's screen loses nothing. State that every view opens scrolled to the top.

**F6. "Show me" costs a tap and a jump of two to three window heights where opening the view directly would be safe, and at step 1 it appears to do nothing.**

- Passage: `EXPERIENCE.md`, The Guide, Mechanics, "One button" and the paragraph after the table; Component Patterns, `guide-step` ("a tap on it does nothing"); Open items, UX-E8 ("This costs one extra tap at each step"). `.working/reference-uis.md`, Recorded lessons (the redundant guide button removed from OcuTalon).
- What the judge meets (measured on the mock, with the ninth KPI tile and the third entry added): the home view is about 2,500 pixels long at 1024 wide. The four tasks sit about 2,100 pixels down and the "Decision log" entry about 2,300. Steps 4 to 8 each need "Show me", a jump to the foot of the page, a search for the pill, and a second tap. At step 1 the target is already on screen, so the one filled button on the first view adds a pill and a focus ring and nothing else. At step 4 "Show me" carries the judge 2,300 pixels away from the result notice, whose link "See it in the decision log" does the same step in one tap. The eight step labels look like a row of links and do nothing when tapped.
- Suggested fix: the rule that the guide never does the step protects Approve. Opening a view "never changes data" (Interaction Primitives). So for steps 4 to 8 let the button open the view, labeled "Open it", and let step labels 5 to 8 do the same. At step 4, point at the notice's link while the notice shows. At steps 1 to 3, leave the button out when its target is in view. This saves about 4 seconds at each of five steps and removes five page jumps.

**F7. The first view tells the judge what to do first, but not what the product is or whose seat they are in.**

- Passage: `DESIGN.md`, "The first view rule" and Do's and Don'ts ("Show the full logo or the tagline in the header": don't); `EXPERIENCE.md`, Inspiration, "What was not taken: OcuTalon's splash page"; the mock, section 3.
- What the judge meets: at 1024 by 768 the guide's "Next" line and button are clear, and the height rule holds (the first decision ends at 480 pixels, measured). But the only words about the product are "OcuDocket", "5 decisions" and "You decide everything. Nothing changes until you say so." Nothing says this is a warehouse, who "you" is, or why the screen calls December 11 "Today" when the judge's calendar says late December.
- Suggested fix: one sentence in the strip, shown only with the guide on: "You are Sam, a warehouse manager, on the morning of Friday, December 11, 2026. These are the decisions your data needs from you." At 1024 wide it takes two lines, 52 of the 292 spare pixels; a shorter form fits one. Give each part its time while there: "Try a decision · about 2 minutes" and "Check the four tasks · about 3 minutes".

### Medium

**F8. Step 3's "Show me" has no target when no decision is open, and one conflict state has no "Next" line.**

- Passage: `EXPERIENCE.md`, "The eight steps", step 3 ("The Approve button of the open decision"); Sub-states of the "Next" line; State Patterns, "Conflict: settled elsewhere while open".
- What the judge meets: a judge who opens a decision, goes back to look at the list, and returns to the guide reads "Approve it." with a button that has nothing to point at. If another visitor settles the decision while the judge reads it, the view says "There is nothing left to approve here." and the guide still says "Approve it."
- Suggested fix: give step 3 the fallback step 2 has (the first `decision-row`), and add a sub-state: "That decision was approved in another session. Open the next one: {title}."

**F9. The "Next" lines as written do not fit the strip's one row.**

- Passage: `EXPERIENCE.md`, "The eight steps", "Next" line column; `DESIGN.md`, `guide-strip` ("Row one, 48 px"; "185 px high at 1024") and "The first view rule".
- What the judge meets (measured): the row has 476 pixels for the "Next" line at 1024 wide and 572 on a laptop. The mock's line, "Open the first decision.", is 280. This document's first line, "Open the first decision: Candy canes are short today.", is 529; the must-ship one is 647; step 2's is 729; steps 4, 7 and 8 are 514, 640 and 605; the refused-Approve line is 951. So the strip changes height from step to step, the page under it moves by 26 pixels each time, and the height budget's 185 is not the real figure.
- Suggested fix: hold each line to about 45 characters (the pill already marks the decision, so the title can go), or give the row two lines at every step and add 26 pixels to the budget. Put the long sub-state messages in the `banner` or the notice, not the strip.

**F10. The time budget holds on a clean run, but its lines and its reserve do not match the walks.**

- Passage: `EXPERIENCE.md`, The Guide, "Time budget"; Open items, UX-E11.
- What the walks show: the budget has no line for arriving and working out the screen (0:14), and it is generous at step 3 (0:25 against 0:16 to 0:20) and step 7 (0:35 against 0:24 to 0:28). The two errors cancel on the online demo. On a local install the reserve of 0:35 is spent by the two sign-ins alone (0:22 and about 0:15), and the budget names only the first. Nothing is held back for the online demo's own events, which are likelier than a slow decision call.
- Suggested fix: add "Arrive" (0:15) and the dashboards' sign-in to the table, state the local total from the sign-in, and time both the clean route and one reset in the rehearsal.

**F11. Step 2 completes on a timer the judge cannot see.**

- Passage: `EXPERIENCE.md`, "The eight steps", step 2 (the 2-second rule, UX-E10).
- What the judge meets: on a tall window the reason is inside the window when the decision opens, so step 2 is marked done 2 seconds later, before anything is read, and the prompt to read the assumption note is replaced by "Approve it." On a short window it completes while the strip is hidden. It can never block, because Approve also completes it, so the timer adds nothing.
- Suggested fix: complete step 2 on Approve only, or merge steps 2 and 3 into "Read the recommended option, then approve it." Word the line from the open decision, so that it names a note only where there is one.

**F12. The finish state has not been drawn, and it does not fit where `DESIGN.md` puts it.**

- Passage: `EXPERIENCE.md`, "The finish state"; `DESIGN.md`, `guide-strip` ("row one holds a `status-pill` … and a `body` sentence"), UX-D15.
- What the judge meets: the sentence is about 40 words, which is three lines at 1024. "More to try" has up to eight links and "Run again" is a button; `DESIGN.md` places neither. The strip would grow by 200 pixels or more and push the open view down. The links carry no "look for" line, which OcuTalon's panel had. After a reset the sentence still says "It is in the decision log", when the log is empty.
- Suggested fix: draw it. Keep "More to try" to three items, each with one "look for" line, chosen for what the route misses (see the coverage table). Drop the log sentence after a reset.

**F13. On an upright tablet, none of the six views on the route has a layout.**

- Passage: `DESIGN.md`, "Views, widths and long text", the table "Under 1024 px wide", and Gaps 2; `EXPERIENCE.md`, Responsive & Platform, "768 by 1024".
- What the judge meets: the table covers the header, the strip, the decision row, the job row, the note, the KPI grid and the large-amount step. It does not cover `option-block` (a 348-pixel note column), `log-entry`, `task-check` (two equal columns and a pill) or `figure-rows`. The header is 116 pixels and stays in place, and the wrapped strip is about 250 to 290 pixels (my estimate, from applying the wrap rules to the mock), so about 40% of the screen is used before a view begins.
- Suggested fix: specify and draw the decision, the decision log and one task check at 768 wide. On that width fold the two step rows into "Step 3 of 8" with the "Next" line.

**F14. The dashboards open in a tab that OcuDocket does not control.**

- Passage: `EXPERIENCE.md`, State Patterns, "Task 4, dashboards" and "dashboards cannot be opened"; Open items, Gaps 5; `.working/source-extract.md` section 6, "License" and "IRIS BI".
- What the judge meets: the link's target is not named. If it is the product's list of dashboards, the judge must pick one. On a local install a second sign-in appears there. On the online demo a used-up license shows as the product's own error unless the screen learns of it first, which the document leaves open.
- Suggested fix: link straight to the one dashboard whose figures agree with the KPIs, and name it in the link. On a local install show the account's name beside the link. Decide how the screen learns the dashboards are unavailable before the build.

**F15. Task check 3 has no state for "the issue has not been raised yet".**

- Passage: `EXPERIENCE.md`, State Patterns, "The task checks"; Open items, Gaps 2. `.working/source-extract.md` section 5D (task 3's issue within 2 minutes); PRD FR-26.
- What the judge meets: for up to 2 minutes after an install or a reset, the recorded sample's issue may not exist, and step 7 cannot complete. The check also cannot be written yet: no source gives the sample's values. And the judge sees an issue that already exists, with nothing to show what raised it.
- Suggested fix: add the state ("The issue is being raised from the recorded sample. This takes up to 2 minutes."), and show beside the issue the rule that raised it (90% for 12 hours in a row) and the time it was raised.

### Low

| # | Finding | Passage | Suggested fix |
| --- | --- | --- | --- |
| F16 | On the shared demo every other visitor's Approve raises a `banner` of 68 pixels or more, which pushes the page down while the judge is about to tap. | State Patterns, "A change made elsewhere"; `DESIGN.md`, `banner` | On the online demo, raise it only for the decision the reader has open. Let the list and the count change in place for the rest. |
| F17 | Step 3 waits for the decision to leave the refreshed list. If the refresh lags, the notice says "Done" and the step is not marked. The "no answer" outcome has no "Next" line. | "The eight steps", step 3; State Patterns, "No answer"; Gaps 6 | Complete step 3 on the call's success. Add a sub-state for an outcome not yet known. |
| F18 | "If another view is open, it first returns to the home view" contradicts the targets of steps 2, 3 and 6, which are inside a view. | Mechanics, "One button" | Say "if the target is not in the open view". |
| F19 | In the shared decision log every entry is by "Demo visitor", so the judge's own is told only by its time. | State Patterns, "The decision log"; step 4 | Mark the entry that completed step 3 "Your choice". The guide already knows which it is. |
| F20 | The guide's markers live in the browser and outlast a reinstall at the same address, so a fresh install can open on a finish state from an earlier run. | "The switch that hides the guide", "What is remembered" | Clear the markers when the server reports an install or reset the browser has not seen. |
| F21 | On an IPM install the guide is off, and a judge checking that install gets no route unless the header switch is noticed. | "The switch that hides the guide", "The default" (UX-E13) | Keep it off, and say so where the README covers the IPM install. |
| F22 | With the guide off, Sam's screen keeps "The four tasks", "Matches the README" and an API address. These serve the judge at Sam's expense. | "The switch that hides the guide", "Off"; `task-check` | The PRD asks for the ways in (FR-3). Rename the heading for Sam, for example "Checks", and keep the README wording inside the checks. |
| F23 | Two results of one press are possible for short today: "See the pack list" and "See it in the decision log". The document does not say whether the notice shows both. | `result-notice`; State Patterns, "Done, short today" | Show both, the decision log first, since it is the guide's next step. |

### Checked and found sound

- The weather source is down: task check 3 says "The check above does not need it", step 7 still completes, and the strip is never replaced by an error.
- A decision call fails: the notice says what happened, that nothing was changed, and what to do; the "Next" line follows. It costs about 0:15.
- The Approve is refused: the words are plain and the guide points at the next decision. The cost is time (about 1:07), not confusion.
- The large-amount step in the must-ship state: one clear dialog, 0:05, and the "Next" line prepares for it.
- The first view's height: the rule holds at 1024 by 768 with the guide on, in both build states, with room for one wrapped line.
- Part 2 in any order, and step 6's change to "Run the example": both work as written.

### Who pays: the judge or Sam

| Choice | Serves | Costs |
| --- | --- | --- |
| The guide's button never opens anything (F6) | The rule that only Sam's own controls act | The judge: five extra taps and page jumps |
| The strip scrolls with the page (F5) | Height on Sam's screen | The judge: the "Next" line is hidden for most of the route |
| The four tasks and the decision log sit last on a 2,500-pixel page | Sam's order: decisions first | The judge: every Part 2 target is three windows down |
| Nothing on the first view explains the product (F7) | Sam, who needs no introduction | The judge's first 15 seconds |
| The task ways, the README marks and an API address stay with the guide off (F22) | The judge | Sam, slightly |
| The guide is on by default on a Docker install | The judge | Sam, once: one tap hides it and the browser remembers |

## Feature coverage

Features are from `.working/source-extract.md`, sections 4 and 5. "Wanted by" marks the gaps a judge scoring Complexity (C), Usability (U) or Applicability (A) would most want closed.

| Feature | On the route | Wanted by |
| --- | --- | --- |
| Decision list: as-of date, count, deadline groups, money at risk, recommended option in each row (FR-1, FR-3, FR-4) | Seen: arrival, step 1 | |
| An opened decision: what is at risk, options with effects, one recommended option with its reason, a leave-as-is option (FR-5) | Seen: step 2 | |
| Assumption notes beside the numbers (FR-6) | Must-ship: seen. Full plan: the candy cane decision has none | A, U |
| Approve changes the product's data and a figure moves, with no reload (FR-8, FR-11) | Must-ship: seen. Full plan: the decision leaves, but no figure is named (F1) | C |
| Large-amount step (FR-9) | Must-ship: seen. Full plan: reachable, not on the route | |
| Progress line and a plain result (FR-10) | Seen: step 3 | |
| Decision log: time, who, channel, option, effect (FR-23) | Seen: step 4 | |
| Task 1, supplier on-time (FR-24) | Seen: step 5 | |
| Task 2, the next-expiring-lot API, run from the screen (FR-25) | Seen: step 6. The full response is one more tap | |
| Task 3, the humidity alert from the recorded sample, with the live reading (FR-26, FR-30) | Seen: step 7 | |
| Task 4, the warehouse KPIs (FR-27) | Seen: step 8, as five rows | |
| Task 4, the IRIS BI dashboards and pivot tables (FR-29) | Offered at step 8, not needed for it | C |
| What is behind a figure: the rows that add up to it (FR-7) | Reachable, not on the route. The judge passes its link in step 2 | U, C |
| "To do and watch": three jobs with Confirm and a selection (FR-18 to FR-21) | Reachable, not on the route. "Show me" jumps over it | A, U |
| Storm warning in "To do and watch" (FR-22) | Its content is seen in task check 3. The row is one link away | |
| KPI tiles and their definitions (FR-27, FR-28) | Jumped over. A definition is one tap inside task check 4 | |
| The other decisions, above all the shipping rule: expiring stock is the largest problem in the data (PRD §1.1, FR-13) | Reachable, not on the route | A |
| Settings: the minimum days changed, and everything worked out again (FR-33) | Reachable, not on the route. No Key Flow reaches it | A |
| Undo (FR-45, build step 2b) | Reachable, not on the route | U |
| Pack list (FR-15) | One tap from the notice or the log entry at step 4 | |
| As-of date switch (FR-2, build step 2b) | Local: reachable. Online: in the header, left out of "More to try" | |
| A follow-on decision after a cautious option (FR-12) | Reachable, not on the route | |
| Data feeds, the health view (FR-31) | Reachable, not on the route | |
| A second session: refused Approve, a change made elsewhere (FR-11) | Not on the route. Met only by accident on the shared demo | |
| MCP server and the canned request (FR-42 to FR-44) | Not reachable from the screen on a local install. Online: only through the assistant demonstration | C |
| Assistant demonstration (FR-46, online, build step 6) | Reachable: a link at the foot of the home view and in "More to try" | C |
| Rules, not a model: how a recommendation is worked out (PRD §1) | Not stated anywhere on the screen | C |
| Sam's screen with the guide hidden | Reachable: the header switch | U |
| Light and dark | Reachable: the header | |
| One-command install, reset command, back-test, second dataset (FR-32, FR-34, FR-39, FR-40) | Outside the screen: the README and the terminal | |

Most wanted, by criterion:

- **Complexity:** a figure moving through the product's own issue flow in the full plan (F1); the dashboards actually opened; the MCP server, which the route never mentions.
- **Usability:** the rows behind a figure, one job confirmed in "To do and watch", and Undo.
- **Applicability:** the expiring-stock decisions, a job, and the 3-week rule changed in Settings. The route's one decision in the full plan is the least typical of the five.

## Cheapest changes that save the most

1. **Name the decision the guide opens** (F1). One rule and one line of wording. It gives the full plan the same payoff the must-ship state already has.
2. **Let the guide's button open views at steps 4 to 8, and use the notice's link at step 4** (F6). Saves about 0:20 and five page jumps, and removes the button that seems to do nothing.
3. **Pin the "Next" line under the header while the guide is on, and open every view at the top** (F5). The judge always sees what is next, and sees the finish.
4. **Add one sentence to the strip saying who the judge is and what the list is** (F7). One or two lines of height.
5. **When a reset is under 6 minutes away, say so and start with the four tasks** (F2). No PRD change.
6. **Compare the task checks with the figures at the last reset, and name the action behind a changed row** (F4). The checks then pass on a shared demo.
7. **Hold each "Next" line to about 45 characters** (F9). The strip stops changing height.
8. **Give step 3 a target when no decision is open** (F8). One table row.
9. **Three "More to try" items with a "look for" line each** (F12): the rows behind a figure, one job in "To do and watch", and the assistant demonstration online or Undo on a local install.
10. **Link straight to one named dashboard, and show the account's name beside the link on a local install** (F14). Saves about 0:10 in walk 3.

## Appendix: the four walks, step by step

Basis for every estimate:

- Reading at 225 words a minute, the middle of 200 to 250. A row of a figure table compared in about 3 seconds.
- A tap or click: 1.5 seconds. Finding an unfamiliar control first: 2 seconds.
- Waits as stated: first load within 3 seconds (2 used); the decision call about 5 seconds; a view under 1 second.
- Laptop: a browser window about 700 pixels high, the content 1,120 pixels wide.
- Where a document gives no wording (the candy cane decision, the task checks), word counts are taken from the nearest written example. The mock's opened decision is 127 words down to Approve (measured).
- "Mechanics" in steps 5 to 8 is 7.5 seconds: find "Show me" (2), tap it (1.5), find the pill after the jump (2), tap the way in (1.5), the view loads (0.5).

### Walk 1. Online demo, full plan, laptop

| Step | Sees and reads | Taps and waits | Time | Basis |
| --- | --- | --- | --- | --- |
| Arrive | The header (as-of date, "Guide On", next reset), the strip with step 1 current, "5 decisions", the candy cane row under "Today", three more rows. Reads the "Next" line, "About 5 minutes", the count line, and scans the eight step labels: about 45 words | No tap. First load, 2 s | 0:14 | 45 words is 12 s, plus the load |
| 1 Open the first decision | The first row: title, deadline, money at risk, recommended option, about 30 words | "Show me" (likely: it is the one filled button; a pill appears and nothing opens), then the row. The decision loads, under 1 s | 0:15 | 8 s reading, 2 s choosing between the button and the row, two taps, 1 s seeing that nothing opened, 1 s load |
| 2 Read the recommended option | The decision under the header and strip. The recommended option begins at the fold. Reads the "Next" line (13 words), what is at risk (about 40), the option, its effect and its reason (about 60), then looks for the assumption note the line names; none is specified | One scroll of about 250 pixels, which hides the strip. No wait; the 2-second rule passes unseen | 0:41 | About 115 words is 31 s; scroll 2 s; finding one's place 3 s; the search for a note 5 s |
| 3 Approve it | Approve under the reason; the progress line; then the home view with the notice (22 words), "4 decisions" and "Nothing is due today" | Approve. The decision call, about 5 s | 0:16 | 1.5 s tap, 5.5 s wait, 6 s reading, 3 s taking in the shorter list |
| 4 Open the decision log | The "Next" line (11 words) and the notice. Then the log entry: time, "Demo visitor", channel, title, option, effect, about 45 words | "Show me" (a jump of about 2,300 pixels), then "Decision log". Or one tap on the notice's link | 0:22 | 3 s reading the line, two taps, 2 s finding the pill, 1 s load, 12 s reading, 1 s |
| 5 Supplier on-time | The foot of the home view with the pill, then task check 1. Reads the "Next" line, the task line (about 15 words), two or three of six rows closely, the marks on the rest, the definition (about 20) | "Show me", then "Supplier on-time" | 0:28 | Mechanics 7.5 s; 2 s; 4 s; 10 s; 5 s |
| 6 Next-expiring lot | The example request, its address, the expected answer (about 45 words). After the run: the answer and its mark (22 words) | Scroll back up to the strip; "Show me"; the way in; "Run the example". The call, about 1 s | 0:29 | 1 s scroll; mechanics 7.5 s; 12 s; 1.5 s tap; 1 s wait; 6 s |
| 7 Storm warning | The issue: start, length, peak, when recorded; the soft goods exposed; the live reading with its time. About 70 words | "Show me", then "Storm warning" | 0:28 | Mechanics 7.5 s; 19 s; 1.5 s |
| 8 Warehouse KPIs | The task line; five rows compared with the README; the dashboards link. Then a dashboard in a new tab | "Show me"; the way in; "Open the IRIS BI dashboards"; back to the first tab. The new tab loads, about 4 s | 0:43 | Mechanics 7.5 s; 4 s; 15 s; 1.5 s; 4 s; 8 s looking; 2 s returning; 1 s |
| Finish | The finish state in the strip, if it is in view: about 40 words, then a glance at "More to try" | A scroll up, if the strip is hidden | 0:15 | 2 s; 11 s; 2 s |
| **Total** | | 16 taps | **4:11** | Part 1 by 1:48, Part 2 in 2:08 |

### Walk 2. Online demo, must-ship state, laptop

| Step | Sees and reads | Taps and waits | Time | Basis |
| --- | --- | --- | --- | --- |
| Arrive | "2 decisions"; under "Today", "Nothing is due today. 2 decisions are due this week."; "This week" with stop buying first. Step 7 reads "Humidity alert". The "Next" line names the decision and takes two lines | First load, 2 s | 0:14 | As walk 1 |
| 1 | The "Today" line (10 words) and the first row (18 words). The title in the "Next" line removes any doubt about which row is "first" | "Show me", then the row | 0:16 | 7 s reading; the rest as walk 1 |
| 2 | Money at risk, the ten covered parts, the recommended option, its effect and reason, the note beside "Cancel". About 130 of the 165 words above Approve | One scroll of about 300 pixels | 0:40 | 35 s; 2 s; 3 s. The note is there, so no search |
| 3 | The large-amount step: the option, $343,457.50, "Amounts of $10,000 or more ask first.", two buttons (about 20 words). Then the notice: "$415,894.50 → $72,437.00. 1 decision left." (15 words) | Approve; "Agree to cancel $343,457.50". The decision call, 5 to 6 s | 0:20 | 1.5 s; 5 s reading and deciding; 1.5 s; 6 s wait; 4 s; 2 s |
| 4 | As walk 1 | As walk 1 | 0:22 | |
| 5 | As walk 1 | As walk 1 | 0:28 | |
| 6 | As walk 1 | As walk 1 | 0:29 | |
| 7 Humidity alert | The issue with its humidity figures and no figure for soft goods: about 55 words | "Show me", then "Humidity alert" | 0:24 | Mechanics 7.5 s; 15 s; 1.5 s |
| 8 | As walk 1 | As walk 1 | 0:43 | |
| Finish | The finish sentence with the before and after; a shorter "More to try" | | 0:13 | |
| **Total** | | 17 taps | **4:09** | |

### Walk 3. Local Docker install, full plan, from the sign-in

| Step | Sees and reads | Taps and waits | Time | Basis |
| --- | --- | --- | --- | --- |
| Sign in | The mark, "Sign in to OcuDocket", two fields, "Use the account from the README." The install's terminal printed the address and the account's name; the password is in the README | Find the account in another window; tap Name and type; tap Password and type or paste; "Sign in". "Signing in…" and the first load, about 3 s | 0:22 | 6 s finding; 3 s and 5 s typing; three taps; 3 s wait |
| Arrive | As walk 1, with no reset time in the header | | 0:12 | The load is counted above |
| 1 to 7 | As walk 1. The log entry at step 4 carries the account's name | As walk 1 | 0:15, 0:41, 0:16, 0:22, 0:28, 0:29, 0:28 | |
| 8 | As walk 1, with the line "The dashboards may ask you to sign in. Use the account from the README." The new tab opens on the product's sign-in | As walk 1, plus a second sign-in | 0:58 | Walk 1's 0:43, plus about 15 s to type the name and password again |
| Finish | "Task checks: 4 of 4 match the README", if the judge's own Approve changed none of them (F4) | | 0:15 | |
| **Total** | | 19 taps and two sign-ins | **4:46** | 4:24 from the home view, as the documents count it |

### Walk 4. Online demo, full plan, upright tablet (768 by 1024), by touch

| Step | Sees and reads | Taps and waits | Time | Basis |
| --- | --- | --- | --- | --- |
| Arrive | The header in two rows (116 pixels), the strip wrapped (about 250 to 290 pixels), the count, "Today", and the first row stacked on three or four lines. The first decision is above the fold | First load, 2 s | 0:15 | One more second to scan a wrapped strip |
| 1 | As walk 1 | "Show me", then the row | 0:16 | |
| 2 | The same words. Each note sits under its line, so the view is longer | Two or three flicks; the strip is hidden | 0:43 | Walk 1's 0:41, plus 2 s of scrolling |
| 3 | As walk 1. The notice wraps to two or three lines | Approve. About 5 s | 0:16 | |
| 4 | As walk 1 | As walk 1 | 0:23 | 1 s more to find the pill |
| 5 | As walk 1. The table's rows wrap; the layout is not specified (F13) | Scroll back up to the strip; "Show me"; the way in; a flick to the last rows | 0:31 | Walk 1's 0:28, plus 3 s of scrolling |
| 6 | As walk 1 | As step 5, plus "Run the example" | 0:31 | |
| 7 | As walk 1 | As step 5 | 0:31 | |
| 8 | As walk 1. The dashboards are the product's own pages and are not made for touch | As walk 1; changing tabs on a tablet is slower | 0:48 | Walk 1's 0:43, plus 2 s of scrolling and 3 s on the tabs |
| Finish | The finish state, tall at this width | A flick up to see it | 0:15 | |
| **Total** | | 16 taps and about 12 flicks | **4:29** | |
