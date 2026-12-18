---
title: 'Story 8.5: Run Superset in the Docker install, connected to the SCO data'
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: 'c991ab6b82d399d1a01a5e8ce4fb3c177d1fa03e'
baseline_commit: 'c991ab6b82d399d1a01a5e8ce4fb3c177d1fa03e'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-8-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      A failed Superset image build (no Docker Hub or PyPI access) makes the single `docker compose up -d` fail, so the whole install stops before the instance starts.
    evidence: |-
      `install.sh` runs one `up -d` with `COMPOSE_PROFILES=bi` pinned by default; Compose builds every service of the active profiles first. Design Note 10 covers a Superset that starts but never turns healthy, not a build failure. The default install now also needs Docker Hub and PyPI.
    location: >-
      install.sh (up -d), superset/Dockerfile
    severity: medium
  - summary: >-
      The unchanged `iris` service's `env_file` also passes SUPERSET_SECRET_KEY and SUPERSET_ADMIN_PASSWORD into the instance container's environment, where nothing reads them.
    evidence: |-
      `docker-compose.yml` `iris` has `env_file: .env`, and `.env` now holds all three generated secrets. Only OCUDOCKET_BI_PASSWORD is needed there (Design Note 17 records it). Narrowing it needs an `environment:` list on `iris` or a second env file, which the spec leaves alone.
    location: >-
      docker-compose.yml, install.sh
    severity: medium
  - summary: >-
      `BiReaderRole.Apply` only adds grants: a table removed from `Tables`, or a broader grant put on the role by hand, stays in force on a re-install.
    evidence: |-
      `GrantTables` has no revoke or reconcile step; the mutation record for AC 5 shows a third-table grant staying until `ci/stack.sh restore`. "Exactly the two tables" holds on a fresh instance. A later story that changes the table list (8.6 adds a table) must reconcile.
    location: >-
      src/OcuDocket/Ops/BiReaderRole.cls
    severity: medium
  - summary: >-
      Time-range filters on a datetime column are unproven: `IRISEngineSpec` defines no `convert_dttm` or `epoch_to_dttm`, and the `--bi` case sends `filters: []`. Only five time grains exist.
    evidence: |-
      Superset time-series charts and dashboard defaults send a time-range filter; whether IRIS accepts the literal Superset writes for a `%DateTime` bound was not measured. Settling it needs one chart-data request with a `TEMPORAL_RANGE` filter on `actualShipDate` against a `--bi` stack. Story 8.6's native filters depend on it.
    location: >-
      superset/ocudocket_superset/__init__.py, ci/install-tier/bi.sh
    severity: medium (unverified)
  - summary: >-
      Turning Superset on after a plain first install (edit COMPOSE_PROFILES to bi, run ./install.sh again) may leave `ocudocket_bi` uncreated, so the SCO data connection fails.
    evidence: |-
      The role declaration makes the account from OCUDOCKET_BI_PASSWORD at the instance's install; an instance installed before the password existed has no account. Settling it needs one install-tier case: a plain install, then profile `bi` and a second `./install.sh`, then the connection test.
    location: >-
      install.sh, src/OcuDocket/Ops/BiReaderRole.cls
    severity: medium (unverified)
  - summary: >-
      The account tests of `BiReaderRoleTest` skip silently when an `ocudocket_bi` already exists (a crashed earlier run, or a stack whose environment carries the real password).
    evidence: |-
      `OnBeforeOneTest` calls `$$$AssertSkipped`; a skip is not a failure, so the class can be green while proving little. The `--down` account list in `default.sh` pins that no account exists without the password.
    location: >-
      src/OcuDocket/Test/Ops/BiReaderRoleTest.cls
    severity: low
---

## Clarification (resolved 2026-12-04)

