# Reports of the agents that updated the UX documents and the mockups, 2026-11-30

Each section is one agent's final report, as it wrote it. The editors' longer notes are `update-notes-experience-2026-11-30.md` and `update-notes-design-2026-11-30.md` in this folder.


## The mockup key-home.html

`mockups/key-home.html` now matches the two documents: sections 4 and 5 are gone, sections 1, 2, 3, 6 and 7 are redrawn, and section 8 (the sign-in) is new. Nothing is committed, and no other file was touched.

**Checks.** The HTML parses with every tag balanced, ids unique and every class backed by a rule. The chrome-devtools tool was unavailable (another session held its browser profile), so I rendered the file in a separate headless Chrome at 1024 wide with the bundled faces and looked at every section. Nothing was broken.

### Sections

- **Removed:** 4 (the pinned line) and 5 (768 by 1024), with their headings. The numbers run 1, 2, 3, 6, 7, 8, and the intro and the head comment say so.
- **Changed, all five remaining sections:**
  - Header: "Data as of" is text; "List starts fresh" reads "Not due" everywhere, since no section's story has a change; "Sign out" is last. No date link, no color mode control.
  - Money has cents and dates have years.
  - Step 7 reads "Storm warning".
  - Captions, governs lines and the head comment are rewritten.
- **Section 2 and 7:**
  - Strip: the left-out sentence on "Remove expired stock"; the "List" pill and no Confirm on the pack-first list; the storm warning with its new line and "Starts" and "Recorded" as fields.
  - KPI grid: eight tiles, six suppliers on the on-time tile, and the humidity tile with "Peak" and "Weather source" as fields.
  - Other views: four entries, "Dashboards" with "Opens in a new tab." and the external-link icon; no assistant link.
  - Section 7 only: no "Details" heading and no ways into the tasks.
- **Section 3:** the strip holds one job, the pack-first list and the storm warning without the soft goods lines.
- **Section 6:** the caption no longer mentions "System"; it now says the mark is its dark version, which the old caption had wrong.
- **Added, section 8:** the sign-in on the online demo, as briefed. The caption gives the local-install variant.

### Rules added under "Rules the shared stylesheet lacks"

1. `.app-header__sign-out{flex:none;white-space:nowrap}`, on a `.figure-link`.
2. `.sign-in__demo{margin-bottom:var(--space-24)}`, a wrapper for "Enter the demo" and its line.

In the mock-chrome block (not design) I added `.label+.mock-standin{outline-offset:0}` so the dashed outline clears the label above it, and removed `.mock-scrolled`.

### Drawn differently from the lists, or beyond them

- **KPI definitions closed.** Not in your list, but both documents ask for it: no definition is open, and the late sales orders and on-time tiles carry their one muted definition line.
- **Composed accessible names removed**, per EXPERIENCE's "Names" rule: the `aria-label` on decision rows and Confirm buttons, and the hidden "of …" text on "Definition" links. This includes the Confirm on "Chase overdue shipments", which is otherwise unchanged.
- **Hidden "Step 1 of 8" spans removed**, as leftovers of the pinned line.
- **Clock-time fields are stacked**, label over date and time, using the existing `.label` helper. Side by side, "Starts" and its time need about 456 px in a 442 px column.
- **Sections 3 and 7 keep their 1024 by 768 frames**, so the strip in 3 and everything from the strip down in 7 sit in the markup but below the frame's clip. The captions say so.
- **Humidity stand-ins:** peak Tuesday, December 22, 2026, 5:00 AM EST; weather source Monday, December 21, 2026, 10:00 AM EST.

### Where the mockup still differs from the documents

1. **First view budget.** "Today, Friday, December 11, 2026" is 301 px wide in a 264 px column, so it takes two lines. The first decision row is 119 px high and ends at 587; DESIGN.md's table says 93 and 561. The caption states this.
2. **Warning row gap.** The shared stylesheet puts the two stacked pills in the title's grid row, leaving 42 px between the one-line title and "Starts". DESIGN.md says the start stands under the title. I left it; `.warning-row__kind{grid-row:1 / span 2}` would close it.
3. **Stacked time fields** against DESIGN.md's `warning-row` wording "each on a line of its own", if that means label and time on one line.
4. **"Other views" has no visible heading**, only the nav's accessible name. EXPERIENCE's finish sentence quotes "Other views" as on-screen wording, but neither document gives the entries a heading.
5. **Kept on purpose:** `data-theme` on `<html>` and on section 6's frame, which the stylesheet needs to draw a mode; and `data-label` on decision-row cells, invisible hooks of the removed second layout.
6. **Not drawn:** "List starts fresh" with a time. From measured text widths, the header would still fit on one row with a time such as "10:19 AM EST".

### Other measurements

| What | Value |
| --- | --- |
| Header | One row, 64 px, 50 px free |
| Guide strip | 271 px |
| Must-ship first decision row | Ends at 696, as budgeted |
| Guide hidden | Last decision ends at 735; the strip starts at 772 |
| KPI grid rows | 150, 202, 310, 242 px |
| Sign-in panel | 440 by 530 px |
| A date with its time | 404 px in `body`, 410 px in `body-strong` |

### Leftover search

Every term returns nothing except three that are meant to stay:

- " min": 12 hits, all "About 5 minutes", "about 2 minutes" and "about 3 minutes" in the guide.
- "theme": the two `data-theme` attributes.
- "768": "1024 by 768" in headings and governs lines, and `frame-1024x768`.

No dollar amount lacks cents and no date lacks a year.

### Now stale elsewhere (not edited)

- EXPERIENCE.md, "Where the mockups differ": row 1 as far as it names Home, and row 2 ("Sign out").
- DESIGN.md, "Superseded here": the rows citing Home sections 2, 4, 5 and 7.
- DESIGN.md "Not drawn" notes, in the Mockup cells and under Gaps, for `app-header`, `demo-reset-info`, `kpi-tile`, `view-entry` and `sign-in`.
- The sibling mockups, when I last read them, used the same sign-out rule and the same stacked time fields. They still carried some composed names: `aria-label="Confirm: …"` in To do, hidden "of …" text in Decision and Tasks.

The mockup is `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/mockups/key-home.html`. The pre-edit copy, the two rewrite scripts, the render script and the screenshots are in `the session's scratch folder (not kept)`.


## The mockup key-decision.html

`mockups/key-decision.html` now matches the brief, with five points drawn differently from the brief's letter (listed below). The HTML is well formed (Python `html.parser`, every tag balanced) and the leftover search is clean apart from the legitimate hits listed at the end. Nothing was committed and no other file was touched.

**Rendering:** the chrome-devtools tool could not attach, because another session holds its browser profile. I rendered with headless Chrome from the command line at 1024 wide instead (and at 1104 to see whole frames), looked at every section, and found no breakage.

### Sections
- **Removed, numbers left as gaps:** 1a, 6a, 8. An intro line and the top comment say so.
- **Changed:** 1, 2, 3, 4, 5, 6, 6b, 7, 9.
- **Section 5 heading** now reads "5. The KPI figures that changed, 1024 wide"; the number is unchanged.

### Rules added under "Rules the shared stylesheet lacks"
1. `.app-header__sign-out{flex:none;white-space:nowrap}`. The link itself is `class="figure-link app-header__sign-out"`, as `key-home.html` has it.
2. `dialog.large-amount-step__panel{position:static;margin:0;border:0;color:var(--ink)}`. Identical to the rule in `key-todo-settings.html`.
3. `.log-entry{grid-template-columns:var(--deadline-column) minmax(0,1fr)}`. Identical to the rule in `key-todo-settings.html`.
4. `.kpi-tile__value:has(>.status-pill){display:flex;flex-wrap:wrap;align-items:flex-start;column-gap:var(--space-8)}`. The stylesheet only places "Changed" directly after a figure that ends its value; this puts it after the unit words.
5. `.decision-detail__approved{display:flex;flex-wrap:wrap;align-items:baseline;column-gap:var(--space-16)}`. It sets the sentence and the "Approved" field apart on one line.

The old added rule `.decision-detail__links` is gone, since no fact has both a note and links any more. `.mock-scrolled` is now -437px (682 − 245, no pinned line).

