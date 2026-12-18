---
title: "Product Brief Addendum: OcuDocket"
status: final
created: 2026-11-28
updated: 2026-11-28
---

# Product Brief Addendum: OcuDocket

This addendum holds detail that supports the brief and belongs in later documents: the PRD (product requirements document), the architecture, the UX work, the README, and the articles. The platform facts, the data study, the build rules, and the Contest Planner's recommendations are in the handoff, `docs/handoff/ocudocket-bmad-handoff.md`. This addendum points to them and does not repeat them. As in the brief, "the product" means InterSystems Supply Chain Orchestrator.

Where to look:

- For the PRD, the architecture, and the UX work: the first three sections.
- For the README and the articles: the vendor's own wording, comparable products, and the cautions.
- For contest planning: the last section.

## Options considered

| Question | Chosen | Turned down, and why |
| --- | --- | --- |
| What goes on the decision list | Real choices only; jobs and warnings in a separate "to do and watch" strip | Everything in one list: nine equal rows weaken the short list. Only choices on the screen, the rest in detail views: jobs such as removing expired stock would be out of Sam's sight. |
| What sets the order | Grouped by deadline (today, this week, later), most money at risk first inside each group | Soonest deadline only: ignores size. Most money only: candy canes, due today, would fall to the bottom. |
| Who approves | Sam decides everything, stated on the screen, with a confirmation showing the amount on large decisions | "Send to purchasing" for decisions outside the warehouse: more realistic, but more work and the list would change less visibly in the demo. |
| A Model Context Protocol (MCP) server | An add-on: the last planned build step and the first one cut if time runs out. The reasons for having it are under "The MCP server" below. | As a core feature: it earns no bonus points, the judges' question is about Sam, and judges cannot try it in the online demo. Not at all: once it was placed last, the reasons for having it outweighed leaving it out. |

## How the nine items in the handoff's Monday list sort

The handoff's section 3 lists nine items. Under the first choice in "Options considered", they sort as follows. The numbers are the handoff's row numbers.

| Kind | Items |
| --- | --- |
| Real choice (the list) | Candy canes today (1); order Dark Chocolate Santas and gingerbread cookies (2); stop buying what is already covered (3); keep or relax the 3-week rule (4); move work from the two unreliable suppliers (7) |
| Job (the strip) | Remove expired stock (5); chase shipments on the road 7 days or more (6); the pack-first list (8) |
| Warning (the strip) | Storm warning (9) |

- Item 3, "stop buying what is already covered", is built in step 2 of the build order, by the owner's decision of 2026-11-28. The handoff's section 7 has its figures and the caveats to show with it.
- Whether items in the strip go through the product's issue flow is an open question for the PRD. The Planner's suggestion is in the handoff, section 9, question 11.
- The 3-week rule is stated as a given in the contest's task 2. Offering Sam the choice to relax it is the boldest item on the list, so it needs the clearest reasoning on the screen.

## The MCP server: notes for the PRD and the architecture

The owner decided on 2026-11-28 that an MCP server is in scope as the last planned build step and the first one cut if time runs out (handoff, section 2). The reasons for having it are these: we found none for Supply Chain Orchestrator, the owner already publishes the framework it is built on, it adds to two of the judging criteria (Complexity and Developer Experience), and it is a topic for the second article.

The Contest Planner's recommendations are in the handoff. The owner has not yet confirmed them.

| Topic | Where in the handoff |
| --- | --- |
| The tools and the canned request | Section 8, the last "Should" item |
| The package to depend on, what to leave out, and why the server runs outside the product's container | Section 8, the same item; section 6, "Packaging and extras" |
| Building it alongside steps 3 to 5, and its place in the cut order | Section 7, under the build table |
| Where it runs, the canned request on the demo page, and where a model appears | Section 9, questions 8 to 10 |

Points the handoff does not hold:

