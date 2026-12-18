# Review: update check of the PRD and its addendum

This review checks the update of 2026-11-29 to `prd.md` and `addendum.md` against `../../ux-designs/ux-OcuDocket-2026-11-28/prd-changes.md` (PC-1 to PC-21) and against the owner's answers of 2026-11-29 to that list's open questions.

## Verdict

- **Task 1.** All 21 changes are applied as written. Every "Proposed" passage and every "Also change" item is in the file word for word, once, and in the place the list names. The only differences from the list's wording are the three intended ones: FR-47's rehearsal consequence and SM-3 (the 7 minutes), FR-37's "To act is ..." sentence, and one sentence added to section 4.12's build step line.
- **Task 2.** Every hunk of the diff belongs to a PC item or to one of the additions a to k. No hunk is unaccounted for. No requirement number, section number, or assumption tag changed or disappeared. The front matter changed only in `updated`, in both files.
- **Task 3.** All 14 "Not changed" passages stand.
- **Task 4.** No passage contradicts the new text outright. Twelve passages that the list did not change now read oddly or incompletely against it. They are listed below with line numbers. Three are about the word "check", one is the description of section 12 in section 0, and the rest come from the additions of 2026-11-29.
- **Spelling.** No non-US spelling in the changed text.

## How the check was made

- The change list was read in full, with its conventions, its "Not changed" section, and its appendix.
- Every block-quoted "Proposed" line of the list and of its appendix was searched for in the two edited files as an exact string. Each is present exactly once, except the three passages the additions of 2026-11-29 widened, which were compared by eye.
- `git diff -U0` on the two files was read hunk by hunk: 10 hunks in `addendum.md` and 46 in `prd.md`.
- Headings, FR, UJ, SM, and A numbers, and the count of each `[ASSUMPTION A-n]` tag were compared between HEAD and the edited files.
- The edited `prd.md` was read end to end (1,184 lines), and the edited `addendum.md` from section 5 to its end.

## Task 1: change by change

Line numbers are those of the edited files.

| # | Result | Items checked and where they are now |
| --- | --- | --- |
| PC-1 | As written | Section 4.14 and FR-47 (`prd.md` 852–872), after FR-46 of section 4.13 and before section 5. FR-36 (729). Section 0 (21). Section 4.2 description (237). UJ-3 (88). UJ-4 (91). FR-35 (714). Section 9, build steps 1, 2a, and 5 (984, 985, 989). Section 9.1 (1017). FR-46 (847). Addendum section 7 (`addendum.md` 462). The first four consequences of FR-47 match the appendix. |
| PC-2 | As written | FR-3 (253). FR-48 (617–628), after FR-29 and before section 4.8. UJ-3 (88). Section 4.7 description (550). FR-26, both sentences (584, 585). Section 7 (933). Section 9, build step 1 (984). SM-4 (1039). |
| PC-3 | As written, with the intended addition e | FR-36's added sentence (730). FR-47's rehearsal consequence (870): the list's text plus "The 5 minutes or less is for the clean route, and the route with a reset takes 7 minutes or less." SM-3 (1038): the list's text plus ", which takes 7 minutes or less". Section 2.1 (54). Section 5, "Tested against the real thing" (885). Section 10, Usability (1048). |
| PC-4 | As written | FR-36 (729). FR-47's consequence on the named decision (866). UJ-4 (91). |
| PC-5 | As written | FR-47 (868). |
| PC-6 | As written | FR-47 (869). |
| PC-7 | As written | FR-3, "in one row" (246). The other "in one line" (252) is untouched. |
| PC-8 | As written | FR-3, last sentence of the first consequence (246). Addendum section 7 (`addendum.md` 460). |
| PC-9 | As written | FR-3 (251). FR-48 (628). Section 5, "Plain language" (881). Addendum section 7 (`addendum.md` 482). |
| PC-10 | As written | Section 5, "Tablet first" (879), as the appendix gives it. The tag A-30 is still on the bullet. |
| PC-11 | As written | Section 5, the new bullet "Light and dark" (880), straight after "Tablet first". "Tested against the real thing" (885). |
| PC-12 | As written | Glossary "Action" (163). FR-9, new consequence (324), after the Undo consequence. FR-45, new consequence (361), after "The decision or job comes back ...". FR-33 (692). Section 12, A-20 (1166). Addendum section 5.3, A-20 (`addendum.md` 349). Addendum section 7 (`addendum.md` 475). The glossary's "Amount" was left to OQ-1 by the list and is addition a. |
| PC-13 | As written | FR-48, two consequences (624, 625). Section 11, question 14 (1078), after question 13. |
| PC-14 | As written, with the intended addition f | FR-37 (740): the appendix's text, with "To act is to approve, confirm, undo, or change the minimum days in the settings." UJ-4 (91). Section 11, question 12 (1076). Addendum section 7 (`addendum.md` 477). |
| PC-15 | As written | FR-37, new consequence (742), straight after "The timed reset is never held back ...". FR-47, two consequences (871, 872). |
| PC-16 | As written | FR-23, new consequence (545), after the consequence on the entry for a change in the settings. UJ-4, last sentence (91). |
| PC-17 | As written | FR-11, new consequence (341), after the first consequence. Addendum section 7 (`addendum.md` 467). |
| PC-18 | As written | Glossary: "Online demo", "Guide", "Demo script" (197–199), in place of the one old entry. "Task check" (187), straight after "Four tasks". |
| PC-19 | As written, with the intended addition h | FR-41, first consequence (795). Section 4.12's build step line (788): the list's text plus "A call that serves a later build step arrives with that step." |
| PC-20 | As written | Section 12, the new table (1125–1143), after the Contest Planner's table and before "Defaults that can change later": the lead paragraph and all 15 rows match. Addendum section 5.5 (`addendum.md` 376–388), after section 5.4's last bullet: the lead and all 7 rows match. Addendum section 6, the lead line and three points (`addendum.md` 448–452), after the Contest Planner's points. `updated: 2026-11-29` in both files. |
| PC-21 | As written | Section 5, "Tablet first" (879): the new sentence follows the touch target sentence, as the appendix gives it. |

