"""The lines of the owner-approved README pass (Story 30.27) that the parts hold, for `check_placed_lines` in test_readme_whole_entry.py.

A key is a path from the repository root. For a part of the pass that is new (02a, 04a, 04b, 50) the list is the whole part, in order,
one entry for each line that is not blank. For a part the pass changed, or the release notes, the list is the lines the pass
placed, each of which must be a line of the file. A line is compared after its white space is squeezed. The file holds no test.
"""

PLACED_LINES = {'docs/readme/02a-how-it-uses-supply-chain-orchestrator.md': ['## How it uses Supply Chain Orchestrator',
                                                              "The rules and the screen are OcuDocket's own. The "
                                                              'issues, their analysis, the workflow, the KPI '
                                                              'framework and the data are Supply Chain '
                                                              "Orchestrator's. [How OcuDocket is "
                                                              'built](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/architecture.md) '
                                                              "has the diagram of a decision's life.",
                                                              '| What OcuDocket does | Supply Chain Orchestrator '
                                                              'feature | Where in the code |',
                                                              '| --- | --- | --- |',
                                                              '| Records for the decisions, jobs and warnings that '
                                                              'the rules find, and for the weather readings and the '
                                                              'settings | Data model: five custom objects and one '
                                                              'custom attribute, made through the data model API | '
                                                              '[`CustomObjectDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/CustomObjectDeclaration.cls), '
                                                              '[`DataModel.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/DataModel.cls) '
                                                              '|',
                                                              '| One issue for each decision, job and warning | '
                                                              'Issue management: nine issue KPIs (KPIs that generate '
                                                              'issues), each over a cube of those records | '
                                                              '[`IssueKpiDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/IssueKpiDeclaration.cls), '
                                                              '[`Issues.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Issues.cls) '
                                                              '|',
                                                              "| A decision's options and its recommended option | "
                                                              'Issue analysis: a business process writes the root '
                                                              'cause, an action scenario for each option and the '
                                                              'recommendation | '
                                                              '[`Analysis.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Analysis.cls) '
                                                              '|',
                                                              '| The wait for Sam, and Approve | Workflow: the '
                                                              "process sends a workflow task, and the product's "
                                                              'decision call (`completeissueworkflow`) resumes it '
                                                              'with the option Sam chose | '
                                                              '[`WorkflowItem.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/WorkflowItem.cls), '
                                                              '[`Issues.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Issues.cls) '
                                                              '|',
                                                              '| The change, row by row; if a row fails, the rows '
                                                              'already changed are put back (one limit is stated '
                                                              'under "No Undo") | Data API: one call for each record '
                                                              '| '
                                                              '[`Executor.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Flow/Executor.cls), '
                                                              '[`DataApi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/DataApi.cls) '
                                                              '|',
                                                              '| Task 1: the on-time share of each supplier | '
                                                              "Analytics Cube and Business KPI: OcuDocket's own cube "
                                                              'and two KPIs, defined and read through the KPI API | '
                                                              '[`OnTime.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/BI/OnTime.cls), '
                                                              '[`OnTimeKpi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/OnTimeKpi.cls), '
                                                              '[`Kpis.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Kpis.cls) '
                                                              '|',
                                                              '| Task 2: the next-expiring lot | SCO inventory data '
                                                              'behind an IRIS REST API | '
                                                              '[`Lots.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Api/Lots.cls) '
                                                              '|',
                                                              '| Task 3: humidity readings in, an issue out | Data '
                                                              'Integration, Business KPI and Issue Management: a '
                                                              'business service of the production fetches the '
                                                              'forecast, the readings are kept in a custom object, '
                                                              'and an issue KPI raises one issue for each humid '
                                                              'period | '
                                                              '[`Weather.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Flow/Weather.cls), '
                                                              '[`StormWarningKpi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/StormWarningKpi.cls) '
                                                              '|',
                                                              '| Task 4: the warehouse KPIs and the dashboard | '
                                                              'Analytics Cube, Business KPI and Dashboard: KPIs over '
                                                              "OcuDocket's own cubes, shown as tiles and on an IRIS "
                                                              'BI dashboard | '
                                                              '[`KpiDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/KpiDeclaration.cls), '
                                                              '[`Dashboards.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/BI/Dashboards.cls) '
                                                              '|',
                                                              '| Where it runs | Interoperability production: eight '
                                                              "items added to the product's own production. One of "
                                                              'them, a single job, applies the changes one at a time '
                                                              '| '
                                                              '[`Production.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Production.cls) '
                                                              '|',
                                                              "The online demo does not serve the product's own "
                                                              'pages, so these pictures are from a local install:',
                                                              '![One decision as Supply Chain Orchestrator holds it: '
                                                              'the issue, its options and the workflow task that '
                                                              'waits for a '
                                                              'choice](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-issue-options.png?raw=true)',
                                                              "![The product's interoperability production with "
                                                              "OcuDocket's "
                                                              'items](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-production-items.png?raw=true)',
                                                              "![One purchase order line in the product's data "
                                                              'before an approval and after '
                                                              'it](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-order-line-before-after.png?raw=true)'],
 'docs/readme/03-five-minutes-as-sam.md': ['1. Sam signs in. The header shows the date the data is as of: a Friday, '
                                           "the day the contest's data was taken. OcuDocket works the list for that "
                                           'day, whichever day Sam opens it. The guide says what to do next: "Open '
                                           'the largest decision: Stop buying parts that are already covered."',
                                           '3. Sam reads the reason, presses "Approve" on the recommended option and '
                                           'agrees to the amount. The change is not instant, and the screen shows '
                                           'its progress.'],
 'docs/readme/04a-how-this-was-built.md': ['## How this was built',
                                           'I built OcuDocket with Claude Code agents, working to the BMAD Method. A '
                                           'brief, a requirements document, a UX design and an architecture came '
                                           'before any code. Then the work went story by story, and each story was '
                                           'specified, built, reviewed and tested before the next.',
                                           'The idea, the product decisions and the final review are mine. The '
                                           'agents wrote most of the code and the tests.',
                                           'The working records are in this repository on purpose, so that you can '
                                           'see how it was made:',
                                           '- `_bmad-output/planning-artifacts/`: the brief, the requirements, the '
                                           'UX design, the architecture and the epics. They are planning documents '
                                           'for a contest entry, and they say so plainly, goals included.',
                                           '- `_bmad-output/implementation-artifacts/`: a specification for each '
                                           'story with its review findings, the logs of each run, and the ledger of '
                                           'deferred work, with what was accepted and left as it is.',
                                           '- `docs/handoff/`: the hand-over document the build started from.',
                                           "- `_bmad/`, `.claude/` and `CLAUDE.md`: the method's settings and the "
                                           'rules the agents worked under.',
                                           'None of this is part of the product. The Docker image and the IPM '
                                           'package do not contain these folders.'],
 'docs/readme/04b-how-it-was-tested.md': ['## How it was tested',
                                          '[![Online demo '
                                          'check](https://github.com/jbrandtmse/OcuDocket/actions/workflows/demo-check.yml/badge.svg)](https://github.com/jbrandtmse/OcuDocket/actions/workflows/demo-check.yml)',
                                          'The repository holds 1,329 ObjectScript test methods, 1,972 Python tests '
                                          "and 1,491 tests of the screen. Before the release, this README's install "
                                          'commands were run as written on clean GitHub-hosted runners, with Docker '
                                          'on Linux x86_64 and arm64 and with IPM on x86_64, and on each runner the '
                                          "four task checks matched this README's figures: see [Tested "
                                          'on](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/41-tested-on.md) '
                                          'and the records in '
                                          '[`docs/rehearsal/`](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/). '
                                          'This badge is a scheduled check that asks the online demo for its '
                                          'sign-in, its status and its four task checks. GitHub starts it every few '
                                          'hours.'],
 'docs/readme/06-tour.md': ['3. **Approve.** Press "Approve" on the recommended option and agree to the amount. This '
                            "is not instant: the product's decision call takes about five seconds, and then "
                            "OcuDocket writes each line through the product's data API and works the list again. "
                            'After ten seconds the screen says "Still working. This can take up to a minute." The '
                            'home view says "Done." with the value on order for the covered parts before and after, '
                            'and the decision count shows "Changed".'],
 'docs/readme/07-four-tasks.md': ["- **Task 1, the on-time KPI.** Each supplier's on-time share comes from two raw "
                                  "KPIs of the product's KPI framework: its delivered shipments, and those delivered "
                                  "on time. OcuDocket works the share from the two counts, because the product's "
                                  'percentage KPI rounds its value up to a whole percent. Task check: "Supplier '
                                  'performance KPI", https://demo.ocudocket.com/ocudocket/#/supplier-kpi (local: '
                                  'http://localhost:52773/ocudocket/#/supplier-kpi). Page: [Task 1: the supplier '
                                  'performance '
                                  'KPI](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/51-on-time.md).',
                                  '- **Task 3, the humidity issue.** OcuDocket reads the weather forecast for the '
                                  "warehouse, and the product's own KPI raises one issue for each humid period: the "
                                  'storm warning. It is a warning and not a decision: the data has no storage zones, '
                                  'no flag for goods that humidity harms and no reading from inside the warehouse, '
                                  'so the warning states how much soft goods stock is exposed and offers no option. '
                                  'Task check: "Humidity alerts", '
                                  'https://demo.ocudocket.com/ocudocket/#/humidity-alerts (local: '
                                  'http://localhost:52773/ocudocket/#/humidity-alerts). Page: [Task 3, humidity '
                                  'alerts: the storm '
                                  'warning](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/53-humidity.md).',
                                  'If `./install.sh` printed another port, use that port here and in the other '
                                  'commands of this README.'],
 'docs/readme/10-install.md': ['Get the repository:',
                               '```text',
                               'git clone https://github.com/jbrandtmse/OcuDocket.git',
                               'cd OcuDocket',
                               '```',
                               "Then run this in the repository's folder:",
                               'With the images already there, the command took between 2 min 18 s and 3 min 7 s in '
                               'four installs on clean GitHub-hosted runners, on Linux x86_64 and arm64 ([the '
                               'records of those '
                               'installs](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/41-tested-on.md)).',
                               '`./install.sh` also builds and starts Apache Superset, on a second host port, after '
                               'it has started OcuDocket. If Superset cannot be built or does not become healthy, '
                               "the script still prints OcuDocket's address and OcuDocket runs, but the script ends "
                               'with exit code 1. To install without Superset, put the line `COMPOSE_PROFILES=` in '
                               '`.env` before the first install. See '
                               '[Superset](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/15-superset.md).'],
 'docs/readme/11-ipm.md': ['### From the package registry',
                           '### From this folder',
                           '### What the install does',
                           'In the `SC` namespace of an instance that has the package manager, one line installs the '
                           'package published with the Open Exchange listing:',
                           '```text',
                           'zpm "install ocudocket"',
                           '```',
                           'If the package manager has no repository yet, run `zpm "repo -r -n registry -url '
                           'https://pm.community.intersystems.com/"` first. If the instance has no package manager, '
                           'do the copy and the two `%SYS` lines of "From this folder" first, then run the line '
                           'above in place of `zpm "load /tmp/ocudocket"`. What the install does then is the same '
                           'both ways, and "What the install does" below describes it.'],
 'docs/readme/30-api.md': ['The published contract is '
                           '[`contract/ocudocket-api.json`](https://github.com/jbrandtmse/OcuDocket/blob/main/contract/ocudocket-api.json) '
                           '(OpenAPI 3.1) in this repository.'],
 'docs/readme/35-decisions.md': ['A uid that is not on the list gets the error `not-found`.'],
 'docs/readme/50-for-developers.md': ['## For developers',
                                      '- **Layout.** `src/OcuDocket/` holds the ObjectScript classes, `python/` the '
                                      'rules, `web/` the Angular screen, `mcp/` the MCP server, `contract/` the API '
                                      'contract and `ci/` the checks. [How OcuDocket is '
                                      'built](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/architecture.md) '
                                      'explains the design.',
                                      "- **Tests.** The project's CI runs the Python tests with `bash "
                                      'ci/tests/python-unit.test.sh` (no instance; Python 3.12), the ObjectScript '
                                      'tests with `bash ci/tier.sh 2` and `bash ci/tier.sh 3` (each starts a test '
                                      "instance in Docker), the MCP server's tests with `bash ci/mcp-tests.sh` and "
                                      "the screen's tests with `npm test` in `web/`.",
                                      '- **A decision kind** is a set of new files, found by convention: a Python '
                                      'module in `python/ocudocket/kinds/` that states `STEP`, `KIND`, `detect`, '
                                      '`plan` and `figures`; its issue KPI, a class of a few lines that extends '
                                      '`OcuDocket.Ops.CandidateKpiDeclaration`; its words, a class that extends '
                                      '`OcuDocket.Text.Catalog`; and its expected figures under `expected/`.'],
 'docs/release/notes.md': ["- The decision list, the KPI tiles and a decision's page now fit a phone's screen.",
                           "- A decision's page and its entry in the decision log show the Supply Chain Orchestrator "
                           'issue behind the decision.',
                           '- The charts of the IRIS BI dashboard "OcuDocket KPIs" are easier to read.',
                           "- Two labels in the online demo's header have plainer words, and the recorded storm "
                           'warning says that it comes from a recorded sample.',
                           '- An instance installed from an earlier version is refused at its start by 1.0.2. To '
                           'move to 1.0.2, install on a new volume (`docker compose down -v`, then `./install.sh`). '
                           '`docker compose down -v` deletes the instance and all its data.']}