**Resolved.** Orchestrator ruling (applying the owner's U-64 decision; veto item U-71): option (a), C-1 and C-2 granted as worded; both written into the spine with `[AMENDED 2026-12-04, Story 8.5, owner ruling U-64 via orchestrator]` (AD-1 pip bullet with the `superset/Dockerfile` exception and the read-only SQL sentence; AD-17 `install.sh` bullet; Source tree rows for `docker-compose.yml` and `superset/`; Stacks row `up --bi`). C-3 and C-4 ruled veto by the lead (U-70), checked by the orchestrator. The text below is the original question, kept for the record.

The plan below is complete. One point (C-1) stops it, because an AC contradicts an AD's Rule (Rule 6). C-2, C-3 and C-4 are veto-window items that the same ruling can settle. With C-1 granted as recommended, the spec can go to `ready-for-dev` as written.

**C-1 (blocking; AD-1, and its CI check `ci/layers.py` rule (e)).** The AC requires Superset to connect "with `sqlalchemy-iris==0.18.1` … and OcuDocket's own IRIS engine spec … registered through the `superset.db_engine_specs` entry point". An entry point exists only for an installed distribution, so both packages must be installed into Superset's Python environment (`/app/.venv`, which has no `pip`; the image ships `uv`, measured). AD-1's Rule says: "Nothing is installed with pip, at install or at run time." `ci/layers.py` rule (e) fails on any `pip install` command (the `uv pip install` form included), requirements file or wheel anywhere in the repository outside `docs/` and `_bmad*`. The AD was written for the instance (the SCO image and its manager directory). The Superset service is a second image that U-64 added after the spine was written.
- **Recommended amendment (AD-1, last-but-one bullet):** "Nothing is installed with pip, at install or at run time, on the instance or in its image. The one exception is the Superset service's image (`superset/Dockerfile`, owner ruling U-64). At image build it installs exactly `sqlalchemy-iris==0.18.1` and OcuDocket's engine-spec package from `superset/`, each with `--no-deps`, into Superset's own environment, and nothing else." `ci/layers.py` rule (e) then exempts the single file `superset/Dockerfile`, and only for those two install lines. This story makes that change and pins it in `ci/tests/layers.test.sh`.
- **Alternatives:**
  - (b) Vendor the `sqlalchemy-iris` source (MIT) into `superset/`, put it on `PYTHONPATH`, and register the dialect and the engine spec by hand: a hand-written `*.dist-info` entry point, or a patch in `superset_config.py`. This avoids the word "pip", but it still installs third-party code into the image by hand. That breaks the Rule's intent and adds vendored source to review. Not recommended.
  - (c) Drop Superset. The owner decided "Superset, both entries" (U-64), so this is not open.

**C-2 (veto window; AD-17, the spine's Source tree, Conventions "Stacks" and "Configuration").**
- AD-17 lists what `install.sh` does: "checks Docker, picks a free host port once and pins it in `.env`, starts the stack, waits for ready, and prints the address … and the account."
- The Source tree says `docker-compose.yml` has "one service on the required image, one volume".
- The ACs need more than that. `./install.sh` must also:
  - generate three secrets at install, kept only in the install's env files;
  - pin a second localhost port;
  - wait for Superset as well as the instance.
- The installer inside IRIS cannot write the host's `.env`, and no other script runs on the host.
- **Recommended amendment** (the AD-17 bullet would read): "`install.sh` holds no install logic: it checks Docker; picks free host ports once and pins them in `.env` (the web port, and with Superset its port); on its first run pins `COMPOSE_PROFILES=bi` unless `.env` already sets profiles; generates once, into `.env` and never printed, Superset's secret key, Superset's admin password and the read-only SQL account's password; starts the stack; waits for ready and then for Superset; and prints the addresses and the accounts. The compose file also starts without `.env`, on a default port, and then without Superset."
- Source tree row: "`docker-compose.yml`: the instance's service with one volume, and the Superset service (profile `bi`, U-64) with its own volume, built from `superset/`." Add `superset/` to the tree.
- The "Stacks" row gains "`up --bi` adds Superset".
- The "Configuration" row is unchanged: secrets live only in `.env`, never committed.

**C-3 (veto window; privileges and secret handling).**
- The installer creates the account `ocudocket_bi` only when `OCUDOCKET_BI_PASSWORD` is set. Its one role is `OcuDocket_BiReader`, which holds the measured minimum of resources for an SQL connection (start from `%DB_SC:R` and `%Service_SQL:U`). SQL SELECT on exactly `SC_Data.SupplyShipment` and `SC_Data.Supplier` is granted to that role.
- The account's password travels in `.env` (mode 600) to the instance (through the existing `env_file`) and to Superset (through `environment:`). So it sits in both containers' environment, unlike the service account, whose password lives only in the credential store (AD-16).
- **Recommended:** accept. A secret shared by two containers has no other carrier that AD-17's configuration path allows. The account can read two tables and nothing else.

**C-4 (veto window; public text not specified in the UX or PRD).**
- A new README part `docs/readme/15-superset.md` and the closing lines of `install.sh` (Design Notes, Decided in-stage 9). They give the address, the account `admin`, and the fact that its password is `SUPERSET_ADMIN_PASSWORD` in `.env`.
- **Recommended:** accept. Story 8.6 and Story 30.1 add the report's own text.

<intent-contract>

## Intent

**Problem:** FR-49 needs an external BI tool connected to the SCO data on a fresh Docker install, and the Docker install runs only the instance today. Superset 6.1 cannot read IRIS out of the box. The Planner's spike measured why: Superset 6.1 ships no IRIS engine spec, and the community package does not load on it. The generic sqlglot dialect rejects `TOP`. `sqlalchemy-iris` 0.19 and 0.20 fail under Superset's SQLAlchemy 1.4. IRIS 2026.1 fails a grouped query that has both ORDER BY and LIMIT (SQLCODE -400).

**Approach:**
- `docker-compose.yml` gains a Superset service under the compose profile `bi`. It is built thin from the digest-pinned `apache/superset:6.1.0` in `superset/`, with `sqlalchemy-iris==0.18.1`, OcuDocket's engine-spec package and `superset_config.py`.
- An entry script prepares Superset's metadata, the admin account and the `SCO data` database connection on every start.
- `./install.sh` turns the profile on, pins the port, generates the secrets into `.env` and waits for Superset.
- A Step 0 role declaration makes the read-only IRIS SQL account when its password is configured.
- A new install-tier case on a `ci/stack.sh up --bi` stack proves these with Superset's REST API:
  - the connection works;
  - a ranked late-shipment chart answers the rows that `expected/` implies, with `TOP` after `ORDER BY`;
  - the time grains work;
  - the account is read-only;
  - no secret leaks.

## Boundaries & Constraints

**Always:**
- **The image and its packages.**
  - The image is `apache/superset:6.1.0@sha256:16b50bbef6648912a79e3293d418fefa743ce555d36c5af6b85d859119ed7f88` (the multi-arch index digest, measured 2026-12-04), as the `FROM` of `superset/Dockerfile`.
  - Into `/app/.venv` it installs exactly two things, with `uv pip install --python /app/.venv/bin/python --no-deps`: `sqlalchemy-iris==0.18.1`, and the local package `superset/ocudocket_superset` (add `--no-build-isolation`, because setuptools 80.9.0 already ships in the venv, measured). It installs nothing else (C-1).
  - The image runs as the user `superset`, not root.
- **The engine spec.** `ocudocket_superset.IRISEngineSpec`:
  - `engine = "iris"`, `engine_name = "InterSystems IRIS"`, `limit_method = LimitMethod.FORCE_LIMIT`, `allows_alias_in_orderby = True`;
  - time grains for `None`, `P1D`, `P1W`, `P1M` and `P1Y`;
  - registered as `iris` through the `superset.db_engine_specs` entry point.
  - `P1W` is the week that starts on Monday, and its expression must not depend on the instance's first-day-of-week setting.
- **`superset/superset_config.py`.**
  - `SECRET_KEY` comes from `SUPERSET_SECRET_KEY`. Superset refuses to start, with one plain line, when the value is empty or shorter than 32 characters.
  - `SQLGLOT_DIALECTS_EXTENSIONS = {"iris": Dialects.TERADATA}`.
  - The metadata database stays the image's SQLite under `/app/superset_home`.
  - The file holds no secret literal.
- **The start of the container (entry script; safe to repeat).**
  - `superset db upgrade`.
  - The account `admin`: created when missing, and its password set from `SUPERSET_ADMIN_PASSWORD` on every start.
  - `superset init`.
  - The database `SCO data`: upserted with a fixed UUID committed in `superset/`, `iris://ocudocket_bi:<password>@iris:1972/SC`, `allow_dml` off, and no file upload.
  - Then the image's own `run-server.sh`. Nothing on this path writes a secret to standard output or standard error.
- **The compose file.**
  - The service `superset` has `profiles: ["bi"]`, `build: superset`, `restart: unless-stopped`, its own volume for `/app/superset_home`, and the port `"127.0.0.1:${OCUDOCKET_BI_PORT:-8088}:8088"`.
  - It has a health check on `/health`.
  - It gets the three secrets through `environment:` with empty defaults (`${NAME:-}`), so the file still parses and starts without `.env`.
  - It does not wait on the instance's health (`docker compose up -d` returns as today), and it reaches the instance as `iris:1972` on the default network. Port 1972 stays unpublished.
  - The `iris` service is unchanged.
- **`install.sh` and the secrets.**
  - On its first run, when `.env` has no `COMPOSE_PROFILES=` line, it pins `COMPOSE_PROFILES=bi`.
  - Whenever the profiles include `bi`:
    - it pins `OCUDOCKET_BI_PORT` (8088, or the next free port up to 8187) unless `.env` already holds one;
    - it generates each of `SUPERSET_SECRET_KEY`, `SUPERSET_ADMIN_PASSWORD` and `OCUDOCKET_BI_PASSWORD` that `.env` lacks, as 32 bytes of `/dev/urandom` written as 64 hex characters with `od` (bash 3.2 and POSIX tools only);
    - it never replaces a value already there, and leaves `.env` at mode 600.
  - It unsets `COMPOSE_PROFILES` from the caller's shell, as it already does for `COMPOSE_FILE`.
  - After the instance is healthy it waits up to 300 s for Superset to be healthy (`OCUDOCKET_INSTALL_BI_WAIT`, a test-only override like the existing three).
  - It prints the Superset address and the sign-in sentence (Design Notes, Decided in-stage 9), and never a secret value.
- **`ci/stack.sh`.** A stack has no Superset unless `up --bi`:
  - `write_env` writes `COMPOSE_PROFILES=` by default, or `COMPOSE_PROFILES=bi` and an `OCUDOCKET_BI_PORT` from 24000-24999 with `--bi`;
  - `pick_port` treats every stack's web port and BI port as used;
  - `info` prints `bi_url=` when the stack has a BI port.
- **The read-only account.** A new role declaration `OcuDocket.Ops.BiReaderRole` (Step `"0"`, rank 1, extends `RoleDeclaration`):
  - It makes the role `OcuDocket_BiReader` with the measured minimum of resources (C-3).
  - It grants `SELECT` on `SC_Data.SupplyShipment` and `SC_Data.Supplier` to that role, and nothing else.
  - Only when `Config.Env("OCUDOCKET_BI_PASSWORD", "")` is not empty, it makes or updates the account `ocudocket_bi`, which holds only that role, with that password, through `Installer.EnsureAccount`.
  - It never logs or returns the password.
- **"Late" and its expected values.**
  - A supplier shipment is late when it is delivered (`actualTimeOfArrival` recorded) and the date part of `actualTimeOfArrival` is after the date part of `requestedTimeOfArrival`. These are the fields of `deliveries.on_time_share`, which the on-time KPI reuses (AD-4). `hoursDelayed` is never read.
  - A supplier's expected late count is `on-time.<supplier uid lower>.delivered` minus `on-time.<supplier uid lower>.on-time`, read from `expected/<dataset>/<as-of>/step-1-engine.json` of the tree under test (AD-21: no expected figure is stated anywhere else).
- **SQL against the trap.** A grouped chart query reaches IRIS with `TOP n` and `ORDER BY`, never with `LIMIT`.
- **Secrets stay unseen.** The tests never put a secret in argv, a log or their output. They match with `grep -F -f <scratch file>` and print only counts.

**Never:**
- Install any other package, `superset-iris`, `sqlalchemy-iris` 0.19 or 0.20, `intersystems-irispython`, or `iris-embedded-python-wrapper`. Ship a requirements file or a wheel.
- Commit, print or log a secret, or a default secret in any file. Keep a secret anywhere but `.env`.
- Publish port 1972. Bind Superset to anything but 127.0.0.1. Connect Superset as `_SYSTEM`, a `%All` holder, or `ocudocket_service`. Give `ocudocket_bi` another role, or grant more than the two tables.
- Create anything in the instance after its capture (AD-12). The account is the installer's.
- Edit `demo/**`, `module.xml` (the IPM install has no Superset), `src/OcuDocket/Core/Config.cls`, `Ops/Installer.cls`, `Product/**`, `contract/**`, `release/steps`, any `*ontime*` file or Epic 5's cube.
- Build Story 8.6's dashboard bundle, native filter or reviewer role.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| README install | `./install.sh` in a release tree with no `.env` | The instance and Superset are healthy. `.env` holds `COMPOSE_PROFILES=bi`, `OCUDOCKET_BI_PORT` and the three secrets, and is mode 600. The output prints the Superset address and holds no secret. The published port is `127.0.0.1` only | No error expected |
| Second run | `./install.sh` again | No profile, port or secret changes. `admin` still signs in | — |
| No bash, no `.env` | `docker compose up -d` | Only `iris` starts, and no `superset` container exists. The status call answers on 52773 | — |
| Stack without `--bi` | `ci/stack.sh up` | `.env` holds `COMPOSE_PROFILES=` and no secret. No `superset` container | — |
| Ranked chart (Integration) | Superset `POST /api/v1/chart/data` as `admin` on a test dataset over `SC_Data.SupplyShipment`: group by `supplierId`, SQL metric "late", order by it descending, row limit 3 | The answer's `query` holds `TOP 3` and `ORDER BY` and no `LIMIT`. The rows are the 3 highest late counts, each equal to the expected late count of its supplier | Test fails naming the supplier and both values; it prints no secret |
| Every supplier | The same chart with a row limit at or above the supplier count | Every supplier's late count equals its expected count, in non-increasing order | — |
| Time grains | Count by `actualShipDate` at `P1D`, `P1W`, `P1M`, `P1Y` | Each bucket start and count equals the instance's own day counts (SQL in the stack's session) grouped by day, Monday week, first of the month and first of the year | Fails naming the grain and the first bucket that differs |
| Read-only, in IRIS | As `ocudocket_bi` from the Superset container (the dialect, the password from the container's environment): SELECT on the two tables; SELECT `SC_Data.SalesOrder`; UPDATE `SC_Data.SupplyShipment` | Rows; a privilege error; a privilege error | Prints only the SQLCODEs |
| Other doors | `ocudocket_bi` on `/ocudocket/api/v1/status` (HTTP Basic) and on a `/csp/sc` portal page | 401 or 403 on both | — |
| No password | An install with no `OCUDOCKET_BI_PASSWORD` (every plain stack, the IPM path) | No account `ocudocket_bi`. The role and its two grants exist | — |
| No secret key | Superset started with `SUPERSET_SECRET_KEY` empty | Superset refuses to start, with one plain line. It never uses a default key | — |
| Restore | `ci/stack.sh restore` on a `--bi` stack | Once the status call answers, the ranked chart answers the same rows | — |
| Superset never healthy | Fake docker in `install-sh.test.sh` | The OcuDocket ready lines first, then a plain Superset line on standard error naming `docker compose logs superset`, then exit 1 | — |

</intent-contract>

## Code Map

- `~/git/contests/contest-50/research/superset-spike-2026-12-04.md` -- the Planner's measured spike (read-only, outside the repository). Read it for the four traps and the working REST calls. Copy nothing from it that names another contest entry.
- `docker-compose.yml` -- one service `iris` today. Add `superset` and a second volume. `ci/static-checks.sh` 4b greps the `iris` bind (`"127.0.0.1:${OCUDOCKET_WEB_PORT:-52773}:52773"`), exactly one `durable:/durable`, and no `image:` or `container_name:` key anywhere. So the Superset service must use `build:`, and its volume another name.
- `Dockerfile` -- the instance's image. Not edited. `superset/Dockerfile` is new.
- `install.sh` -- the port pinning (lines ~174-200; `env_value`, `port_taken`), the `unset` line, `read_service` (the `iris` service only), the wait loop, and the closing lines (`env_value OCUDOCKET_DEMO`). The header documents the wait ceiling that `ci/tests/install-sh.test.sh` checks. A Superset wait after "healthy" does not change that sum. Bash 3.2 only.
- `.env.example` -- every value with its default. Add `#OCUDOCKET_BI_PORT=8088` and a comment that `install.sh` generates the three secrets and pins `COMPOSE_PROFILES=bi`. No value of a secret.
- `.gitignore` -- `.env` and `.env.*` are already ignored.
- `ci/stack.sh` -- `write_env`, `repin_port`, `pick_port` (reads only `OCUDOCKET_WEB_PORT` today), `print_info`, `--env` (accepts `OCUDOCKET_` names only). `reload` keeps `.env`, so the secrets survive a reload. `down` removes the volumes and the locally built images, Superset's included.
- `ci/install-tier.sh` + `ci/install-tier/*.sh` -- one case file per flag, plus `lib.sh` (`run_block`, `down_tree`, `wait_status`, `pass`/`fail`). `default.sh:320-325` pins "the nine accounts of the image, sam and ocudocket_service only", which must now also allow `ocudocket_bi` (a shared surface). `no-bash.sh` is the no-`.env` start. `ci/tests/install-tier-cli.test.sh:38` pins the usage line.
- `ci/tests/install-sh.test.sh`, `ci/tests/stack-sh.test.sh` -- hermetic tests with a fake docker. They are the model for the new `install.sh` and `stack.sh` cases.
- `ci/layers.py` -- `rule_e`, `PIP`, `REQUIREMENTS`. `ci/tests/layers.test.sh` is its test. Both change only as C-1 grants.
- `.github/workflows/ci.yml` -- the `install` job (35 min; `--down` and `--stack`) and the `install-probes` job (20 min; DW-121: 18.8 min used). Both have a "Pull the image, outside the timed part" step.
- `THIRD-PARTY-NOTICES.md` -- one `##` section per item (License, Source, Use).
- `docs/readme/10-install.md` -- Epic 1's install part. Its required statements are pinned by `ci/static-checks.sh`, so do not edit it. The new part `docs/readme/15-superset.md` sorts right after it.
- `src/OcuDocket/Ops/RoleDeclaration.cls` (`Apply`: `EnsureResource`, `EnsureRole`), `UserRole.cls`, `ScreenRole.cls` (`%DB_SC:R`) -- the siblings that `BiReaderRole` extends.
- `src/OcuDocket/Ops/Installer.cls:361-436` -- `EnsureAccount(name, password, roles, fullName, owned, advice)` (an existing non-OcuDocket account is an error), `EnsureRole`, `HoldsOnly`. Rank 1 also runs at Compile/After (`Installer.Roles`).
- `src/OcuDocket/Ops/ServiceAccount.cls` -- the naming precedent: an underscore in the name, so `GRANT` needs no quoted identifier. `Product/Cubes.cls:GrantListing` is the precedent for `GRANT SELECT ... TO` through `%SQL.Statement`; it is not edited.
- `src/OcuDocket/Core/Config.cls:39` -- `Env(name, default)`, the one reader of `OCUDOCKET_` values. Call it; do not edit the class.
- `src/OcuDocket/Test/Ops/DemoSettingTest.cls` -- the precedent for a tier 2 test that creates and removes accounts.
- `python/ocudocket/engine/deliveries.py:75` -- `on_time_share`, which defines delivered and on time (date part of delivery against requested). `python/ocudocket_io/tables.py:15` maps `actualTimeOfArrival` to DeliveryDate and `requestedTimeOfArrival` to RequestedDeliveryDate.
- `expected/supplied/2026-12-11/step-1-engine.json:106-123` and `.../2026-12-14/...` -- `on-time.<sup>.delivered` and `.on-time` for the six suppliers (lower-case uids; the data's `supplierId` is upper case).
- `irislib/SC/Core/Data/Shipment.cls`, `SupplyShipment.cls`, `Supplier.cls` -- `%DateTime` columns `actualShipDate`, `actualTimeOfArrival` and `requestedTimeOfArrival`; `supplierId`; `Supplier.uid` and `name`.
- Image facts (measured 2026-12-04 in a throwaway `docker run --rm`):
  - Python 3.10.21 in `/app/.venv`, which has no pip; `uv` is at `/usr/local/bin/uv`. SQLAlchemy 1.4.54, sqlglot 28.10.0, setuptools 80.9.0.
  - `SUPERSET_HOME=/app/superset_home`; the user is `superset` (uid 1000).
  - `superset.config` defines `SQLGLOT_DIALECTS_EXTENSIONS`.
  - `/usr/bin/run-server.sh` runs gunicorn on `${SUPERSET_PORT:-8088}` with 1 worker.
  - Image size: 316 MB compressed, 1.27 GB on disk.

## Tasks & Acceptance

**Execution:**
- `ci/layers.py`, `ci/tests/layers.test.sh` -- (only as C-1 grants) rule (e) exempts exactly the two install lines of `superset/Dockerfile`. The test pins two things: a third `uv pip install` line there fails, and any `pip install` elsewhere still fails.
- `superset/ocudocket_superset/__init__.py` (the engine spec), `superset/ocudocket_superset/pyproject.toml` (setuptools backend, version `0.1.0`, the entry point `iris = "ocudocket_superset:IRISEngineSpec"`, no dependencies) -- the about-20-line spec from the spike, with the Monday week (Design Notes, Decided in-stage 2).
- `superset/superset_config.py` -- the secret key from the environment with the refusal, and the Teradata mapping.
- `superset/start.sh` and `superset/database.py` -- the entry script, and the upsert of the admin and the `SCO data` connection (fixed UUID) inside Superset's app context. It is safe to repeat and prints no secret.
- `superset/Dockerfile` -- `FROM` the pinned digest; as root, the two `uv pip install` lines; copies the config and the scripts; `USER superset`; `ENTRYPOINT` the start script.
- `docker-compose.yml` -- the `superset` service and its volume, as Boundaries says.
- `install.sh` -- the profile, BI port and secret pinning, `chmod 600 .env`, the Superset wait, and the closing lines. Update the header comment.
- `.env.example` -- the BI port line and the comment.
- `ci/stack.sh` -- `up --bi`, `COMPOSE_PROFILES=` by default, the BI port in `pick_port`, `bi_url=` in `info`, and the usage text.
- `src/OcuDocket/Ops/BiReaderRole.cls` -- NEW role declaration (Step `"0"`). `Apply` calls `##super()`, then the two grants to the role, then `Ensure(Config.Env("OCUDOCKET_BI_PASSWORD", ""))`. `Ensure(password)` makes or updates the account only for a non-empty password, so the tier 2 test can drive it with a test password. It also has `Remove()`, used only by the test.
- `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls` -- NEW tier 2 class. It runs on stacks only, never on the slot. It checks:
  - with a test password, the account holds exactly `OcuDocket_BiReader` and is not `%All`;
  - `$SYSTEM.SQL.Security.CheckPrivilege` gives SELECT on the two tables and not on `SC_Data.SalesOrder`, and no INSERT, UPDATE or DELETE on the two tables;
  - a second `Apply` changes nothing;
  - with no password, no account is made.
  - It removes the account it made, and it never runs under a stack that already holds a real `ocudocket_bi`.
- `ci/install-tier/bi.sh` -- NEW case `--bi`:
  - `ci/stack.sh up --bi --name bi --from <tree>`;
  - every row of the I/O matrix from "README install"'s `.env` checks to "Restore" (the secret rows on this stack's `.env`, install output, `docker compose logs` of both services and the container's `/durable/ocudocket/log`);
  - prints `bi_seconds=`;
  - `ci/stack.sh down` always.
  - The test dataset and the "late" SQL metric are created through the REST API on this throwaway stack only.
- `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh` -- the `--bi` flag and the usage line.
- `ci/install-tier/default.sh` -- allow `ocudocket_bi` in the accounts check. After the README install, check:
  - the `superset` container is running and healthy;
  - its published port is `127.0.0.1:<OCUDOCKET_BI_PORT>`;
  - the install output holds none of the three secret values.
- `ci/install-tier/no-bash.sh` -- assert that no `superset` container exists.
- `ci/tests/install-sh.test.sh` -- new cases:
  - profile pinned only when absent;
  - BI port default, next free, and kept;
  - three distinct 64-hex secrets generated once, kept on a second run, never replacing an existing value, never in the output;
  - `.env` mode 600;
  - `COMPOSE_PROFILES` from the shell ignored;
  - the Superset wait and its failure path;
  - no Superset wait or lines with `COMPOSE_PROFILES=`.
- `ci/tests/stack-sh.test.sh` -- `up` writes `COMPOSE_PROFILES=`. `up --bi` writes `bi`, a BI port distinct from every pinned port, and no secret (`install.sh` makes them).
- `ci/tests/superset-files.test.sh` -- NEW tier 1 static test:
  - the compose service (profile, `build`, localhost bind, `${…:-}` defaults, volume, no `depends_on` health);
  - the `FROM` digest;
  - exactly the two `--no-deps` installs with `==0.18.1`;
  - the entry point;
  - the config reads the key from the environment and maps `iris` to `Dialects.TERADATA`;
  - no 64-hex literal under `superset/`;
  - `THIRD-PARTY-NOTICES.md` names both packages with their licenses.
- `.github/workflows/ci.yml` -- `install-probes`: a step that pulls `apache/superset:6.1.0@sha256:16b5…` outside the timed part, then `--bi`; `timeout-minutes` 20 → 30. `install`: the same pull step; `timeout-minutes` 35 → 40. Comment each with its estimate (DW-121; Design Notes 7).
- `THIRD-PARTY-NOTICES.md` -- two sections:
  - Apache Superset 6.1.0: Apache-2.0, <https://superset.apache.org>; the image is pulled by digest at install and is not part of the repository, the release tree or the package.
  - sqlalchemy-iris 0.18.1: MIT, <https://github.com/caretdev/sqlalchemy-iris>; installed into the Superset image at build.
- `docs/readme/15-superset.md` -- NEW: the address, the account and where its password is (C-4). No `sh` block, so no `ci-run` marker.

**Acceptance Criteria:**
- Given a release tree with no `.env`, when `./install.sh` runs, then:
  - `apache/superset:6.1.0`, pinned by digest, runs healthy beside the instance on the stack's network;
  - its port is published on 127.0.0.1 only;
  - `.env` holds the profile, the port and three distinct generated secrets at mode 600;
  - the install output prints the Superset address and none of the secrets.
- Given `docker compose up -d` with no `.env`, when it starts, then only the instance runs, on port 52773 (AD-17).
- Given the running Superset, when it loads its engines, then:
  - the `SCO data` connection uses the `iris` engine spec from OcuDocket's package, via `sqlalchemy-iris` 0.18.1;
  - a chart query parses under the Teradata mapping;
  - each of `P1D`, `P1W`, `P1M` and `P1Y` buckets equal the instance's own day counts grouped the same way.
- Given a fresh `--bi` stack, when the ranked late-shipment chart-data request runs, then:
  - its executed SQL has `TOP n` with `ORDER BY` and no `LIMIT`;
  - its rows equal each supplier's `delivered − on-time` from `expected/`.
- Given the installer with `OCUDOCKET_BI_PASSWORD` set, when it runs, then:
  - `ocudocket_bi` exists with only `OcuDocket_BiReader`, never SuperUser or the service account;
  - it reads exactly the two tables, and IRIS refuses it every other table and every write;
  - it is refused on the API and the portal.
- Given any test or log of this story, when it is searched for the three generated values, then none appears, and no file in git holds one.
- Given `THIRD-PARTY-NOTICES.md`, when it is read, then Apache Superset 6.1.0 (Apache-2.0) and sqlalchemy-iris 0.18.1 (MIT) are named, and both are pinned exactly in `superset/`.

- [x] [CI] install-probes, step "Superset, connected read-only to the SCO data, with the supplier report, on a step 1 stack started with --bi": `FAIL bi: port 1972 is published, or the listing lacks the web port: 1972/tcp, 2188/tcp, 53773/tcp, 54773/tcp, 127.0.0.1:24301->52773/tcp` — https://github.com/jbrandtmse/OcuDocket/actions/runs/47571336094 — `ci/install-tier/bi.sh:125` fails on any `1972` in `docker compose ps --format '{{.Ports}}'`; Docker Compose v5.7.1 on the hosted runner lists the exposed, unpublished `1972/tcp`. The check must fail only when 1972 is published (a host mapping `->1972`), still pass on the local listing, and keep its mutation line (a published 1972 turns it red).
  - Rework scope: work only this item. Make the check fail only when 1972 is published (a host mapping to container port 1972; an exposed, unpublished `1972/tcp` passes), pass on the local listing and on the hosted listing quoted above, and stay able to fail.
  - Demonstrate the mutation (a listing with a published 1972, for example by running the check's text test on sample listings, or a stack that publishes 1972) and update the check's `mutation:` line in `## Verification` (Rule 19).
  - Run `grep -rn "{{.Ports}}" ci/`; if any other install-tier or tier 1 check greps a port listing the same way, fix the same flaw there in this pass.
  - `ci/install-tier/bi.sh` is at 998 lines against the 1000-line cap of `ci/static-checks.sh`: the fix must not push it past 1000.
  - Verify: run `ci/install-tier.sh --tree <release tree> --bi` once on a throwaway stack after the fix (about 2 minutes; the harness may move it to the background, then wait), `bash ci/static-checks.sh`, and the `ci/tests/*.test.sh` files that cover `bi.sh`.

### Review Findings

Code review, 2026-12-04 (the story's first; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, none failed). Diff `d722443..HEAD` plus QA's working-tree tests. 50 rows: 25 entries (high 0, med 11, low 14) and 15 rows rejected.

Decision-needed, resolved by the pre-answered checkpoint (non-blocking, with an owner):
- [x] [Review][Defer] The stack usage line of `ci/seams.txt` changed in a story that is not a contract story (Conventions "Test tiers and seams", AD-23) [ci/seams.txt:304] — deferred: DW-195 `escalated`. C-2 (U-71) granted `up --bi` in the Stacks row but did not amend the seams row; the orchestrator ratifies or amends it.
- [x] [Review][Defer] Superset's secret key and admin password reach the instance's container through the `iris` service's `env_file` [docker-compose.yml:6] — deferred: DW-185 `escalated`. The fix changes the `iris` service, which this spec keeps unchanged, and secret handling is a veto item.
- [x] [Review][Defer] Superset's secrets are generated on a run whose volumes already hold an install. The result is no `ocudocket_bi` (QA measured it) and, with a new key, Superset cannot read its stored connection (inference) [install.sh:275] — deferred: DW-188 `decision-pending`. Product call: refuse with a plain line, or state "first install only".

Patches, applied in this pass:
- [x] [Review][Patch] A Superset image that cannot be built or started stopped the whole install (DW-184). `install.sh` now starts the instance's service alone (`up -d iris`) and then `up -d superset`. A Superset failure ends with a plain line naming `docker compose up -d superset` and exit 1, after the OcuDocket lines [install.sh:301-314, install.sh:364-367]
- [x] [Review][Patch] The ORDER BY patch skipped subqueries, so a series-limited chart kept arbitrary series (measured: SUP-0001 and SUP-0002, where SUP-0005 and SUP-0002 lead). It now keeps the ORDER BY next to TOP in a subquery too [superset/ocudocket_superset/__init__.py:25]. A `--bi` row pins it [ci/install-tier/bi.sh:306-315], and the Python test is updated [ci/tests/superset-python.test.sh:361-362]
- [x] [Review][Patch] The time-grain rows added rows up per date, so a grain that kept the time of day could not fail; every ship time in the data is 09:00 (measured). Each bucket must now be one row and a whole day [ci/install-tier/bi.sh:280-302]
- [x] [Review][Patch] `BiReaderRoleTest` skipped when an account existed with no password, which is the defect it guards against. It now fails then, and skips only on the real account of a stack whose environment holds the password [src/OcuDocket/Test/Ops/BiReaderRoleTest.cls:18-25]
- [x] [Review][Patch] The test's cleanup left `^OcuDocket.Config("fullName","ocudocket_bi")`. `Remove` now clears it, inside Try/Catch as `DemoSetting.Remove` does [src/OcuDocket/Ops/BiReaderRole.cls:61-72]
- [x] [Review][Patch] Rule 2: `pin_port` and `env_append` were a near-copy of the web-port block. The web port now uses `pin_port` [install.sh:257-259]
- [x] [Review][Patch] The "two installs share no value" case read the file the previous case left. It now makes both installs itself [ci/tests/install-sh.test.sh:640-653]
- [x] [Review][Patch] The C-1 guards matched only the words `pip install`. The Dockerfile's ten instructions are now pinned line for line, and no other file of `superset/` may call `uv` or `pip` or name a package index [ci/tests/superset-files.test.sh:91-101]
- [x] [Review][Patch] A failing test could print a generated value. `bi.sh` failure lines go through `masked`, `default.sh` prints the install's output without value lines, and the install-sh first-run failure line is filtered [ci/install-tier/bi.sh:46-52, ci/install-tier/default.sh:52-63, ci/tests/install-sh.test.sh:428]
- [x] [Review][Patch] README part 15 said "The install" starts Superset, which is untrue for the no-bash path. It also left out the second port and the Docker Hub and PyPI downloads [docs/readme/15-superset.md:3]
- [x] [Review][Patch] `ci/stack.sh` and `ci/install-tier.sh` let an exported `COMPOSE_PROFILES` reach Compose [ci/stack.sh:51, ci/install-tier.sh:115]. `stack-sh.test.sh` now pins it [ci/tests/stack-sh.test.sh:410-417]
- [x] [Review][Patch] The `up --bi` retry case never checked that the BI port changed [ci/tests/stack-sh.test.sh:400-403]
- [x] [Review][Patch] The port 1972 row passed on an empty listing [ci/install-tier/bi.sh:97-98]
- [x] [Review][Patch] `SnapshotOf` read a missing role as a role with no resource [src/OcuDocket/Test/Ops/BiReaderRoleTest.cls:56]
- [x] [Review][Patch] `Holds` read an error status from `CheckPrivilege` as "no privilege" [src/OcuDocket/Test/Ops/BiReaderRoleTest.cls:79-85]
- [x] [Review][Patch] The three Superset test files were not executable (mode 644) [ci/tests/superset-files.test.sh, superset-compose.test.sh, superset-python.test.sh]
- [x] [Review][Patch] The `ci/stack.sh` header gave the wrong `.env` order for the retry and for the `--env` lines [ci/stack.sh:24-26]

Deferred (ledger, Rule 15):
- [x] [Review][Defer] Demo with Superset: `DemoSetting.Secure` gives `ocudocket_bi` a random password, `install.sh` also pins `bi` under `OCUDOCKET_DEMO=1`, and a repeat `Apply` may meet the demo password rule [src/OcuDocket/Ops/DemoSetting.cls:107] — deferred: DW-190, occurrence added (routed to burndown for Story 18.10).
- [x] [Review][Defer] `BiReaderRole.Apply` never revokes a grant [src/OcuDocket/Ops/BiReaderRole.cls:42] — DW-186 `wontfix-theoretical`. It becomes real only if a release drops a table from `Tables` on an instance upgraded in place.
- [x] [Review][Defer] The role tests skip on a stack whose environment holds the password [src/OcuDocket/Test/Ops/BiReaderRoleTest.cls:24] — DW-189 `wontfix-accepted`, with a `reopen_if`.
- [x] [Review][Defer] A refused first install leaves `ocudocket_bi`, and `RemainsMessage` does not name it [src/OcuDocket/Ops/Installer.cls:107] — DW-196 `wontfix-accepted`. `Installer.cls` is outside this story, and `sam` is left the same way.
- [x] [Review][Defer] Rule 2: the Superset wait loop repeats the skeleton of the instance's wait loop [install.sh:363-393] — DW-197 `wontfix-accepted`. The reason is weak but real: the instance's loop also reads the failure marker and prints the checks.

Rejected:
- `false` (BH): no `max_column_name_length` for long ad-hoc labels. Measured: IRIS ran a 141-character alias, and the chart answered 200 with rows.
- `false` (AA): the GRANT on product tables breaks AD-1. A GRANT writes no product row and calls no product class, and the spec gives the grant to the role declaration.
- `false` (VG): the API and portal rows of AC 5 have no mutation line. Rule 19 asks one per AC, and AC 5 has three (`BiReaderRoleTest`).
- `false` (VG): the API and portal rows accept 401, which is also the answer to a wrong password. The same run's SQL row proves the password.
- `false` (VG): the repeat cases of `superset-python.test.sh` use earlier steps' state. They are scenario steps of one driver, and a failed step crashes it to FAIL.
- `reject` (AA): the portal row checks "asks again", not 401/403. The IRIS portal answers a refused sign-in with its login page, so the fix would edit this spec's matrix row.
- `reject` (AA): the frontmatter `deferred:` list still marks DW-188 unverified. The fix would edit this spec; the ledger trailer records the confirmation.
- `low` (ECH): an existing `SUPERSET_SECRET_KEY` under 32 characters is kept. Only a hand-edited `.env` has one, and Superset's log says why it stops.
- `low` (ECH, BH): "Nothing was changed" is printed after `.env` gained lines (the compose file has no BI default, 100 ports are busy, or `od` fails). These paths are rare, and an accurate line would have to track what the run wrote.
- `low` (ECH): a hand-pinned BI port equal to the web port. Only a hand-edited `.env` has one, and Compose reports the bind error.
- `low` (ECH): `export COMPOSE_PROFILES=` or an inline comment. The README gives the exact line.
- `low` (ECH): `up --bi` on an existing stack with no BI port. Callers use fresh names, as with `--env`.
- `low` (ECH): `up --env OCUDOCKET_BI_PASSWORD=...` is accepted. No caller passes it, and it would be the caller's own argument list.
- `low` (ECH): emptying `COMPOSE_PROFILES` after a Superset install leaves Superset running. The README says to choose before the first install.

Rule 3: the real-runtime evidence is `ci/install-tier/bi.sh` (Superset's REST API and a second `./install.sh`) and `default.sh` (the README install), both run on the patched tree in this pass. Rule 6: AD-1 and AD-17 as amended, AD-12, AD-16, AD-21 and the cited Conventions rows hold; the seams row is DW-195.

Code review, 2026-12-05 (rework iteration 1 re-review; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, none failed). Diff `c991ab6..HEAD` (7fee8a8) plus the working tree. 17 rows: 6 entries (high 0, med 0, low 6), 10 rows rejected.

Checklist from the previous round: the `[CI]` item is fixed. `bi_ports_ok` passes on the local listing and on the hosted runner's full listing (two lines: the instance's, then Superset's `127.0.0.1:24687->8088/tcp`, read from the run's log), and fails on a published 1972 (IPv4, IPv6, a range, udp). Two mutations on scratchpad copies of `lib.sh` (the `->` test removed; `port_published` returning 1 at once) turned `tier-checks.test.sh` red. Only a hosted run can confirm it on the runner.

Patches, applied in this pass:
- [x] [Review][Patch] `port_published` split the listing only at commas and line ends, so entries separated by a space alone were read as one, and a published 1972 after the first was missed. It now splits at spaces too [ci/install-tier/lib.sh:73]
- [x] [Review][Patch] No row had an IPv6 mapping as the only mapping to 1972, so ignoring IPv6 entries kept the test green [ci/tests/tier-checks.test.sh:313]
- [x] [Review][Patch] The "hosted listing" sample was the first line of the runner's output only. It is now both lines [ci/tests/tier-checks.test.sh:311]
- [x] [Review][Patch] The `bi.sh` failure line printed the listing with its line breaks, which split the CI log line, and the `[CI]` item quoted only the first line. It now prints the listing on one line [ci/install-tier/bi.sh:125]
- [x] [Review][Patch] The 17 `port_published` rows sat on one 568-character line, and the two-line rows printed PASS lines broken across two lines. The rows are wrapped and each PASS or FAIL line prints the listing on one line [ci/tests/tier-checks.test.sh:312-334]
- [x] [Review][Patch] The header of `tier-checks.test.sh` did not name the `--bi` row among the rows it covers, nor the udp, two-line and space-separated rows [ci/tests/tier-checks.test.sh:2-3, 17-20]

Rejected:
- `low` (BH): the spec's rework record counts "four" mutations where its four lines hold six, and uses `->` as an arrow. The fix edits the spec under review; the mutation lines themselves are present and correct.
- `low` (BH, ECH, AA): the cycle log's `dev_complete` line gives `review_loop_iteration=1` where the spec says 0, and lacks fields of the schema. It is the lead's record, which this stage may not write; relayed in the closing summary.
- `low` (BH): the second red `install` job of run 47571336094 is logged `infra`, not `flake`. The lead's classification in the cycle log, outside the story's diff; relayed.
- `low` (BH): no `adr_verifications_complete` line between `dev_complete` and this review. The lead's cycle log; relayed.
- `low` (BH): a triage row of the rework's own review cites the AC and the matrix where the rule is in Boundaries and Never. Its verdict holds; the fix edits the spec under review.
- `low` (BH): `## Verification`'s `(loop)` commands do not name `tier-checks.test.sh`, and Shared surfaces were not revisited. The `(once)` loop runs it; the two new functions change no existing function's shape; the fix edits the spec under review.
- `low` (AA): the Auto Run Result says no file beyond the story's earlier ones was touched, but `ci/tests/tier-checks.test.sh` is new to Story 8.5. The fix edits the spec under review; the closing summary reports the path outside `src/OcuDocket/BI/**`.
- `low` (AA): no hosted run confirms the fix. A hosted run needs a push, which this stage may not do; the lead's next hosted run confirms it, and the full hosted listing is now pinned.

Rule 3: the rework changes a CI check, not a user-facing surface; the real-runtime evidence of the row is the implement stage's `--bi` run (96 PASS), and this pass changed only the pure functions that `tier-checks.test.sh` runs and one failure message. Rule 6: no AD is touched; Boundaries "Port 1972 stays unpublished" is what the row checks. Rule 2: no near-copy (`default.sh` and `bi.sh` read `docker compose port superset 8088`, a different reading).

## Spec Change Log

- 2026-12-05 rework iteration 1 (trigger: ci, run 47571336094): the [CI] item under Tasks & Acceptance.

- 2026-12-04, lead: C-1 and C-2 granted by orchestrator ruling (owner U-64); spine amended (AD-1, AD-17, Source tree, Stacks) with AMENDED markers; status reset blocked -> ready-for-dev (plan already assumed the recommended answer).

## Review Triage Log

### 2026-12-05 — Review pass (rework iteration 1)
- verdicts: 11 findings — high 0, medium 3, low 6, false 2, maybe-false 0
- findings:
  - `[false]` `[reject]` (BH) the mutation line is not in `## Verification` — the "Rework iteration 1" block is under `## Verification` and holds the `mutation:` lines.
  - `[medium]` `[patch]` (BH) nothing tests the `bi.sh` call site — a new `bi_ports_ok` function holds the row's whole condition, `bi.sh` calls it, and `tier-checks.test.sh` pins the function on sample listings and the call text; mutation recorded.
  - `[low]` `[reject]` (BH) `pp()` and the numeric tests fail open on an unparseable listing — the row also requires the web port's `->52773` mapping, so a changed format fails closed; a guard branch is more than a direct fix for a defect no one is likely to meet.
  - `[low]` `[patch]` (BH) the header names a bare number but no row has one — row `no|1972|1972` added.
  - `[false]` `[reject]` (BH) a host-side 1972 on another container port now passes — the AC and the matrix say the instance's port 1972 (the container's SQL port); a host port 1972 mapped to the web port does not publish it, and a row pins this.
  - `[low]` `[reject]` (ECH) a non-numeric target returns "not published" — same row as above: the unparseable form never carries the web-port mapping.
  - `[low]` `[reject]` (ECH) an unrecognized layout reads as unpublished — the same guard (the row requires the web-port mapping).
  - `[low]` `[patch]` (ECH) no udp, newline-separated or below-port rows — rows added (udp, two-line listing with and without a published 1972, ports below 1972).
  - `[medium]` `[patch]` (VG) the row's call is unpinned and the hosted-format run proves nothing — same root cause as the second finding; one fix.
  - `[medium]` `[patch]` (VG) the upper bound of the range test survived a mutation — rows `no|...:80->80/tcp` and `no|0.0.0.0:1970-1971->...` added; the `-le` mutation now goes red and is recorded.
  - `[low]` `[reject]` (VG) no hosted run confirms the fix — a hosted run needs a push, which this stage may not do; the hosted listing is pinned as a quoted sample, and the lead's next hosted run is the confirmation.
- Intent-alignment auditor: descriptive report only, no finding (reading: published-only at the live listing; the diff implements it).

### 2026-12-04 — Review pass
- verdicts: 34 rows (a finding two layers reported shares one row) — high 0, medium 5, low 25, false 0, maybe-false 4
- findings:
  - `[medium]` `[defer]` Blind: a Superset build failure takes the whole install down — real (one `up -d` builds every active-profile service); a design change beyond a patch; deferred.
  - `[low]` `[reject]` Blind: the 300 s Superset wait is shorter than the compose start_period of 600 s — the 300 s is in the intent contract (`OCUDOCKET_INSTALL_BI_WAIT`); measured start 49 s; spec-bound.
  - `[low]` `[patch]` Blind and Edge: the BI password goes into the SQLAlchemy URI unquoted — patched: `superset/database.py` quotes it (`urllib.parse.quote`, `safe=""`); the generated 64-hex value is unchanged by it.
  - `[medium]` `[defer]` Blind: `BiReaderRole.Apply` never revokes — real, acknowledged in the mutation record; deferred.
  - `[low]` `[reject]` Blind: `BiReaderRoleTest` skips on a stack with the real account — the spec says it never runs under a stack that holds a real account; the skip is that rule; the `--down` account list pins the other direction (also deferred as a low).
  - `[maybe-false]` `[defer]` Blind and Edge: time-range filters and more time grains untested — would be medium if true; owner Story 8.6.
  - `[low]` `[reject]` Blind: README part 15 leaves out a few facts — the part's text is a C-4 veto item limited to the address, the account and one sentence; more public text is not this story's to add.
  - `[maybe-false]` `[defer]` Blind: Superset turned on after a plain first install — what would settle it: an install-tier case with a profile edit and a second install.
  - `[low]` `[patch]` Blind: stale label in `ci/tests/signature.test.sh` (the mutant still named for `--bare` only) — patched: the name and the header line say `--bare and --bi`. The stale `Status:` in Auto Run Result is rewritten at finalize.
  - `[low]` `[reject]` Edge: an existing SUPERSET_SECRET_KEY under 32 characters is kept — a hand-edited `.env`; Superset refuses with one plain line; unlikely and the fix adds a branch.
  - `[low]` `[reject]` Edge: an OCUDOCKET_BI_PORT of 0, above 65535 or equal to the web port — hand-edited `.env`; compose reports the bind error.
  - `[medium]` `[defer]` Edge: the iris container's environment holds Superset's key and admin password — real; the spec leaves the `iris` service unchanged; deferred (same root cause as the Verification-gap note and Design Note 17).
  - `[low]` `[reject]` Edge: `ci/stack.sh reload` of a stack made before this change starts Superset — stacks are throwaway and none outlives the story.
  - `[low]` `[reject]` Edge: no hour or quarter grain — spec fixes the grains at `None`, `P1D`, `P1W`, `P1M`, `P1Y`.
  - `[low]` `[reject]` Edge: a renamed SC_Data table would fail `GrantTables` — theoretical; the product pins its tables.
  - `[low]` `[reject]` Edge: `BiReaderRoleTest` `OnBeforeAllTests` runs `Apply` before the skip check — it re-ensures the same account with the same password, as the installer does.
  - `[medium]` `[patch]` Verification gap: the REST helper in `bi.sh` could crash and still pass — patched: the script prints `DONE` last, and the caller requires it and at least 13 PASS rows (7 after the restore); mutation below.
  - `[medium]` `[patch]` Verification gap: the `Ensure` update path has no test — patched: `TestASecondApplyChangesNothing` calls `Ensure` again on the existing account and checks the snapshot and the roles; mutation below.
  - `[low]` `[defer]` Verification gap: account tests skip silently — deferred (low).
  - `[low]` `[reject]` Verification gap: sub-claims without their own mutation (127.0.0.1 bind, Teradata map, per-grain, `-99` rows, 64-hex scan) — Rule 19 asks one demonstrated mutation per AC; each AC has one.
  - `[low]` `[reject]` Verification gap: `--no-bash` was run on a copy with another default port — the host's 52773 is taken; the case's assertion ran and passed on the copy; CI hosts have the port free.
  - `[low]` `[patch]` Verification gap: `TestTheRoleHoldsNoResource` read an empty string for a missing role — patched: a missing role now reads `(no such role)`.
  - `[low]` `[reject]` Verification gap: `count_in` over an empty `values` file in the never-healthy case — the case also needs the Superset failure lines; not exploitable.
  - `[low]` `[reject]` Verification gap: a pre-8.5 `.env` gets `COMPOSE_PROFILES=bi` on a re-run — what the spec says ("no `COMPOSE_PROFILES=` line").
  - `[low]` `[reject]` Verification gap: no check of the instance container's process environment — covered by the deferred env_file item.
  - `[low]` `[reject]` Intent alignment: the role holds no resource where the contract says "measured minimum" — the measured minimum is none (recorded in Verification); descriptive, no divergence.
  - `[low]` `[reject]` Intent alignment: the engine spec patches the dialect's ORDER BY handling — the contract's ranked chart row requires it; recorded in Design Notes.
  - `[low]` `[reject]` Intent alignment: the README install rows are checked by `default.sh`, the REST rows only by `bi.sh` — the matrix puts them on the `--bi` stack.
  - `[low]` `[reject]` Intent alignment: the "No password" row calls `Ensure("")` and not `Apply` — `Apply` reads the instance's environment, which tier 2 does not set; the `--down` account list pins no account without the password.
  - `[low]` `[reject]` Intent alignment: `bi.sh` pins SQLCODE -99 where the contract says "a privilege error" — a stricter reading of the same row.
  - `[low]` `[reject]` Intent alignment: the stack's first `.env` comes from `ci/stack.sh`, `install.sh` adds the secrets — by the contract's `ci/stack.sh` bullet; the README path is covered by `default.sh`.
  - `[low]` `[reject]` Intent alignment: `superset` added to the release packaging test list — `release/steps` is untouched.
  - `[maybe-false]` `[reject]` Intent alignment: secrets reach the iris container — the same root cause as the deferred env_file item.
  - `[maybe-false]` `[reject]` Verification gap: the Teradata mapping and `allow_dml` have no mutation line — see the Rule 19 row above.

## Design Notes

**Orchestrator ruling (2026-12-04, owner U-64):** C-1 granted exactly as worded: the one pip exception covers only `superset/Dockerfile`, at image build, with exactly `sqlalchemy-iris==0.18.1` and the engine-spec package from `superset/`, each `--no-deps`; the instance and its image keep the rule; `ci/layers.py` rule (e) exempts only those two lines of that one file, pinned by `ci/tests/layers.test.sh`. Superset reads `SC_Data` tables by SQL as an external BI tool and only reads; AD-8 still governs every write and every KPI value read by OcuDocket. C-2 granted: the AD-17 bullet as worded, the Source tree rows and the Stacks row ("`up --bi` adds Superset"). The spine already carries both (lead wrote them before implementation).

**Governing ADs:**
- AD-1: C-1's amendment; any layer may read a product table by SQL.
- AD-4 and AD-21: late from the on-time fields; expected figures only from `expected/`.
- AD-12: the account is the installer's, before capture; a restore keeps it.
- AD-16: no product account and no service account for Superset.
- AD-17: C-2's amendment; the compose file starts without `.env`; IPM unchanged.
- AD-2: one declaration class, found by convention.
- AD-22 and AD-23: tiers, `ci/stack.sh` stacks, Step.
- AD-24: the demo is Story 18.10's; `demo/**` is not touched.

Conventions: Configuration (secrets only in `.env`), Stacks, Product-side names (role `OcuDocket_BiReader`), Third-party licenses, Service account (not reused), Declarations.

**Decided in-stage:**
1. **The compose profile `bi` is the switch.** Every plain stack, tier and install-tier case keeps its memory, time and behavior. Only the README's install and `--bi` stacks run Superset. `COMPOSE_PROFILES` is Compose's own `.env` key, so a later `docker compose up -d` in the folder keeps Superset.
2. **Monday weeks for `P1W`.** The expression must not use `DATEPART('dw')`, whose first day is an instance setting. Example (inference; confirm it on the stack): `DATEADD('dd', -MOD(DATEDIFF('dd', '1900-01-01', {col}), 7), CAST({col} AS DATE))`, since 1900-01-01 was a Monday. `P1D`, `P1M` and `P1Y` follow the spike.
3. **Hex secrets.** They need no URL encoding in the connection URI, meet IRIS's default password pattern, and come from `od` and `/dev/urandom`, which bash 3.2 on macOS has.
4. **Step `"0"` for the account.** The Superset service runs whatever steps are on (`release/steps` is `0` today), and the grants touch only the product's tables. The password's presence is the real switch, so the IPM path and plain stacks make no account.
5. **The role holds the SQL grants, and the account holds only the role.** The resources are the measured minimum. Record the measurement in this spec.
6. **A fixed UUID for `SCO data`.** Story 8.6's bundle can name the connection that 8.5 creates, rather than ship a second one.
7. **CI time (DW-121) (inference; the implementer records local timings in Verification).**
   - `--bi` adds one stack install (about 3.5 min on a hosted runner) plus Superset's start and checks (about 2 to 3 min), so `install-probes` goes from about 18.8 to about 25 min: 20 → 30.
   - The README install in `install` now also builds and starts Superset, in parallel with the instance's install (about +2 to 3 min): 35 → 40.
   - Each job pulls the Superset image before its timed part.
8. **Memory.** About 200 MiB per Superset idle (spike), only on `bi` stacks. The cap `OCD_STACK_CAP` (4) is unchanged.
9. **Wording (C-4).**
   - `install.sh` adds: `  Superset:  http://localhost:<port>/` and `  Superset user:  admin (its password is SUPERSET_ADMIN_PASSWORD in .env)`.
   - The README part says the same in two sentences, plus one sentence: "It reads the Supply Chain Orchestrator data through a read-only SQL account the install creates."
10. **A Superset failure fails the install** with exit 1, after the OcuDocket lines. CI then sees it, and the juror still has OcuDocket's address.
11. **The test chart is test data.** Story 8.6 owns the committed dataset, charts and dashboard. 8.5 commits no bundle.
12. **The role holds no resource (measured).** On a `--bi` stack the role's resources were set to `%DB_SC:R,%Service_SQL:U`, `%Service_SQL:U`, `%DB_SC:R` and none in turn: `ocudocket_bi` connected and read both tables (1777 and 6 rows) every time. `%Service_SQL` has the public permission U, and a table privilege carries the read of the database, so the minimum is no resource. With none, IRIS still refused `SC_Data.SalesOrder`, an UPDATE, a DELETE and a `%SYS` table with SQLCODE -99, and Superset's chart queries and time grains answered. `BiReaderRole` leaves `Resources` empty, and `BiReaderRoleTest` pins that.
13. **Superset's datasets here are SQL (virtual) datasets.** A physical dataset makes sqlalchemy-iris 0.18.1 reflect the columns through `%Dictionary.PropertyDefinition`, which `ocudocket_bi` may not read (SQLCODE -99, "Table could not be found"), and granting it would break "exactly the two tables". The test dataset is `SELECT * FROM SC_Data.SupplyShipment`. Story 8.6 must make its datasets the same way, or ask for a widening of the role (owner decision, because it is a privilege).
14. **The engine spec keeps the ORDER BY.** sqlalchemy-iris 0.18.1 leaves the ORDER BY out of any query that has a limit, so a ranked chart came back unsorted (rows 17, 106, 29 for the supplier counts 108, 106, 29 that rank first). `ocudocket_superset` replaces the compiler's `order_by_clause` when it is imported, so that a query written with `TOP n` keeps its ORDER BY. The executed SQL is `SELECT TOP 3 ... GROUP BY ... ORDER BY <metric> DESC`, which IRIS runs. `FORCE_LIMIT` stays for SQL Lab and the virtual datasets' own queries.
15. **`P1W` counts whole weeks from 1900-01-01 with `FLOOR`, not `MOD`.** The inference in Decided in-stage 2 was confirmed in IRIS (Monday weeks, whatever the instance's first-day-of-week setting), but `MOD(x, 7)` made Superset's SQL parser fail ("Error parsing near MOD": the Teradata dialect reads MOD as an operator). The expression is `DATEADD('dd', 7 * FLOOR(DATEDIFF('dd', '1900-01-01', {col}) / 7), '1900-01-01')`. The week of the spike (`DATEPART('dw')`) buckets on Sundays here, and the mutation below shows the case catching it.
16. **`install.sh` prints the names of what it generates, never a value** ("SUPERSET_SECRET_KEY is generated into .env."). `.env` is made with `umask 077` when it is not there and set to mode 600 before any secret is written. An empty secret line counts as missing and is generated.
17. **The three secrets reach the instance's container too.** The `iris` service keeps its `env_file`, which passes every line of `.env`, so the instance's environment also holds `SUPERSET_SECRET_KEY` and `SUPERSET_ADMIN_PASSWORD`. C-3 accepted the shared SQL password; these two are an addition of the unchanged `iris` service. Nothing in the instance reads them. Narrowing them would need an `environment:` list on `iris` (a change to the AD-17 service the spec leaves alone).
18. **Edits outside the Footprint list, all in `ci/` and none contended.**
    - `ci/seams.txt`: the one line of the stack seam (the usage's `up` line gains `--bi`), which the spec's own usage change forces.
    - `ci/install-tier/lib.sh`: `accounts_check` lets `ocudocket_bi` stand in the local list (optional, so a plain stack still passes).
    - `ci/install-tier/stack.sh` and `ci/install-tier/stops.sh`: the `.env` line of the empty profile and the no-superset-container row. `stops.sh` starts its copy with `COMPOSE_PROFILES=` so that the refused installs build and start no Superset.
    - `ci/tests/package-files.test.sh` and `ci/tests/signature.test.sh`: they pinned the job timeouts, the modes of each install job and the stack usage line (Shared surfaces), and now pin 40 and 30 minutes, `--bi`, the Superset image pull and the new usage line.
19. **Demo setting and the account.** `DemoSetting.Secure` gives every account but the service, shared and gateway accounts a random password, `ocudocket_bi` included. A demo install with Superset (Story 18.10) must leave that account out; `DemoSetting` is not touched here.
20. **`bi.sh` runs Superset's REST calls from an embedded `python3 -I` script** (the standard library only, as `lib.sh`'s `json` does), so no secret is in an argument. The reference for the time grains and the late counts is the instance's own SQL and `expected/`, never a figure typed in the case.
21. **The Superset wait comes after the OcuDocket lines** (its progress lines start `Waiting, ` like the instance's), and an exited Superset fails on the same down limit as the instance (`OCUDOCKET_INSTALL_DOWN`).

**Veto-window items:** C-1 to C-4 above. The new dependencies are the two owner-decided ones only (U-64). setuptools is already in the base image and is used with `--no-build-isolation`, so it adds nothing. No other dependency is added.

**Extend, don't copy (Rule 2):**
- `BiReaderRole` extends `RoleDeclaration` and reuses `Installer.EnsureAccount` and `EnsureRole`, and `GRANT` as `Product.Cubes.GrantListing` does.
- The `install.sh` BI port reuses `port_taken` and `env_value`.
- `stack.sh` extends `write_env` and `pick_port`.
- `bi.sh` reuses `lib.sh`.
- The tier 1 tests extend the existing fake docker.

**Integration (Rules 1, 2):** the consumer is Superset's chart-data API (`POST /api/v1/chart/data`). It reads the SCO data through this story's connection and read-only account, and produces the ranked rows that equal `expected/` (matrix row "Ranked chart", case `--bi`, real instance).

Consumed-by:
- 8.6: the bundle imported at start onto `SCO data` (fixed UUID); the native filter and the reviewer role; an added table goes into `BiReaderRole`'s grant list
- 18.10: Superset on the demo behind the proxy
- 30.1: the README

Consumes:
- 2.2: the on-time fields and figures
- 1.3: `ci/stack.sh`, `install.sh` and the install tier
- 1.11: `Installer.EnsureAccount` and `RoleDeclaration`

**Ledger inbox:** none.

**Footprint extensions** (all outside `src/OcuDocket/BI/**`, none contended):
- new: `superset/**`
- `docker-compose.yml`, `install.sh`, `.env.example`, `ci/stack.sh`
- `ci/install-tier.sh`, `ci/install-tier/{bi,default,no-bash}.sh`
- `ci/layers.py` (C-1)
- `ci/tests/{install-sh,stack-sh,install-tier-cli,layers,superset-files}.test.sh`
- `.github/workflows/ci.yml`, `THIRD-PARTY-NOTICES.md`, `docs/readme/15-superset.md`
- `src/OcuDocket/Ops/BiReaderRole.cls`, `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls`

**Split fallback (if the lead prefers smaller):**
- 8.5a: the account and the declaration, with its tier 2 test.
- 8.5b: the Superset service, `install.sh`, `stack.sh`, `--bi` and CI.
- The ACs then divide along that line. Not recommended: 8.5a alone has no consumer.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-8` with `TMPDIR` set to the session scratchpad.
- `D` is a tree from `bash ci/release-tree.sh "$(mktemp -d "$TMPDIR/rt.XXXXXX")/t"` (built once per pass).
- Install and stack runs are on throwaway stacks only.
- Slot C (`ocudocket-slot-c`, namespace `SC`) only loads and compiles `BiReaderRole` and its test. Never run them on the slot: they change security.

**Commands:**
- `(loop)` `bash ci/tests/superset-files.test.sh` -- expected: every line PASS
- `(loop)` `bash ci/tests/install-sh.test.sh` -- expected: every line PASS
- `(loop)` `bash ci/tests/stack-sh.test.sh` -- expected: every line PASS
- `(loop)` `bash ci/tests/install-tier-cli.test.sh` and `bash ci/tests/layers.test.sh` -- expected: every line PASS
- `(loop)` `bash ci/static-checks.sh` -- expected: exit 0
- `(loop)` Compile `OcuDocket.Ops.BiReaderRole` and `OcuDocket.Test.Ops.BiReaderRoleTest` on slot C (`iris_doc_load` + `iris_doc_compile`, `server: ocudocket-slot-c`, `namespace: SC`) -- expected: clean compile
- `(loop)` `bash ci/install-tier.sh --tree "$D" --bi` -- expected: every line PASS, `bi_seconds=` printed, the stack removed. Several minutes; the harness may background it, so wait for it.
- `(loop)` `BiReaderRoleTest` on a stack from `ci/stack.sh up --name k85 --from "$D"`, one class in one session as `ci/tier.sh` runs a class, then `ci/stack.sh down --name k85` -- expected: every Test method passes
- `(once)` `bash ci/install-tier.sh --tree "$D" --no-bash` -- expected: PASS, no superset container
- `(once)` `bash ci/install-tier.sh --tree "$D" --down` -- expected: PASS, including the Superset rows and the account list; record `install_seconds=`
- `(once)` `bash ci/install-tier.sh --tree "$D" --stack` -- expected: PASS (plain stacks unchanged)
- `(once)` `bash ci/tier.sh 2 --from "$D"` -- expected: PASS, with the new class counted
- `(once)` `for t in ci/tests/*.test.sh; do bash "$t" || echo "FAILED $t"; done` -- expected: no FAILED line

**Shared surfaces:**
- the compose file's service list, and `ci/static-checks.sh` 4b's greps;
- the image's account list in `default.sh`;
- `install.sh`'s closing lines and `.env` lines (`install-sh.test.sh`);
- `stack.sh`'s `.env` and `info` lines (`stack-sh.test.sh`);
- the `install-tier.sh` usage line;
- the tier 2 class count;
- `ci/layers.py` rule (e).

Every test added or changed passes on a fresh environment, in either order.

**Manual checks (if no CLI):**
- Record the measured minimum resources of `OcuDocket_BiReader`, the local `bi_seconds=` and the `install_seconds=` delta here. Record one `mutation:` line per AC, for example: drop the `--no-deps` → `superset-files` red; change the role's grant to three tables → `BiReaderRoleTest` red; the engine spec with `LimitMethod.FORCE_LIMIT` removed → `bi.sh` ranked-SQL row red; `install.sh` echoing a secret → `install-sh` red.

**Measured and run (implement stage, 2026-12-04, a development machine; every stack throwaway, torn down):**
- Minimum resources of `OcuDocket_BiReader`: none. The empty set, the pairs of `%DB_SC:R` and `%Service_SQL:U` and each alone all connected and read the two tables; see Design Notes 12.
- `bi_seconds=74`, of which `bi_up_seconds=49` (`ci/stack.sh up --bi`, image build and Superset's start included); the last `--bi` run, 36 PASS lines. An earlier run on the same tree took 73 s.
- `install_seconds=49` for the README install (`--down`, with Superset); the same tree installed with `.env` holding `COMPOSE_PROFILES=` took 48 s. The delta is about 1 s here, because Superset starts beside the instance and its image layers were cached; the first build of the image takes a few more seconds (two installs of about 7 s). The hosted-runner estimates stay Design Notes 7 (inference), now written in `ci.yml`: `install` 35 to 40 and `install-probes` 20 to 30 minutes, each with a Superset image pull outside the timed part, and `--bi` is a new step of `install-probes`.
- `stack_up_seconds=55`, `reload_seconds=25` (`--stack`, unchanged, 28 PASS lines). `ci/install-tier.sh --down`: 102 PASS lines, no FAIL. `--no-bash`: PASS, but on a copy of the tree whose compose default port is 24777, because this machine's default port 52773 is taken and the case skips there (only the `iris` container exists, and no `.env` is written). `--stops`: PASS, 14 lines.
- `ci/tier.sh 2 --from <tree>`: 44 classes, 375 methods, 4 scripts, PASS; `OcuDocket.Test.Ops.BiReaderRoleTest` has 6 methods. One `GET /ocudocket/api/v1/kpis` with the five KPIs on a plain stack: `kpis_seconds=0.068382` (an earlier run 0.069860).
- Tier 1: every `ci/tests/*.test.sh` passed on the final tree (the first loop failed `package-files` and `signature`, which pinned the old timeouts and the old stack usage line; both were updated, see Design Notes 18). `ci/static-checks.sh` exit 0 (29 PASS), `ci/layers.py check` 5 PASS.
- Slot C (`ocudocket-slot-c`, SC): `OcuDocket.Ops.BiReaderRole` and `OcuDocket.Test.Ops.BiReaderRoleTest` loaded and compiled clean; neither was run there.
- `.env` is ignored (`git check-ignore .env`); no secret value is in any file, log or output of these runs (the counts of every check read 0).

**Mutations (Rule 19; each on a copy of the tree or of the test fixture, the working tree untouched):**
- mutation: `install.sh` echoes `SUPERSET_ADMIN_PASSWORD` after its Superset lines (AC 1, no secret in the output) → `install-sh.test.sh` red ("Superset first run: ... a value is in the output (count 1)" and the second run).
- mutation: `install.sh`'s `chmod 600 .env` removed (AC 1, mode 600) → `install-sh.test.sh` red (".env is -rw-r--r--", twice).
- mutation: the Superset wait of `install.sh` never runs (AC 1, waits for Superset) → `install-sh.test.sh` red (8 FAIL lines: no Superset address, no failure path).
- mutation: `profiles: ["bi"]` removed from the compose service (AC 2, `docker compose up -d` with no `.env` starts only the instance) → `superset-files.test.sh` red ("the superset service lacks: profile").
- mutation: `ci/stack.sh` writes `COMPOSE_PROFILES=bi` where it wrote `COMPOSE_PROFILES=` (AC 2, plain stacks) → `stack-sh.test.sh` red (10 FAIL lines).
- mutation: the ORDER BY patch of `ocudocket_superset` removed (AC 4, ranked chart) → `bi.sh` red (executed SQL has no ORDER BY; rows 17, 106, 29 against the expected 108, 106, 29).
- mutation: `P1W` written as the spike had it, `DATEADD('dd', 1 - DATEPART('dw', {col}), ...)` (AC 3, time grains) → `bi.sh` red ("time grain P1W ... first bucket that differs: 2026-11-15", a Sunday).
- mutation: `--no-deps` removed from the `sqlalchemy-iris` install line (AC 3, exactly the two pinned installs) → `superset-files.test.sh` red ("installs 2, with --no-deps 1"); `ci/layers.py` rule (e) allowing any line of the Superset Dockerfile → `layers.test.sh` red (4 FAIL lines: a third install line, a repeat, another version and a missing `--no-deps` all pass the rule).
- mutation: `superset_config.py` length check `< 32` changed to `< 1` (the refusal) → `superset-files.test.sh` red ("config: 31 characters: rc 0").
- mutation: `Tables` of `BiReaderRole` with `SC_Data.SalesOrder` as a third table (AC 5, reads exactly the two tables) → `BiReaderRoleTest` red (`TestTheRoleReadsTheTwoTablesAndWritesNothing` and `TestASecondApplyChangesNothing`; the grant stays in the instance until `ci/stack.sh restore`, which is how the next run was made green again).
- mutation: `BiReaderRole.Ensure` gives the account `OcuDocket_BiReader,OcuDocket_User` (AC 5, holds only the role) → `BiReaderRoleTest` red (`TestTheAccountHoldsOnlyTheRole`, `TestTheRoleReadsTheTwoTablesAndWritesNothing`, `TestASecondApplyChangesNothing`).
- mutation: `start.sh` runs `printenv SUPERSET_SECRET_KEY` after `superset db upgrade` (AC 6, no secret in any log) → `bi.sh` red ("values in the service logs 1").
- mutation: the section of `sqlalchemy-iris 0.18.1` in `THIRD-PARTY-NOTICES.md` renamed (AC 7) → `superset-files.test.sh` red ("lacks: sqlalchemy-iris-license").
- mutation: the `--bi` flag removed from `ci/install-tier.sh` → `install-tier-cli.test.sh` red (2 FAIL lines); the install job's timeout back at 35 and the install-probes job's at 20, and the install job without the Superset pull → `package-files.test.sh` red (each its own line).

- mutation (review patch): `bi.sh` without the `print("DONE")` line (AC 3 and AC 4, the REST script must run to the end) -> `ci/install-tier.sh --bi` red (`REST checks did not run to the end` and `after the restore the REST checks did not run to the end`); reverted by copy, tree byte-identical.
- mutation (review patch): `BiReaderRole.Ensure` returning an error when the account already exists (AC 5, a repeat install) -> `ci/tier.sh 2` on a copy of the release tree red (1 failed method of 375, `BiReaderRoleTest`); the working tree was never changed.
- Review pass re-run on the final tree: tier 1 (every `ci/tests/*.test.sh`) no FAILED, `ci/static-checks.sh` 0, `--bi` 36 PASS (`bi_seconds=74`), `ci/tier.sh 2` 44 classes 375 methods PASS, `--down` 102 PASS (`install_seconds=48`), `--stack` 28 PASS, `--no-bash` SKIP on this host (port 52773 taken; passed on a copy with another default port before the review pass), `BiReaderRoleTest` compiled on slot C.

### QA stage (2026-12-04, first run: superseded. Its tests were taken out of the tree when the code review after it died with the account quota; saved as evidence only. The QA re-run records its own section below.)

Files added (QA):
- `ci/tests/superset-compose.test.sh` (QA): Docker Compose's own resolved model (`docker compose config`, no daemon) with Superset on, off and in a list: services, 127.0.0.1 bind, BI port from `.env`, no port 1972, no `depends_on`, the three secrets resolving empty without a warning and arriving under their names.
- `ci/tests/superset-python.test.sh` (QA): `superset/database.py` and the engine spec run against stand-ins for Superset and sqlalchemy-iris: admin and connection upserts, URI quoting, flags, no password printed, a failing step names only the kind of error, the grain table, the Monday week arithmetic, the ORDER BY next to TOP and the single patch.
- `ci/tests/install-sh.test.sh` (QA, extended): 8 new cases (profile names `bifoo` and `abi,xbi` are not bi; `*` is; BI port never equals the web port; a `.env` with no final newline; a secret that cannot be made 64 hex long stops before `up`; no secret in docker's arguments; two installs share no secret).

Mutations (QA; every one on the working tree with `git checkout --` to restore, `git status --short` showing only the three QA files afterward, or on a copy of the release tree for the `--bi` run):
- mutation: `install.sh` profile test `*,bi,*` widened to `*bi*` (AC 1, only the profile bi) → `install-sh.test.sh` red (`profile bifoo`, `profile abi,xbi`).
- mutation: BI port may equal the web port (AC 1, port pinning) → `install-sh.test.sh` red (`Superset port against the web port`).
- mutation: `env_append` without the newline repair → `install-sh.test.sh` red (`no newline at the end of .env`; the first version of the case put the web port first and could not reach the branch, found by this mutation, fixed).
- mutation: secret length check removed → `install-sh.test.sh` red (`od fails`); secret generator a constant → three red (`Superset first run ... distinct 1`, `od fails`, `two installs share a generated value`); a secret on the `docker compose up` line → `install-sh.test.sh` red (`values in the docker call log: 2`) (AC 6, never printed or passed).
- mutation: Superset bind `127.0.0.1:` dropped (AC 1, localhost only) → `superset-compose.test.sh` red (2 lines, host_ip None) and `superset-files.test.sh` red; in the `--bi` run on a copy of the tree → `bi.sh` red (`published at '0.0.0.0:<port>'`).
- mutation: `expose: ["1972"]` on superset → `superset-compose.test.sh` red and `superset-files.test.sh` red (AC 5, port 1972).
- mutation: `profiles: ["bi"]` removed (AC 2, `up -d` with no `.env` starts only the instance) → `superset-compose.test.sh` red (an empty `COMPOSE_PROFILES=` still starts superset), `superset-files.test.sh` red, `package-files.test.sh` red.
- mutation: `depends_on: iris healthy` added → `superset-compose.test.sh` red, `superset-files.test.sh` red.
- mutation: `${SUPERSET_SECRET_KEY:-}` without the default → `superset-compose.test.sh` red (Compose warns) and `superset-files.test.sh` red.
- mutation: the FROM digest changed by one hex digit, and dropped (AC 1 and 7, pinned by digest) → `superset-files.test.sh` red (`the FROM line is not the pinned digest`), each way.
- mutation: `SQLGLOT_DIALECTS_EXTENSIONS` mapped to `Dialects.POSTGRES`, and removed (AC 3, Teradata mapping) → `superset-files.test.sh` red (2 lines each).
- mutation: the connection password not URL-quoted → `superset-python.test.sh` red (URI reads back wrong); `allow_dml = True` → `superset-python.test.sh` and `superset-files.test.sh` red; the admin password not set again on a repeat → `superset-python.test.sh` red; a failing step printing the error text → `superset-python.test.sh` red; the UUID not set → `superset-python.test.sh` red (2 lines).
- mutation: the week origin changed to a Tuesday in one of its two places (AC 3, `P1W`) → `superset-python.test.sh` red (2 lines); `superset-files.test.sh` stayed green (the gap this test closes). A sixth grain and `limit_method = WRAP_SQL` → both files red.
- mutation: the ORDER BY put back inside a subquery, and without TOP → `superset-python.test.sh` red (one line each); the patch guard removed → red only after the check was tightened to compare the function object (the first version stayed green: a double wrap is harmless to the result, so the case now pins the single patch).
- mutation (`--bi` on a copy of the release tree, one run, three mutations): `P1M` offset by one day, `allow_dml` on, the Superset bind on all interfaces → `ci/install-tier.sh --bi` red on exactly three rows (`time grain P1M ... first bucket that differs: 2026-11-01, instance 1231, Superset None`; `the database SCO data is the only one, with ... allow_dml off`, twice, before and after the restore; `published at '0.0.0.0:<port>'`), plus the run-to-the-end guard; 36 other rows green, `bi_seconds=75`; the stack was removed.

Probes of the open ledger items (measured on throwaway stacks of this worktree, all removed; nothing in the product changed):
- DW-184 (failed Superset build stops the install): confirmed. On a copy of the tree with `RUN false` added to `superset/Dockerfile`, `./install.sh` exits 1 in 0.9 s with "failed to solve: process /bin/sh -c false did not complete" and the plain "Docker Compose could not start OcuDocket" line; no `iris` container exists afterward (`docker compose ps --all` empty). The message names `docker compose logs iris`, which does not exist yet.
- DW-185 (Superset secrets in the instance container): confirmed. In the `iris` container's environment, names only: `SUPERSET_SECRET_KEY`, `SUPERSET_ADMIN_PASSWORD`, `OCUDOCKET_BI_PASSWORD`, `COMPOSE_PROFILES`, `OCUDOCKET_BI_PORT`.
- DW-186 (`BiReaderRole` never revokes): confirmed. A hand grant of SELECT on `SC_Data.SalesOrder` to `OcuDocket_BiReader` gave `ocudocket_bi` SELECT on it (CheckPrivilege 1), and a second `Apply` (status OK) left it at 1.
- DW-188 (Superset turned on after a plain first install): confirmed. A plain `ci/stack.sh up` (no account, role present), then `COMPOSE_PROFILES=bi` in `.env` and `./install.sh` (23 s): Superset healthy, the instance container recreated and healthy, but `ocudocket_bi` was not made (the only `ocudocket%` account was `ocudocket_service`), and a connection as `ocudocket_bi` from the Superset container answers `OperationalError: Access Denied` in about 2.6 s. The install printed the Superset address and exit 0, so nothing told the user the SCO data connection does not work. The same install pinned the BI port at the default 8088 on the host.
- DW-189 (role tests skip silently): confirmed. `OcuDocket.Test.Ops.BiReaderRoleTest` run in one session on a `--bi` stack (the account exists): all 6 test methods ended with status 2 (skipped), none failed, so the class reports green with no assertion run. On a plain stack (`ci/tier.sh 2`) the class runs for real.

QA run on the final tree: every `ci/tests/*.test.sh` (including the two new files and the extended `install-sh.test.sh`: 48 + 8 PASS lines) with no FAILED line, `ci/static-checks.sh` exit 0. The new files are found by the CI loop `for test in ci/tests/*.test.sh` (Rule 8). `mutations_demonstrated=29` (each recorded above; the working tree was byte-identical to its pre-mutation state after each one).

### QA stage (re-run, 2026-12-04)

Files added or extended (QA), all tier 1, found by the CI loop `for test in ci/tests/*.test.sh` (Rule 8):
- `ci/tests/superset-compose.test.sh` (QA): Docker Compose's own resolved model (`docker compose config --format json`, no daemon; one SKIP line and exit 0 when the plugin is missing). Seven cases: no `.env` and no profile gives only `iris` on 127.0.0.1:52773 with no warning; profile `bi` from the shell, from `.env`, and in a list (`zz,bi`) adds `superset` on 127.0.0.1:8088 only, no port 1972 or `expose`, no `depends_on`, no host network, its own volume `superset_home`, the three secrets empty (not a default) when `.env` has none and each arriving under its own name when it has; `OCUDOCKET_BI_PORT` and `OCUDOCKET_WEB_PORT` move the published ports; an empty `COMPOSE_PROFILES` line gives only `iris`.
- `ci/tests/superset-python.test.sh` (QA): `superset/database.py` and the engine spec run for real against in-memory stand-ins for Superset, its security manager and sqlalchemy-iris (34 cases). The files are compiled from source each run (no bytecode), because a stale `.pyc` of a same-size edit hid a mutation during this run.
- `ci/tests/install-sh.test.sh` (QA, extended): 9 new PASS lines (50 in all): profile names `bifoo` and `abi,xbi` are not bi, `*` is; the BI port skips the web port; a `.env` with no final newline; a secret that cannot be made 64 hex long (od short, od text, od silent: three cases) stops before `up`; no generated value in a docker argument or a file but `.env`; two installs share no value. The header comment lists them.

Mutations (QA re-run; each applied to the working tree with a backup in the scratchpad, restored by copy, `git status --short` showing only the three QA files afterward):
- mutation: profile test `*,bi,*` widened to `*bi*` (AC 1, only the profile bi) → `install-sh.test.sh` red (`profile name bifoo`, `profile name abi,xbi`).
- mutation: BI port may equal the web port (AC 1, port pinning) → `install-sh.test.sh` red (`Superset port against the web port`).
- mutation: `env_append` without the newline repair (AC 1, `.env` integrity) → `install-sh.test.sh` red (`a .env with no newline at the end`, bad: user, profile, port and the three secret lines).
- mutation: the `-eq 64` length check removed (AC 6, only well-formed secrets) → `install-sh.test.sh` red (`od short`, `od text`, `od none`).
- mutation: a generated value passed to a `docker compose` call (AC 6, never in an argument) → `install-sh.test.sh` red (`Superset secrets: in docker calls 3`).
- mutation: the generator a constant (AC 6) → `install-sh.test.sh` red (6 lines: `Superset first run` distinct 1, the three `od` cases, `in other files 1`, `two installs share 1 generated values`).
- mutation: the Superset bind without `127.0.0.1:` (AC 1, localhost only) → `superset-compose.test.sh` red (3 lines, host_ip None).
- mutation: `profiles: ["bi"]` removed (AC 2, `up -d` with no `.env` starts only the instance) → `superset-compose.test.sh` red (an unset and an empty profile now start `superset`).
- mutation: `${SUPERSET_SECRET_KEY:-}` without its default (AC 2, the file parses without `.env`) → `superset-compose.test.sh` red (Compose warns, 132 bytes).
- mutation: `depends_on: iris` added to `superset` (AC 2) → `superset-compose.test.sh` red (3 lines).
- mutation: the connection password not URL-quoted (AC 3, the connection) → `superset-python.test.sh` red (URI reads back wrong; repeat case).
- mutation: `allow_dml = True` (AC 5, read-only) → `superset-python.test.sh` red (2 lines).
- mutation: the admin password not set again on a repeat (AC 1, second run, `admin` still signs in) → `superset-python.test.sh` red.
- mutation: the failure line prints the error text instead of its class (AC 6) → `superset-python.test.sh` red (2 lines, the text holds the password).
- mutation: the `P1W` origin `1900-01-02` in one of its two places (AC 3, `P1W`) → `superset-python.test.sh` red (3 lines: same-origin, Monday, and bucket scan from 1899-01-01).
- mutation: the grain `P1Y` renamed `P1H` (AC 3, the five grains) → `superset-python.test.sh` red (2 lines).
- mutation: `not self._use_top(select)` removed from the compiler patch (AC 4, ORDER BY only next to TOP) → `superset-python.test.sh` red (`a query without TOP gets none`); the subquery guard removed → red (`a subquery gets none`); the single-patch guard forced true → red (`a second import ... does not wrap again`).
`mutations_demonstrated=19` (the compiler line holds three). AC 7 (the notices) stays pinned by `superset-files.test.sh` and its first-run mutation above; the account's two-table grant stays pinned by `BiReaderRoleTest` (tier 2, first-run mutations above); neither was changed.

Probes of the open ledger items (this re-run did not start a stack; no release tree was built, the `web/dist` build is the expensive part):
- DW-185 (Superset secrets in the instance container): confirmed again by Compose's resolved model. With `COMPOSE_PROFILES=bi` and the three secrets in `.env`, the `iris` service's `environment` holds `SUPERSET_SECRET_KEY` (and the others) from its `env_file`. No test pins it, because it is a known defect, not a promise.
- DW-184, DW-186, DW-188, DW-189: confirmed by reading only (not re-measured): `install.sh` runs one `docker compose up -d`; `BiReaderRole.GrantTables` has no revoke; the account is made only by `Apply` at the instance's install; `BiReaderRoleTest.OnBeforeOneTest` ends in `$$$AssertSkipped` when the account exists. The first QA run's measurements above stand.

QA run on the final tree: every `ci/tests/*.test.sh` with no FAILED line (`install-sh` 50 PASS, `superset-python` 34 PASS, `superset-compose` 7 PASS), `ci/static-checks.sh` exit 0, HEAD unchanged (5264327), no stack started, nothing left to take down.

### Code review pass (2026-12-04)

The tree under test was a release tree of HEAD (`ci/release-tree.sh`) with this pass's changed files laid over it and the README parts joined again. Every stack was throwaway, under the session scratchpad, and torn down. HEAD stayed 3fa1f9b.
- `ci/install-tier.sh --bi`: 37 PASS, `bi_up_seconds=49`, `bi_seconds=74`.
- `ci/install-tier.sh --down` (the README install): 102 PASS, `install_seconds=49`.
- `BiReaderRoleTest` on a plain stack (`ci/stack.sh up`), in one session: all 6 methods pass. Afterwards the instance holds no `ocudocket_bi` and no full-name record for it.
- Slot C (`ocudocket-slot-c`, SC): `OcuDocket.Ops.BiReaderRole` and `OcuDocket.Test.Ops.BiReaderRoleTest` compiled clean; neither was run there.
- Tier 1: every `ci/tests/*.test.sh` (33 files, 1223 PASS lines, no FAIL; `install-sh` 51, `stack-sh` 105, `superset-files` 19, `superset-python` 35, `superset-compose` 7). `ci/static-checks.sh` exit 0 (29 PASS). `ci/layers.py check` rule (e) PASS.
- Measured on a `--bi` stack: all 1777 `actualShipDate` values of the supplied data are at 09:00. Before the patch, a series limit of 2 kept SUP-0001 and SUP-0002 (inner `SELECT TOP 2 ... GROUP BY` with no ORDER BY); after it, SUP-0002 and SUP-0005. An ad-hoc SQL metric whose label is its 141-character expression ran.

Mutations (review pass). Each was applied to the working tree and restored by copy, leaving it byte-identical, or applied to a scratch copy of the tree:
- mutation (review patch): `install.sh` back to one `docker compose up -d` for both services (AC 1: a Superset that cannot be built no longer stops the install) → `install-sh.test.sh` red (`Superset up fails: rc 0, ups 'compose up -d|'`). Probe on a tree copy with `RUN false` in `superset/Dockerfile`: OcuDocket was ready after 43 s and printed its lines, then "Docker Compose could not build or start Superset.", exit 1, with the `iris` container running and healthy (QA had measured no `iris` container before the patch).
- mutation (review patch): `P1D` as `{col}`, and the subquery guard put back in the engine spec, on a copy of the tree (AC 3 grains, AC 4 ranked rows) → `ci/install-tier.sh --bi` red on exactly `time grain P1D` and `a series limit of 2 ... ['SUP-0001', 'SUP-0002']`, plus the run-to-the-end row. The subquery guard alone → `superset-python.test.sh` red (`a subquery with TOP keeps its ORDER BY too`).
- mutation (review patch): `BiReaderRole.Ensure` making the account when the password is empty, reloaded into a plain stack (AC 5: no password means no account) → `BiReaderRoleTest` red on 6 of 6 methods ("The account ocudocket_bi exists on an instance whose environment holds no password for it."). Before this pass the class skipped all 6.
- mutation (review patch): the `ci/stack.sh` retry keeping the old BI port → `stack-sh.test.sh` red (`up --bi retry`). `COMPOSE_PROFILES` dropped from its `unset` line → red (`compose saw 'bi '`).
- mutation (review patch): `RUN uv sync` added to `superset/Dockerfile`, then `uv run --with requests true` added to `superset/start.sh` (AC 7 and C-1: exactly two installs) → `superset-files.test.sh` red (2 lines, then 1 line).

### Rework iteration 1 (2026-12-05): the port 1972 row of `bi.sh`

The row `port 1972 of the instance is not published` grepped any `1972` in the `docker compose ps` Ports column. Docker Compose v5.7.1 on the hosted runner also lists the image's exposed, unpublished `1972/tcp`, so the row failed there. `ci/install-tier/lib.sh` gains `port_published <listing> <container port>`, which succeeds only for a host mapping (`...->1972/tcp`, an address of either family, a range that holds the port, tcp or udp), and `bi_ports_ok <listing> <web port>`, the row's whole condition (the web port's mapping to 52773 is listed and 1972 is not published). `bi.sh` calls `bi_ports_ok "$ports" "$sport"` and keeps its line count (998 of the 1000 cap). `grep -rn "{{.Ports}}" ci/` finds only that one call, so no other check had the flaw. `ci/tests/tier-checks.test.sh` pins both functions on sample listings (the local one and the hosted one pass; a published 1972 fails; an empty listing, a bare number, a port below or beside 1972 and a host-side 1972 on another container port are not published) and pins the call site in `bi.sh`.

- mutation (rework 1): the `->` test of `port_published` removed (an exposed `1972/tcp` read as published, the flaw of the failed run) -> `tier-checks.test.sh` red on the hosted listing and the bare `1972/tcp` rows; the function made to return 1 always (a published 1972 passes) -> red on the published, range and web-port rows.
- mutation (rework 1): the upper-bound test of `port_published` removed (a container port below 1972 read as 1972) -> `tier-checks.test.sh` red on the `0.0.0.0:80->80/tcp` and `0.0.0.0:1970-1971->1970-1971/tcp` rows.
- mutation (rework 1): `bi_ports_ok` with `! port_published` turned into `port_published ... 52773` (a published 1972 passes) -> red on the two `bi_ports_ok` rows that publish 1972; the web-port grep replaced by `true` (an empty or web-port-less listing passes) -> red on three `bi_ports_ok` rows.
- mutation (rework 1): the `bi.sh` row put back to its own `grep -q 1972` -> `tier-checks.test.sh` red on "the port 1972 row calls bi_ports_ok". All four ran through `OCD_TIER_SCRIPT` on a scratchpad copy of `lib.sh`, or on `bi.sh` restored by `cp` (`cmp` equal, `git status --short` unchanged).
- Run after the last patch: `ci/install-tier.sh --tree <release tree> --bi` on a throwaway stack: rc 0, 96 PASS, 0 FAIL, `bi_seconds=119`, the row PASS, the stack removed. `ci/static-checks.sh` exit 0; every `ci/tests/*.test.sh` with no FAILED line (`tier-checks` 70 PASS).

### Code review pass (rework iteration 1, 2026-12-05)

`port_published` now splits the listing at spaces too; `tier-checks.test.sh` gains an IPv6-only row and a space-separated row (each for both functions), uses the hosted runner's full two-line listing (read from the log of run 47571336094), and prints each listing on one line; the `bi.sh` failure line prints the listing on one line. No stack was started: the patch changes only the pure functions `tier-checks.test.sh` runs and one failure message (checked in bash 3.2).
- mutation (review, rework 1): `port_published` skipping every entry that starts with `[` (an IPv6 mapping ignored) → `tier-checks.test.sh` red on the IPv6-only rows of `port_published` and `bi_ports_ok`.
- mutation (review, rework 1): the split back to commas only (`tr ',' '\n' | tr -d ' '`) → `tier-checks.test.sh` red on the space-separated rows of `port_published` and `bi_ports_ok`.
- Both ran through `OCD_TIER_SCRIPT` on scratchpad copies of `lib.sh`; the working tree was not changed. Also re-checked there: the `->` test removed, and `port_published` returning 1 at once, each turn the published rows red.
- Run after the patches: `tier-checks.test.sh` 74 PASS, no FAIL, every line prefixed; `install-tier-cli.test.sh` 73 PASS; `ci/static-checks.sh` exit 0 (29 PASS; `bi.sh` 998 lines, `lib.sh` 916); `bash -n` on the three files.

## Auto Run Result

### Rework iteration 1 (2026-12-05, trigger CI, run 47571336094)

Status: done
Blocking condition: none

**Summary.** The `bi.sh` row "port 1972 of the instance is not published" failed on the hosted runner because Docker Compose v5.7.1 lists the image's exposed, unpublished `1972/tcp`. The row now fails only for a host mapping to container port 1972 and still requires the web port's mapping to 52773.

**Files changed.** `ci/install-tier/lib.sh` (`port_published`, `bi_ports_ok`), `ci/install-tier/bi.sh` (the row calls `bi_ports_ok`; 998 lines), `ci/tests/tier-checks.test.sh` (sample listings and the call site). No other check greps a Ports listing (`grep -rn "{{.Ports}}" ci/`). Nothing outside `ci/`; no footprint extension beyond the files this story already extended.

**Review.** 11 findings: patches 5 (medium 3 as two roots, low 2), rejected 6 with reasons in the triage log (false 2, low 4), deferred 0.

**Follow-up review recommended: false.** This pass patched no high; the work has converged. Patched counts: high 0, medium 3, low 2.

**Verification performed.** `--bi` on a throwaway stack: rc 0, 96 PASS, `bi_seconds=119`, stack removed. `ci/static-checks.sh` 0. Every `ci/tests/*.test.sh` without a FAILED line. Four mutations red and reverted (Verification, "Rework iteration 1").

**Residual risks.** No hosted run has confirmed the fix yet; the hosted listing is pinned as a quoted sample. The first-pass result below is kept as history.

### First pass (2026-12-04)
Status: done
Blocking condition: none

**Summary.** Superset 6.1.0 (digest-pinned) runs in the Docker install under the compose profile `bi`, built thin from `superset/` with `sqlalchemy-iris==0.18.1` and OcuDocket's engine spec (two `--no-deps` installs, the one AD-1 exception, pinned in `ci/layers.py` rule (e) and its test). `./install.sh` pins the profile and the BI port, generates the three secrets into `.env` at mode 600 and waits for Superset. `OcuDocket.Ops.BiReaderRole` (Step 0) makes the role `OcuDocket_BiReader` (SELECT on two tables, no resource) and, only with a password, the account `ocudocket_bi`. Measured: `bi_seconds=74` (`bi_up_seconds=49`), `install_seconds=48` (48 s without Superset in the earlier run: about +1 s), one `GET /ocudocket/api/v1/kpis` 0.068 s. CI: `install` 35 to 40 and `install-probes` 20 to 30 minutes (DW-121), each with a Superset image pull before the timed part.

**Files changed** (outside `src/OcuDocket/BI/**`, none contended): `superset/**` (Dockerfile, engine spec package, config, start script, database upsert, connection UUID); `docker-compose.yml`, `install.sh`, `.env.example`, `ci/stack.sh`, `ci/layers.py`, `ci/seams.txt`, `ci/install-tier.sh`, `ci/install-tier/{bi,default,lib,no-bash,stack,stops}.sh`, `ci/tests/{install-sh,stack-sh,install-tier-cli,layers,superset-files,package-files,signature}.test.sh`, `.github/workflows/ci.yml`, `THIRD-PARTY-NOTICES.md`, `docs/readme/15-superset.md`, `src/OcuDocket/Ops/BiReaderRole.cls`, `src/OcuDocket/Test/Ops/BiReaderRoleTest.cls`. Footprint extensions beyond the Design Notes list: `ci/seams.txt`, `ci/install-tier/{lib,stack,stops}.sh`, `ci/tests/{package-files,signature}.test.sh`.

**Review.** 34 triage rows: patches 5 (URI password quoting; the `bi.sh` run-to-the-end guard; a repeat-`Ensure` test; the missing-role read; the stale signature-test label), deferred 6 (see frontmatter `deferred:`), the rest rejected with the reason in the triage log.

**Follow-up review recommended: true.** Two medium findings were patched in this pass (the `bi.sh` run-to-the-end guard and the repeat-`Ensure` assertion). Each has a recorded mutation that went red, but no review layer has read the patched lines. Unverified risk: the `bi.sh` PASS-row floors (13 after the first run, 7 after the restore) are counts read from one real run and break if a later story adds or removes a row.

**Verification performed.** See Verification: tier 1 all green; `ci/static-checks.sh` 0; `--bi` 36 PASS; `--down` 102 PASS; `--stack` 28 PASS; `ci/tier.sh 2` 44 classes, 375 methods; `BiReaderRoleTest` compiled on slot C and run on throwaway stacks only; `--no-bash` skipped on this host (port 52773 taken), passed on a copy of the tree with another default port.

**Residual risks.** The new CI timeouts are estimates, not measured on a hosted runner. Findings for later stories: Story 8.6 must build SQL (virtual) datasets, because `ocudocket_bi` may not read the dictionary classes a physical dataset reflects; Story 18.10's `DemoSetting.Secure` must exempt `ocudocket_bi`. The deferred items name the rest.
