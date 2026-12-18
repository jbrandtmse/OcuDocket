---
title: "PRD changes from the UX work: OcuDocket"
status: applied
applied: 2026-11-29
created: 2026-11-28
applies-to:
  - ../../prds/prd-OcuDocket-2026-11-28/prd.md
  - ../../prds/prd-OcuDocket-2026-11-28/addendum.md
authority: .memlog.md
---

# PRD changes from the UX work: OcuDocket

**Applied on 2026-11-29.** The PRD and its addendum now hold all 21 changes, and the open questions have their outcomes. See [Applied on 2026-11-29](#applied-on-2026-11-29) at the end. The rest of this list is kept as written, as the record of what was asked.

This is the list of changes that bring OcuDocket's PRD and its addendum into line with the owner's UX rulings of 2026-11-28, and with one ruling of 2026-11-29 (PC-21). Those rulings, recorded in `.memlog.md` in this folder, are the authority for every change here, and a point that no ruling supports is under "Open questions" and not among the changes. Until the PRD is updated, `EXPERIENCE.md` and `DESIGN.md` govern the screen wherever they go beyond the PRD. To use the list, run the PRD process in update mode and apply the changes one at a time: each entry gives the place, today's wording, the new wording, the other places that change with it, and what follows from it.

Conventions:

- (`prd.md` 242) is line 242 of the PRD as finished on 2026-11-28 (1,090 lines). (`addendum.md` 440) is the same for the addendum (490 lines). Text in quotation marks after such a mark, or in a block under **Now**, is the file's exact wording.
- "memlog 29" is line 29 of `.memlog.md`.
- FR-47, FR-48, and section 4.14 are the next free numbers. The PRD process may place the new requirements elsewhere. The PRD's rule that numbers never change stays.
- Where more than one change touches a passage, each entry gives its own part, and [the appendix](#appendix-passages-that-more-than-one-change-touches) gives the passage as it reads with every change applied.
- Wording on the screen (button labels, the guide's sentences) stays in `EXPERIENCE.md`. The proposed PRD wording states the capability only.

## Summary

| # | PRD location | Change | Kind | Ruling |
| --- | --- | --- | --- | --- |
| PC-1 | New §4.14 and FR-47; FR-36; UJ-3, UJ-4; §9 | The guide is on Sam's screen on every install, on by default, with a switch that hides it | New requirement | "the guide is on by default on every install" (memlog 31); "with a switch to hide it" (memlog 15) |
| PC-2 | New FR-48 in §4.7; FR-3; FR-26; §7; UJ-3 | The four tasks are Part 2 of the guide, and each step opens a task check on Sam's screen | New requirement | "guide steps 5 to 8 each land on a task check" (memlog 30) |
| PC-3 | FR-47; FR-36; SM-3; §2.1; §5 | The whole guide takes 5 minutes or less, counted from the first view of Sam's screen. The rehearsal times a clean route and one with a reset | Changed requirement; success measure | "The 5 minutes or less is the budget for the whole route" (memlog 12); "clock starts at the first view of Sam's screen" (memlog 40) |
| PC-4 | FR-36; UJ-4; FR-47 | The demo script opens the decision the guide names, the "stop buying" decision, in place of the first decision | Changed requirement | "the guide names the decision a judge opens" (memlog 34) |
| PC-5 | FR-47 | The guide's button opens a part of Sam's screen. The guide never approves, confirms, or agrees | New requirement (a consequence of FR-47) | "the guide's button opens views and never approves" (memlog 36) |
| PC-6 | FR-47 | The guide opens with one sentence on who the person is and what the decision list is. Its finish says that recommendations come from stated rules | New requirement (a consequence of FR-47) | "one introduction sentence"; "every recommendation comes from stated rules, with no AI model" (memlog 38) |
| PC-7 | FR-3 | "In one row" for "in one line" | Wording clarified | "the PRD's wording should change from 'in one line' to 'in one row'" (memlog 25) |
| PC-8 | FR-3; addendum §7 | The first-view rule holds with the guide on | Wording clarified | No single ruling. It follows from "on by default on every install" (memlog 31) and "Known cost: height on a tablet" (memlog 15) |
| PC-9 | FR-3; §5; addendum §7; FR-48 | One exception to "no internal identifier": the full response in task check 2 | Changed requirement | "the one stated exception to PRD FR-3's 'no internal identifiers on Sam's screen'" (memlog 30) |
| PC-10 | §5, "Tablet first" | "Body text" means sentences and figures, at 18 pixels or more. Short labels are 16 pixels or more | Wording clarified | "short labels and pills are 16 px; sentences and figures stay at 18 px or more" (memlog 26) |
| PC-11 | §5, new bullet | Sam's screen follows the device's light or dark setting, with a control for System, Light, or Dark | New requirement (NFR) | "follows the device's light or dark setting, with a header control" (memlog 21) |
| PC-12 | FR-9; FR-45; FR-33; §3 "Action"; A-20 | A change to the minimum days in the settings asks first at a large amount and can be undone | Changed requirement; glossary; assumption reworded | "the same safeguards as the shipping rule decision" (memlog 29) |
| PC-13 | FR-48; §11 | The task checks compare with the figures recorded at the last install or reset | New requirement (a consequence of FR-48); open question added | "the figures recorded at the last install or reset" (memlog 39) |
| PC-14 | FR-37; UJ-4; §11 q.12; addendum §7 | A refused reset offer says when it will return | Changed requirement; open question widened | "The reset offer says when it will return" (memlog 39) |
| PC-15 | FR-37; FR-47 | The guide warns before a timed reset and starts the visitor on the four tasks. It can finish on Part 2 alone | Changed requirement | "the guide says so and starts the judge on the four tasks"; "The finish can show for Part 2 alone" (memlog 39) |
| PC-16 | FR-23; UJ-4 | A settled decision can be opened read-only from its decision log entry | Changed requirement | "A settled decision can be opened read-only from its decision log entry" (memlog 39) |
| PC-17 | FR-11; addendum §7 | Each figure an action changed is marked for a short time, in color and in words | Changed requirement | "each figure an action changed gets a brief highlight" (memlog 41) |
| PC-18 | §3 | "Guide" and "task check" are new. "Demo script" becomes Part 1 of the guide | Glossary | "It carries the demo script steps, then the four contest tasks" (memlog 15); "task check" (memlog 30) |
| PC-19 | FR-41 | The API contract's list of calls grows | Changed requirement | "the API contract (FR-41) grows by the calls these need" (memlog 39) |
| PC-20 | §12; addendum §5 and §6 | The rulings are recorded in the PRD's decisions index and in the addendum | Decision recorded | "the PRD is brought into line separately" (memlog 43) |
| PC-21 | §5, "Tablet first" | A link inside a sentence is exempt from the 44-pixel touch target | Changed requirement | "a link inside a sentence is exempt from the 44-pixel touch target" (memlog 54) |

Where each request of the UX documents went. `EXPERIENCE.md`, "Changes this document asks of the PRD": 1 is PC-1; 2 is PC-4; 3 is PC-2; 4 is PC-3; 5 is PC-18; 6 is PC-11; 7 is PC-7, PC-8, and PC-9; 8 is PC-12 and OQ-1; 9 is PC-13, PC-14, and PC-15; 10 is PC-19 and OQ-10; 11 is OQ-2 and OQ-3; 12 is PC-21. `DESIGN.md`, the same heading: 1 is PC-11; 2 is PC-7; 3 is PC-10; 4 is PC-21. Four rulings had no request in either list: PC-5, PC-6, PC-16, and PC-17.

## The changes

### PC-1. The guide, on every install, with a switch that hides it

- **Where:** a new section 4.14 with a new requirement FR-47. FR-36 (`prd.md` 696–703) points to it.
- **Kind:** new requirement.
- **Ruling:** memlog 15: "a guide strip on Sam's screen … It carries the demo script steps, then the four contest tasks, and advances from what the judge actually did … with a switch to hide it and see the screen as Sam would." Memlog 31: "the guide is on by default on every install: the online demo, a local Docker install and an install from the IPM package. The header switch hides it and the browser remembers." Memlog 7 gives the reason: "the UI is fine-tuned for the contest judges."

**Now** (`prd.md` 702): the demo script is on the online demo only, and the steps for the four tasks are in the README.

> Sam's screen opens with no sign-in and shows the demo script:

**Proposed.** Add section 4.14 after section 4.13. Its other consequences come from PC-3 to PC-6 and PC-15, and the appendix has the whole text.

> ### 4.14 The guide
>
> **Description:** Sam's screen is written for Sam and tuned for the contest's jurors and voters, who should see the main features and check the four tasks in 5 minutes or less. The guide is a short route on Sam's screen: the demo script first, then one step for each of the four tasks. It moves on from what the person following it actually did. It is there for the juror and the visitor. Sam hides it with one switch, and nothing of it shows then.
>
> **Realizes:** UJ-3, UJ-4. **Build step:** 1 for Part 2, 2a for Part 1.
>
> #### FR-47: The guide
>
> A juror, or a visitor to the online demo, can follow the guide on Sam's screen from the first view to its finish: approve one decision and see the data change, then check each of the four tasks.
>
> **Consequences (testable):**
> - The guide is on by default on every install: the online demo, a local install, and an install from the IPM package.
> - A switch on Sam's screen hides the guide and shows it again, and the browser remembers the choice. With the guide hidden, nothing of the guide shows, and the rest of Sam's screen is unchanged.
> - The guide has two parts. Part 1 is the demo script (FR-36), and it arrives with build step 2a. Part 2 has one step for each of the four tasks, and it arrives with build step 1. Each step of Part 2 opens that task's task check (FR-48).
> - A step of the guide is done because of what the person following it did on Sam's screen, never because a control of the guide was pressed.

In FR-36, replace (`prd.md` 702) "shows the demo script:" with "shows the guide (FR-47). Part 1 of the guide is the demo script:".

**Also change:**

- §0: replace (`prd.md` 21) "Each requirement has a stable number (FR-1 to FR-46) and testable consequences. Numbers do not change once given, so the two requirements added last, FR-45 and FR-46, sit out of numeric order." with "Each requirement has a stable number (FR-1 to FR-48) and testable consequences. Numbers do not change once given, so requirements added later, such as FR-45, FR-46, and FR-48, sit out of numeric order."
- §4.2, Description: replace (`prd.md` 233) "From the top it shows the as-of date, the decision list, the strip, and the warehouse KPIs with a way into each of the four tasks." with "From the top it shows the as-of date, the guide while it is on, the decision list, the strip, and the warehouse KPIs with a way into each of the four tasks."
- UJ-3: replace (`prd.md` 88) "Jordan opens it, signs in with the account the README states, and sees the decision list with the as-of date." with "Jordan opens it, signs in with the account the README states, and sees the decision list with the as-of date, and the guide above it."
- UJ-4: replace (`prd.md` 91) "A demo script on Sam's screen gives four steps:" with "The guide on Sam's screen starts with the demo script, four steps:".
- FR-35: replace (`prd.md` 687) "Afterward Sam's screen, the four tasks, the decision list, and the reset work as they do after the install." with "Afterward Sam's screen, the guide, the four tasks, the decision list, and the reset work as they do after the install."
- §9, build step 1: after (`prd.md` 931) "The four tasks, with IRIS BI dashboards and Embedded Python in the weather fetch" add "Part 2 of the guide." and add "FR-47 for Part 2" to its requirements. PC-2 changes the same row.
- §9, build step 2a: replace (`prd.md` 932) "The settings, the reset, and the online demo." with "The settings, the reset, the online demo, and Part 1 of the guide." and add FR-47 to its requirements.
- §9, build step 5: replace (`prd.md` 936) "polish from a full walk of the demo script" with "polish from a full walk of the guide". This is wording only. No ruling names this line.
- §9.1: replace (`prd.md` 964) "The online demo with its demo script and its timed reset." with "The guide, and the online demo with its timed reset."
- FR-46, wording only: replace (`prd.md` 817) "Sam's screen, the demo script, and the canned request are unaffected." with "Sam's screen, the guide, and the canned request are unaffected."
- Addendum §7: replace (`addendum.md` 425) "The demo script must not mention signing in (FR-3, FR-36)." with "The guide must not mention signing in, and the sign-in itself carries no guide (FR-3, FR-36, FR-47)."
- The glossary: PC-18. The decisions index: PC-20.

**Knock-on:**

- Build steps 1 and 2a each gain work: the guide, its switch, and what PC-2, PC-12 to PC-17 and PC-19 add. The dates in section 9 (`prd.md` 944–946) were set before these additions. No ruling moves a date.
- The guide takes height above the decision list, so FR-3's first-view rule has to be met with it on (PC-8). `DESIGN.md`, "The first view rule", has the measured budget.
- The tests cover the guide on and hidden, in both modes of sign-in (§5, "Tested against the real thing").
- What exists only for the juror belongs to the guide and goes when it is hidden, so the jury's question about Sam (§1) is still answered by the screen without it.

### PC-2. The four tasks inside the guide, each on a task check

- **Where:** a new requirement FR-48 in section 4.7, after FR-29 (`prd.md` 594–601). FR-3 (`prd.md` 247) points to it.
- **Kind:** new requirement.
- **Ruling:** memlog 30: "guide steps 5 to 8 each land on a task check that shows the README's expected answer beside the figure on the screen, marked in words (Matches, Changed, Differs). Task 2 has 'Run the example', which makes the real next-expiring-lot call and shows the answer in plain words, with the call's address to copy and the full response one tap away." Memlog 12: "'the tests' judges run means the four contest tasks plus the demo script."

**Now** (`prd.md` 247):

> Each of the four tasks can be reached from Sam's screen in one step (with build step 1 complete).

**Proposed.** Replace that consequence of FR-3 with:

> - Each of the four tasks can be reached from Sam's screen in one step (with build step 1 complete). The step opens the task's task check (FR-48).

Add FR-48. PC-9 and PC-13 add the consequences on the full response and on what is compared, and the appendix has the whole text.

> #### FR-48: A task check for each of the four tasks
>
> A juror can check each of the four tasks on Sam's screen against the answer the README states.
>
> **Consequences (testable):**
> - Each of the four tasks has a task check, one step from Sam's screen (FR-3), with the guide on or hidden. Each step of Part 2 of the guide opens one (FR-47).
> - A task check shows the README's expected answer beside the figure on Sam's screen, and says in words whether the figure matches, has changed, or differs. What is compared for each task is what FR-24 to FR-29 state for the supplied dataset.
> - Task check 2 makes the real next-expiring-lot call with the README's example (FR-25) and shows the answer in plain words. It gives the call's address to copy, and the full response one step away.

**Also change:**

- UJ-3: replace (`prd.md` 88) "Each answer matches the figure the README states." with "On Sam's screen each of the four is a task check, one step away, which shows the README's answer beside the figure. Each one matches."
- §4.7, Description: after (`prd.md` 536) "**Description:** All four tasks are required content." add "Each has a task check on Sam's screen (FR-48)."
- FR-26, wording only, so that "check" has one meaning: replace (`prd.md` 570) "The README's check of task 3 runs on the recorded sample." with "The README's step for task 3, and task check 3 (FR-48), run on the recorded sample." Replace (`prd.md` 571) "The same check also shows the latest reading from the weather source with its time, so that a juror sees data arriving and not only a saved file. If the weather source has not answered yet, the check says so." with "Task check 3 also shows the latest reading from the weather source with its time, so that a juror sees data arriving and not only a saved file. If the weather source has not answered yet, the task check says so."
- §7, the README: after (`prd.md` 880) "A section for the four tasks: one step and one expected answer for each (FR-24 to FR-29)." add "The task checks on Sam's screen show the same expected answers (FR-48)."
- §9, build step 1: replace (`prd.md` 931) "The four tasks, with IRIS BI dashboards and Embedded Python in the weather fetch" with "The four tasks, each with its task check, with IRIS BI dashboards and Embedded Python in the weather fetch." and add FR-48 to its requirements.
- SM-4: replace (`prd.md` 986) "Validates FR-24 to FR-29." with "Validates FR-24 to FR-29 and FR-48."

**Knock-on:**

- The README's section for the four tasks stays. The README and the task checks now state the same expected answers, so both should draw them from one place (PC-13 adds this to section 11).
- The four tasks are still reached with the guide hidden, so FR-3 holds for Sam too.
- Task check 3 needs the recorded sample's values, which no source gives yet (open question OQ-5).

### PC-3. The whole guide in 5 minutes or less

- **Where:** FR-47 (new); FR-36 (`prd.md` 703); SM-3 (`prd.md` 985).
- **Kind:** changed requirement, and a success measure's target.
- **Ruling:** memlog 7: "They should be able to see the main features of the product and run the tests in 5 minutes or less." Memlog 12: "The 5 minutes or less is the budget for the whole route." Memlog 40: "the judge's 5-minute clock starts at the first view of Sam's screen: on arrival at the online demo, and after the sign-in on a local install. The install keeps its own target in the PRD (5 minutes with the image present). The rehearsal times the clean route and one route with a reset."

**Now** (`prd.md` 703): the only timing of a person is the demo script's.

> At the release rehearsal, a person who has not seen OcuDocket before completes the demo script in 3 minutes or less, against a target of about two, and can then say what was recommended, why, and one thing the data could not show `[ASSUMPTION A-34]`.

**Proposed.** Keep that consequence, and add one sentence to it: "The same rehearsal times the whole guide (FR-47)." Add to FR-47:

> - At the release rehearsal, a person who has not seen OcuDocket before follows the whole guide in 5 minutes or less. The time is counted from the first view of Sam's screen: on arrival at the online demo, and after the sign-in on a local install. The rehearsal times a clean route and one route with a reset. The install keeps its own target (FR-32).

**Also change:**

- SM-3.

  **Now** (`prd.md` 985):

  > **SM-3: A stranger completes one decision and understands it.** At the release rehearsal, a person who has not seen OcuDocket follows the demo script on the online demo, completes one decision in 3 minutes or less, and can say what was recommended, why, and one thing the data could not show. Validates FR-3 to FR-10, FR-23, FR-36.

  **Proposed:**

  > **SM-3: A stranger completes one decision and understands it, and finishes the guide in time.** At the release rehearsal, a person who has not seen OcuDocket follows the demo script on the online demo, completes one decision in 3 minutes or less, and can say what was recommended, why, and one thing the data could not show. The same person follows the whole guide, the demo script and then the four tasks, in 5 minutes or less, counted from the first view of Sam's screen. The rehearsal times a clean route and one route with a reset. Validates FR-3 to FR-10, FR-23, FR-36, FR-47, FR-48.

- §2.1, the juror's job.

  **Now** (`prd.md` 54):

  > **A juror or a member of the contest team:** "Let me install it exactly as the README says, see it work the first time, and check each of the four tasks without guessing."

  **Proposed:**

  > **A juror or a member of the contest team:** "Let me install it exactly as the README says, see it work the first time, and check each of the four tasks without guessing. Once the screen is open, let me see the main features and make those checks in 5 minutes or less."

- §5, "Tested against the real thing": replace (`prd.md` 832) "a person's timing (FR-36)" with "a person's timing (FR-36, FR-47)".
- §10, the jury's criteria, Usability: replace (`prd.md` 995) "and a demo script with no sign-in on the online demo" with "and a guide that takes a juror through one decision and the four tasks in 5 minutes or less, with no sign-in on the online demo".

**Knock-on:**

- The 3 minutes or less for the demo script stays, with its tag A-34. No ruling changes it. `EXPERIENCE.md` budgets Part 1 at 2:00 and the whole guide at 4:15 on the online demo and 4:30 on a local install.
- The release rehearsal of December 16 to 17 (`prd.md` 954) times two routes, not one.
- SM-C2 already counterbalances SM-3, so the new target may not be met by hiding a reason, a number, or an assumption note.
- The ruling does not say whether the route with a reset must also finish in 5 minutes (open question OQ-6).

### PC-4. The demo script opens the decision the guide names

- **Where:** FR-36 (`prd.md` 702); UJ-4 (`prd.md` 91); FR-47 (new).
- **Kind:** changed requirement.
- **Ruling:** memlog 34: "the guide names the decision a judge opens: 'Stop buying parts that are already covered' … Step 1 reads 'Open the largest decision: …' in every build state, so Part 1 is the same route before and after build step 3. If that decision is already settled, the guide takes the next open decision whose recommended option changes a figure, and a leave-as-is decision only when nothing else is left. Asks PRD FR-36 to say 'the decision the guide names' in place of 'the first decision'." The entry's two dollar figures lost their leading digits in the memlog. They are the PRD's $415,894.50 and $72,437.00 (`prd.md` 76).

**Now** (`prd.md` 702):

> Sam's screen opens with no sign-in and shows the demo script: open the first decision, read the recommended option, approve it, and open the decision log. Where the recommended option of the first decision has a large amount, the demo script includes agreeing to it.

**Proposed** (with PC-1's part applied):

> - Sam's screen opens with no sign-in and shows the guide (FR-47). Part 1 of the guide is the demo script: open the decision the guide names, read the recommended option, approve it, and open the decision log. Where the recommended option of that decision has a large amount, the demo script includes agreeing to it.

Add to FR-47:

> - The guide names the decision that the demo script opens. While the "stop buying" decision (FR-14) is open, it is that one, whichever build steps are complete, so the demo script is the same route before and after build step 3. When that decision is settled, the guide names the next open decision whose recommended option changes a figure. It names a decision whose recommended option is the leave-as-is option only when no other is open.

**Also change:**

- UJ-4: replace (`prd.md` 91) "open the first decision, read the recommended option and its reason" with "open the decision the guide names, read the recommended option and its reason".

**Knock-on:**

- For the supplied dataset the demo script now always includes the large-amount step: the recommended option of "stop buying" cancels $343,457.50 (FR-14, FR-9).
- With build step 3 complete, the first decision on the decision list is "short today" (FR-4). The demo script no longer opens it.
- SM-3's "one thing the data could not show" is served by the assumption notes of "stop buying" (FR-14, `prd.md` 416).
- With only build steps 0 to 2a, once "stop buying" is settled the one open decision is the shipping rule, whose recommended option is the leave-as-is option. A later visitor before the next reset then completes the demo script with no figure changing. No ruling changes the reset rules for this case.
- Approving the named decision changes the value on order for covered parts. `EXPERIENCE.md` has the tests check that this Approve leaves every figure the task checks compare as it was.

### PC-5. The guide's button opens views and never approves

- **Where:** FR-47 (new).
- **Kind:** new requirement (a consequence of FR-47).
- **Ruling:** memlog 36: "the guide's button opens views and never approves … The guide never approves, confirms or agrees to anything; the reader's own tap changes the data."

**Now:** the PRD has no wording on this. The nearest is FR-8 (`prd.md` 305), which stays: "OcuDocket records the choice only through the product's documented decision call, and offers no other way to answer a decision."

**Proposed.** Add to FR-47:

> - The guide's button opens a part of Sam's screen, such as the decision log or a task check, and does nothing else. The guide never approves, confirms, or agrees to anything. Only the person's own Approve, Confirm, or agreement changes the data.

**Also change:** nothing.

**Knock-on:** the test of the guide checks that following every one of its controls, without pressing Approve, leaves the data and the decision log as they were.

### PC-6. An introduction sentence, and a statement that recommendations come from stated rules

- **Where:** FR-47 (new).
- **Kind:** new requirement (a consequence of FR-47).
- **Ruling:** memlog 38: "with the guide on, the strip opens with one introduction sentence saying who the reader is and what the list is … and the guide's finish states once that every recommendation comes from stated rules, with no AI model. Nothing of this shows with the guide hidden … Wording must follow the PRD's public-text rule that OcuDocket is never said to contain a model."

**Now:** the PRD has no wording on this. Two lines it must agree with stay as they are: (`prd.md` 246) "Sam's screen states in one line that Sam decides everything." and (`prd.md` 859) "OcuDocket is never said to contain a model."

**Proposed.** Add to FR-47:

> - With the guide on, the guide opens with one sentence that tells the person they are in Sam's place, on the morning of the as-of date, and that the decision list holds the decisions the data needs from Sam. The guide's finish says once that every recommendation comes from stated rules, with no AI model. Both follow section 6.3.

**Also change:** nothing. The working wording of both sentences is in `EXPERIENCE.md`, "The Guide".

**Knock-on:** these two sentences are public text (section 6.3). With the guide hidden, neither shows, so nothing on Sam's own view of the screen mentions a model.

### PC-7. "In one row" for "in one line"

- **Where:** FR-3, first consequence (`prd.md` 242).
- **Kind:** wording clarified.
- **Ruling:** memlog 25: "a decision in the list is one row of two text lines (title, deadline and money at risk on the first; the recommended option on the second) … This meets PRD FR-3; the PRD's wording should change from 'in one line' to 'in one row'."

**Now** (`prd.md` 242):

> With build step 2a complete, so is the first decision with its deadline, its money at risk, and its recommended option in one line.

**Proposed:**

> With build step 2a complete, so is the first decision with its deadline, its money at risk, and its recommended option in one row.

**Also change:** nothing. The other "one line" in FR-3 is a different thing and stays: (`prd.md` 246) "Sam's screen states in one line that Sam decides everything."

**Knock-on:** none. A row may hold two lines of text, so the recommended option is never cut short (SM-C2).

### PC-8. The first-view rule holds with the guide on

- **Where:** FR-3, first consequence (`prd.md` 242).
- **Kind:** wording clarified.
- **Ruling:** no single ruling states this. The guide is "on by default on every install" (memlog 31), so the consequence as written is already tested with the guide on. The owner's ruling on the guide names the cost: "Known cost: height on a tablet, where FR-3 wants the as-of date, decision count and first decision visible without scrolling at 1024 by 768" (memlog 15). Both UX documents hold to the rule and measured it. If the owner does not want it stated, drop this entry. PC-7 stands without it.

**Now** (`prd.md` 242): the consequence does not mention the guide.

> On a tablet held on its side (1024 by 768 pixels), the as-of date and the number of open decisions are visible without scrolling.

**Proposed.** Add one sentence at the end of that consequence:

> This holds with the guide on and with it hidden.

**Also change:**

- Addendum §7.

  **Now** (`addendum.md` 423):

  > The first part of Sam's screen must answer "what needs me today" without a scroll (FR-3).

  **Proposed:**

  > The first part of Sam's screen must answer "what needs me today" without a scroll, with the guide on or hidden (FR-3).

**Knock-on:** the guide's height is bounded by this rule in both build states. `DESIGN.md` measures 232 pixels to spare in the full plan and 97 with build steps 0 to 2a only.

### PC-9. One exception to "no internal identifier"

- **Where:** FR-3 (`prd.md` 245); §5, "Plain language" (`prd.md` 828); FR-48 (new).
- **Kind:** changed requirement.
- **Ruling:** memlog 30: "That full response is the one stated exception to PRD FR-3's 'no internal identifiers on Sam's screen'."

**Now** (`prd.md` 245):

> No text on Sam's screen uses an internal identifier: no issue number, no class name, and no part code without the part's name.

**Proposed:**

> No text on Sam's screen uses an internal identifier: no issue number, no class name, and no part code without the part's name. The one exception is the full response of the next-expiring-lot call in task check 2 (FR-48).

Add to FR-48:

> - That full response is shown as OcuDocket's REST API sent it, with the product's identifier of the inventory row (FR-25). It is the one exception to FR-3's rule on internal identifiers.

**Also change:**

- §5: replace (`prd.md` 828) "Plain words, no internal identifiers, and the vocabulary of section 3 everywhere on Sam's screen." with "Plain words, no internal identifiers beyond the one exception in FR-3, and the vocabulary of section 3 everywhere on Sam's screen."
- Addendum §7: after (`addendum.md` 445) "No internal identifiers on Sam's screen: no issue numbers, no part codes without the part's name, no class names (FR-3)." add "The one exception is the full response in task check 2 (FR-48)."

**Knock-on:** the exception exists because FR-25 returns the identifier on purpose: (`prd.md` 557) "The response gives the lot's quantity and expiry date, and the product's identifier of the inventory row, so that a caller can act on the lot it was given." The plain-words answer in task check 2 still shows no identifier.

### PC-10. "Body text" means sentences and figures

- **Where:** §5, "Tablet first" (`prd.md` 827).
- **Kind:** wording clarified.
- **Ruling:** memlog 26: "short labels and pills are 16 px; sentences and figures stay at 18 px or more. The PRD's 'body text at least 18 pixels' is read as sentences and figures and its wording should be clarified."

**Now** (`prd.md` 827):

> Body text is at least 18 pixels, touch targets are at least 44 pixels, and text contrast meets WCAG 2.1 AA.

**Proposed:**

> Body text, meaning sentences and figures, is at least 18 pixels, and short labels are at least 16 pixels. Touch targets are at least 44 pixels, and text contrast meets WCAG 2.1 AA.

**Also change:** nothing. The tag A-30 stays on the bullet: (`prd.md` 1081) "The tablet, browser, and accessibility targets." The text sizes are now the owner's decision, and PC-20 records them.

**Knock-on:** none. No text on Sam's screen is smaller than 16 pixels (`DESIGN.md`, "Typography").

### PC-11. Light and dark

- **Where:** §5, a new bullet after "Tablet first" (`prd.md` 827).
- **Kind:** new requirement (NFR).
- **Ruling:** memlog 21: "OcuDocket follows the device's light or dark setting, with a header control to choose System, Light or Dark, as OcuTalon did. Every screen and state is checked in both modes."

**Now:** the PRD names no color mode.

**Proposed.** Add to section 5:

> - **Light and dark.** Sam's screen follows the device's light or dark setting, and a control at the top of Sam's screen chooses System, Light, or Dark. Every visual target in this section holds in both.

**Also change:**

- §5, "Tested against the real thing": replace (`prd.md` 832) "wording in the README, and the visual targets above." with "wording in the README, and the visual targets above, in light and in dark."

**Knock-on:** every visual check is made twice, and text contrast must meet WCAG 2.1 AA in both. The control arrives with the shell of Sam's screen, in build step 0. The browser keeps the choice, so it needs nothing from OcuDocket's REST API.

### PC-12. A change to the minimum days in the settings asks first and can be undone

- **Where:** FR-9 (`prd.md` 309–317); FR-45 (`prd.md` 346–356); FR-33 (`prd.md` 665); §3, "Action" (`prd.md` 162).
- **Kind:** changed requirement; glossary; assumption reworded (A-20).
- **Ruling:** memlog 29: "a change to the minimum days made in Settings has the same safeguards as the shipping rule decision: it asks for agreement when the amount it puts in play is at or above the large amount, and it can be undone from the decision log while it is the most recent action (Undo arrives with build step 2b) … Asks the PRD to extend FR-9 and FR-45 to cover a Settings change."

**Now.** FR-9 covers an option, a job, and an Undo: (`prd.md` 314) "When the approved option or the confirmed job has a large amount, Sam's screen shows its name and its amount and waits for Sam to agree." FR-45 undoes an action, and the glossary's action leaves a change in the settings out:

**Now** (`prd.md` 162):

> **Action** — the change that an approved option, or a confirmed job, makes to the data held in the product's instance.

**Proposed.**

Glossary:

> **Action** — the change that an approved option, a confirmed job, or a change to the minimum days in the settings makes to the data held in the product's instance.

FR-9, a new consequence after (`prd.md` 317) "An Undo of an action with a large amount asks in the same way (with build step 2b complete).":

> - A change Sam makes to the minimum days in the settings (FR-33) asks in the same way when its amount is a large amount.

FR-45, a new consequence after (`prd.md` 352) "The decision or job comes back as it was, open, with its figures, and can be approved or confirmed again.":

> - An Undo of a change to the minimum days made in the settings returns the minimum days to its value before the change, and every figure that depends on it follows (FR-33).

FR-33: replace (`prd.md` 665) "Sam can change the minimum days on Sam's screen at any time, which is how Sam returns to 21 days." with:

> Sam can change the minimum days on Sam's screen at any time, which is how Sam returns to 21 days. The change asks first when its amount is a large amount (FR-9), has a decision log entry (FR-23), and can be undone while it is the most recent action (FR-45, with build step 2b complete).

**Also change:**

- §12, A-20: replace (`prd.md` 1072) "A large amount is $10,000 or more, for decisions, jobs, and an Undo alike." with "A large amount is $10,000 or more, for decisions, jobs, a change to the minimum days in the settings, and an Undo alike."
- Addendum §5.3, A-20: replace (`addendum.md` 349) "Amounts of $10,000 or more, for decisions, jobs, and an Undo." with "Amounts of $10,000 or more, for decisions, jobs, a change to the minimum days in the settings, and an Undo."
- Addendum §7: after (`addendum.md` 438) "Undo lives in the decision log, on the most recent action only." add "A change to the minimum days made in the settings is an action here too: it has an entry, and it can be undone (FR-33)."
- §3, "Amount" (`prd.md` 159): the definition covers "an option or a job" only. Its new wording waits for open question OQ-1.

**Knock-on:**

- FR-23 already gives the change a decision log entry (`prd.md` 531), so nothing changes there.
- With "action" widened, FR-10 and FR-11 apply to the change: it completes in full or leaves the data as it was, and every figure is recomputed.
- The change takes its place in the order of Undo: newest first, on Sam's screen only (FR-45). Its Undo arrives with build step 2b, and the question at a large amount with build step 2a.
- The PRD does not define the amount of such a change (OQ-1). By the UX documents' working answer, on a fresh install of the supplied dataset every change between two of the four values is $30,195 or more (`addendum.md` 259–261), so every change asks.
- FR-37 counts "approve, confirm, or undo" as acting (`prd.md` 713). Whether a change in the settings counts is open (OQ-8).

### PC-13. The task checks compare with the figures recorded at the last install or reset

- **Where:** FR-48 (new); §11, a new question.
- **Kind:** new requirement (a consequence of FR-48); open question added.
- **Ruling:** memlog 39: "(1) Task checks compare the README's expected answer with the figures recorded at the last install or reset, and show the figure now beside it with the action that changed it, so the checks pass on a used demo; the finish counts matches as of the last reset."

**Now:** the PRD has no task check. The nearest wording stays as it is: (`prd.md` 584) "The README's expected values hold on a fresh install and just after a reset."

**Proposed.** Add to FR-48:

> - The comparison is with the figure recorded at the last install or reset. Where an action has changed the figure since then, the task check shows the figure now beside it and names the action that changed it. A figure that matched at the last install or reset and has changed since still counts as a match, so the task checks pass on an online demo that other visitors have used.
> - On a fresh install of the supplied dataset on the default as-of date, and just after a reset, every comparison in every task check is a match.

The second consequence states the test. It follows from the ruling and from (`prd.md` 584).

Add to section 11:

> 14. **How are the figures at the last install or reset recorded, and where do the README and the task checks get their expected answers?** FR-48 compares the README's expected answer with the figure recorded at the last install or reset. The README and the task checks should take their expected answers from one place. For the architecture.

**Also change:** FR-41's list of calls (PC-19).

**Knock-on:**

- The install and the reset each record the figures the task checks compare, with the time.
- The guide's finish counts the task checks that matched as of the last install or reset (`EXPERIENCE.md`, "The finish state").
- What the task checks show on other data, such as the second dataset or the Monday date, is open (OQ-9).

### PC-14. A refused reset offer says when it will return

- **Where:** FR-37 (`prd.md` 713).
- **Kind:** changed requirement; open question widened.
- **Ruling:** memlog 39: "(3) The reset offer says when it will return."

**Now** (`prd.md` 713):

> A visitor's reset or switch is refused while another visitor has acted in the last five minutes, and Sam's screen shows the time of the next timed reset in its place.

**Proposed:**

> A visitor's reset or switch is refused while another visitor has acted in the last five minutes, and Sam's screen shows the time of the next timed reset in its place. Where the reset offer is refused, Sam's screen also says when the offer will return.

**Also change:**

- UJ-4: replace (`prd.md` 91) "If another visitor has acted in the last five minutes, it shows the time of the next timed reset instead." with "If another visitor has acted in the last five minutes, it shows the time of the next timed reset instead, and says when the offer will return."
- §11, question 12: after (`prd.md` 1023) "FR-37 refuses a reset or a switch while another visitor has acted in the last five minutes, and the online demo has no sign-in." add "The same answer lets Sam's screen say, before a visitor presses, whether a reset would be refused and when the offer returns."
- Addendum §7: replace (`addendum.md` 440) "Sam's screen then shows the time of the next timed reset in place of the control, with a plain reason (FR-37)." with "Sam's screen then shows the time of the next timed reset in place of the control, with a plain reason. For the reset offer it also says when the offer returns (FR-37)."

**Knock-on:** the offer returns five minutes after the other visitor's last action, if nobody else acts before then. Sam's screen has to learn that time from OcuDocket's REST API (PC-19). The ruling names the reset offer only. The switch of the as-of date keeps today's wording.

### PC-15. The guide warns before a timed reset, and can finish on Part 2 alone

- **Where:** FR-37, a new consequence after (`prd.md` 714); FR-47 (new).
- **Kind:** changed requirement.
- **Ruling:** memlog 39: "(2) When a timed reset is under about 6 minutes away and the judge has not yet approved, the guide says so and starts the judge on the four tasks … (5) The finish can show for Part 2 alone when Part 1 was not possible."

**Now:** FR-37 shows the time of the next reset and gives no warning: (`prd.md` 710) "The online demo resets on a timer, every 30 minutes, and shows the time of the next reset `[ASSUMPTION A-18]`."

**Proposed.** Add to FR-37, after (`prd.md` 714) "The timed reset is never held back by a visitor's actions.":

> - With the guide on, a visitor who has not yet approved a decision is warned when a timed reset is under about 6 minutes away: the guide says so and starts the visitor on the four tasks (FR-47).

Add to FR-47:

> - On the online demo, when a timed reset is under about 6 minutes away and the visitor has not yet approved a decision, the guide says so and starts the visitor on the four tasks (FR-37).
> - When no decision is open to try, the guide can finish on Part 2 alone.

**Also change:** nothing.

**Knock-on:**

- The timed reset is still never held back (`prd.md` 714).
- The guide needs the time of the next timed reset from OcuDocket's REST API (PC-19).
- The UX documents also warn every visitor 2 minutes before a timed reset. That is a working default, not a ruling made singly (open question OQ-7).

### PC-16. A settled decision can be opened read-only from its decision log entry

- **Where:** FR-23, a new consequence after (`prd.md` 531).
- **Kind:** changed requirement.
- **Ruling:** memlog 39: "(4) A settled decision can be opened read-only from its decision log entry."

**Now:** FR-23 lists what an entry holds (`prd.md` 528) and gives no way from an entry back to its decision. The one thing an entry opens today is the pack list: (`prd.md` 430) "The pack list can be opened from the decision log entry."

**Proposed.** Add to FR-23:

> - A settled decision can be opened from its decision log entry. It is shown as it stood when its option was approved, with the chosen option marked, and it cannot be approved from there.

The ruling says "read-only". "As it stood when its option was approved" is the reading in `EXPERIENCE.md`: after an Approve the decision's condition may no longer hold, so its figures as they are now would not describe what was decided.

**Also change:**

- UJ-4: after the edge case's last sentence (`prd.md` 91) add "Alex can still open a settled decision from its decision log entry and read it."

**Knock-on:**

- FR-12 and the glossary's "settled" do not change: opening a settled decision does not bring it back to the decision list.
- OcuDocket has to keep, or be able to rebuild, a settled decision's content until a reset. The product's issue is closed with the chosen option recorded (FR-8). Whether that is enough is for the architecture.
- FR-41's call for one decision also answers for a settled one (PC-19).

### PC-17. A figure that an action changed is marked

- **Where:** FR-11, a new consequence after (`prd.md` 333).
- **Kind:** changed requirement.
- **Ruling:** memlog 41: "each figure an action changed gets a brief highlight: a soft background that fades over about two seconds, plus a small 'Changed' label so color is not the only signal. With reduced motion set on the device, the label shows without the fade."

**Now.** FR-8 and FR-11 require the new value and say nothing of how it is shown: (`prd.md` 303) "every figure on Sam's screen that the action affects shows its new value without a reload".

**Proposed.** Add to FR-11, after (`prd.md` 333) "After any action, the figures of every open decision and job, and the KPIs on Sam's screen, are recomputed within the time FR-10 allows.":

> - Each figure on Sam's screen that an action changed is marked for a short time: a soft background that fades over about two seconds, and a label in words, so that color is not the only signal. Where the device asks for reduced motion, the label shows without the fade.

**Also change:**

- Addendum §7: after (`addendum.md` 430) "Sam's screen must show progress and then show what changed, in numbers (FR-10)." add "Each figure that changed is marked for a short time, in color and in words (FR-11)."

**Knock-on:** the mark shows whether the action was made on Sam's screen, in another session, or through the MCP server. A figure is marked when its new value arrives, so the answer to section 11's question 1 decides how soon. It is the one moving thing on Sam's screen besides the progress line (`DESIGN.md`, "Brand & Style", under Motion).

### PC-18. Glossary: "guide", "demo script", "task check"

- **Where:** §3, "Running it" (`prd.md` 195) and "The platform" (`prd.md` 185).
- **Kind:** glossary.
- **Ruling:** memlog 15: "It carries the demo script steps, then the four contest tasks". Memlog 34 and 39 name the two parts: "Part 1 is the same route before and after build step 3"; "The finish can show for Part 2 alone when Part 1 was not possible." Memlog 30 names the task check.

**Now** (`prd.md` 195):

> **Online demo** — the public instance of OcuDocket. The **demo script** is the short list of steps it shows.

**Proposed.** Replace that entry with three:

> - **Online demo** — the public instance of OcuDocket.
> - **Guide** — the route on Sam's screen for a juror or a visitor: Part 1, the demo script, and Part 2, one step for each of the four tasks. It is on by default and can be hidden (FR-47).
> - **Demo script** — Part 1 of the guide: the four steps that take a person through one decision (FR-36).

Add after (`prd.md` 185) "**Four tasks** — the four tasks the contest names: the supplier performance KPI, the next-expiring-lot API, humidity alerts, and the warehouse dashboard.":

> - **Task check** — the part of Sam's screen for one of the four tasks. It shows the README's expected answer beside the figure on Sam's screen (FR-48).

**Also change:** "Action" changes with PC-12. Every other use of "demo script" in the PRD and the addendum still reads correctly with the new definition, except the lines PC-1 and PC-4 change. The uses that stay: (`prd.md` 698), (`prd.md` 703), (`prd.md` 985), (`prd.md` 1085), (`addendum.md` 349) and (`addendum.md` 361).

**Knock-on:** the UX documents, the architecture, and the stories use these three terms as the PRD defines them.

### PC-19. The API contract's list of calls grows

- **Where:** FR-41, first consequence (`prd.md` 766) and the feature's build step line (`prd.md` 759).
- **Kind:** changed requirement.
- **Ruling:** memlog 39: "the API contract (FR-41) grows by the calls these need." "These" are the points of that ruling. Four of them need something from OcuDocket's REST API: the figures recorded at the last install or reset, the guide's warning before a timed reset, the time the reset offer returns, and a settled decision opened read-only.

**Now** (`prd.md` 766):

> The calls are: the decision list, one decision with its options, Approve, the strip, Confirm for a job, the decision log, Undo (with build step 2b complete), the KPIs with their definitions, the settings, and the next-expiring-lot call (FR-25).

**Proposed:**

> The calls are: the decision list, one decision with its options (open or settled), Approve, the strip, Confirm for a job, the decision log, Undo (with build step 2b complete), the KPIs with their definitions, the settings, the next-expiring-lot call (FR-25), and the figures recorded at the last install or reset, with the time of it (FR-48). On the online demo the calls also give the time of the next timed reset, whether this visitor's reset would be refused, and when the offer returns (FR-37).

**Also change:**

- §4.12, the build step line: replace (`prd.md` 759) "**Build step:** 1 for the next-expiring-lot call and the KPIs, 2a for the rest, and 2b for Undo." with "**Build step:** 1 for the next-expiring-lot call, the KPIs, and the figures recorded at the last install, 2a for the rest, and 2b for Undo."
- Addendum §6: PC-20 adds a note.

**Knock-on:**

- The machine-readable contract (A-31) and the README's examples cover the added calls.
- The MCP server's tools do not change (FR-42 to FR-44).
- The guide adds no call of its own: it reads the same answers as the rest of Sam's screen, and (`prd.md` 770) "Sam's screen uses no call that is not in the contract." still holds.
- `EXPERIENCE.md` lists further calls that the screen needs and that no ruling names. They are under open question OQ-10.

### PC-20. Record the rulings in the decisions index and in the addendum

- **Where:** §12, a new table after the Contest Planner's table (`prd.md` 1056–1065) and before "Defaults that can change later" (`prd.md` 1067); addendum §5, a new subsection 5.5 after (`addendum.md` 374); addendum §6, new points after (`addendum.md` 415).
- **Kind:** decision recorded.
- **Ruling:** memlog 43: "the PRD is brought into line separately. This run writes a ready-to-apply list of PRD changes into the UX folder … the owner then runs the PRD skill in update mode to apply it." Each row below names its own ruling.

**Now:** section 12 records the owner's decisions of 2026-11-28 up to the Contest Planner's review. The UX rulings came later the same day, and the one on touch targets on 2026-11-29.

**Proposed.** Add to section 12:

> **Decided by the owner on 2026-11-28 and 2026-11-29, in the UX work.** The owner made these rulings while the UX documents were written, after this document was finished. The record is the UX folder's `.memlog.md`. What was turned down is in `addendum.md`, section 5.5.
>
> | Topic | Decision | Where | Was |
> | --- | --- | --- | --- |
> | The guide | A guide on Sam's screen carries the demo script and then the four tasks. It is on by default on every install and can be hidden. | FR-47, FR-36 | A demo script on the online demo only, and the steps for the four tasks in the README |
> | The decision the demo script opens | The decision the guide names: "stop buying", whichever build steps are complete. | FR-47, FR-36 | The first decision |
> | What the guide may do | Its button opens a part of Sam's screen. It never approves, confirms, or agrees. | FR-47 | Not stated |
> | The juror's time | The whole guide in 5 minutes or less, from the first view of Sam's screen. The rehearsal times a clean route and one with a reset. | FR-47, SM-3 | 3 minutes or less for the demo script only |
> | The guide's first and last words | One sentence says whose place the person is in. The finish says that recommendations come from stated rules, with no AI model. | FR-47 | Not stated |
> | Task checks | Each of the four tasks has one. It compares the README's expected answer with the figure recorded at the last install or reset. | FR-48 | Not stated |
> | Internal identifiers | One exception: the full response in task check 2. | FR-3, FR-48, §5 | No exception |
> | A decision on the decision list | One row, which may hold two lines of text. | FR-3 | "In one line" |
> | Text sizes | Sentences and figures at least 18 pixels. Short labels at least 16 pixels. | §5 | Part of A-30: "Body text is at least 18 pixels" |
> | Touch targets | At least 44 pixels. The one exception is a link inside a sentence, which keeps the height of its line of text. Ruled on 2026-11-29. | §5 | Part of A-30: "touch targets are at least 44 pixels" |
> | Light and dark | Sam's screen follows the device, with a control for System, Light, or Dark. | §5 | Not stated |
> | A change in the settings | A change to the minimum days asks first at a large amount and can be undone. | FR-9, FR-45, FR-33 | Not stated |
> | The shared online demo | It stays one instance, and the timed reset is never held back. A refused reset offer says when it returns, the guide warns before a timed reset, and a settled decision can be read from the decision log. | FR-37, FR-23, FR-47 | The time of the next timed reset only |
> | A changed figure | It is marked for a short time, in color and in words. | FR-11 | Not stated |
> | The form factor | Tablet first, as written. | §5 | Unchanged |

Add to the addendum, as section 5.5:

> ### 5.5 Decided by the owner in the UX work
>
> The owner made these rulings on 2026-11-28, after the PRD was finished. The record is the UX folder's `.memlog.md`.
>
> | Topic | Decided | Turned down |
> | --- | --- | --- |
> | The form factor | Tablet first, as the PRD says. | Laptop first for the jurors, which the UX facilitator recommended. Jurors on a laptop see the tablet-shaped screen. |
> | Where the guide shows | On by default on every install. | Off by default on an install from the IPM package, as the UX draft had it. |
> | The decision the demo script opens | "Stop buying", whichever build steps are complete. | The first decision on the decision list. With build step 3 that is the candy canes decision, whose Approve names no figure that moved. |
> | The guide's button | It opens a part of Sam's screen and never approves. | A button that only points at the next control. It cost a press and a jump of the page at five of the eight steps. |
> | A change in the settings | It asks first at a large amount and can be undone. | No question and no Undo for a change in the settings, as the UX draft had it. |
> | The shared online demo | One instance, a timed reset that is never held back, and a screen that softens the effects. | Letting the reset wait for an active visitor. A separate copy for each visitor. |
> | A changed figure | A fading background and a label in words. | Nothing moves but the progress line, as the UX draft had it. |

Add to the addendum's section 6, under a new lead line "Points from the UX work of 2026-11-28:":

> - **The API contract** (PRD, FR-41). It gains the figures recorded at the last install or reset with the time of it, a settled decision's content, and on the online demo the time of the next timed reset, whether a visitor's reset would be refused, and when the offer returns.
> - **The figures at the last install or reset** (PRD, FR-48, Open Question 14). The install and the reset each record the figures the task checks compare. The README and the task checks take their expected answers from one place.
> - **Light and dark, and the typefaces** (PRD, section 5). The color mode is kept in the browser. The typefaces are bundled with Sam's screen and never loaded from a network, so every part still loads with no network.

**Also change:** the front matter's `updated` date in both files, as the PRD process does. No assumption tag is retired: A-20 is reworded (PC-12), and A-30 and A-34 stay.

**Knock-on:** none.

### PC-21. A link inside a sentence is exempt from the 44-pixel touch target

- **Where:** §5, "Tablet first" (`prd.md` 827).
- **Kind:** changed requirement.
- **Ruling:** memlog 54, of 2026-11-29: "a link inside a sentence is exempt from the 44-pixel touch target and keeps the height of its line of text; every link that stands alone, and every button, stays at 44 pixels or more. PRD section 5 gains one sentence stating the exception."

**Now** (`prd.md` 827): the target has no exception.

> Body text is at least 18 pixels, touch targets are at least 44 pixels, and text contrast meets WCAG 2.1 AA.

**Proposed.** Add one sentence after that one. PC-10 changes the sentence itself, and the appendix has the bullet with both applied.

> The one exception to the touch target is a link inside a sentence, which keeps the height of its line of text.

**Also change:** nothing. The tag A-30 stays on the bullet, as under PC-10. The exception is the owner's decision, and PC-20 records it.

**Knock-on:** every link that stands alone, and every button, keeps the 44 pixels, so a check of touch targets leaves out only the links inside a sentence. `DESIGN.md`, "Layout & Spacing", and `EXPERIENCE.md`, "Interaction Primitives", state the rule for the screen.

## Open questions this raises for the PRD

The UX work found these. The PRD does not define them, and the owner has not ruled on them. Each has the working answer the UX documents use now, if there is one.

| # | Question | Where the PRD is silent | Working answer in the UX documents | For |
| --- | --- | --- | --- | --- |
| OQ-1 | What is the amount of a change to the minimum days in the settings? | §3 "Amount" (`prd.md` 159) covers an option or a job. The ruling of memlog 29 does not define it for a return toward 21 days | The difference between what the old value and the new value save, in either direction. A return from 14 to 21 days puts $31,661 in play, a large amount (`EXPERIENCE.md`, "Sam returns to 21 days" and "Open items") | The owner |
| OQ-2 | What is the amount of a "short today" option? | §3 "Amount": a pack list orders, cancels, defers, moves, saves, or removes nothing. FR-15 states none | Below the large amount, so it never asks. For the supplied dataset every candidate figure is under $10,000 on both dates (`addendum.md` 184–186) | The owner |
| OQ-3 | Do the two jobs that change no stock have an amount: chasing overdue shipments and confirming the pack-first list? | §3 "Amount"; FR-20; FR-21. The 18 overdue shipments are worth $50,882.50, which would be a large amount if their value counted | Neither has an amount, so neither asks | The owner |
| OQ-4 | Can Sam sign out, and what does a ninth sign-in see? | FR-3 has a sign-in and no sign-out. §5 says each signed-in session uses one of the 8 license units | Nothing was designed. A session that ends returns to the sign-in with a message | The owner, then the architecture |
| OQ-5 | What are the recorded sample's values: the start, the length, and the highest humidity of its humid period, and the time it was recorded? | FR-30 (`prd.md` 615) fixes only one humid period of at least 12 hours at 90% relative humidity or more | None. Task check 3's expected answer, the README's answer for task 3, and the recorded storm warning's wording wait for them | The owner, with the architecture |
| OQ-6 | Must the rehearsal's route with a reset also finish in 5 minutes? | The ruling of memlog 40 says only that the rehearsal times it | No target for it. The clean route is budgeted at 4:15 on the online demo and 4:30 on a local install | The owner |
| OQ-7 | Is every visitor warned before a timed reset, and how long before? | FR-37 shows the time of the next reset. The ruling of memlog 39 covers the guide's warning only | A message to every visitor 2 minutes before a timed reset (`EXPERIENCE.md`, "The banner slot") | The owner |
| OQ-8 | Does a change to the minimum days in the settings count as acting, for the five-minute rule? | FR-37 (`prd.md` 713): "To act is to approve, confirm, or undo." | None | The owner |
| OQ-9 | What do the task checks show on other data: the second dataset (FR-39), or the Monday date (FR-2)? | The README's expected answers are for the supplied dataset on the default as-of date | One line that says so, and nothing is compared | The owner |
| OQ-10 | Should FR-41's list name the other calls Sam's screen needs? | The list (`prd.md` 766) leaves out calls that other requirements already imply: the rows behind a figure (FR-7), the pack list (FR-15), the health view (FR-31), the switch of the as-of date (FR-2), a visitor's reset (FR-37), a change to the minimum days (FR-33), and which later build steps are present | `EXPERIENCE.md` lists them for the architecture. No ruling names them | The owner, then the architecture |
| OQ-11 | Is "one step" one tap from Sam's screen as it opens, with scrolling not counted? | FR-3 (`prd.md` 247) and FR-28 (`prd.md` 591) say "one step" and do not define it | Yes | The owner |
| OQ-12 | What does a visitor see when the online demo is stopped, full, or not yet released? | FR-36 (`prd.md` 701) and FR-38 require the states and no page for them. Sam's screen cannot show one, because the instance serves it | A plain page for those states. How it is served is left to the architecture | The architecture |
| OQ-13 | What happens to an action that is in flight when a reset arrives? | FR-10 covers a failure partway. FR-34 and FR-37 do not cover a reset during an action | The action is kept in full or dropped in full. If it is dropped, a message says the choice was not kept | The architecture |
| OQ-14 | Which fields does a sales order line show on the pack list? | FR-15 says which lines ship and which wait, and names no fields | None | The owner |

Not new, but still open for the screen: the figures the addendum marks "Not worked" or leaves to the tests (`addendum.md` 150, 211, 273). They are the cautious order, the lines expected late for the first "move suppliers" option, and revenue by basket. The UX documents use only worked figures in their examples.

The other working defaults in `EXPERIENCE.md`, "Open items", are about the screen only and raise no question for the PRD: where the guide keeps its progress, the form of the control for the minimum days, the order of messages and options, and the layouts at 768 pixels wide.

## Not changed

The UX work considered a change in each of these places, and the PRD stays as it is.

Kept by the owner, or untouched by any ruling:

1. **Tablet first** (§5, `prd.md` 827; FR-3). The ruling: "tablet first, as the PRD says … No change to the PRD" (memlog 13). Laptop first was recommended and not chosen.
2. **The timed reset is never held back by a visitor's actions** (FR-37, `prd.md` 714). "No change to PRD FR-37's rule" (memlog 39).
3. **One shared online demo instance** (§4.10, `prd.md` 692). Not chosen: letting the reset wait for an active visitor, and a separate copy for each visitor (memlog 39).
4. **The install's target** of 5 minutes with the image present (FR-32, `prd.md` 644; SM-2). "The install keeps its own target" (memlog 40). The guide's 5 minutes start after it.
5. **OcuDocket is never said to contain a model** (§6.3, `prd.md` 859). The guide's wording follows the rule (memlog 38).
6. **The 3 minutes or less for the demo script** (FR-36, `prd.md` 703; SM-3; A-34). It stands beside the 5 minutes for the whole guide.
7. **The README's section for the four tasks** (§7, `prd.md` 880). The task checks repeat its answers and do not replace it (memlog 15: the guide "extends" FR-36).
8. **The sign-in** (FR-3, `prd.md` 243): one on a local install, none on the online demo. The sign-in carries no guide.
9. **The 30-minute timer and the five-minute rule** for a visitor's reset or switch (FR-37, `prd.md` 710 and 713; A-18).
10. **Only the minimum days can be changed on Sam's screen** (FR-33, `prd.md` 665; A-26). The ruling adds safeguards to that one change and opens no other setting.
11. **The order of Undo**: newest first, on Sam's screen only, with build step 2b (FR-45, `prd.md` 354–355). A change in the settings joins the same order.
12. **"Sam's screen states in one line that Sam decides everything"** (FR-3, `prd.md` 246). This "one line" is not the one PC-7 changes.
13. **The order of the build steps and the cut line** (§9). No ruling moves a build step. Nothing of a later build step shows before it works, and that holds for the guide's two parts too.
14. **The next-expiring-lot call still returns the product's identifier of the inventory row** (FR-25, `prd.md` 557). That is why PC-9's exception exists.

Rulings and facts that stay in the UX documents and need no PRD text:

15. **The look**: the "Ocu family" direction and its palette (memlog 20). `DESIGN.md` holds it.
16. **The typefaces**, bundled and never loaded from a network (memlog 27). §5 already requires every part of Sam's screen to load with no network.
17. **How a decision opens**: its own view, the recommended option selected, Approve inside the selected option (memlog 28).
18. **The guide's pinned line**, and every view opening at its top (memlog 37).
19. **The logo and the tagline** "Decision list for Supply Chain Orchestrator" (memlog 18). The PRD records no brand facts: neither file names a logo, a tagline, a color, or a typeface. So there is no passage to change, and `DESIGN.md` and `imports/logo.md` hold them.
20. **The small defaults the owner accepted as a group** (memlog 32). They are working defaults of the UX documents, not requirements.

## Appendix: passages that more than one change touches

Each passage is given as it reads with every change applied.

### UJ-3 (`prd.md` 88): PC-1, PC-2

> Jordan is on the expert jury and has a laptop with Docker and about fifteen minutes. Jordan follows the README from the top: one command. The command reports each check as it passes and ends by printing the address of Sam's screen. Jordan opens it, signs in with the account the README states, and sees the decision list with the as-of date, and the guide above it. A section of the README named for the four tasks gives one step for each: open the supplier on-time KPI, call the next-expiring-lot API with the example given, see the storm warning raised from the recorded sample of humidity data, and open the warehouse KPIs and the IRIS BI dashboards. On Sam's screen each of the four is a task check, one step away, which shows the README's answer beside the figure. Each one matches. Jordan then reads the bonus table. **Edge case:** a port the install wants is already in use on Jordan's laptop. The install uses a free one and prints the address it chose.

### UJ-4 (`prd.md` 91): PC-1, PC-4, PC-14, PC-16

> Alex is a Developer Community member who follows the link on the Open Exchange listing. Sam's screen opens with no sign-in. The guide on Sam's screen starts with the demo script, four steps: open the decision the guide names, read the recommended option and its reason, approve it, and open the decision log. Alex does so in about two minutes and sees the decision list get shorter and a figure change. Sam's screen shows when the online demo will next reset, and links to the assistant demonstration, where Alex can ask an AI assistant about the same decision list. **Edge case:** an earlier visitor has already decided everything. Sam's screen says so and offers a reset. If another visitor has acted in the last five minutes, it shows the time of the next timed reset instead, and says when the offer will return. Alex can still open a settled decision from its decision log entry and read it.

### FR-3, three consequences (`prd.md` 242, 245, 247): PC-2, PC-7, PC-8, PC-9

> - On a tablet held on its side (1024 by 768 pixels), the as-of date and the number of open decisions are visible without scrolling. With build step 2a complete, so is the first decision with its deadline, its money at risk, and its recommended option in one row. This holds with the guide on and with it hidden.
> - No text on Sam's screen uses an internal identifier: no issue number, no class name, and no part code without the part's name. The one exception is the full response of the next-expiring-lot call in task check 2 (FR-48).
> - Each of the four tasks can be reached from Sam's screen in one step (with build step 1 complete). The step opens the task's task check (FR-48).

### FR-36, two consequences (`prd.md` 702–703): PC-1, PC-3, PC-4

> - Sam's screen opens with no sign-in and shows the guide (FR-47). Part 1 of the guide is the demo script: open the decision the guide names, read the recommended option, approve it, and open the decision log. Where the recommended option of that decision has a large amount, the demo script includes agreeing to it.
> - At the release rehearsal, a person who has not seen OcuDocket before completes the demo script in 3 minutes or less, against a target of about two, and can then say what was recommended, why, and one thing the data could not show `[ASSUMPTION A-34]`. The same rehearsal times the whole guide (FR-47).

### FR-37, three consequences (`prd.md` 713–714 and one new): PC-14, PC-15

> - A visitor's reset or switch is refused while another visitor has acted in the last five minutes, and Sam's screen shows the time of the next timed reset in its place. Where the reset offer is refused, Sam's screen also says when the offer will return. To act is to approve, confirm, or undo. A visitor who is the only one to have acted in that time is not refused.
> - The timed reset is never held back by a visitor's actions.
> - With the guide on, a visitor who has not yet approved a decision is warned when a timed reset is under about 6 minutes away: the guide says so and starts the visitor on the four tasks (FR-47).

### Section 5, four bullets (`prd.md` 827, one new, 828, 832): PC-3, PC-9, PC-10, PC-11, PC-21

> - **Tablet first.** Sam's screen works by touch on a tablet, upright (768 by 1024 pixels) and on its side (1024 by 768), and on a laptop. Body text, meaning sentences and figures, is at least 18 pixels, and short labels are at least 16 pixels. Touch targets are at least 44 pixels, and text contrast meets WCAG 2.1 AA. The one exception to the touch target is a link inside a sentence, which keeps the height of its line of text. Sam's screen works in current Safari, Chrome, Edge, and Firefox `[ASSUMPTION A-30]`.
> - **Light and dark.** Sam's screen follows the device's light or dark setting, and a control at the top of Sam's screen chooses System, Light, or Dark. Every visual target in this section holds in both.
> - **Plain language.** English only. Plain words, no internal identifiers beyond the one exception in FR-3, and the vocabulary of section 3 everywhere on Sam's screen.
> - **Tested against the real thing.** Every consequence a program can check has an automated test against a live instance of the required image, and the tests run on every change. The tests cover both modes of sign-in: with a sign-in, as on a local install, and with none, as on the online demo. The install the jury runs is tested as fully as the online demo. Four kinds of consequence are checked by rehearsal or by reading: a person's timing (FR-36, FR-47), the rehearsal on a clean machine (FR-32), wording in the README, and the visual targets above, in light and in dark.

### Section 4.14 and FR-47 (new): PC-1, PC-3, PC-4, PC-5, PC-6, PC-15

> ### 4.14 The guide
>
> **Description:** Sam's screen is written for Sam and tuned for the contest's jurors and voters, who should see the main features and check the four tasks in 5 minutes or less. The guide is a short route on Sam's screen: the demo script first, then one step for each of the four tasks. It moves on from what the person following it actually did. It is there for the juror and the visitor. Sam hides it with one switch, and nothing of it shows then.
>
> **Realizes:** UJ-3, UJ-4. **Build step:** 1 for Part 2, 2a for Part 1.
>
> #### FR-47: The guide
>
> A juror, or a visitor to the online demo, can follow the guide on Sam's screen from the first view to its finish: approve one decision and see the data change, then check each of the four tasks.
>
> **Consequences (testable):**
> - The guide is on by default on every install: the online demo, a local install, and an install from the IPM package.
> - A switch on Sam's screen hides the guide and shows it again, and the browser remembers the choice. With the guide hidden, nothing of the guide shows, and the rest of Sam's screen is unchanged.
> - The guide has two parts. Part 1 is the demo script (FR-36), and it arrives with build step 2a. Part 2 has one step for each of the four tasks, and it arrives with build step 1. Each step of Part 2 opens that task's task check (FR-48).
> - The guide names the decision that the demo script opens. While the "stop buying" decision (FR-14) is open, it is that one, whichever build steps are complete, so the demo script is the same route before and after build step 3. When that decision is settled, the guide names the next open decision whose recommended option changes a figure. It names a decision whose recommended option is the leave-as-is option only when no other is open.
> - A step of the guide is done because of what the person following it did on Sam's screen, never because a control of the guide was pressed.
> - The guide's button opens a part of Sam's screen, such as the decision log or a task check, and does nothing else. The guide never approves, confirms, or agrees to anything. Only the person's own Approve, Confirm, or agreement changes the data.
> - With the guide on, the guide opens with one sentence that tells the person they are in Sam's place, on the morning of the as-of date, and that the decision list holds the decisions the data needs from Sam. The guide's finish says once that every recommendation comes from stated rules, with no AI model. Both follow section 6.3.
> - At the release rehearsal, a person who has not seen OcuDocket before follows the whole guide in 5 minutes or less. The time is counted from the first view of Sam's screen: on arrival at the online demo, and after the sign-in on a local install. The rehearsal times a clean route and one route with a reset. The install keeps its own target (FR-32).
> - On the online demo, when a timed reset is under about 6 minutes away and the visitor has not yet approved a decision, the guide says so and starts the visitor on the four tasks (FR-37).
> - When no decision is open to try, the guide can finish on Part 2 alone.

### FR-48 (new, in section 4.7): PC-2, PC-9, PC-13

> #### FR-48: A task check for each of the four tasks
>
> A juror can check each of the four tasks on Sam's screen against the answer the README states.
>
> **Consequences (testable):**
> - Each of the four tasks has a task check, one step from Sam's screen (FR-3), with the guide on or hidden. Each step of Part 2 of the guide opens one (FR-47).
> - A task check shows the README's expected answer beside the figure on Sam's screen, and says in words whether the figure matches, has changed, or differs. What is compared for each task is what FR-24 to FR-29 state for the supplied dataset.
> - The comparison is with the figure recorded at the last install or reset. Where an action has changed the figure since then, the task check shows the figure now beside it and names the action that changed it. A figure that matched at the last install or reset and has changed since still counts as a match, so the task checks pass on an online demo that other visitors have used.
> - On a fresh install of the supplied dataset on the default as-of date, and just after a reset, every comparison in every task check is a match.
> - Task check 2 makes the real next-expiring-lot call with the README's example (FR-25) and shows the answer in plain words. It gives the call's address to copy, and the full response one step away.
> - That full response is shown as OcuDocket's REST API sent it, with the product's identifier of the inventory row (FR-25). It is the one exception to FR-3's rule on internal identifiers.

### Section 9, two rows of the build-step table (`prd.md` 931–932): PC-1, PC-2

> | 1 | The four tasks, each with its task check, with IRIS BI dashboards and Embedded Python in the weather fetch. Part 2 of the guide. | FR-24 to FR-30, FR-48, FR-47 for Part 2, and FR-41 for the calls of this step |
> | 2a | Deciding (section 4.3), end to end through the product's issue flow, and the decision log, on expiring stock: the shipping rule, stop buying, removing expired stock, and the pack-first list. The settings, the reset, the online demo, and Part 1 of the guide. | FR-4 to FR-14, FR-18 to FR-20, FR-23, FR-33, FR-34, FR-36 to FR-38, FR-41, FR-47 |

## Added after this list was written (2026-11-29)

The final passes over the UX documents, after the mockups were drawn and the documents were edited, raised these three points as open questions. The owner ruled on each of them on 2026-11-29, so all three are closed. One of them changes the PRD (PC-21).

| # | Question | Where the PRD stands | The owner's ruling of 2026-11-29 | Closed |
| --- | --- | --- | --- | --- |
| OQ-15 | Does "touch targets at least 44 pixels" (section 5) apply to a link inside a sentence? | Section 5 states the target with no exception | No. A link inside a sentence is exempt and keeps the height of its line of text. Every link that stands alone, and every button, stays at 44 pixels or more (memlog 54) | Closed by PC-21 |
| OQ-16 | Where does keyboard focus go when the home view opens? | Not addressed | On the first load of the screen, and after the sign-in on a local install, focus is not moved: it stays at the top, as browsers leave it. The other focus rules stand as written (memlog 55; `EXPERIENCE.md`, "Where focus goes") | Closed by the owner's ruling. The PRD does not address focus, so no PRD wording changes |
| OQ-17 | Which suppliers does the on-time tile list before build step 3 brings the unreliable share? | FR-24 and FR-33 do not say | All six, each with its on-time share. From build step 3 the tile lists the suppliers below the unreliable share (memlog 56; `EXPERIENCE.md`, "KPIs and the four tasks") | Closed by the owner's ruling. No PRD wording changes: FR-27 names the KPI "the on-time share by supplier" (`prd.md` 579) and FR-24 has it show each supplier (`prd.md` 546), so the PRD's wording already allows all six |

One confirmation, with no change asked: FR-45 says "Only the most recent action that has not been undone can be undone, so actions are undone newest first". The UX documents now state Undo in those words (actions can be undone one after another, newest first), where an earlier draft read it as the single newest entry only.

## Applied on 2026-11-29

The owner ran the PRD process in update mode on 2026-11-29. All 21 changes went in as written, and the PRD and its addendum are final again, updated 2026-11-29. `EXPERIENCE.md` and `DESIGN.md` were then brought into line with the PRD, so the three agree.

The new items took the numbers this list proposed: FR-47 in a new section 4.14, FR-48 in section 4.7 after FR-29, and question 14 in section 11.

The owner answered the open questions for the owner one at a time. An answer became PRD text, and four passages this list words now read differently because of it: FR-47's rehearsal consequence and SM-3 (OQ-6), FR-37's sentence on what it is to act (OQ-8), FR-48, which has one more consequence (OQ-9), and section 4.12's build step line (OQ-10).

| # | Outcome | In the PRD |
| --- | --- | --- |
| OQ-1 | Answered: the difference between what the old value and the new value save, in either direction | §3, "Amount" |
| OQ-2 | Answered: a "short today" option has no amount, so it never asks | FR-15 |
| OQ-3 | Answered: neither job has an amount, so neither asks | FR-20, FR-21 |
| OQ-4 | Answered: Sam can sign out on a local install. An ended session and a refused sign-in each get a plain message | FR-3; §11, question 15, for the architecture |
| OQ-5 | Deferred until the recorded sample is made, in build step 1 | §11, question 16 |
| OQ-6 | Answered: the route with a reset takes 7 minutes or less. The 5 minutes or less is for the clean route | FR-47, SM-3 |
| OQ-7 | Answered: every visitor sees a message 2 minutes before a timed reset | FR-37 |
| OQ-8 | Answered: a change to the minimum days in the settings counts as acting | FR-37 |
| OQ-9 | Answered: on other data a task check shows its figures, says so in one line, and compares nothing | FR-48 |
| OQ-10 | Answered: FR-41 names the other calls, and signing out | FR-41, §4.12 |
| OQ-11 | Answered: one tap or one press, with scrolling not counted | §3, "One step" |
| OQ-12 | For the architecture, with the working answer: a plain page | §11, question 17 |
| OQ-13 | For the architecture, with the working answer: kept in full or dropped in full | §11, question 18 |
| OQ-14 | Answered: eight fields for each sales order line | FR-15 |

The owner also had eight passages fixed that this list had missed. The largest is in FR-43: for an option with no amount, a request through the MCP server names the option and states that it has none. The PRD's own `.memlog.md` has the full record.

## After the Contest Planner's review, 2026-11-29

The Contest Planner reviewed the UX documents and the PRD update, and the owner approved two of its recommendations. Both are in the PRD (section 12 and `addendum.md`, section 5.7) and in `EXPERIENCE.md` and `DESIGN.md`. They change two passages this list words:

- **FR-48 and the glossary's "Task check" (PC-2, PC-18).** With the guide hidden, no contest wording shows on Sam's screen, and a task check is a plain view for Sam that compares nothing. FR-47's switch consequence (PC-1) says the same.
- **FR-37's first consequence (not changed by this list) and FR-41 (PC-19).** The timed reset's 30 minutes start at the first action that follows a reset. While nothing has changed, no reset is due. Item 9 of this list's "Not changed" section, the 30-minute timer, now reads this way. Item 2 stands: once due, the timed reset is never held back.

The review also reported that the organizers answered on 2026-11-29 that a public online demo is fine, so the PRD's section 11, question 2, is answered and A-18 no longer covers it.
