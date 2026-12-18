#!/usr/bin/env bash
# Tier 1, hermetic: the package and image files, read as data. Starts no container. Pins:
#   - module.xml's Version, 1.0.0 (ci/tests/package-version.test.sh pins the same version in every other place that holds one);
#   - module.xml: the module, its one resource, the seven file copies (data/, expected/ and release/ into the manager directory's
#     ocudocket/, the three Python packages into its python/, never the whole python/ folder, and the screen's web/dist/ into
#     ocudocket/web/; with no Overlay, so the installer removes stale files), that OcuDocket.Ops.Installer's Copies parameter lists
#     the same pairs, the order of the installer calls and the two applications, and every attribute of the token application
#     (password authentication, tokens on, the resource, the application role, no static files) and of the screen's application
#     (no sign-in, the dispatch class that serves the bundle, the application role, no resource, no static files), and that the
#     names it uses are the ones OcuDocket.Ops.Installer defines;
#   - `docker compose config` in a tree with no .env: one service, the 127.0.0.1 bind on 52773, the restart policy, one volume
#     at /durable, no image or container name; with a .env port the published port follows it and stays on 127.0.0.1;
#   - the Dockerfile: the required image, the one RUN that makes the volume's root, the eight COPY sources (the screen's web/dist/
#     among them), the data directory and the two-command CMD;
#   - the shipped install leaves OCUDOCKET_WEATHER_SOURCE absent (DW-372), checked on a copy with no .env (the iris service's env_file
#     reads .env, which is no shipped file): no mention of it in the iris service's resolved environment, in the iris service block
#     of docker-compose.yml, in a Dockerfile line that is not a comment, or in any file under docker/; each of these fails a copy of
#     the files, naming the variable and the file: a compose map with a default, one reached by a YAML alias (only the resolved
#     environment shows it), a build argument (only the iris service block shows it), a compose list entry with an empty value and
#     one with none, a Dockerfile ENV with an empty value and with a placeholder, and an export in docker/after-start.sh; a Dockerfile
#     comment that names it is no setting;
#   - ci/bare-compose.yml: one service, the required image, no build, no volume but the read-only tree, the 127.0.0.1 bind on
#     52773 from the pinned port, and no environment but the weather pin (Story 7.10);
#   - the workflow: triggers, read-only permissions, every action pinned by full SHA, no persisted credentials, no secret and
#     no model key, the eleven jobs and their order (static, demo-tier1, static-checks, tier2, tier3, release-tree, install, install-readme, install-probes, install-refusals,
#     ipm-install); each install job runs its own modes in order after the image pull (install: down, stack;
#     install-probes: rules, adapter, marker, changes, screen, offline, on-time, dashboards, bi, repeat, decisions, log, settings, second; install-refusals: demo, stops, no-bash) with a timeout
#     of its own (install 40, sized from run 2's step times on a hosted runner and Story 8.5's Superset; install-refusals 38, 33 sized from the
#     hosted runs' job minutes plus run 2's slow Chromium step with the install job's headroom, and 5 for Story 8.4's test of the demo's command in --demo;
#     static 45, raised from 30 after hosted run 47688561112 took 26.7 minutes, its basis the hosted minutes without the moved static-checks
#     test (31.6 min, under the 40.5 that leave a tenth of margin), with Story 11.1's gallery tests inside them (DW-313, DW-708, DW-717);
#     static-checks 35, the rule on the 924 s that ci/tests/static-checks.test.sh took on hosted run 49128825016; demo-tier1 49, Story 3.5's rule from the 1,553 s that Epic 18's demo test files took on hosted run 49051474980,
#     computed in the test; and, each computed in the test from its basis by that rule, slow = the largest hosted job minutes + 8.25 and
#     limit = ceil(max(slow x 35/24.5, slow + 10.5)), with every later term listed in the ci.yml comment (Story 33.4): tier2 (DW-635) a
#     fail-fast false matrix over the parts 1 and 2, each running ci/tier.sh 2 --part, with the rule on E, the hosted minutes derived for the
#     larger part from hosted run 49128825016 (job 3838 s, tier step 3759 s) and the parts local tier_seconds P1, P2 and stack-up U, which are
#     named constants in the test; tier3 157, the rule on the 5,864 s of hosted run 49071062353 (152, which holds mcp-reads, DW-562) + 5 for
#     Story 33.7's web-jobs script; install-probes 154, the rule on the 5,140 s of hosted run 49128825016 (135, which holds --log, DW-490,
#     --settings with Epic 19's specs, DW-663, and --screen with Story 11.1's spec, DW-313) + 5 for DW-588 soft goods install + 5 for the --second
#     case of Epic 21 + 9 for Epic 26's addition to --log (248 s locally, doubled, in whole minutes); the install and install-probes jobs pull the pinned Superset image before
#     their first mode), and the IPM
#     install job runs only off pull requests, after the release tree; the tier 2 job runs on every event, fetches the full
#     history, decides from ci/instance-changed.sh with the pull request's base else the push's, and gates every later step on
#     that; the tier 3 job never runs on a pull request, counts with ci/tier.sh 3 --list and gates its setup and its run on a count
#     above 0; the static job runs bash ci/mcp-tests.sh; Node 26 is set up by a SHA-pinned actions/setup-node in every Node job
#     (the install jobs install the packages with npm ci --ignore-scripts and Chromium for the browser check), and the static job
#     installs Chromium in web/ before it runs the test files of ci/tier1-files.sh static, the demo-tier1 job (Node 26 set up, no
#     packages) runs those of ci/tier1-files.sh demo, and the static-checks job (a checkout and nothing else) runs ci/tests/static-checks.test.sh
#     through ci/tier1-files.sh checks: the three lists together are every ci/tests/*.test.sh file, each in exactly one
#     of them, each of the three jobs' steps calls its own list and no other, the run lines of demo-tier1 and static-checks are exactly
#     their loop (the static job's are pinned by ci/tests/linux-static.test.sh), and no step of another job names ci/tests or calls a list (AD-2: a story adds a test file and edits no
#     list), with a mutant for a file dropped from every list, a file in two lists, a missing third list, a job that stops calling its list, a second
#     loop step in demo-tier1 or static-checks, its loop without its exit status, a setup step in static-checks, the checks file in the static list or left to it
#     alone, a static-checks job that names its test file or has a job-level if, and another job calling a list; and that each of these fails a copy of the workflow: no tier3 job, no install-refusals job, no MCP step, tier2 with no
#     full history, an ungated tier 2 step, tier2 without its image pull, an install job with a 45 minute timeout, the install job
#     back at 20 minutes, the static job back at 15, the install job back at 35, install-probes back at 20, 132, 140, 135, 145 or 164 (the term of --tableau), with the --tableau step put back, or without needs: release-tree, static-checks at 34 or 45, no static-checks job, a wrong basis written in the static comment, tier2 back at 20 or 109, tier2 as a matrix without part 2 or with fail-fast true, tier2 running the whole tier in each part, tier2 parts that upload under one artifact name, tier2 with no upload of its log on failure or one that skips a cancelled (timed-out) job, tier3 with no upload of its log on failure, tier3 without shell bash or with an upload that skips a cancelled job, tier2 without shell bash, a tier2 step
#     before the upload with the upload's failure gate, tier3 back at
#     20, 136 or 152, no Superset image
#     pull in the install job, a mode moved to another job. The tier 2 step runs under bash and tees its output to $RUNNER_TEMP/tier2.log, and the last step of the
#     job, run only on a failure or a cancellation (a timeout) of a tier 2 that ran, uploads that log as the artifact tier2-log-<part> (SHA-pinned, 7 days), and its run line is ci/tier.sh 2 --part ${{ matrix.part }}. The tier 3 step is the same: it runs under bash, tees its output to $RUNNER_TEMP/tier3.log, and the last step of the job, run only on a failure or a cancellation of a tier 3 that ran (the count above 0), uploads that log as tier3-log. The tier2 decide
#     step's shell runs with a stub gate: exit 1 writes run=false, exit 0 and 2 write run=true, and a copy with the two branches swapped fails.
# Needs bash, python3, docker compose (no daemon) and ruby (YAML). Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-package.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# check <name> <command...>: the command prints nothing and exits 0 when the case holds, else prints what is wrong.
check() {
  local name=$1 result
  shift
  if result=$("$@" 2>&1); then pass "$name"; else fail "$name: $result"; fi
}

