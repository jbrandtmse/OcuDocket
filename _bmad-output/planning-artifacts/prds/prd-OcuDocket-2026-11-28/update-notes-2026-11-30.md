# Update notes: the PRD and its addendum, 2026-11-30

These notes record how `upstream-changes.md` (architecture folder, section 1 and section 3) was applied to `prd.md` and `addendum.md` on 2026-11-30. Nothing else was edited. Nothing was committed.

"As written" means the row's "Becomes" text was applied to the place the row names. Line numbers are those of the files after the edit.

## 1. Requirements that go

| Requirement | What was done |
| --- | --- |
| FR-2 | Block removed. Its figures for the Monday date moved to FR-1 as a consequence about an install set to that date. Its assumption note for the Monday date, its tag A-40 and its row in section 12 went with it. One sentence at the top of section 4 says that FR-2, FR-45 and FR-46 were removed and that their numbers are not reused. |
| FR-45 | Block removed. Every reference removed: section 0, section 4.3's build step line, FR-9, FR-12, FR-23, FR-33, section 8, section 9, section 12, and the addendum's sections 5, 6, 7 and 8. |
| FR-46 | Block removed, with the glossary entry, section 6.4's three bullets on its cost and key, section 8's sentence, open questions 6 and 11, A-39, and the addendum's note for the architecture and note for the UX work. |

## 2. Requirements that change, row by row

