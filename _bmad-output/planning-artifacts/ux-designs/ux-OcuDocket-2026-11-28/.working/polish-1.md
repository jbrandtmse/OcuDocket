# Polish pass (2026-11-29)

For two editors, one per document: `DESIGN.md` and `EXPERIENCE.md`. Each document has had an editorial structure review and an editorial prose review. This pass applies them. It is the last pass before the documents are marked final.

Paths are relative to the run folder:
`_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/`

## The reviews

| Document | Structure findings | Prose findings |
| --- | --- | --- |
| `DESIGN.md` | `review-structure-design.md` | `review-prose-design.md` |
| `EXPERIENCE.md` | `review-structure-experience.md` | `review-prose-experience.md` |

Read both reviews of your document in full, then your document in full, then apply. Line numbers in the reviews are the file's at review time; apply the structure changes first, then the prose changes at their new places.

## Ground rules

1. **Content is sacrosanct.** These are editorial changes: where things sit, how many times they are said, and how they are worded. No decision, rule, figure, token, on-screen string or requirement citation may change in meaning or be lost. If applying a finding would change what the document decides, do not apply it, and list it in your reply.
2. **The owner's rulings win.** They are in `.memlog.md`. If a review's suggestion conflicts with one, the ruling stands.
3. **Fixed text.** Token names and front matter keys, component names, requirement IDs, and on-screen strings in quotation marks are not copy-edited. An on-screen string that the prose review shows breaks the document's own voice rules or is ambiguous may be corrected, and you list each such correction in your reply.
4. **Locked shape.** `DESIGN.md`: YAML front matter, then Brand & Style, Colors, Typography, Layout & Spacing, Elevation & Depth, Shapes, Components, Do's and Don'ts, then Open items, in that order; no front matter key removed or renamed (reordering component entries and adding comment lines is allowed). `EXPERIENCE.md`: its top-level sections keep their names and their order.
5. **US spelling, plain direct sentences.** The documents leave out the serial comma in simple lists and use it where items are long; keep that.

## Which findings to apply

- **Apply** every CUT, MERGE, MOVE and CONDENSE row, every definite prose row, and every minor fix, unless a ground rule forbids it.
- **PRESERVE** rows: leave those passages as they are.
- **Prose rows phrased "Consider: …?"**: apply the suggested wording if your document, the other document, the mockups or the stylesheet (`mockups/ocudocket.css`) confirm the meaning it assumes. If they do not, leave the passage and list the row in your reply.
- **QUESTION rows** are decided here:

| Document | QUESTION row | Decision |
| --- | --- | --- |
| `DESIGN.md` | A pointer sentence at the top of Components naming where the rest of a component's specification is | Apply |
| `DESIGN.md` | Name the front matter state key in code type where each state is described | Apply |
| `DESIGN.md` | Retitle or split third-level headings (Icons, Motion, the upright tablet table) | Apply |
| `DESIGN.md` | Keep only the visual consequence where behavior is also stated in `EXPERIENCE.md`, and cite it | Apply, keeping a clause wherever the rule explains a look |
| `DESIGN.md` | Gather the measured-fit figures into one "Measured at 1024" block | Apply |
| `DESIGN.md` | One opening sentence saying the document departs from the PRD in the places listed under Open items | Apply |
| `DESIGN.md` | Move `assumption-note` and `large-amount-step` to another component group | Do not apply |
| `DESIGN.md` | Drop the logo table's rows for files not used on the screen | Do not apply: the logo review asked for every file to have a stated use |
| `EXPERIENCE.md` | Reorder the document's own sections so The Guide follows State Patterns | Do not apply: the guide is the owner's main ask and stays early |

## Terms both documents share

The structure reviews ask for one name per thing. Use these in both documents, and define each once in the document's reading key:

| Thing | The one term |
| --- | --- |
| The area a finger or pointer can press | "touch target" (the PRD's term) |
| The person using the screen, whether Sam or a judge | "the reader"; "Sam" only where Sam in particular is meant |
| The layout under 1024 pixels wide | "the upright tablet layout" (768 to 1023 pixels wide) |
| The column a view takes over | "the main column" (`EXPERIENCE.md`'s term); `DESIGN.md` drops "view frame" |
| `mockups/direction-ocu-family.html` | "the record mock" |
| The four key-screen mockup files | "the key-screen mockups", with the short names Home, Decision, Tasks and To do |
| A state's name | The label in `EXPERIENCE.md`'s State Patterns, word for word, wherever either document names that state. `EXPERIENCE.md`'s editor makes the "States" column of Component Patterns match; `DESIGN.md`'s editor uses the same labels beside the state keys. If the State Patterns label is renamed during this pass, the other document will be brought into line afterward; report any label you change. |
| The two build states | "the full plan" and "the must-ship state" |
| The two dates | "the snapshot date" and "the Monday date" |

## When you finish

- Keep `status: draft`; the facilitator sets the final status.
- `DESIGN.md`: confirm the front matter parses as YAML (use a YAML loader) and every `{group.token}` reference resolves to a front matter key. `EXPERIENCE.md`: confirm every token reference names a key in `DESIGN.md`'s front matter. Both: every relative link points at a file that exists; every internal `#anchor` link points at a heading that exists; no `[ASSUMPTION` tag.
- Reply with at most 250 words: the count of findings applied, declined and left (with one line of reason for each declined or left); any on-screen string you corrected; any State Patterns label, heading or anchor you renamed; the document's length before and after; and the result of the checks.