# module.xml.
module_check() {
  python3 - "$root" <<'PY'
import re, sys
import xml.etree.ElementTree as ET
root = sys.argv[1]
bad = []
module = ET.parse(root + "/module.xml").getroot().find("Document/Module")
def text(tag):
    node = module.find(tag)
    return node.text if node is not None else None
for tag, want in (("Name", "ocudocket"), ("Version", "1.0.0"), ("SourcesRoot", "src"), ("Packaging", "module")):
    if text(tag) != want:
        bad.append("%s is %r, not %r" % (tag, text(tag), want))
resources = [r.attrib for r in module.findall("Resource")]
if resources != [{"Name": "OcuDocket.PKG", "FilenameExtension": "cls"}]:
    bad.append("resources: %r" % resources)
order = [(c.tag, c.attrib.get("Method"), c.attrib.get("Phase"), c.attrib.get("When"), c.attrib.get("Class"), c.attrib.get("CheckStatus"))
         for c in module if c.tag in ("Invoke", "WebApplication")]
want_order = [
    ("Invoke", "Roles", "Compile", "After", "OcuDocket.Ops.Installer", "true"),
    ("WebApplication", None, None, None, None, None),
    ("WebApplication", None, None, None, None, None),
    ("Invoke", "Install", "Activate", "After", "OcuDocket.Ops.Installer", "true"),
]
if order != want_order:
    bad.append("order of Invoke and WebApplication: %r" % order)
copies = [c.attrib for c in module.findall("FileCopy")]
want_copies = [
    {"Name": "data/", "Target": "${mgrdir}ocudocket/data/"},
    {"Name": "expected/", "Target": "${mgrdir}ocudocket/expected/"},
    {"Name": "release/", "Target": "${mgrdir}ocudocket/release/"},
    {"Name": "python/ocudocket/", "Target": "${mgrdir}python/ocudocket/"},
    {"Name": "python/ocudocket_io/", "Target": "${mgrdir}python/ocudocket_io/"},
    {"Name": "python/ocudocket_tools/", "Target": "${mgrdir}python/ocudocket_tools/"},
    {"Name": "web/dist/", "Target": "${mgrdir}ocudocket/web/"},
]
if copies != want_copies:
    bad.append("file copies: %r" % copies)
installer_text = open(root + "/src/OcuDocket/Ops/Installer.cls").read()
listed = re.search(r'^Parameter Copies = "([^"]*)";$', installer_text, re.M)
pairs = [c["Name"] + ">" + c["Target"].replace("${mgrdir}", "") for c in copies]
if listed is None or listed.group(1).split(",") != pairs:
    bad.append("the Installer's Copies parameter is %r, not the module's copies %r" % (listed.group(1) if listed else None, ",".join(pairs)))
apps = module.findall("WebApplication")
installer = open(root + "/src/OcuDocket/Ops/Installer.cls").read()
if [a.attrib.get("Name") for a in apps] != ["/ocudocket/api", "/ocudocket"]:
    bad.append("web applications: %r" % [a.attrib.get("Name") for a in apps])
else:
    api, screen = (a.attrib for a in apps)
    want = {
        "Name": "/ocudocket/api", "AutheEnabled": "32", "DispatchClass": "OcuDocket.Api.Router", "Enabled": "1", "GroupById": "%ISCMgtPortal",
        "JWTAuthEnabled": "1", "JWTAccessTokenTimeout": "60", "JWTRefreshTokenTimeout": "900",
        "MatchRoles": ":OcuDocket_App", "Resource": "OcuDocket_Api", "ServeFiles": "0",
    }
    want_screen = {
        "Name": "/ocudocket", "AutheEnabled": "64", "DispatchClass": "OcuDocket.Api.ScreenFiles", "Enabled": "1",
        "MatchRoles": ":OcuDocket_Screen", "ServeFiles": "0",
    }
    if "Resource" in screen:
        bad.append("the screen application names a resource (an empty Resource attribute is stored as a NUL character and refuses the anonymous caller)")
    for label, attrs, wanted in (("application", api, want), ("screen application", screen, want_screen)):
        for key, value in wanted.items():
            if attrs.get(key) != value:
                bad.append("%s %s is %r, not %r" % (label, key, attrs.get(key), value))
        extra = set(attrs) - set(wanted) - {"Description"}
        if extra:
            bad.append("unexpected %s attributes: %s" % (label, sorted(extra)))
    for param, value in (("ApiResource", api.get("Resource")), ("AppRole", (api.get("MatchRoles") or "").lstrip(":")), ("ScreenRole", (screen.get("MatchRoles") or "").lstrip(":"))):
        if not re.search(r'Parameter %s = "%s";' % (param, re.escape(value or "?")), installer):
            bad.append("Installer %s is not %r, the name module.xml uses" % (param, value))
    for label, attrs in (("API", api), ("screen", screen)):
        source = open(root + "/src/" + attrs.get("DispatchClass", "?").replace(".", "/") + ".cls").read()
        if not re.search(r"^Class %s Extends %%CSP.REST" % re.escape(attrs.get("DispatchClass", "?")), source, re.M):
            bad.append("the %s dispatch class is not a %%CSP.REST class of that name" % label)
        if "Parameter UseSession = 0;" not in source:
            bad.append("the %s dispatch class opens a session" % label)
        if "Parameter HandleCorsRequest = 0;" not in source:
            bad.append("the %s dispatch class allows CORS" % label)
for call in ("Roles", "Install"):
    if not re.search(r"^ClassMethod %s\(" % call, installer, re.M):
        bad.append("Installer has no ClassMethod %s" % call)
if bad:
    print("; ".join(bad))
    sys.exit(1)
PY
}
check "module.xml: module, order of calls, the seven copies, the two applications' attributes, names shared with the installer" module_check

# docker compose config in a tree with no .env.
compose_check() {
  local dir=$tmp/compose-$1 port=${2:-}
  mkdir -p "$dir"
  cp "$root/docker-compose.yml" "$root/Dockerfile" "$dir/"
  if [ -n "$port" ]; then printf 'OCUDOCKET_WEB_PORT=%s\n' "$port" > "$dir/.env"; fi
  (cd "$dir" && env -u OCUDOCKET_WEB_PORT -u COMPOSE_FILE -u COMPOSE_PROJECT_NAME -u COMPOSE_PROFILES docker compose config --format json </dev/null) | python3 -c '
import json, sys
want_port = sys.argv[1]
config = json.load(sys.stdin)
bad = []
services = config.get("services", {})
if list(services) != ["iris"]:
    bad.append("services: %r" % list(services))
service = services.get("iris", {})
if "image" in service or "container_name" in service:
    bad.append("the service names an image or a container")
if service.get("restart") != "unless-stopped":
    bad.append("restart is %r" % service.get("restart"))
ports = service.get("ports", [])
if len(ports) != 1 or ports[0].get("host_ip") != "127.0.0.1" or ports[0].get("target") != 52773 or str(ports[0].get("published")) != want_port:
    bad.append("ports: %r (want 127.0.0.1:%s -> 52773)" % (ports, want_port))
volumes = [(v.get("type"), v.get("source"), v.get("target")) for v in service.get("volumes", [])]
if volumes != [("volume", "durable", "/durable")]:
    bad.append("volumes: %r" % volumes)
if list(config.get("volumes", {})) != ["durable"]:
    bad.append("top-level volumes: %r" % list(config.get("volumes", {})))
health = service.get("healthcheck", {})
if health.get("test") != ["CMD", "/opt/ocudocket/docker/healthcheck.sh"] or health.get("start_period") not in ("10m0s", "600s"):
    bad.append("healthcheck: %r" % health)
if bad:
    print("; ".join(bad))
    sys.exit(1)
' "${port:-52773}"
}
check "compose config with no .env: one service, 127.0.0.1:52773, unless-stopped, one volume at /durable, the healthcheck" compose_check default
check "compose config with a .env port: the published port follows it and stays on 127.0.0.1" compose_check pinned 52801

# The Dockerfile.
dockerfile_check() {
  python3 - "$root/Dockerfile" <<'PY'
import json, re, sys
bad = []
lines = [l.rstrip("\n") for l in open(sys.argv[1]) if l.strip() and not l.lstrip().startswith("#")]
ins = [(l.split(None, 1)[0].upper(), l.split(None, 1)[1] if len(l.split(None, 1)) > 1 else "") for l in lines]
if ins[0] != ("FROM", "containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3"):
    bad.append("FROM is %r" % (ins[0],))
kinds = [k for k, _ in ins]
if sorted(set(kinds)) != ["CMD", "COPY", "ENV", "FROM", "RUN", "USER"]:
    bad.append("instructions: %s" % sorted(set(kinds)))
runs = [a for k, a in ins if k == "RUN"]
if runs != ["mkdir -p /durable && chown 51773:51773 /durable"]:
    bad.append("RUN: %r" % runs)
users = [a for k, a in ins if k == "USER"]
if users != ["root", "irisowner"]:
    bad.append("USER: %r" % users)
sources = sorted(a.split()[1] for k, a in ins if k == "COPY")
if sources != ["data/", "docker/", "expected/", "module.xml", "python/", "release/", "src/", "web/dist/"]:
    bad.append("COPY sources: %r" % sources)
if ("ENV", "ISC_DATA_DIRECTORY=/durable/iris") not in ins:
    bad.append("ISC_DATA_DIRECTORY is not /durable/iris")
cmd = [a for k, a in ins if k == "CMD"]
want = ["--before", "/opt/ocudocket/docker/before-start.sh", "--after", "/opt/ocudocket/docker/after-start.sh"]
if len(cmd) != 1 or json.loads(cmd[0]) != want:
    bad.append("CMD: %r" % cmd)
if bad:
    print("; ".join(bad))
    sys.exit(1)
PY
}
check "Dockerfile: the required image, the volume's root, eight COPY sources, the data directory, the two-command CMD" dockerfile_check

# The weather source's address is never set by a shipped file (DW-372): the shipped install leaves OCUDOCKET_WEATHER_SOURCE absent,
# so the product's own default address applies. weather_guard <dir> checks the copy of the install files in <dir> (docker-compose.yml,
# Dockerfile and docker/) and prints one line for each place that names the variable, with the file: the iris service's resolved
# environment, any line of the iris service block in the file, any Dockerfile line that is not a comment, and any line of a file
# under docker/. It exits 1 when it prints a line.
weather_guard() {
  local dir=$1 var=OCUDOCKET_WEATHER_SOURCE found=""
  local resolved
  if resolved=$(cd "$dir" && env -u OCUDOCKET_WEB_PORT -u COMPOSE_FILE -u COMPOSE_PROJECT_NAME -u COMPOSE_PROFILES docker compose config --format json </dev/null 2>"$tmp/weather-compose.err"); then
    local verdict=0
    printf '%s' "$resolved" | python3 -c '
import json, sys
try:
    environment = json.load(sys.stdin).get("services", {}).get("iris", {}).get("environment") or {}
except Exception:
    sys.exit(2)
sys.exit(0 if "'"$var"'" in environment else 1)' || verdict=$?
    case $verdict in
      0) found="$found
docker-compose.yml: the iris service's environment holds $var" ;;
      1) ;;
      *) found="$found
docker-compose.yml: the resolved configuration could not be read as JSON, so $var is not known to be absent" ;;
    esac
  else
    found="$found
docker-compose.yml: docker compose config failed: $(cat "$tmp/weather-compose.err")"
  fi
  local block
  block=$(awk '/^  iris:/ { on = 1; next } on && /^(  [A-Za-z_]|[A-Za-z_])/ { on = 0 } on { print }' "$dir/docker-compose.yml" | grep -F "$var" || true)
  if [ -n "$block" ]; then
    found="$found
docker-compose.yml: the iris service block names $var ($(printf '%s' "$block" | head -n 1 | sed 's/^ *//'))"
  fi
  local line
  line=$(grep -v '^[[:space:]]*#' "$dir/Dockerfile" | grep -F "$var" | head -n 1 || true)
  if [ -n "$line" ]; then
    found="$found
Dockerfile: names $var ($line)"
  fi
  local file
  while IFS= read -r file; do
    line=$(grep -F "$var" "$file" | head -n 1 || true)
    if [ -n "$line" ]; then
      found="$found
docker/${file#"$dir"/docker/}: names $var ($line)"
    fi
  done < <(find "$dir/docker" -type f | sort)
  if [ -n "$found" ]; then
    printf '%s\n' "${found#?}"
    return 1
  fi
}
weather_guard_tree() { # <name>: a copy of the install files in $tmp/weather-<name>
  local dir=$tmp/weather-$1
  mkdir -p "$dir"
  cp "$root/docker-compose.yml" "$root/Dockerfile" "$dir/"
  cp -R "$root/docker" "$dir/docker"
  printf '%s' "$dir"
}
# weather_shipped: weather_guard on a copy of the shipped files, which holds no .env (the iris service's env_file would add a local
# .env to its environment).
weather_shipped() { weather_guard "$(weather_guard_tree shipped)"; }
check "the install files leave OCUDOCKET_WEATHER_SOURCE absent: not in the iris environment, the iris service block, the Dockerfile or docker/" weather_shipped
# edit_file <file> append|replace <text> [<old>]: the in-test mutants' edit of a copy, never of a repo file.
cat > "$tmp/edit-file.py" <<'PY'
import sys
path, mode, text = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path, encoding="utf-8") as handle:
    content = handle.read()