| # | Row | Place changed |
| --- | --- | --- |
| 1 | Section 2.1; section 10, "Usability" | The visitor's job to be done; the jury table's last row. As written. |
| 2 | Section 3, "As-of date" | Glossary entry. As written. |
| 3 | Section 3, "Monday date" | Glossary entry: the clause is gone. |
| 4 | Section 3, "Amount", "Large amount" | "Amount" rewritten. "Large amount" needed no change: it never named the settings. A-20 follows in section 12 and in the addendum's section 5.3. |
| 5 | Section 3, "Undo", "Assistant demonstration" | Both entries removed. |
| 6 | Section 3, "Reset" | Glossary entry, as written. One sentence added: after a reset the decision list is said to start fresh. |
| 7 | Section 3, "Channel" | Glossary entry: three channels. |
| 8 | Section 3, "Task check" | Glossary entry. As written. |
| 9 | Section 3, "Pack-first list" | Glossary entry. "Strip" now names the pack-first list beside jobs and warnings. |
| 10 | Section 3, "Data feed" | Glossary entry. "Health view" follows it. |
| 11 | Section 3, "Decision log" | Glossary entry: the clause is gone. |
| 12 | UJ-1, edge case | Rewritten: a wrong press is stopped by the question at a large amount, and an agreed decision stands until a reset. |
| 13 | UJ-1; FR-14, last consequence | UJ-1's sentence; FR-14's last consequence (before and after, no KPI). FR-8 gained a consequence that defines the decision's result. FR-23's first consequence names the figures before and after. |
| 14 | UJ-2, edge case; FR-30 | UJ-2's edge case. FR-30's lead and a new consequence: a time shows as a time, and the stale mark at 3 hours. The stale mark moved here from FR-31, with its tag A-36. |
| 15 | UJ-4 | Rewritten: one button, one line, no assistant, no reset offer. |
| 16 | FR-1, third consequence | As written. The fourth consequence now says that nothing on Sam's screen changes the date. A fifth holds the Monday date's figures. |
| 17 | FR-3 | First, second, fourth, fifth and last consequences. The two sentences on license units are gone. |
| 18 | FR-7 | Title, lead and consequences rewritten. A-35 follows. |
| 19 | FR-9 | The two last consequences replaced by one: only Approve and Confirm ask. |
| 20 | FR-10, third consequence | As written. |
| 21 | FR-11 | Second consequence: the person's own action. The fourth is kept. |
| 22 | FR-11, fourth consequence; FR-13, last consequence | FR-11 retitled "The decision list follows every action", with a fifth consequence. FR-13 gained a last consequence. |
| 23 | FR-12 | Lead and consequences rewritten. The remaining shortfall is stated in the result. |
| 24 | Section 4.4, second table | The "order short parts" row. |
| 25 | Section 6.1, custom data | The bullet on data the product has no field for. FR-15 and FR-34 left as written. |
| 26 | FR-18 | Section 4.5's description and build step line; FR-18's lead and consequences. |
| 27 | FR-19 | Second, third and fourth consequences. A-28 follows. |
| 28 | FR-20 | Lead, and the two last consequences replaced by one. |
| 29 | FR-21 | Fourth consequence: every listed shipment. |
| 30 | FR-22, FR-26; section 7 | FR-22: a new consequence, and the soft goods consequence tied to `soft-goods`. FR-26's last consequence. Section 7: the README's section for the four tasks names task 3. |
| 31 | FR-23 | Lead, fourth and fifth consequences. |
| 32 | FR-27 | First consequence: eight KPIs, and the value on order is a figure of "stop buying". |
| 33 | FR-31 | Lead and consequences rewritten. |
| 34 | FR-32 | The two last consequences. |
| 35 | FR-33 | Second consequence. The third now says "its value just after the install". |
| 36 | FR-34 | Lead and consequences. |
| 37 | FR-35 | Third consequence, and two new ones: no reset after an IPM install, and the install test in build step 0. |
| 38 | FR-36 | Title and second consequence. |
| 39 | FR-37 | Lead and all consequences rewritten. A-18 follows. |
| 40 | FR-38, the assistant and the restart | Lead, a new consequence on the image's accounts, and the consequence on a restart. |
| 41 | FR-38, passwords | Second consequence. See section 5 of these notes. |
| 42 | Section 4.9, description | The clause is gone. See section 5 of these notes. |
| 43 | FR-39 | Consequences rewritten. A-29 follows. |
| 44 | FR-41 | Section 4.12's build step line; the first four consequences. |
| 45 | FR-42 | First consequence. |
| 46 | FR-44 | Fourth and fifth consequences, and a new one on the README. |
| 47 | FR-47 | Second, fourth and eighth consequences rewritten. The ninth is gone. The tenth now says what the guide shows when nothing is open. |
| 48 | FR-48 | Consequences rewritten: one form, with the guide on. |
| 49 | Section 4.9, heading; section 7; section 9 | Section 4.9's build step line; section 7's "Where" column; section 9's table. |
| 50 | Section 4.13; section 6.3; question 6 | Section 4.13's description and build step line; the 6.3 bullet on a model; question 6. |
| 51 | Section 5, "Tablet first" | As written, with the line for a narrower screen. |
| 52 | Section 5, "Light and dark" | As written. |
| 53 | Section 5, "Never looks frozen or broken" | As written. The notice is named "the failure notice", which FR-34 uses. |
| 54 | Section 5, "Fits the license" | As written. |
| 55 | Section 5, "Tested against the real thing" | Rewritten. |
| 56 | Section 6.1, the loader and the reset | A new bullet. The bullet on actions now speaks of the product's data. |
| 57 | Section 6.1, shipped settings | A new bullet, with section 3's limit on public text. |
| 58 | Section 7, the minimum | The paragraph is gone. |
| 59 | Section 8 | The first bullet; "No Undo"; a new bullet on the as-of date. |
| 60 | Section 9 | Intro, table, 9.1 and 9.2. |
| 61 | SM-3 | As written. |
| 62 | SM-8 | As written. |
| 63 | Question 3 | As written. |
| 64 | Questions 1, 7 to 10, 12 to 15, 17, 18 | Each keeps its number and is marked as answered, with the AD numbers and one or two sentences. Question 12 is marked "No longer needed". |
| 65 | Question 11 | Answered: no. |
| 66 | Section 12 | See section 4 of these notes. |
| 67 | FR-2 and the addendum, reference figures | FR-2 is gone. PRD section 5, "Same answer everywhere", states the three checks. Addendum: "How to read these figures", section 5.2 (A-14) and the note on the test reference in section 6. |

## 3. Build steps

- Section 9's table is in the new names and order, with a fourth column, "Opens when". FR-34 and FR-35 moved to build step `0`. FR-22 is split between `1` and `soft-goods`. Row 7 is kept.
- The dates table: `soft-goods` for step 4, `second-dataset` and `back-test` for step 5, the MCP server for step 6. The clause on step 2b is gone. No date was changed. One sentence under the table says that the dates are cut again when the epics are sized.
- Section 7's "Where" column is as the subsection gives it. "What earns it" for Embedded Python now starts with OcuDocket's rules.
- Every other mention of steps 2b, 4, 5 and 6 was changed: section 0, sections 4.1, 4.3, 4.5, 4.8, 4.9, 4.11, 4.12 and 4.13, FR-4, FR-12, FR-18, FR-22, FR-26, FR-42, question 8, and the addendum's sections 6 and 7.

