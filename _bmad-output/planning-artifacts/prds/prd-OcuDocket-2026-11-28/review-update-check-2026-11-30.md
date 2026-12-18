# Check of the PRD update of 2026-11-30

An independent check of the uncommitted edit to `prd.md` and `addendum.md`, which applied `upstream-changes.md` (architecture folder), section 1 and section 3.

**What was read.** Both edited files in full, and their diff. `upstream-changes.md`, `simplifications.md` and `ARCHITECTURE-SPINE.md` in full. Both rulings of the Contest Planner. The editor's `update-notes-2026-11-30.md`. The UX documents were searched, not read, to see how five points are worded there. Nothing under `irislib/` or `irissys/` was opened.

**Result.** No High finding. Five Medium findings and 18 Low findings. Every one of the 3 removals, the 67 rows and the "Build steps" subsection landed. The search for leftovers found none of the things the decisions removed. The Medium findings are all knock-on effects: a row landed as written, and a sentence elsewhere no longer fits it.

Grades: High means a builder or a reader of public text would be misled. Medium means two sentences of the PRD now disagree, or the PRD disagrees with the spine, in a way a test or a README sentence would meet. Low is the rest.

## 1. Landing

Nothing failed to land. Each row was checked at the place it names and wherever else the PRD speaks of the same thing.

Five rows landed as written and left a knock-on effect. Each is a finding below:

| Row | Knock-on | Finding |
| --- | --- | --- |
| Section 5, "Never looks frozen or broken" | "Try again" now stands beside FR-10's "cannot be approved again" | M-1 |
| FR-19 | The job's own figures and amount are no longer stated | M-2 |
| FR-10, third consequence | The glossary's "Settled" and "Decision list" have no room for a failed decision | M-3 |
| FR-37 | The one line "gives a time" while nothing is due | M-4 |
| FR-11, fourth consequence; FR-13, last consequence | The rule is written for a decision only | M-5 |

## 2. Leftovers

None. Both files were read in full and then searched for each item on the brief's list: Undo; the switch of the as-of date and working on either date; the assistant demonstration, a model key and a spending cap; build step 2b and the old step numbers 4, 5 and 6; a tablet held upright; a countdown, a warning before a reset, a visitor's reset and a reset offer; the online demo with no sign-in; a license unit for each signed-in session; "every figure" or "every number" that can be opened; selecting lots or shipments and confirming the pack-first list; a container for the MCP server; data loads and a 24-hour window in the health view; nine KPIs and the value on order for covered parts as a KPI; a control for light and dark; Windows through WSL 2 as supported; the reference figures as an independent check; a decision that returns or can be approved again; paging; an age shown as a length of time; the image's accounts called blocked; reuse of an existing MCP server.