if mode == "append":
    content = content + text
else:
    old = sys.argv[4]
    assert content.count(old) >= 1, old
    content = content.replace(old, text, 1)
with open(path, "w", encoding="utf-8") as handle:
    handle.write(content)
PY
# weather_mutant <name> <file under the copy> <mode> <text> [<old>]: the copy must FAIL weather_guard naming the variable and the file,
# on a line that is not one of the guard's own error lines (a configuration that could not be read or resolved).
weather_mutant() {
  local name=$1 file=$2 dir out
  shift 2
  dir=$(weather_guard_tree "$name")
  if ! python3 "$tmp/edit-file.py" "$dir/$file" "$@" > "$tmp/weather-edit.out" 2>&1; then
    fail "weather mutant $name: the edit itself failed: $(cat "$tmp/weather-edit.out")"
    return
  fi
  if out=$(weather_guard "$dir" 2>&1); then
    fail "weather mutant $name: the guard still passes"
  elif printf '%s\n' "$out" | grep -vF -e 'is not known to be absent' -e 'docker compose config failed' | grep -F "OCUDOCKET_WEATHER_SOURCE" | grep -qF "$(basename "$file")"; then
    pass "weather mutant $name: fails naming OCUDOCKET_WEATHER_SOURCE and $(basename "$file")"
  else
    fail "weather mutant $name: wanted OCUDOCKET_WEATHER_SOURCE and $(basename "$file") named: $out"
  fi
}
weather_mutant "compose map with a default" docker-compose.yml replace '    restart: unless-stopped
    environment:
      OCUDOCKET_WEATHER_SOURCE: ${OCUDOCKET_WEATHER_SOURCE:-}
' '    restart: unless-stopped
'
# The iris service already has an environment map (Superset's secrets blanked for it), so the alias is merged into that map.
weather_mutant "compose environment through an alias" docker-compose.yml replace 'x-weather: &weather {OCUDOCKET_WEATHER_SOURCE: ""}
services:
  iris:
    build: .
    restart: unless-stopped
    stop_grace_period: 60s
    env_file:
      - path: .env
        required: false
    environment:
      <<: *weather
' 'services:
  iris:
    build: .
    restart: unless-stopped
    stop_grace_period: 60s
    env_file:
      - path: .env
        required: false
    environment:
'
weather_mutant "compose build argument" docker-compose.yml replace '    build:
      context: .
      args:
        OCUDOCKET_WEATHER_SOURCE: ""
' '    build: .
'
weather_mutant "compose list entry with an empty value" docker-compose.yml replace '    restart: unless-stopped
    environment:
      - OCUDOCKET_WEATHER_SOURCE=
' '    restart: unless-stopped
'
weather_mutant "compose list entry with no value" docker-compose.yml replace '    restart: unless-stopped
    environment:
      - OCUDOCKET_WEATHER_SOURCE
' '    restart: unless-stopped
'
weather_mutant "Dockerfile ENV with an empty value" Dockerfile append 'ENV OCUDOCKET_WEATHER_SOURCE=
'
weather_mutant "Dockerfile ENV with a placeholder" Dockerfile append 'ENV OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid
'
weather_mutant "after-start.sh exports it empty" docker/after-start.sh append 'export OCUDOCKET_WEATHER_SOURCE=
'
weather_comment_ok() {
  local dir
  dir=$(weather_guard_tree comment)
  python3 "$tmp/edit-file.py" "$dir/Dockerfile" append '# OCUDOCKET_WEATHER_SOURCE is never set here.
' && weather_guard "$dir"
}
check "a Dockerfile comment that names OCUDOCKET_WEATHER_SOURCE is not a setting" weather_comment_ok

# The bare stack's compose file.
bare_check() {
  local dir=$tmp/bare
  mkdir -p "$dir/ci"
  cp "$root/ci/bare-compose.yml" "$dir/ci/"
  printf 'OCUDOCKET_WEB_PORT=24123\n' > "$dir/.env"
  (cd "$dir" && env -u OCUDOCKET_WEB_PORT -u COMPOSE_PROFILES COMPOSE_FILE=ci/bare-compose.yml COMPOSE_PROJECT_NAME=ocd-bare COMPOSE_ENV_FILES="$dir/.env" docker compose config --format json </dev/null) | python3 -c '
import json, sys
config = json.load(sys.stdin)
bad = []
services = config.get("services", {})
if list(services) != ["iris"]:
    bad.append("services: %r" % list(services))
service = services.get("iris", {})
if service.get("image") != "containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3":
    bad.append("image: %r" % service.get("image"))
if any(service.get(key) for key in ("build", "command", "entrypoint")):
    bad.append("the service builds or changes the image")
# The one environment line allowed is the weather pin (Story 7.10): no test instance reaches the real weather service.
if service.get("environment", {}) != {"OCUDOCKET_WEATHER_SOURCE": "https://weather-source.invalid"}:
    bad.append("environment: %r (want only the weather pin)" % (service.get("environment"),))
ports = service.get("ports", [])
if len(ports) != 1 or ports[0].get("host_ip") != "127.0.0.1" or ports[0].get("target") != 52773 or str(ports[0].get("published")) != "24123":
    bad.append("ports: %r (want 127.0.0.1:24123 -> 52773)" % (ports,))
volumes = [(v.get("type"), v.get("target"), bool(v.get("read_only"))) for v in service.get("volumes", [])]
if volumes != [("bind", "/tmp/ocudocket", True)]:
    bad.append("volumes: %r" % volumes)
if config.get("volumes"):
    bad.append("top-level volumes: %r" % list(config.get("volumes", {})))
if bad:
    print("; ".join(bad))
    sys.exit(1)
'
}
check "bare compose file: one service, the required image, no build, the 127.0.0.1 bind from the pinned port, no volume but the read-only tree, no environment but the weather pin" bare_check

