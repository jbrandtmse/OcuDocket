# Layout extraction and gap closing (2026-11-29)

For two editors working at the same time: one edits `DESIGN.md`, the other `EXPERIENCE.md`. Four sets of full-size mockups were rendered from the two documents with one shared stylesheet. Drawing them exposed gaps and small contradictions. This pass folds what the mockups settled back into the documents, closes the gaps, and links each section to the mockup that illustrates it. The documents remain the contract: after this pass a builder should be able to work from the documents alone and find the mockups agreeing with them.

Paths are relative to the run folder:
`_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/`

## Read

- Your own document, in full, and the other document's sections that describe the same components.
- The mockups: `mockups/index.html`, `mockups/key-home.html`, `mockups/key-decision.html`, `mockups/key-task-checks.html`, `mockups/key-todo-settings.html`. Each section has a caption naming the state and the governing parts of the documents, and any stand-in is marked. Read the markup and captions; open them in a browser if you want to see them (open your own tab and close it).
- `mockups/ocudocket.css` and `mockups/STYLESHEET.md`: the shared stylesheet built from `DESIGN.md`, and its guide.
- `.memlog.md`: the owner's rulings, if you need to settle a doubt. The owner's rulings win.

Do not read the repository's `irislib/` or `irissys/` folders.

## A. Decisions fixed here, so both documents say the same thing

These settle the points where the renderers found the documents silent, apart, or impractical. They are facilitator decisions under the owner's rulings; in `EXPERIENCE.md` add each new one to the list "Working defaults not ruled on singly".

| # | Point | Decision |
| --- | --- | --- |
| 1 | Time zone on clock times | The zone's short name follows each clock time, as `EXPERIENCE.md`'s format rule says: "10:30 AM EST" in December. The header's reset readout puts "Next reset 10:30 AM EST" on its label line and "in 16 min" as its value, as the mockups draw it. |
| 2 | The as-of date control in the header | The label line reads "Data as of", a middle dot, then the link "Change date". The whole readout is the link. Before build step 2b there is no link. |
| 3 | KPI definitions the PRD requires to be shown (late sales orders, FR-27; supplier on-time, FR-24) | On the home view each shows as one muted line of definition inside its tile, always visible. The full definition is one tap away, like every other KPI's. No definition panel is open by default on the home view (the mockup's open panels left a row 488 px high and mostly empty). Inside a task check the definition is shown as the task check specifies. |
| 4 | `health-view` | Labels over values, as `DESIGN.md` and the mockup draw it: per feed, "Last good reading" or "Last load" with its time, and the errors over the last 24 hours by type. `EXPERIENCE.md`'s sentences are used for the stale and error states. |
| 5 | A `job-row`'s figures | They always state the current selection (as `EXPERIENCE.md` says), so the closed "Remove expired stock" row reads 7 lots · 3,325 units · $19,302.50 with its selection sentence, not the 8-lot total. |
| 6 | A job that still has rows after a Confirm | The `result-notice` sits above the row's action line and does not replace it, so the remaining rows can be selected and confirmed without waiting for the notice to go. |
| 7 | Links that stand alone | A link that is not inside a sentence ("See the decision", the dashboard link, "Definition", a `figure-link`) has a touch area at least 44 px high. A link inside a sentence is exempt. |
| 8 | A fact with both an assumption note and links to its rows | The note stays beside the fact; the links sit under the fact's text, in one line, as `mockups/key-decision.html` section 1 draws it. |
| 9 | Tabular numerals | On figures only: money, counts, shares, dates and times in columns and readouts. Not on running text, because Inter's tabular setting also widens hyphens ("on-time"). |
| 10 | The "Next step" marker in an opened decision | At step 2 it sits on the recommended option's label line; once the reader is ready to approve (step 3) it sits above the Approve button. Both are drawn in `mockups/key-decision.html` section 1 and 1a. |
| 11 | "About 5 minutes" | Stays in the guide's label line at every step. |
| 12 | Things that need build step 6 | The assistant link, and the third "More to try" item on the online demo, are present only when build step 6 is. Say what stands in their place before it. |
| 13 | Measured heights | The stylesheet built from `DESIGN.md` measures: guide strip 271 px at step 1; the first decision ends at 561 px in the full plan, 696 px in the must-ship state, and 615 px on the upright tablet (768 by 1024). A banner without a button is 51 px. Where `DESIGN.md`'s budget says 562, 697 or 49, use the measured figures, and correct the one token behind the 1 px difference (the label on the decision row's second line needs a line height of 26, not 20, for the 94 px row) or state the row as 93. |
| 14 | Undo | The Undo control in a `log-entry` is a `button-secondary` in the action tone, in both documents. |

## B. Wording that is missing

`EXPERIENCE.md` owns the words. The renderers found no on-screen wording for the items below and used the mockup's or composed from the PRD. For each, `EXPERIENCE.md` must now give the wording, in the product's voice and vocabulary. Start from what the mockups show where it is sound; correct it where it is not. Do not invent figures.

- The one-line (list) form of the recommended option for "Order the parts that will run short", "Move orders away from unreliable suppliers" and "Keep or relax the 3-week shipping rule".
- The KPI tiles "Shippable stock" and "Humidity now": their names, unit words and source line; the on-time tile's setting line.
- The storm warning's sentence and its category line; the packaging lot's assumption note; the pack-first list's result notice.
- Each task check's one line saying what the contest task asks; the layout order of task check 2; the label of the button that copies the API address.
- In a `log-entry`: how "who decided" and the channel read on Sam's own screen; what a job's "option chosen" says; what the Undo's own entry says.
- The name of a Settings change as it appears in the large-amount step and in its `log-entry`; the "affects" line of each of the seven settings; the shelf life left at 21 days (the mockup shows "17 days" as a stand-in: confirm it from PRD FR-13's own arithmetic or leave it out).
- The names of the data loads in the health view.

## C. What stays open

Keep these as open items, in the place your document lists them, each with who can close it:

- The recorded humidity sample's values (start, length, peak, time recorded): no source gives them. Owner or PRD.
- The API's address and response format for the next-expiring-lot call, and the dashboard's name: the architecture.
- The values and expiry dates of the expired lots the sources do not list one by one: the data, at build time.
- The texts of the KPI definitions beyond what the PRD states: the PRD (FR-28).
- The mark alone with a transparent ground or as a vector file: the owner.

## D. Links to the mockups

In both documents, at each section or table row that a mockup illustrates, add an inline relative link naming what it shows, for example `[the first view at 1024 by 768](mockups/key-home.html)` with the mockup's section number in words ("section 1"). Link `mockups/index.html` once near the top as the way in. Keep the existing link to `mockups/direction-ocu-family.html`, described as the record of the look as first picked, and say that the key-screen mockups supersede it where they differ. Say once, where the document already says it, that the documents win over any mockup. Do not link `.working/` files.

## E. Rules

- Edit only your own document. Keep its structure, style and length discipline: this pass should add little bulk. Prefer correcting a table cell to adding a paragraph.
- No `[ASSUMPTION` tags. New working defaults go in `EXPERIENCE.md`'s list "Working defaults not ruled on singly", one line each.
- Keep `status: draft`; the facilitator sets the final status.
- After editing: in `DESIGN.md`, confirm the front matter parses as YAML and every `{group.token}` reference resolves; in `EXPERIENCE.md`, confirm every token reference names a key in `DESIGN.md`'s front matter and every mockup link points at a file that exists.
- Use US spelling and plain sentences.

## What to send back

At most 200 words: what you changed, by section; the document's length now; anything in sections A to D you could not apply and why; and what remains under open items.
