# Second-pass review of the fix pass: ARCHITECTURE-SPINE.md (OcuDocket)

- **Reviewed:** `ARCHITECTURE-SPINE.md` as it stands after the fix pass of 2026-11-30; `addendum.md`, section 2 from E-52 on and sections 3 to 5; `upstream-changes.md`.
- **Against:** the findings of `review-update-verify.md`, `review-update-consistency.md` and `review-update-adversary.md`; `simplifications.md`; ten quotations in the PRD and a few phrases in EXPERIENCE.
- **Date:** 2026-11-30.
- **Method:** reading only. Nothing was run, and no file but this one was written. `irislib/` and `irissys/` were not opened.

## Verdict

The fix pass landed almost everything, and the five sequences named in the brief mostly hold. It left 1 High, 6 Medium and 23 Low findings. The spine is not ready to be marked final until the High and the six Medium ones are closed. Each is one to four sentences.

| Sequence checked | Result |
| --- | --- |
| Install, capture and ready marker (AD-7, AD-12, AD-17, AD-20) | Holds for a first install, a plain restart and a restore. Breaks in the reload (H-1) and for an install that stopped (M-3) |
| The reload against "nothing is loaded after capture" and the password rule | H-1 |
| The 401 rule and tokens for one tab, against `sign-in.json` and the reset number | M-1, M-2 |
| Candidate states (AD-27 against AD-7, AD-9, AD-10, AD-19) | Hold, apart from M-5 and L-1, L-2, L-5, L-11 |
| The status call and the host check (AD-12, AD-14) | Hold, apart from L-3 |
| Who builds which cubes (AD-5, AD-7, AD-10) | Hold. No finding |

**Bullets are counted** from the first bullet under "Rule" of each AD, so "AD-17 b6" is the sixth bullet of AD-17.

**Severity.**

- High: a rule cannot be built as written, or two parts will be built differently, on a route every lane uses.
- Medium: a builder has to guess, or a test or a public sentence would be wrong.
- Low: a leftover, or a gap that one owner closes alone.

## 1. Contradictions inside the spine

### High

**H-1. The reload cannot do what AD-17 says it does.**

- **Where:** AD-17 b6, against AD-17 b3 and b4, AD-12 b2, AD-13 b2, AD-20 b3, AD-1 b2 and AD-16 b9.
- **Defect, in three parts:**
  1. The reload "runs the installer again from its first recompute". That leaves out everything before the recompute: the declarations (AD-17 b3), the recorded sample and the default settings. Only the installer creates a custom object (AD-13 b2). So a newly switched step gets no custom object, cube, KPI, production item or setting, and step 1 switched on after a step 0 install gets no recorded sample. AD-12 b2's list of the installer's steps does not hold the declarations at all.
  2. The start that follows the reload's restore finds a saved copy, so the after-start command writes the ready marker (AD-17 b4). The weather service then fetches at once (AD-20 b3). The feed command stores a live reading and a feed event, and it recomputes in a process that then keeps the old Python packages (AD-1 b2, E-28). The new capture holds live weather, which AD-20 b3 says no saved copy does, and the installer's first recompute can run the old rules.
  3. AD-16 b9 says that nothing but the installer ever sets the demo's rule, and then has "a reload" lift it and set it. A repeated run that is not a reload, such as a restart before the first capture, meets the rule switched on and cannot set a password (E-69).
- **Why High:** the reload is the only way code or a step reaches any lane's instance. Part 2 also reopens the adversary's hole 12 for every test that starts from a restore.
- **Fix, paste-ready:**
  - AD-17 b6, replace the bullet: "`ci/stack.sh reload` is the only way new code, or a newly switched step, reaches an instance that has a saved copy. It restores, loads the package, runs the whole installer again, and captures again. From that restore until the start after the new capture, the after-start command writes no ready marker, so the weather service makes no fetch and no command runs before the installer's first recompute. On the demo, a release is a new volume."
  - AD-17 b3, add after its first sentence: "A repeated run creates only what is missing: it loads the dataset and the recorded sample only when their rows are not there, and it leaves a setting that already has a record."
  - AD-12 b2, replace the bullet: "The installer's steps, on both paths, are: run every declaration (AD-2); load the dataset, the bill of materials and the recorded sample, and check row counts against the dataset's manifest; set the context and the default settings; once the production is up, send the first recompute and reconcile as commands (AD-10); wait until every candidate is listed (AD-7)."
  - AD-16 b9, replace its last sentence: "Every run of the installer under the demo setting lifts the rule first and sets it again last, a reload (AD-17) included."

