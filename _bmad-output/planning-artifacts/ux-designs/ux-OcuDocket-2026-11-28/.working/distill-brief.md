# Distill brief: OcuDocket UX spines (2026-11-28)

Shared brief for two writers working at the same time. One writes `DESIGN.md` (how it looks). The other writes `EXPERIENCE.md` (how it works). The two documents are peer contracts that downstream work (architecture, epics and stories, the build) reads directly, so they must use the same names for tokens and components. This brief fixes those names.

Paths below are relative to the run folder:
`_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/`

The skill that defines the two documents is at `.claude/skills/bmad-ux/` ("the skill folder").

## What to read

| File | Why |
| --- | --- |
| `.memlog.md` | The canonical record of what the owner decided today. Owner decisions win over everything else. Read it first, in full. |
| `.working/direction-ocu-family.html` | The look the owner picked, rendered on the real screen content. The source for every visual value and for the layout. Read it in full (CSS and markup). |
| `imports/logo.md` | The owner's logo: what it shows, where the files are, sampled colors. |
| `.working/source-extract.md` | A cited digest of the five source documents (PRD, PRD addendum, brief, brief addendum, handoff): people, journeys, surfaces, requirements with UI consequences, the 17 notes addressed to the UX work, open items, gaps. Read it in full. |
| The sources themselves, when you need exact wording | `../../prds/prd-OcuDocket-2026-11-28/prd.md` and `addendum.md`; `../../briefs/brief-OcuDocket-2026-11-28/brief.md` and `addendum.md`; `../../../../docs/handoff/ocudocket-bmad-handoff.md`. The PRD and its addendum win where sources differ. |
| `.working/reference-uis.md` | Survey of the owner's two earlier products. OcuDocket's look is their sibling, and OcuTalon's guide is the model for OcuDocket's guide strip. Use the OcuTalon sections. |
| `.working/directions-brief.md` | The content the mock was rendered from. Its wording of titles, guide steps and button labels was a placeholder, not a decision. |
| Skill folder `SKILL.md` | Sections "The DESIGN.md spine" and "The EXPERIENCE.md spine": the required shape of each document. |
| Skill folder `references/design-md-spec.md` | The rules for `DESIGN.md` front matter and section order. |
| Skill folder `assets/design-example-*.md` (three files) | Shape examples for `DESIGN.md`. Read every one if you write `DESIGN.md`. |
| Skill folder `assets/experience-example-*.md` (two files) | Shape examples for `EXPERIENCE.md`. Read every one if you write `EXPERIENCE.md`. |
| Skill folder `references/validate.md` | The rubric the documents will be checked against. Run its "Pass 1, mechanical coverage" checks on your own document before you finish. |

Do not read or search the repository's `irislib/` or `irissys/` folders.

## Owner decisions on record (2026-11-28)

1. Audience: the UI is fine-tuned for the contest judges. They should see the main features and run the tests in 5 minutes or less. It should look sleek and modern.
2. "The tests" are the four contest tasks plus the demo script, as one judge's route on the screen: approve a decision and watch the data change, then check each of the four tasks. Five minutes is the budget for the whole route.
3. Form factor: tablet first, as the PRD says (1024 by 768 and 768 by 1024, by touch). On a laptop the same layout sits wider or centered. No change to the PRD.
4. The judge's route is a guide strip on Sam's screen, in the manner of OcuTalon's demo guide. It carries the demo script steps, then the four tasks, and advances from what the judge actually did. It is shown on the online demo and on a local Docker install, with a switch to hide it and see the screen as Sam would. This extends PRD FR-36, which has the demo script on the online demo only and leaves the four tasks to the README.
5. Look: the "Ocu family" direction as rendered in `.working/direction-ocu-family.html`. Teal means action. Orange-red means the deadline is today, and otherwise appears only in the logo and wordmark.
6. Logo: supplied by the owner, in the repository's `logo/` folder. The header carries the mark and a two-tone wordmark.
7. Color modes: follow the device's light or dark setting, with a header control to choose System, Light or Dark.

Everything else is either stated by the sources or is an assumption.

## The assumption rule (fast path)

