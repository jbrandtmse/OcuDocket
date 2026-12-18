#!/usr/bin/env bash
# Tier 1, no daemon (Story 18.10): the files and facts of the Superset report on the demo, read as text and by behavior of the scripts
# that need no instance. Pins:
#   - the new files exist, parse, and have the modes of their kind;
#   - the proxy's Superset pass-list is exact: four handles after the viewer allow-list and before the final refuse, each to the service
#     superset:8088 alone through the gate's snippet, the page and the static files on GET and HEAD, the report's three reads on GET, and
#     chart data on POST; every pattern is case sensitive and anchored; no pattern is a prefix or a wildcard (no .* or .+ in a Superset
#     matcher); nothing but iris:52773 and superset:8088 is a reverse proxy target; no row of demo/release-paths.txt is a path the
#     pass-list passes; demo/check-exposure.sh holds a row for each door of the matrix and for the near misses of each pattern;
#   - the overlay: the Superset override has no port (`ports: !reset []`) and the network inside alone, and the file says so;
#   - demo/outside-check.py: `superset` is the last check, the flag --no-superset prints SKIP superset off, and the callers that run on a
#     stack without Superset pass the flag; the workflow does not;
#   - demo/units.sh and demo/capacity-test.py: the MEMORY line's three names, the INSTALL line, the masking words, the refusal, units-back,
#     install-hour and --superset;
#   - demo/deploy-host.sh: COMPOSE_PROFILES=bi, the three secrets made by gen_hex into the root .env, the install step's proxy start, and the
#     update steps' Superset tags, build and start; demo/deploy.sh refuses the Superset names; the example files name no value;
#   - DW-362: no private address of the platform's internal network (192.168.x.x or 172.16 to 31.x.x) in the addendum, the needle of
#     ci/tests/addendum.test.sh, spec-1-13-* and spec-8-3-*; the needle still reads the addendum's text; U-95: none in demo/ or the demo's
#     ci/tests files either (their fixtures are 10.0.0.x and 10.255.255.1);
#   - the addendum: the section for Story 18.10 after the Story 18.8 section, the rows E-241 to E-248, once each, in order, with their facts.
# Needs bash, python3 and git for the DW-362 scan. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

caddy=demo/caddy/Caddyfile
compose=demo/compose.yml
dh=demo/deploy-host.sh
addendum=_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md

# --- the files ---

parse_bad=""
for f in demo/tests/superset.test.sh ci/tests/demo-superset.test.sh ci/tests/demo-superset-files.test.sh ci/tests/demo-deploy-superset.test.sh demo/tests/browser/superset.spec.mjs; do
  [ -f "$f" ] || { parse_bad="$parse_bad $f(missing)"; continue; }
  case $f in
    *.sh) bash -n "$f" 2>/dev/null || parse_bad="$parse_bad $f" ;;
    *.mjs) if command -v node >/dev/null 2>&1; then node --check "$f" 2>/dev/null || parse_bad="$parse_bad $f"; fi ;;
  esac
done
if [ -z "$parse_bad" ]; then pass "the files of Story 18.10 exist and parse"; else fail "a file of Story 18.10 is missing or does not parse:$parse_bad"; fi
for f in demo/tests/superset.test.sh ci/tests/demo-superset.test.sh ci/tests/demo-superset-files.test.sh ci/tests/demo-deploy-superset.test.sh; do
  if [ -x "$f" ] && head -n 1 "$f" | grep -qx '#!/usr/bin/env bash'; then pass "$f is executable and starts with its shebang"; else fail "$f is not executable or has no shebang"; fi
done
for f in ci/tests/demo-superset-files.test.sh ci/tests/demo-superset.test.sh ci/tests/demo-deploy-superset.test.sh demo/tests/superset.test.sh demo/tests/browser/superset.spec.mjs ci/tests/demo-files.test.sh ci/tests/demo-capacity-test.test.sh ci/tests/demo-outside-check.test.sh; do
  if [ "$(wc -l < "$f" | tr -d ' ')" -le 1000 ]; then pass "$f has 1000 lines or fewer"; else fail "$f has more than 1000 lines"; fi
