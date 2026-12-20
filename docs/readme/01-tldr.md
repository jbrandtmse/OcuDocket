# OcuDocket

## TL;DR

On the contest's data, the largest decision on Sam's list is "Stop buying parts that are already covered": <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.stoppable.value -->$343,457.50 at risk, deadline Sunday, December 13, 2026. Sam approves the recommended option, and OcuDocket cancels <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.stoppable.lines -->172 purchase order lines in Supply Chain Orchestrator's own data. The value on order for covered parts goes from <!-- expected: supplied/2026-12-11/step-2a-engine/supply.covered.on-order.value -->$415,894.50 to <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.after.value -->$72,437.00, and the decision log keeps both figures.

OcuDocket is a decision list for Sam, the warehouse manager in the Holiday Rush scenario, built on InterSystems Supply Chain Orchestrator. Each decision is one of the product's issues, and Approve goes through the product's workflow and its data API, so the real change is made in the product's data. If a change fails, OcuDocket puts back what it already changed. Every decision is logged with its effect before and after. The recommendations come from stated rules, run as Embedded Python inside IRIS, with no AI model: five kinds of decisions, each with its figures, options and deadline, plus three warehouse jobs and a storm warning.

It installs with one command in Docker or with IPM, and it has an online demo at https://demo.ocudocket.com/.
