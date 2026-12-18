# OcuDocket

## TL;DR

OcuDocket is a Monday-morning decision list for Sam, the warehouse manager in the Holiday Rush scenario, built on InterSystems Supply Chain Orchestrator. Stated rules, which run as Embedded Python inside IRIS with no AI model, turn the warehouse's data into five kinds of decisions, each with its figures, options and deadline, plus three warehouse jobs and a storm warning. When Sam approves an option, OcuDocket makes the real change in the product's data. If a change fails, it puts back what it already changed (one limit is stated under "No Undo"). Every decision is logged with its effect before and after, and it stands until a reset: there is no Undo. It installs with one command in Docker or with IPM, and it has an online demo at https://demo.ocudocket.com/.