### Medium

**M-1. A tab with no token: the one button, or a sign-in by itself.**

- **Where:** AD-16 b3, b4 and b5, against the Seams row "the one button", D-2 and the row "The sign-in (S1)" of `upstream-changes.md`.
- **Defect:** a missing token is a 401 (b3), and on a 401 with the demo setting on the shell signs in with the shared account by itself (b4). Tokens are kept for one tab (b5), so a first visit and a new tab look the same. By the letter the demo never shows "Enter the demo". The upstream row says a new tab on the demo signs in by itself, which the shell can only do for a first visit too.
- **Fix, paste-ready:**
  - AD-16 b4, add at the end: "A tab that holds no token shows the sign-in screen and calls nothing but `sign-in.json`, on the demo too. The sign-in by itself is only for a tab that had signed in."
  - `upstream-changes.md`, row "The sign-in (S1)", replace the sentence marked "(new)": "(new) The sign-in holds for one tab. A new tab asks again: the name and password on a local install, the one button on the demo."
- **Note:** the other choice is a mark kept for the whole browser, so that a new tab signs in by itself. It is one more mechanism. The row is still waiting for the Contest Planner's ruling.

**M-2. The reset number on a first visit, and where it is kept.**

- **Where:** AD-14 b8, against AD-16 b5 and the row "Banner slot (S3)" of `upstream-changes.md`.
- **Defect:** "a different number shows the restore notice once" has no rule for a browser with no number stored. Built to the letter, every first visit to a demo that has ever restored opens with the notice that decisions were cleared. "The browser's storage" also does not say whether the number is kept for the tab, like the tokens, or for the browser. Kept for the browser, a second open tab never shows the notice, and a visitor who returns days later does, with no browser open across the restore.
- **Fix, paste-ready:** AD-14 b8, replace the bullet: "The shell keeps the reset number it last saw in the tab's storage, beside the tokens, and compares it after every sign-in and every status answer. With no number stored, it stores the one it sees and shows nothing. A different number shows the restore notice once."

**M-3. An install that stopped cannot be repeated on its volume.**

- **Where:** AD-7 b5 and b6, against AD-17 b3 ("safe to repeat"), AD-17 b4 and AD-27 b8.
- **Defect:** the install stops when a candidate is failed, and no saved copy is taken. On the next start the after-start command finds no saved copy and runs the installer again. The failed record is still in the durable folder, a failed candidate is never written again (AD-27 b8), and the product does not raise its issue a second time (E-45). So the repeat stops at the same check, every time. A person who runs the README's command again gets the same failure.
- **Fix, paste-ready:** AD-7 b6, add after "when any candidate is failed.": "A stopped install is not repeated on its volume, because its failed candidate stays failed (AD-27) and the product does not raise its issue again (E-45). The message that names the check says to start again on a new volume, and `ci/stack.sh` does that."

### Low