## 4. Section 12 and the addendum's section 5

- The rows of the dated tables that a decision of 2026-11-30 replaced were removed: in the first table those tagged A-2, A-3, A-5, A-17, A-19 and A-37 and the row on the assistant's model; in the second "Build step 2", "Resets on the online demo" and "The assistant demonstration"; in the third "Light and dark" and "A change in the settings"; in the fourth "The amount of a change in the settings", "The route with a reset" and "A warning before a timed reset".
- Rows that still hold in part were edited in place: "Weather", "Seven smaller points" (now five), "The juror's time", "Task checks", "The shared online demo", "The jobs that change no stock", "Signing out", "What counts as acting", "Sam's screen with the guide hidden", "The timed reset". The first table's intro now counts six rows and eight rows.
- A new table, "Decided on 2026-11-30, in the architecture work", has 36 rows with a "Was" column: 25 from the first pass, 7 from the second and 4 from the third (sections 9 and 10 of these notes). The retired tags A-2, A-3, A-5, A-17, A-19, A-37, A-39 and A-40 are named there.
- Assumptions index: A-39 and A-40 removed. A-18, A-20, A-28, A-29, A-35 and A-36 changed. Every tag has a row and every row a tag.
- Addendum section 5: the matching rows were removed from 5.1, 5.2, 5.4, 5.5 and 5.6, and nine rows were edited in 5.2, 5.3, 5.5, 5.6 and 5.7. No section 5.8 was added. One sentence in section 5's intro points to the PRD's "Was" column and to `simplifications.md`.

## 5. Rows not applied as written

- **Row 42.** The clause on the image's accounts was removed. Nothing more about them was written into the PRD, which is public text at the release (section 6.3). Section 6.3 gained the public-text rule on the image's accounts.
- **Row 41.** "The others are not the defaults" became "The other passwords the online demo sets are not the defaults". AD-16 leaves the web gateway's account as shipped, so the row's sentence would be false for that one.
- **Row 64, question 13.** Marked as answered for how one issue is raised. Whether humid hours already past count toward the 12 is left stated as open, because the spine's "Deferred" table still holds it.
- **Row 14.** The stale mark was in FR-31, not FR-30. It was moved to FR-30, where the row puts it and where AD-20 puts it.
- **Row 4.** "Large amount" did not mention the settings.
- **Row 30.** Section 7 had no sentence on the humidity issue. The README's requirement was added there.
- **Row 49.** Section 4.9's heading names no build step. The build step line under it does.
- **Row 55.** The four browsers were named under "Tablet first" (A-30), not under "Tested against the real thing". That sentence stays: it says where Sam's screen works, not how it is tested.
- **Row 66.** A-2 and A-37 were in the first table of decisions, not in the index of assumptions.

## 6. The sweep for leftovers

Both files were searched after the edit. "History" means a "Was" cell of section 12.

