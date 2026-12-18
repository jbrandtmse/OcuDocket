# Reconciliation: the planning handoff against the PRD

> This review is of the first draft of 2026-11-28. The PRD and its addendum changed afterward, so the section and requirement numbers here may not match the final text.

Input checked: `docs/handoff/ocudocket-bmad-handoff.md` ("the handoff"). Checked against `prd.md` and `addendum.md` in this folder. Done 2026-11-28. "PRD" below means `prd.md`; "addendum" means the PRD's `addendum.md`.

## Summary

The PRD carries the handoff well. Every Must, Should, Could and Won't of the handoff's section 8 is present, every owner decision in sections 2, 3, 6, 7 and 9 is present, the build order and all dates match, all 11 questions of section 9 are treated (none is lost), and no number that appears in both documents differs. The gaps are smaller things: two contradictions (one is a wrong statement in the addendum about what the handoff holds, the other is a declared and tagged change), ten dropped items (three honesty or public-text points, the rest platform facts that no section pointer reaches), and twelve weakened items (mostly a condition or a figure that fell away). Three notes on figures concern the view (Friday or Monday) or a "checked" mark, not the values.

How pointers were judged: the PRD's section 0 says the handoff "holds the platform facts, the data traps, and the build rules", which names no section. The pointers that name a section are PRD section 6.1 (handoff section 5), PRD Open Question 7 (handoff section 5), and the table in the addendum's section 5 (handoff section 5; section 5, last rule; section 6 "What the installer must do"; section 6 "Data traps"; section 9, questions 3 and 4; sections 6 and 8 and section 9, questions 8 to 10 for the MCP server). All of these name the right section. A handoff fact outside those sections, and not restated in the PRD, is listed under "Dropped".

## Contradicted

- **Handoff section 5, rule on one issue per KPI and record.** Handoff: "Plan how a decision can come back (for example, a new record per decision period)". Addendum, section 5, under the heading "Points the handoff does not hold": "A decision must be able to come back. The product raises one issue per KPI and record, once." The handoff does hold this point, with a suggested mechanism. The heading is wrong for this item, and a reader who trusts it will not look for the handoff's suggestion.
- **Handoff section 3, row 4 (declared and tagged, waiting for the owner).** Handoff: "Keep or relax the 3-week shipping rule for the peak weeks". PRD FR-13: "The new value stays until Sam changes it again `[ASSUMPTION A-11]`"; PRD section 12, A-11: "It does not end by itself after the peak weeks." The addendum's section 4 gives the reason. Related: FR-33 lets the minimum days change only through this decision, so the PRD does not say how Sam returns to 21 days after the peak.

## Dropped

Honesty and public-text points:

- **Handoff section 3, "What the story must be honest about".** "the snapshot cannot know what arrived after Friday". PRD location: none. The other two assumptions in the same bullet are captured (FR-14, FR-17). This one matters most for the Monday view: FR-2's "133 candy canes needed" and the addendum's Monday figures for shipments on the way hold only if nothing arrived on December 12 and 13, and no assumption note says so.
- **Handoff section 3, same list.** "Expiring stock is the dominant problem in the data, by a wide margin in dollars." PRD location: none. The build order puts expiry first (PRD section 9, step 2) and the addendum's section 1.1 holds the figures that show it, but no requirement says the story, the README or the screen states it. It is in the brief ("Limits and Defaults"), not in the PRD.
- **Handoff section 10.** "The build method is the BMAD Method, with Claude Code as the development agents." PRD location: none (not in section 6.3, not in section 7's README list).
- **Handoff section 1.** "Judging criteria: Complexity, Clarity of Instructions, Developer Experience, Applicability, Usability." PRD location: none. They are in the brief ("Who This Serves") only.
- **Handoff section 2, owner decisions of 2026-11-27.** "One entry." PRD location: none. Minor.

Platform facts for the architecture that no section pointer reaches (the addendum's section 5 table has no row for the handoff's section 4 "Platform facts from the test" column, nor for section 6 "The image" and "Packaging and extras" beyond the MCP server):

- **Handoff section 6, "Packaging and extras".** "IPM is not preinstalled; it installs and works." PRD location: none. FR-35 says "A person with a running instance of the product can install OcuDocket with one IPM command", which is not true on the required image until IPM itself is installed.
- **Handoff section 4, task 3.** "The data model API is create-only: a custom object cannot be renamed or deleted afterwards." PRD location: none. It bears on the reset (FR-34) and on naming the custom objects right the first time.
- **Handoff section 4, task 1.** "a KPI condition takes one member key only (we did not test sets)". PRD location: none.
- **Handoff section 6, "Packaging and extras".** "Embedded Python 3.12 is present. `pip install --target` into the instance's Python folder works; a plain `pip install` does not." PRD location: none. It bears on FR-26, FR-39 and the "works offline" requirement in PRD section 5.
- **Minor facts and figures with no counterpart.** Handoff section 1: "covering November 20, 2026", "the contest opens Mon Dec 7", "(8:59 pm Pacific)". Section 3: "39 rows, no alternates". Section 6: "about 6.5 GB unpacked; starts in about 10 seconds; idles at about 1.5 GB", "expiry 2027-09-15", "Anonymous REST calls used none of the 8", "its own web server on port 52773, so a separate web gateway container is optional", "the product reached 2.3 GB under load". Section 7: the MCP server "earns no bonus points". PRD location: none for each.

## Weakened

- **Handoff section 3, honesty list.** "The forecast is about ten times the firm order book." PRD FR-16 asks for an assumption note that "states how the forecast compares with firm orders", but neither the PRD nor the addendum's reference figures hold the ratio, so the test has nothing to check it against.
- **Handoff section 3, honesty list.** "Apart from candy canes this week, no open store order is at risk from a late supplier." PRD FR-17 and addendum sections 1.2, 2.2 and 2.5 say that a move reduces risk and changes no shortfall. The sentence itself, which is the plain statement that lateness is small as a cause, is not there.
- **Handoff section 5, rule on one issue per KPI and record.** "A condition that returns on the same record does not raise a new issue. Plan how a decision can come back". PRD FR-12 (tagged A-9) covers only the case where "an approved option leaves part of the problem open". A condition that returns is not covered. The concrete case is a second storm warning after the first humid period has passed.
- **Handoff section 5, rule on cleaning up.** "When a condition clears, the product closes the issue but leaves its analysis, its workflow task and the waiting process behind. Clean them up." PRD FR-11 covers "A decision whose condition no longer holds after another action". Jobs and warnings are not named, and neither is a condition that clears by itself, which is the normal case for the storm warning. FR-34 covers the reset. PRD Open Question 6 touches the storm warning but not the cleaning up.
- **Handoff section 6, "Time".** "Every OcuDocket query, cube and KPI must use an explicit as-of date". PRD section 4.1: "The weather feed is the one exception"; the same in FR-1 ("every figure computed from the dataset") and PRD section 5. The exception is sensible and the handoff itself wants readings with their real time, but it is a choice the PRD made with no assumption tag.
- **Handoff section 4, task 2 (tagged, for the owner's attention).** The contest's words: "lots expiring too soon to ship (i.e. within the next 3 weeks)". PRD FR-25 (tagged A-19): when the minimum days is not given, "the current setting is used". After the shipping-rule decision is approved, including by a visitor on the online demo, a call without the parameter no longer applies 3 weeks and no longer matches the answer the README states.
- **Handoff section 7, step 0.** "The repository, CI, and the one-command install". PRD section 9, step 0: "The one-command install, the as-of date, and the shell of Sam's screen". CI is named nowhere in the PRD. Automated tests are required (FR-32, PRD section 5), but not that they run on every change.
- **Handoff section 4, task 4.** "Features: Analytics Cube, Business KPI, Dashboard." PRD section 6.2 lists "an analytics cube and a business KPI for tasks 1 and 4". The named feature "Dashboard" is missing from that list, though FR-27 and FR-29 build it. Minor.
- **Handoff section 9, question 8, recommendation.** "a judge can run the canned request with nothing else installed". PRD FR-43 offers the two ways to start the MCP server (tagged A-29) but does not require that the canned request runs with no Node.js on the person's machine.
- **Handoff section 2, update of 2026-11-28.** "do not plan on being the only entry with a decision step". PRD section 6.3 has the matching caution for the MCP server ("never called the first") but not this one. It is reached only through "The other cautions in the brief's addendum apply", which names no section. The brief's addendum does hold it ("Cautions for anything we publish").
- **Handoff section 2, owner decisions of 2026-11-27.** "The repository stays private until the release." PRD section 6.3 says the repository "becomes public at the release" and section 4.10 keeps the demo "behind a gate until the release". The decision is implied, not stated. Minor.
- **Handoff section 8, Could.** The what-if "needs five kinds of artifact per template and reaches the issue in a thin form". PRD section 9, step 7 and section 9.3 list the what-if as not specified. The cost warning is not carried and no pointer names it. Minor.

## Section 9 questions: how each was treated

None is lost. Three were already decided by the owner and are captured. Five open ones were decided in the PRD and tagged as assumptions. Three are left open, two of them pointed to the architecture.

- **Question 1 (decided by the owner): default as-of date December 11, with Monday, December 14 also shown.** Captured: FR-1, FR-2, PRD section 3. The PRD adds that the Monday view is read-only, tagged A-4. The unanswered question to the organizers is PRD Open Question 3.
- **Question 2 (decided by the owner): Approve makes real changes; the reset restores; "Still for the PRD: exactly what each action changes".** Captured: FR-8, FR-34. Each action's change is stated in FR-13, FR-14, FR-15, FR-16, FR-17, FR-19 and FR-21, with tags A-11, A-12, A-13 and A-16 where the PRD chose. Whether the product's data API can make each change is left open as PRD Open Question 1 and in the addendum's section 5.
- **Question 3 (open): how Sam signs in locally; no sign-in on the demo.** Decided and tagged A-5: no sign-in on a local install, display name "Sam" (FR-3, FR-23); no sign-in on the demo (FR-36). Follows the recommendation. The addendum's section 5 also points the architecture to it.
- **Question 4 (open): how the screen is served.** Left open as PRD Open Question 8 and pointed to the architecture (addendum section 5, "Handoff, section 9, questions 3 and 4"). The recommendation (static files from the instance's own web server, no extra container) is not restated; only the constraint that the IPM package must be able to install the screen is.
- **Question 5 (decided by the owner): a cautious option and the assumption on each forecast-based decision.** Captured: FR-6, and the cautious option is named in FR-13, FR-14 and FR-16.
- **Question 6 (open): which mechanism gives one issue per decision.** Left open as PRD Open Question 7 and pointed to the architecture (addendum section 5, "Handoff, section 5, last rule").
- **Question 7 (open): which categories are humidity-sensitive, as a visible setting.** Decided and tagged A-17: Cookies and Candy. Visible setting: FR-22, FR-33. That Sam can change it on the screen is tagged A-26.
- **Question 8 (open): where the MCP server runs.** Decided and tagged A-29, following the recommendation: FR-43. The `npx` and compose-profile detail is by pointer (addendum section 5).
- **Question 9 (open): the canned request on the online demo page.** Left open as PRD Open Question 10, with the recommendation restated.
- **Question 10 (open): where a model appears.** Decided and tagged A-29, following the recommendation: in the video only (FR-44), and no model on the online demo (FR-36, PRD section 6.4). This is narrower than the owner's own words in handoff section 2 ("may appear in the video or a demo").
- **Question 11 (open): whether strip items go through the issue flow.** Decided and tagged A-15, following the recommendation: PRD section 4.5, FR-18 to FR-22.

## Numbers that differ or are attributed to the wrong date

No number that appears in both documents differs, and no figure in the PRD is attributed to the wrong view. Three notes on view and provenance, and three on figures that only look different:

- **Handoff section 3, row 1.** "Six shipments carrying 1,737 candy canes were due and had not arrived." The handoff gives no view. Addendum section 2.1 says "due by Monday, and none had arrived by Friday", which is what the data study says, so the addendum is the more exact one. Consequence: for the default (Friday) view, no document gives the number of candy cane shipments already due, and FR-15 chases only those "past their requested date".
- **Handoff section 7.** "$415,894.50 on order, of which $329,175 on 166 lines can still be canceled". The handoff gives no view. Addendum section 2.3 attributes the $329,175 to the Monday view, which matches the data study's Monday list. PRD FR-14 uses "212 lines and $415,894.50 across ten parts" as a test figure with no view named, so by default for December 11. The same Monday list is its source. The addendum's own rule (section 2, first paragraph) is that the tests establish the Friday figure; FR-14 should say so or name the view.
- **Handoff section 3, row 6.** "18 shipments on the snapshot date had been in transit 7 days or more" carries no "(checked)" mark in the handoff. Addendum section 1.2 marks "18 shipments, 9,507 units, $50,882.50 (checked)". The mark has no support in the handoff, and the data study's list of figures checked on the instance does not include it. The addendum's "(checked)" on the dollar values of expired lots and of the 21-day window likewise goes beyond the handoff, which checked lots, units and the percentage.
- **Not a mismatch: the Santa shortfall.** Handoff section 3: "about 9,500 to 10,200 units". These are the two views: 9,524 on Monday and 10,221 on Friday (addendum section 2.2). PRD FR-16 uses 10,221 and December 25 for the default date, which is the right view.
- **Not a mismatch: the reset.** Handoff section 5: "The measured reset took under a second" is the clean-up of issues in the spike. PRD FR-34's 60 seconds (tagged A-8) is a target for the whole reset including the data. Different measures.
- **Rounding only.** "214 of 559 deliveries (38%)" against 38.3% (addendum section 1.2); "about $416,000" against $415,894.50 (FR-14); "always takes 5 seconds" against "about 5 seconds" (PRD section 4.3).

Checked and equal: the image tag; December 11, 2026 and January 31, 2027; the freeze on Sunday, December 20, 2026 at 11:59 PM Eastern; voting December 21 to 27; all twelve bonus lines and the total of 29; 70, 86 and 133 candy canes; 19,660, 620 and 1,898 Santas; order-by dates December 18 and December 29; ten covered parts; 54 lots, 64,569 units, 52.6%; 8 lots and 5,091 units on Friday, 10 lots on Monday; 18 shipments and 7 days; 214 of 559 and 72 of 1,108 (6.5%); lateness of at most 6 days; late sales orders 94 and 113; 380 lines of quantity 0; ship date plus 3 days, 1.43 against 2.09 on 1,667 shipments; 8 concurrent users; 4 GB; "about a third" of weather calls; idea DPI-I-772; "under half a day"; every date in handoff section 7. The PRD's "About December 13: go or no-go on the MCP server" is not in the handoff; it comes from the brief's addendum.

## Captured or pointed to

Header and section 1:

- Exported product sources never copied into the repository: captured, PRD 6.3.
- Contest name, scenario, Sam and CrunchCo: captured, PRD 1 and 3.
- Required image and tag: captured, PRD 6.1.
- Snapshot date and horizon: captured, PRD 3.
- The judges' question: captured, PRD 1.
- All four tasks are built: captured, PRD 4.7.
- Code freeze, no releases after it, voting dates, only articles and a video during voting: captured, PRD 6.2.
- README rules (English, TL;DR identical on both sites, install run as written, bonus table): captured, PRD 7.
- Bonus names, points, total 29, definitions pending, as many as possible: captured, PRD 7 and SM-6.

Section 2:

- One-sentence definition: captured, PRD 1.
- Non-technical user, plain words, large type, tablet: captured, PRD 4.2 and 5.
- Built on the product's own issue records and issue flow, over all four tasks: captured, PRD 1 and SM-8.
- Better decisions (real numbers, an action that changes the data, plain statements of what the data cannot show): captured, PRD 1, FR-6, FR-7, FR-8.
- Decision list is the core; one what-if only if time allows: captured, PRD 4.2 and 9 (step 7).
- No AI model; stated rules with reason and numbers; no key, no sign-up: captured, PRD 1, FR-5, FR-32, PRD 5 and 8.
- MCP server in scope and first cut; reads the list and records a decision; no model, no key; canned request: captured, PRD 4.12 and 9.
- A model only to demonstrate the MCP server; everything else works without one: captured, FR-44 and PRD 5 (narrowed to the video only, tagged A-29).
- An online demo; the name OcuDocket: captured, PRD 4.10.
- Brief session: only real choices on the list; items 1, 2, 3, 4, 7 are decisions and 5, 6, 8, 9 are in the strip: captured, PRD 4.4, 4.5, FR-4, FR-18.
- Brief session: grouped by deadline, most money first inside each group: captured, FR-4.
- Brief session: Sam decides everything; confirmation showing the amount on a large decision; no hand-off: captured, FR-3, FR-9, PRD 2.2 and 8.
- Brief session: top three of the Experts nomination: captured, SM-5.
- Brief session: stop buying is built in step 2: captured, PRD 9.

Section 3:

- The screen opens with the data's date and a short ranked list: captured, FR-3, FR-4.
- Row 1, candy canes today: captured, FR-15, addendum 2.1.
- Row 2, order short parts by a date: captured, FR-16, addendum 2.2.
- Row 3, stop buying what is covered: captured, FR-14, addendum 2.3.
- Row 4, keep or relax the 3-week rule (apart from "for the peak weeks"): captured, FR-13, addendum 2.4.
- Row 5, remove expired stock, with the packaging lot as a possible data error: captured, FR-19, addendum 3.
- Row 6, chase overdue shipments: captured, FR-21, addendum 1.2 and 3.
- Row 7, move work from the two unreliable suppliers: captured, FR-17, addendum 2.5.
- Row 8, the pack-first list as a work list: captured, FR-20, addendum 3.
- Row 9, the storm warning sizes the exposure only: captured, FR-22, PRD 8, addendum 1.4.
- Honesty: late suppliers are small as a cause, lateness at most 6 days, every part from all six suppliers: captured in substance, FR-17, addendum 1.2, 2.2, 2.5.
- Honesty: the gap exists only against the forecast; say so; offer a cautious option: captured, FR-6, FR-16.
- Honesty: humidity has no data; soft goods are a visible setting: captured, FR-22, FR-33, addendum 1.4.
- Honesty: no substitute parts, and no option suggests one: captured, FR-6, PRD 8.
- Honesty: received goods carry no expiry date; nothing says an order can be canceled or moved; the assumption sits beside its number: captured, FR-6, FR-14, FR-17.
- What Approve does (place a purchase order, cancel or defer lines, move lines, write off lots, change the rule, mark as chased): captured, FR-16, FR-14, FR-17, FR-19, FR-13, FR-21.
- The decision is logged with who and when; the demo's reset restores the data: captured, FR-23, FR-34.

Section 4:

- Each task uses the named product features in the product's way: captured, PRD 4.7 and 6.2.
- Task 1: KPI over a cube that brings in purchase orders, delivered shipments only, own ratio from the counts: captured, FR-24 (the purchase-order cube is a recommendation adopted with no tag).
- Task 2: documented REST contract; the item, the as-of date and the minimum days with defaults; a lot is an inventory row; the pack-first list shares the logic: captured, FR-25, FR-20, PRD 3.
- Task 3: readings through the product's integration into its data model, a cube and an issue-raising KPI, the product raises the issue, the forecast is used: captured, FR-26.
- Task 3: retries, the last reading with its time, a recorded sample for offline runs and the reset, Embedded Python for the fetch: captured, FR-30, FR-26.
- Task 4: decision list on top, KPIs beneath, IRIS BI dashboards and pivots opened from the screen: captured, FR-27, FR-29, PRD 4.2.
- Task 4: no dependence on the Workbench at run time, never exposed: captured, FR-29, FR-38, PRD 8.
- KPI definitions shown; late sales orders 94 or 113 by reading: captured, FR-27, FR-28, addendum 1.3.
- KPI API rounding, the IRIS BI setting, the Workbench's token: effect captured (FR-24, FR-29, FR-38); the reasons are reachable only through the general pointer in PRD 0.

Section 5:

- The flow, steps 1 to 6, and the build rules as a whole: pointed to, PRD 6.1 and addendum 5 (first row).
- Decide only through the documented decision call, withdraw only through the documented close call, no other path: captured, PRD 6.1, FR-8.
- The product does not record who decided or when; own decision log: captured, PRD 4.6, FR-23.
- The decision call takes 5 seconds; show progress, never look frozen: captured, PRD 4.3, FR-10, PRD 5, addendum 6.
- The reset removes issues, analyses and pending choices: captured, FR-34, addendum 5.
- Clean up after a decision's condition clears: captured for decisions, FR-11 (see Weakened).
- The product's inventory prediction is not used; supply against demand is computed by OcuDocket: captured, PRD 4.4 and 8.
- How many issues, the two mechanisms: pointed to, PRD Open Question 7 and addendum 5 (second row).
- Bind the analysis to the run's record; no loading of the issue after the decision; recovery of a stuck issue; a re-run cancels the waiting process; the small option record; the timings of the slow default: pointed to, PRD 6.1 and addendum 5 (first row). FR-11's recomputing of open decisions depends on the re-run rule.

Section 6:

- The image pulls with no sign-in, on Apple Silicon and Intel: captured, FR-32.
- Community license of 8 concurrent users: captured, PRD 5.
- One namespace, own packages beside the product's, core package never changed: captured, PRD 6.1.
- Ships empty, and the image's accounts: captured, PRD 4.9; the installer's duty is pointed to, addendum 5 (third row).
- Installer: load the data including the bill of materials and verify row counts: captured, FR-32.
- Installer: the three bill-of-materials fixes, building the cubes, creating KPIs, custom objects, production items and web applications: pointed to, addendum 5 (third row).
- Installer: no hard-coded host ports: captured, FR-32, UJ-3.
- Installer: one command, a working screen within minutes, timed on a clean machine before the release: captured, FR-32 (5 minutes, tagged A-25), SM-1.
- Time: the product's analytics use the clock; explicit as-of date on every screen and in the API: captured, PRD 4.1, FR-1.
- Time: default December 11, the Monday view with 10 lots and 133 candy canes, the default moves if the organizers name a date: captured, FR-1, FR-2, Open Question 3.
- Data trap, lines of quantity 0 excluded: captured, FR-27, addendum 1.
- Data trap, the requested date is the promise: captured, FR-24, addendum 1.
- Data trap, group lateness by ship date: captured, addendum 1.2.
- Data trap, larger of forecast and open orders per basket and week: captured, addendum 1.
- Data trap, arrival estimate of ship date plus 3 days and its back-test: captured, FR-21, FR-40, addendum 1.2.
- Data traps, the empty supplier-to-part table and the 7, 30 and 90 day periods: pointed to, addendum 5 (fourth row).
- The IPM package installs everything inside the instance including the screen; the README says the MCP server is separate: captured, FR-35.
- No Node.js in the image; the MCP server runs outside the container: captured, PRD 6.1 and 4.12.
- The MCP package, its version, the Node.js version, stdio only: pointed to, addendum 5 (last row).
- The second dataset loads through the same call with the same file layout: captured, FR-39.
- Online demo: no sign-in, timed reset, the weather feed never makes it look broken: captured, FR-36, FR-37, FR-30.
- Online demo: a 4 GB server, measured: captured, PRD 5.

Section 7:

- Cuts from the end; each step complete with tests and releasable: captured, PRD 9.
- Steps 0 to 7 and their contents: captured, PRD 9 (step 0 without CI, see Weakened).
- Step 1 alone is a complete entry: captured, PRD 4.7.
- Step 2 on expiring stock first, with supply compared against demand: captured, PRD 9 and 4.4.
- Step 6 can be built beside steps 3 to 5 if it takes nothing from them: captured, PRD 9.2 (a recommendation adopted with no tag).
- Stop buying in step 2, its figures, why it holds if the forecast is too high, its two caveats: captured, FR-14, addendum 2.3.
- All dates from December 6 to December 20: captured, PRD 7 (Dates), PRD 9, SM-4.
- Owner actions few and batched: captured, PRD 7.

Section 8:

- Must: one-command install with no manual step, as the README says: captured, FR-32.
- Must: the four tasks: captured, FR-24 to FR-29.
- Must: explicit as-of date everywhere: captured, FR-1.
- Must: Sam's screen, the decision list with the expiry decisions end to end, the decision log: captured, PRD 9.1 (steps 0 to 2).
- Must: Docker install; README with TL;DR and bonus table: captured, PRD 9.1 and 7.
- Must: online demo with a step script, no sign-in, timed reset: captured, FR-36, FR-37, PRD 9.1.
- Must: tests against a live instance; clean-machine rehearsal: captured, PRD 5 and 9.1, FR-32.
- Should: all decision types of section 3: captured, PRD 9 (steps 3 and 4).
- Should: IRIS BI dashboards and pivots: captured, FR-29 (moved into step 1).
- Should: Embedded Python doing real work in the weather fetch and the generator: captured, FR-26, FR-39.
- Should: the IPM package, installing the screen: captured, FR-35.
- Should: the data-feed health view as a cube, a KPI and a card, idea DPI-I-772: captured, FR-31.
- Should: the second dataset and its generator: captured, FR-39.
- Should: the published back-test: captured, FR-40.
- Should: "Why I built this" in the README: captured, PRD 7.
- Should: the MCP server, its six tools, confirmation before recording, the same call as the screen, the canned request as README command, video proof and automated test: captured, FR-41 to FR-43 (tagged A-29); the package to depend on and what to leave out: pointed to, addendum 5 (last row).
- Could: one what-if, a printable Monday briefing, a phone layout: captured, PRD 9 (step 7) and 9.3.
- Won't: any AI model or chat inside the product; a model only in a demonstration of the MCP server: captured, PRD 8, FR-44.
- Won't: dependence on the Workbench at run time: captured, PRD 8, FR-29.
- Won't: substitute-part options: captured, PRD 8, FR-6.

Section 10:

- Name no other contest entry or entrant: captured, PRD 6.3.
- Plain language, no internal identifiers in user-facing text: captured, PRD 5, FR-3, addendum 6.
- No changelog in the README; release notes are the changelog: captured, PRD 7.
