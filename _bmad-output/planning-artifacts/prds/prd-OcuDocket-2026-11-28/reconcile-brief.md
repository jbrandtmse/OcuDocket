# Reconciliation: the brief against the PRD

> This review is of the first draft of 2026-11-28. The PRD and its addendum changed afterward, so the section and requirement numbers here may not match the final text.

Checked on 2026-11-28. Input: `briefs/brief-OcuDocket-2026-11-28/brief.md` and `addendum.md` ("the brief" and "the brief addendum"). Checked against: `prd.md` and `addendum.md` in this folder ("the PRD" and "the PRD addendum"). The handoff was read to see where a PRD statement comes from.

The PRD carries almost all of the brief: the scope, the cut line, the five decisions, the strip, the out list, the dates, and every shared figure agree. One statement of fact is contradicted (how the six candy cane shipments are described). Two items are dropped and ten are weakened, mostly qualitative ones: the success ranking, the positioning, and the material meant for the README and the articles. The PRD settles twelve points the brief left open. Eight carry an assumption tag. Four do not, and the most important of those is the recommended option of three decisions.

How pointers were counted: a pointer that names the place counts as "pointed to" (for example PRD §6.3 for the cautions). The PRD's §0 says it builds on the brief and its addendum "and does not repeat them". Content covered only by that blanket sentence is listed under "Weakened" when a later document (the README, the articles) needs it.

## Contradicted

- **The six candy cane shipments.** Brief, "The Problem", third bullet, in a list dated "as of Friday, December 11, 2026": "six overdue shipments carry 1,737 more". PRD addendum §2.1: "Six shipments carrying 1,737 candy canes are due by Monday, and none had arrived by Friday." The count and the units agree. Whether the six were overdue on the Friday date does not.
  - The PRD's glossary (§3) also gives "overdue shipment" a narrower meaning: "on the way at least as long as the longest delivery on record", 7 days. Under that meaning PRD addendum §3 counts one overdue shipment with candy canes ("440 candy canes").
  - The data study (outside the repository, line 379) reads "were due by today; none had been received by Friday", where "today" is Monday. This supports the PRD's wording.
  - Effect: the brief's sentence cannot be reused as a Friday figure in the README. Neither document gives the number of candy cane shipments past their requested date on Friday, which FR-15 needs.

## Dropped

- **The judging criteria.** Brief, "Who This Serves": "judge on Complexity, Clarity of Instructions, Developer Experience, Applicability, and Usability". Brief addendum, "The MCP server": "adds to two of the judging criteria (Complexity and Developer Experience)". PRD: none. No requirement, metric, or README item is tied to a criterion. The names are in the handoff §1, but PRD §0 describes the handoff as holding "the platform facts, the data traps, and the build rules".
- **What the scenario does not say about Sam.** Brief, "The Problem", last sentence: "The scenario does not say how Sam decides now." PRD: none. The PRD writes Sam's routine as narrative (§2.1 "get back to the floor"; UJ-1 "Before the first truck ... on the tablet by the packing line"). Assumption A-1 covers only the three placeholder names.

## Weakened

- **Install time.** Brief, "Success Criteria": "with one command on a clean machine, and reaches a working screen within minutes". PRD FR-32: "With the image already on the machine, Sam's screen works within 5 minutes"; SM-1: "within 5 minutes with the image present". Tagged A-25. A clean machine does not have the image, so the pull is outside the target. The handoff §6 has the same caveat; the brief does not.
- **Top three.** Brief, "Success Criteria", first item: "A place in the top three of the Experts nomination." PRD §10: SM-5, under "Secondary", with no "Validates" line. The brief does not rank its criteria. The ranking is not tagged.
- **Bonus points.** Brief, "Success Criteria": "the target is all 29 on the contest's list and the minimum is 16". PRD SM-6 repeats it, then adds two caveats the brief does not have.
  - §7, `[NOTE FOR PM]`: "If build step 3 is cut, the minimum falls to 14". This is correct: the 16 counts the IPM package (bonus plan, outside the repository).
  - SM-C3: "No work starts only for a bonus whose definition is not published". Not tagged. No definition is published yet, so this could hold back the IRIS BI dashboards (step 1) and the second dataset (step 5) if they are read as bonus-only work.