Nothing is missing, worded differently, misplaced, or applied twice.

## Task 2: every hunk accounted for

### `addendum.md` (10 hunks)

| Lines now | Belongs to |
| --- | --- |
| 5 | PC-20 (`updated`) |
| 349 | PC-12 |
| 376–388 | PC-20 (section 5.5) |
| 390–405 | Addition k (section 5.6) |
| 448–452 | PC-20 (section 6) |
| 460 | PC-8 |
| 462 | PC-1 |
| 467 | PC-17 |
| 475 | PC-12 |
| 477 | PC-14 |
| 482 | PC-9 |

Sections 5.5 and 5.6 are one hunk in the diff (376–405), so the 11 rows cover the 10 hunks.

### `prd.md` (46 hunks)

Some hunks hold more than one row of this table, and each row is one run of changed lines.

| Lines now | Belongs to |
| --- | --- |
| 5 | PC-20 (`updated`) |
| 21 | PC-1 |
| 54 | PC-3 |
| 88 | PC-1, PC-2 |
| 91 | PC-1, PC-4, PC-14, PC-16 |
| 107 | Addition i ("One step") |
| 160 | Addition a ("Amount") |
| 163 | PC-12 |
| 187 | PC-18 |
| 197–199 | PC-18 |
| 237 | PC-1 |
| 246 | PC-7, PC-8 |
| 249–250 | Addition d (signing out) |
| 251 | PC-9 |
| 253 | PC-2 |
| 324 | PC-12 |
| 341 | PC-17 |
| 361 | PC-12 |
| 440 | Addition b (the pack list's fields) |
| 442 | Addition b (no amount) |
| 505 | Addition c (FR-20) |
| 516 | Addition c (FR-21) |
| 545 | PC-16 |
| 550 | PC-2 |
| 584–585 | PC-2 |
| 617–628 | PC-2, PC-9, PC-13. Line 626 is addition g |
| 692 | PC-12 |
| 714 | PC-1 |
| 729–730 | PC-1, PC-3, PC-4 |
| 740 | PC-14, and addition f (what counts as acting) |
| 742 | PC-15 |
| 743 | Addition f (the 2-minute message) |
| 788 | PC-19, and addition h |
| 795 | PC-19 |
| 796 | Addition h |
| 847 | PC-1 |
| 852–872 | PC-1, PC-3 to PC-6, PC-15. Line 870 carries addition e |
| 879–881 | PC-10, PC-21, PC-11, PC-9 |
| 885 | PC-3, PC-11 |
| 933 | PC-2 |
| 984–985 | PC-1, PC-2 |
| 989 | PC-1 |
| 1017 | PC-1 |
| 1038 | PC-3, and addition e |
| 1039 | PC-2 |
| 1048 | PC-3 |
| 1076 | PC-14 |
| 1078 | PC-13 |
| 1079–1082 | Addition j (questions 15 to 18) |
| 1125–1143 | PC-20 |
| 1145–1159 | Addition k |
| 1166 | PC-12 |

No hunk is neither a PC item nor one of a to k.

### Numbers, tags, and front matter

- Headings: the only differences from HEAD are three new headings in `prd.md` ("4.14 The guide", "FR-47: The guide", "FR-48: A task check for each of the four tasks") and two in `addendum.md` (5.5 and 5.6). No heading changed, moved, or disappeared.
- FR-1 to FR-46, UJ-1 to UJ-5, SM-1 to SM-8, and SM-C1 to SM-C4 are all still present with their titles.
- Section 11 runs 1 to 18 with no gap. Questions 1 to 11 and 13 are untouched.
- Each `[ASSUMPTION A-n]` tag occurs as often as at HEAD, in both files. The rows of "Defaults that can change later" are the same 20 tags, and only A-20's text changed (PC-12).
- Front matter: `updated` went from 2026-11-28 to 2026-11-29 in both files. `title`, `status`, and `created` are unchanged.

## Task 3: the "Not changed" list

| # | Passage | Result |
| --- | --- | --- |
| 1 | Tablet first (section 5, `prd.md` 879; FR-3) | Stands. The bullet still opens "Sam's screen works by touch on a tablet, upright (768 by 1024 pixels) and on its side (1024 by 768), and on a laptop." Only PC-10 and PC-21 touched it. |
| 2 | "The timed reset is never held back by a visitor's actions." (FR-37, 741) | Stands, word for word. |
| 3 | One shared online demo instance (section 4.10, 719) | Stands: "Visitors share one instance, so the online demo resets on a timer." |
| 4 | The install's target (FR-32, 671; SM-2, 1037) | Stands: "within 5 minutes of the command starting" and "within 5 minutes with the image present". |
| 5 | "OcuDocket is never said to contain a model." (section 6.3, 912) | Stands, word for word. |
| 6 | The 3 minutes or less for the demo script (FR-36, 730; SM-3, 1038; A-34, 730 and 1179) | Stands in all three places, with the tag. |
| 7 | The README's section for the four tasks (section 7, 933) | Stands: "A section for the four tasks: one step and one expected answer for each (FR-24 to FR-29)." PC-2's sentence follows it. |
| 8 | The sign-in (FR-3, 247) | Stands, word for word. Addition d adds signing out in two new consequences (249–250) and does not change this one. |
| 9 | The 30-minute timer and the five-minute rule (FR-37, 737 and 740; A-18, 1165) | Stands. Line 737 is untouched. In line 740 the rule itself is unchanged, and the only changes are PC-14's sentence and addition f's "undo, or change the minimum days in the settings". |
| 10 | Only the minimum days can be changed on Sam's screen (FR-33, 692; A-26, 1171) | Stands: "The other settings are set at install `[ASSUMPTION A-26]`." |
| 11 | The order of Undo (FR-45, 363–364) | Stands, word for word. |
| 12 | "Sam's screen states in one line that Sam decides everything." (FR-3, 252) | Stands, word for word. |
| 13 | The order of the build steps and the cut line (section 9) | Stands. The table's rows 1, 2a, and 5 changed only as PC-1 and PC-2 say. The dates, section 9.2, and section 9.3 are untouched. |
| 14 | The next-expiring-lot call returns the product's identifier of the inventory row (FR-25, 571) | Stands, word for word. |

No failure.

## Task 4: leftovers

These passages were not changed by the list, or were added on 2026-11-29, and now read oddly against the new text. None is a contradiction that blocks the work.

### Passages the list left alone

1. `prd.md` 22: "Section 12 lists what the owner decided on 2026-11-28, what the owner approved from the Contest Planner's review the same day, and then every remaining assumption." Section 12 now also holds two tables of decisions from the UX work, one of them dated 2026-11-29.
2. `prd.md` 1045: "The README: the TL;DR, install steps tested as written, a check for each of the four tasks with its expected answer, and the bonus table". "Check" is used for the README's step, where "task check" now means the part of Sam's screen (FR-48). PC-2 made the same correction in FR-26.
3. `prd.md` 1123: "the live reading in task 3's check". The same word, in the Contest Planner's table. FR-26 now says "Task check 3 also shows the latest reading", so this row names the old thing.
4. `addendum.md` 374: "the recorded sample carries the check of task 3 (PRD, FR-30)". The same word again.
5. `prd.md` 179: "**Decision log** — OcuDocket's record of each approved decision and each confirmed job." And `prd.md` 538: "Sam can read the decision log: every approved decision and every confirmed job, newest first." A change to the minimum days in the settings is now an action with an entry (glossary "Action", FR-33, and `addendum.md` 475), and neither sentence names it. FR-23's own consequence (544) does.
6. `prd.md` 818: "An MCP client can approve an option of a decision, when the request states the option and its amount." With `prd.md` 821: "The tool applies no action unless the request names the option and repeats its amount." And UJ-5, `prd.md` 94: "the MCP server requires the option and its amount to be stated first." By the new FR-15 consequence (442), neither option of "short today" has an amount, so the recommended option of that decision has nothing to repeat. Before the update only a leave-as-is option had no amount.
7. `addendum.md` 306: "It covers every decision the owner made, and the defaults where another choice was seriously considered." Sections 5.5 and 5.6 leave out the decisions for which nothing was turned down, and the lead of 5.6 says so (`addendum.md` 392). So section 5 no longer covers every decision the owner made.
8. `addendum.md` 450: "**The API contract** (PRD, FR-41). It gains the figures recorded at the last install or reset with the time of it, a settled decision's content, and on the online demo the time of the next timed reset, whether a visitor's reset would be refused, and when the offer returns." This is PC-20's wording, and it is now short of FR-41: the second consequence added on 2026-11-29 (`prd.md` 796) names eight more calls. The lead line above it (`addendum.md` 448) says "Points from the UX work of 2026-11-28", and section 6 has no point for the answers of 2026-11-29, such as how a session ends (section 11, question 15, which is for the architecture).

### Inside the additions of 2026-11-29

9. `prd.md` 107: "**One step** — said of reaching a part of Sam's screen: one tap or one press on a control of Sam's screen as it opens." Against `prd.md` 627: "It gives the call's address to copy, and the full response one step away." The full response is one step from task check 2, not from Sam's screen as it opens, so this use does not fit the definition. FR-28 (`prd.md` 605, "its definition one step away") and UJ-3 (`prd.md` 88) fit it only if the KPI and the way into the task check are on the screen as it opens.
10. `prd.md` 505: "confirming the list orders, cancels, moves, and removes nothing". And `prd.md` 516: "marking a shipment as chased orders, cancels, moves, and removes nothing". The glossary's "Amount" (160) has six verbs: "orders, cancels, defers, moves, saves, or removes". FR-15's new consequence (442) uses all six. FR-20 and FR-21 leave out "defers" and "saves".
11. `prd.md` 249: "frees its license unit (section 5)". Section 5 (`prd.md` 884) says "the Community Edition limit of 8 concurrent users" and "each signed-in session uses one of the 8". The term "license unit" is not in section 5. It is used in the addendum (`addendum.md` 443). The reference resolves, and the wording differs.
12. `addendum.md` 378: "The owner made these rulings on 2026-11-28, after the PRD was finished." This is PC-20's wording. The matching table in section 12 (`prd.md` 1125) says "on 2026-11-28 and 2026-11-29". The two agree in fact, because the one ruling of 2026-11-29 in that table (touch targets) had nothing turned down and has no row in section 5.5. A reader comparing the two leads sees different dates.

### Checked and found consistent

- No sentence still describes the demo script as on the online demo only, apart from the three the list keeps on purpose: SM-3 ("follows the demo script on the online demo", `prd.md` 1038), A-34's row (`prd.md` 1179), and the "Was" column of section 12 (`prd.md` 1129).
- Counts: "FR-1 to FR-48" (`prd.md` 21) is right. "Four kinds of consequence" (`prd.md` 885) still names four. "Eight fields" (`prd.md` 1159, `addendum.md` 405) matches the eight that FR-15 names (`prd.md` 440). "Five of the eight steps" (`addendum.md` 385) matches a guide of four and four steps.
- Cross-references in the additions resolve. FR-41's new consequence (`prd.md` 796): FR-7 has the rows behind a figure, FR-15 the pack list, FR-31 the health view, FR-2 the switch, FR-37 a visitor's reset, FR-33 the change to the minimum days, and FR-3 signing out. FR-48 (626): FR-39 is the second dataset and FR-2 the Monday date. FR-15, FR-20, and FR-21 cite FR-9 correctly. Question 15 cites FR-3, question 16 FR-30 and build step 1, question 17 FR-36 and FR-38, and question 18 FR-10, FR-34, and FR-37, all correctly.
- Section 11 numbers cited elsewhere are right. Section 12 (`prd.md` 1145) cites "questions 16 to 18", which are the three deferred questions. Its "Signing out" row cites section 11, where question 15 is. The addendum cites "Open Question 14" (`addendum.md` 451), which is PC-13's question. The older citations of Open Questions 1, 7, 8, 9, 10, 12, and 13 in the addendum still point to the same questions.
- Section 12 cites `addendum.md` sections 5.5 and 5.6, and both exist with those titles. Section 5.6 has 10 rows and section 12's second table has 11. The one without a row in 5.6 is "What counts as acting", which fits the lead of 5.6.
- The "Where" columns of section 12's second table are right: section 3 for "Amount" and "One step", FR-15, FR-20 and FR-21, FR-3, FR-47 and SM-3, FR-37, FR-48, and FR-41.
- The amount of a change in the settings (`prd.md` 160) agrees with FR-13 (`prd.md` 410): a move from 21 to 14 days saves $31,660, which is a large amount.

## Spelling

No non-US spelling was found in the added or changed lines of either file. The one "Cancelled" in `addendum.md` (line 500) is a status value of the product in a passage this update did not touch.