# The workflow. workflow_check [root]: the workflow of that tree (default: this repository).
workflow_check() {
  ruby -ryaml -rjson -e '
root = ARGV[0]
text = File.read(File.join(root, ".github/workflows/ci.yml"))
wf = YAML.load(text)
bad = []
on = wf["on"] || wf[true] || {}
bad << "push triggers: #{on["push"].inspect}" unless on["push"] == { "branches" => ["ci-check/**"] }
bad << "pull_request triggers: #{on["pull_request"].inspect}" if on.key?("pull_request")
bad << "no workflow_dispatch" unless on.key?("workflow_dispatch")
bad << "triggers: #{on.keys.inspect}" unless on.keys.sort == %w[push workflow_dispatch]
bad << "permissions: #{wf["permissions"].inspect}" unless wf["permissions"] == { "contents" => "read" }
jobs = wf["jobs"] || {}
bad << "jobs: #{jobs.keys.inspect}" unless jobs.keys == %w[static demo-tier1 static-checks tier2 tier3 release-tree install install-readme install-probes install-refusals ipm-install]
unpinned = text.scan(/^\s*-?\s*uses:\s*(\S+)/).flatten.reject { |u| u =~ /\A[\w.\-]+\/[\w.\-]+@[0-9a-f]{40}\z/ }
bad << "actions not pinned by a full SHA: #{unpinned.inspect}" unless unpinned.empty?
jobs.each do |name, job|
  bad << "#{name}: runs-on #{job["runs-on"].inspect}" unless job["runs-on"] == (name == "install-readme" ? "${{ matrix.runner }}" : "ubuntu-24.04") # install-readme: the two-runner matrix, pinned in release-workflow.test.sh
  bad << "#{name}: no timeout" unless job["timeout-minutes"].is_a?(Integer)
  (job["steps"] || []).each do |step|
    if step["uses"].to_s.start_with?("actions/checkout") && (step["with"] || {})["persist-credentials"] != false
      bad << "#{name}: checkout persists credentials"
    end
  end
end
{"install" => 40, "install-refusals" => 38}.each do |name, want|
  bad << "#{name} timeout: #{jobs.dig(name, "timeout-minutes").inspect}" unless jobs.dig(name, "timeout-minutes") == want
  bad << "#{name} needs: #{jobs.dig(name, "needs").inspect}" unless name == "static" || jobs.dig(name, "needs") == "release-tree"
end
bad << "install-probes needs: #{jobs.dig("install-probes", "needs").inspect}" unless jobs.dig("install-probes", "needs") == "release-tree"
# Story 3.5 rule: slow = the largest hosted job minutes + 8.25; cap = ceil(max(slow * 35 / 24.5, slow + 10.5)). Every limit below is the
# rule on its basis plus the listed terms (the ci.yml comments carry the arithmetic).
rule = lambda { |slow| [slow * 35 / 24.5, slow + 10.5].max.ceil }
# A term after a basis is twice its local seconds (hosted installs ran 1.5 to 2.1 times their local time), rounded up to 5 minutes.
twice_to5 = lambda { |seconds| (seconds * 2 / 60.0 / 5).ceil * 5 }
# tier2 (Story 33.4, DW-635): a matrix of two parts, and the rule on the derived hosted minutes of the larger part. Hosted run 49128825016:
# the job took 3838 s and the tier step 3759 s. P1 and P2 are the tier_seconds of the parts locally at 0.6 CPU and U the smaller of their
# "stack is up" times (the whole tier is P1 + P2 - U). The hosted time of a part is its share of the hosted step of the whole (inference).
# Measured on the final tree: part 1 1079 s (stack up in 69 s), part 2 1887 s (67 s); U is the smaller of the two.
tier2_job = 3838
tier2_step = 3759
tier2_p1 = 1079
tier2_p2 = 1887
tier2_up = 67
tier2_e = (tier2_job - tier2_step) / 60.0 + (tier2_step / 60.0) * [tier2_p1, tier2_p2].max / (tier2_p1 + tier2_p2 - tier2_up)
tier2_cap = rule.call(tier2_e + 8.25)
bad << "tier2 timeout: #{jobs.dig("tier2", "timeout-minutes").inspect} (the rule on E = #{tier2_e.round(2)} gives #{tier2_cap})" unless jobs.dig("tier2", "timeout-minutes") == tier2_cap
bad << "tier2 strategy: #{jobs.dig("tier2", "strategy").inspect}" unless jobs.dig("tier2", "strategy") == { "fail-fast" => false, "matrix" => { "part" => [1, 2] } }
# tier3: hosted run 49071062353 took 5864 s, the largest (run 49128825016 took 5659 s); the web-jobs script of Story 33.7 (twice its 141 s
# locally, rounded up to 5) came after it.
tier3_cap = rule.call(5864 / 60.0 + 8.25)
tier3_webjobs = twice_to5.call(141)
bad << "tier3 timeout: #{jobs.dig("tier3", "timeout-minutes").inspect} (the rule on the hosted 5,864 s gives #{tier3_cap}, + #{tier3_webjobs} for Story 33.7 = #{tier3_cap + tier3_webjobs})" unless jobs.dig("tier3", "timeout-minutes") == tier3_cap + tier3_webjobs
# install-probes: hosted run 49128825016 took 5140 s, which holds --log (DW-490), --settings with the specs of Epic 19 (DW-663) and --screen
# with the spec of Story 11.1 (DW-313). After it: the soft goods install of DW-588 (soft_goods_seconds 104 s locally, twice that, rounded up to 5 min)
# and the --second case of Epic 21 (145 s locally, twice that, rounded up to 5 min), and Epic 26'"'"'s addition to --log (a full-plan stack start of
# 117 s and a new browser spec of 131 s, twice that, rounded up to whole minutes, as its ruling says).
probes_cap = rule.call(5140 / 60.0 + 8.25)
probes_soft_goods = twice_to5.call(104)
probes_second = twice_to5.call(145)
probes_log = ((117 + 131) * 2 / 60.0).ceil
# The --tableau case is not in the job (lead ruling DW-851: its Linux --network host branch has never run on a hosted runner, and a red there ends the one release run); it runs locally.
probes_want = probes_cap + probes_soft_goods + probes_second + probes_log
bad << "install-probes timeout: #{jobs.dig("install-probes", "timeout-minutes").inspect} (the rule on the hosted 5,140 s gives #{probes_cap}, + #{probes_soft_goods} for DW-588 + #{probes_second} for the --second case + #{probes_log} for Epic 26'"'"'s --log = #{probes_want})" unless jobs.dig("install-probes", "timeout-minutes") == probes_want
# static (Planner, DW-708, DW-717): 45, with ci/tests/static-checks.test.sh moved to the static-checks job. Run 49128825016 cancelled the job at
# 45.2 min, so 45.2 - 15.4 (the 924 s of the moved test) = 29.8 min had been used without it; the tail it never reached is 1.8 min at most
# (the Planner'"'"'s estimate; inference). The basis written in the comment is that sum, and it is at most 40.5 min (a tenth of margin).
static_moved = 924
static_basis = (45.2 - static_moved / 60.0 + 1.8).round(1)
bad << "static timeout: #{jobs.dig("static", "timeout-minutes").inspect}" unless jobs.dig("static", "timeout-minutes") == 45
static_comment = text[/^  static:\n(.*?)^  demo-tier1:/m, 1].to_s
static_written = static_comment[/The basis written is ([0-9.]+) min,/, 1]
bad << "static: its comment does not write the basis #{static_basis} min (it writes #{static_written.inspect})" unless static_written == static_basis.to_s
bad << "static basis: the written #{static_written.inspect} min is over 40.5 min" unless static_written && static_written.to_f <= 40.5
# static-checks (DW-717): the rule on the hosted 924 s of the moved test.
checks_cap = rule.call(static_moved / 60.0 + 8.25)
bad << "static-checks timeout: #{jobs.dig("static-checks", "timeout-minutes").inspect} (the rule on the hosted #{static_moved} s gives #{checks_cap})" unless jobs.dig("static-checks", "timeout-minutes") == checks_cap
# The demo tier 1 files took 1,553 s inside the static job on hosted run 49051474980 (25.9 minutes). Story 3.5 rule on it: slow = 25.9 +
# 8.25 = 34.1; cap = ceil(max(slow * 35 / 24.5, slow + 10.5)) = ceil(max(48.8, 44.6)) = 49 (the demo-tier1 job comment).
demo_slow = 1553 / 60.0 + 8.25
demo_cap = [demo_slow * 35 / 24.5, demo_slow + 10.5].max.ceil
bad << "demo-tier1 timeout: #{jobs.dig("demo-tier1", "timeout-minutes").inspect} (the rule from the hosted 1,553 s gives #{demo_cap})" unless jobs.dig("demo-tier1", "timeout-minutes") == demo_cap
bad << "ipm-install timeout: #{jobs.dig("ipm-install", "timeout-minutes").inspect}" unless jobs.dig("ipm-install", "timeout-minutes").is_a?(Integer) && jobs.dig("ipm-install", "timeout-minutes") > 0
bad << "ipm-install needs: #{jobs.dig("ipm-install", "needs").inspect}" unless jobs.dig("ipm-install", "needs") == "release-tree"
%w[release-tree install install-probes install-refusals ipm-install tier3].each do |name|
  bad << "#{name}: runs on pull requests (if: #{jobs.dig(name, "if").inspect})" unless jobs.dig(name, "if") == "github.event_name != '"'"'pull_request'"'"'"
end
%w[static demo-tier1 static-checks tier2].each do |name|
  bad << "#{name}: has a job-level if (#{jobs.dig(name, "if").inspect}), so it would not run on every event" if jobs.dig(name, "if")
end
bad << "a secret is referenced" if text =~ /secrets\./i
bad << "a model key or name appears" if text =~ /api[_-]?key|anthropic|openai|claude|gpt/i
runs = lambda { |name| (jobs.dig(name, "steps") || []).map { |s| s["run"].to_s }.join("\n") }
static = runs.call("static")
bad << "static job lacks the static checks" unless static.include?("bash ci/static-checks.sh")
bad << "the static job does not run the files of ci/tier1-files.sh static" unless static.include?(%q{files=$(bash ci/tier1-files.sh static) && [ -n "$files" ] || exit 1}) && static.include?("for test in $files; do") && static.include?(%q{bash "$test" || status=1})
bad << "the static job names a test file of its own: #{static.scan(%r{ci/tests/[\w.-]+\.test\.sh}).uniq.inspect}" unless static.scan(%r{ci/tests/[\w.-]+\.test\.sh}).empty?
bad << "the static job does not run the MCP tests (bash ci/mcp-tests.sh)" unless static.lines.map(&:strip).include?("bash ci/mcp-tests.sh")
static_steps = (jobs.dig("static", "steps") || [])
static_chromium = static_steps.index { |step| step["run"].to_s.include?("npx playwright install --with-deps chromium") && step["working-directory"] == "web" }
static_loop = static_steps.index { |step| step["run"].to_s.include?("ci/tier1-files.sh static") }
bad << "the static job does not install Chromium in web/ before the test files run (the gallery check runs in Chromium)" unless static_chromium && static_loop && static_chromium < static_loop
# One list decides which job runs which tier 1 file: each of the two jobs loops over its own list of ci/tier1-files.sh, the demo job sets up
# Node 26 (for node --check) before it and installs no packages, its run lines are exactly that loop (those of the static job are pinned
# line by line by ci/tests/linux-static.test.sh), and no step of another job names ci/tests or calls ci/tier1-files.sh.
demo = runs.call("demo-tier1")
bad << "the demo-tier1 job does not run the files of ci/tier1-files.sh demo" unless demo.include?(%q{files=$(bash ci/tier1-files.sh demo) && [ -n "$files" ] || exit 1}) && demo.include?("for test in $files; do") && demo.include?(%q{bash "$test" || status=1})
checks = runs.call("static-checks")
bad << "the static-checks job does not run the files of ci/tier1-files.sh checks" unless checks.include?(%q{files=$(bash ci/tier1-files.sh checks) && [ -n "$files" ] || exit 1}) && checks.include?("for test in $files; do") && checks.include?(%q{bash "$test" || status=1})
bad << "the static job calls the demo list" if static.include?("ci/tier1-files.sh demo")
bad << "the static job calls the checks list" if static.include?("ci/tier1-files.sh checks")
bad << "the demo-tier1 job calls the static list" if demo.include?("ci/tier1-files.sh static")
bad << "the demo-tier1 job calls the checks list" if demo.include?("ci/tier1-files.sh checks")
bad << "the static-checks job calls another list" if checks.include?("ci/tier1-files.sh static") || checks.include?("ci/tier1-files.sh demo")
bad << "the static-checks job names a test file of its own: #{checks.scan(%r{ci/tests/[\w.-]+\.test\.sh}).uniq.inspect}" unless checks.scan(%r{ci/tests/[\w.-]+\.test\.sh}).empty?
bad << "the demo-tier1 job names a test file of its own: #{demo.scan(%r{ci/tests/[\w.-]+\.test\.sh}).uniq.inspect}" unless demo.scan(%r{ci/tests/[\w.-]+\.test\.sh}).empty?
demo_lines = ["status=0", %q{files=$(bash ci/tier1-files.sh demo) && [ -n "$files" ] || exit 1}, "for test in $files; do", %q{echo "== $test"}, %q{bash "$test" || status=1}, "done", %q{exit "$status"}]
demo_got = demo.lines.map(&:strip).reject(&:empty?)
checks_lines = demo_lines.map { |l| l.sub("tier1-files.sh demo", "tier1-files.sh checks") }
checks_got = checks.lines.map(&:strip).reject(&:empty?)
bad << "static-checks: its run lines are not exactly the tier 1 loop over ci/tier1-files.sh checks: #{checks_got.inspect}" unless checks_got == checks_lines
checks_steps = jobs.dig("static-checks", "steps") || []
bad << "static-checks: its steps are not a checkout and the loop, and nothing else: #{checks_steps.map { |step| step["uses"] || step["name"] }.inspect}" unless checks_steps.length == 2 && checks_steps[0]["uses"].to_s.start_with?("actions/checkout@") && checks_steps[1]["run"].to_s.include?("ci/tier1-files.sh checks")
bad << "demo-tier1: its run lines are not exactly the tier 1 loop over ci/tier1-files.sh demo: #{demo_got.inspect}" unless demo_got == demo_lines
jobs.each do |name, job|
  next if %w[static demo-tier1 static-checks].include?(name)
  (job["steps"] || []).each do |step|
    bad << "#{name}: a step runs a file of ci/tests (#{step["run"].to_s.lines.grep(/ci\/tests/).inspect}), outside the three lists" if step["run"].to_s.include?("ci/tests")
    bad << "#{name}: a step calls ci/tier1-files.sh (#{step["run"].to_s.lines.grep(/tier1-files/).map(&:strip).inspect}), outside the three tier 1 jobs" if step["run"].to_s.include?("tier1-files")
  end
end
demo_steps = jobs.dig("demo-tier1", "steps") || []
demo_node = demo_steps.select { |step| step["uses"].to_s.start_with?("actions/setup-node@") }
bad << "demo-tier1: #{demo_node.length} actions/setup-node steps, not 1" unless demo_node.length == 1
demo_node.each { |step| bad << "demo-tier1: setup-node node-version is #{(step["with"] || {})["node-version"].inspect}" unless (step["with"] || {})["node-version"].to_s == "26.13.1" }
demo_loop = demo_steps.index { |step| step["run"].to_s.include?("ci/tier1-files.sh demo") }
demo_setup = demo_steps.index { |step| step["uses"].to_s.start_with?("actions/setup-node@") }
bad << "demo-tier1: Node is not set up before the test loop" unless demo_setup && demo_loop && demo_setup < demo_loop
bad << "demo-tier1: it installs packages (#{demo_steps.map { |step| step["run"].to_s }.grep(/\bnpm\b|\bnpx\b/).inspect}), which no demo test file needs" if demo_steps.any? { |step| step["run"].to_s =~ /\bnpm\b|\bnpx\b/ }
pull_line = "docker pull containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3"
# Each install job runs its own modes, in this order, after the image pull, and none of another job'"'"'s.
modes = { "install" => %w[--down --stack], "install-probes" => %w[--rules --adapter --marker --changes --screen --offline --on-time --dashboards --bi --repeat --decisions --log --settings --second], "install-refusals" => %w[--demo --stops --no-bash] }
superset_pull_line = "docker pull apache/superset:6.1.0@sha256:16b50bbef6648912a79e3293d418fefa743ce555d36c5af6b85d859119ed7f88"
all_modes = modes.values.flatten + %w[--ipm --tableau]
modes.each do |name, flags|
  run = runs.call(name)
  pull = run.index(pull_line)
  at = flags.map { |flag| run.index("ci/install-tier.sh --tree \"$TREE\" #{flag}") }
  bad << "#{name} job order: pull #{pull.inspect}, modes #{flags.zip(at).inspect}" unless pull && at.all? && ([pull] + at) == ([pull] + at).sort
  if %w[install install-probes].include?(name)
    superset_pull = run.index(superset_pull_line)
    bad << "#{name} job: the Superset image is not pulled before its first mode (pull #{superset_pull.inspect}, modes #{at.inspect})" unless superset_pull && at.all? && superset_pull < at.min
  end
  (all_modes - flags).each { |flag| bad << "the #{name} job runs #{flag}" if run =~ /install-tier\.sh --tree "\$TREE" #{Regexp.escape(flag)}(\s|\z)/ }
  steps = (jobs.dig(name, "steps") || [])
  bad << "the #{name} job does not install the packages with npm ci --ignore-scripts in web/" unless steps.any? { |step| step["run"].to_s.include?("npm ci --ignore-scripts") && step["working-directory"] == "web" }
  bad << "the #{name} job does not install Chromium" unless steps.any? { |step| step["run"].to_s.include?("npx playwright install --with-deps chromium") && step["working-directory"] == "web" }
end
node_jobs = %w[static tier2 tier3 release-tree install install-readme install-probes install-refusals]
node_jobs.each do |name|
  setup = (jobs.dig(name, "steps") || []).select { |step| step["uses"].to_s.start_with?("actions/setup-node@") }
  bad << "#{name}: #{setup.length} actions/setup-node steps, not 1" unless setup.length == 1
  setup.each do |step|
    bad << "#{name}: setup-node node-version is #{(step["with"] || {})["node-version"].inspect}" unless (step["with"] || {})["node-version"].to_s == "26.13.1"
    bad << "#{name}: setup-node does not cache npm on web/package-lock.json" unless (step["with"] || {})["cache"] == "npm" && (step["with"] || {})["cache-dependency-path"] == "web/package-lock.json"
  end
  steps = jobs.dig(name, "steps") || []
  bad << "#{name}: Node is set up after the first step that uses it" unless steps.index { |step| step["uses"].to_s.start_with?("actions/setup-node@") }.to_i < (steps.index { |step| step["run"].to_s =~ /ci\/(static-checks|release-tree|install-tier|mcp-tests)\.sh|ci\/tests|\bnpm\b|\bnpx\b/ } || 99)
end
# tier2: a full history, a decide step that reads the base of the pull request or the push, and every later step gated by it.
tier2_steps = jobs.dig("tier2", "steps") || []
checkout = tier2_steps.find { |step| step["uses"].to_s.start_with?("actions/checkout@") }
bad << "tier2: checkout has no fetch-depth 0" unless checkout && (checkout["with"] || {})["fetch-depth"] == 0
decide = tier2_steps.find { |step| step["id"] == "decide" }
bad << "tier2: no decide step that runs ci/instance-changed.sh" unless decide && decide["run"].to_s.include?("bash ci/instance-changed.sh \"$BASE\" \"$HEAD\"") && decide["run"].to_s.include?("GITHUB_OUTPUT")
bad << "tier2: the decide step reads #{(decide || {}).dig("env", "BASE").inspect}, not the pull request base, else the push base" unless decide && (decide["env"] || {})["BASE"] == "${{ github.event.pull_request.base.sha || github.event.before }}"
decide_at = tier2_steps.index { |step| step["id"] == "decide" }
gated = lambda { |step| step["if"] == "steps.decide.outputs.run == '"'"'true'"'"'" }
failure_gated = lambda { |step| step["if"] == "(failure() || cancelled()) && steps.decide.outputs.run == '"'"'true'"'"'" }
later = decide_at ? tier2_steps[(decide_at + 1)..-1] : []
# Every step after decide carries the decide gate, except the last (the log upload), which carries the failure gate.
bad << "tier2: a step after the decide step is not gated by its output: #{later[0...-1].reject(&gated).map { |step| step["name"] || step["uses"] }.inspect}" unless later[0...-1].all?(&gated) && !later.empty?
tier2_run = runs.call("tier2")
tier2_line = "bash ci/tier.sh 2 --part ${{ matrix.part }} 2>&1 | tee \"$RUNNER_TEMP/tier2.log\""
bad << "tier2 does not run #{tier2_line} under shell bash" unless tier2_steps.any? { |step| step["run"].to_s.strip == tier2_line && step["shell"] == "bash" && gated.call(step) }
tier2_pull = tier2_steps.index { |step| step["run"].to_s.include?(pull_line) }
tier2_tier = tier2_steps.index { |step| step["run"].to_s.strip == tier2_line }
upload = tier2_steps.last || {}
bad << "tier2: no last step that uploads tier2.log on failure: #{upload.inspect}" unless upload["uses"] == "actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9" && failure_gated.call(upload) && upload["with"] == { "name" => "tier2-log-${{ matrix.part }}", "path" => "${{ runner.temp }}/tier2.log", "if-no-files-found" => "warn", "retention-days" => 7 }
bad << "tier2: the image is not pulled before the tier (pull #{tier2_pull.inspect}, tier #{tier2_tier.inspect})" unless tier2_pull && tier2_tier && tier2_pull < tier2_tier
bad << "tier2: the screen'"'"'s packages are not installed with npm ci --ignore-scripts in web/" unless tier2_steps.any? { |step| step["run"].to_s.include?("npm ci --ignore-scripts") && step["working-directory"] == "web" }
# tier3: counts the tests first, and its setup and tier steps run only when the count is above 0.
tier3_steps = jobs.dig("tier3", "steps") || []
count = tier3_steps.find { |step| step["id"] == "count" }
bad << "tier3: no count step that runs bash ci/tier.sh 3 --list" unless count && count["run"].to_s.include?("bash ci/tier.sh 3 --list") && count["run"].to_s.include?("GITHUB_OUTPUT")
above = lambda { |step| step["if"] == "steps.count.outputs.count != '"'"'0'"'"'" }
tier3_line = "bash ci/tier.sh 3 2>&1 | tee \"$RUNNER_TEMP/tier3.log\""
tier3_run = tier3_steps.find { |step| step["run"].to_s.strip == tier3_line && step["shell"] == "bash" && above.call(step) }
bad << "tier3: no step that runs #{tier3_line} under shell bash only when the count is above 0" unless tier3_run
tier3_upload = tier3_steps.last || {}
bad << "tier3: no last step that uploads tier3.log on failure: #{tier3_upload.inspect}" unless tier3_upload["uses"] == "actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9" && tier3_upload["if"] == "(failure() || cancelled()) && steps.count.outputs.count != '"'"'0'"'"'" && tier3_upload["with"] == { "name" => "tier3-log", "path" => "${{ runner.temp }}/tier3.log", "if-no-files-found" => "warn", "retention-days" => 7 }
tier3_pull = tier3_steps.index { |step| step["run"].to_s.include?(pull_line) && above.call(step) }
tier3_tier = tier3_run && tier3_steps.index(tier3_run)
bad << "tier3: the image is not pulled before the tier (pull #{tier3_pull.inspect}, tier #{tier3_tier.inspect})" unless tier3_pull && tier3_tier && tier3_pull < tier3_tier
bad << "tier3: a setup step runs with no test (setup-node, npm ci, the pull)" unless tier3_steps.select { |step| step["uses"].to_s.start_with?("actions/setup-node@") || step["run"].to_s.include?("npm ci") || step["run"].to_s.include?(pull_line) }.all?(&above)
bad << "tier3: no step that prints the zero count" unless tier3_steps.any? { |step| step["if"] == "steps.count.outputs.count == '"'"'0'"'"'" && step["run"].to_s.include?("ci/tier.sh 3") }
ipm = runs.call("ipm-install")
ipm_pull = ipm.index(pull_line)
ipm_run = ipm.index("ci/install-tier.sh --tree \"$TREE\" --ipm")
bad << "ipm-install job order: pull #{ipm_pull.inspect}, tier #{ipm_run.inspect}" unless ipm_pull && ipm_run && ipm_pull < ipm_run
rt = runs.call("release-tree")
bad << "release-tree job does not assemble the tree" unless rt.include?("bash ci/release-tree.sh")
bad << "the assemble step of the release-tree job is not named as the one that builds the screen and runs the release check" unless (jobs.dig("release-tree", "steps") || []).any? { |step| step["run"].to_s.include?("bash ci/release-tree.sh") && step["name"].to_s =~ /release check/i }
unless bad.empty?
  puts bad.join("; ")
  exit 1
end
' "${1:-$root}" "$root"
}
check "workflow: triggers (no main, no pull request), read-only, SHA-pinned actions, no secret or model key, the eleven jobs, each install job's modes in order, the tier 2 gate, the tier 3 count, the MCP step, every test file run" workflow_check

# tier1_lists_check [root]: ci/tier1-files.sh of that tree against its ci/tests/: the static, demo and checks lists together are every
# ci/tests/*.test.sh file, and no file is in two (so every file runs in exactly one of the three jobs). Each list is sorted, the static one
# holds no demo-*.test.sh and not static-checks.test.sh, the demo one only demo files and the checks one only static-checks.test.sh; no
# argument or another one exits 2.
tier1_lists_check() {
  local r=${1:-$root} s d c all union twice rc bad=""
  s=$(bash "$r/ci/tier1-files.sh" static) || { echo "ci/tier1-files.sh static fails"; return 1; }
  d=$(bash "$r/ci/tier1-files.sh" demo) || { echo "ci/tier1-files.sh demo fails"; return 1; }
  c=$(bash "$r/ci/tier1-files.sh" checks) || { echo "ci/tier1-files.sh checks fails"; return 1; }
  all=$(cd "$r" && ls ci/tests/*.test.sh | LC_ALL=C sort)
  union=$(printf '%s\n%s\n%s\n' "$s" "$d" "$c" | LC_ALL=C sort)
  twice=$(printf '%s\n%s\n%s\n' "$s" "$d" "$c" | LC_ALL=C sort | uniq -d)
  if [ "$union" != "$all" ] || [ -n "$twice" ]; then
    bad="$bad; the three lists are not every ci/tests file, each once: dropped [$(comm -13 <(printf '%s\n' "$union" | LC_ALL=C sort -u) <(printf '%s\n' "$all") | tr '\n' ' ')] in two lists [$(printf '%s\n' "$twice" | tr '\n' ' ')]"
  fi
  [ -n "$s" ] || bad="$bad; the static list is empty"
  [ -n "$d" ] || bad="$bad; the demo list is empty"
  [ "$c" = ci/tests/static-checks.test.sh ] || bad="$bad; the checks list is not ci/tests/static-checks.test.sh alone: [$(printf '%s\n' "$c" | tr '\n' ' ')]"
  [ "$s" = "$(printf '%s\n' "$s" | LC_ALL=C sort)" ] || bad="$bad; the static list is not sorted"
  [ "$d" = "$(printf '%s\n' "$d" | LC_ALL=C sort)" ] || bad="$bad; the demo list is not sorted"
  printf '%s\n' "$s" | grep -q '^ci/tests/demo-' && bad="$bad; the static list holds a demo file"
  printf '%s\n' "$s" | grep -q '^ci/tests/static-checks\.test\.sh$' && bad="$bad; the static list holds the checks file"
  [ -z "$(printf '%s\n' "$d" | grep -v '^ci/tests/demo-.*\.test\.sh$')" ] || bad="$bad; the demo list holds another file"
  for rc in "" other "static extra" "checks extra"; do
    # shellcheck disable=SC2086
    bash "$r/ci/tier1-files.sh" $rc > /dev/null 2>&1
    [ $? -eq 2 ] || bad="$bad; ci/tier1-files.sh '$rc' does not exit 2"
  done
  if [ -n "$bad" ]; then
    echo "${bad#; }"
    return 1
  fi
}
check "tier 1 lists: ci/tier1-files.sh static, demo and checks together are every ci/tests/*.test.sh file, each in exactly one, sorted, and any other argument exits 2" tier1_lists_check

# decide_check [root]: runs the tier2 decide step's shell as the runner does (bash -eo pipefail) with a stub ci/instance-changed.sh that
# exits 0, 1 and 2. The step must succeed and write run=true, run=false and run=true: tier 2 is skipped only on "no instance code changed".
decide_check() {
  local wf=${1:-$root}/.github/workflows/ci.yml dir code want got
  dir=$(mktemp -d "$tmp/decide.XXXXXX")
  ruby -ryaml -e 'step = (YAML.load_file(ARGV[0]).dig("jobs", "tier2", "steps") || []).find { |s| s["id"] == "decide" }; abort "no decide step" unless step; print step["run"]' "$wf" > "$dir/decide.sh" || return 1
  mkdir -p "$dir/ci"
  for code in 0 1 2; do
    if [ "$code" = 1 ]; then want=false; else want=true; fi
    printf '#!/usr/bin/env bash\necho stub\nexit %s\n' "$code" > "$dir/ci/instance-changed.sh"
    : > "$dir/output-$code"
    if ! (cd "$dir" && BASE=base HEAD=head GITHUB_OUTPUT="$dir/output-$code" bash --noprofile --norc -eo pipefail decide.sh) > /dev/null 2>&1; then
      echo "decide step: the step failed when ci/instance-changed.sh exited $code"
      return 1
    fi
    got=$(cat "$dir/output-$code")
    [ "$got" = "run=$want" ] || { echo "decide step: exit $code of ci/instance-changed.sh wrote '$got', not run=$want"; return 1; }
  done
}
check "the tier2 decide step: exit 1 of ci/instance-changed.sh writes run=false, exit 0 and exit 2 write run=true" decide_check
swapped=$(mktemp -d "$tmp/decide-swap.XXXXXX")
mkdir -p "$swapped/.github/workflows"
sed -e 's/echo "run=false"/echo "run=SWAP"/' -e 's/echo "run=true"/echo "run=false"/' -e 's/echo "run=SWAP"/echo "run=true"/' "$root/.github/workflows/ci.yml" > "$swapped/.github/workflows/ci.yml"
if cmp -s "$root/.github/workflows/ci.yml" "$swapped/.github/workflows/ci.yml"; then
  fail "decide mutant: the swap changed nothing"
elif out=$(decide_check "$swapped" 2>&1); then
  fail "decide mutant: the decide step with run=true and run=false swapped still passes"
elif printf '%s\n' "$out" | grep -qF "exit 0 of ci/instance-changed.sh wrote 'run=false', not run=true"; then
  pass "decide mutant: run=true and run=false swapped: '$out'"
else
  fail "decide mutant: wanted the exit 0 case named: $out"
fi

# Mutants of the workflow: each copy must fail workflow_check with the text.
workflow_mutant() {
  local name=$1 expect=$2 dir out
  shift 2
  dir=$(mktemp -d "$tmp/workflow.XXXXXX")
  mkdir -p "$dir/.github/workflows"
  cp "$root/.github/workflows/ci.yml" "$dir/.github/workflows/ci.yml"
  if ! (cd "$dir" && python3 "$@") > "$tmp/workflow-edit.out" 2>&1; then
    fail "workflow mutant $name: the edit itself failed: $(cat "$tmp/workflow-edit.out")"
    return
  fi
  if out=$(workflow_check "$dir" 2>&1); then fail "workflow mutant $name: the check still passes"; elif printf '%s\n' "$out" | grep -qF "$expect"; then pass "workflow mutant $name: '$expect'"; else fail "workflow mutant $name: wanted '$expect': $out"; fi
}
cut_job() { # <job> <next job>: removes the job'"'"'s block from the workflow
  printf 'import re\np = ".github/workflows/ci.yml"\ns = open(p).read()\ni = s.index("\\n  %s:\\n")\nj = s.index("\\n  %s:\\n")\nopen(p, "w").write(s[:i] + s[j:])\n' "$1" "$2"
}
cut_job tier3 release-tree > "$tmp/cut-tier3.py"
workflow_mutant "no tier3 job" "\"tier2\", \"release-tree\"" "$tmp/cut-tier3.py"
cut_job install-refusals ipm-install > "$tmp/cut-refusals.py"
workflow_mutant "no install-refusals job" "\"install-probes\", \"ipm-install\"" "$tmp/cut-refusals.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "      - name: MCP server tests, every mcp/**/*.test.mjs\\n        run: bash ci/mcp-tests.sh\\n"\nassert old in s\nopen(p, "w").write(s.replace(old, ""))\n' > "$tmp/cut-mcp.py"
workflow_mutant "no MCP step in the static job" "the static job does not run the MCP tests" "$tmp/cut-mcp.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "          fetch-depth: 0\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, ""))\n' > "$tmp/cut-depth.py"
workflow_mutant "tier2 without the full history" "tier2: checkout has no fetch-depth 0" "$tmp/cut-depth.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "        if: steps.decide.outputs.run == '"'"'true'"'"'\\n        shell: bash\\n        run: bash ci/tier.sh 2"\nassert old in s\nopen(p, "w").write(s.replace(old, "        shell: bash\\n        run: bash ci/tier.sh 2"))\n' > "$tmp/cut-gate.py"
workflow_mutant "the tier 2 step not gated" "tier2: a step after the decide step is not gated" "$tmp/cut-gate.py"
cut_timeout() { # <job header> <from> <to>: changes the first timeout-minutes line after the job header, which occurs once
  printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nhead = "%s"\nassert s.count(head) == 1\ni = s.index(head)\nold = "    timeout-minutes: %s\\n"\nj = s.index(old, i)\nopen(p, "w").write(s[:j] + "    timeout-minutes: %s\\n" + s[j + len(old):])\n' "$1" "$2" "$3"
}
after_tree='\n    needs: release-tree\n    if: github.event_name != '"'"'pull_request'"'"'\n    runs-on: ubuntu-24.04\n'
cut_timeout "  install-refusals:$after_tree" 38 45 > "$tmp/cut-timeout.py"
workflow_mutant "an install job over the cap" "install-refusals timeout: 45" "$tmp/cut-timeout.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "    timeout-minutes: 45\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "    timeout-minutes: 15\\n"))\n' > "$tmp/cut-static-timeout.py"
workflow_mutant "the static job back at 15 minutes" "static timeout: 15" "$tmp/cut-static-timeout.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "    timeout-minutes: 40\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "    timeout-minutes: 35\\n"))\n' > "$tmp/cut-install-timeout.py"
workflow_mutant "the install job back at 35 minutes" "install timeout: 35" "$tmp/cut-install-timeout.py"
cut_timeout "  install-probes:$after_tree" 154 20 > "$tmp/cut-probes-timeout.py"
workflow_mutant "install-probes back at 20 minutes" "install-probes timeout: 20" "$tmp/cut-probes-timeout.py"
cut_timeout "  install-probes:$after_tree" 154 132 > "$tmp/cut-probes-132.py"
workflow_mutant "install-probes back at 132 minutes, the value before Story 33.4 re-based it" "install-probes timeout: 132" "$tmp/cut-probes-132.py"
cut_timeout "  install-probes:$after_tree" 154 140 > "$tmp/cut-probes-140.py"
workflow_mutant "install-probes at 140 minutes, without the terms of the --second case of Epic 21 and Epic 26's --log" "install-probes timeout: 140" "$tmp/cut-probes-140.py"
cut_timeout "  install-probes:$after_tree" 154 135 > "$tmp/cut-probes-135.py"
workflow_mutant "install-probes at 135 minutes, the rule alone, without the terms of DW-588, the --second case and Epic 26's --log" "install-probes timeout: 135" "$tmp/cut-probes-135.py"
cut_timeout "  install-probes:$after_tree" 154 145 > "$tmp/cut-probes-145.py"
workflow_mutant "install-probes at 145 minutes, the value before Epic 26's --log term" "install-probes timeout: 145" "$tmp/cut-probes-145.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "      - name: Pull the Superset image, outside the timed part\\n        run: docker pull apache/superset:6.1.0@sha256:16b50bbef6648912a79e3293d418fefa743ce555d36c5af6b85d859119ed7f88\\n"\nassert s.count(old) == 2\nopen(p, "w").write(s.replace(old, "", 1))\n' > "$tmp/cut-superset-pull.py"
workflow_mutant "the install job without the Superset image pull" "install job: the Superset image is not pulled before its first mode" "$tmp/cut-superset-pull.py"
cut_timeout "  tier3:" 157 136 > "$tmp/cut-tier3-136.py"
workflow_mutant "tier3 back at 136 minutes, the value before Story 33.4 re-based it" "tier3 timeout: 136" "$tmp/cut-tier3-136.py"
cut_timeout "  tier3:" 157 152 > "$tmp/cut-tier3-152.py"
workflow_mutant "tier3 at 152 minutes, the rule alone, without the term of Story 33.7" "tier3 timeout: 152" "$tmp/cut-tier3-152.py"
cut_timeout "  tier3:" 157 20 > "$tmp/cut-tier3-timeout.py"
workflow_mutant "tier3 back at 20 minutes" "tier3 timeout: 20" "$tmp/cut-tier3-timeout.py"
cut_timeout "  tier2:" 72 109 > "$tmp/cut-tier2-109.py"
workflow_mutant "tier2 back at 109 minutes, the whole tier on one runner" "tier2 timeout: 109" "$tmp/cut-tier2-109.py"
cut_timeout "  tier2:" 72 20 > "$tmp/cut-tier2-timeout.py"
workflow_mutant "tier2 back at 20 minutes" "tier2 timeout: 20" "$tmp/cut-tier2-timeout.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "        part: [1, 2]\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "        part: [1]\\n"))\n' > "$tmp/cut-tier2-part.py"
workflow_mutant "tier2 as a matrix without part 2" "tier2 strategy" "$tmp/cut-tier2-part.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "      fail-fast: false\\n      matrix:\\n        part: [1, 2]\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "      fail-fast: true\\n      matrix:\\n        part: [1, 2]\\n"))\n' > "$tmp/cut-tier2-failfast.py"
workflow_mutant "tier2 matrix that stops the other part at the first failure" "tier2 strategy" "$tmp/cut-tier2-failfast.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "tier.sh 2 --part ${{ matrix.part }} 2>&1"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "tier.sh 2 2>&1"))\n' > "$tmp/cut-tier2-run.py"
workflow_mutant "tier2 running the whole tier in each part" "tier2 does not run" "$tmp/cut-tier2-run.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "          name: tier2-log-${{ matrix.part }}\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "          name: tier2-log\\n"))\n' > "$tmp/cut-tier2-artifact.py"
workflow_mutant "tier2 parts that upload under one artifact name" "tier2: no last step that uploads tier2.log on failure" "$tmp/cut-tier2-artifact.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\ni = s.index("      - name: Upload the tier 2 log\\n")\nj = s.index("\\n  tier3:\\n")\nopen(p, "w").write(s[:i].rstrip("\\n") + "\\n" + s[j:])\n' > "$tmp/cut-tier2-upload.py"
workflow_mutant "tier2 with no upload on failure" "tier2: no last step that uploads tier2.log on failure" "$tmp/cut-tier2-upload.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\ni = s.index("      - name: Upload the tier 3 log\\n")\nj = s.index("\\n  release-tree:\\n")\nopen(p, "w").write(s[:i].rstrip("\\n") + "\\n" + s[j:])\n' > "$tmp/cut-tier3-upload.py"
workflow_mutant "tier3 with no upload on failure" "tier3: no last step that uploads tier3.log on failure" "$tmp/cut-tier3-upload.py"
cat > "$tmp/cut-tier3-shell.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "        shell: bash\n        run: bash ci/tier.sh 3 2>&1"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "        run: bash ci/tier.sh 3 2>&1"))
PYEOF
workflow_mutant "the tier 3 step without shell bash (no pipefail through tee)" "tier3: no step that runs" "$tmp/cut-tier3-shell.py"
cat > "$tmp/cut-tier3-gate.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "        if: (failure() || cancelled()) && steps.count.outputs.count != '0'\n"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "        if: failure() && steps.count.outputs.count != '0'\n"))
PYEOF
workflow_mutant "the tier 3 upload that skips a cancelled job (a timeout)" "tier3: no last step that uploads tier3.log on failure" "$tmp/cut-tier3-gate.py"
cat > "$tmp/cut-tier2-shell.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "        shell: bash\n        run: bash ci/tier.sh 2 --part"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "        run: bash ci/tier.sh 2 --part"))
PYEOF
workflow_mutant "the tier 2 step without shell bash (no pipefail through tee)" "tier2 does not run" "$tmp/cut-tier2-shell.py"
cat > "$tmp/cut-tier2-gate.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "        if: (failure() || cancelled()) && steps.decide.outputs.run == 'true'\n"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "        if: failure() && steps.decide.outputs.run == 'true'\n"))
PYEOF
workflow_mutant "the tier 2 upload that skips a cancelled job (a timeout)" "tier2: no last step that uploads tier2.log on failure" "$tmp/cut-tier2-gate.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "run: bash ci/install-tier.sh --tree \\"$TREE\\" --stops"\nassert old in s\nopen(p, "w").write(s.replace(old, "run: bash ci/install-tier.sh --tree \\"$TREE\\" --stack"))\n' > "$tmp/cut-stops.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "      - name: Pull the image, outside the timed part\\n        if: steps.decide.outputs.run == '"'"'true'"'"'\\n        run: docker pull containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3\\n"\nassert old in s\nopen(p, "w").write(s.replace(old, ""))\n' > "$tmp/cut-pull.py"
workflow_mutant "tier2 without the image pull" "tier2: the image is not pulled before the tier (pull nil" "$tmp/cut-pull.py"
cat > "$tmp/cut-tier2-pull-gate.py" <<'PYEOF2'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "      - name: Pull the image, outside the timed part\n        if: steps.decide.outputs.run == 'true'\n"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "      - name: Pull the image, outside the timed part\n        if: (failure() || cancelled()) && steps.decide.outputs.run == 'true'\n"))
PYEOF2
workflow_mutant "tier2 with the failure gate on a step before the upload (the image pull)" "tier2: a step after the decide step is not gated by its output: [\"Pull the image, outside the timed part\"]" "$tmp/cut-tier2-pull-gate.py"
workflow_mutant "a mode moved to another job" "the install-refusals job runs --stack" "$tmp/cut-stops.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "run: bash ci/install-tier.sh --tree \\"$TREE\\" --repeat"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "run: bash ci/install-tier.sh --tree \\"$TREE\\" --bi"))\n' > "$tmp/cut-repeat.py"
workflow_mutant "the repeat step run as another mode" "install-probes job order" "$tmp/cut-repeat.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "run: bash ci/install-tier.sh --tree \\"$TREE\\" --decisions"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "run: bash ci/install-tier.sh --tree \\"$TREE\\" --bi"))\n' > "$tmp/cut-decisions.py"
workflow_mutant "the decisions step run as another mode" "install-probes job order" "$tmp/cut-decisions.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "run: bash ci/install-tier.sh --tree \\"$TREE\\" --settings"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "run: bash ci/install-tier.sh --tree \\"$TREE\\" --bi"))\n' > "$tmp/cut-settings.py"
workflow_mutant "the settings step run as another mode" "install-probes job order" "$tmp/cut-settings.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "      - name: Settings, the shippable stock tile and the soft goods figure in Chromium, on fresh step 1 and 2a installs, the second with soft goods on\\n        run: bash ci/install-tier.sh --tree \\"$TREE\\" --settings\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, ""))\n' > "$tmp/drop-settings.py"
workflow_mutant "the settings step removed from install-probes" "install-probes job order" "$tmp/drop-settings.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "    branches: [\\"ci-check/**\\"]\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "    branches: [main]\\n"))\n' > "$tmp/cut-push.py"
workflow_mutant "push trigger without ci-check/**" "push triggers:" "$tmp/cut-push.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "    branches: [\\"ci-check/**\\"]\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "    branches: [main, \\"ci-check/**\\"]\\n"))\n' > "$tmp/add-main.py"
workflow_mutant "main put back in the push trigger" "push triggers:" "$tmp/add-main.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "  workflow_dispatch:\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "  pull_request:\\n    branches: [main]\\n  workflow_dispatch:\\n"))\n' > "$tmp/add-pr.py"
workflow_mutant "a pull_request trigger put back" "pull_request triggers:" "$tmp/add-pr.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nold = "    branches: [\\"ci-check/**\\"]\\n"\nassert s.count(old) == 1\nopen(p, "w").write(s.replace(old, "    branches: [\\"ci-check/**\\", \\"other/**\\"]\\n"))\n' > "$tmp/add-push.py"
workflow_mutant "push trigger with a third branch" "push triggers:" "$tmp/add-push.py"
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\nj = s.index("\\n\\n  install-refusals:")\nstep = "\\n      - name: The Tableau install\\n        run: bash ci/install-tier.sh --tree \\"$TREE\\" --tableau"\nopen(p, "w").write(s[:j] + step + s[j:])\n' > "$tmp/add-tableau.py"
workflow_mutant "the --tableau step put back in install-probes (DW-851)" "the install-probes job runs --tableau" "$tmp/add-tableau.py"
cut_timeout "  install-probes:$after_tree" 154 164 > "$tmp/cut-probes-164.py"
workflow_mutant "install-probes at 164 minutes, with the term of --tableau (DW-851)" "install-probes timeout: 164" "$tmp/cut-probes-164.py"

# Mutants of the lists: each copy of ci/tier1-files.sh, beside empty files of ci/tests/ names, must fail tier1_lists_check with the text.
lists_mutant() { # <name> <expected text> <old> <new>
  local name=$1 expect=$2 dir out
  dir=$(mktemp -d "$tmp/lists.XXXXXX")
  mkdir -p "$dir/ci/tests"
  for f in "$root"/ci/tests/*.test.sh; do : > "$dir/ci/tests/${f##*/}"; done
  cp "$root/ci/tier1-files.sh" "$dir/ci/tier1-files.sh"
  if ! python3 -I -c 'import sys; p = sys.argv[1]; s = open(p).read(); assert s.count(sys.argv[2]) == 1; open(p, "w").write(s.replace(sys.argv[2], sys.argv[3]))' "$dir/ci/tier1-files.sh" "$3" "$4"; then
    fail "lists mutant $name: the edit itself failed"
    return
  fi
  if out=$(tier1_lists_check "$dir" 2>&1); then fail "lists mutant $name: the check still passes"; elif printf '%s\n' "$out" | grep -qF "$expect"; then pass "lists mutant $name: '$expect'"; else fail "lists mutant $name: wanted '$expect': $out"; fi
}
lists_mutant "a file dropped from every list" "dropped [ci/tests/demo-presses.test.sh ]" '  name=${path##*/}
' '  name=${path##*/}
  [ "$name" = demo-presses.test.sh ] && continue
'
lists_mutant "a file in two lists" "in two lists [ci/tests/addendum.test.sh" '    *) [ "$kind" = static ] || continue ;;' '    *) ;;'
lists_mutant "a list that is not sorted" "the demo list is not sorted" 'LC_ALL=C sort' 'LC_ALL=C sort -r'
lists_mutant "a demo list that is empty" "the demo list is empty" '    demo-*) [ "$kind" = demo ] || continue ;;' '    demo-*) continue ;;'
lists_mutant "no third list" "ci/tier1-files.sh checks fails" '  static | demo | checks) kind=$1 ;;' '  static | demo) kind=$1 ;;'
lists_mutant "the checks file in the static list as well" "in two lists [ci/tests/static-checks.test.sh" '    static-checks.test.sh) [ "$kind" = checks ] || continue ;;' '    static-checks.test.sh) [ "$kind" = demo ] && continue ;;'
lists_mutant "the checks file left to the static list alone" "the checks list is not ci/tests/static-checks.test.sh alone" '    static-checks.test.sh) [ "$kind" = checks ] || continue ;;' '    static-checks.test.sh) [ "$kind" = static ] || continue ;;'
lists_mutant "a bad argument that exits 0" "does not exit 2" '    exit 2' '    exit 0'
cat > "$tmp/demo-list-off.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "files=$(bash ci/tier1-files.sh demo) && [ -n \"$files\" ] || exit 1"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "files=$(ls ci/tests/demo-*.test.sh)"))
PYEOF
workflow_mutant "the demo-tier1 job stops calling its list" "the demo-tier1 job does not run the files of ci/tier1-files.sh demo" "$tmp/demo-list-off.py"
cat > "$tmp/static-list-off.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "files=$(bash ci/tier1-files.sh static) && [ -n \"$files\" ] || exit 1"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "files=$(ls ci/tests/*.test.sh)"))
PYEOF
workflow_mutant "the static job stops calling its list" "the static job does not run the files of ci/tier1-files.sh static" "$tmp/static-list-off.py"
cat > "$tmp/static-calls-demo.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "files=$(bash ci/tier1-files.sh static) && [ -n \"$files\" ] || exit 1"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "files=$(bash ci/tier1-files.sh static; bash ci/tier1-files.sh demo) && [ -n \"$files\" ] || exit 1"))
PYEOF
workflow_mutant "the static job also runs the demo list" "the static job calls the demo list" "$tmp/static-calls-demo.py"
cat > "$tmp/other-step-runs.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
i = s.index("  release-tree:\n")
j = s.index("bash ci/release-tree.sh", i)
open(p, "w").write(s[:j] + "bash ci/tests/addendum.test.sh && " + s[j:])
PYEOF
workflow_mutant "a step of another job runs a test file" "a step runs a file of ci/tests" "$tmp/other-step-runs.py"
cut_job demo-tier1 static-checks > "$tmp/cut-demo.py"
workflow_mutant "no demo-tier1 job" "\"static\", \"static-checks\"" "$tmp/cut-demo.py"
cut_job static-checks tier2 > "$tmp/cut-checks.py"
workflow_mutant "no static-checks job, its test file run by nothing" "\"demo-tier1\", \"tier2\"" "$tmp/cut-checks.py"
cut_timeout "  static-checks:" 35 34 > "$tmp/cut-checks-34.py"
workflow_mutant "static-checks at 34 minutes, under the rule's 35" "static-checks timeout: 34" "$tmp/cut-checks-34.py"
cut_timeout "  static-checks:" 35 45 > "$tmp/cut-checks-45.py"
workflow_mutant "static-checks at 45 minutes, the static job's limit" "static-checks timeout: 45" "$tmp/cut-checks-45.py"
swap='import sys; p = ".github/workflows/ci.yml"; s = open(p).read(); assert s.count(sys.argv[1]) == 1; open(p, "w").write(s.replace(sys.argv[1], sys.argv[2]))'
workflow_mutant "the static comment with a basis over 40.5 minutes" "is over 40.5 min" -c "$swap" "The basis written is 31.6 min," "The basis written is 41.6 min,"
workflow_mutant "the static comment with another basis under 40.5 minutes" "static: its comment does not write the basis 31.6 min" -c "$swap" "The basis written is 31.6 min," "The basis written is 35.0 min,"
cut_timeout "  demo-tier1:" 49 45 > "$tmp/cut-demo-timeout.py"
workflow_mutant "demo-tier1 at 45 minutes, under the rule's 49" "demo-tier1 timeout: 45" "$tmp/cut-demo-timeout.py"
cat > "$tmp/demo-npm.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "      - name: Tier 1 shell tests, every ci/tests/demo-*.test.sh file\n"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "      - run: npm ci\n" + old))
PYEOF
workflow_mutant "demo-tier1 installing packages" "demo-tier1: it installs packages" "$tmp/demo-npm.py"
for job in static demo checks; do
  cat > "$tmp/$job-list-unguarded.py" <<PYEOF