done
words_hit=$(for f in demo/tests/superset.test.sh ci/tests/demo-superset.test.sh ci/tests/demo-deploy-superset.test.sh demo/tests/browser/superset.spec.mjs; do grep -niE 'blocked|weak|vulnerab|exploit|attack' "$f" | sed "s|^|$f:|"; done | head -n 3)
if [ -z "$words_hit" ]; then pass "no new file holds blocked, weak, vulnerab, exploit or attack"; else fail "a new file holds a word the project keeps out of public text: $words_hit"; fi

# --- the proxy's pass-list ---

code=$(grep -vE '^[[:space:]]*#' "$caddy")
if [ "$(printf '%s\n' "$code" | grep -c 'reverse_proxy superset:8088')" = 1 ] && [ "$(printf '%s\n' "$code" | grep -cE '^[[:space:]]*import supersetupstream$')" = 4 ]; then pass "superset:8088 is named once, in a snippet, and four handles import it"; else fail "the Superset upstream snippet or its four imports"; fi
targets=$(printf '%s\n' "$code" | grep -oE 'reverse_proxy [^ {]+' | sort -u | tr '\n' ' ')
if [ "$targets" = "reverse_proxy iris:52773 reverse_proxy superset:8088 " ]; then pass "the only reverse proxy targets are iris:52773 and superset:8088"; else fail "reverse proxy targets: $targets"; fi
for m in supersetpage supersetstatic supersetread supersetdata; do
  if [ "$(printf '%s\n' "$code" | grep -cE "^[[:space:]]*path_regexp $m \\^.*\\\$\$")" = 1 ] && [ "$(printf '%s\n' "$code" | grep -cE "^[[:space:]]*handle @$m \\{")" = 1 ]; then pass "the matcher $m is one anchored path_regexp with one handle"; else fail "the matcher $m"; fi
done
if ! printf '%s\n' "$code" | grep -E '^[[:space:]]*path_regexp supersetpage|^[[:space:]]*path_regexp supersetstatic|^[[:space:]]*path_regexp supersetread|^[[:space:]]*path_regexp supersetdata' | grep -qE '\.\*|\.\+|\.\{'; then pass "no Superset pattern holds .* or .+"; else fail "a Superset pattern is a wildcard"; fi
if ! printf '%s\n' "$code" | grep -E '^[[:space:]]*path (/static|/api|/superset)' | grep -q .; then pass "no Superset matcher uses the case-blind path matcher"; else fail "a Superset matcher uses path"; fi
meth() { printf '%s\n' "$code" | awk -v m="@$1" '$1 == m && $2 == "{" { on = 1; next } on && /method/ { print; exit }' | sed -E 's/^[[:space:]]+//'; }
if [ "$(meth supersetpage)" = "method GET HEAD" ] && [ "$(meth supersetstatic)" = "method GET HEAD" ] && [ "$(meth supersetread)" = "method GET" ] && [ "$(meth supersetdata)" = "method POST" ]; then pass "the page and the static files take GET and HEAD, the three reads GET, chart data POST"; else fail "the methods of the Superset matchers"; fi
if printf '%s\n' "$code" | grep -qxE '^[[:space:]]*path_regexp supersetpage \^/superset/dashboard/late-shipments/\$$' && printf '%s\n' "$code" | grep -qF 'path_regexp supersetread ^/api/v1/dashboard/late-shipments(/(charts|datasets))?$' && printf '%s\n' "$code" | grep -qF 'path_regexp supersetdata ^/api/v1/chart/data$'; then pass "the page, the reads and chart data are named by their exact paths"; else fail "an exact Superset path"; fi
static=$(printf '%s\n' "$code" | sed -n 's/^[[:space:]]*path_regexp supersetstatic //p')
if printf '%s' "$static" | grep -qE '^\^\(/static/[^|]+(\|/static/[^|]+)+\)\$$' && printf '%s' "$static" | grep -qF '/static/assets/images/superset-logo-horiz\.png' && printf '%s' "$static" | grep -qF '/static/appbuilder/css/flags/flags16\.css' && ! printf '%s' "$static" | grep -qE '\[\^|\[a-z\]|\[A-Za-z0-9|\\[wWsSdD]|\)[*+?]|\][*+?]|\{[0-9]+,' && [ "$(printf '%s' "$static" | grep -oE '\[0-9a-f\]\{20\}' | wc -l | tr -d ' ')" -ge 20 ]; then pass "DW-394: the static pattern is one list of anchored alternatives of full /static/ paths, with [0-9a-f]{20} the only class and no open class or quantifier"; else fail "the static pattern: $static"; fi
a=$(grep -n 'handle @viewerimage' "$caddy" | head -n 1 | cut -d: -f1)
b=$(grep -n 'handle @supersetpage' "$caddy" | head -n 1 | cut -d: -f1)
c=$(grep -n 'handle @supersetdata' "$caddy" | head -n 1 | cut -d: -f1)
d=$(awk '/^\thandle \{$/ { last = NR } END { print last }' "$caddy")
if [ -n "$a" ] && [ -n "$b" ] && [ -n "$c" ] && [ -n "$d" ] && [ "$a" -lt "$b" ] && [ "$c" -lt "$d" ] && sed -n "$((d + 1)),$((d + 2))p" "$caddy" | grep -q 'import refuse'; then pass "the Superset handles sit after the viewer allow-list and before the final refuse"; else fail "the order of the handles ($a $b $c $d)"; fi
if [ "$(printf '%s\n' "$code" | awk '/^\thandle @superset(page|static|read|data) \{$/ { on = 1; n = 0 } on { n++ } on && n == 2 && /import pass \{/ { ok++ } END { print ok + 0 }')" = 4 ]; then pass "each Superset handle imports the gate's snippet (pass)"; else fail "a Superset handle does not import pass"; fi
if ! grep -qE 'viewerupstream' <(printf '%s\n' "$code" | awk '/^\thandle @superset/ { on = 1 } on { print } on && /^\t}$/ { on = 0 }'); then pass "no Superset handle reuses the viewer's upstream"; else fail "a Superset handle reuses the viewer's upstream"; fi
if grep -qF 'bare' "$caddy" && grep -qE 'dial failure or a 5xx pass through bare: no proxy page' "$caddy"; then pass "the Caddyfile says a Superset dial failure or 5xx passes through bare"; else fail "the Caddyfile's header lacks the Superset line"; fi

# the rows of the exposure check and of the release paths
rows=$(awk '/^paths=\$\(cat <<.LIST.$/ { on = 1; next } /^LIST$/ { on = 0 } on && NF' demo/check-exposure.sh)
need=0
for want in 'GET /login/' 'POST /login/' 'POST /api/v1/security/login' 'GET /sqllab/' 'GET /explore/' 'GET /api/v1/dashboard/' 'GET /api/v1/chart/' 'GET /api/v1/database/' 'GET /api/v1/dataset/' 'GET /superset/dashboard/1/' 'GET /api/v1/dashboard/1' \
  'GET /api/v1/dashboard/export/?q=!(1)' 'POST /api/v1/dashboard/import/' 'GET /users/list/' 'GET /health' 'POST /api/v1/sqllab/execute/' 'GET /superset/welcome/' 'GET /api/v1/dashboard/late-shipments/' 'GET /api/v1/dashboard/late-shipments/charts/' \
  'POST /api/v1/chart/data/' 'PUT /api/v1/chart/data' 'GET /api/v1/chart/data' 'HEAD /api/v1/dashboard/late-shipments' 'POST /superset/dashboard/late-shipments/' 'GET /superset/dashboard/late-shipments' 'GET /superset/dashboard/Late-Shipments/' \
  'GET /static/assets/0123456789abcdef0123.js' 'GET /static/assets/0123456789abcdef012.chunk.js' 'GET /static/assets/0123456789abcdef01234.chunk.js' 'GET /static/assets/0123456789abcdef0123.woff' 'GET /static/assets/spa.0123456789abcdef0123.entry.css' \
  'GET /static/appbuilder/css/flags/flags32.css' 'GET /static/assets/images/favicon.png' 'POST /static/assets/0123456789abcdef0123.chunk.js'; do
  printf '%s\n' "$rows" | grep -qxF -- "$want" || { need=1; echo "missing row: $want"; }
done
if [ "$need" = 0 ]; then pass "check-exposure.sh asks the doors of the matrix and the near misses of each pass-list pattern in its three states"; else fail "check-exposure.sh lacks rows"; fi
if python3 -I - "$caddy" demo/release-paths.txt <<'PY'
import re, sys
text = open(sys.argv[1]).read()
patterns = [m.group(1) for m in re.finditer(r"path_regexp superset(?:page|static|read|data) (\S+)", text)]
assert len(patterns) == 4, patterns
for line in open(sys.argv[2]):
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    method, path = line.split(" ", 1)
    path = path.split("?")[0]
    if any(re.search(p, path) for p in patterns):
        print("a release path is passed: " + line)
        sys.exit(1)
PY
then pass "no row of demo/release-paths.txt is a path the Superset pass-list passes"; else fail "a row of demo/release-paths.txt is passed"; fi

# --- the owner's conditions (U-105): the same limits as the other public reads, the exact refused areas, the password ---

# condition 4: the Superset upstream has the instance's 90 s timeouts, the chart-data call is cut at a body cap, and no rate limit exists
if printf '%s\n' "$code" | awk '/^\(supersetupstream\) \{$/ { on = 1 } on { print } on && /^\}$/ { on = 0 }' | grep -qxE '^[[:space:]]*reverse_proxy superset:8088 \{$' \
  && [ "$(printf '%s\n' "$code" | awk '/^\(supersetupstream\) \{$/ { on = 1 } on { print } on && /^\}$/ { on = 0 }' | grep -cE '^[[:space:]]*(response_header_timeout|read_timeout) 90s$')" = 2 ]; then pass "condition 4: the Superset upstream snippet sets response_header_timeout 90s and read_timeout 90s, as the instance's passes do"; else fail "condition 4: the Superset upstream's timeouts"; fi
data_block=$(printf '%s\n' "$code" | awk '/^\thandle @supersetdata \{$/ { on = 1 } on { print } on && /^\t\}$/ { on = 0 }')
if [ "$(printf '%s\n' "$code" | grep -cE '^[[:space:]]*request_body \{$')" = 3 ] && printf '%s\n' "$data_block" | grep -qE '^[[:space:]]*request_body \{$' && printf '%s\n' "$data_block" | grep -qE '^[[:space:]]*max_size [0-9]+KiB$' && [ "$(printf '%s\n' "$code" | grep -cE '^[[:space:]]*max_size ')" = 3 ]; then pass "condition 4: the chart-data handle cuts the request body at a max_size (the API and the broker have their own: demo-burndown-files.test.sh)"; else fail "condition 4: the chart-data handle's body cap"; fi
cap_kib=$(printf '%s\n' "$data_block" | sed -n 's/^[[:space:]]*max_size \([0-9]*\)KiB$/\1/p')
if [ -n "$cap_kib" ] && [ "$cap_kib" -ge 16 ] && [ "$cap_kib" -le 256 ]; then pass "condition 4: the body cap is $cap_kib KiB, between 16 and 256"; else fail "condition 4: the body cap is '$cap_kib' KiB"; fi
if ! printf '%s\n' "$code" | grep -qiE 'rate_limit|ratelimit|limit_req' && grep -qF 'sets no per-client rate limit on any public read' "$caddy"; then pass "condition 4: the Caddyfile has no rate limit and says so"; else fail "condition 4: a rate limit in the Caddyfile or the missing sentence"; fi
if grep -qE 'MEMORY iris_mib=.* superset_mib=' demo/units.sh && grep -qF 'superset_mib_peak' demo/capacity-test.py; then pass "condition 4: the MEMORY line and the capacity result hold Superset's memory"; else fail "condition 4: Superset's memory in units.sh or capacity-test.py"; fi

# condition 1 and 3: the refused areas are rows of the exposure check, doors of the outside check and requests of the refusals part
doors=$(python3 -I - demo/outside-check.py <<'PY'
import ast, sys
tree = ast.parse(open(sys.argv[1]).read())
for node in tree.body:
    if isinstance(node, ast.Assign) and any(getattr(t, "id", "") == "SUPERSET_DOORS" for t in node.targets):
        for method, path, name in ast.literal_eval(node.value):
            print(method, path, name)
PY
)
areas=$(awk '/<<.AREAS.$/ { on = 1; next } /^AREAS$/ { on = 0 } on && NF' demo/tests/superset.test.sh)
if [ -n "$doors" ] && [ "$doors" = "$areas" ]; then pass "condition 3: the refused areas of the outside check and of superset.test.sh refusals are one list ($(printf '%s\n' "$doors" | wc -l | tr -d ' ') areas, same order)"; else fail "condition 3: the outside check's doors and the refusals part's areas differ"; fi
missing=""
for want in 'GET /login/ ' 'POST /api/v1/security/login ' 'GET /users/list/ ' 'GET /roles/list/ ' 'GET /sqllab/ ' 'POST /api/v1/sqllab/execute/ ' 'GET /explore/ ' 'GET /tablemodelview/list/ ' 'POST /api/v1/dataset/ ' 'PUT /api/v1/chart/1 ' 'DELETE /api/v1/chart/1 '; do
  printf '%s\n' "$doors" | grep -qF -- "$want" || missing="$missing [$want]"
done
if [ -z "$missing" ]; then pass "conditions 1 and 3: sign-in, the user and role screens, SQL Lab, the chart and dataset editors, a dataset create, a chart update and a chart delete are doors"; else fail "doors missing:$missing"; fi
need=0
while read -r method path aname; do
  [ -n "$method" ] || continue
  # chart-other asks a passed path with a body that is not the report's: it has no row of its own in the path list
  [ "$aname" = chart-other ] && continue
  printf '%s\n' "$rows" | grep -qxF -- "$method $path" || { need=1; echo "no exposure row for the door: $method $path"; }
done <<EOT
$doors
EOT
for want in 'GET /users/add/' 'GET /roles/add/' 'GET /chart/add' 'GET /chart/edit/1' 'GET /tablemodelview/edit/1' 'POST /api/v1/chart/' 'PUT /api/v1/chart/1' 'DELETE /api/v1/chart/1' 'POST /api/v1/dataset/' 'PUT /api/v1/dataset/1' 'DELETE /api/v1/dataset/1' 'POST /api/v1/dashboard/' 'PUT /api/v1/dashboard/1' 'DELETE /api/v1/dashboard/1' 'POST /api/v1/database/' 'PUT /api/v1/database/1' 'DELETE /api/v1/database/1' 'POST /api/v1/sqllab/execute' \
  'GET /users/userinfo/' 'GET /tablemodelview/add/' 'GET /dashboard/add' 'GET /api/v1/sqllab/results/' 'GET /api/v1/security/users/' 'POST /api/v1/chart/import/' 'GET /api/v1/chart/export/' 'POST /api/v1/dataset/import/' 'GET /api/v1/dataset/export/' 'GET /api/v1/database/export/'; do
  printf '%s\n' "$rows" | grep -qxF -- "$want" || { need=1; echo "missing row: $want"; }
done
if [ "$need" = 0 ]; then pass "condition 1: every door of the outside check, and the editors' and the write calls' 404 rows, are rows of check-exposure.sh"; else fail "condition 1: rows of check-exposure.sh"; fi
if ! printf '%s\n' "$doors" | awk '{ print $1 }' | sort -u | grep -qvxE 'GET|POST|PUT|DELETE' && [ "$(printf '%s\n' "$doors" | awk '{ print $1 }' | sort -u | wc -l | tr -d ' ')" = 4 ]; then pass "condition 3: the doors use GET, POST, PUT and DELETE"; else fail "condition 3: the doors' methods"; fi

# condition 2: no committed file names a Superset secret with a value, the image build takes no secret and copies no .env, and the
# refusals part compares the admin password from a file and never prints it
shape=$(git grep -nE '(SUPERSET_ADMIN_PASSWORD|SUPERSET_SECRET_KEY|OCUDOCKET_BI_PASSWORD)[=:] *["'"'"']?[A-Za-z0-9+/]{24,}' -- . ':(exclude)ci/tests' ':(exclude)_bmad-output' | cut -c1-120)
if [ -z "$shape" ]; then pass "condition 2: no committed file gives a Superset secret a long value"; else fail "condition 2: $shape"; fi
if ! awk '{ if (sub(/\\$/, "")) { printf "%s ", $0 } else print }' superset/Dockerfile | grep -qiE '^[[:space:]]*(ENV|ARG|RUN)[[:space:]].*(PASSWORD|SECRET|KEY)' && ! grep -qiE '(COPY|ADD)[[:space:]].*\.env' superset/Dockerfile && grep -qE '^    build: superset$' docker-compose.yml; then pass "condition 2: the Superset image build takes no secret as ENV or ARG and copies no .env; its context is superset/"; else fail "condition 2: the Superset Dockerfile or its build context"; fi
if grep -qF 'git -C "$root" grep -qa -F -f "$pwfile"' demo/tests/superset.test.sh && grep -qF 'docker export "$fs_cid" 2>/dev/null | python3 -I -c' demo/tests/superset.test.sh && grep -qF 'docker history --no-trunc' demo/tests/superset.test.sh && ! grep -nE '(cat|echo|printf)[^|#]*(pwfile|SUPERSET_ADMIN_PASSWORD)|<"?\$pwfile|\$\(<' demo/tests/superset.test.sh | grep -q .; then pass "condition 2: the report part compares the admin password from a file against the tracked files, the image's configuration, history and files, and never prints it"; else fail "condition 2: the password test"; fi

# --- the overlay ---

block=$(awk '/^  superset:$/ { on = 1; next } /^  [a-z]/ { on = 0 } on' "$compose")
if printf '%s\n' "$block" | grep -qxF '    ports: !reset []' && [ "$(printf '%s\n' "$block" | grep -cE '^      - ')" = 1 ] && printf '%s\n' "$block" | grep -qxF '      - inside' && ! printf '%s\n' "$block" | grep -qE 'outside|egress|profiles|build'; then pass "the overlay's Superset override has no port, the network inside alone and no other key"; else fail "the overlay's Superset override: $block"; fi
if grep -qE '^#.*Superset' "$compose" && grep -qF 'no way out' "$compose"; then pass "the overlay's header says Superset is on inside only"; else fail "the overlay's header does not say it"; fi

# --- the outside check ---

oc=demo/outside-check.py
if grep -qE '^CHECKS = \(.*"weather", "task-checks", "decisions", "reading", "superset"\)$' "$oc" && grep -qF -- '--no-superset' "$oc" && grep -qF 'report.put("superset", "SKIP", "off")' "$oc" && python3 -I -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$oc"; then pass "outside-check.py: superset is the last check and --no-superset prints SKIP superset off"; else fail "outside-check.py's superset check"; fi
if grep -qF -- '--no-superset' demo/tests/host-check.test.sh && grep -qF -- '--no-superset' demo/tests/capacity.test.sh && grep -qF -- '--no-superset' demo/tests/proxy.test.sh && ! grep -qF -- '--no-superset' .github/workflows/demo-check.yml demo/deploy.sh demo/deploy-host.sh demo/release-test.py; then pass "the stacks without Superset pass --no-superset, and the workflow and the deploy never do"; else fail "where --no-superset is passed"; fi

# --- the license tools ---

if grep -qF 'MEMORY iris_mib=${m:-unknown} superset_mib=${ss:-none} host_available_mib=${av:-unknown}' demo/units.sh && grep -qF 'INSTALL hour=${hour:-none} now=${now:-unknown} window=$install_window' demo/units.sh && grep -qF 'FAIL units inside the daily install hour' demo/units.sh && grep -qF 'MemAvailable' demo/units.sh && grep -qF '<loopback>' demo/units.sh && grep -qF '<address>' demo/units.sh; then pass "demo/units.sh prints the MEMORY and INSTALL lines, masks addresses and refuses a hold in the window"; else fail "demo/units.sh's lines"; fi
if grep -qF 'def mask_addresses' demo/capacity-test.py && grep -qF 'install-hour' demo/capacity-test.py && grep -qF 'units-back' demo/capacity-test.py && grep -qF '"--superset": int' demo/capacity-test.py && grep -qF 'superset_mib_peak' demo/capacity-test.py && grep -qF 'host_available_min_mib' demo/capacity-test.py; then pass "demo/capacity-test.py masks addresses, has install-hour and units-back, and takes --superset"; else fail "demo/capacity-test.py's words"; fi
if [ "$(grep -c 'host-check' demo/units.sh | tr -d ' ')" = 1 ]; then pass "demo/units.sh names demo/host-check.sh once, in a comment, and calls nothing of it"; else fail "units.sh names host-check.sh more than once"; fi

# --- the deploy ---

dh_code=$(grep -vE '^[[:space:]]*#' "$dh")
if printf '%s\n' "$dh_code" | grep -qF 'env_set "$env_root" COMPOSE_PROFILES bi' && ! printf '%s\n' "$dh_code" | grep -qF 'COMPOSE_PROFILES ""' && printf '%s\n' "$dh_code" | grep -qF 'for name in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do' && printf '%s\n' "$dh_code" | grep -qF 'value=$(gen_hex)'; then pass "configure sets COMPOSE_PROFILES bi and makes the three secrets with gen_hex"; else fail "configure's profile and secrets"; fi
if printf '%s\n' "$dh_code" | grep -qF 'od -An -N32 -tx1 /dev/urandom'; then pass "gen_hex reads 32 bytes of /dev/urandom as hexadecimal, as install.sh does"; else fail "gen_hex"; fi
if [ "$(printf '%s\n' "$dh_code" | grep -c 'docker compose up -d caddy gateway superset')" = 2 ] && printf '%s\n' "$dh_code" | grep -qF 'docker compose build iris superset' && printf '%s\n' "$dh_code" | grep -qF 'tag_superset=${project}-superset-before-update'; then pass "update and update-end bring up caddy, gateway and superset; update-build builds iris and superset; Superset's image has its own tag"; else fail "the update steps' Superset words"; fi
if printf '%s\n' "$dh_code" | grep -qF 'docker tag "$tag_superset" "${project}-superset"' && printf '%s\n' "$dh_code" | grep -qF 'docker tag "$simg" "$tag_superset"'; then pass "the update tags Superset's image and tags it back on a fall-back"; else fail "the Superset tag and tag-back"; fi
if grep -qE 'DEMO_GATE\* \| OCUDOCKET_PASSWORD \| SUPERSET_\* \| OCUDOCKET_BI_PASSWORD\)' demo/deploy.sh && ! grep -nE '^(local_names|sent_names)=.*(SUPERSET|BI_PASSWORD)' demo/deploy.sh | grep -q .; then pass "deploy.sh refuses the Superset names and sends none"; else fail "deploy.sh's names"; fi
if ! grep -qE '^(SUPERSET_[A-Z_]*|OCUDOCKET_BI_PASSWORD)=.+' demo/.env.example demo/deploy.conf.example; then pass "the example files hold no Superset value"; else fail "an example file holds a Superset value"; fi

# --- DW-362 ---

scan=$(git grep -nE '192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.' -- "$addendum" ci/tests/addendum.test.sh _bmad-output/implementation-artifacts/spec-1-13-*.md _bmad-output/implementation-artifacts/spec-8-3-*.md | cut -c1-120)
if [ -z "$scan" ]; then pass "DW-362: no private address of the internal network in the addendum, its test, spec-1-13 and spec-8-3"; else fail "DW-362: $scan"; fi
if grep -qF '"`ocdcontrol@<address>`"' ci/tests/addendum.test.sh && grep -E '^\| E-122 \| ' "$addendum" | grep -qF '`ocdcontrol@<address>`'; then pass "DW-362: the needle of ci/tests/addendum.test.sh and E-122 agree on ocdcontrol@<address>"; else fail "DW-362: the needle and E-122 differ"; fi
if grep -q '10\.0\.0\.' ci/tests/demo-capacity-test.test.sh && grep -q '10\.255\.255\.1' demo/tests/proxy.test.sh; then pass "DW-362: the invented fixtures (10.0.0.x, 10.255.255.1) are kept"; else fail "DW-362: a fixture was changed"; fi
scan=$(git grep -nE '192\.168\.[0-9]+\.[0-9]+|172\.(1[6-9]|2[0-9]|3[01])\.[0-9]+\.[0-9]+' -- demo 'ci/tests/demo-*' | cut -c1-120)
if [ -z "$scan" ]; then pass "U-95: no 192.168 or 172.16 to 31 address in demo/ or the demo's tests (their fixtures are 10.0.0.x)"; else fail "U-95: $scan"; fi

# --- the addendum's rows of Story 18.10 ---

if grep -qE '^### Superset on the demo \(Story 18\.10, 2026-12-[0-9]{2}\)$' "$addendum"; then pass "the addendum has the section for Story 18.10"; else fail "the addendum lacks the section for Story 18.10"; fi
s18=$(grep -nE '^### The demo.s capacity and license \(Story 18\.8' "$addendum" | cut -d: -f1)
s10=$(grep -nE '^### Superset on the demo \(Story 18\.10' "$addendum" | cut -d: -f1)
n3=$(grep -n '^## 3\. Not tested' "$addendum" | cut -d: -f1)
if [ -n "$s18" ] && [ -n "$s10" ] && [ -n "$n3" ] && [ "$s18" -lt "$s10" ] && [ "$s10" -lt "$n3" ]; then pass "the section follows the Story 18.8 section and ends before section 3"; else fail "the section's place ($s18 $s10 $n3)"; fi
ids=$(grep -E '^\| E-[0-9]+ \| ' "$addendum" | sed 's/ |.*//; s/^| //' | tr '\n' ' ')
case $ids in *"E-240 E-241 E-242 E-243 E-244 E-245 E-246 E-247 E-248 "*) ok_ids=1 ;; *) ok_ids=0 ;; esac
[ "$(grep -cE '^\| E-24[1-8] \| ' "$addendum" | tr -d ' ')" = 8 ] || ok_ids=0
if [ "$ok_ids" = 1 ]; then pass "the rows E-241 to E-248 follow E-240, once each and in order"; else fail "the rows of the addendum are: $ids"; fi
row10() { grep -E "^\| $1 \| " "$addendum"; }
for spec in "E-241|/superset/dashboard/late-shipments/|/api/v1/chart/data|POST /superset/log/|flags16.css|20 hexadecimal|AD-24|usage counter" \
  "E-242|404|refused|three states|403|csv|xlsx|check-exposure.sh|PASS superset|147 Superset rows|1,932 probes|17 refused areas|64 KiB|413|3,564 bytes" \
  "E-243|DW-185|DW-190|DW-290|docker compose port|inside|OCUDOCKET_BI_PASSWORD|Listed()|SELECT|AUTH_ROLE_PUBLIC|no tracked file|running container's environment" \
  "E-244|superset_mib|host_available_mib=unknown|iris_mib|visitors --superset 4|pending the lead's smoke" \
  "E-245|ci/stack.sh restore|9 s|superset_restarted=no" \
  "E-246|DW-319|COMPOSE_PROFILES=bi|first deploy|update|pending the lead's smoke" \
  "E-247|DW-354|install-hour|units-back|<loopback>|<address>" \
  "E-248|pending the lead's smoke|outside-check.py|units.sh"; do
  rid=${spec%%|*}
  rest=${spec#*|}
  row=$(row10 "$rid")
  while [ -n "$rest" ]; do
    fact=${rest%%|*}
    if [ "$rest" = "$fact" ]; then rest=""; else rest=${rest#*|}; fi
    if printf '%s\n' "$row" | grep -qF -- "$fact"; then pass "$rid holds: $fact"; else fail "$rid lacks: $fact"; fi
  done
  if printf '%s\n' "$row" | grep -qF 'Story 18.10'; then pass "$rid names Story 18.10"; else fail "$rid does not name Story 18.10"; fi
done
found=$(sed -n "${s10},${n3}p" "$addendum" | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | grep -vxE '127\.0\.0\.1|10\.0\.0\.2' | head -n 1)
if [ -n "$found" ]; then fail "the section holds an address other than the loopback and the invented fixture"; else pass "the section holds no address but the loopback's and the invented fixture's"; fi

[ "$fails" -eq 0 ]
