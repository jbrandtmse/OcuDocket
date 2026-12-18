# Notes on the update of DESIGN.md, 2026-11-30

What was done to `DESIGN.md` to apply `architecture-OcuDocket-2026-11-29/upstream-changes.md`, section 2, and what the next reader has to know. Only `DESIGN.md` and this file were written. Nothing was committed.

This file has two parts. Part 1 is the first update, written while `EXPERIENCE.md` was still the version of 2026-11-29. Part 2, at the end, is the reconciliation with the updated `EXPERIENCE.md`. Where the two parts differ, part 2 holds: it withdraws the Monday date's note, puts the marker on a job as well, names the pills, and gives the final list of values to measure again.

# Part 1. The first update

## What was read

- `DESIGN.md` in full, before any edit.
- `upstream-changes.md` and `simplifications.md` in full; in `ARCHITECTURE-SPINE.md`, AD-14 to AD-20, AD-22, AD-24, AD-27, AD-28, the conventions and the stack.
- The two rulings files in `contests/contest-50/reviews/`.
- `EXPERIENCE.md` as it stood during the edit: still the version of 2026-11-29 (1,207 lines). Its update had not landed, so no name or wording in `DESIGN.md` could be checked against the new `EXPERIENCE.md`.
- The mockups and `mockups/ocudocket.css`, read only, to say where they now differ.

## Checks run at the end

