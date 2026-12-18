# Key-screen mocks brief (2026-11-28)

Shared brief for four renderers. Each renders one HTML file of full-size mockups for OcuDocket, in the look and typefaces the owner chose, from the two finished UX documents. The documents are the contract; the mocks illustrate them. All four files use one shared stylesheet, so they match.

Paths are relative to the run folder:
`_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/`

## Read

| File | Use |
| --- | --- |
| `mockups/STYLESHEET.md` | How to link and use the shared stylesheet: class names, markup snippets, dark mode, the upright layout, the header with the logo mark. Read it first, in full. |
| `mockups/ocudocket.css` | The stylesheet itself. Consult it for exact class and part names. Do not edit it. |
| `EXPERIENCE.md` | How the product works. The authority for every string on the screen and for every state. Read the sections your set needs (named in your task) in full: at least "Voice and Tone", "The Guide", and the rows of "Component Patterns" and "State Patterns" for the components you draw. |
| `DESIGN.md` | How it looks. Read the body sections "Layout & Spacing" and "Components" for the components you draw, and the layouts under 1024 pixels wide. |
| `.working/source-extract.md`, section 5B and section 4 | The real figures of the five decisions, the jobs, the storm warning and the KPIs. For exact rows and figures not in the digest, open the PRD and its addendum: `../../prds/prd-OcuDocket-2026-11-28/prd.md` and `addendum.md`. |
| `.memlog.md` | The owner's rulings, if you need to settle a doubt. |

Do not read the repository's `irislib/` or `irissys/` folders.

## Rules

1. **One file each**, written to `mockups/` under the name given in your task. Link the stylesheet as `ocudocket.css` (same folder). No JavaScript. No network requests. No external fonts or images other than the logo icon by the relative path the stylesheet guide gives.
2. **Use the stylesheet's classes only.** No inline colors, sizes or fonts on product elements. A small `<style>` block is allowed for the mock page's own captions and spacing. If you need a class the stylesheet lacks, or one is wrong against `DESIGN.md`, add the rule in a separate `<style>` block headed with the comment `ADDED: missing from ocudocket.css` and list it in your reply. Do not work around a gap silently.
3. **Every string comes from `EXPERIENCE.md`**, word for word, with its placeholders filled from real figures. Every figure comes from the sources. Do not invent wording, figures, rows, names or dates. Where the sources do not give a value the mock needs, show the element with a visibly marked stand-in and say so in that section's caption. The product's vocabulary is fixed: "Approve" for a decision, "Confirm" for a job, "decision", "job", "warning", "To do and watch".
4. **The scenario.** The supplied dataset on the default as-of date: "Data as of Friday, December 11, 2026". Online demo unless your task says local install. The reader has the guide on. Clock times on the screen carry a time zone short name as `EXPERIENCE.md` specifies; use Eastern Time and morning times on a Monday (for example 10:14 AM ET), and "Next reset 10:30 AM ET · in 16 min" in the header where the header is shown in an ordinary state.
5. **Frames.** Use the stylesheet's frame classes. A first view goes in an exact 1024 by 768 or 768 by 1024 frame so the fold is honest. Longer views go in a fixed-width frame of natural height.
6. **Page structure.** A neutral page with a title, one line saying what the file shows, then numbered sections. Each section has a heading, a caption saying what state is shown and which parts of `EXPERIENCE.md` and `DESIGN.md` govern it (section names, component names), then the frame. Put a comment block at the top of the file listing the governing sections.
7. **Both modes.** Light is the main mode. Show dark mode where your task asks, by the wrapper attribute the stylesheet guide describes.
8. **Do not introduce a pattern that is not in the documents.** If a state your task names is not specified well enough to draw, draw what is specified, and report the gap.
9. **Check your file in a browser** before you finish: the fonts load (Inter and Montserrat, not a fallback), nothing overlaps or overflows its frame, each first view shows what `DESIGN.md`'s first view rule requires above the fold, text meets the stated sizes, and both modes render. Look at a screenshot of every section. Other renderers are using the same browser at the same time: open your own tab, do not touch other tabs, and close yours when done.
10. Do not change any file other than the one you write. Use US spelling.

## What to send back

At most 200 words: the file path; one caption line per section; which sections of `EXPERIENCE.md` and `DESIGN.md` each illustrates; any rule you added under "ADDED"; any stand-in you had to use; and anything in the two documents that you could not draw as written (contradictions between them, missing measurements, strings that do not fit).