- **L-1. The timer never stops for a candidate that will never be listed.** AD-7 b1 queues a reconcile every 5 seconds "while a candidate has no `listedAt`". A candidate that failed or was withdrawn before it was listed keeps none, so the timer runs until the next restore. Fix: "While an open candidate has no `listedAt` ...".
- **L-2. The candidate writer has five inputs, and AD-27 b2 allows one.** It "takes the one recompute's result and nothing else". AD-7 b3 to b5 have it record `issueUid`, `listedAt` and the cause `product`, and AD-27 b4 has "a command" set settled, confirmed or failed. Fix: "Its match takes the one recompute's result and nothing else. A command and the reconciler set a state, `issueUid` or `listedAt` only through it."
- **L-3. Which presses count is stated two ways.** AD-12 b9 counts presses whose outcome is applied or failed. AD-14 b5 and the instance state row say "the first and the latest press". Fix: use AD-12's words in both.
- **L-4. The press record: first, or after the check.** AD-10 b3 has it written "before anything else". AD-9 b1 and its diagram check first and write it only when the check passes, so a press the API refuses has no record to answer from. Fix: say in AD-10 b3 that an Approve's check of AD-9 comes first.
- **L-5. An Approve refused after the product's call has no fitting outcome.** AD-9 b2 leaves the candidate failed. AD-10 b3 writes "refused" on the press record, with no log entry. AD-27 b3 has two causes and neither fits. A refused press also does not count toward a fresh start (AD-12 b9), though the list now shows a failed decision. Fix: AD-9 b2: "Such a press is recorded as failed, with a log entry, and the candidate's cause is `action`."
- **L-6. Two clock readers are not on AD-3's list.** The reconciler's 120 seconds (AD-7 b5) and the time in `listedAt` (AD-7 b4) need the clock, and AD-3 b3's CI check fails on any reader it does not name. Fix: add both to AD-3 b3.
- **L-7. The health view counts since the latest restore, yet two rules still give it a clock.** AD-20 b6 counts every stored attempt. AD-3 b3 lists "the health view's counts" as a clock reader, and AD-5 b2 calls the feed-health cube "the one cube that works from real time". Both read like the 24-hour window that is gone. Fix: drop the counts from AD-3 b3, and say in AD-5 b2 that the cube counts all stored feed events.
- **L-8. A capture whose copy fails starts the install again, forever.** The flag stays (AD-12 b7), IRIS starts, the after-start command finds no saved copy, installs again, writes `capture` and stops. Fix: AD-17 b4: "With the flag `capture` still there, it installs nothing and writes no marker." Add the case to the Install tier.
- **L-9. If the sign-in group's test fails, a demo visitor cannot open a dashboard.** AD-16 b12 then has the dashboard ask "for the same account once more". On the demo that is the shared account, whose password the visitor never saw. Fix: say that the line beside the link then gives the shared account's name and password.
- **L-10. "Start if stopped" is in a diagram and in no rule.** The demo diagram gives the host check that job. AD-12 b9 and AD-24 b6 do not. Fix: add it to AD-24 b6, or drop it from the diagram.
- **L-11. A failed warning has no rule.** AD-7 b5 can fail any candidate. AD-19 b3 and AD-27 b10 name decisions and jobs only. Fix: "A failed decision, job or warning ...".

## 2. Findings of the three reports that did not land, or landed wrongly

Checked: the verify report's H1, H2 and M1 to M8; the consistency report's L-1, R-1 to R-5, R-7, R-8 and C-1 to C-5; the adversary report's 1 to 22. All landed, apart from these.

### Medium

**M-4. Verify H1 landed in part: the release test does not check that the passwords are unchanged.**

- **Where:** AD-24 b7, against E-64.
- **Defect:** the test's only measure is that "every attempt must be refused". Being refused is not the whole measure (E-64; the details are kept outside this repository). The verify report asked for "the stored password must be unchanged", and that half is missing.
- **Fix, paste-ready:** AD-24 b7, replace the bullet: "The demo's release test tries, from outside and on every path the proxy passes, to sign in as each account the image ships with its shipped password, and to change that account's password. Every attempt must be refused. The test also checks on the demo's host, reading only, that no password of those accounts has changed."

**M-5. Adversary 6 landed in part: a failed record cannot be "served as it stood" with its rows.**

- **Where:** AD-27 b10, against AD-4 b5 and AD-27 b8.
- **Defect:** the adversary's fix ended "without its rows", and the spine dropped those words. The record is frozen (AD-27 b8), but rows are worked from the rules core when they are read (AD-4 b5) and nothing stores them. A failed decision or job would show frozen figures beside live rows, which is the clash the finding was about.
- **Fix, paste-ready:** AD-27 b10, replace the bullet: "A failed decision or job stays on the list or the strip, marked as failed. It is served from its record as it stood when it failed, without its rows, because rows are worked when they are read (AD-4) and would not match the record."

**M-6. Adversary 14 landed in part: the soft goods step has no way in.**

- **Where:** AD-28 b3, against AD-2's table, AD-23 b4 and the line "humidity" under "API areas and their owners".
- **Defect:** the step `soft-goods` "fills" a block of the storm warning and "edits no file of step 1". The sentence that said how was dropped. AD-2 has no plug-in that adds a fact to another kind's candidate, so task 3 does not know what to leave open, and the later lane must edit the step 1 module after all. The API areas line still reads "step 4 adds soft goods", which is no step name (AD-23 b4) and points at an edit of the Humidity area.
- **Fix, paste-ready:**
  - AD-28 b3, replace its last sentence: "The warning's part holds the soft goods block as optional from step 1 on. The storm warning's module fills it from one engine function when the scan finds that function. The step `soft-goods` adds the function in a module that names its step, with its settings, its catalog entries and its expected answers, and edits no file of step 1."
  - "API areas and their owners", replace the line: "humidity (and its warning)    Humidity      step 1 contract story; task 3 fills it".

### Low

