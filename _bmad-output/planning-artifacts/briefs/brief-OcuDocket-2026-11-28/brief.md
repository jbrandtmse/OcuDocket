---
title: "Product Brief: OcuDocket"
status: final
created: 2026-11-28
updated: 2026-11-28
---

# Product Brief: OcuDocket

Supporting detail is in `addendum.md`. Platform and data detail is in `docs/handoff/ocudocket-bmad-handoff.md`.

## Executive Summary

OcuDocket is a Monday-morning decision list for Sam, the warehouse manager in the scenario of the InterSystems Programming Contest: Holiday Rush Supply Chain. It finds the problems in the warehouse data and turns each one into a decision: what is at risk, the options, a recommended option with its reason and numbers, and a record of what Sam chose.

It is built on InterSystems Supply Chain Orchestrator, called "the product" below. It uses the product's own features as documented and includes all four contest tasks. It installs with one command. OcuDocket holds no AI model and needs no model, key, or sign-up.

The contest asks: "would Sam use this on a Monday morning in December?" A dashboard shows Sam what is wrong and leaves Sam to work out what to do. OcuDocket covers the next step. The vendor calls that step "Human-in-the-loop decision support" and describes AI agents doing the analysis, while OcuDocket computes the analysis by stated rules and puts the options to Sam for approval.

A Model Context Protocol (MCP) server lets an AI assistant read the same decision list and record a decision, with no model inside OcuDocket. It is the last planned build step and the first one cut if time runs out.

## The Problem

Sam runs the one warehouse of CrunchCo Distribution, which buys parts, packs them into gift baskets, and ships them to stores. Three problems keep coming back: late suppliers, expiring stock, and humidity. The supplied data, a snapshot as of Friday, December 11, 2026, puts numbers on the first two:

- 52.6% of all stock (64,569 units in 54 lots) expires within 21 days, and 8 lots have already expired.
- About $416,000 is still on order for 10 parts that are already covered through January.
- 70 candy canes are on hand, order lines already due need 86, and six overdue shipments carry 1,737 more.
- Two of the six suppliers are late on 38% of deliveries. The other four are late on 6.5%.

Charts and alerts can show all of this. They do not say what to do first, what each option costs, or what was decided last week. The scenario does not say how Sam decides now.

## The Solution

Sam gets one screen, in plain words and large type, that works on a tablet. It shows the date of the data and the decision list. Each decision shows the effect of each option and states any assumption beside the number it affects. When Sam approves an option, the product's data changes, the list updates, and the decision is logged with who decided and when. The demo's timed reset restores the data.

- **Only real choices are on the list.** The supplied data gives five: candy canes today, ordering short parts, stopping purchases of parts already covered, keeping or relaxing the 3-week shipping rule (stock that expires within 3 weeks is not shipped), and moving work between suppliers.
- **Jobs and warnings sit in a separate "to do and watch" strip:** removing expired stock, chasing overdue shipments, the pack-first list, and the storm warning from the humidity forecast.
- **The order is by deadline, then by money.** Decisions are grouped as today, this week, and later, with the most money at risk first in each group. This follows the product's own measures of urgency and severity.
- **Sam decides everything.** The screen says so. CrunchCo is small and Sam is the only person in the scenario. A large decision asks for a confirmation that shows the amount.

Beneath the list are the four contest tasks: on-time delivery by supplier, the next-expiring-lot API, humidity alerts raised from the weather forecast, and the warehouse KPIs.

The MCP server offers the same decisions through OcuDocket's own REST API. A canned request, one command with no model, shows it working.

## What Makes This Different

A ranked list of decisions with options is an established pattern in large supply chain tools. OcuDocket differs in fit and in decision quality. It fits a small warehouse and a non-technical user, with nothing to configure. Its decisions have real numbers from the dataset, an action that visibly changes the data, and plain statements of doubt.