| Searched for | What is left, and why |
| --- | --- |
| Undo, undo, undone | PRD: FR-12 (the README says there is no Undo), section 8 ("No Undo"), section 12 (the new table, in the decision and as history). Addendum: none. |
| The switch of the as-of date, "either date", "whichever is active", "Change date" | PRD: section 8 ("No switch of the as-of date") and history. "Switch" elsewhere is the guide's switch. Addendum: none. |
| The assistant demonstration, a model key, the spending cap, Sonnet | None. "Assistant" remains for an AI assistant as an MCP client (sections 1 and 2, UJ-5) and in "no assistant on the online demo". "Key" remains in "No model, no key" and FR-32. |
| Build step 2b, steps 4, 5 and 6 | PRD: the new table of section 12 ("No build step 2b", and history). The older row "left to build step 2" is history from 2026-11-28. Addendum: none. |
| A tablet held upright, 768 | "1024 by 768" remains in FR-3 and section 5: it is the size of a tablet on its side. "Upright" is in history only. |
| The countdown, warnings before a reset, a visitor's reset | PRD: FR-37 says there is none of them. History. Addendum section 7 says the same as FR-37. |
| "No sign-in" on the demo | None. History says "on a local install only". |
| A license unit for each session, "every place in use" | None. Section 5, questions 9 and 15 and the addendum's section 6 say that the sign-in takes none. |
| "Every figure" or "every number" can be opened | None. "Every figure" remains where it is about the as-of date. |
| Selecting lots or shipments, checkboxes, confirming the pack-first list | History only. |
| A container for the MCP server | PRD: section 12 says there is none, and FR-44 says the MCP server runs on the person's own machine. Addendum section 6 says there is none. |
| "Each data load", "last 24 hours" | History only. |
| Nine KPIs, the value on order as a KPI | FR-27 says it is not a KPI. History says "Nine". |
| The System, Light or Dark control | None. Section 5 says there is no control. |
| Windows through WSL 2 as supported | FR-32, section 12 and the addendum's section 6 say it is not tested. History. |
| "Independent check" | None. The addendum's three places were reworded. |
| A decision that returns or can be approved again | FR-10, FR-11, FR-12 and FR-13 say it does not. History. |
| The clause on the image's accounts | None. Section 6.3 has the rule. |
| Paging ("25 at a time", "Show older") | None, before or after. |
| An age shown as a length of time | FR-30 and the addendum's section 7 say that none shows. History. |

Found beyond the list, and fixed:

- "The figures recorded at the last install or reset": FR-41, FR-48, question 14, section 12, and the addendum's section 6.
- "A route with a reset": FR-47, SM-3, section 12.
- "The same kinds arise from the second dataset" (section 4.4), "worked outside OcuDocket's rules" (FR-39), "so the second dataset can test them" and "the generator's expected values" (addendum, sections 5.2 and 5.6).
- "Resets on a timer" (section 4.10) and "its timed reset" (section 9.1).
- The handoff plans the MCP server on the owner's own framework, and the addendum's section 6 pointed to it for "package". PRD section 6.1 and a new note in the addendum's section 6 now carry the owner's decision of 2026-11-30.
- FR-12's third consequence said that a warning whose condition returns is raised again. AD-27 says a withdrawn warning does not come back. It now says only that a second humid period raises a storm warning of its own.
- FR-29 spoke of a sign-in to the dashboards "on a local install". It now covers every install.
- The addendum's section 8: "which Undo needs", twice, and the row label "The minimum days, a pack list".

## 7. Choices the list did not decide

1. Section 12 gets a dated table for 2026-11-30, and superseded rows leave the older tables. Changing a row under an older date would have dated a decision wrongly.
2. The addendum gets no section 5.8.
3. The architecture folder is named once, in section 0. Answered questions cite AD numbers only.
4. FR-8 defines "the decision's result", which rows 13 and 23 use.
5. FR-2's assumption note for the Monday date was removed with FR-2. Ruled in the second pass: the README carries it (FR-1), and Sam's screen does not.
6. FR-12 gained the consequence that the README says there is no Undo (the condition on S-5). Section 7's README list now names FR-12 and FR-44.
7. FR-19: after Confirm the job is marked as confirmed, cannot be confirmed again, and stays while a packaging lot is left.
8. FR-20: the pack-first list has no decision log entry. FR-18: it is backed by an issue, and counted apart from the jobs.
9. FR-29: a new consequence that the way to the dashboards shows with the guide on and hidden (S-15).
10. FR-31 keeps its three error types under A-36. "Counts and no share" and "one line when empty" were left to the UX documents.
11. FR-35 states what the install test does: a clean container, every change, the same check as the Docker install.
12. FR-37 defines "a change", keeps A-18 on the two intervals, and says the line does not show on a local install.
13. FR-41 lists "what a task check compares and how the comparison stands" where the recorded figures were. "The main calls" are not listed.
14. FR-47: where the named item is a job, the person confirms it. The second route keeps the target of 7 minutes. The line shown when nothing is open comes from the UX row. On a local install it says that the README tells how to reset (ruled in the second pass).
15. Section 5, "Same answer everywhere", states the three checks.
16. Section 6.3 gained two rules: the two fixed wordings (S-12, S-18), and the image's accounts.
17. Section 9: the "Opens when" column uses the PRD's words ("the first story of build step 1 is complete" for the contract story). One sentence states the rule of S-2. "Polish from a full walk of the guide" (old step 5) has no row. Section 9.1 names the IPM package with its install test.
18. Build step names: code format in the tables and for the four word names, plain in running text ("build step 2a").
19. Questions 7, 14 and 15 were reworded, because what they asked about is gone. Question 6 now says the video is planned against the organizers' answer.
20. Section 4.4's description: "the same rules run on another dataset in the same layout" (S-7).
21. FR-3: the sentence on a sign-in that ends by itself is limited to a local install.
22. FR-34: "A reset keeps the install's as-of date. Another date is another install."
23. Section 6.4 is left with one bullet.
24. The addendum's section 3 says that Confirm leaves the packaging lot and removes the other seven. Its section 7 has a new heading, "The as-of date and the reset".