- **"The product's data changes".** Brief, "The Solution": "When Sam approves an option, the product's data changes". PRD §3, "Action": a change "to the data held in the product's instance". For Short today, FR-15's action "records the pack list for the part and marks the listed shipments ... as chased", and PRD addendum §5 lists "the pack lists, and the chased marks" among "OcuDocket's own tables". So the one decision under "today", which the demo script opens first, changes no data of the product. PRD OQ 1 adds an exit: "If an action cannot be made as a real change, the owner decides what replaces it." Not tagged.
- **The four tasks on the screen.** Brief, "The Solution": "Beneath the list are the four contest tasks". PRD §4.2: "the warehouse KPIs with the way into the four tasks". FR-27 puts only the KPIs beneath the list. No testable consequence says each of the four tasks can be reached from Sam's screen; UJ-3 checks them from the README.
- **Positioning.** Brief, "What Makes This Different": "an established pattern in large supply chain tools. OcuDocket differs in fit and in decision quality. It fits a small warehouse and a non-technical user". PRD: the ingredients are requirements (FR-3, FR-6, FR-7, §4.3), but the positioning is not stated. §1 argues only against a dashboard, and §7 gives the README no positioning line.
- **The dominant problem.** Brief, "Limits and Defaults": "Expiring stock is the dominant problem." PRD: not stated, only implied by build step 2. The other three data limits are captured as assumption notes (FR-16, FR-17, FR-22).
- **Limits of the MCP server.** Brief, "Limits and Defaults": "earns no bonus points and does not by itself answer the judges' question about Sam ... the online demo cannot reach it directly". PRD: FR-35 and §6.1 state the container and IPM parts. The other three points are not stated; the bonus table in §7 simply has no MCP row.
- **The second article's topic.** Brief addendum, "The MCP server": "it is a topic for the second article". PRD §7, bonus table: "A second article on a new topic". The link is gone. It matters because step 6 is the first cut and the 16-point minimum counts the second article.
- **Material for the README and the articles.** Brief addendum, "Where to look": "For the README and the articles: the vendor's own wording, comparable products, and the cautions." PRD §6.3 carries only the cautions forward by name. The rest is covered only by the blanket sentence in §0, and §7 (README, articles, video) names none of it: the vendor's phrases beyond the two the PRD uses, the comparable-products table, the note that no vendor page shows "a statement of doubt", the "85% of 400" survey, the MCP background facts, and the contest facts (nominations, prizes).

## Settled in the PRD but open in the brief

Tagged as assumptions:

- **Sign-in.** Brief, "Open Questions": "How Sam signs in on a local install." PRD FR-3: "No sign-in appears on a local install or on the online demo". Tagged A-5.
- **The strip and the issue flow.** Brief, "Open Questions": "Whether items in the 'to do and watch' strip go through the product's issue flow." PRD §4.5: "Each job and warning is backed by one of the product's issues". Tagged A-15. It is restated without a tag in SM-8 ("Every decision and job ... goes through its issue flow"), where it becomes a success metric.
- **Humidity-sensitive goods.** Brief, "Open Questions": "Which categories of goods are humidity-sensitive by default." PRD FR-22: "Soft goods default to the Cookies and Candy categories". Tagged A-17. Chocolate is left out.
- **Where the MCP server runs, and where a model appears.** Brief, "Open Questions": "Where the MCP server runs ... and where a model appears in its demonstration." PRD FR-43 (the person's machine or an optional container) and FR-44: "A model appears only in the video, on the presenter's own machine." Tagged A-29, in §4.12 only.
  - The same ruling stands without a tag as fixed text in FR-36 ("No model runs in the online demo") and §6.4 ("No model runs on the online demo, so no visitor can cause a model cost").
  - The brief addendum left this to the owner: "A model on the public demo would cost money per visitor, and the owner approves that cost".
- **The Monday view.** Brief, "Limits and Defaults": "the list can also show Monday, December 14". PRD FR-2: "a read-only comparison: it has no Approve and no confirming action". Tagged A-4. On a Monday morning Sam decides on Friday's figures.
- **A large decision.** Brief, "The Solution": "A large decision asks for a confirmation" (no amount). PRD §3: "$10,000 or more". Tagged A-3.
- **The ordering rules.** Brief, "The Solution": "by deadline, then by money" (no rules). PRD FR-4: "this week" is the next 7 days (A-6); §4.4: the deadline and money at risk of each kind (A-10). Tagged.
- **Other details the brief does not hold.** All tagged: A-2, A-7, A-9, A-11 to A-14, A-16, A-18 to A-28, A-30.

Not tagged:

- **Recommended options.** The brief names no recommended option for any decision. PRD FR-13: "The recommended option is 14 days"; FR-16: "order the full shortfall (recommended)"; FR-17: "move the order lines for short parts (recommended)"; FR-16 and FR-17: orders go to "the supplier with the best on-time record". A-11 and A-14 cover other points of these requirements. Only FR-14 (A-12) and FR-15 (A-13) have their recommendation tagged.
  - FR-13 is the sharpest. The brief addendum calls offering the choice "the boldest item on the list". The PRD goes further and recommends relaxing a rule the contest states as a given.
  - FR-16 recommends the full order (about $53,450 on the Friday view, PRD addendum §2.2) for a gap the brief says "exists only against the demand forecast".
- **No undo.** PRD FR-12, notes: "There is no undo of an applied action"; §8: "No undo." PRD addendum §4 lists it among choices of which "Each is tagged as an assumption in the PRD". No tag exists for it, and it is not in section 12.
- **Non-goals beyond the brief's "Out" list.** PRD §8: "No messages outside Sam's screen. No email, text message, or push notification"; "No record of packing, shipping, or receiving"; "No second warehouse and no language other than English"; "No live connection to a business system". The first is a product call for the storm warning (UJ-2, "Sam hears about the storm").
- **Placement in the build order.** Brief, "Scope and Cut Line": the online demo and its timed reset are under "Must ship" with no step. PRD §9 puts "The reset and the online demo" and the settings (FR-33) in build step 2. This agrees with the handoff's dates.

## Numbers that differ

- No figure that appears in both differs in value. Checked: Friday, December 11 and Monday, December 14, 2026; 52.6%, 64,569 units, 54 lots, 8 expired lots, 21 days; 70 and 86 candy canes; 1,737 on six shipments; 10 covered parts; five decisions; steps 0 to 7 and must-ship 0 to 2; December 17 or 18; Sunday, December 20, 11:59 PM Eastern Time; about two minutes; 29 and 16 bonus points; about December 13; November 28, 2026.
- Rounded forms that agree: "About $416,000" and "$415,894.50" (FR-14); "38%" and "214 of 559 deliveries (38.3%)" (PRD addendum §1.2); "6.5%" and "72 of 1,108 (6.5%)".
- Same number, different qualification (2):
  - The six shipments with 1,737 candy canes: "overdue" in the brief, "due by Monday" in the PRD addendum §2.1. See "Contradicted".
  - The bonus minimum: "the minimum is 16" in the brief and in SM-6; "the minimum falls to 14" in PRD §7 if build step 3 is cut. See "Weakened".
- Outside this comparison, in the PRD addendum only: the Monday column of §2.4 is off by one against the table in §1.1 in three cells ("5,776 units, $31,636" where the table gives 5,775 and $31,635; "17,876 units" where it gives 17,875). The Friday column, which the PRD body uses, is exact.

## Captured

From the brief:

1. What OcuDocket is: a Monday-morning decision list that turns each problem into a decision with options, a recommended option, and a record. PRD §1.
2. Built on the product's documented features, all four tasks, one-command install. PRD §1, §4.7, FR-32.
3. No AI model, key, or sign-up. PRD §1, §5, §8.
4. The contest's question and the dashboard-versus-next-step argument. PRD §1.
5. The vendor's phrase, with the rule-based difference in the same sentence. PRD §1, §6.3.
6. The MCP server: reads the list and records a decision through OcuDocket's REST API, no model inside, last step and first cut. PRD §1, §4.12, §9.
7. The scenario: Sam, one warehouse, parts and baskets, the snapshot date. PRD §3, UJ-1. The three recurring problems are covered by features, not listed.
8. The expiry, covered-parts, candy cane, and supplier figures. FR-13, FR-14, FR-15, FR-17, FR-19, FR-27; PRD addendum §1 and §2.
9. Charts do not say what to do first, what it costs, or what was decided. PRD §1, §2.1.
10. One screen, plain words, large type, tablet. PRD §4.2, FR-3, §5.
11. The date of the data shown with the list. FR-1, FR-3.
12. Each option's effect, with assumptions beside the numbers. FR-5, FR-6.
13. Approve applies a change, the list updates, and the decision is logged with who and when. FR-8, FR-11, FR-23.
14. The timed reset restores the data. FR-34, FR-37.
15. Only real choices on the list; the five decisions. FR-4, §4.4, FR-13 to FR-17, SM-C1.
16. The strip: three jobs and the storm warning. §4.5, FR-18 to FR-22.
17. Order by deadline, then money, following urgency and severity. §4.2, FR-4.
18. Sam decides everything and the screen says so; large decisions confirm with the amount. FR-3, FR-9, §2.2, §8.
19. The canned request: one command, no model. FR-43.
20. Says what the data cannot tell; a cautious option; the storm warning claims nothing more. FR-6, FR-16, FR-22.
21. Every number dated and checkable, the same on every machine; the shipped analytics use the clock. §4.1, FR-1, FR-7, §5.
22. Nothing to configure. FR-3, §2.2.
23. The "found none as of November 28, 2026" wording for the MCP server. §6.3.
24. The MCP server reuses the owner's published framework. Pointed to: §4.12 (A-29) and PRD addendum §5, to the handoff §6 and §8.
25. Who it serves: Sam, the jury and contest team, the owner, developers and assistant users. §2.1, §2.3.
26. Success: a demo visitor completes one decision in about two minutes, no sign-in, timed before the release. SM-2, FR-36.
27. Success: the four tasks are correct for the snapshot, with KPI definitions shown. SM-3, FR-24 to FR-28.
28. Success: no model and no key; the canned request returns the same decisions. SM-7, §5, FR-41 to FR-44.
29. Success: the owner's working experience with the issue flow, cubes, and KPIs. §2.1, SM-8.
30. Release and freeze dates; no releases after the freeze. §6.2, §7, §9, SM-4.
31. The build order is the cut line; steps 0 to 7 with the brief's contents; step 1 is a complete entry. §9, §4.7.
32. The must-ship set. §9.1.
33. The out list: model or chat, the Workbench tool at run time, substitute parts, hand-off to purchasing; a model only in a demonstration of the MCP server. §8, FR-6, FR-29, FR-44, §2.2.
34. Data limits: the supply gap exists only against the forecast, late suppliers are small as a cause, humidity has no data. FR-16, FR-17, FR-22, UJ-2, PRD addendum §1.4 and §2.5.
35. The MCP server runs outside the container and IPM does not install it. §6.1, FR-35.
36. The as-of default, the Monday date, and the question to the organizers. FR-1, FR-2, OQ 3.
37. Open questions kept open: the public demo license (OQ 2), how the screen is served (OQ 8), one issue per decision (OQ 7), the canned request from the demo page (OQ 10).

From the brief addendum:

38. Options considered: the four chosen options. §4.2, §4.3, §4.12. The turned-down alternatives are covered only by the blanket pointer in §0.
39. How the nine handoff items sort. §4.4, §4.5, FR-18.
40. "Stop buying" in step 2, with its figures and caveats. §9, FR-14, PRD addendum §2.3.
41. The relax-the-rule decision needs the clearest reasoning on the screen. PRD addendum §2.4 and §6.
42. The Planner's MCP recommendations are not yet confirmed. §4.12 (A-29).
43. MCP tools, package, building beside steps 3 to 5, where it runs. Pointed to: PRD addendum §5; also §9.2, FR-41.
44. Go or no-go on the MCP server around December 13. §7, dates.
45. The decision log records the channel. §3, FR-23, FR-42.
46. Cautions restated: no model in OcuDocket, never "the first", no other entry named, the quote rule. §6.3.
47. Cautions pointed to: the trust claim, the alert-fatigue figures, "the only entry with a decision step", "last mile". §6.3, last bullet.
48. Experts want it to run on the first try with a working online demo. §2.1, SM-1, SM-2.