p = ".github/workflows/ci.yml"
s = open(p).read()
old = 'files=\$(bash ci/tier1-files.sh $job) && [ -n "\$files" ] || exit 1'
assert s.count(old) == 1
open(p, "w").write(s.replace(old, 'files=\$(bash ci/tier1-files.sh $job)'))
PYEOF
done
workflow_mutant "the static job's loop with no stop on a failed or empty list" "the static job does not run the files of ci/tier1-files.sh static" "$tmp/static-list-unguarded.py"
workflow_mutant "the demo-tier1 job's loop with no stop on a failed or empty list" "the demo-tier1 job does not run the files of ci/tier1-files.sh demo" "$tmp/demo-list-unguarded.py"
workflow_mutant "the static-checks job's loop with no stop on a failed or empty list" "the static-checks job does not run the files of ci/tier1-files.sh checks" "$tmp/checks-list-unguarded.py"
cat > "$tmp/demo-no-node.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "      - uses: actions/setup-node@949feb2413d6458794dcd2491c4babbbce0c15c1 # v7.1.0\n        with:\n          node-version: 26.13.1\n      - name: Tier 1 shell tests, every ci/tests/demo-"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "      - name: Tier 1 shell tests, every ci/tests/demo-"))
PYEOF
workflow_mutant "demo-tier1 without Node" "demo-tier1: 0 actions/setup-node steps" "$tmp/demo-no-node.py"
cat > "$tmp/demo-node-version.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "          node-version: 26.13.1\n      - name: Tier 1 shell tests, every ci/tests/demo-"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "          node-version: 26.13.0\n      - name: Tier 1 shell tests, every ci/tests/demo-"))
PYEOF
workflow_mutant "demo-tier1 with another Node version" "demo-tier1: setup-node node-version is" "$tmp/demo-node-version.py"
cat > "$tmp/demo-second-loop.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "          exit \"$status\"\n\n  static-checks:\n"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "          exit \"$status\"\n      - run: for t in ci/tests/*.test.sh; do bash \"$t\"; done\n\n  static-checks:\n"))
PYEOF
workflow_mutant "demo-tier1 with a second step that loops over ci/tests" "demo-tier1: its run lines are not exactly the tier 1 loop" "$tmp/demo-second-loop.py"
cat > "$tmp/demo-no-exit.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
old = "          done\n          exit \"$status\"\n\n  static-checks:\n"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, "          done\n\n  static-checks:\n"))
PYEOF
workflow_mutant "demo-tier1 whose loop does not exit with its status" "demo-tier1: its run lines are not exactly the tier 1 loop" "$tmp/demo-no-exit.py"
cat > "$tmp/other-step-list.py" <<'PYEOF'
p = ".github/workflows/ci.yml"
s = open(p).read()
i = s.index("  release-tree:\n")
j = s.index("bash ci/release-tree.sh", i)
open(p, "w").write(s[:j] + "for t in $(bash ci/tier1-files.sh demo); do bash \"$t\"; done && " + s[j:])
PYEOF
workflow_mutant "a step of another job calls the demo list" "release-tree: a step calls ci/tier1-files.sh" "$tmp/other-step-list.py"
checks_loop='files=$(bash ci/tier1-files.sh checks) && [ -n "$files" ] || exit 1'
workflow_mutant "the static job also runs the checks list, so the file runs in two jobs" "the static job calls the checks list" -c "$swap" 'files=$(bash ci/tier1-files.sh static) && [ -n "$files" ] || exit 1' 'files=$(bash ci/tier1-files.sh static; bash ci/tier1-files.sh checks) && [ -n "$files" ] || exit 1'
workflow_mutant "the static-checks job also runs the demo list" "the static-checks job calls another list" -c "$swap" "$checks_loop" 'files=$(bash ci/tier1-files.sh checks; bash ci/tier1-files.sh demo) && [ -n "$files" ] || exit 1'
workflow_mutant "the static-checks job with a setup step" "static-checks: its steps are not a checkout and the loop, and nothing else" -c "$swap" $'      - name: Tier 1 shell tests, ci/tests/static-checks.test.sh\n' $'      - run: npm ci\n      - name: Tier 1 shell tests, ci/tests/static-checks.test.sh\n'
workflow_mutant "the demo-tier1 job also runs the checks list" "the demo-tier1 job calls the checks list" -c "$swap" 'files=$(bash ci/tier1-files.sh demo) && [ -n "$files" ] || exit 1' 'files=$(bash ci/tier1-files.sh demo; bash ci/tier1-files.sh checks) && [ -n "$files" ] || exit 1'
workflow_mutant "the static-checks job names its test file" "the static-checks job names a test file of its own" -c "$swap" "$checks_loop" $'files=$(bash ci/tier1-files.sh checks) && [ -n "$files" ] || exit 1\n          bash ci/tests/static-checks.test.sh'
workflow_mutant "the static-checks job gated off pull requests" "static-checks: has a job-level if" -c "$swap" $'  static-checks:\n    runs-on: ubuntu-24.04\n' $'  static-checks:\n    if: github.event_name != \'pull_request\'\n    runs-on: ubuntu-24.04\n'
workflow_mutant "static-checks whose loop does not exit with its status" "static-checks: its run lines are not exactly the tier 1 loop" -c "$swap" $'          done\n          exit "$status"\n\n  tier2:\n' $'          done\n\n  tier2:\n'
workflow_mutant "the static-checks job stops calling its list" "the static-checks job does not run the files of ci/tier1-files.sh checks" -c "$swap" "$checks_loop" 'files=$(ls ci/tests/static-checks.test.sh) && [ -n "$files" ] || exit 1'
workflow_mutant "static-checks with a second step that loops over ci/tests" "static-checks: its run lines are not exactly the tier 1 loop" -c "$swap" $'          done\n          exit "$status"\n\n  tier2:\n' $'          done\n          exit "$status"\n      - run: for t in ci/tests/*.test.sh; do bash "$t"; done\n\n  tier2:\n'
workflow_mutant "install-probes without needs: release-tree" "install-probes needs: \"install\"" -c "$swap" $'  install-probes:\n    needs: release-tree\n' $'  install-probes:\n    needs: install\n'

[ "$fails" -eq 0 ]