## 8. Left as it is after the first pass

Four of the six points were settled after the first pass, by the coordinator's own edits to `prd.md`:

- FR-41 now names the platform's plain 401 as the one exception to the shape of an error.
- FR-3 now has a consequence that a sign-in holds for one browser tab, and no longer says "once".
- FR-3's first-view consequence now holds with a one-line notice showing, and the notice for a failure is not counted.
- The glossary's "Approve" now names OcuDocket's REST API as a third way.

Two points stand as they were, and the check of the edit did not report them:

- The dates table has no date for the health view. Its target, "complete with build step 2a", is in section 9's table and in 9.2.
- "Sam's screen works in current Safari, Chrome, Edge, and Firefox" (section 5, A-30) stays, with Chromium tested by program and the others by hand.

## 9. Second pass: the check of the edit

The check is `review-update-check-2026-11-30.md`: no High finding, five Medium, 18 Low. Every finding was applied, under the coordinator's rulings.

| Finding | Place changed | How |
| --- | --- | --- |
| M-1 | Section 5, "Never looks frozen or broken" | As written. |
| M-2 | FR-19, FR-7, addendum section 3 | FR-19 and FR-7 as written. The addendum states both dates: the December 14 figures are section 1.1's expired stock (10 lots, 7,691 units, $34,520.50) less the packaging lot (1,766 units, $5,298). The bullet says so. |
| M-3 | Glossary ("Decision list", "Settled", new "Failed"), FR-10, FR-41 | As written. |
| M-4 | FR-37, third consequence | As written. The addendum's section 7 follows. |
| M-5 | FR-11, FR-22 | As written. |
| L-1 | FR-37, first consequence | As written. |
| L-2 | FR-30 | As written. |
| L-3 | Glossary, new "Main number" | As written. |
| L-4 | Glossary, new "Production"; FR-41 | As written. |
| L-5 | FR-1 | By the ruling: the README carries the note. Section 7's README list names FR-1. |
| L-6 | Section 12; addendum section 5.5 | As written. |
| L-7 | Section 12, lead of the fourth table | As written. |
| L-8 | Section 12, the table of 2026-11-30 | The four rows, the two tags, and three more rows: an action that could not be put back, clock times, and the note for a date after the snapshot date. The MCP server's code already had a row. |
| L-9 | Addendum section 6, lead | As written. |
| L-10 | FR-47, FR-35, FR-34 | By the ruling: the line says that the README tells how to reset. FR-35 says the README states that an install from the IPM package has no reset. FR-34 now says that the README gives the reset command, and section 7's README list names FR-34. |
| L-11 | Section 9, row `0` | As written. |
| L-12 | FR-47, fourth consequence | As written. |
| L-13 | FR-39 | The sentence moved into the lead. |
| L-14 | FR-14, FR-44 | As written. FR-27 keeps its sentence. |
| L-15 | Glossary, "Demo script" | As written. |
| L-16 | FR-25, FR-48 | FR-25: the fix's sentence, with "the account's name and password". FR-48: the task check says that the call needs the account and that the README has the full command. Section 7's README list names FR-25. |
| L-17 | Section 4.7, description | As written. |
| L-18 | Section 8 of these notes | Brought into line. |

Two rules of 2026-11-30 that were new to the PRD:

- **Changes stopped.** FR-10 has a new consequence: if a failed action could not be put back, Sam's screen says that changes are stopped until a reset, offers no Approve and no Confirm, and takes no change through any channel. The addendum's section 6 has one sentence on it.
- **Clock times.** Section 5, "Plain language": every clock time shows its date with its time, apart from the time the decision list starts fresh. FR-30's sentence "shows its time as a time" became "shows the date and the time of its data", so that it does not read as a time alone. The addendum's section 7 follows.

Checks after the second pass: every FR, UJ, SM, section and open-question reference resolves; FR-2, FR-45 and FR-46 appear only in the sentence at the top of section 4; 18 tags and 18 index rows, with matching places; every table row has as many columns as its header; the search for leftovers finds only the new rules, "Was" cells and other meanings of a word.

Left open by the fixes:

- FR-10's "changes are stopped until a reset" has no way out on an install from the IPM package, which has no reset (FR-35).
- FR-10's second consequence still says that an action completes in full or leaves the data as it was. The new consequence is its one exception, and the second does not point to it.
- The glossary's "Settled" now needs an action that "has been applied". A leave-as-is option changes nothing, and FR-12 still counts it as settled.

## 10. Third pass: the Contest Planner's rulings on the updated PRD

The coordinator had edited `prd.md` before this pass: the glossary's "Settled" and "Failed", one sentence in FR-10's second consequence, and FR-35's sentence on the IPM install having no reset. So the three points listed as left open at the end of section 9 are settled.

| Point | Where it went |
| --- | --- |
| 1. The deadline in a decision's row | Section 5, "Plain language": a date shows its year and the header gives the as-of date in full; the deadline in a row of the decision list has a short form with no year ("Today, December 11", "Sunday, December 13"). FR-3, FR-4 and FR-5 quote no deadline, so no quotation changed. Addendum section 7, "Words and sources". |
| 2. The first-view rule | FR-3, first consequence: measured on a fresh decision list, with a one-line notice showing; the notice for a failure and a row marked as failed are not counted. Section 12's row "The first view with a notice" follows. |
| 3. Task check 2 and the task 2 call | FR-25: the address opened by itself in a browser is refused, with status 401. FR-48: the address is text to copy and never a link, and the line beside it says why the address alone is refused. A new consequence: on the online demo task check 2 shows the full command with the shared account, on the condition that a call with a name and password holds a license unit for no more than a moment (not yet tested); otherwise it shows none, and the README points to the account in another way. |
| 4. The four tasks' names | FR-48, a new consequence with the four names, the exception for the title of task check 3, and "only with the guide on". FR-47, third consequence: each step of Part 2 carries the contest's own name. The glossary's "Four tasks" points to FR-48. Addendum section 7. |
| 5. The IPM package and the data in the instance, with the later correction | FR-35: the install loads what is missing and replaces and deletes nothing; an empty instance gets the supplied dataset; an instance that holds it is left as it is, and a missing bill of materials is loaded; any other state stops with a plain message and installs nothing; then the reference figures are compared; the message says to install on a clean instance; the test has three cases; the README says all of it. FR-35's second consequence no longer says "on an instance with no data loaded". FR-32: one new consequence, the same comparison before the Docker install reports ready. Addendum: section 1, "How to read these figures", and the note on the IPM package in section 6. |
| 6. Section 12 | Four rows in the table of 2026-11-30, before the owner's last row: the deadline's form, task check 2 and the task 2 call, the four tasks' names, the IPM package and the data in the instance. |

Chosen in this pass:

- Point 3's condition is written once, in FR-48, for the online demo only. FR-25's sentence on the README's one command, ruled in the second pass, stays without a condition.
- FR-32's comparison is limited to the supplied dataset on the default as-of date, as FR-35's is. An install on another date or another dataset has no comparison stated.
- FR-35 was already in section 7's README list.

Checks after this pass: the same as after the second pass, and all pass. The table of 2026-11-30 has 36 rows, and the owner's are the first four and the last.

Left open:

- FR-35's comparison is for the supplied dataset on the default as-of date. What an IPM install set to another date or dataset compares is not stated.
- FR-35 says the install "stops and installs nothing" when a reference figure differs. The figures can only be worked once OcuDocket's rules are in the instance, so the architecture has to say how nothing is left behind.
- The spine (AD-12, AD-17) does not yet have the install's own comparison, the three states of the data, or the three test cases.