- The front matter parses with PyYAML: 52 colors, 10 type tokens, 5 radii, 38 spacing tokens, 61 component entries. `status` is untouched; `updated` is 2026-11-30.
- No token value changed. No token was added or removed.
- Every `{group.name}` reference in the front matter and in the body resolves.
- Every component named in the body has an entry, and every entry is named in the body.
- Every key named in the body in backticks exists in an entry.
- All 20 links to headings inside the file resolve. Every relative file link resolves.
- The body's sections are in the fixed order.
- A sweep for the removed things (upright, 768, undo, countdown, theme, manifest, checkbox, underline, older, 25, and the rest of the brief's list) leaves hits only where they are meant: the table of what the mockups still draw, "1024 by 768", "older than" for the record mock, and the mockup section "7 (the guide hidden)".

## Components

### Removed, from the front matter and the body

| Name | Why |
| --- | --- |
| `theme-control` | S-16. The icons `monitor`, `sun` and `moon` went with it |
| `date-switch` | D-3 |
| `guide-strip-pinned` | S-3 |
| `assistant-link` | S-8 |
| `log-entry-undone` | S-5 |
| `banner-busy` | Its one use was the banner during a reset. D-1 and AD-24 replace that with the proxy's page on the demo and the failure notice on a local install. A judgment call: no row names the busy tone |

### Changed

| Name | What changed |
| --- | --- |
| `app-header` | Right side is now: the guide switch, a divider, `demo-reset-info` on the online demo, "Sign out" on every install. No date link and no color mode control. A readout is said to be text, not a control. Mockup cell no longer cites the upright section |
| `demo-reset-info` | Kept under its name. Now one readout in the header of the online demo: a label over the clock time, text only, no icon, no color change. Words stand in the time's place while nothing is due. Does not show on a local install. Keys `reason` and `soon` removed. The reset offer and its refusal are gone |
| `banner` | One line at 1024. Two tones, neutral and warning. The restore notice is a neutral banner. "Or soon will" dropped from the warning tone's meaning |
| `guide-strip` | Introduction line "two lines at 1024" only. Mockup cell no longer cites the upright section |
| `guide-strip-finish` | No three items and no "look for" lines. One paragraph of the finish's sentences, the last of them the fixed sentence that points to "Other views". Keys `moreGap`, `moreColumns`, `moreColumnGap`, `lookFor` removed; `summaryGap` kept |
| The "Next step" marker (`status-pill-guide`) | One placement: on the decision the guide names, before its title. The four other placements are gone, with their measured fits |
| `decision-count` | The Monday date's note is for an install set to that date. The highlight is for the reader's own action |
| `decision-row` | New state, Failed: a warning pill with its triangle before the title. No new key |
| `decision-detail` | Fact rows: the figure in `body-strong` before its sentence, no bold inside the sentence. Read-only has no `figure-link` and no rows. New state, Failed: the read-only look, no chosen option, a warning `result-notice` under the title, no rows |
| `option-block` | Text unchanged. Mockup cell no longer cites 1a and the upright section |
| `assumption-note` | No dotted underline. Keys `affectsUnderline`, `affectsUnderlineWidth`, `affectsUnderlineOffset` removed |
| `figure-rows` | No checkbox and no control for more rows: six `checkbox*` keys removed. Every row shows. A row a job's Confirm leaves out is told apart by its note and its words. A share shows its two counts beside it. The week-by-week table is that of "order short parts" |
| `large-amount-step` | A native dialog over a backdrop of `scrim`. Opens from Approve and Confirm only. "Or the change" removed from what it names |
| `progress-line` | Text unchanged. Mockup cell no longer cites Tasks 5a |
| `result-notice` | Sentence in one weight. The failure notice is defined here: warning tone, "Try again" as a `button-secondary` under the sentence, not held to one line. Placement rules rewritten: a failed Approve or Confirm does not get its button back. Rows for Undo and for task check 3 "being raised" removed from the placement table |
| `job-row` | No selection sentence, no "nothing selected" state. Keys `selection`, `hint`, `hintGap` removed. New states: Confirmed (success pill in Confirm's place), Failed (warning pill in Confirm's place, no `figure-link`, does not open). The pack-first list has no Confirm and nothing in its place |
| `warning-row` | Sentence in one weight. Mockup cell no longer cites the upright section |
| `kpi-tile` | The on-time tile always lists six suppliers and has no setting line. Grid holds seven tiles with step `1` and eight with step `2a`. New state line, Stale, for the humidity reading. Highlight is for the reader's own action |
| `task-way` | Shows while the guide is on |
| `view-entry` | Sits one section gap below "what stands above". An entry that opens a new browser tab carries `external-link` in the chevron's place |
| `task-check` | One form, shown while the guide is on. Second answer column is the figure now. The three marks are given by meaning and tone, not by quoted words. The changed mark takes no warning color and no triangle. "Guide hidden" removed. The words beside the dashboard link are "any words", muted |
| `decision-log` | Every entry shows. No control for older entries |
| `log-entry` | Two columns. Keys `actionColumn` and `undo` removed. One pill, the result. No Undo, no "undone", no "Your choice" |
| `pack-list` | Every row shows. The stacked fallback is described in the entry, because the table it pointed to is gone |
| `health-view` | One row, for the weather service: since when it counts, total attempts, total errors, one count for each type of error. No share, no length of time, no "stale" pill. An empty-state line when there is no error or no attempt yet. Keys unchanged |
| `status-pill` | Tone table: "undone", "Your choice" and "the date in force" removed. Added: a decision or a job marked as failed (warning); the three task-check marks by meaning |
| `button-primary` | Mockup cell cites Tasks 1 in place of the pinned line |
| `button-secondary` | The action tone is for Confirm only |
| `figure-link` | `assistant-link` removed from the list of links that use the style |
| `sign-in` | The first thing shown on every install. On the online demo also "Enter the demo", a large `button-primary`, first under the title; the fields' own button is then a large `button-secondary`. "Every place in use" removed |

### Added

None. Everything new is covered by an existing component.

### Unchanged

`guide-step`, `deadline-group`, `todo-strip`, `kpi-definition`, `settings-panel`, `back-link`.

## Other edits, by section

- **Front matter.** `updated`. The component entries listed above. No token touched.
- **Top of the document.** New paragraph "What is built from this document" (S-20, stated once). Marks table: "(owner)" widened to D-1 to D-4; "(Contest Planner)", "AD-18" and "Has to be measured again" added; "PRD change 2" and the upright layout removed; "at 768" removed; the build states given in the spine's step names; the as-of date set at install.
- **The mockups.** A sentence that the mockups and the stylesheet are of 2026-11-29. "Superseded here" is now a table of 15 rows: 12 new, and the 3 that were there.
- **Brand & Style.** Home-screen icons: no manifest, `icon-192.png` and `icon-512.png` not used by the screen. Color modes follow the device. UI system is Angular with the CDK. New bullet, Native controls. Icons list.
- **Colors.** "Checkbox" removed from one contrast row. No value changed.
- **Typography.** New rule, "A sentence has one weight". Sizes in rem, 200% by hand. "Nothing else is underlined". The two "PRD change" marks became "PRD §5".
- **Layout & Spacing.** Regions list. The first view rule with its three conditions. Grids for `log-entry` and the KPI grid. "One layout", "Laptop" and "Narrower than 1024". The upright section removed. "Measured at 1024" rewritten.
- **Elevation & Depth, Shapes.** The pinned line, the theme menu, checkboxes and the date blocks removed. Focus: every control is native and shows the ring.
- **Do's and Don'ts.** Four rows added: a banner on one line; a sentence in one weight; the changed mark in the neutral tone; one layout.
- **Open items.** Gaps 1 rewritten as a list; Gaps 2 gains one sentence; Gaps 3 is new (the proxy's pages). "For the architecture" 1 to 5 answered. "Changes this document asks of the PRD" is one sentence.

## Measured values

### Have to be measured again (all under Layout & Spacing, "Measured at 1024", unless said)

1. The first view with a one-line banner showing, in the full plan and in the must-ship state.
2. The first view on an install set to the Monday date, with the note under the count and a one-line banner.
3. The height of the guide's finish state. Was 291, and 20 taller than the strip at step 1. Also said in the parts table of `guide-strip`.
4. The width of `app-header` at 1024, on the online demo and on a local install. Was 7 px free, and 19 px free with tight gaps on the Monday date.
5. Dates with the year and dollars with cents in `{spacing.deadline-column}` and `{spacing.money-column}` of a `decision-row`, and the deadline in `decision-detail`. If the first decision's deadline takes a second line, the 93 and the 561 no longer hold.
6. The longest "Next" line without a button (was 394) and beside a button (was 327).
7. The room for a one-line banner's sentence beside its icon and its button.

### Kept

64, 271 and 245, 24, 60, 1, 48, 93, 561 and 207; 59, 48, 121, 696 and 72; a one-line banner at 51, or 69 with a button; the Monday date's note at 86 and its overrun of 14; 834 of 898; 423 of 458; 393 px of room beside a button; row one at 74; the marker's 106 of 458, 411, 121 and 93.

### Removed with the thing they measured

The upright header at 122; the folded guide strip at 207 and 181; the upright budget, 615 and 409; the upright first row at 153; a two-line banner at 77 and its overrun of 5; the tallest banner and the note together, 163; the marker above Approve, 36; the marker on a way in, 393 of 407.

### What the kept figures imply, not written into DESIGN.md as measured

- Must-ship with a one-line banner: 696 + 51 = 747, or 696 + 69 = 765 with a button, against 768. That leaves 3 px when the restore notice has "Close".
- Must-ship on the Monday date: the note (86) and a one-line banner (51) need 137 against a spare of 72. The first view rule would fail there.
- Header on the demo: the old row had 7 px free with the theme button (44 + a gap of 20). "Sign out" is about 72 px plus a gap. With a reset readout as wide as the old one, the row fits only with tight gaps, by a few pixels. This is an estimate from glyph widths, not a measurement.
- "Today, Friday, December 11, 2026" in `body-strong` is about 300 px by estimate, against a deadline column of 264. The first row of the full plan would then take a second line.

## Where the mockups and the stylesheet now differ

### The stylesheet, `mockups/ocudocket.css`

| Lines | Rule | DESIGN.md now |
| --- | --- | --- |
| 28 | Comment listing `theme-control`, `date-switch` | Both gone |
| 75 to 171, 418 to 425 | `[data-theme]` as a way to force a mode | The device decides. The mockups still need it to draw dark frames |
| 299 | `.affects`, a dotted underline | No dotted underline |
| 445 to 448, 830 to 837 | `.date-switch*` | Gone |
| 450 to 458 | `.demo-reset-info.is-soon`, `.is-offer`, `.is-refused`, `__reason` | One plain readout |
| 460 to 471 | `.theme-control*` | Gone |
| 478 | `.banner.is-busy` | No busy tone |
| 494, 500 to 503 | `.guide-strip__step-count`, `.guide-strip.is-pinned` | No pinned line |
| 505 to 512 | `.guide-strip__more*`, `__look-for` | One paragraph, no items |
| 629 to 641 | `.figure-rows__checkbox`, `.is-selected`, `.figure-rows__more` | No checkbox, no control for more rows |
| 645 to 647 | `.large-amount-step` as a fixed box that paints the scrim | A native dialog with a backdrop of `scrim` |
| 696 to 703 | `.job-row__selection`, `.job-row__hint` | Gone |
| 755 to 756 | `.assistant-link` | Gone |
| 780 | `.decision-log__more` | Gone |
| 783 to 795 | `.log-entry` on three columns, `__action`, `.is-undone` | Two columns, no Undo |
| 824 to 828 | `.health-view` commented as one row per data feed | One row, the weather service |
| 844 to 859 | `.sign-in` with one submit button | A second button on the online demo |
| About 893 to 1015, and 1019 to 1143 | The upright rules, once under `:is(.is-upright, …)` and once under `@media (max-width:1023px)` | No second layout |

The stylesheet has no rule yet for: a failed decision or job, the line shown under 1024, a `view-entry` with `external-link`, "Enter the demo".

### The mockups

Listed in DESIGN.md, in the table under "Superseded here". In short: every header (date link, countdown readout, color mode button); the four upright sections (Home 5, Decision 8, Tasks 7, To do 10); the pinned line (Home 4); "More to try" (Tasks 4, 6, 8); the marker outside the decision list (Decision 1, 1a, 4; Tasks 2); dotted underlines and bold figures in sentences (most sections); checkboxes, selection and "nothing selected" (To do 1 to 5); Confirm on the pack-first list (To do 1, 5a); Undo, "undone", "Your choice" (Decision 6, 6a; To do 7c); the large-amount step for a Settings change (To do 7a); nine tiles, the changed tile being the one that is gone, and the on-time tile with two suppliers (Home 2, 4, 7; Decision 5); the assistant link (Home 2, 4, 7; Tasks 6); the four tasks with the guide hidden (Home 7); "At the last reset" as an answer column (Tasks 1 to 5, 7, 8); task check 3 "being raised" (Tasks 5a); data feeds with a data load and 24 hours (To do 8); the reset banners, the busy banner and two-line banners (To do 9).

`mockups/STYLESHEET.md` and the captions inside the mockups describe the same things and were not checked line by line.

## Judgment calls

1. `demo-reset-info` keeps its name and becomes a readout, a label over the time, not one run of text. A single line in `body` would be about 300 px wide and would not fit the header's one row at 1024.
2. `banner-busy` is removed; `banner-warning` is kept, although no banner in the rows is known to use it.
3. The failure notice is a `result-notice` in the warning tone with "Try again" under its sentence. It is not a banner and is not held to one line.
4. A failed decision: a warning pill before the title in the list; opened, the read-only look with a warning `result-notice` and no rows.
5. A failed job: a warning pill in Confirm's place; no `figure-link`; it does not open.
6. A confirmed job: a success pill in Confirm's place. This reuses the look the pack-first list had after its Confirm.
7. The pack-first list: no Confirm, and nothing in its place.
8. The "Next step" marker shows on the named decision only, as S-3 says. Nothing is said for a named job.
9. A figure that stands out is set in `body-strong` before its sentence.
10. The task-check marks are given by meaning and tone. Their words are left to `EXPERIENCE.md`.
11. `health-view` loses the "stale" pill, and `kpi-tile` gains a Stale line for the humidity reading (AD-20).
12. A `view-entry` that opens a new tab carries `external-link` in the chevron's place. This is for the dashboards' entry.
13. On the demo's `sign-in`, "Enter the demo" is the one filled button, and the fields' button is outlined.
14. `log-entry` drops to two columns, because the third held only Undo.
15. The Monday date's note under the count stays, for an install set to that date. No row removes it, although FR-2 goes.
16. The line shown under 1024 is a muted `body` sentence above `decision-count`. `wrappedPaddingBottom` stays for the wrapped header.
17. The full plan is defined by the step names `0`, `1`, `2a`, `health-view`, `3`, `soft-goods`.
18. The KPI grid: seven tiles with step `1`, eight with step `2a`. From PRD FR-27 less the tile that went.
19. `icon-192.png` and `icon-512.png` are marked as not used by the screen.
20. Gaps 3 is added for the proxy's pages. DESIGN.md gives them no look.
21. The marks "PRD change n" are replaced by "PRD FR-3" and "PRD §5", because the list they pointed to is now one sentence.
22. The measured figures for the first view are kept and labeled "with no banner showing". The sums with a banner are in these notes only.
23. Four rows are added to Do's and Don'ts.
24. The heading "Views, laptop width, long text and empty states" keeps its words, so its anchor does not move.

## Findings

### upstream-changes.md against what DESIGN.md said

- The DESIGN row says "No web app manifest". DESIGN.md never had one: it asked the architecture whether one is used. What went is the question and the sentence on the icons' purpose.
- The DESIGN row names the dotted underline only for S-6. DESIGN.md also set "figures at weight 600" inside sentences in five entries (`decision-detail`, `result-notice`, `warning-row`, `guide-strip-finish`, `task-check`). They were removed under the same ruling.
- The row "Upright tablet layout" says one line tells what the screen is made for. DESIGN.md had no such line at any width; it was in `EXPERIENCE.md` for windows under 768.
- The row "Rows and the pack list (S22, S23)": in `EXPERIENCE.md` S22 is the KPI definition, and the rows behind a figure are S20 and S21.
- No row names these, and DESIGN.md drew them: the busy banner; the reset offer inside `demo-reset-info`; the "date in force" pill; `icon-192.png` and `icon-512.png` as home-screen icons; the "stale" pill in the health view.

### DESIGN.md against the spine, with no row

- AD-15 makes every date show its year and every dollar amount its cents. No row says that this changes the widths the first view budget rests on.
- AD-27 lets a warning be marked as failed. DESIGN.md draws a failed decision and a failed job only.
- AD-16 keeps "Sign out" on the demo. With it, the header's one row at 1024 is in doubt, and the first view budget counts the header at 64.
- P-3's rule and an install set to the Monday date do not fit together in the must-ship state, by the kept figures.
- AD-24's pages from the proxy have no look anywhere.
- No AD names the rebuild of `favicon.ico` or the preload of Montserrat Bold. Both stay in DESIGN.md.
- AD-16: if the test of the shared sign-in fails, the line beside the dashboard link gives an account's name and password on the demo. DESIGN.md says only that words beside the link are muted.

# Part 2. Reconciliation with the updated EXPERIENCE.md

Done after `EXPERIENCE.md` was updated (1,149 lines, `updated: 2026-11-30`). Read first: its component tables, its `status-pill` row, State Patterns, "Online Demo and Local Install", the guide, the formats table, and the other agent's notes in `.working/update-notes-experience-2026-11-30.md`. `EXPERIENCE.md` was still being edited during this pass (the banner for stopped changes, the sign-in's two buttons and the clock time form arrived while it ran), and the final cross-check was run against the file as it then stood.

## The nine points

1. **The Monday date.** Removed from `DESIGN.md`: the state in `decision-count`, the key `noteGap` of `decision-count`, the row for the note in "What spends the spare" (86, and its overrun of 14), the term in the marks table (now "The snapshot date" only) and the entry in Gaps 1. No "Monday date" is left in the file.
2. **The "Next step" marker.** One place: before the title of the item the guide names, on its row on the home view. A small table gives both rows: on a `decision-row` at the start of line one (the measured fit is kept), on a `job-row` in the title's column after the kind pill (not measured, not drawn). `decision-row` and `job-row` each have a line "With the marker". The superseded table and Gaps 1 say the same.
3. **`status-pill`.** The tone table names exactly the 20 words of `EXPERIENCE.md`'s row. Neutral: Job, List, Cautious option, Leave as is, Changed, Left out, recorded, "Changed since the last reset". Recommended: Recommended option. Success: Done, Chosen, chased, confirmed, "Matches the README". Warning: Warning, Not done, Failed, stale, "Differs from the README". Guide: Next step. Every pill named elsewhere in the file now carries one of these words.
4. **`sign-in`.** Both cases are stated. On a local install "Sign in" is the one `button-primary`, with one muted line under it about the account. On the online demo "Enter the demo" stands above the fields as the one `button-primary`, with one muted line under it, and "Sign in" is a `button-secondary`.
5. **`warning-row`.** New state, Failed (AD-27): the "Failed" pill with its triangle, and one `body` sentence under the title. The pill stands in the first column under the row's other pills, because a warning has no Confirm whose place it could take. The row's entry now also names the "recorded" pill, which the mockup draws in that column.
6. **Clock times.** New rule in Typography: one form, the date, then the time and the zone, about 40 characters, on a line of its own or wrapping; the one exception is the time the list starts fresh, in `demo-reset-info` and in the guide's "Next" line. Entries that hold a clock time say how it stands: `log-entry` (first column, more than one line), `decision-detail` read-only (a label with its date and time after the muted line), `task-check` (a label with its date and time on a line of its own), `health-view` (the readings wrap), `kpi-tile` (wraps in a tile one column wide, and the row grows), `warning-row` (two fields). `demo-reset-info` says it is the one time with no date. No measured value rested on a time shown alone except the header's, and that time still stands alone.
7. **`banner-warning`.** Its one case is stated (AD-11): an action could not be put back, so no change is accepted until a reset. The banner shows on every install, has no button and stays until the reset. The state "Changes stopped" has a line in `decision-detail`, `option-block`, `job-row` and `settings-panel`. The lead word of the warning tone is now "where the message has one".
8. **The proxy's pages.** A paragraph marked "(working default)" at the end of "Marks, controls and sign-in": four plain static pages, one column as wide as `sign-in`'s, centered on `canvas`, the mark and wordmark as the header draws them, one heading in `display`, one or two sentences in `body`, light or dark by the device. No new component. Two additions beyond the brief: a page that needs a field or a button takes `sign-in`'s field and a large `button-primary`; the proxy holds its own copies of the mark and font files. Gaps 3 now points there. "(working default)" is a new row in the marks table.
9. **Names.** See the next section.

## Other changes made to agree with EXPERIENCE.md

- `kpi-tile`: the state "Updating" is removed (the other agent's notes say it is gone, by AD-4 and AD-5). "Stale" is renamed to the state's own label, "Humidity, a reading 3 hours old or older", and "Humidity, no live reading yet" is added with its "recorded" pill.
- `decision-row`: the failed state carries the label "A failed decision".
- `decision-detail`, Failed: the "Failed" pill followed by one `body` sentence under the title. Part 1 drew a warning `result-notice` there. `EXPERIENCE.md` has "one sentence under its title", and "Failed" is a pill word, not a lead word of a notice.
- `job-row`: "Left out by rule" is a muted sentence at the start of the action line, with a new key `leftOut`. The failed job has one sentence in the `figure-link`'s place. The pack-first list carries the "List" pill.
- `figure-rows`: a row that is left out carries the "Left out" pill in its first cell. The week-by-week table is a second block.
- `result-notice`: a lead word "where the notice has one". The failure notice has none, and it stands at the top of the main column when the first load fails or OcuDocket cannot be reached. After a refused Approve the notice stands above `decision-count`.
- `guide-strip`: the line shown when nothing is open may wrap like step 1's, and on the demo it ends in a label and a time. The finish paragraph also holds the count of task checks, and "approved or confirmed".
- `view-entry`: the entry is named "Dashboards"; its words about the new tab follow the name, muted. The `external-link` icon stays in the chevron's place.
- `health-view`: "weather feed", with the feed's name.
- `sign-in`: state labels "Sign-in, online demo" and "The session ended (local install)".
- `decision-detail`: "a fact with both a note and a link", singular.
- The superseded table gained two rows: clock times, and dates without a year with whole-dollar amounts.
- Do's and Don'ts: the guide strip row allows two lines for step 1's line and for the line shown when nothing is open.

## Names in one document only

Components: none. Both documents name the same 34 components. `EXPERIENCE.md` names none of the removed keys `guide-strip-pinned`, `log-entry-undone`, `banner-busy`, and it names `banner-warning`, which `DESIGN.md` has.

States and labels:

| Name | Where | Note |
| --- | --- | --- |
| "With the marker" on a `job-row` | DESIGN only | `EXPERIENCE.md` puts the marker on a `job-row` in its guide section, but the row's own states are "closed; open" |
| "loading" of a `kpi-tile` | EXPERIENCE only | An own state with no look in `DESIGN.md`. The general rule for a wait covers it |
| "Cannot be used" of `button-primary` and `button-secondary` | DESIGN only | `EXPERIENCE.md` calls it "unavailable" for `button-primary`, and gives `button-secondary` no such state |
| "Hover", "Hover and press" | DESIGN only | `EXPERIENCE.md` lists "focused" and "pressed" and no hover state |
| A lead word of `banner-warning` | DESIGN only | The one message of the warning banner has no lead word |
| "On a local install" as a label in `sign-in` | DESIGN only | A plain label for the case, not a state name. `EXPERIENCE.md`'s state is "Sign-in, empty" |
| "Opened in place" of a `job-row` | DESIGN only | `EXPERIENCE.md`'s own state is "open" |

Looks that only one side states:

- `EXPERIENCE.md` gives "Dashboards" the words "Opens in a new tab." and no icon. `DESIGN.md` adds the `external-link` icon in the chevron's place.
- `EXPERIENCE.md` shows the line "Times are in your time zone ({zone})." above the decision log. `DESIGN.md` gives it no look, as before.

## Final list: values that have to be measured again

All under Layout & Spacing, "Measured at 1024", unless said.

1. The first view with a one-line banner showing, in the full plan and in the must-ship state.
2. The width of `app-header` at 1024, on the online demo and on a local install, with "Sign out" and `demo-reset-info` in the row. The budget counts the header at 64, in one row.
3. Dates with their year and dollars with cents in `{spacing.deadline-column}` and `{spacing.money-column}` of a `decision-row`, and the deadline in `decision-detail`. If the first decision's deadline ("Today, Friday, December 11, 2026") takes a second line, the 93 and the 561 no longer hold.
4. The longest "Next" line without a button and the longest beside a button, from the lines `EXPERIENCE.md` now words: those that name another item at step 1, and the line shown when nothing is open, with its time.
5. The height of the guide's finish state (also in the parts table of `guide-strip`).
6. The room for a one-line banner's sentence, beside its icon and its button.

Not measured, and new:

7. A date with its time: its width in `body` and `body-strong`, and how it breaks in the first column of a `log-entry` and in a `kpi-tile` one column wide.
8. The "Next step" marker on a `job-row`.
9. The seven columns of `pack-list` at 1024 (as before).

Withdrawn from part 1's list: the first view on an install set to the Monday date.

Kept as measured: 64, 271 and 245, 24, 60, 1, 48, 93 (with its deadline on one line), 561 and 207; 59, 48, 121, 696 and 72; a one-line banner at 51, or 69 with a button; 834 of 898; 423 of 458; 393 px beside a button; row one at 74; the marker's 106 of 458, 411, 121 and 93.

By the kept figures, and not written into `DESIGN.md` as measured: the must-ship state with a one-line banner ends at 747, or at 765 with a button, against 768.

## Open after this pass: the mockups are moving

`mockups/key-home.html` was being redrawn by another agent while this pass ran: its sections 4 (the pinned line) and 5 (the upright layout) are gone, and the others keep their numbers. `DESIGN.md` was written against the mockups of 2026-11-29. Three things in it need a pass once the mockups are settled: the sentence that dates the mockups and the stylesheet to 2026-11-29; the table under "Superseded here", whose rows say what the mockups still draw; and the Mockup cells and Gaps 1, which say what is and is not drawn. No Mockup cell cites Home 4 or 5; only the superseded table does.

## Checks after the reconciliation

The front matter parses (PyYAML): 61 component entries, the same tokens as before, `status` untouched, `updated` 2026-11-30. One key removed (`decision-count.noteGap`) and one added (`job-row.leftOut`). Every token reference resolves, every key named in the body exists, all 24 links to headings inside the file resolve, and every relative file link resolves. The sections are in the fixed order.
