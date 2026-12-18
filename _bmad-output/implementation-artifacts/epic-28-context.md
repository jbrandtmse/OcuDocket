# Epic 28 Context: The published back-test

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Publish a back-test that shows a reader (a contest juror) how well OcuDocket's estimated arrival performs against the real delivery record, so they can trust the arrival date the screen shows. The back-test compares three arrival estimates with the actual delivery date over every delivered shipment in the supplied dataset, the result table goes in the README, and anyone with Docker and the repository can reproduce it with one command. It is build step `back-test`, a planned (not must-ship) lane that adds no screen surface.

## Stories

- Story 28.1: Publish the back-test of the arrival estimates

## Requirements & Constraints

- Measure three estimates against the actual delivery date, over all delivered shipments, as mean absolute error in days: (1) the ship date plus 3 days, (2) the ETA field, (3) the requested delivery date.
- On the supplied dataset the result must be 1,667 delivered shipments and 1.43, 2.09 and 2.19 days respectively, to two decimals. These match frozen reference figures; a mismatch is a defect, not a figure to update.
- Those figures are stated in exactly one place: the back-test's own file under `expected/`. The tier 1 test and the README check both read them from there; no test, doc or code hard-codes them.
- The one command prints the three estimates with their mean absolute errors and the shipment count, and needs nothing beyond what the install already needs (Docker and the repository). No AI model and no API key anywhere.
- Same answer everywhere: identical output on every machine and every day for the same dataset.
- README text goes in its own file under `docs/readme/`, giving the result table and the one command; the README check must pass. README is English; public text quotes no product source (cite a product class by name only).
- Schedule: last day to start is December 14, target complete December 15; feature freeze is Thursday, December 17, 8 PM Pacific. Among planned lanes the back-test is fifth in the cut order (after health view, second dataset, step 3, soft goods; before the MCP server). It must be complete on its own with its tests and leave OcuDocket releasable.

## Technical Decisions

- **Location:** the back-test is a module in `python/ocudocket_tools/` (the tools package, alongside the dataset generator). It is not part of the pure rules core `ocudocket`.
- **Its own measure:** "ship date plus 3 days", with no as-of clamp, is the back-test's own measure, kept in its module. It is not the engine's/glossary's estimated arrival (which clamps to the as-of date and gives none for an overdue shipment), and it must not wait for or import anything from step 3.
- **Data access:** read the dataset through `ocudocket_io` (the CSV reader reads the supplied dataset's folder by its manifest for tier 1; the tables reader reads the instance's tables by SQL). Depend on no step 3 file, so the back-test runs whether or not step 3 shipped.
- **Running in the instance:** the one command runs the back-test inside the instance through the `OcuDocket.Rules` bridge's existing entry point for running a named tool with its arguments in Embedded Python (provided by Story 1.10). A new tool is a new module only; this epic edits no bridge file. ObjectScript reaches Python only through that bridge; a float crossing it is an error, so return plain data (strings/ints, e.g. the error figures as formatted strings).
- **Python on the instance:** `ocudocket_tools` is copied to its own folder under the manager directory's `python/`; nothing is installed with pip at install or run time, and nothing reloads a module in a running process (restart after Python changes).
- **Expected file:** expected answers live only at `expected/<dataset>/<as-of>/<owner>.json` as `{"figures": {"<name>": <value>}}`. Epic 28 owns its own file for the back-test figures.
- **README assembly:** `README.md` is assembled from `docs/readme/NN-name.md` in name order by `ci/release-tree.sh`. Any block CI runs word for word (such as the one command) carries a `<!-- ci-run: <name> -->` marker on the line above it.
- **CI static checks** (AD-1 import/class/SQL-write scan, clock-read check, step-name scan, drift checks, signature test) must pass. Step names allowed are `0`, `1`, `2a`, `health-view`, `second-dataset`, `3`, `soft-goods`, `back-test`. No story edits `release/steps`; switching the step on is part of the release procedure.
- **Tests:** tier 1 runs with Python 3.12 `unittest` only, no instance, no model, no key, in seconds. Tier 2 runs against a live instance when instance code is touched.

## Cross-Story Dependencies

- Opens after Epics 12 to 17 are merged (step 2a complete).
- Relies on Story 1.10's `OcuDocket.Rules` tool entry point and the `ocudocket_io` dataset readers; edits neither.
- Independent of Epic 22 and the rest of step 3 by design.
- Epic 30's README assembly and README check consume this epic's `docs/readme/` file and `expected/` file (the back-test result and command are a README item "when shipped").