### Drawn differently from the brief
- **Section 6, the job's entry:** its time moved from 10:06 AM to 10:11 AM. Under the 5-minute rule a 10:06 entry would have been cleared at 10:11, before the 10:14 Approve. Sections 1, 2 and 9 still read "Not due" as briefed, so that entry is not part of their story; if it were, their header would read "10:16 AM EST".
- **Section 3:** besides the caption, I applied the global rules to its drawing (no dotted underline, no bold figures).
- **Section 2:** the step is a real `<dialog open>`, but not modal, because the page has no script. The surrounding `.large-amount-step` block stands in for its backdrop.
- **Section 1, first fact:** "$415,894.50" is a `body-strong` field on its own line, and the sentence under it now reads "On order for 10 parts that are already covered through January 31, 2027." The third fact is a plain sentence with the one link, "See the lines".
- **Section 6b:** no source says whether a failed entry carries "See the decision"; it is drawn without it, and the caption says so.

### Not asked for, but done to match the documents
- Composed accessible names are gone: the `sr-only` suffixes on links and the `aria-label`s on "Open it" and on decision rows. `key-home.html` does the same.
- The hidden "Step n of 8" spans and the monitor icon are removed.
- "See the decision" has the full touch height (`figure-link`).
- No KPI definition is open in section 5; the two tiles carry their muted definition line. The grid markup mirrors `key-home.html` section 2.
- The humidity tile uses "Forecast peak: 88%", then the labels "Peak" and "Weather source" over dated times, all still stand-ins.
- The section 9 caption no longer says the mark is the same file in both modes.

### Where the mockup still differs from the documents
- **`EXPERIENCE.md`, voice example:** it still quotes "$415,894.50 is on order for 10 parts that are already covered." with the figure inside the sentence.
- **Native controls:** option blocks are still `div role="radio"`, not native radio inputs.
- **Changed-figure highlight:** with unit words after the figure, the fill's 6 px spread reaches the next word ("54.1%" against "of", "1" against "lot"). That is how the stylesheet and `DESIGN.md` define it; I left it.
- **54.1%:** worked from PRD-Add §1.1 (64,569 of 119,458 units) and stated in no source. It is not outlined as a stand-in; the caption explains.

### Document citations that this file makes stale
- **`DESIGN.md`, `status-pill` Mockup cell:** it cites "the five tones in Decision, sections 1, 6 and 6b". The guide tone is no longer in this file, since no "Next step" marker shows here.
- **`DESIGN.md`, "Not drawn" notes:** "Sign out", the six-supplier on-time tile and the eight-tile grid are now drawn here.
- **`DESIGN.md`, "Superseded here" table:** its rows that cite Decision sections 1, 1a, 4, 5, 6, 6a and 8 no longer apply to this file.
- **`EXPERIENCE.md`, "Where the mockups differ":** all three rows are fixed for this file.

### Measurements `DESIGN.md` says have to be taken again
- **Header at 1024, online demo:** stays on one row at the default gap, with 50 px spare ("Not due") or 46 px ("10:19 AM EST").
- **"Sunday, December 13, 2026"** fits on one line in the opened decision.
- **"Today, Friday, December 11, 2026"** takes two lines in the deadline column, so that row is 119 px instead of 93. In section 4, under a two-line notice, the first decision still ends at 665 of 768.
- **Log entry time:** takes two lines in its 264 px column.
- **Section 5, first tile:** the "Changed" pill drops to a second line, because the tile is one column wide.

### Leftover hits that remain, all intended
- **" min":** "minutes" in the guide strip and in two captions, and `minmax` in CSS.
- **"next reset":** the 6b caption, in the brief's own words.
- **"theme":** `data-theme` on `<html>` and on the section 9 frame, which the stylesheet needs to draw one mode per frame.
- **"Value on order":** the option effects, the result notice, the log entry and one caption; no tile.
- **"768":** the "1024 by 768" frames.
- **Clock time without a date:** only the header readout "10:19 AM EST" and the two captions that quote it.


## The mockup key-task-checks.html

`mockups/key-task-checks.html` now matches the two documents. It is well formed (`html.parser`: no nesting errors; `section` 7/7, `div` 124/124, no `ul` or `table` left) and the leftover search is clean apart from the kept items listed below.

**Rendering.** The chrome-devtools tool refused to start because its browser profile was in use, so I rendered with headless Chrome from the shell instead. Every frame is 1024 wide; I looked at each changed section and found no breakage and no horizontal overflow.

### Sections

- **Removed:** section 7 (upright) with its heading, and the "being raised" drawing 5a with its caption. Numbers now run 1 to 6 and 8; the intro and the top comment say so.
- **Every section:** new header, "Now" column, "This figure is the README's.", captions and top comment rewritten.
- **1, 3:** only the changes above; the answer sentence in 3 has no bold.
- **2:** no marker before "Run the example".
- **4, 8:** the two changed rows as specified, neutral pill with no icon, finish strip as in 6. Section 8's caption says the screen follows the device.
- **5:** the new title and one drawing. Each clock time is a `.label` over its date and time on a line of its own, the same form `key-home.html` uses.
- **6:** one plain paragraph ending with the "Other views" sentence; "More to try" gone; years and cents added in the decision list.

### Rules in the in-page `<style>` block

1. `.task-check__check>.kpi-tile__link{grid-column:1 / -1;justify-self:start}` (already there)
2. `.task-check__check>.kpi-definition{grid-column:1 / -1}` (already there)
3. `.app-header__sign-out{flex:none;white-space:nowrap}` (new; same rule and class as `key-home.html` and `key-decision.html`; the link is `figure-link app-header__sign-out`)
4. `.task-check__group>*+*{margin-top:var(--space-8)}` (new; groups a sentence, its clock times and its link)

### Drawn differently from the brief, or chosen by me

- **Header readout:** every section reads "10:19 AM EST"; "Not due" is never drawn, because every section comes after the 10:14 AM Approve.
- **Story times:** the other visitor's Confirm of "Remove expired stock" moved from 10:09 to 10:11 AM, so the list would not already have started fresh by 10:14.
- **"Raised":** shows "Monday, December 21, 2026, 10:00 AM EST". This is a story value I picked, not outlined as a stand-in.
- **Live reading:** "64% now. Forecast peak: 88%." is composed from the humidity tile's words, then "Peak" and "Weather source" as labeled times. `EXPERIENCE.md` gives no wording of its own for it.
- **Captions and intro:** each clock time carries its date, so a mechanical search finds only the header readout.

### Changed beyond the list

- Removed the hidden "Step n of 8" spans, which belonged to the pinned line and the narrow layout.
- The dashboard link is now a `figure-link` at full touch height and its sentence is `muted`, as `DESIGN.md` `task-check` says.
- The mock note over the full response now reads "No source gives the real one yet."
- Removed the two unused icon symbols (monitor, loader).

### Where the mockup still differs, or leftover hits that stay

- **"theme":** `data-theme="light"` on `<html>` and `data-theme="dark"` on section 8's frame stay; the mock needs them to draw a dark frame.
- **"768":** section 6 keeps "1024 by 768" and `frame-1024x768`, the first-view reference frame.
- **" min":** only "minutes" and "minimum".
- **Not drawn:** "Differs from the README", the other-data line, the "weather source has not answered" line, the dashboard's account line.
- **Composed wording:** the first column headings, the row name in section 3, and "Hide the definition" (by the rule of `figure-link`).
- **Stand-ins unchanged:** the API address still reads `https://demo.example/api/next-expiring-lot?...`, although the architecture names the path `/ocudocket/api/v1/lots/next-expiring`. The KPI definition lines, the dashboard name and the recorded sample's values also remain stand-ins.
- **Possible conflict inside `EXPERIENCE.md`:** "No humid period in the live forecast for the next 48 hours." is drawn as worded there, though it reads like a length of time counted from now.
- **`data-label` attributes** on the answers remain (now "Now"); only the old narrow-layout rules read them.

### Measurements at 1024 that `DESIGN.md` says to take again

- The header stays in one row at normal gaps, with 45 px spare, with "Sign out" and the reset readout in it.
- The finish strip is 185 px high.
- In section 6 the first decision row ends at 605 px, so the first view rule holds, with a two-line result notice showing.
- "Today, Friday, December 11, 2026" wraps to two lines in the 264 px deadline column, making that row 119 px instead of 93.

### For the other agents

- `mockups/index.html` still lists "Upright tablet" as item 7 of this file and "the alert from the recorded sample" for item 5.
- `ocudocket.css` still has no sign-out rule.


## The mockup key-todo-settings.html

`mockups/key-todo-settings.html` is rewritten to match the two documents; no other file was touched and nothing is committed. Both documents changed while I worked (`EXPERIENCE.md` at 06:25, `DESIGN.md` at 06:30), so I re-read them and aligned with those versions.

