# OcuDocket

## TL;DR

OcuDocket is a decision list for Sam, the warehouse manager in the contest's Holiday Rush scenario, built on InterSystems Supply Chain Orchestrator. On a Monday morning in the holiday rush, Sam already knows something is wrong. OcuDocket says what to decide, why and by when, from stated rules with no AI model. When Sam presses Approve, the change is made in Supply Chain Orchestrator's own data, and a log keeps the effect before and after.

**[Online demo](https://demo.ocudocket.com/)** · [Install](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md#install) · [Bonus Table](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md#bonus-table) · [The tests](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md#how-it-was-tested)

| The scenario's problem | What Sam sees for it |
| --- | --- |
| Late suppliers | The decision "Move orders away from unreliable suppliers", the job "Chase overdue shipments" and each supplier's on-time share |
| Expiring stock | The decisions "Stop buying parts that are already covered" and "Keep or relax the 3-week shipping rule", the jobs "Remove expired stock" and "Pack these lots first this week", and the next-expiring lot of a part |
| Humidity | A storm warning that Supply Chain Orchestrator raises as an issue from the weather forecast, with the soft goods stock at risk |

[![Online demo check](https://github.com/jbrandtmse/OcuDocket/actions/workflows/demo-check.yml/badge.svg)](https://github.com/jbrandtmse/OcuDocket/actions/workflows/demo-check.yml) The repository holds 1,329 ObjectScript test methods, 1,972 Python tests and 1,491 tests of the screen. The install commands were run as written on clean GitHub-hosted runners, on Linux x86_64 and arm64. The online demo runs the contest's data, and four pages on it set this README's figures beside the live ones.

On the contest's data, the largest decision on Sam's list is "Stop buying parts that are already covered": <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.stoppable.value -->$343,457.50 at risk, deadline Sunday, December 13, 2026. Sam approves the recommended option, and OcuDocket cancels <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.stoppable.lines -->172 purchase order lines in Supply Chain Orchestrator's own data. The value on order for covered parts goes from <!-- expected: supplied/2026-12-11/step-2a-engine/supply.covered.on-order.value -->$415,894.50 to <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.after.value -->$72,437.00, and the decision log keeps both figures. This is the expiring-stock problem caught before the stock arrives: the parts are covered without what is on order, and their stock is already expiring.

Each decision is one of Supply Chain Orchestrator's issues, and Approve goes through its workflow and its data API. If a change fails, OcuDocket puts back what it already changed (with [one stated limit](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md#no-undo)). The rules run as Embedded Python inside IRIS. The list holds five kinds of decisions, each with its figures, options and deadline, plus three warehouse jobs and a storm warning. Two of the kinds answer a problem that the scenario does not name: parts that will run short.

It installs with one command in Docker or with IPM.