- **It says what the data cannot tell it.** A decision based on the demand forecast says so and offers a cautious option, such as ordering for December only. The storm warning shows how much stock is exposed and claims nothing more.
- **Every number has a date and can be checked.** All figures are "as of" a date shown on the screen, so they are the same on every machine. Each decision shows its reason and its numbers. Supply Chain Orchestrator's shipped analytics use today's date and change daily.
- **AI assistants can use it too.** We found no MCP server for Supply Chain Orchestrator as of November 28, 2026. Ours reuses a framework the owner already publishes.

## Who This Serves

- **Sam**, a non-technical warehouse manager.
- **The expert jury and the contest team**, who run the install as written and judge on Complexity, Clarity of Instructions, Developer Experience, Applicability, and Usability.
- **The owner**, who is building it to gain working experience with Supply Chain Orchestrator.
- **Developers and people who use an AI assistant**, through the MCP server.

## Success Criteria

- A place in the top three of the Experts nomination.
- The install works exactly as the README says, with one command on a clean machine, and reaches a working screen within minutes.
- A visitor to the online demo, with no sign-in, completes one decision by following the short script on the page. The target is about two minutes, timed before the release.
- All four tasks give correct answers for the snapshot, with each KPI's definition shown.
- Everything works with no model and no key, except a model-driven demonstration of the MCP server. If the MCP server ships, its canned request runs with one command and returns the same decisions the screen shows.
- Bonus points: the target is all 29 on the contest's list and the minimum is 16, subject to definitions not yet published.
- The owner gains working experience with the issue flow, the cubes, and the KPIs.

## Scope and Cut Line

The public release is on December 17 or 18. The code freeze is Sunday, December 20, 2026, at 11:59 PM Eastern Time, with no releases after it. So the build order is also the cut line. Each step is complete on its own and leaves OcuDocket releasable, and cuts come from the end.

| Step | Contents |
| --- | --- |
| 0 | The one-command install and the screen's shell |
| 1 | The four contest tasks, with IRIS BI dashboards and Embedded Python in the weather fetch. A complete entry on its own. |
| 2 | The end-to-end decision flow and the decision log, on expiring stock: the 3-week rule, stopping purchases, removing expired stock, and the pack-first list |
| 3 | The other supply decisions: candy canes, ordering short parts, moving work between suppliers, and chasing overdue shipments. The IPM package. |
| 4 | The storm warning and a health view for the data feeds |
| 5 | A second dataset and its generator, a published back-test of the arrival estimate, and polish |
| 6 | The MCP server with its canned request. In scope, and the first planned step to be cut. |
| 7 | Only if time allows: one what-if, a printable Monday briefing, and a phone layout |

**Must ship:** steps 0 to 2, the Docker install, the README with its bonus table, the online demo with a timed reset, and tests against a live instance of the required image.

**Out:** any AI model or chat inside OcuDocket, or anything that needs a model to work. A model may appear only in a demonstration of the MCP server. Also out: any dependence on the Workbench tool at run time, substitute-part options, and passing decisions to a purchasing role.

## Limits and Defaults

- Data limits (handoff, section 3). Expiring stock is the dominant problem. Late suppliers are real as a measurement and small as a cause. The supply gap exists only against the demand forecast. Humidity has no data behind it.
- The MCP server earns no bonus points and does not by itself answer the judges' question about Sam. It runs outside the product's container, so the IPM package cannot install it and the online demo cannot reach it directly.
- The as-of date defaults to the snapshot date, Friday, December 11, 2026, and the list can also show Monday, December 14. The organizers have been asked which date is "today" and have not answered. If they name a date, the default changes to it.

## Open Questions

These are for the PRD (product requirements document) and the architecture. Where there is a recommendation, it is in the handoff, section 9, or in the addendum.

- Whether a public demo is allowed under the Community Edition license. The organizers have been asked and have not answered.
- How Sam signs in on a local install.
- How the screen is served.
- How the product raises one issue per decision instead of one per data row.
- Whether items in the "to do and watch" strip go through the product's issue flow.
- Which categories of goods are humidity-sensitive by default.
- Where the MCP server runs, whether its canned request can also run from the online demo page, and where a model appears in its demonstration.