### Checks
- **Leftover search:** clean. The remaining hits are intended:
  - "theme": `data-theme="light"` on `<html>` and `data-theme="dark"` on section 11's frame, the stylesheet's way to draw a mode.
  - "768": section 3's exact frame, 1024 by 768.
  - " min": only "minimum" and "minutes".
  - "10:19 AM EST": in section 7's caption, as the value of the header readout.
- **Well formed:** `html.parser` finds every tag balanced.
- **Rendered at 1024 wide:** in headless Chrome driven from a script, because the chrome-devtools browser was held by another session. I looked at all 13 frames.
  - The header stays one row, 64 px high, with 50 px to spare.
  - The banner is one line.
  - The dialog is centered with no browser border.
  - Nothing overflows a frame.

### Sections
- **Removed, numbers left unused:** 5a, 5b, 7a, 9a, 9b, 9c, 9e, 10. The headings for 5, 7 and 9 stay, so "section 5", "section 7" and "section 9" still resolve.
- **Changed:** 1, 2, 3, 4a, 4b, 4c, 5c, 6, 7b, 7c, 8, 9d, 11, plus every caption, the head comment (which now lists the sections) and the intro (one line explains the gaps in numbering).
- **Beyond the brief, to match `EXPERIENCE.md`:**
  - Two settings lines now read "The hours that count as humid" and "How long a humid period must last".
  - The stand-in outlines are gone from the seven settings lines, "17 days" and the Settings log entry's title and option, since the document now words them.
  - The log reads "Times are in your time zone (EST)."
  - The unused `guide-strip__step-count` span, the `data-label` attributes and the `i-monitor` icon are removed.

### Rules in the in-page block "Rules the shared stylesheet lacks"
1. `.app-header__sign-out{flex:none;white-space:nowrap}`. The link is `<a class="figure-link app-header__sign-out">`, the same markup and rule as the other three mockups.
2. `.figure-rows__table tr.figure-rows__note td{height:auto;padding-top:0;padding-bottom:var(--space-12);border-top:0}` (kept from before).
3. `.figure-rows__table tr.figure-rows__note .assumption-note{width:var(--note-column);max-width:100%;margin-inline-start:auto}` (kept from before).
4. `.figure-rows__table td>.status-pill{margin-inline-start:var(--space-8)}`, the gap before "Left out".
5. `dialog.large-amount-step__panel{position:static;margin:0;border:0;color:var(--ink)}`, identical to `key-decision.html`.
6. `.log-entry{grid-template-columns:var(--deadline-column) minmax(0,1fr)}`, identical to `key-decision.html`; the shared sheet still has a third column that held Undo.

The sentence "1 packaging lot is left out." uses the existing `.muted`, not `.job-row__selection`.

### Not drawn as written, and what I drew
- **Section 3, native dialog:** a static page cannot open a modal, so it is `<dialog open>` in place, with the existing `.large-amount-step` wrapper standing for its backdrop.
- **Header readout:** every header in this file (3, 6, 8, 11) is before a change, so all read "Not due". The time form is only stated in section 7's caption (press at 10:14 AM, so "10:19 AM EST"); 7b and 7c stay main-column drawings.
- **Section 1, stand-ins in the warning line:** the outlines are on "14" and "93%.". The second takes in the period, because the outline otherwise covers it.
- **Section 8:** "Counting since" reads Monday, December 21, 2026, 10:00 AM EST. The time and the counts are examples, not marked as stand-ins.

### Where the mockup still differs from the documents, or they are silent
- **Warning row:** "Starts" and "Recorded" each stand over their time, as `key-home.html` draws them. `DESIGN.md` says "a label with its date and time", each on a line of its own; beside its label the time does not fit the 442 px column.
- **Place of the left-out row:** no document fixes it, so I put it last, after the seven rows the total counts.
- **Note on the left-out row:** `EXPERIENCE.md` says the note is "beside its expiry date"; I followed `DESIGN.md`, a row of its own under it.
- **4b total line after Confirm:** not worded anywhere. I drew "0 lots", 0, $0.00.
- **5c figures of a confirmed chase job:** not given. I kept "18 shipments · 9,507 units · $50,882.50".
- **Not drawn here:**
  - the "Changes stopped" banner and its states for a job and for Settings, which are new in `EXPERIENCE.md`;
  - the banner for an address that no longer leads anywhere;
  - a failed job;
  - the "Next step" marker on a job row;
  - the progress line of a Settings change;
  - a live warning.

### For whoever edits the documents and the stylesheet
- **`DESIGN.md` Mockup cells that no longer hold for this file:**
  - `banner`: "9a (warning) and 9d (neutral), each on two lines".
  - `job-row`: 'Not drawn: the "List" …'.
  - `log-entry`: "Each draws the time alone".
  - `health-view`: "with other content".
  - `button-secondary`: "4c (cannot be used)".
  - `app-header`: 'Not drawn: "Sign out"'.
  - Gaps: the entries for "Sign out", a one-line banner, a confirmed job (cited as 5a) and `health-view`.
- **`EXPERIENCE.md`:** the rows under "Where the mockups differ" about "Sign out" and the "(ET)" and "Demo visitor" wording no longer hold for this file.
- **Stylesheet classes this file no longer uses:** `.job-row__selection`, `.job-row__hint`, `.figure-rows__check`, `.figure-rows__checkbox`, `.is-selectable`, `.affects`, `.guide-strip.is-pinned`, `.guide-strip__step-count`, `.theme-control*`, `.date-switch__link`, `.log-entry__action`, `.banner.is-busy`, `.banner.is-warning`, `.frame-768`.

The file is `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/mockups/key-todo-settings.html`. The screenshots are in `the session's scratch folder (not kept)`.


## EXPERIENCE.md, the follow-up pass

All six follow-up changes are in `EXPERIENCE.md` (now 1,149 lines), and the link, file, table, component and state checks are clean again. Only `EXPERIENCE.md` and my notes file were edited; nothing was committed.

### What changed, by point