- Decide go or no-go around December 13 (the Planner's recommendation).
- A model on the public demo would cost money per visitor, and the owner approves that cost (the Planner's point).
- The decision log should record that a decision came through the MCP server, so it can be told apart from one made on the screen (the analyst's note).

Facts checked by the Planner on 2026-11-28:

- No MCP server for Supply Chain Orchestrator was found on Open Exchange, on the Developer Community, or in the product's documentation.
- The product's own AI Assistant is a separate add-on that needs Azure access. Its documentation says it "does not support any custom development, such as adding a custom agent."
- InterSystems' native MCP server is part of AI Hub in IRIS 2026.3. The contest image is IRIS 2026.1, so the native server is not available here.
- No bonus on the contest's list pays for an MCP server. The one MCP idea on the Ideas Portal (DPI-I-985) already has the status Done by Community.

## The vendor's own wording

These are phrases to reuse as written. All were read on 2026-11-28.

From the product sheet (https://www.intersystems.com/resources/supply-chain-orchestrator-product-sheet/):

- "Supply chain disruptions and risks are modeled as issues in Supply Chain Orchestrator."
- Severity: "How big an impact is it for the business?" Urgency: "How time-critical is the issue?"
- "Prescriptive actionable insights analysis"
- "a powerful decision intelligence platform"
- "Human-in-the-loop decision support, where AI agents analyze situations, generate recommendations, and present options for user approval." The Contest Planner read this full sentence on the product sheet. It is the first of three levels the sheet lists. The other two are "Human-on-the-loop automation" and "Fully autonomous execution".

From the product page (https://www.intersystems.com/products/supply-chain-orchestrator/):

- "See, understand, optimize, and act."

The vendor's first level has AI agents doing the analysis. OcuDocket computes the analysis by stated rules and puts the options to Sam for approval. Anything we publish should state that difference. Quote the phrase, and say in the same sentence that our analysis is rule-based.

## Comparable products

This table comes from vendor pages read on 2026-11-28, so it shows how each product is described, not how it performs. The SAP row comes from search extracts, because its page could not be read in full.

| Product | What one item shows | Decision logged | Source |
| --- | --- | --- | --- |
| Aera Technology | Explainable recommendations "ranked by urgency and impact"; the user can accept, modify, or reject each | Yes, with context and reasoning | https://www.aeratechnology.com/technology/ |
| o9 | "prescribes multiple resolution options based on pre-configured scenarios" | Yes: "auditable decision trails" | https://o9solutions.com/solutions/supply-chain-control-tower-docs |
| Kinaxis | Recommendations that prioritize problems, show severity, and help find the root cause | Not confirmed | https://www.kinaxis.com/en/platform-maestro-25 |
| SAP IBP | An alert with a fixed playbook of reasons and activities; nothing computed | Not confirmed | https://learning.sap.com/learning-journeys/discovering-sap-ibp-for-supply-chain-control-tower/analyzing-intelligent-visibility-in-sap-supply-chain-control-tower |

- None of the pages we read shows a statement of doubt on a recommendation that rests on a forecast. This is weak evidence, since they are marketing pages, but stating the doubt beside the recommendation may be a real difference.
- Small operators mostly use spreadsheets: 85% of 400 in the United States, according to one vendor's survey of March 2026 (https://www.inflowinventory.com/blog/state-of-inventory-management-2026/).

## Cautions for anything we publish

- Do not claim that people trust rule-based recommendations more than recommendations from an AI model. The research is mixed. Transparency reduced harmful overrides in one study (https://arxiv.org/abs/2411.00699). Another reports that explaining a simple rule lowered its use because it looked too simple (https://onlinelibrary.wiley.com/doi/abs/10.1111/poms.13770). This second study is known from a search extract. The page was not read. The case for "no AI model" is that OcuDocket needs no key and no sign-up, and that Sam can check every number.
- The figures found on alert fatigue all come from vendors. Leave them out, or name the source.
- On the MCP server, say "we found none as of November 28, 2026". Never say "the first MCP server".
- Never claim to be the only entry with a decision step, and never name another entry or entrant.
- Never say a model is part of OcuDocket. OcuDocket holds no model. A model may appear only in a demonstration of the MCP server.
- When quoting "Human-in-the-loop decision support", say in the same sentence that our analysis is rule-based (see "The vendor's own wording").
- "Last mile" is not the vendor's wording and should not be attributed to them.

## Contest facts read on 2026-11-28

The contest's rules and dates are in the handoff, section 1. These points add to it:

- Three nominations: Experts (a jury), Community (votes), and Freshmen (entrants with at most five earlier contests and no top-three finish).
- Prizes: Experts $4,000, $3,000, $1,500, $500, and $300, then $100 each for sixth to tenth place. Community and Freshmen each pay $600, $400, and $100.
- A post from October on what experts look for stresses that an application should run on the first try and have a working online demo (https://community.intersystems.com/post/what-experts-look-contest-entries).
