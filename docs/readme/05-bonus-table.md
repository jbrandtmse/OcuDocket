## Bonus Table

Each row is subject to the contest's published bonus definitions.

| Bonus Title | Proof | Added |
| --- | --- | --- |
| Build Your Own Dataset | A second dataset in `data/second/`, made by OcuDocket's own dataset generator (`python/ocudocket_tools/generator.py`) from seed `1` and the snapshot date 2026-12-11. It has the supplied catalog with its own orders, stock, shipments, demand, prices and dates. It installs with `OCUDOCKET_DATASET=second` (see "A second dataset"), and its expected figures are in `expected/second/2026-12-11/`. Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review. | + |
| Business Intelligence Visualization | A Tableau Desktop workbook, `bi/tableau/OcuDocket.twb`, with the dashboard "Late shipments and the sales orders they hold up". Sam picks a supplier and sees its late shipments and the sales orders they hold up, to decide which supplier to call. It reads two of OcuDocket's three read-only SQL views over a read-only account (see "[Tableau](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/16-tableau.md)"). | + |
| Embedded Python | OcuDocket's rules (every decision, job and warning) are Python packages in `python/` that IRIS runs as Embedded Python through `OcuDocket.Rules.Bridge`. So do the weather feed and the dataset generator (`##class(OcuDocket.Ops.Generator).Run`). | + |
| Docker Container Usage | `./install.sh` (or `docker compose up -d`) runs OcuDocket on the required Supply Chain Orchestrator Community Edition image. "Five minutes as Sam" walks one warehouse task after the install. | + |
| Implement an InterSystems Community Idea | "[Data feed health](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/59-feed-health.md)" implements the idea DPI-I-772, "Add an "error stats" visualizer (graph, dashboard or KPI) to production interface": https://ideas.intersystems.com/ideas/DPI-I-772. It counts the weather feed's attempts and errors by type, so Sam can tell whether a humidity reading that looks old comes from a failing feed. | + |
| Find a Bug in Supply Chain Orchestrator | https://github.com/intersystems-community/sco-bug-reports/issues/7 and https://github.com/intersystems-community/sco-bug-reports/issues/8 | + |