1. **"Sign in" on the demo.** `sign-in`, `button-primary`, `button-secondary` and the state "Sign-in, online demo" now say that "Enter the demo" is the one `button-primary` there and "Sign in" a `button-secondary`. On a local install "Sign in" is the `button-primary`.
2. **Clock times.** The formats row gives one form, the date then the time, with the "List starts fresh" time as the one exception (header and the guide's "Next" line). These now read "the date and time": `log-entry`, the "chased" mark, "Approved" on a read-only decision, "Raised" in task check 3, and UJ-1 step 11. The bullet "Which clock times carry their date" left the working defaults.
3. **Changes stopped.** Added in these places:
   - A new banner at order 1, not closable, in the warning tone (`banner-warning` in `DESIGN.md`), on every install. The other two banners moved to orders 2 and 3.
   - A new state "Changes stopped" under the opened decision, the strip and Settings, and in the "States" cells of `decision-detail`, `option-block`, `job-row` and `settings-panel`.
   - A new row in "Online Demo and Local Install": on the demo the list starts fresh by itself; on a local install the README says how to reset.
4. **Rows and options.** `figure-rows` now says: "The list does not mark which option changes a row".
5. **Reset on a local install.** The two on-screen strings and three table cells were reworded. The words "reset command" are no longer in the file.
6. **Removed DESIGN names.** `guide-strip-pinned`, `log-entry-undone` and `banner-busy` do not appear, and nothing relies on a Monday-date note.

Three additions go beyond what you asked:

- **A lead word on the banner.** DESIGN's `banner-warning` is drawn with a lead word, so the banner has one, as a field of its own. The second sentence is shorter than you specified so that the whole stays at 89 characters. If you want your literal wording, the lead-free form is "An action could not be completed or put back. No changes are accepted until a reset." (84 characters).
- **A guide row for changes stopped.** The guide keeps the line of its current step, and steps 5 to 8 still open from their labels.
- **A second line for a failed log entry.** "The action failed. Nothing was changed." would be untrue for an action that could not be put back.

### New or changed on-screen strings

All are working defaults.

| String | Where it shows |
| --- | --- |
| Lead word "Changes stopped.", then "An action could not be completed or put back. A reset starts them again." | Banner, order 1, no "Close" |
| "The action failed and could not be put back." | Log entry of a failed action that could not be put back |
| "Everything has been decided. The README says how to reset." | Guide's "Next" line, local install, nothing open |
| "No decision is left. Everything on the list has been decided. The README says how to reset." | Decision list, local install, none left |
| "Nothing is on record yet. Each decision you approve and each job you confirm is listed here with its date and time." | Empty decision log |
| Every clock time as "Wednesday, November 25, 2026, 5:00 AM EST" | Log entries, "Approved", "Raised", "chased", "Starts", "Recorded", "Peak", "Weather source", "Counting since" |
| "List starts fresh" over "10:19 AM EST" (time and zone alone) | Header, and the guide's "Next" line |

### Still different from DESIGN.md

Checked while its update was still under way:

- **Monday note.** DESIGN still describes the Monday date's note under the count (near lines 531, 820 and 905).
- **Pill words.** DESIGN has no "Failed", "List" or "Left out" yet, and tells a left-out row apart by its note alone (near line 945).
- **Log entry column.** DESIGN's `log-entry` puts "the clock time" over the as-of date in its first column (near line 1036). That field now carries a date and is wider.
- **Warning banner.** `banner-warning` has no message assigned in DESIGN; the changes-stopped banner is now its only one. Its one-line fit at 1024 is estimated from the character count, not measured.
- **Job after Confirm.** DESIGN keeps a "Where the mockups differ" entry saying a job's action line stays under its notice (To do, section 4b). `EXPERIENCE.md` dropped its entry. The two agree only if "action line" means the link and the "confirmed" pill.

Files are in `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/`:
- `EXPERIENCE.md`
- `.working/update-notes-experience-2026-11-30.md` (section 6 covers this follow-up)


## DESIGN.md, the reconciling pass

`DESIGN.md` is reconciled with the updated `EXPERIENCE.md` on all nine points. The front matter still parses, no token changed, and all 24 heading links and every file link resolve. `EXPERIENCE.md` was still changing while I worked; the final cross-check ran against its 1,149-line state.

One thing needs a later pass: another agent is redrawing `mockups/key-home.html` (its sections 4 and 5 are gone). `DESIGN.md`'s table under "Superseded here", its Mockup cells and Gaps 1 were written against the mockups of 2026-11-29. No Mockup cell cites Home 4 or 5; only the superseded table does.

- Edited: `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md`
- Notes (part 2 is this pass): `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/.working/update-notes-design-2026-11-30.md`

### The nine points

1. **Monday date.** Removed everywhere: the state in `decision-count`, its key `noteGap`, the measured row for the note, the term in the marks table (now "The snapshot date" only) and the Gaps entry.
2. **"Next step" marker.** One place: before the title of the item the guide names, on its row on the home view. On a `decision-row` it stands at the start of line one, with the measured fit kept. On a `job-row` it stands in the title's column after the kind pill; that fit is not measured and not drawn. Both rows have a line "With the marker".
3. **`status-pill`.** The tone table holds exactly the 20 words of `EXPERIENCE.md`'s row.
   - Neutral: Job, List, Cautious option, Leave as is, Changed, Left out, recorded, "Changed since the last reset".
   - Recommended: Recommended option.
   - Success: Done, Chosen, chased, confirmed, "Matches the README".
   - Warning: Warning, Not done, Failed, stale, "Differs from the README".
   - Guide: Next step.
4. **`sign-in`.** Both cases are stated. On a local install "Sign in" is the one `button-primary`, with a muted line about the account under it. On the online demo "Enter the demo" stands above the fields as the one `button-primary`, with a muted line under it, and "Sign in" is a `button-secondary`.
5. **`warning-row`.** New Failed state (AD-27): the "Failed" pill with its triangle, and one `body` sentence under the title. The pill stands in the first column under the row's other pills, because a warning has no Confirm whose place it could take. The entry now also names the "recorded" pill there.
6. **Clock times.** New rule in Typography: one form, the date then the time and zone, about 40 characters, on its own line or wrapping. The exception is the time the list starts fresh, in `demo-reset-info` and in the guide's "Next" line. `log-entry`, `decision-detail` read-only, `task-check`, `health-view`, `kpi-tile` and `warning-row` each say how the date and time stand. No measured value rested on a time shown alone except the header's, which still stands alone.
7. **`banner-warning`.** Its one case is stated (AD-11): an action could not be put back, so no change is accepted until a reset. The banner shows on every install, has no button and stays until the reset. "Changes stopped" has a line in `decision-detail`, `option-block`, `job-row` and `settings-panel`.
8. **Proxy's pages.** A paragraph marked "(working default)" at the end of "Marks, controls and sign-in" covers the four pages as you described, with no new component. I added two things beyond your brief: a page that needs a field or button takes `sign-in`'s field and a large `button-primary`, and the proxy holds its own copies of the mark and font files. Gaps 3 now points there, and "(working default)" is a new row in the marks table.
9. **Names.** Both documents name the same 34 components. `EXPERIENCE.md` names none of `guide-strip-pinned`, `log-entry-undone` or `banner-busy`, and it does name `banner-warning`.

### Also changed to agree with EXPERIENCE.md

- `kpi-tile`: "Updating" removed (the other agent's notes say it is gone). "Stale" renamed to "Humidity, a reading 3 hours old or older", and "Humidity, no live reading yet" added.
- `decision-detail` Failed: now the "Failed" pill followed by one sentence under the title, not a warning `result-notice`.
- `job-row`: "Left out by rule" is a muted sentence at the start of the action line, with a new key `leftOut`. A failed job has one sentence in the `figure-link`'s place. The pack-first list carries the "List" pill.
- `figure-rows`: a left-out row carries the "Left out" pill in its first cell.
- `result-notice`: a lead word only "where the notice has one". The failure notice has none, and it stands at the top of the main column when the first load fails or OcuDocket cannot be reached.
- `guide-strip`: the line shown when nothing is open may wrap like step 1's. The finish paragraph also holds the count of task checks.
- `view-entry`: the entry is named "Dashboards", with muted words about the new tab after its name.
- `health-view`: "weather feed" in place of "weather service".

### Names or looks in one document only

- **"With the marker" on a `job-row`:** DESIGN only. `EXPERIENCE.md` puts the marker on a job in its guide section, but the row's own states are "closed; open".
- **"loading" of a `kpi-tile`:** EXPERIENCE only, with no look in DESIGN.
- **"Cannot be used" on both buttons:** DESIGN only. `EXPERIENCE.md` says "unavailable" for `button-primary` and gives `button-secondary` no such state.
- **"Hover" and "Hover and press":** DESIGN only.
- **"Opened in place" of a `job-row`:** DESIGN only; `EXPERIENCE.md` says "open".
- **Lead word of `banner-warning`:** DESIGN allows one, but the one warning message has none.
- **`external-link` icon on "Dashboards":** DESIGN only. `EXPERIENCE.md` gives the words "Opens in a new tab." and no icon.
- **"Times are in your time zone ({zone})." above the decision log:** EXPERIENCE only, with no look in DESIGN.

### Final list: values that have to be measured again

1. The first view with a one-line banner showing, in the full plan and in the must-ship state.
2. The width of `app-header` at 1024, on the demo and on a local install; the budget counts it at 64, in one row.
3. Dates with their year and dollars with cents in `deadline-column` and `money-column` of a `decision-row`, and the deadline in `decision-detail`. If "Today, Friday, December 11, 2026" takes a second line, the 93 and 561 no longer hold.
4. The longest "Next" line without a button and beside a button, including the lines that name another item at step 1 and the line shown when nothing is open.
5. The height of the guide's finish state.
6. The room for a one-line banner's sentence beside its icon and button.

Never measured:

7. A date with its time: its width, and how it breaks in the first column of a `log-entry` and in a one-column `kpi-tile`.
8. The marker on a `job-row`.
9. The seven columns of `pack-list`.

Withdrawn: the first view on a Monday-date install.

By the kept figures (in the notes, not written into `DESIGN.md` as measured), the must-ship state with a one-line banner ends at 747, or 765 with a button, against 768.


## The reconciling pass over the set

The two documents, the index and the four mockups now agree with one another. I edited `EXPERIENCE.md`, `DESIGN.md`, `mockups/index.html` and, for small fixes, the four mockups. `mockups/ocudocket.css` and `mockups/STYLESHEET.md` were not touched, `status` is unchanged in both front matters, no section number moved, and nothing is committed.

### Checks run at the end

- **`DESIGN.md`:** the front matter parses, with the same tokens and 60 component entries (one state key removed, see below). Every token reference, every key named in the body, all 23 heading links and every file link resolve. All 139 citations of a mockup section name a section that exists.
- **`EXPERIENCE.md`:** all 77 heading links and every file link resolve, every table row has as many cells as its header, and all 57 mockup links name a section that exists.
- **Both:** the same 34 components have a row in each. Every state named in a "States" cell has its row.
- **Mockups:** each parses with every tag balanced and no duplicate id. I rendered all four in headless Chrome at 1024 wide, before and after my fixes: no frame overflows sideways, and no measured value moved except in the three places I edited.
- **Leftover sweep** over the two documents, the index and the four mockups, for the list of removed things: clean. The hits that stay are meant: "A tablet held upright" in the row for a narrower window, "OcuTalon's color mode control" under "Not taken", the numbers S19 and S26 named as not in use, the progress wording "Recording your choice…", and Riley's assistant in UJ-5.

### What changed in each file

**`DESIGN.md`**

- **The mockups, at the top.** The paragraph now says that the four mockups were drawn again on 2026-11-30, and, once, that the stylesheet is that of 2026-11-29, still holds rules for things that have gone, and that each mockup carries a short `<style>` block. The table under "Superseded here" went from 17 rows to 3: options and the minimum days drawn with the role of a radio and the dialog drawn open in place; a color mode set on a page or a frame; the 42 px gap in a `warning-row`.
- **Marks table.** "(measured)" and "Has to be measured again" are redefined, so that a value names the mockup and section it was measured in.
- **"Measured at 1024"** is rewritten with the measured values (listed below), and has a new paragraph, "Whether the rule holds".
- **Every Mockup cell and "Not drawn" note** is brought up to the mockups as they are: 20 cells changed, and the row of the finish state. Gaps 1 is the new full list of what no mockup draws.
- **Clock times.** Typography now says that a field with a label has the label on one line and the date and time on the next. `warning-row`, `kpi-tile`, `task-check` and the read-only `decision-detail` say the same. `log-entry` says that its date and time take two lines (measured).
- **States, in the words of `EXPERIENCE.md`.** "Cannot be used" is "Unavailable" on `button-primary`. `button-secondary` loses that state, and the front matter loses the key `button-secondary-disabled`, because no such state exists. "Opened in place" on a `job-row` is "Open". `kpi-tile` gains "Loading": one `progress-line` where the grid will be.
- **New looks.** The muted line over the decision log that names the time zone. The heading over the `view-entry`s, a label like the one over the `task-way`s, one section gap below what stands above it. The muted line under the address in task check 2. The "Changed" pill after a figure's unit words, taking the next line where it does not fit.

**`EXPERIENCE.md`**

- **"Where the mockups differ"** is rewritten: the statement about the stylesheet, once; a table of six points where the mockups differ or go beyond the document; and the list of what no mockup draws. The three old rows are gone, because all three are fixed in the mockups.
- **"→ Mockups:" lines.** All were checked against the sections. Two were added (the sign-in, Home section 8; the header with a time, Decision section 4), and the judge's route now says that Tasks section 4 draws two rows as changed.
- **Differences with `DESIGN.md`.** A clock-time field is its label on one line and its date and time on the next (formats table, the voice rule, and five places that said "after its label"). `job-row` lists "with the marker" among its own states and says "Open". The entries of Other views stand under the visible heading "Other views" (S10, `view-entry`, the state's wording). The voice example follows the rule: "$415,894.50" as a field of its own, then "On order for 10 parts that are already covered through January 31, 2027.", which is the mockup's sentence. The packaging lot's note stands directly under its row, as `DESIGN.md` draws it, not "beside its expiry date".
- **Decided after the document was edited.**
  - Task check 2: one line under the address, "A call from outside this screen needs the account's name and password. The README has the full command." (a working default, listed as one). UJ-3 step 4 follows it.
  - "Try again" never repeats an Approve, a Confirm or a change to a setting (PRD §5, FR-10).
  - A failed decision is not counted: now cited to PRD FR-10 and taken out of the working defaults. UJ-1's failure path says so too.
  - "Remove expired stock": the job lists 8 lots, 5,091 units, $24,600.50; its figures, its total line and its amount state the 7 lots, 3,325 units, $19,302.50 that Confirm removes; expired stock falls from 5,091 units to 1,766. The working default "A job's figures state what Confirm acts on" is gone, because PRD FR-19 now states it.
  - A live storm warning whose humid period returns with the same start does not come back before a reset: one sentence in `warning-row`. Nothing said the opposite.
  - The header's line was already right. An install set to a later date shows that date and no note (the state "The as-of date").
  - "Main number": defined once in `figure-rows` (PRD §3), and "the rows behind a figure" is "the rows behind a main number" in two places. The surface's name, "What is behind a figure", is unchanged.
  - For the architecture, item 8, now gives the path `/ocudocket/api/v1/lots/next-expiring` (AD-14).

**`mockups/index.html`**

- Each list names the sections its file now has, with their own numbers (the lists use explicit numbers, so the gaps show). One line explains the gaps. "768 by 1024" is gone, and the line on the stylesheet says that it is of 2026-11-29.

**`mockups/key-home.html`**

- A visible heading "Other views" over the entries, in sections 2 and 7, with two rules added to the in-page block: `.view-entries__label{margin:var(--section-gap) 0 var(--space-8)}` and `.view-entries__label+.view-entries{margin-top:0}`.
- Captions of sections 1, 2 and 7 follow: section 1 no longer says that `DESIGN.md` budgets 561.

**`mockups/key-decision.html`**

- Section 7: the "Approved" field is its label over its date and time, beside the sentence, as the other three mockups draw a clock time. One class changed (`t-label` to `label`); its comment and caption follow.
- Section 1's caption no longer lists the sentence after $415,894.50 as composed, because `EXPERIENCE.md` now gives it.

**`mockups/key-task-checks.html`**

- Sections 2 and 3: the address is `https://demo.example/ocudocket/api/v1/lots/next-expiring?part=Candy%20Canes`, with the host and the query outlined as stand-ins and the path not. It now takes two lines in its box.
- Sections 2 and 3: the muted line about the account under the address, grouped with it by the file's own `.task-check__group`.
- The ten hidden "of …" texts on "Definition" links are gone, and so are the three `aria-label="Open it: task check n"`.

**`mockups/key-todo-settings.html`**

- The seven `aria-label="Confirm: …"` are gone. One caption says "Open" where it said "Opened in place".

### Measured values written into `DESIGN.md`

All at 1024 wide, in the bundled faces. "This pass" marks a value I measured in the mockup named; the others are the agents' values, which my own run confirmed.

| What | Value | Measured in |
| --- | --- | --- |
| Header on the online demo | One row, 64 high | Every section with a header |
| Free room in the header, "Not due" | 50 px; 48 with the guide off (this pass) | Home 1; Decision 1; To do 6. Home 7 |
| Free room in the header, "10:19 AM EST" | Reported as 46 px, and as 45 px. Both are given. Each file measures 45.9 px (this pass) | Decision 4 and 6. Tasks 1 to 6 and 8 |
| Guide strip at step 1; at steps 2 to 8 | 271; 245 | Home 1; Decision and Tasks |
| "Today, Friday, December 11, 2026" in `body-strong` | 301 px in a 264 px column: two lines, and the row is 119 high, not 93 | Home 1; Decision 4; Tasks 6 |
| First decision ends at, full plan, step 1 | 587 (spare 181) | Home 1 and 6 |
| First decision ends at, must-ship, step 1 | 696 (spare 72) | Home 3 |
| First decision ends at, after an Approve, under a two-line notice | 665 | Decision 4 |
| First decision ends at, finish state, under the same notice | 605 | Tasks 6 |
| Guide hidden | First decision ends at 316, the last at 735; "To do and watch" starts at 772 | Home 7 |
| Finish strip | 185 high | Tasks 6 |
| A one-line banner with "Close" | 69 high; its sentence 644 px of 837 (this pass) | To do 9d |
| The other four deadlines | One line; the widest is 258 of 264 px | Home 1 |
| Money at risk with cents | One line; the widest is 127 of 144 px (this pass) | Home 1 |
| The deadline in an opened decision | 333 of 348 px, one line (the width is this pass) | Decision 1 |
| A date with its time | 404 px in `body`, 410 px in `body-strong`; beside "Starts" about 456 px in a 442 px column | Home (section 2 draws it in `body`) |
| The date and time of a log entry | Two lines in its 264 px column | Decision 6 |
| "Changed" pill after a figure with unit words | Takes the next line in a tile one column wide | Decision 5 |
| KPI grid of eight | Rows of 150, 202, 310 and 242 | Home 2 |
| Sign-in on the online demo | 440 by 530 | Home 8 |

Kept from 2026-11-29, because what they measure has not changed: 834 of 898 px for the first recommended option, 423 of 458 px for the longest title, 393 px beside a button in the "Next" line, 51 for a banner with no button, and the marker's 106, 411 and 121.

Three things no mockup draws were measured in this pass in a composite, by setting existing parts into an existing frame in the browser. `DESIGN.md` gives them as that, and says that no file keeps the composite:

- The banner of To do 9d under the header of Home 1 and 3: the first decision ends at 656 (full plan) and 765 (must-ship); with a banner that has no button, 638 and 747.
- The other "Next" lines in the strip of Home 1: none takes three lines. The lines that name another decision at step 1 and the two lines for nothing open take two, and the strip is then 271, as at step 1.
- The two banners that are not drawn, in the band of To do 9d: 465 px and 621 px, each on one line.

### Still not measured

- The header of a local install, and a header that wraps.
- A first decision marked "Failed", and a deadline longer than those of the supplied dataset. "Saturday, December 12, 2026" has 6 px to spare, so a deadline on a Wednesday will take two lines.
- "Today, …" as the deadline of an opened decision.
- A date with its time in a KPI tile one column wide.
- The "Next step" marker on a `job-row`; the seven columns of `pack-list`.

### The first view rule

It holds on every measured value: 587 and 696 of 768 with no banner, 665 and 605 with a result notice. With a one-line banner no mockup draws it. The composite gives 656 and 765, so it holds there by 3 px in the tightest case, the must-ship state under a banner with "Close". It is in doubt where that case meets anything taller: a first decision marked "Failed" whose title wraps, or a first deadline on two lines, would pass 768 in the must-ship state under a banner with a button.

### Differences I could not settle without a ruling

Each is listed in `EXPERIENCE.md` under "Where the mockups differ" as drawn and not decided. My choice is the mockup's in each of the first four.

1. **Where the left-out lot stands in the job's list.** To do 2 puts it last. No document says. I would take that.
2. **The total line of a confirmed "Remove expired stock".** To do 4b draws "0 lots", 0 and $0.00. I would take that.
3. **The figures of a confirmed "Chase overdue shipments".** To do 5c keeps "18 shipments · 9,507 units · $50,882.50", while the removal job reads "0 lots". I would keep the list's figures, because the shipments stay listed, each marked "chased".
4. **"See the decision" on the entry of a failed Approve.** Decision 6b draws none. I would take that: the link opens a settled decision, and a failed one opens from its row.
5. **"No humid period in the live forecast for the next 48 hours."** (`EXPERIENCE.md`, "Task 3, the live reading"; Tasks 5). It reads as a length of time counted from now, which the voice rule forbids. I would drop "for the next 48 hours".
6. **The look of the heading "Other views".** I made it a label, like "The four tasks". A section title in `display`, like "Warehouse KPIs", is the other choice.
7. **The line about the account in task check 2.** Its words are mine. The PRD asks only that it says the call needs the account and that the README has the full command.
8. **`button-secondary-disabled`.** I removed the key with its look. If "Sign in" on the online demo, or any other outlined button, can be unavailable, it has to come back, and `EXPERIENCE.md` has to name the state.
9. **Hover.** `DESIGN.md` has "Hover" and "Hover and press"; `EXPERIENCE.md` lists "focused" and "pressed" and no hover state. Not in my list, so left.
10. **The stories of the mockups.** Decision 6 logs another visitor's "Chase overdue shipments" at 10:11 AM, three minutes before the reader's Approve, while its sections 1, 2 and 9 read "Not due". Tasks has another visitor confirm "Remove expired stock" at the same minute. Each file states its own story, so I left them. To make them one, Decision 6's second entry would be the removal job, and Decision 1, 2 and 9 would read "10:16 AM EST".
11. **PRD FR-37 now says that a change counts "whether its action succeeded or failed", and that a refused press is not a change.** `EXPERIENCE.md` says only what a change is. It was not in my list, and the PRD was still being edited, so I did not add it.

Small things seen and left: the class `decision-detail__figure` in `key-decision.html` has no rule (it takes its look from `t-body-strong`); the hidden state words of a guide step differ between files ("Done: " before the label in Decision, " (done)" after it in Tasks); and `data-label` attributes remain in Home and Tasks.

### Still not drawn in any mockup

The full list is in `DESIGN.md`, Gaps 1, and by state in `EXPERIENCE.md`, "Where the mockups differ". In short: the failure notice and every loading state; a failed decision, job or warning, and a failed decision opened; the "Changes stopped" banner and its states; the banner for an address that no longer leads anywhere, and any banner above a first view; the marker on a `job-row`; the "Next" lines that name another item, and the lines for nothing open; no decision left; the refusal message on the home view; a decision due today, opened, and the rows behind a decision's main number; the pack-first list and the chase job opened; a live storm warning; the humidity tile with a stale or a recorded reading; a definition open in a tile; "Differs from the README", other data, and task check 2 running, with no lot or failing; `pack-list`; the empty log and an entry through the MCP server; Settings while it changes; the health view's two empty lines; the sign-in on a local install and its messages; the header of a local install; the line under 1024 pixels; hover, focus and a laptop width; the proxy's pages.

The scripts and the measurements of this pass are in `the session's scratch folder (not kept)` (`measure2.mjs`, `composite.mjs`, `out-before/`, `out-after/`, `out-composite/`), with a copy of each file as it was before the pass.


## The pass after the independent check

All 25 findings of `review-update-check-2026-11-30.md` are applied, with the coordinator's rulings, to `EXPERIENCE.md`, `DESIGN.md` and the four mockups. Nothing is committed, and `ocudocket.css`, `STYLESHEET.md` and both `status` fields are untouched. This part supersedes the part above where the two differ: the choice on a confirmed "Chase overdue shipments" (point 3 there) is withdrawn.

### Checks run again

- **`DESIGN.md`:** the front matter parses, with 60 component entries and the same tokens. All 24 heading links, every file link, every token reference and every key named in the body resolve. All 139 citations of a mockup section name a section that exists.
- **`EXPERIENCE.md`:** all 80 heading links and every file link resolve, every table row has as many cells as its header, and all 57 mockup links name a section that exists.
- **Both:** the same 34 components. Every state a component names has its row, "Failed" of `warning-row` included.
- **Mockups:** each parses with every tag balanced. All four were rendered again at 1024 in headless Chrome: no frame overflows sideways. I looked at each section I changed: Decision 4; Tasks 4 and 6; To do 1 and 5c; Home 2.

### The rulings on the earlier open points

Points 1, 2 and 4 were only listed as "drawn and not decided". They are now in the documents, and their rows are gone from "Where the mockups differ":

- The row that is left out stands last in the list (`figure-rows`, in both documents).
- After Confirm the total line of "Remove expired stock" reads "0 lots", 0 units and $0.00 (`EXPERIENCE.md`, "What each row lists").
- The entry of a failed action has no "See the decision" (`EXPERIENCE.md`, the parts of a `log-entry`).

All three are listed among the working defaults of 2026-11-30. The captions of To do 2 and 4b and of Decision 6b no longer say that no document rules on them.

### Findings applied differently from their fix

- **H-1, fix 5.** The row is removed, not replaced. Section 5c of `key-todo-settings.html` is redrawn as ruled, so the mockup no longer differs. It now draws the pack-first list's row and, under it, the refusal message alone in the strip, in the place the row had, with no row under it. One rule is added to the file's in-page block, `.todo-strip__notice`, which gives the notice the padding and the dividing line of a row. The heading and the section's number are unchanged.
- **H-1, beyond the six fixes.** The same rule is carried to four more places, so that no sentence still says that every confirmed job stays: the state "Confirmed" (it names which job stays and which leaves), two rows of "Where a `result-notice` shows", `job-row`'s "Confirmed" in `DESIGN.md`, and the Mockup cells and Gaps that cited 5c.
- **M-3.** The new sentences stand after the pattern for a job, not after the one for a leave-as-is choice, because the second example is a job. Both examples keep their figures: "131 lines ship, 8 wait" is the result of that option in PRD-Add §2.1, and "18 shipments" is PRD FR-21's.
- **M-5.** Applied in the four places named, and in UJ-4 step 3, which described the same notice. The other results are left as they were: see "Left for a ruling".
- **L-3.** Also said in the state "Task 4, the dashboard", and given a look in `DESIGN.md` (`view-entry`: one muted line under the entry).
- **L-4.** Also said in `job-row`, in "What each row lists" and in `DESIGN.md` (a muted sentence that starts the action line). It is drawn in every row of the pack-first list: Home 2, 3 and 7; To do 1, 2, 3, 4c and 5c.
- **L-9.** As ruled. `button-primary` now says that this is its one unavailable case, in both documents.
- **L-18.** Items 2 and 9 of "For the architecture" are reworded, not deleted, because other places cite the items by number.
- **L-19.** As written: "45 px are free". The measured width is 45.9 px.

Every other finding is applied as its fix reads.

### New measured values

- **The result notice with the option named.** "Done. You canceled 172 purchase order lines. Value on order for covered parts: $415,894.50 → $72,437.00. 4 decisions left." with its link still takes two lines, 84 px high with 20 below it (Decision 4; Tasks 6). The first decision still ends at 665 and at 605. So the budget by state and the paragraph on whether the rule holds are unchanged; the row in `DESIGN.md` now says what the notice holds.
- **The reworded banner for changes that are stopped.** With "A reset starts changes again." it is 651 px wide of the 940 px a banner with no button has, on one line (measured in the composite, as before; it was 621). `DESIGN.md` has the new value.
- **The mark sentence with "a change in Settings".** It took two lines before and takes two now (Tasks 4 and 8). No height moved.
- **The pack-first list's sentence.** It stands on the action line with its link, and no row grew (Home 2; To do 1).
- **Section 5c of To do.** Its frame is 271 px high; it was 254.

### Left for a ruling

No Low was left unapplied. Three points opened by the fixes need one:

1. **The other results do not name the option or the job in words** (M-5). "Done, short today" reads "The pack list is recorded: 131 lines ship, 8 wait." after either option, with other figures. "Done, the cautious order" is not worded. The two jobs' notices say what was done and do not name the job, which matters only for "Chase overdue shipments", whose notice now stands with no row around it. I would add the option's short form to the first, and leave the jobs.
2. **The pack-first list with no lot** (L-8 with L-4). Its figures read "0 lots" and the row stays. Whether the sentence on this week's need then shows is not said. I would leave it out when the list is empty.
3. **How the notice stands in the place a row had** (H-1). To do 5c draws it across the row's width, with a row's padding. `DESIGN.md` says only "alone in the strip, in the place the row had". I would take what is drawn.

### What the fixes themselves broke

Nothing in the links, the tables, the components, the states or the section citations. Three things had to follow a fix, and did:

- **H-1** made To do 5c draw something that cannot happen. It is redrawn.
- **L-8** left "Empty" in both lists of what is not drawn. It is replaced there by the pack-first list with no lot.
- **L-16** made the measured width of the banner for stopped changes stale. It is measured again.

The copies of the files as they were before this pass, and its measurements, are in `the session's scratch folder (not kept)` (`round2/`, `out-r2/`, `out-composite2/`).


## The last three rulings

The three points left for a ruling in the part above are ruled and applied. The checks were run once more and are clean: links, tables, components, states and section citations in both documents (141 citations in `DESIGN.md` now), and the five mockup pages parse. Nothing is committed.

### What changed

- **Every result names what was chosen or confirmed** (PRD FR-8). In `EXPERIENCE.md`:
  - "Done, short today": "Done. You chose to pack first the orders that earn the most per candy cane. The pack list is recorded: 131 lines ship, 8 wait. 1 shipment is marked as chased. 4 decisions left." The figures are PRD FR-15's.
  - "Done, the cautious order": "Done. You ordered what is needed through {date}. {figure}: {before} → {after}. The remaining shortfall is {amount}. {n} decisions left." Placeholders, because the cautious order's figures are not worked (PRD-Add §2.2).
  - The jobs: "Done. You confirmed "Remove expired stock". Expired stock: 5,091 units → 1,766 units." and "Done. You confirmed "Chase overdue shipments". 18 shipments are marked as chased."
  - A job's `log-entry` takes the notice without its lead word and without the sentence that names the job, since the entry's title already names it. UJ-1 step 5 and the finish's lead-in follow.
- **Mockups.** To do 4b draws the new notice of "Remove expired stock", and its caption says that it names the job. Two captions of `key-decision.html` follow (sections 5 and 6). The chase job's notice is drawn nowhere.
- **The pack-first list with no lot:** the sentence on this week's need does not show (both documents).
- **The notice in the place a row had:** `DESIGN.md` says in one sentence that it spans the row's width, inside a row's padding and above a row's dividing line, as To do 5c draws it.

### New measured value

The notice of "Remove expired stock" in its row gained a line: two lines, 84 px high in the 806 px the row gives it; it was one line, 58 px (To do 4b, whose frame went from 531 to 557 px). `DESIGN.md` has it under "Widths at 1024". No other notice in a mockup changed.

### What broke

Nothing.


## The Contest Planner's five points

The five points are applied to `EXPERIENCE.md`, `DESIGN.md` and the four mockups, each marked "(Contest Planner)". The checks are clean again: links, tables, components, states and section citations in both documents (142 citations in `DESIGN.md`), and the five mockup pages parse. Every changed section was rendered at 1024 in headless Chrome, and no frame overflows sideways. Nothing is committed.

### What changed, by point

1. **The deadline in a decision's row.**
   - `EXPERIENCE.md`: a new row in the formats table for the short form ("Today, December 11"; "Sunday, December 13"), the row above it now speaks of the opened decision only, and `decision-row` names the short form.
   - `DESIGN.md`: `decision-row`, the budget, the table by state, the widths.
   - Mockups: all 30 deadlines in decision rows are in the short form (22 in Home, 4 in Decision section 4, 4 in Tasks section 6). The opened decision keeps "Sunday, December 13, 2026". Five captions follow.
2. **The first-view rule.** `DESIGN.md`: the rule's two bullets (a fresh list under a one-line banner; the failure notice and a row marked as failed are exempt), and the paragraph "Whether the rule holds", rewritten on the new values. `EXPERIENCE.md` says the same in the Responsive table and above the banner table.
3. **Task check 2.**
   - `EXPERIENCE.md`: the address is text to copy and never a link; the line under it reads "Opened by itself in a browser, this address is refused with status 401, because the call needs the account. The README has the full command."; on the online demo the full command stands in the address's place, with "Copy the command" and the line "This is the full command, with the demo's shared account. Opened by itself in a browser, the address is refused with status 401, because the call needs the account." The condition, the test of the license unit, is said once, in a paragraph under "What the reader can do in a `task-check`". A row is added to "Online Demo and Local Install". All of the wording is listed as a working default.
   - `DESIGN.md`: `task-check` names the command and says that neither it nor the address is a link.
   - `key-task-checks.html`, sections 2 and 3: the command `curl -u "demo:demo-password" "https://demo.example/ocudocket/api/v1/lots/next-expiring?part=Candy%20Canes"`, with the account, the host and the query outlined as stand-ins, "Copy the command", and the demo's line.
4. **The four tasks' names.** Steps 5 to 8, the four ways in and the titles of task checks 1, 2 and 4 read "Supplier performance KPI", "Next-expiring lot API", "Humidity alerts" and "Warehouse dashboard", in `EXPERIENCE.md` (the steps table, `task-way`, `task-check`, the state "The four tasks", the build-step table, UJ-3, and the two rows of "Words never used" that the names touch) and in every guide strip of the four mockups (16 strips), the four ways in (Home 2) and the titles (Tasks 1, 2, 3, 4 and 8). Task check 3 keeps its title.
5. **Changes stopped on the online demo.** The row in "Online Demo and Local Install" says that a press whose action failed counts as a change, so a fresh start is due and the state clears with it.

### New measured values

| What | Value | Measured in |
| --- | --- | --- |
| First decision row | 93 high (was 119) | Home 1 |
| First decision ends, full plan, step 1 | 561 (was 587); spare 207 | Home 1 and 6 |
| First decision ends, must-ship, step 1 | 696, unchanged; spare 72 | Home 3 |
| First decision ends, after an Approve | 639 (was 665) | Decision 4 |
| First decision ends, finish state | 579 (was 605) | Tasks 6 |
| Guide hidden | First ends at 290, last at 709; "To do and watch" starts at 746 | Home 7 |
| Widest short deadline drawn | "Saturday, December 12", 202 of 264 px; "Today, December 11" in `body-strong`, 181 px | Home 1 |
| Longest short deadline | "Wednesday, September 30", 231 of 264 px in `body`, one line; "Today, September 30", 187 px in `body-strong` | Set into the column of Home 1, in the browser |
| Under a one-line banner with a button | 630 (full plan), 765 (must-ship) | The banner of To do 9d set under the header of Home 1 and 3 |
| Under a one-line banner with no button | 612 and 747 | The same composite |
| Guide strip | 271 at step 1 and 245 at steps 2 to 8, unchanged. No step label wraps: the four steps of Part 2 stay on one row, with 62 px to spare when one is current | Every strip; Decision 6 |
| Longest "Next" line beside a button | "Check task 1: supplier performance KPI.", 347 of 393 px, one line | Decision 6 |
| The full command in task check 2 | Three lines in its box, 112 px high; the line under it takes two lines | Tasks 2 and 3 |

**The first-view rule holds**, in both build states, on a fresh list under a one-line banner: by 138 px in the full plan and by 3 px in the must-ship state, where the first decision carries the "Next step" pill and its title takes two lines. No mockup draws that state; the two values are from the composite.

### Broke, or needs a ruling

Nothing broke. Four points need a ruling:

1. **The "Next" lines of steps 5 to 8.** I changed them with the labels, so that a label and its line agree: "Check task 1: supplier performance KPI.", "Check task 2: next-expiring lot API.", "Check task 3: humidity alerts.", "Check task 4: warehouse dashboard." The ruling names the steps, the ways in and the titles, not these lines.
2. **"In place of" or "also".** On the online demo I drew the full command in the place of the bare address, as the ruling says. PRD FR-48 says that task check 2 "also shows" the command. If "also" is meant, the address box stays and the command stands under it.
3. **The words of task check 2.** Both lines and "Copy the command" are mine, as working defaults. On the demo the line does not send the reader to the README, because the command is there. The form of the command (`curl -u`) follows no source: the README's own command is not written yet.
4. **A decision due today, opened.** Its deadline keeps the full form, "Today, Friday, December 11, 2026", in the 24-pixel figure style, in a column 348 px wide. It is not drawn and not measured, and it will most likely take two lines there.

Left as they are, on purpose: the headings of the mock sections and the index ("Task check 1, supplier on-time") describe what a section draws and are not on-screen wording; the dashboard's name in Tasks 4, "Warehouse KPIs", is a stand-in; and the KPI tile, the strip's storm warning and the heading "Warehouse KPIs" keep their names.


## Two more rulings of the Contest Planner

Both are applied to `EXPERIENCE.md`, `DESIGN.md` and the mockups, marked "(Contest Planner)". The three settlements of the part above are accepted and stand. The checks are clean again (146 section citations in `DESIGN.md`), the changed sections were rendered at 1024, and nothing is committed.

### What changed

1. **The restore notice has no button.**
   - `EXPERIENCE.md`: in the banner table, order 2 has no "Close" and goes away by itself at the reader's next change. Where the rule is stated (the Responsive table and above the banner table), it now names this notice as the banner the rule is measured with, and says that the automated first-view test runs on a fresh list twice, with no banner and with the notice.
   - `DESIGN.md`: `banner` and its Mockup cell; the rule's first bullet; "Whether the rule holds", rewritten on 612 and 747; the banner's rows under "What spends the spare" and "Widths at 1024".
   - `key-todo-settings.html`, section 9d: the button is gone, and the caption says how the notice goes away.
2. **A decision's deadline has one form wherever it shows.**
   - `EXPERIENCE.md`: the formats table has one row, "A decision's deadline", for the row and the opened decision; the row for "Today," with the full date is gone; `decision-detail` names the short form. Every other date an opened decision shows keeps its year.
   - `DESIGN.md`: `decision-detail`, and its row under "Widths at 1024". "A deadline that is today … has to be measured again" is gone from that row.
   - `key-decision.html`: the deadline reads "Sunday, December 13" in sections 1, 2, 7 and 9 (section 3 draws no deadline). One sentence is added to the caption of section 1.

### New measured values

| What | Value | Measured in |
| --- | --- | --- |
| The restore notice, with no button | 51 high (was 69 with its button); its sentence is 644 px of 940, one line | To do 9d |
| First decision under the notice | 612 in the full plan, 747 in the must-ship state | The notice of To do 9d set under the header of Home 1 and 3 |
| The deadline of an opened decision, short form | "Sunday, December 13", 258 of 348 px in the 24-pixel figure style, one line | Decision 1, 2, 7 and 9 |
| The longest short form in that place | "Wednesday, September 30", 315 of 348 px, one line. A deadline that is today, "Today, September 30" after its clock, stays on one line as well | Set into the place in Decision 1, in the browser |

The first-view rule holds on a fresh list under the notice: by 156 px in the full plan and by 21 px in the must-ship state. With no banner it holds by 207 and by 72. No mockup draws the notice above a first view; the two values are from the composite.

### What broke

Nothing. What is still to be measured in `DESIGN.md`: the header of a local install, and the first view with the notice once a mockup or the screen draws it.


## The Contest Planner's six small items

All six are applied. The checks are clean again (147 section citations in `DESIGN.md`), the five mockup pages parse, every changed section was rendered at 1024, and nothing is committed. `mockups/ocudocket.css` and `mockups/STYLESHEET.md` only gained lines: one comment, and one section.

### What changed

1. **The item on the sign-in's account** (`EXPERIENCE.md`, "For the architecture", item 6). It is headed "The sign-in uses the account the installer makes." and says only that the installer makes the account and that the screen signs in with it through the platform's tokens.
2. **One story in the four mockups:** the visitor approves "stop buying" on Monday, December 21, 2026, 10:14 AM EST and then confirms "Remove expired stock" at 10:16 AM EST, and no other visitor acts.
   - `key-decision.html`: the head comment and the intro tell the story. Section 6, the decision log, comes after the Confirm: its header reads "10:21 AM EST", and its entries are the visitor's Confirm of "Remove expired stock" (10:16 AM, "Confirmed: 7 lots") above the approval (10:14 AM). The other visitor's 10:11 AM entry is gone. Section 7 reads "10:21 AM EST". Section 5's caption gives the Confirm's time. Section 6b says that it is a variant outside the story. Sections 1, 2 and 9 still read "Not due", and section 4 "10:19 AM EST".
   - `key-task-checks.html`: the head comment and the intro tell the story, every header reads "10:21 AM EST" (seven of them), and section 4's caption says that the reader confirmed the job. Section 6, the finish, no longer shows the Approve's notice or the "Changed" pill on the count: the Confirm was the next action, and a notice stays only until then.
   - `key-todo-settings.html`: left as its own stories, and it says so in the intro and in the captions of sections 3, 5 and 7.
   - `key-home.html`: already before any change; nothing to fix.
   - `EXPERIENCE.md`, the judge's route: the two cells that cite Decision 6 and Tasks 4 say what the mockup draws beyond the clean route.
3. **The stylesheet and its guide.** `STYLESHEET.md` opens with "READ THIS FIRST: this stylesheet is of 2026-11-29, and parts of it must not be built": the two documents win, and a table of 19 rows names what is gone with the classes that still carry it. Besides the eleven things named in the brief it lists the countdown, the warning and the reset offer in `demo-reset-info`; the dotted underline (`.affects`) and bold figures in sentences; the marker before a button or a link (`.next-step`); a `button-secondary` that cannot be used; "Updating…" in a tile; "At the last reset" in a task check; the large-amount step for Settings; and a row and a "stale" pill for each feed in the health view. `ocudocket.css` has one comment under its `@charset` line that points there. Both documents now name that section where they describe the mockups.
4. **"Data feed health"** in place of "Data feeds": 12 places in `EXPERIENCE.md`, the entry in Home 2 and 7, the title, heading and captions of To do 8, and the index. `health-view` and "Weather feed" are unchanged.
5. **Old task labels in prose:** the index ("Task check 1: the supplier performance KPI"), the headings of Tasks 1 and 4, and the tile sentence in `DESIGN.md`, which now names the tile, "the on-time share by supplier".
6. **The reset command:** checked. Neither document says that the guide's line names a reset command. The line reads "Everything has been decided. The README says how to reset."

### What broke, and what follows from the story

Nothing broke. One measured value moved, because the story changed what Tasks 6 draws: with no notice above the count, the first decision there ends at 475, not 579. `DESIGN.md`'s table by state has the new value, and its two last rows are now described as states that are not first views. The first-view rule and its values are untouched. The header's free room is the same with "10:21 AM EST" as with "10:19 AM EST", 45 px.