- **L-12. Verify M2 landed in part.** The fix asked that a repeated install lift the password rule first. The spine says so for a reload only. Closed by the last sentence of H-1's fix.
- **L-13. Verify M8 landed in part.** The Confirm row asks where the copied files land. It leaves out the second half: a container made again on the same volume. AD-17 b4's "loads nothing" is only safe if the screen's files and the Python packages are inside the durable folder. The addendum's section 3 has the full sentence. Fix: add "and a container made again on the same volume" to the row.
- **L-14. Verify M5 landed in part.** AD-24 b3 does not say which answer the "try again in a minute" page is built on (the upstream 403 on the viewer's paths, E-70). The Confirm row leaves out how long a unit stays after a session ends.
- **L-15. Consistency R-4 landed in the rules and not in the diagram.** "Install, then restore" still reads "Wait until every decision is listed". In step 1 there are only warnings. Fix: "every candidate".
- **L-16. Consistency C-1 left one row.** Deferred still says of the two restore intervals "They are settings". AD-12 b10 says they are configuration values and not `OcuSetting` records. Fix: "They are configuration values".

## 3. Fact numbers E-52 to E-73 cited by the spine

No citation fails. Each of these says what the sentence that cites it claims: E-52, E-53, E-54, E-55, E-57, E-58, E-59, E-61, E-62, E-63, E-64, E-65, E-67, E-68 and E-73. The spine does not cite E-56, E-60, E-66 or E-69 to E-72.

Two citations rest on a part of the fact that was not logged. Both are already in the Confirm table, so neither is a defect: E-59 for the capture started by the after-start command (the spike triggered a restore from inside IRIS), and E-57 for the volume's owner (from InterSystems' documentation).

One Low, in the addendum itself:

- **L-17. Section 5, row "The accounts the image ships".** It says that on the demo "each gets a long random password". AD-16 b9 leaves out the web gateway's account, and has to, because the gateway would lose its connection. Fix: "each, apart from the web gateway's, gets ...".

## 4. `upstream-changes.md`

### 4.1 Quotations checked against the PRD

Ten, and all ten match the PRD's text: section 3 "Reset", "Monday date" and "Channel"; FR-3; FR-10, third consequence; FR-37; SM-8; section 6.1 on custom data; section 7 on the minimum of 14; UJ-2's edge case with FR-30.

### 4.2 Rows that contradict the spine

- **The sign-in (S1), the sentence marked "(new)".** See M-1.
- **L-18. Section 11, questions.** The row says question 12 is answered by AD-16. AD-16 now answers 9, 10 and 15 only, because nothing tells visitors apart any more. Fix: "12: no longer needed (D-1)".
- **L-19. "Online demo against local install".** The row gives three differences as "the differences left". The same file names more: the "starting fresh" page against the failure notice (FR-34 row), the proxy's page when no license unit is free (S15 row), and what a new tab does (S1 row). Fix: add them, or drop the word "left".

### 4.3 Places the file does not list (a sample)

- **L-20. FR-38, "The online demo's passwords are not the defaults and are not in the repository".** The shared account's password is now served to anyone in `sign-in.json` (AD-14 b7, AD-16 b9), and the spine does not say where it comes from. Suggested row: "FR-38 | The demo's passwords are not the defaults and are not in the repository | The shared account's password is public by design and is made at install. The others are not the defaults and not in the repository | AD-16".
- **L-21. Section 4.9, description, on the image's accounts.** Public text takes its wording from the PRD (section 6.3). Suggested row: "Section 4.9, description | The image's accounts | The image ships empty. Public text follows the PRD's section 6.3 on the image's accounts | AD-8, AD-16".
- **L-22. FR-31, "counts errors over the last 24 hours".** The row's "Now reads" leaves the window out, and its "Becomes" does not say that it goes. AD-20 b6 counts since the latest restore. Fix: add "not over the last 24 hours" to the row. See L-7 for the spine's side.
- **L-23. A failed decision in the UX table.** The row "Opened decision (S11)" says only that it stays, marked as failed. The spine adds three things EXPERIENCE does not have: a second cause, the product (AD-7 b5, AD-27 b3); a failed state after a refused press (AD-9 b2); and, with M-5, no rows. EXPERIENCE's "Not done. Approve it again." has to go too.

## Counts

| Section | High | Medium | Low |
| --- | --- | --- | --- |
| 1. Contradictions inside the spine | 1 | 3 | 11 |
| 2. Findings that did not land | 0 | 3 | 5 |
| 3. Fact numbers | 0 | 0 | 1 |
| 4. `upstream-changes.md` | 0 | 0 | 6 |
| Total | 1 | 6 | 23 |

Section 4 counts M-1's upstream half under section 1.