The owner chose a fast path: draft now, mark every guess, and rule on the guesses afterward one at a time. So:

- Where the owner (the memlog) or a source decides something, write it as decided and cite the source briefly (for example "PRD FR-9").
- Where neither decides it and the document cannot be useful without an answer, choose the most defensible answer and tag it inline as `[ASSUMPTION UX-D1]`, `[ASSUMPTION UX-D2]` … in `DESIGN.md`, or `[ASSUMPTION UX-E1]`, `[ASSUMPTION UX-E2]` … in `EXPERIENCE.md`. Prefer, in this order: what the picked mock shows; what the PRD's wording implies; what OcuTalon did (the owner pointed to it and picked its family look).
- Never present a guess as decided. Never invent product facts, figures or requirements. If something is missing and no defensible assumption exists, record it as a gap.
- End your document with a section "Open items" that lists every assumption by its tag with one line each, then any gaps, then any change the document asks of the PRD.

The defaults below are assumptions already agreed between the two writers, so both documents say the same thing. Tag them where you use them.

| Topic | Shared default (tag as an assumption) |
| --- | --- |
| UI system | None mandated. Components are hand-built from the `DESIGN.md` tokens, as in OcuTalon. The front-end framework is the architecture's decision (PRD §11 Q8). |
| Main design case | The documents describe the full plan (build steps 0 to 4: 5 decisions, 3 jobs, 1 storm warning, Undo, the as-of date switch). The must-ship state (build steps 0, 1, 2a: 2 decisions, nothing due today, 2 jobs, no storm warning, no Undo, no switch) is specified as a named state of every surface it changes. |
| How a decision opens | As the picked mock shows it. Describe exactly what the mock does, and tag it. |
| Upright tablet (768 by 1024) | One column in the fixed order: header, guide strip, decision count, decision list, "To do and watch", warehouse KPIs, ways into the four tasks, decision log and settings entries. |
| Laptop | The tablet layout, centered, with a maximum content width. |
| Guide mechanics | As OcuTalon: a step completes from real state, never from the click alone; "Show me" moves to the target and never performs the action; the guide is on by default on the online demo and on a local Docker install; hiding it is remembered in the browser; a finish state restates what was seen. |
| Guide steps 5 to 8 | Each lands on a check for one contest task that shows the expected answer and the figure on the screen side by side. |
| Live updates | The screen refreshes by itself when another session or the MCP server acts, by polling. |
| On-screen titles | The decision and job titles are plain sentences, as in the mock. The PRD's kind names (Shipping rule, Stop buying, Short today, Order short parts, Move suppliers) stay as document vocabulary. |
| Addressing Sam | The screen addresses the reader as "you". |
| The large-amount step | A step that names the option and its amount, with one button to agree and one to go back. The word "Confirm" is not used for it (PRD §3 reserves "Confirm" for jobs). |
| Voice | As OcuTalon: numbers first, cause second, choice third; plain sentences; no exclamation marks, emoji or hype words; every failure says what to do next and that nothing was changed. |
| Accessibility floor | The PRD's targets (18 pixel body text, 44 pixel touch targets, WCAG 2.1 AA contrast), plus the family's floor: full keyboard operation, a visible focus ring, color never the only signal, text zoom to 200%, reduced motion honored. |
| Number and date formats | Dollars with cents where the source has cents; units with thousands separators; shares to one decimal place; dates with the weekday in long US form; clock times in the browser's time zone, labeled. |
| Scope of this UX work | Sam's screen and everything on it. Out: the assistant demonstration's own interface (only its link and label are in), the README, the install's terminal output, the Open Exchange listing, the video, the printable Monday briefing and the phone layout (PRD build step 7). |

## Naming contract

### Color tokens (`DESIGN.md` front matter, group `colors`)

Use exactly these names, taken from the picked mock's CSS. Light values under the plain name; dark values under the same name with the suffix `-dark` (as the shadcn example does). Hex values come from the mock's CSS comment.

`canvas` · `surface` · `sunken` · `header` · `line` · `line-strong` · `ink` · `ink-muted` · `action` · `action-hover` · `on-action` · `action-ink` · `action-soft` · `focus` · `orange` · `orange-ink` · `success-ink` · `success-soft` · `warning-ink` · `warning-soft` · `neutral-soft` · `scrim` · `shadow`

