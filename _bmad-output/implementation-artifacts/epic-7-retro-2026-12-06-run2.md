---
epic: 7
date: 2026-12-06
verdict: accepted-with-open-items
criteria: declared
headless: true
---

# Epic 7 retrospective, second run: Task 3, humidity alerts and the storm warning

This is the retrospective of record for Epic 7. It judges the epic as it stands after the two stories added once the first run was written. The first run, `epic-7-retro-2026-12-06.md` (verdict `rejected` on one HIGH finding), is kept unchanged and is read here as evidence.

## Epic summary

- **Epic:** 7, twelve stories, all `done` (`sprint_status.py detect-epic --epic 7`: `story_count` 12, `pending_stories` empty, `retro_status` done). In the order they were built:
  - 7.0 the Epic 3 deferred cleanup (`2787c94`, `f967090`)
  - 7.6 the storm warning module (`41e26ae`, `86da2c7`)
  - 7.7 gap-fill: install-tier lanes, second-attempt install, tier 3 cap (`532b1a5`, `99759bc`)
  - 7.8 the weather service reader, the recording tool, the sample's seed declaration (`fa58079`, `5ad2202`)
  - 7.3 the live weather feed (`821d044`, `acfdc14`; integration fix `9b264cf`)
  - 7.1 the recorded sample (`006b4da`, `a72af60`)
  - 7.4 the humidity tile (`a5126e5`, `24822b6`; integration fix `c97b15b`)
  - 7.2 the recorded storm warning raised as the product's issue (`bfe1555`, `729b237`; lead fix `480caa2`)
  - 7.5 task check 3 and the README part (`3212eea`, `fea2e87`)
  - 7.9 the burn-down (`6a1504c`, `3f6fe2f`)
  - **7.10** (new since the first run) the fix-forward of the first run's HIGH and action items A-1 and A-2: the weather source defaults to `https://api.weather.gov`, every test instance is pinned to `https://weather-source.invalid`, and the station walk passes over a failing station (`2dbd0ab`, review patches `b50cf54`; cycle log 2026-12-06T10:05:29Z to 15:36:40Z).
  - **7.11** (new) the conditions of the delegated owner answers U-93, U-96, U-97 and U-101 (`ffb86fa`, review patches `7fa2153`; lead test fix `95490536`, reviewed inside 7.11's code review).
- **Owner answers:** U-73, U-82 (B: the National Weather Service for the sample and the live feed), U-85, U-87, U-93, U-96, U-97, U-101 (the last four kept with conditions, carried by 7.11; cycle log lines 253-256, 285).
- **Integrate-forward:** Epics 5 and 8 were merged in before Story 7.2 (merge `ec3cc66`, feature head `6bbda26`), with two integration fixes, `9b264cf` and `c97b15b` (see Assumptions on the dispatch's commit names).
- **Diff range:** provisioned at `e1be15a`. Epic 7's own work is two merge-free segments on the first-parent spine; `git_evidence.py` ran on each, and once more on the part added since the first run:
  - `e1be15a..adcf5b3`: 80 commits (7.0, 7.6, 7.7, 7.8, 7.3, 7.1, 7.4); +17,882 / -629 outside `_bmad-output`.
  - `ec3cc66..HEAD`: 61 commits (the integration fixes, 7.2, 7.5, 7.9, 7.10, 7.11); +5,608 / -803.
  - `ce5ed07a..HEAD` (since the first run): 20 commits, 49 files, +1,672 / -187 outside `_bmad-output` (7.10: 12 commits, 7.11: 10).
  - Net epic diff with the merge resolution, `git diff 6bbda26 HEAD` outside `_bmad-output`: 166 files, +22,550 / -485 (162 files, +14,256 / -485 without the recorded weather JSON).
- **Evidence available:**
  - the Epic 7 block of `epics.md` (lines 3020-3460, Stories 7.10 and 7.11 added with dated notes)
  - the twelve specs `spec-7-*.md`, `epic-7-context.md` and `cycle-log-epic-7.md` (288 lines)
  - `sprint-status.yaml`, `deferred-work.md` (DW-360 to DW-364 new), the architecture spine (new Conventions row "Test-stack weather pin", spine line 575)
  - the first run's retrospective and the Epic 3 retrospective
- **Evidence missing:** stage session transcripts are not kept in the repository. Process lessons come from the cycle log and the specs.
- **CI:** still no hosted run of Epic 7 (`ci=unavailable reason=no_push_trigger` on every `committed` entry, including 7.10 and 7.11). One run is approved after the next integrate-forward (cycle log line 287: CI option A, run 11 of 15). Verification remains local.
- **Burn-down (re-run):** `to_decision_sheet=4` (DW-259, DW-276, DW-341, DW-363), `drain_ratio=0.88`, 66 filed and 58 terminal plus 1 routed out this epic (cycle log line 288).

## Findings

Severities are the lead's, set without the owner. Each finding carries its source and two dispositions: this instance, and what would prevent the next. Every lens finding below was re-checked at the source at HEAD `0478c50b`.

### What the later stories closed from the first run

| First-run finding | Status at HEAD | Evidence |
|---|---|---|
| 1 HIGH: step 1 install never takes in live humidity | **closed** | `Config.DefaultWeatherSource = "https://api.weather.gov"` (`src/OcuDocket/Core/Config.cls:24`); absent gives the default, present-and-empty gives no fetch (`IsSet` and `WeatherSourceFromEnvironment`, `:49-70`); `.env.example:13-14` lists it; every `ci/stack.sh` stack, tree and bare container is pinned (`ci/stack.sh:280`, `ci/install-tier/lib.sh` `tree_env`, `ci/bare-compose.yml`); `ci/hermetic.py` in `ci/static-checks.sh`; `dashboards.sh` sees a first attempt once ready. Confirmed at runtime by this run (Behavior verification). Residual risks: findings R2-1, R2-2 and DW-361. |
| 2 LOW: Story 7.6's AC block duplicated in `epics.md` | open | still at `epics.md:3090-3104` |
| 3 MED: one failing station discards a good forecast | **closed** | `weather_feed._current_observation` (`python/ocudocket_io/weather_feed.py:154-165`) passes over `NoAnswer`, `Refused`, `Unreadable`, `ValueError`; `StationFailureTest` (each failure at each position) and three `WeatherTest` stand-in cases; mutation `continue`→`break` red (spec-7-10 lines 247, 254). Residual: R2-3, R2-4, R2-9. |
| 4 MED: cube lock matched by error text, no lock test on the production path | open | `src/OcuDocket/BI/BuildCubes.cls:21` unchanged (BI is contended) |
| 5 MED: restart wait exceeds the install ceiling | open, **widened** by 7.10 (R2-3) | DW-341 on the decision sheet |
| 6 MED: every feed attempt rebuilds every own cube; readings never pruned | open, **no longer hidden** | Before 7.10 no install fetched by default; now every step 1 install does, and every step 1 test stack makes a `no-answer` attempt every 10 minutes (spec-7-10 Design Note 3). Lane times grew: `--dashboards` 267→310 s, `--on-time` 152→244 s (spec-7-10 Measurements). Still unmeasured; DW-259 on the decision sheet. |
| 7 MED: tier 3 and install-tier checks run only in non-PR jobs; no hosted run | open | `.github/workflows/ci.yml:91,136,161,206,297,343`; run approved, not yet made |
| 8 MED (accepted): one fetch that drops a period withdraws its warning for good | unchanged | open question stays with the owner |
| 9 LOW: Humidity area holds its own copy of the "listed" rule | open | 7.11 rewrote the same statement (`src/OcuDocket/Api/Humidity.cls:237`) and kept `listedAt IS NOT NULL AND listedAt <> ''` beside `Reconcile.WaitingCondition` |
| 10, 11, 14, 15, 16 LOW | open | no change in range |
| 12 LOW (public text): "48 hours" fixed in the catalog | open | `src/OcuDocket/Text/Humidity.cls:44` |
| 13 LOW: feed partial-write drops the recompute's status | open | `src/OcuDocket/Flow/Feed.cls:56-60` |
| 17 LOW: no-bash case no longer runs with no `.env` | open; 7.10 added the pin line to that `.env` (`ci/install-tier/no-bash.sh:18-19,37`), and the lane has not run since (R2-8) |
| 18 LOW (public text): 89.58 shown as "90%" | open; observed again on this run's stack |
| 19, 20 accepted | unchanged | |

### New findings: spec-to-implementation reconciliation

- **R2-1 MED (public text, claims): the default-on live call is disclosed only in `.env.example`, and its opt-out is read at install only.**
  - Source: `docs/readme/10-install.md:3` and `docs/readme/40-ipm.md:22` name github.com as the install's only network need and never mention the weather service; `THIRD-PARTY-NOTICES.md:33` still says "When a weather source is set, the live feed asks the same service", written when the default was empty. `Config.WeatherSource()` answers the recorded value first (`Config.cls:118-124`), so an `OCUDOCKET_WEATHER_SOURCE=` added to `.env` after an install changes nothing until the next install; an IPM install has no `.env` at all. `docs/readme/53-humidity.md:3` does say OcuDocket reads the National Weather Service forecast.
  - Story 7.10's review saw it and rejected the row because README text was off-limits to the story and is veto-window text (spec-7-10 line 148). No ledger entry was filed (`deferred-work.md` holds DW-360, 361, 363, 364 only): the dropped hand-off of the first run's finding 1 again, which action item A-7 was written to stop.
  - Latent: `release/steps` is `0`, so no shipped install has step 1 yet. When Story 30.5 switches it on, every install calls the service every 10 minutes.
  - Instance: **defer** to the owner (veto-window public text), before step 1 ships (item B-2). Prevention: A-7 (still open).
- **R2-5 MED: Story 7.11's U-96 condition as the owner worded it is met only for Epic 7's reads.** The AC (`epics.md:3455-3457`) scopes it to the reads Epic 7 added, and those six are constant and pinned (`python/tests/test_lots_source.py` `ConstantSqlTest`). Seven older allow-listed reads stay non-constant in a frozen list, and a new caller of a frozen read passes with no test failing. Escalated to the owner as DW-363 (decision sheet). Instance: **defer** (tracked). Prevention: none beyond the owner's ruling.

### New findings: diff-scope review (bmad-review lenses adversarial, edge-case-hunter, verification-gap over `ce5ed07a..HEAD`, boundaries weighted)

- **R2-2 MED: nothing keeps the shipped install's `OCUDOCKET_WEATHER_SOURCE` absent, so the first run's HIGH can come back with every check green.** Boundary: 7.10 with Story 1.1's install files.
  - Source: the iris service in `docker-compose.yml` has `env_file` only, and no test forbids an `environment` entry or a Dockerfile `ENV` for the variable (`ci/tests/package-files.test.sh` `compose_check` and `dockerfile_check` check neither; it checks `environment` only for `ci/bare-compose.yml`). `ci/tests/hermetic.test.sh:122` explicitly allows `OCUDOCKET_WEATHER_SOURCE: ""` in a compose file.
  - An edit in the style the superset service already uses (`${OCUDOCKET_WEATHER_SOURCE:-}`) or `ENV OCUDOCKET_WEATHER_SOURCE=` would make every README install record an empty source and never fetch, while every lane still sees its pin. The absent branch of `Record()` never runs in a real install, by design (only through the `ConfigEnv` double and the real `IsSet` in `ConfigTest`).
  - Instance: **fix** (item B-1). Prevention: a fix for a HIGH finding gets a guard against the edit that would undo it, not only a test of the behavior.
- **R2-3 MED: the station walk raised the worst-case attempt from about 135 s to about 225 s, past the 60-second stop wait of Story 7.9's restart.** Boundary: 7.10 with 7.9 (DW-219) and the first run's finding 5.
  - Source: `STATIONS_TRIED = 3` (`weather_feed.py:40`), `Weather.Timeout` 20 and `Pause` 5 (`Flow/Weather.cls:19,22`): 45 s per request with its one retry, five requests now where three ended the attempt before. `AfterInstall.StartItem` restarts a running weather item with `RestartItem(item, ChangesWait)`, `ChangesWait = 60` (`Ops/AfterInstall.cls:13,186-187`).
  - Lens arithmetic, not measured; whether a stop interrupts a bridge call in progress is unknown (inference). An upgrade landing on a slow attempt can stop with the weather message.
  - Instance: **defer** with DW-341 (item B-4). Prevention: a change that lengthens a job's longest call checks every wait that stops that job.
- **R2-4 MED (open question): after a 403 or 429 at a station, the walk asks the next station.**
  - Source: `weather_feed.py:163` catches `Refused`; before 7.10 a refusal ended the attempt. A 429 at the first station can lead to up to four more requests. The matrix row STATION_REFUSED asks for it (spec-7-10 line 48), the first run's A-2 asked for it, and the review rejected the row as spec-bound (spec-7-10 line 141).
  - U-82's condition says the live call retries a 403, 429 or 5xx once and then the screen falls back. Every default install now makes this call with the same generic User-Agent, so a rate limit met by more requests may risk that User-Agent being blocked for every install (inference).
  - Instance: **defer** to the owner (item B-3, Open questions). Prevention: an action item that changes how the product treats an outside service's refusal names the refusal kinds it covers.
- **R2-6 LOW (accepted): an upgrade of an install that recorded an empty source now records the default and fetches at once.** `Installer.Install` calls `Config.Record()` on every install (`Ops/Installer.cls:84`); with the variable absent it records `https://api.weather.gov` (`Config.cls:248-260`), and Story 7.9's restart starts the item. This is A-1 working as intended, and no shipped install has step 1. Recorded so later runs stop flagging it; R2-1 covers the disclosure.
- **R2-7 LOW: the hermetic guards rest on literals and on one read after the install.**
  - `ci/tier.sh:185-199` reads the recorded source once, after the install and before any class runs.
  - The `ConfigEnv` double treats a missing node as absent (`src/OcuDocket/Test/Core/ConfigEnv.cls:13-16`), so a test that calls `Record()` without the node writes the real default into the live record. Only `ConfigTest.OnBeforeAllTests` (`ConfigTest.cls:11-16`) and one line in `ContextTest` (`:131`) guard it, and neither guard is pinned.
  - `ci/hermetic.py` rules (b) and (c) see literals only: a read of `#DefaultWeatherSource`, or a `${X:-<address>}` default, passes.
  - A kept `.env` weather line is not re-checked on `reload` (`ci/stack.sh:289-290`).
  - Latent while tier stacks run step 0 (DW-361, routed to Story 30.5). Instance: **defer** (item B-5).
- **R2-8 LOW (verification): the README-tree and IPM lanes never read the recorded source, and `--no-bash` has not run since 7.10.** Only `on-time.sh:100-119` and `dashboards.sh:121-133` read it. `--no-bash` was skipped (port 52773 taken; spec-7-10 line 275), and its `.env` comparison now includes the pin. Every runtime check of 7.10 and 7.11 runs in non-PR jobs only. Instance: **defer** to the approved hosted run (first-run A-5, in progress).
- **R2-9 LOW (accepted): when every station fails, the attempt is `good` with an empty detail** (`weather_feed.py:163-164,186`; spec-7-10 Design Note 4). A lasting station outage shows only in `requests`. Accepted as specified; Epic 20, which counts feed outcomes, should know (spec-7-10 line 207).
- **R2-10 LOW (public text): one time, two labels.** The tile labels the recorded sample's data time "Weather data from" (`web/src/app/humidity/humidity-tile.component.html:15`); task check 3 labels the same `recorded.dataTime` "Recorded" (`web/src/app/humidity/humidity-check.component.html:1,6`). Story 7.11 kept the check's label on purpose (spec-7-11 Code Map), but the catalog's header comment still says the label is the same in all three states (`src/OcuDocket/Text/Humidity.cls:4-6`). Instance: **accept** the split as specified, fix the comment (item B-5); the owner may align them under U-93.
- **R2-11 LOW: the British-spelling lint is a closed list.** `ci/catalogs.py:45-82` covers eight stems of the -ize verbs in their British form. It misses the British forms of other common ones (optimize, customize, authorize, finalize and more) and the past tense of "gray". It runs on the catalogs and on `docs/readme/53-humidity.md` only (`python/tests/test_readme_humidity.py`), not on the other README parts. Instance: **defer** (item B-5).
- **R2-12 LOW: the constant-SQL pin scans `%ExecDirectNoPriv` only** (`python/tests/test_lots_source.py:31`). Product code builds SQL text from values through `%ExecDirect` and `%Prepare` (`Product/Dataset.cls:124`, `Product/Cubes.cls:83`, `Ops/AfterInstall.cls:315`), so a new read on another entry point escapes U-96's check. Instance: **defer** with DW-363 (owner).
- **R2-13 LOW: the install's first step now needs embedded Python.** `Config.IsSet` asks Python's `os.environ` (`Config.cls:49`), so with the variable absent `Record()` fails with a message naming `OCUDOCKET_WEATHER_SOURCE` when Python cannot load. The product needs Python anyway (the bridge, AD-1), so only the message misleads. Instance: **defer** (item B-5).

Rejected after re-checking:
- "Lane scripts start unpinned instances" (adversarial): false. The lanes that copy a tree and remove its `.env` start it through `ci/stack.sh` (`changes.sh:238`, `adapter.sh:135`, `demo.sh:134`, `screen.sh:54`, `rules.sh:139`), whose `write_env` pins it; the direct `docker compose up --force-recreate` calls (`default.sh:489`, `rules.sh:210`, `install-tier/stack.sh:101`) act on folders already pinned. The remaining future-lane risk is in R2-8.
- "The browser route handler throws on an error answer" (edge-case): already adjudicated in 7.11's review (spec-7-11, Rejected); the test goes red, never falsely green.
- "A next-step sentence the demo visitor cannot act on" (adversarial): already the orchestrator's veto item U-106 (cycle log line 287); listed under standing items.

### Aggregate views

- **Architecture delta (narrowed: derived from the changed files).** 7.10 added no class to `Flow/**`, `BI/**` or `contract/**` (spec-7-10 Footprint). New: `Config.IsSet` and `Config.WeatherSourceFromEnvironment`, the first standard-library Python call in `Core` (spec-7-10 Design Note 1 reads AD-1 as covering OcuDocket's packages only), `ci/hermetic.py` in the static checks, and the spine Conventions row "Test-stack weather pin" (`spine_write`, cycle log line 249). 7.11 removed `Api/Humidity.WarningsOf` (SQL text now constant) and added `Frame.savedCopy` (`web/src/app/shell/frame.ts:66`). AD gates: `result=none_required` for both.
- **Duplication map.** The weather-address rule is written three times: `ci/stack.sh` `weather_allowed`, `ci/tier.sh` `weather_hermetic`, `ci/hermetic.py hermetic()` (DW-360, wontfix-accepted with a `reopen_if`). The "listed" rule copy (first-run finding 9) survived 7.11's rewrite of the same line.
- **God-class / size growth.** No production god class: `Core/Config.cls` 382 lines, `weather_feed.py` 204, `Api/Humidity.cls` 281. Watch two files:
  - `ci/install-tier/lib.sh` is at 969 lines against the 1000-line script cap (`ci/static-checks.sh:222`); it was 895 at `e1be15a`.
  - `src/OcuDocket/Test/Flow/WeatherTest.cls` is at 902 lines (856 at the first run), still the split candidate.

  Both are in item B-5.
- **Pattern divergence.**
  - The 7.10 and 7.11 commits follow `<type>(story-7.<n>): ...` (`2dbd0ab`, `b50cf54`, `ffb86fa`, `7fa2153`).
  - **R2-14 LOW (process): Rule 22 slipped twice, once in each new QA stage** (`rule22_breach=1`: an `rm -f` on a `$` path, nothing removed; cycle log lines 259 and 275). The first run recorded none. Epic 1's A-7 (mechanical enforcement) is open and recurred.
  - **R2-15 LOW (process): commit names were recorded wrong.** The cycle log names `ee609cb` as the reviewed lead fix (line 277), but the fix is `95490536` (line 271; spec-7-11 review rows), and `ee609cb` is the "story 7.11 dev complete" bookkeeping commit. This run's dispatch carried the wrong name forward, and also named `a1593a7` (the cycle-log commit "integrate-forward complete") as an integration fix where the fix is `c97b15b`. Epic 1's A-9 recurred.
- **Integration and review.** The lead fix `95490536` (the bare compose check now allows the weather pin) was found by 7.11's implement stage and reviewed inside 7.11's code review (cycle log lines 271, 277; spec-7-11 review row on `package-files.test.sh`). That applies Epic 8's A-6 once.
- **Process.** Both stories took one implement pass and one review, with `rework=0` and no HIGH finding in either review (7.10: high 0, MED 3, LOW 10; 7.11: high 0, MED 2, LOW 13). Plan to commit took 320 minutes for 7.10, slowed by host load of 200 to 500, which failed one throwaway install (cycle log lines 261, 265, 267), and 140 minutes for 7.11. The Fix Pack from 7.11's review was applied as `[AMENDED 2026-12-06, U-93, Story 7.11]` notes (cycle log line 281). The first run's verdict was answered by a fix-forward ruled within an hour (`ruling` at 2026-12-06T10:05:29Z), not by a waiver.

## Behavior verification

This run exercised the first run's HIGH on a throwaway stack it started and tore down: `ci/stack.sh up --name e7r2 --env OCUDOCKET_STEPS=1`, working tree at HEAD `0478c50b` (clean), port 24236, `TMPDIR` the session scratchpad, never slot A. The live weather service was never called: the stack was pinned by design.

- **Refusal:** `ci/stack.sh up --name e7r2bad --env OCUDOCKET_WEATHER_SOURCE=https://api.weather.gov` exited 2 with the plain line naming the allowed forms; nothing was assembled or started (`ci/stack.sh ls` showed no such project).
- **Install:** `attempt=1`. The stack's `.env` held `OCUDOCKET_STEPS=1`, then `OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid`.
- **Default and pin, read through `Config` in a session:**
  - `$Parameter(Config, DefaultWeatherSource)` gave `https://api.weather.gov`.
  - `WeatherSource()` and the record gave the pin (`$Data` 1); `WeatherSourceFromEnvironment` gave the pin with an OK status.
  - `IsSet("OCUDOCKET_WEATHER_SOURCE")` gave 1, and an unset name gave 0.
  - `Steps()` gave `0 1`, and `OcuDocket Weather` was running.
- **First attempt once ready (the HIGH's behavior):** the recorded warning was listed at 17:47:10Z. One `OcuFeedEvent` row followed, `attemptedAt` 2026-12-06T17:47:27Z, outcome `no-answer` (the `.invalid` host does not resolve). `OcuHumidityReading` held only the 80 `recorded-sample` rows. The first run saw 0 feed events on the same kind of stack.
- **API:**
  - `GET /v1/humidity` answered 200 in 0.19 s: `live` null; `recorded` "90%" (value 89.58, first-run finding 18), data time 2026-12-05T18:31:22Z; `stale` false. Warning `storm-warning__recorded-sample_20261207T0200Z` was open, source `recorded-sample`, listed.
  - `GET /v1/humidity/task-check` answered 200 in 0.06 s: three rows, "Humid period starts", "Humid period lasts" and "Highest forecast humidity", each `matches`; rule 90% for 12 hours.
- **After `ci/stack.sh restore` (11 s):**
  - The source was still the pin, the warning still open and listed.
  - A new attempt started at once: `attemptedAt` 17:48:27Z, `no-answer`. A read at 17:48:31 saw 0 rows and one at 17:48:59 saw the row, since an event is written when its attempt ends.
- **Teardown:** `ci/stack.sh down --name e7r2` exited 0, and `ci/stack.sh ls` lists no `ocd-epic-7-*` project.

The stories' own recorded runs cover the rest:
- **7.10:**
  - tier 2: 599 methods.
  - tier 3: four classes plus `listed-install.test.sh`.
  - install-tier: `--stack`, `--dashboards` (pin, first attempt not good), `--on-time` (present-and-empty recorded empty, 0 events), `--offline`, `--ipm clean` and `--bi`.
  - one manual, read-only real fetch: good, 81 rows, 0.5 s (spec-7-10 lines 238-239, 277).
- **7.11:** `--down` 103 pass, `--offline` 25 pass, fresh check forward and reverse (cycle log lines 279-280).

Not exercised by anyone:
- the absent-variable default on a real install, out of reach by design (R2-2)
- `--no-bash` since 7.10 (R2-8)
- a hosted CI run (first-run finding 7)
- the restart path's worst case (R2-3, finding 5)
- a day of feed attempts with the supplied dataset (finding 6)

## Previous-retro follow-through

Two previous retros apply: the first run of this epic (its items A-1 to A-7, epic 7 in `action_items`) and the earlier epics' open items, which the first run's table recorded for the same range. A headless run writes no status; these are proposed transitions only.

**This epic's first run (selectors are the `action_items` ids):**

| id | landed? (evidence) | proposed status |
|---|---|---|
| `epic-7-retro-item-67-a-1-high-before-merge-make-a-step-1-inst` | yes: Story 7.10 (`2dbd0ab`, `b50cf54`); default `https://api.weather.gov` (`Config.cls:24`), `.env.example:13-14`, pins at the builders, `ci/hermetic.py`, `dashboards.sh` first-attempt check; confirmed on this run's stack | done |
| `epic-7-retro-item-68-a-2-make-the-weather-feed-station-walk-g` | yes: Story 7.10 (`weather_feed._current_observation`; `StationFailureTest` for each failure at each position; three `WeatherTest` stand-in cases) | done |
| `epic-7-retro-item-69-a-3-match-the-cube-lock-by-status-code-i` | no: `BI/BuildCubes.cls:21` unchanged; the restart budget is wider now (R2-3) | none |
| `epic-7-retro-item-70-a-4-measure-a-feed-command-full-cube-bui` | no: not measured; more urgent now that the live feed is on by default (first-run finding 6 row above) | none |
| `epic-7-retro-item-71-a-5-before-epic-7-merges-run-one-ci-chec` | underway: one hosted run approved after the next integrate-forward (cycle log line 287), not yet run | in-progress |
| `epic-7-retro-item-72-a-6-file-epic-7-retrospective-findings-2` | no: no ledger entry for findings 2 or 9 to 18 (`deferred-work.md` gained DW-360 to DW-364 only, all from the 7.10 and 7.11 reviews) | none |
| `epic-7-retro-item-73-a-7-an-interim-guard-written-until-story` | no evidence in range (`_bmad/custom/skill-rules.md` holds no such rule in this worktree), and it recurred: R2-1 was rejected in 7.10's review as another story's text with no ledger entry | none |

**Earlier epics (the Epic 3 retrospective and the rest):** the first run's table (`epic-7-retro-2026-12-06.md`, Previous-retro follow-through, 55 entries) stands unchanged for the range it read. The two later stories changed these entries:
- `epic-1-retro-item-7-a-7-enforce-rule-22-and-rule-18-3-mechan`: not landed, and it recurred twice (R2-14). Proposed: none.
- `epic-1-retro-item-9-a-9-check-required-fields-when-a-cycle-l`: not landed, and it recurred (R2-15). Proposed: none.
- `epic-8-retro-item-65-a-6-give-an-integrate-forward-follow-up`: applied once. The lead fix `95490536` was reviewed in 7.11's code review (cycle log line 277), but no rule exists. Proposed: in-progress.
- `epic-2-retro-item-26-a-11-use-one-commit-subject-template-tha`: still applied (`2dbd0ab`, `ffb86fa`). Proposed: in-progress (unchanged).
- `epic-4-retro-item-37-a-9-give-every-review-disposition-that-i`: still applied. DW-360 and DW-364 carry a `reopen_if`. Proposed: in-progress (unchanged).
- `epic-3-retro-item-48-a-11-in-the-plan-stage-s-test-matrix-for`: not landed. 7.10's matrix has no partial-write row, and `Feed.cls:56-60` is unchanged. Proposed: none.

## Action items

All are proposed; none is applied by this retrospective. Items new in this run are B-1 to B-5. The first run's A-1 and A-2 are closed. Its A-3 to A-7 stay open as written in `sprint-status.yaml`, with this run's updates noted beside them.

- **B-1 (fix, MED):** add a guard that the shipped install leaves `OCUDOCKET_WEATHER_SOURCE` absent. Make `ci/tests/package-files.test.sh` fail on any `environment` entry naming it in `docker-compose.yml`'s iris service, and on any Dockerfile `ENV` or `docker/` line that sets it, a placeholder or an empty value included. Show it red by mutation. Owner: Epic 7 lead before the merge, else the next X.0 lead. (R2-2)
- **B-2 (public text, veto window):** before step 1 ships, say in `docs/readme/10-install.md`, `docs/readme/40-ipm.md`, `THIRD-PARTY-NOTICES.md` and the `.env.example` comment three things: once step 1 is on, the live feed calls the National Weather Service every 10 minutes by default; an empty `OCUDOCKET_WEATHER_SOURCE` set before the install turns it off; and the value is read at install only. Say how an IPM install turns it off. Owner: the orchestrator, to the owner (veto window), then Story 30.5's lead. (R2-1)
- **B-3 (owner question):** decide whether a 403 or 429 at a station should end the attempt instead of moving on to the next station. Keep U-82's one-retry rule either way. Owner: the orchestrator, to the owner through the Contest Planner. (R2-4)
- **B-4 (fix, with DW-341):** give the weather attempt an overall deadline, or size the weather item's stop wait in `AfterInstall.StartItem` against the attempt's worst case (about 225 s), and budget it in `install-sh.test.sh`. Owner: the next X.0 lead holding the decision on DW-341. (R2-3; extends A-3)
- **B-5 (ledger):** file R2-7, R2-10 (the catalog comment), R2-11, R2-12, R2-13 and the two size watches (`ci/install-tier/lib.sh` 969 of 1000 lines, `WeatherTest.cls` 902) as LOW entries, each with a fix pack or a reopen probe. Owner: the next X.0 lead. (Alongside A-6, which files the first run's LOWs.)

Updates to open first-run items (no new entry; recorded here):
- **A-4:** measuring a feed command's full cube build is now a precondition for Story 30.5, because the live feed is on by default.
- **A-5:** in progress. The hosted run should include `install-refusals` (`--no-bash`) and `ipm-install`, and record whether the `--no-bash` `.env` check passes with the pin (R2-8).
- **A-7:** recurred (R2-1).

Standing items for the owner, already tracked:
- The decision sheet: DW-259 (no retention for live readings and feed events), DW-276 (`ci/stack.sh cut` and its seam line), DW-341 (the restart's failure modes) and DW-363 (U-96's scope over the seven older reads).
- U-106 (the orchestrator's veto item on 7.11's new text, for example "A reset makes it ready again." on the demo).
- DW-361 is routed to Story 30.5 in the ledger. Its bullet under Story 30.5 in `epics.md` is the orchestrator's to add (cycle log line 287) and is not there yet.
- DW-291 (U-87's conditions) waits to be adjudicated after the merge.

## Acceptance verdict

**accepted-with-open-items** (criteria **declared**: the Story 7.0 to 7.11 acceptance criteria in `epics.md:3020-3460`, with their dated amendments). This is a machine verdict, rendered with no human decision.

- Every story is `done` (`pending_stories` empty).
- The first run's only blocking finding, the HIGH, is closed by Story 7.10. A default step 1 install now records `https://api.weather.gov`, every test instance is pinned, and the item makes its first attempt once ready and again at once after a reset. This run saw that on a real stack, with the attempt going to the pin.
- Story 7.10's ACs are shown by its recorded runs and this run's stack. Story 7.11's ACs are shown by its tier 1, tier 2 and Chromium tests and its smokes. The rest of the epic's ACs stand as the first run found them.
- No HIGH finding is open. The open items are tracked, none blocking:
  - this run's MED findings: R2-1 and R2-2 (items B-1 and B-2), R2-3 and R2-4 (B-3 and B-4), and R2-5 (DW-363);
  - the first run's open MED findings 4 to 7, with 8 accepted;
  - the LOW findings of both runs.
- **Caveat:** no hosted CI run exists for this head, so the verdict rests on local runs. A red hosted run (A-5) reopens it.
- R2-1 must land before Story 30.5 switches step 1 on, or that release ships an undisclosed outbound call. It does not block this epic's merge: no shipped install has step 1 today.

## Open questions

- Should a 403 or 429 at a station end the attempt, rather than lead to more requests (R2-4, B-3)?
- How do the README and the notices disclose the default-on live call and its install-time opt-out (R2-1, B-2)? The wording is the owner's.
- Does U-96 cover the seven older allow-listed reads (DW-363)?
- How long does a feed command's full cube build take with the supplied dataset and a day of readings (first-run finding 6, A-4)? Is the 225-second worst-case attempt real against the stop wait (R2-3)? Only a measurement can say.
- Is one fetch that drops a live period enough to withdraw its warning for good (first-run finding 8)? This is unchanged.

## Assumptions

- **Epic and completeness:** the epic was taken from the invocation (`-H 7`). `detect-epic --epic 7` gave `story_count` 12, `pending_stories` empty and `retro_status` done.
- **Document of record:** this document is new. The first run's `epic-7-retro-2026-12-06.md` was read as evidence and not edited, resumed or overwritten. Its "Follow-up after the retrospective" note was written by the lead in `7fa2153`, before this run.
- **Diff range:**
  - `git_evidence.py` ran on `e1be15a..adcf5b3`, `ec3cc66..HEAD` and `ce5ed07a..HEAD`; none of them holds a merge.
  - The review read `git diff ce5ed07a HEAD` outside `_bmad-output`: 7.10, 7.11 and the lead fix. Boundaries with the earlier stories were named to the lenses, which read the tree at HEAD.
  - The merge `ec3cc66` brought in Epics 5 and 8, so their work is excluded from every count.
- **Dispatch corrections:**
  - The dispatch names `a1593a7` as an integration fix and `ee609cb` as the lead's test fix. At the source, `a1593a7` is the cycle-log commit "integrate-forward complete before Story 7.2" (2 lines of `cycle-log-epic-7.md`), and the second integration fix is `c97b15b`.
  - `ee609cb` is "story 7.11 dev complete" (bookkeeping only), and the lead test fix is `95490536` (`ci/tests/package-files.test.sh`).
  - This document uses the commits as they are. R2-15 records the mislabel.
- **Review:**
  - `bmad-review` ran its three code lenses (adversarial, edge-case-hunter, verification-gap) as read-only subagents, each with `run_in_background: false`. The host started them in the background anyway, and this run waited for all three before going on.
  - The lens reports gave 16, 15 and 4 rows. Each row used here was re-checked at the source. Three were rejected with reasons (Findings), and the rest were merged into R2-1 to R2-13.
  - R2-3's timings are lens arithmetic, not measured.
- **Behavior check:**
  - It ran on one throwaway stack this session started and tore down, with `TMPDIR` set to the session scratchpad, never on slot A.
  - The real weather service was never called. The stack was pinned, and the refused-address check starts nothing.
  - One test call ran per tool call. Another lane's stack (`ocd-epic-10-q103`) was listed at the start and was not touched.
- **Ledger:** read through `deferred-work.md`, not written. The burn-down figures match the cycle log's re-run line 288.
- **Verdict and dispositions:**
  - The machine verdict was rendered with no human decision: accepted-with-open-items, because no HIGH finding stands and every story is done. The owner may rule otherwise.
  - Severity labels and every proposed item are the lead's, set without the owner.
- **Sprint status:** `sprint_status.py update` was run to append B-1 to B-5 only (ids `epic-7-retro-item-74` to `-78`, ref this document). The script stamped `last_updated` in local time (09:54), earlier than the file's UTC stamp (17:41). A second call with `--date` and nothing else set it to 17:54 UTC and added nothing.
  - A-1 to A-7 were not appended again.
  - `--set-retro-done` was not passed, because `epic-7-retrospective` is already `done`.
  - `--set-action-status` was not passed. The transitions proposed above, A-1 and A-2 to `done`, A-5 to `in-progress` and Epic 8's A-6 to `in-progress`, are not written.