Each remaining hit is one of three things: the new rule itself (for example FR-12, "there is no Undo"), a "Was" cell in section 12, or another meaning of the word (the guide's switch, "no model, no key").

Two rows of history still state an older rule as if it held in full. They are Low findings L-6 and L-7.

## 3. Against the public promises

No sentence in either file makes a promise from the "Was" column of section 3. The new statement under the table is in section 6.1, with its limit on public text.

One sentence is close to a "Was" promise and is Low finding L-17 (section 4.7's description).

## 4. Against the spine

Read against the spine: FR-1, FR-3, FR-7 to FR-12, FR-18 to FR-23, FR-27, FR-30, FR-31, FR-34 to FR-39, FR-41 to FR-44, FR-47, FR-48, sections 5, 6.1, 7 and 9, and the glossary.

The PRD and the spine disagree in three places: M-2 (the total of a job's list, AD-28), M-3 (a failed decision is not counted and a job can fail too, AD-19 and AD-27) and M-5 (once between resets holds for jobs and warnings too, AD-6 and AD-27). Two more are Low: L-1 (which presses make a reset due, AD-12) and L-2 (which humidity figures carry the stale mark, AD-20).

## 5. What the edit broke

- References: every FR, UJ, SM and section reference points to something that exists and says what the reference needs. No reference to FR-2, FR-45 or FR-46 is left, apart from the line at the top of section 4.
- Assumption tags: 18 tags in the text and 18 rows in the index, and they match.
- Counts: the bonus points add up to 29 and the minimum to 16. The KPIs are seven with build step 1 and eight with build step 2a. The MCP server has six tools. Section 12's first table has six rows and eight rows, as its lead says. The table of 2026-11-30 has 25 rows, and the owner's rows are the first four and the last.
- User journeys: UJ-1 to UJ-5 can all happen as written.
- The two files do not disagree with each other, apart from what M-2 names.
- Glossary: M-3. Terms without an entry: L-3 and L-4.
- A consequence that can no longer be met as written: M-4.

## 6. The new text itself

The added text is in the document's style: plain words, US spelling, short sentences. The exceptions are L-12 (one long sentence), L-13 and L-14 (sentences that read as planning notes or change notes), and L-3 and L-4 (terms with no entry). No added sentence states a mechanism that the decisions did not themselves fix.

## Medium findings

### M-1. "Try again" stands beside "cannot be approved again"

- **Place:** section 5, "Never looks frozen or broken", read with FR-10, third consequence.
- **Now:** "Anything that could not be loaded or done gets the same notice, the failure notice: plain words, and "Try again"." FR-10: "The decision stays on the decision list, marked as failed, until a reset. It cannot be approved again before then."
- **Defect:** an action that failed is something that "could not be done", so it gets a notice whose one button is "Try again", and the PRD does not say that the button only loads again. A reader takes it as a second Approve, which D-4 removed. The UX documents say it plainly ("It never repeats a press"); the PRD, which public text is written from, does not.
- **Replace the bullet with:**

  > - **Never looks frozen or broken.** Every wait longer than 1 second shows progress. Sam's screen never shows a raw error. Anything that could not be loaded or done gets the same notice, the failure notice: plain words, and "Try again". "Try again" loads again what the notice stands for. It never repeats an Approve, a Confirm, or a change to a setting (FR-10).

### M-2. The job "remove expired stock" no longer states its own figures or its amount

- **Place:** FR-19, first three consequences; FR-7, first consequence; `addendum.md`, section 3, "Remove expired stock".
- **Now:** FR-19 gives "8 lots, 5,091 units, $24,600.50" and then says that Confirm removes every listed lot except the packaging lot. FR-7 says of every list: "The total comes first, and the rows add up to it."
- **Defect:** Confirm now always removes 7 lots, and neither file states that figure. Read together, FR-7 and FR-19 make the list's total 8 lots and $24,600.50. The spine (AD-28) and the UX documents make it what Confirm acts on: 7 lots, 3,325 units, $19,302.50, with the packaging lot marked as left out and not in the total. That figure is also the job's amount at the large-amount question (FR-9), and no reference figure exists for it.
- **Replace FR-19's first three consequences with:**

  > - The job lists each lot of expired stock with its part, units, value, and expiry date. For the supplied dataset: 8 lots, 5,091 units, $24,600.50.
  > - A lot in the Packaging category is listed with an assumption note that packaging with an expiry date may be a data error. It is marked as left out, and Confirm does not remove it `[ASSUMPTION A-28]`.
  > - The job's figures, the total of its list (FR-7), and its amount state what Confirm removes: every listed lot except the packaging lot. For the supplied dataset: 7 lots, 3,325 units, $19,302.50.
  > - The action removes those lots. Afterward stock on hand and expired stock fall by the units removed. For the supplied dataset, expired stock falls from 5,091 units to 1,766.

- **Replace FR-7's first consequence with:**

  > - Each decision and each job has one list: the rows behind its main number (lots, sales order lines, purchase order lines, or shipments). The total comes first, and the rows add up to it. A row that a job's rule leaves out (FR-19) is marked as left out and is not in the total.

- **Replace the addendum's bullet with:**

  > - **Remove expired stock (FR-19).** The lots in section 1.1. The Gift Basket & Wrap Set lot of 1,766 ($5,298) is packaging with an expiry date, which may be a data error worth asking about. Confirm leaves that lot in place and removes the others. As of December 11 that is 7 lots, 3,325 units, $19,302.50, which is the job's figure and its amount. As of December 14 it is 9 lots, 5,925 units, $29,222.50.

  The December 11 figures are the ones the UX documents already use. The December 14 figures were worked here by taking the packaging lot from section 1.1's totals, so a test must establish them.

### M-3. The glossary has no room for a failed decision, and a job that fails is not covered

- **Place:** section 3, "Decision list" and "Settled"; FR-10, third consequence; FR-41, first consequence.
- **Now:** "**Decision list** — the open decisions, in order." "**Settled** — said of a decision once an option is approved (FR-12)." FR-10: "The decision stays on the decision list, marked as failed, until a reset."
- **Defect:** by the glossary, a decision whose Approve failed is settled, because an option was approved, and FR-12 says a settled decision is not on the decision list. FR-10 says it stays there. By the glossary the decision list also holds open decisions only. Nothing says whether a failed decision counts in "the number of open decisions" (FR-3): the spine and the UX documents say it does not. FR-10 names only a decision, and the spine also marks a job as failed (AD-19, AD-27).
- **Replace the two glossary entries, and add one after "Settled":**

  > - **Decision list** — the open decisions, in order. A failed decision stays in its place on it until a reset (FR-10).
  > - **Settled** — said of a decision once an option is approved and its action has been applied (FR-12).
  > - **Failed** — said of a decision or a job whose action failed (FR-10). It is not open and not settled. It stays where it was, marked as failed, until a reset.

- **Replace FR-10's third consequence with:**

  > - If the action fails, Sam's screen says so in plain words, and the decision log records the failure. The decision stays on the decision list, marked as failed, until a reset. It cannot be approved again before then, and it is not counted among the open decisions. A job whose action fails stays in the strip in the same way, and cannot be confirmed again before a reset.

- **In FR-41's first consequence,** read "one decision with its options (open, settled, or failed)".

### M-4. FR-37's one line "gives a time" while nothing is due

- **Place:** FR-37, third consequence.
- **Now:** "One line on Sam's screen says when the decision list starts fresh. It gives a time and is not a countdown. On a local install no reset is ever due, and the line does not show."
- **Defect:** the consequence before it says that no reset is due while nothing has changed. That is the state of a fresh online demo, which is what a juror sees first, and then the line has no time to give. FR-41 already covers it ("or that nothing is due"), and the UX documents show "Not due". As written the consequence cannot be met on a fresh list.
- **Replace the consequence with:**

  > - One line on Sam's screen says when the decision list starts fresh. Once a change has made a reset due, the line gives its time, and it is not a countdown. Until then it says that nothing is due. On a local install no reset is ever due, and the line does not show.

### M-5. "Raised once between resets" is written for a decision only

- **Place:** FR-11, fifth consequence; FR-22, first and last consequences.
- **Now:** FR-11: "A decision that has left, and whose condition returns, does not come back before a reset. Each decision is raised once between resets." FR-22: "There is one storm warning for each humid period that starts within 48 hours of the time of the weather forecast", and a storm warning "leaves the strip when its humid period has passed or the weather forecast no longer holds it."
- **Defect:** the spine applies the rule to every decision, job and warning (AD-6, AD-27), and the PRD's own question 7 says "Each is raised once between resets" of all three. FR-11 says it of a decision only. So FR-22 reads as if a humid period that drops out of the weather forecast and comes back gets its storm warning back. By AD-27 it does not, where the period has the same source and start. The case is narrow, but on a local install nothing resets by itself, so the warning stays away.
- **Replace FR-11's fifth consequence with:**

  > - A decision, job, or warning that has left, and whose condition returns, does not come back before a reset. Each is raised once between resets.

- **Replace FR-22's last consequence with:**

  > - A storm warning from the weather source leaves the strip when its humid period has passed or the weather forecast no longer holds it. If a later weather forecast holds a humid period with the same start again, its storm warning does not come back before a reset (FR-11). A humid period with another start is a new storm warning. A storm warning from the recorded sample does not leave the strip, and it is there again after a reset (FR-30).

- **For a ruling:** if a storm warning that stays away is not wanted, this goes to the architect as a question on AD-27, and the PRD keeps its present words.

## Low findings

| | Place | Defect | Fix |
| --- | --- | --- | --- |
| L-1 | FR-37, first consequence: "A change is an Approve, a Confirm, or a change to the minimum days in the settings." | The spine counts a press that was applied or that failed, and not one that was refused (AD-12). The PRD says neither. A decision that failed stays "until a reset", so the reader needs to know that the failure makes a reset due. | "A change is an Approve, a Confirm, or a change to the minimum days in the settings, whether its action succeeded or failed. One that is refused (FR-11) is not a change." |
| L-2 | FR-30, second consequence: "the humidity figures are marked as stale" | It marks every humidity figure, also those from the recorded sample, which are labeled as recorded. The spine and the UX documents mark the live reading only. | "When the last good reading from the weather source is 3 hours old or more, the figures from the weather source are marked as stale `[ASSUMPTION A-36]`." |
| L-3 | FR-7, FR-23, FR-41, section 6.3, A-35: "main number" | FR-7's main consequence and a fixed public wording rest on a term with no entry. The spine leaves the choice to each kind (AD-28). | Add to the glossary, under "Decisions": "**Main number** — the one figure of a decision or a job whose rows Sam can open (FR-7). Each kind has one. For a job it is what Confirm acts on." |
| L-4 | FR-31 and section 6.1: "the weather service of the product's production", "the production's queue". FR-41: "the versioned path". Section 5: "the failure notice" | Terms the glossary does not have. "Failure notice" is defined where it is first used; the others are not. | Add under "The platform": "**Production** — the product's running set of integration items. The **weather service** is the item OcuDocket adds to it to fetch the weather feed (FR-26)." In FR-41 read "beside the paths of OcuDocket's own calls" for "beside the versioned path of OcuDocket's REST API". |
| L-5 | FR-1 | FR-2's consequence "Sam's screen carries an assumption note that the dataset cannot know what arrived after the snapshot date" went with FR-2 (the editor's choice 5). An install set to a later date still exists (FR-1), and question 3 may move the default date. No decision removed the note. The spine and the UX documents do not have it either. | A ruling. If it stays: add to FR-1 "Where the as-of date is later than the snapshot date, Sam's screen carries an assumption note that the dataset cannot know what arrived or shipped after the snapshot date." If it goes: add it to `simplifications.md` as given up. |
| L-6 | Section 12, table of the UX work, "The decision the demo script opens"; `addendum.md`, section 5.5, same row | Still "stop buying, whichever build steps are complete". FR-47 now names the first open item in a fixed order. | "The decision the guide names: "stop buying" while it is open, whichever build steps are complete." |
| L-7 | Section 12, lead of the fourth table: "Those deferred are in section 11, questions 16 to 18." | Questions 17 and 18 are now answered by the architecture. | "Those deferred then are questions 16 to 18 of section 11. The architecture has since answered 17 and 18." |
| L-8 | Section 12, the table of 2026-11-30 | No row for four things decided that day: the sign-in holds for one tab (FR-3), the daily fresh install of the online demo (FR-37), the third channel (section 3), and the one-line notice in the first view (FR-3). The tags A-39 and A-40 are retired with no trace, where the six other retired tags are named. | Add the four rows. In "Where a model appears" read "A-17 and A-39", and in "The as-of date" read "A-2 and A-40". |
| L-9 | `addendum.md`, section 6, the lists headed "review of 2026-11-28", "UX work of 2026-11-28" and "review ... of 2026-11-29" | Most of the notes under those dates now state decisions of 2026-11-30: for example resets, Windows, one mode of sign-in, light and dark, and signing out. The PRD avoided this in section 12 with a table of its own. | Add one line under the heading of section 6: "Where a note states a decision of 2026-11-30, the PRD's section 12 has its date and what it replaced." |
| L-10 | FR-47, last consequence: "On a local install, where no reset is ever due, that line names the reset command (FR-34)." | An install from the IPM package has no reset command (FR-35). | Add: "On an install from the IPM package the line says that there is no reset (FR-35)." This touches the UX documents too. |
| L-11 | Section 9, table, row `0`, "Requirements" | Section 4.12 puts FR-41's sign-in in build step 0. The row does not name FR-41. | "FR-1, FR-3, FR-32, FR-34, FR-35, and FR-41 for the sign-in" |
| L-12 | FR-47, fourth consequence, the sentence that starts "The order is" | One sentence of 44 words with four semicolons. | "The order is: "stop buying" (FR-14). Then "short today", "order short parts", and "move suppliers", once build step 3 brings them. Then the job "remove expired stock". Then the job "chase overdue shipments". The shipping rule is last, because its recommended option changes nothing." |
| L-13 | FR-39, last consequence: "No work on this requirement starts before the bonus is defined (SM-C3)." | A planning rule under "Consequences (testable)". Section 9's table and SM-C3 already state it. | Move it into FR-39's lead, or remove it. |
| L-14 | FR-14 "No KPI shows it (FR-27)."; FR-27 "The value on order for covered parts is not a KPI"; FR-44 "and there is no container for it" | They make sense only to a reader who knows the earlier text. | Keep one, in FR-27. In FR-14 end at "$415,894.50 and $72,437.00." In FR-44 end at "The install does not start it." |
| L-15 | Section 3, "Demo script": "through one decision"; FR-36: "approve it" | FR-47 lets the named item be a job. | "**Demo script** — Part 1 of the guide: the four steps that take a person through one decision, or one job where no decision is open (FR-36, FR-47)." |
| L-16 | FR-25; FR-48, "It gives the call's address to copy"; section 7 | Every call now needs a sign-in, also on the online demo (FR-41). The copied address alone is refused, and nothing says that the README's example carries the account. | Add to FR-25: "The call needs a sign-in, like every call (FR-41). The README's example carries the account, so it runs as one command." |
| L-17 | Section 4.7, description: "Each has a task check on Sam's screen (FR-48)." | It leaves out "with the guide on", which the public promise now carries. | "With the guide on, each has a task check on Sam's screen (FR-48)." |
| L-18 | `update-notes-2026-11-30.md`, section 8 | Four of its six points are no longer "left as it is": the PRD now has the 401 exception (FR-41), the sign-in for one tab (FR-3), the one-line notice in the first view (FR-3), and the API in "Approve" (section 3). | Bring the notes into line, or strike the four points. |

## Not reported

- The five points the brief names as known and accepted.
- Section 1's "numbers that can be checked". The Contest Planner's rulings use the same words for the entry's point, and the sentence does not say "every".
- FR-22's "stays until a reset" for the recorded sample's storm warning stood before the edit. M-5's replacement corrects it in passing.
- The dates table has no date for `health-view`. Its target is in section 9's table and in section 9.2, and the dates are cut again when the epics are sized.