Also record the four logo colors as `brand-navy`, `brand-teal`, `brand-orange`, `brand-offwhite` (reference only; logo and large graphics).

`EXPERIENCE.md` refers to a color as `{colors.action}`, `{colors.orange}` and so on, and only where the behavior depends on it.

### Typography, radii and spacing tokens

`DESIGN.md` names these from the mock (its type classes begin `t-`). `EXPERIENCE.md` does not reference typography, radius or spacing tokens by name; it says "the display style" in words if it must.

### Component names

Both documents use exactly these names. `DESIGN.md` gives each a visual specification (front matter `components` plus the Components section). `EXPERIENCE.md` gives each a behavioral specification (Component Patterns). If you find you need a component that is not here, add it, and list it in your reply under "Added components" so the other document can be brought into line.

| Name | What it is |
| --- | --- |
| `app-header` | The bar at the top: logo mark, wordmark, as-of date, guide switch, next reset time (online demo), theme control |
| `guide-strip` | The judge's route under the header: its two parts, the eight steps, the "Next" line and its one button, the finish state |
| `guide-step` | One step in the guide strip, in its three states: done, current, upcoming |
| `decision-count` | The count of open decisions and the line saying who decides |
| `deadline-group` | A group heading in the decision list: Today, This week, Later |
| `decision-row` | One decision in the decision list |
| `decision-detail` | An opened decision |
| `option-block` | One option inside an opened decision, with its label (recommended option, cautious option, leave as is), effect and reason |
| `assumption-note` | A plain sentence beside a number saying what the data cannot show |
| `figure-link` | The way to open what is behind a figure |
| `figure-rows` | The rows, the two figures, or the week-by-week table that a figure-link opens |
| `large-amount-step` | The step that names the option and its amount and waits for agreement |
| `progress-line` | The line shown while an action runs |
| `result-notice` | What changed, in numbers, after an action |
| `todo-strip` | The "To do and watch" part of the screen |
| `job-row` | One job in the strip, with its Confirm action |
| `warning-row` | One warning in the strip (the storm warning); no action |
| `kpi-tile` | One warehouse KPI |
| `kpi-definition` | What a KPI counts, one step from the tile |
| `task-way` | A way into one of the four contest tasks |
| `task-check` | The view a task-way or a guide step opens: the task's expected answer beside the figure on screen |
| `decision-log` | The record of approved decisions and confirmed jobs |
| `log-entry` | One entry in the decision log, including its undone, failed and MCP server variants and the Undo control |
| `pack-list` | The plan a "short today" decision produces |
| `settings-panel` | The seven settings with their values; only the minimum days can be changed |
| `health-view` | The state of each data feed |
| `banner` | A full-width message: a reset is in progress, the online demo was reset, data is stale |
| `status-pill` | A small labeled state: Job, Warning, Recommended option, Done, chased, confirmed, undone, stale, recorded |
| `button-primary` | The filled action button (Approve, Confirm, Show me, agree) |
| `button-secondary` | The outlined button (Hide guide, go back) |
| `theme-control` | The System, Light or Dark choice in the header |
| `date-switch` | The control that switches the as-of date (build step 2b) |
| `demo-reset-info` | Next reset time and the reset offer on the online demo |
| `sign-in` | The sign-in on a local install |

## Rules for both documents

- The documents hold design and experience decisions. They do not restate the PRD: cite requirement IDs and journey names instead of copying requirements, personas or scope.
- Use the PRD's glossary words exactly (see `source-extract.md` section 8). Journey names are the PRD's, verbatim.
- US spelling. Plain, direct sentences. No exclamation marks.
- Do not paste or quote InterSystems source code. Cite a class or method by name if needed.
- Write only your own document. Do not change any other file.
- Keep the front matter `status: draft` and `updated: 2026-11-28`.
- The spines win where a mock or an import disagrees with them. State that once, in the place the skill's shape asks for it.
- The mock file will later move to `mockups/direction-ocu-family.html` in the run folder. Link to it by that path where a section is illustrated by it.
