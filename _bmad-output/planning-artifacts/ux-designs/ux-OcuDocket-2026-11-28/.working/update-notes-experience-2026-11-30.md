# Update notes: EXPERIENCE.md, 2026-11-30

What was done to `EXPERIENCE.md` to carry out `upstream-changes.md` (architecture folder, final, 2026-11-30). Only `EXPERIENCE.md` was edited. `DESIGN.md`, the PRD and the mockups were not touched. Nothing was committed.

The file went from 1,207 lines to 1,149, with the follow-up of section 6. Frontmatter: `updated` is 2026-11-30, `status` is unchanged, and two sources were added (the architecture spine and `simplifications.md`), because the text now cites AD numbers and the Contest Planner's rulings.

## 1. Section 2 of upstream-changes.md, row by row

| Row | Where it was applied |
| --- | --- |
| The sign-in (S1) | Surfaces table S1; `sign-in` row; new table "How long a sign-in holds" under Frame and controls; states "Sign-in, online demo" (now the button and its line), "The session ended (local install)"; state "Every place in use" removed; Online Demo and Local Install; UJ-4 step 1; the judge's route; Foundation "Surface" |
| Header (S2) | Surfaces table S2; `app-header`; `demo-reset-info` rewritten as one line, "List starts fresh" over the time or "Not due"; rows `theme-control` and `date-switch` removed; the as-of readout is text; "Sign out" on every install; states "The as-of date", "The next reset (online demo)", "Color mode" |
| The proxy's "starting fresh" page | New table of the proxy's three pages under Online Demo and Local Install; "How long a sign-in holds"; UJ-4 and the judge's route failure paths; Foundation "Scope"; new gap 8 (how long the daily install takes) |
| Banner slot (S3) | Banner table cut from ten messages to two; the one-line rule and the first-view rule in its opening paragraph and under Responsive; `banner` row; S3 in the surfaces table |
| The guide (S4) | The whole section "The Guide": the pinned line, the reroute and "More to try" are gone; the named item follows the fixed order (new table); the two lines for nothing open; progress kept for the browser session and across a reset; the finish's sentence that points to "Other views" and its sentence for a list that has started fresh; the marker on the named item's row only; `guide-strip` states; build-step table row "The guide" |
| Opened decision (S11) | `decision-detail`, `figure-link`, `figure-rows` (one list, all rows); states "Failed" (two causes, no rows, no Approve), "No answer", "Conflict: refused", new "Changed elsewhere while open", "Read-only" (no rows); "Other states of the "Next" line" (the line "Not done. Approve it again." is gone); decision list state "A failed decision" |
| "To do and watch" (S7, S21) | `todo-strip`, `job-row`, `warning-row`; the two tables under them; states "Left out by rule", "Confirmed", "The pack-first list", "Failed", "Conflict", "Storm warning, live; recorded", "No humid period"; S7 and S21 in the surfaces table; build-step table |
| Warehouse KPIs (S8) | `kpi-tile` (eight tiles); rule and words of the on-time tile; S8; states "Done" of an opened decision (the value on order shows in the notice and the log entry); UJ-1 step 8, UJ-4 step 3 and the judge's route no longer show a tile for it |
| The four tasks and the task checks (S9, S12 to S15) | S9 and S12 to S15; `task-way`, `task-check`; "The switch that hides the guide", row "Off"; the three marks with new sentences; state "Guide hidden" removed; "The four tasks" state; an address of a task check with the guide hidden is an address that no longer leads anywhere |
| Task check 2 (S13) | State "Task 2: not run; running; answered" now also holds the answer when no lot qualifies and the failure notice; the three other Task 2 states removed |
| Task check 3 (S14) | State "Task 3, the issue is being raised" removed; "Task 3, raised" says the install waits; title fixed as "Task 3, humidity alerts: the storm warning" |
| Task check 4 and the dashboard (S15, S25) | State "Task 4, the dashboard cannot be opened" removed, with a paragraph on the proxy's page; "Task 4, the dashboard" keeps the sign-in line only for the case that the skeleton's test fails; UJ-3 |
| Other views (S10) | `view-entry` gains "Dashboards"; `assistant-link` row removed; S10; state "Other views"; build-step table |
| Decision log (S16) | `decision-log`, `log-entry` and its two tables; all Undo states, "Before build step 2b" and the "Your choice" pill removed; S16; mockup links |
| Rows and the pack list (S22, S23) | `figure-rows` and `pack-list`: all rows show. (The row's numbers are wrong: see section 4) |
| Settings (S17) | `settings-panel`; "The minimum days" table (row "No question" in place of "The safeguards"; the amount a change puts in play is gone); states "Risky action: a change with a large amount" and "Settings, undone" removed; flow "Sam returns to 21 days" |
| Health view (S18) | `health-view`; state "Health view"; S18; UJ-2 failure path; "Words never used", row "error"; build-step table |
| Change the date (S19), the assistant demonstration (S26) | Both rows removed from the surfaces table, with the one sentence on the two numbers; `date-switch`, `assistant-link`; four date states; state "Assistant demonstration"; flow "Sam works on either date"; headings renamed to "Settings (S17) and the health view (S18)" and "The sign-in (S1) and in-place content (S20)" |
| Large-amount step (S24) | `large-amount-step` and its table (Approve and Confirm only; a native dialog); S24; "One overlay"; "Where focus goes" |
| Upright tablet layout | Row and table under Responsive removed; "Form factor"; state "Narrower than 1024 pixels"; the How-to-read row; gap 5 |
| Build-step states | Section rewritten: columns Must-ship, `health-view`, 3, `soft-goods`; the rule that a later step only adds |
| Online demo against local install | Table rewritten |
| States for conflicts and failures | New table "The two messages that serve every case"; `result-notice`, `progress-line`; whole-screen states "First load failed", "Live", "OcuDocket cannot be reached", new "A reset under an open screen"; Voice rules "A failure has one notice" and "A refusal has one message" |
| Text | Voice rules "A sentence is one plain string" and "A clock time is never inside a sentence"; the formats table (dollars, dates, clock times, lengths of time); every quoted string with a time, a whole-dollar amount or a date without a year |
| Keyboard and screen reader | Accessibility Floor rows Keyboard, Focus, Names, Structure, Announcements, Text size; "Where focus goes" cut to three rows; Keys table |
| DESIGN | Not this file's. In this file: no mention is left of `theme-control`, an upright layout or a marked word inside a sentence |

Section 1 (the PRD) was followed wherever this document cites a requirement. Citations of FR-2, FR-45 and FR-46 are gone, with what they described. Section 3 was checked: no wording or state makes a promise from its "Was" column.

"For the architecture": all ten items keep their numbers. Items 2 and 9 say in one line that they are no longer needed. The others name what was settled: 1 (AD-14, AD-16), 3 (AD-5, AD-4), 4 (AD-10, AD-12), 5 (AD-15, AD-21), 6 (AD-16), 7 (AD-24), 8 (AD-14, AD-15; left to the contract story of build step 1), 10 (AD-16).

"Changes this document asks of the PRD": one sentence. Nothing is left.

"Where the mockups differ": the entries on the job after its Confirm, on the assistant link and "More to try", and on "Last good load" are gone. The entry on "Sign out" was reworded so that it stays true. Section 4 of Home was dropped from the first entry, because that section showed the pinned line.

## 2. The sweep for leftovers

| Searched for | Found after the rows | What was done |
| --- | --- | --- |
| Undo, undo, undone | One: "there is no Undo" in the paragraph under the large-amount step's table | Reworded: "nothing on the screen takes an approval back". No hit is left |
| "Change date", the date switch, either date, the Monday date | None, apart from the sentence on S19 | The How-to-read row is now "The snapshot date" only |
| The assistant demonstration | Only the sentence on S26. "Riley's assistant" in UJ-5 is the PRD's name of the journey and stays | |
| Build step 2b; steps 4, 5, 6 | None | Numbered steps are 0, 1, 2a, 3 and 7 (which the PRD leaves unspecified); the others are `health-view`, `second-dataset`, `soft-goods`, `back-test` and "the MCP server". A first draft wrote the numbered steps in code style; they are plain now, as before |
| Upright, 768, portrait | "A tablet held upright" twice | One kept, in the Responsive row for a narrower window; the one under Accessibility removed |
| The pinned line; "More to try" | None | |
| The countdown; "Next reset"; warnings; a visitor's reset; the reset offer | "no countdown" in two places; the state name "The next reset (online demo)" | Both mentions reworded or removed. The state name is kept: the thing it names is still in the header |
| "Getting ready", "being raised" | None | |
| "No sign-in" on the demo; "Every place in use" | None | |
| "Your choice" | None | |
| Checkboxes; selection in a job; confirming the pack-first list | "nothing to select" twice | Reworded. "Select" is left only for choosing an option of a decision |
| "Show older entries", "25 at a time", "Show 25 more" | None | |
| "min ago", "hours ago", "how old" | Counter-examples in the new voice rule; "nothing says how old" twice | All reworded or removed |
| "Last 24 hours"; "each data load"; "Last load" | The title of item 9 under "For the architecture", which is kept by number | |
| The tile for the value on order; the on-time tile narrowing | None | |
| The theme or color mode control | "OcuTalon's color mode control" in the table "Not taken" | Kept on purpose: the table lists ideas of the earlier products that were not taken. It was under "Taken" before |
| "Approve it again"; the remainder returning | None | |
| The two forms of a task check | None | |
| A dotted underline; a web app manifest | None. "with that number or word marked" in `assumption-note` was the same thing | Removed |
| Whole-dollar amounts; dates without a year; a time inside a sentence | None after the rows (checked by a script) | |

Checks of the document against itself, all by script: every link to a heading resolves; every linked file exists; every table row has as many cells as its header; every component named has a row; every state named in a component's "States" cell has a row under State Patterns.

## 3. What was chosen that the list did not decide

1. **Words.** "Reset" stays the document's word (PRD §3). The screen says that the list "starts fresh". "Restore" is not used.
2. **`demo-reset-info` is kept**, cut down to the one line. Its value reads "Not due" while nothing is due.
3. **The failure notice** reads "OcuDocket could not load or do that." "Try again" loads again and never repeats a press. After a press with no answer it adds "The decision log shows whether your action was applied." and the link "Open the decision log".
4. **An Approve or a Confirm that was answered as failed** also shows the failure notice. The item's own "Failed" state carries the rest.
5. **The refusal message**: one string, with the lead word "Not applied". After a refused Approve the home view shows. After a refused Confirm or Settings change the message shows where the button was.
6. **A failed item**: the pill "Failed", two sentences by cause, and a failed decision is not counted in "{n} decisions".
7. **A decision changed elsewhere while open**: loaded again in place with no message. Approved elsewhere, it shows read-only; gone from the list, the home view shows with the banner "That page is not available now."
8. **The banner "OcuDocket cannot be reached" and the banner "A reset is in progress" are gone**, though no row names them. The first is now the failure notice (S-11). The second cannot be shown: during a restart the instance does not answer (AD-24).
9. **The "Updating…" state of a tile is gone** (AD-4, AD-5: the answer to an action carries the figures it moved).
10. **The guide with a job as its named item**: the step labels stay; the "Next" lines change ("Open the next job: …", "Read what it will do, then confirm.", "Confirm it."). Step 4 is done when the log is open after step 3, also if the list has started fresh in between.
11. **Step 7's label and the third way in stay "Storm warning"**. Only the title of task check 3 takes the ruled words.
12. **The pack-first list** is drawn as a `job-row` with a new pill, "List", and no Confirm. Nothing is logged for it.
13. **A row that a job's rule leaves out** carries a new pill, "Left out", and stays outside the total line. The row's sentence is "1 packaging lot is left out."
14. **A confirmed job** stays in the strip with the pill "confirmed" until a reset or until its condition no longer holds. "confirmed" is no longer marked Fixed, because the PRD's source for it was the Confirm of the pack-first list. After its Confirm, "Remove expired stock" reads "0 lots".
15. **The task check marks keep their three names.** The pill "Changed since the last reset" keeps its words. The new sentences are in the document. A task counts as matching when no row reads "Differs from the README".
16. **"Dashboards"** is a `view-entry` that opens the named dashboard in a new tab and says "Opens in a new tab." It arrives with build step 1.
17. **The health view shows no "Last good reading" and no "stale" pill.** The humidity tile gives the reading's time and the pill.
18. **The storm warning's line** is "Storm warning: high humidity for {n} hours, up to {value}%.", with "Starts" and the time as a field.
19. **Clock times.** Superseded by the follow-up in section 6: every clock time now shows its date, and only the "List starts fresh" time shows alone.
20. **On the online demo's sign-in** "Enter the demo" stands above the fields, with the line "This is the shared online demo. One button signs you in as "Demo visitor"."
21. **The proxy's three pages** have working wording, in a table under Online Demo and Local Install.
22. **Settings by build step**: the storm warning's three settings are in the must-ship state, the unreliable share comes with step 3, and the soft goods categories with `soft-goods`.
23. **The on-time tile has no setting line at any step**, so that step 3 changes nothing on it.
24. **Focus and names**: three rows are left under "Where focus goes"; the composed names ("Definition of …", "Confirm: …") are gone; a guide step that completes is no longer announced.
25. **"The table Not taken"** gained "OcuTalon's color mode control", and "Taken" gained "From OcuPilot, the sign-in" (D-2 names OcuPilot).
26. **A new group under "Working defaults not ruled on singly"**, dated 2026-11-30, lists the wording and details above, so that the owner can see what was not ruled on singly.

## 4. Where this file and the update of DESIGN.md differ

Read from `.working/update-notes-design-2026-11-30.md`, which was written against the old EXPERIENCE.md. The two updates agree on `demo-reset-info` (kept, a readout), the header's order, the failure notice, a failed decision and a failed job, a confirmed job, the health view, the "Dashboards" entry and the sign-in's one button. They differ in five points:

1. **The Monday date's note under the count.** DESIGN keeps it for an install set to that date. EXPERIENCE removed the state "Monday date" and the note, because FR-2 is gone and the note was cited to it.
2. **The marker on a job.** EXPERIENCE puts the "Next step" marker on a `job-row` when the guide names a job. DESIGN draws it on a `decision-row` only.
3. **Three pill labels are new here**: "Failed", "List" and "Left out". DESIGN has a warning pill for a failed item, with no word given, and nothing for the other two. DESIGN says the pack-first list has "nothing in Confirm's place", which agrees; its kind pill reads "List" here, not "Job".
4. **"Sign in" on the online demo.** Settled in the follow-up: EXPERIENCE now says what DESIGN draws.
5. **A failed warning.** EXPERIENCE says a warning whose issue was not made ready is marked like a failed job. DESIGN draws no failed warning.

## 5. Where upstream-changes.md is wrong or silent about this document

- The row "Rows and the pack list (S22, S23)": S22 is the KPI definition. The rows behind a figure are S20, and a job's rows S21.
- The row "Opened decision (S11)" places "Not done. Approve it again." under S11. It was a state of the guide's "Next" line.
- The row "The guide (S4)" does not mention the marker. S-3 limits it to the named item, and that was applied.
- The row "Online demo against local install" leaves out two differences that AD-16 makes: a session that ends signs in again by itself on the demo, and the dashboard's sign-in line gives the password on the demo.

## 6. Follow-up, 2026-11-30: six changes asked by the coordinator

| Point | What changed in EXPERIENCE.md |
| --- | --- |
| 1. "Sign in" on the demo | `sign-in`, `button-primary`, `button-secondary` and the state "Sign-in, online demo": on the demo "Enter the demo" is the one `button-primary` and "Sign in" a `button-secondary`; on a local install "Sign in" is the `button-primary` |
| 2. Clock times | The formats row "Clock times": one form, the date then the time, as in "Wednesday, November 25, 2026, 5:00 AM EST"; the one exception is the time the list starts fresh (header and the guide's "Next" line), time and zone alone. Changed to "the date and time": `log-entry`, the chased mark in `figure-rows` and in the chase job, the read-only decision's "Approved", task check 3's "Raised", UJ-1 step 11, and the empty log's sentence. `demo-reset-info` says its time shows without a date. The bullet "Which clock times carry their date" left the working defaults, because it is ruled |
| 3. Changes stopped | New banner, order 1, not closable, in the warning tone (`banner-warning` in DESIGN.md), on every install. New state "Changes stopped" under the opened decision, the strip and Settings, and in the "States" cells of `decision-detail`, `option-block`, `job-row` and `settings-panel`. New rows in "Other states of the "Next" line" and in "Online Demo and Local Install". The state "A failed action" of the log gained a second line for an action that could not be put back, so that "Nothing was changed." is never said where it is not true. S3 and `banner` say again that a banner may clear by itself or have no "Close". One more bullet under the working defaults of 2026-11-30 |
| 4. Rows and options | One sentence in `figure-rows`: "The list does not mark which option changes a row" |
| 5. No promise of a reset command | The guide's line and the decision list's message for a local install now say "The README says how to reset."; three cells of "Online Demo and Local Install" reworded. The words "reset command" are no longer in the file |
| 6. Names DESIGN removed | Checked: `guide-strip-pinned`, `log-entry-undone` and `banner-busy` are not in the file, and nothing relies on a Monday-date note |

Chosen in the follow-up, beyond what was asked:

- The banner has a lead word, "Changes stopped.", as a field of its own, because DESIGN's `banner-warning` is drawn with one. With its sentence it is 89 characters.
- With changes stopped, the guide keeps the line of its current step, and steps 5 to 8 can still be opened from their labels.
- A failed action that could not be put back has its own line in the log: "The action failed and could not be put back."
- The empty log's sentence now ends "with its date and time".

Checks re-run after the follow-up: heading links, linked files, table cell counts, component rows, states named by components, whole-dollar amounts, dates without a year. All clean. `banner-warning` is the one DESIGN name used here without a row, on purpose.

Still different from DESIGN.md when checked (its update was still under way):

- DESIGN still describes the Monday date's note under the count (its lines near 531, 820 and 905).
- DESIGN gives no pill words "Failed", "List" or "Left out" yet, and tells a left-out row apart by its note alone (near line 945).
- DESIGN's `log-entry` puts "the clock time" over the as-of date in its first column (near line 1036). That column now holds a date with its time and is wider.
- DESIGN keeps, under its own "Where the mockups differ", the entry on a job's action line under its notice (To do, section 4b). EXPERIENCE dropped its entry, because a confirmed job has no Confirm left; the two agree if DESIGN's "action line" means the link and the "confirmed" pill.
- DESIGN's `banner-warning` has no message assigned yet; the changes-stopped banner is its only one now.

