#!/usr/bin/env bash
# The Superset report on the demo overlay (Story 18.10), one part for each call:
#
#   bash demo/tests/superset.test.sh report|refusals|restore|memory
#
# Each part starts its own throwaway stack of ci/stack.sh with Superset (--bi), the demo setting on (and step 1 for memory) and the demo overlay with the
# stand-in weather source, and removes it at the end (report: demo1810r, refusals: demo1810f, restore: demo1810s, memory: demo1810m).
# Pins:
#   report     the Superset container publishes no port and sits on the one internal network; the instance's environment holds neither
#              Superset secret and its BI password, and Superset's holds all three (DW-185); the demo setting leaves the BI account out
#              of Listed() and the report's chart data answers (DW-190); the browser spec demo/tests/browser/superset.spec.mjs passes
#              through the gate (the report opens read-only, a picked supplier narrows two charts, every request 2xx or 304 with no proxy
#              header) and its largest chart-data body stays far below the proxy's cap; the chart-data requests of that run are exactly the
#              ones in demo/superset-queries.json, and its static paths are exactly the proxy's list (each alternative of the list matched a
#              path of the run, each path of the run matched an alternative); a file that Superset serves in the same directory and that
#              is not in the list answers 200 inside the network and 404 from the proxy (DW-393, DW-394); the role Public holds exactly the report's
#              permissions and the one dataset's access (U-105 condition 2); the admin password, compared from a file and never printed,
#              is in no committed file and in no part of the built Superset image (its configuration, its history, its files);
#              each pattern of the proxy's Superset pass-list matched a request the browser made, and each path it made is
#              passed to Superset path by path; no gate cookie gets the gate page or a 403; demo/check-exposure.sh with
#              demo/release-paths.txt passes in three states; demo/outside-check.py prints PASS superset;
#   refusals   one case for each chart-data query that is not one of the report's own recorded requests (a dataset that is not a
#              table, another dataset, a SQL expression that is not a column in a column, a metric and a filter, the visitor's own WHERE
#              and HAVING, csv and xlsx as the result format, a column-only query, another chart id, an extra column, metric or row
#              limit, the right body with whitespace added, a form-encoded body): 404 from the proxy with no result (DW-393); the
#              report's own recorded requests answer 200 with rows, and a picked supplier gives the table that supplier's rows only and the weekly chart weeks that add up to the ranked chart's bar for that supplier (DW-290); one
#              request to each refused area of Superset (sign-in, the user and role screens, SQL Lab, the editors, the calls that change
#              or query, the list and by-number reads, a column-only query): 404 from the proxy, no result (U-105 condition 3); a
#              chart-data body of exactly the proxy's cap passes and one byte more answers 413 with no result (condition 4); a body that
#              stops arriving is cut at about 10 s (demo/slow-body.py);
#   restore    ./reset.sh through ci/stack.sh restore, then the chart data answers again within 120 s with Superset's container never
#              restarted;
#   memory     demo/units.sh with Superset idle (its MEMORY line), then demo/capacity-test.py visitors --superset 4 with the RESULT
#              lines for the addendum.
# Needs Docker with Compose, the instance's image, curl, python3, node and, for report, web/node_modules (npm ci --ignore-scripts in
# web/) with Chromium for Playwright. Prints one PASS or FAIL line per case, and the RESULT lines for the addendum. A stack takes
# several minutes to come up.
set -u

part=${1:-}
case $part in
  report) name=demo1810r ;;
  refusals) name=demo1810f ;;
  restore) name=demo1810s ;;
  memory) name=demo1810m ;;
  *)
    echo "usage: bash demo/tests/superset.test.sh report|refusals|restore|memory" >&2
    exit 2
    ;;
esac

root=$(cd "$(dirname "$0")/../.." && pwd)
stack=$root/ci/stack.sh
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-supersettest.XXXXXX") || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
. "$root/demo/tests/overlay.sh"

cleanup() {
  overlay_cleanup
  if [ -n "${tmp:-}" ] && [ -d "$tmp" ]; then rm -rf -- "$tmp"; fi
}
trap cleanup EXIT

for need in docker curl python3; do
  command -v "$need" >/dev/null 2>&1 || { echo "FAIL $need is not available"; exit 1; }
done
if [ "$part" = report ]; then
  command -v node >/dev/null 2>&1 || { echo "FAIL node is not available"; exit 1; }
  [ -x "$root/web/node_modules/.bin/playwright" ] || { echo "FAIL web/node_modules is not installed: run npm ci --ignore-scripts in web/"; exit 1; }
fi

overlay_prepare
if [ "$part" = memory ]; then
  # the memory part measures the whole demo: step 1 is on, so that the dashboards exist beside the report, as on the host
  overlay_up --bi --env OCUDOCKET_DEMO=1 --env OCUDOCKET_STEPS=1 --env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast || exit 1
else
  overlay_up --bi --env OCUDOCKET_DEMO=1 --env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast || exit 1
fi
overlay_configure || exit 1
overlay_start || exit 1
if wait_proxy 90; then pass "the proxy answers"; else fail "the proxy does not answer ($proxy_code)"; exit 1; fi
open_gate
if [ -n "$cookie_hdr" ]; then pass "the gate password opens the gate"; else fail "no gate cookie"; exit 1; fi

# wait_report <seconds>: succeeds once the report's chart list answers 200 through the proxy; report_code is the last status.
report_code=none
wait_report() {
  local t=$SECONDS
  while [ $((SECONDS - t)) -lt "$1" ]; do
    report_code=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' -H "Cookie: $cookie_hdr" "$base/api/v1/dashboard/late-shipments/charts")
    [ "$report_code" = 200 ] && return 0
    sleep 3
  done
  return 1
}
t0=$SECONDS
if wait_report 600; then pass "the report's chart list answers 200 through the proxy ($((SECONDS - t0)) s after the proxy)"; else fail "the report's chart list did not answer 200 (last $report_code)"; exit 1; fi

# ask <file> <curl arguments>: one request through the proxy with the gate cookie, the headers in $tmp/h.txt, the body in the file; sets code.
ask() {
  local file=$1
  shift
  code=$(curl -sk -m 120 -D "$tmp/h.txt" -o "$file" -w '%{http_code}' -H "Cookie: $cookie_hdr" -H "Origin: $base" "$@")
}
# post_recorded <file> <name> [supplier JSON array]: posts the recorded request of that name (its supplier marker replaced) through the proxy.
post_recorded() {
  local sup=${3:-}
  [ -n "$sup" ] || sup='["Sample"]'
  python3 -I - "$tmp" "$2" "$sup" > "$tmp/sent.json" <<'PY'
import sys
t, name, suppliers = sys.argv[1:4]
sys.stdout.write(open("%s/rec-%s.body" % (t, name)).read().replace("<suppliers>", suppliers))
PY
  ask "$1" -X POST -H 'Content-Type: application/json' --data-binary @"$tmp/sent.json" "$base$(cat "$tmp/rec-$2.path")"
}
proxy_header() { tr -d '\r' < "$tmp/h.txt" | sed -n 's/^[Xx]-[Oo]cu[Dd]ocket-[Pp]roxy: //p' | head -n 1; }

# The report's own parts as a visitor with no account reads them: the dataset's id, the recorded requests of demo/superset-queries.json
# and the queries that are not recorded (the near misses of the proxy's chart-data rule).
ask "$tmp/charts.json" "$base/api/v1/dashboard/late-shipments/charts"
ask "$tmp/datasets.json" "$base/api/v1/dashboard/late-shipments/datasets"
python3 -I - "$tmp" "$root/demo/superset-queries.json" <<'PY' || { fail "the report's chart list or dataset list could not be read"; exit 1; }
import json, sys
import urllib.parse
t = sys.argv[1]
charts = json.load(open(t + "/charts.json"))["result"]
ds = json.load(open(t + "/datasets.json"))["result"][0]
dsid = ds["id"]
cols = [c["column_name"] for c in ds["columns"]]
open(t + "/dsid.txt", "w").write(str(dsid))
open(t + "/col.txt", "w").write(cols[0])


def query(form):
    columns = form.get("all_columns") or ([form["x_axis"]] if form.get("x_axis") else []) or list(form.get("groupby") or [])
    return {"columns": columns, "metrics": [m for m in (form.get("metrics") or []) if isinstance(m, str)], "row_limit": 10}


def body(q, **more):
    d = {"datasource": {"id": dsid, "type": "table"}, "force": True, "queries": [q], "result_format": "json", "result_type": "full"}
    d.update(more)
    return d


by = {c["slice_name"]: query(c["form_data"]) for c in charts}
# the report's own recorded requests: the path with its query, and the body (the supplier values of the two picked ones are marked)
recorded = json.load(open(sys.argv[2]))["requests"]
for r in recorded:
    open("%s/rec-%s.path" % (t, r["name"]), "w").write(r["path"])
    open("%s/rec-%s.body" % (t, r["name"]), "w").write(r["body"])
ranked = json.loads([r for r in recorded if r["name"] == "ranked"][0]["body"])
ranked_path = [r for r in recorded if r["name"] == "ranked"][0]["path"]


def variant(name, change, text=None):
    d = json.loads(json.dumps(ranked))
    change(d)
    open("%s/refuse-%s.json" % (t, name), "w").write(json.dumps(d, separators=(",", ":")) if text is None else text)


variant("ranked-extra-column", lambda d: d["queries"][0]["columns"].append("daysLate"))
variant("ranked-extra-metric", lambda d: d["queries"][0]["metrics"].append("COUNT(*)"))
variant("ranked-row-limit", lambda d: d["queries"][0].update({"row_limit": 11}))
variant("ranked-where", lambda d: d["queries"][0]["extras"].update({"where": "daysLate > 0"}))
variant("ranked-having", lambda d: d["queries"][0]["extras"].update({"having": "COUNT(*) > 0"}))
variant("ranked-csv", lambda d: d.update({"result_format": "csv"}))
variant("ranked-whitespace", lambda d: None, json.dumps(ranked, separators=(",", ":")) + " ")
variant("ranked-pretty", lambda d: None, json.dumps(ranked, indent=1))
variant("ranked-form", lambda d: None, "form_data=" + urllib.parse.quote(json.dumps(ranked, separators=(",", ":"))))
open(t + "/refuse-ranked-other-chart.path", "w").write(ranked_path.replace("%3A2%7D", "%3A9%7D"))
json.dump(body({"columns": ["supplier"], "metrics": [], "row_limit": 10}), open(t + "/refuse-column-only.json", "w"), separators=(",", ":"))
base_q = {"columns": [cols[0]], "metrics": [], "row_limit": 3}
free = lambda text: {"expressionType": "SQL", "sqlExpression": text, "label": "x"}
cases = {
    "not-a-table": dict(body(base_q), datasource={"id": dsid, "type": "query"}),
    "another-dataset": dict(body(base_q), datasource={"id": dsid + 1000, "type": "table"}),
    "own-column-expression": body({"columns": [free("daysLate + 1")], "metrics": [], "row_limit": 3}),
    "own-metric-expression": body({"columns": [], "metrics": [free("COUNT(*)")], "row_limit": 3}),
    "own-filter-expression": body({"columns": [cols[0]], "metrics": [], "row_limit": 3, "filters": [{"col": free("supplier IN (SELECT 1)"), "op": "==", "val": 1}]}),
    "own-where": body(dict(base_q, extras={"where": "daysLate > 0"})),
    "own-having": body({"columns": [cols[0]], "metrics": ["Late shipments"], "row_limit": 3, "extras": {"having": "COUNT(*) > 0"}}),
    "csv": body(base_q, result_format="csv"),
    "xlsx": body(base_q, result_format="xlsx"),
}
for key, value in cases.items():
    json.dump(value, open("%s/refuse-%s.json" % (t, key), "w"))
PY
dsid=$(cat "$tmp/dsid.txt")

case $part in
report)
  # AC 7, DW-185: the service publishes no port and sits on the one internal network
  sid=$(cd "$dir" && docker compose ps -q superset </dev/null)
  published=$(docker port "$sid" 2>/dev/null)
  compose_port=$(cd "$dir" && docker compose port superset 8088 2>/dev/null </dev/null)
  if [ -n "$sid" ] && [ -z "$published" ] && { [ -z "$compose_port" ] || [ "$compose_port" = ":0" ]; }; then pass "superset publishes no host port (docker port prints nothing, docker compose port gives none)"; else fail "superset publishes a port or is not running (container '${sid:+found}', docker port '$published', compose port '$compose_port')"; fi
  nets=$(docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$sid")
  if [ "$(printf '%s' "$nets" | wc -w | tr -d ' ')" = 1 ] && [ "$(docker network inspect -f '{{.Internal}}' $nets)" = true ]; then pass "superset is attached to one network, and it is internal"; else fail "superset networks: $nets"; fi
  iris_nets=$(docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$(cd "$dir" && docker compose ps -q iris </dev/null)")
  if [ "$nets" = "$iris_nets" ]; then pass "superset is on the instance's network, so it reaches iris:1972"; else fail "superset is on '$nets', the instance on '$iris_nets'"; fi
  if (cd "$dir" && docker compose exec -T iris sh -c 'test -z "$SUPERSET_SECRET_KEY" && test -z "$SUPERSET_ADMIN_PASSWORD" && test -n "$OCUDOCKET_BI_PASSWORD"' </dev/null); then
    pass "DW-185: the instance's environment holds neither Superset secret and does hold the BI password"
  else
    fail "DW-185: the instance's environment"
  fi
  if (cd "$dir" && docker compose exec -T superset sh -c 'test -n "$SUPERSET_SECRET_KEY" && test -n "$SUPERSET_ADMIN_PASSWORD" && test -n "$OCUDOCKET_BI_PASSWORD"' </dev/null); then
    pass "DW-185: Superset's environment holds all three"
  else
    fail "DW-185: Superset's environment"
  fi
  # DW-190
  listed=$(printf '%s\n' 'Write "LISTED=",$ListFind(##class(OcuDocket.Ops.DemoSetting).Listed(), "ocudocket_bi"), "|SHARED=", $ListFind(##class(OcuDocket.Ops.DemoSetting).Listed(), "demo") > 0, !' | bash "$stack" session SC --name "$name" 2>&1 | tr -d '\r' | sed -n 's/.*\(LISTED=[0-9]*|SHARED=[0-9]\).*/\1/p' | head -n 1)
  if [ "$listed" = "LISTED=0|SHARED=1" ]; then pass "DW-190: ocudocket_bi is not in the demo setting's list, the shared account is"; else fail "DW-190: Listed() read '$listed'"; fi

  # U-105 condition 2: the role Public holds exactly the report's permissions and its dataset's access (names only are printed).
  expected_public=$(python3 -I - "$root/superset/database.py" "$dsid" <<'PY'
import ast, sys
tree = ast.parse(open(sys.argv[1]).read())
pairs = [ast.literal_eval(n.value) for n in tree.body if isinstance(n, ast.Assign) and any(getattr(t, "id", "") == "PUBLIC_PERMISSIONS" for t in n.targets)][0]
print("\n".join(sorted("%s|%s" % tuple(pair) for pair in pairs)))
print("datasource_access|*(id:%s)" % sys.argv[2])
PY
)
  held=$(cd "$dir" && docker compose exec -T superset python - 2>/dev/null <<'PY'
from superset.app import create_app

app = create_app()
with app.app_context():
    sm = app.appbuilder.sm
    print("PUBLICROLE " + str(app.config.get("AUTH_ROLE_PUBLIC")))
    role = sm.find_role("Public")
    for pv in sorted("%s|%s" % (p.permission.name, p.view_menu.name) for p in role.permissions):
        print("PERM " + pv)
PY
)
  held_perms=$(printf '%s\n' "$held" | tr -d '\r' | sed -n 's/^PERM //p')
  held_role=$(printf '%s\n' "$held" | tr -d '\r' | sed -n 's/^PUBLICROLE //p')
  python3 -I - "$expected_public" "$held_perms" "$held_role" <<'PY'
import fnmatch, sys
expected = sys.argv[1].split("\n")
held = [l for l in sys.argv[2].split("\n") if l]
ok = sys.argv[3] == "Public" and len(held) == len(expected) and all(any(fnmatch.fnmatchcase(h, e) for h in held) for e in expected) and all(any(fnmatch.fnmatchcase(h, e) for e in expected) for h in held)
sys.exit(0 if ok else 1)
PY
  if [ $? -eq 0 ]; then pass "U-105 condition 2: the anonymous role is Public and Public holds exactly the report's three permissions and its one dataset's access ($(printf '%s\n' "$held_perms" | grep -c .) permissions)"; else fail "U-105 condition 2: the role Public holds '$(printf '%s' "$held_perms" | tr '\n' ' ')' (anonymous role '$held_role')"; fi

  # The admin password is read from the stack's root .env into a file (mode 600) and only ever compared: -f reads the patterns from the file.
  pwfile=$tmp/adminpw
  ( umask 077; sed -n 's/^SUPERSET_ADMIN_PASSWORD=//p' "$dir/.env" | tail -n 1 | tr -d '\r' > "$pwfile" )
  if [ "$(wc -c < "$pwfile" | tr -d ' ')" -ge 33 ]; then pass "the admin password is in the stack's root .env, 32 characters or more"; else fail "the admin password is missing or short in the stack's root .env"; fi
  if [ "$(wc -c < "$pwfile" | tr -d ' ')" -ge 33 ]; then
    git -C "$root" grep -qa -F -f "$pwfile" -- . 2>/dev/null
    case $? in
      0) fail "the admin password is in a committed file" ;;
      1) pass "the admin password is in no committed file (git grep of every tracked file, binary ones too, the value read from a file)" ;;
      *) fail "git grep of the tracked files failed" ;;
    esac
    sid_img=$(docker inspect -f '{{.Image}}' "$sid")
    # the positive control: the same comparison finds the password where it must be, in the running container's environment
    if docker inspect "$sid" | grep -qF -f "$pwfile"; then pass "the comparison finds the admin password in the running container's environment"; else fail "the comparison does not find the admin password in the running container's environment"; fi
    # each image source is read into a file first, and an empty read is a FAIL, never a "not found"
    docker image inspect "$sid_img" > "$tmp/img-config.txt" 2>/dev/null
    if [ ! -s "$tmp/img-config.txt" ]; then fail "the built image's configuration could not be read"; elif grep -qF -f "$pwfile" "$tmp/img-config.txt"; then fail "the admin password is in the built image's configuration"; else pass "the admin password is not in the built image's configuration (environment, command, labels)"; fi
    docker history --no-trunc --format '{{.CreatedBy}}' "$sid_img" > "$tmp/img-history.txt" 2>/dev/null
    if [ ! -s "$tmp/img-history.txt" ]; then fail "the built image's history could not be read"; elif grep -qF -f "$pwfile" "$tmp/img-history.txt"; then fail "the admin password is in the built image's history"; else pass "the admin password is not in the built image's history"; fi
    fs_cid=$(docker create "$sid_img" 2>/dev/null)
    if [ -n "$fs_cid" ]; then
      # the export is scanned in chunks; the output is the byte count and found or clear, never the value
      fs_scan=$(docker export "$fs_cid" 2>/dev/null | python3 -I -c '
import sys
needle = open(sys.argv[1], "rb").read().strip()
tail, total, found = b"", 0, False
while True:
    chunk = sys.stdin.buffer.read(1 << 20)
    if not chunk:
        break
    total += len(chunk)
    if needle in tail + chunk:
        found = True
    tail = chunk[-len(needle):]
print(total, "found" if found else "clear")
' "$pwfile")
      case $fs_scan in
        *" found") fail "the admin password is in the built image's files" ;;
        *" clear") if [ "${fs_scan%% *}" -gt 1000000 ]; then pass "the admin password is not in the built image's files (the whole file system of a container made from the image and never started, ${fs_scan%% *} bytes read)"; else fail "the built image's files could not be read (${fs_scan%% *} bytes)"; fi ;;
        *) fail "the built image's files could not be read" ;;
      esac
      docker rm "$fs_cid" >/dev/null 2>&1
    else
      fail "no container could be made from the Superset image to read its files"
    fi
  fi

  browser=$tmp/browser
  mkdir -p "$browser"
  cp "$root/demo/tests/browser/superset.spec.mjs" "$root/demo/tests/browser/playwright.config.mjs" "$browser/"
  ln -s "$root/web/node_modules" "$browser/node_modules"
  cap=$(awk -v h="handle @supersetdata {" 'index($0, h) { f = 1 } f && /max_size/ { sub(/KiB/, "", $2); print $2; exit }' "$root/demo/caddy/Caddyfile")
  if (cd "$browser" && OCD_DEMO_SPEC=superset.spec.mjs OCD_DEMO_PROXY_URL="$base" DEMO_GATE_PASSWORD="$gate_password" OCD_DEMO_OUTCOME="$tmp/outcome.txt" OCD_DEMO_BODIES="$tmp/bodies.txt" \
    OCD_DEMO_REQUESTS="$tmp/requests.json" OCD_DEMO_STATICS="$tmp/statics.txt" OCD_DEMO_CAP_BYTES="$((${cap:-0} * 1024))" \
    ./node_modules/.bin/playwright test -c playwright.config.mjs >"$tmp/spec.out" 2>&1 </dev/null) && grep -qE '^ +1 passed' "$tmp/spec.out" && ! grep -qE '^ +[0-9]+ (skipped|flaky|failed)' "$tmp/spec.out"; then
    pass "the Superset spec passes in Chromium through the gate: $(grep -E '^ +[0-9]+ passed' "$tmp/spec.out" | tr -s ' ')"
  else
    fail "the Superset spec failed: $(grep -viF -f <(printf '%s\n' "$gate_password") "$tmp/spec.out" | tail -n 30 | tr '\n' ' ' | cut -c1-2500)"
  fi
  if [ -s "$tmp/outcome.txt" ]; then
    echo "RESULT superset-render requests-kinds=$(wc -l < "$tmp/outcome.txt" | tr -d ' ')"
    sed 's/^/RESULT superset-kind /' "$tmp/outcome.txt" | sed -E 's#(/static/assets/)[0-9A-Za-z.]*[0-9a-f]{20}\.#\1<hash>.#'
  else
    fail "the Superset spec wrote no request list"
  fi
  # U-105 condition 4: the largest chart-data body of the report stays far below the proxy's cap (a quarter of it at most).
  posts=""
  biggest=""
  [ -r "$tmp/bodies.txt" ] && read -r posts biggest < "$tmp/bodies.txt"
  echo "RESULT superset-body chart_data_posts=${posts:-none} largest_body_bytes=${biggest:-none} proxy_cap_bytes=$((${cap:-0} * 1024))"
  if [ -n "${cap:-}" ] && [ "${posts:-0}" -ge 3 ] && [ "${biggest:-0}" -gt 0 ] && [ $((${biggest:-0} * 4)) -le $((${cap:-0} * 1024)) ]; then pass "the report's largest chart-data body (${biggest} bytes, ${posts} posts) is at most a quarter of the proxy's cap (${cap} KiB)"; else fail "chart-data bodies: ${posts:-none} posts, largest ${biggest:-none} bytes, cap ${cap:-none} KiB"; fi
  # AC 5: the list is exact. Every request the page made, bar the one named exception, was passed to Superset (2xx or 304, no proxy header).
  odd=$(awk '$3 !~ /^(2[0-9][0-9]|304)$/ || $4 != "-"' "$tmp/outcome.txt" | grep -v '^POST /superset/log/ ' | head -n 3 | tr '\n' ';')
  if [ -z "$odd" ]; then pass "every request of the page was answered 2xx or 304 by Superset, none by the proxy's refusal"; else fail "requests not passed: $odd"; fi
  if grep -q '^POST /superset/log/ 404 refused$' "$tmp/outcome.txt"; then pass "the one request the proxy did not pass is Superset's event log (a POST, refused with 404)"; else fail "the event log's POST was not seen as a 404 from the proxy: $(grep '/superset/log/' "$tmp/outcome.txt" | tr '\n' ';')"; fi
  grep -E '^GET ' "$tmp/outcome.txt" | awk '{ print $2 }' | sort -u > "$tmp/seen-paths.txt"
  caddy=$root/demo/caddy/Caddyfile
  # Each entry is a regular expression of one measured request and, after a tab, the text of the Caddyfile's pattern that passes it.
  while IFS=$'\t' read -r alt fragment; do
    [ -n "$alt" ] || continue
    hits=$(grep -cE -- "$alt" "$tmp/seen-paths.txt")
    if [ "$hits" -ge 1 ] && grep -qF -- "$fragment" "$caddy"; then pass "pass-list pattern measured: $alt ($hits path(s))"; else fail "pass-list pattern $alt: $hits matching path(s), in the Caddyfile: $(grep -cF -- "$fragment" "$caddy")"; fi
  done <<'ALTS'
^/superset/dashboard/late-shipments/$	path_regexp supersetpage ^/superset/dashboard/late-shipments/$
^/api/v1/dashboard/late-shipments$	^/api/v1/dashboard/late-shipments(/(charts|datasets))?$
^/api/v1/dashboard/late-shipments/charts$	^/api/v1/dashboard/late-shipments(/(charts|datasets))?$
^/api/v1/dashboard/late-shipments/datasets$	^/api/v1/dashboard/late-shipments(/(charts|datasets))?$
ALTS
  # DW-394: the static list is exactly the files of the run. Each alternative of the proxy's list matched a path the page asked for, and
  # each path the page asked for matched an alternative (the names printed are counts, never a hash).
  static_check=$(python3 -I - "$caddy" "$tmp/statics.txt" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
pattern = re.search(r"path_regexp supersetstatic (\S+)", text).group(1)
alternatives = pattern[2:-2].split("|")
paths = [line for line in open(sys.argv[2]).read().split("\n") if line]
unused = [a for a in alternatives if not any(re.fullmatch(a, p) for p in paths)]
unlisted = [p for p in paths if not any(re.fullmatch(a, p) for a in alternatives)]
print("%d %d %d %d" % (len(alternatives), len(paths), len(unused), len(unlisted)))
PY
)
  if [ "$(printf '%s' "$static_check" | awk '{ print ($1 >= 40 && $1 == $2 && $3 == 0 && $4 == 0) }')" = 1 ]; then pass "DW-394: the proxy's static list and the page's static paths are the same set (alternatives, paths, unused, unlisted: $static_check)"; else fail "DW-394: static list against the page's paths (alternatives, paths, unused, unlisted): $static_check"; fi
  # DW-393: the chart-data requests of the run are exactly the recorded ones, the supplier values being the one variable.
  recorded_check=$(python3 -I - "$root/demo/superset-queries.json" "$tmp/requests.json" <<'PY'
import json, re, sys
recorded = json.load(open(sys.argv[1]))["requests"]
sent = json.load(open(sys.argv[2]))
VALUE = re.compile(r'("col":"supplier","op":"IN","val":)(\[[^\]]*\])')
seen = set()
for r in sent:
    body = VALUE.sub(lambda m: m.group(1) + "<suppliers>", r["body"])
    seen.add((r["path"], body))
want = {(r["path"], r["body"]) for r in recorded}
print(len(want), len(seen), len(want - seen), len(seen - want))
for path, body in sorted(seen - want):
    near = [w for w in want if w[0] == path]
    if near:
        other = near[0][1]
        at = next((i for i in range(min(len(body), len(other))) if body[i] != other[i]), min(len(body), len(other)))
        print("  first difference of a request of the run at character %d: run '%s' recorded '%s'" % (at, body[max(0, at - 40):at + 60], other[max(0, at - 40):at + 60]))
PY
)
  if [ "$(printf '%s\n' "$recorded_check" | head -n 1)" = "6 6 0 0" ]; then pass "DW-393: the chart-data requests of the browser run are exactly the 6 in demo/superset-queries.json"; else fail "DW-393: recorded requests against the run (recorded, run, missing, extra): $(printf '%s' "$recorded_check" | tr '\n' '|')"; fi
  # DW-394: a file of the same directory that Superset serves and the list does not name answers 200 inside the network, 404 from the proxy.
  (cd "$dir" && docker compose exec -T superset python - 2>/dev/null <<'PY' | tr -d '\r' > "$tmp/served.txt"
import os, re
for name in sorted(os.listdir("/app/superset/static/assets")):
    if re.fullmatch(r"[0-9a-f]{20}\.chunk\.js", name):
        print(name)
PY
)
  unlisted_file=$(python3 -I - "$caddy" "$tmp/served.txt" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
pattern = re.search(r"path_regexp supersetstatic (\S+)", text).group(1)
alternatives = pattern[2:-2].split("|")
for name in open(sys.argv[2]).read().split():
    if not any(re.fullmatch(a, "/static/assets/" + name) for a in alternatives):
        print(name)
        break
PY
)
  echo "RESULT superset-unlisted files_served_in_directory=$(grep -c . "$tmp/served.txt") unlisted_one_chosen=$([ -n "$unlisted_file" ] && echo yes || echo no)"
  inside=$(cd "$dir" && docker compose exec -T superset python -c 'import sys, urllib.request; print(urllib.request.urlopen("http://localhost:8088/static/assets/" + sys.argv[1]).status)' "$unlisted_file" 2>/dev/null </dev/null | tr -d '\r' | tail -n 1)
  ask "$tmp/one.out" "$base/static/assets/$unlisted_file"
  if [ -n "$unlisted_file" ] && [ "$inside" = 200 ] && [ "$code" = 404 ] && [ "$(proxy_header)" = refused ]; then pass "DW-394: a chunk of the same directory that is not in the list answers 200 from Superset inside the network and 404 from the proxy"; else fail "DW-394: an unlisted file of the directory: inside $inside, through the proxy $code (proxy header '$(proxy_header)')"; fi
  unmatched=$(while IFS= read -r p; do
    grep -qE -e '^/superset/dashboard/late-shipments/$' -e '^/api/v1/dashboard/late-shipments(/(charts|datasets))?$' -e '^/static/' <<<"$p" || printf '%s ' "$p"
  done < "$tmp/seen-paths.txt")
  if [ -z "$unmatched" ]; then pass "every GET path of the page is a page, a read by the report's name or a static file"; else fail "a path of the page is none of those: $unmatched"; fi
  bad=""
  n=0
  while IFS= read -r p; do
    ask "$tmp/one.out" "$base$p"
    n=$((n + 1))
    if [ "$code" != 200 ] || [ -n "$(proxy_header)" ]; then bad="$bad $code:$(printf '%s' "$p" | sed -E 's#[0-9a-f]{20}#<hash>#')"; fi
  done < "$tmp/seen-paths.txt"
  if [ -z "$bad" ] && [ "$n" -ge 20 ]; then pass "each of the $n paths the page made answers 200 from Superset when asked again, path by path"; else fail "paths asked again ($n): $bad"; fi
  page_head=$(curl -sk -m 30 -I -o /dev/null -w '%{http_code}' -H "Cookie: $cookie_hdr" "$base/superset/dashboard/late-shipments/")
  if [ "$page_head" = 200 ]; then pass "HEAD of the report's page is passed (200)"; else fail "HEAD of the report's page answered $page_head"; fi
  # no gate cookie
  nock=$(curl -sk -m 30 -D "$tmp/h2.txt" -o "$tmp/nock.out" -w '%{http_code}' "$base/superset/dashboard/late-shipments/")
  if [ "$nock" = 200 ] && tr -d '\r' < "$tmp/h2.txt" | grep -qi '^x-ocudocket-proxy: gate$'; then pass "no gate cookie: the report's page is the gate page"; else fail "no gate cookie: the page answered $nock"; fi
  nock=$(curl -sk -m 30 -D "$tmp/h2.txt" -o "$tmp/nock.out" -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary @"$tmp/rec-table.body" "$base$(cat "$tmp/rec-table.path")")
  if [ "$nock" = 403 ] && tr -d '\r' < "$tmp/h2.txt" | grep -qi '^x-ocudocket-proxy: refused$' && ! grep -q '"result"' "$tmp/nock.out"; then pass "no gate cookie: chart data is 403 from the proxy with no result"; else fail "no gate cookie: chart data answered $nock"; fi
  nock=$(curl -sk -m 30 -D "$tmp/h2.txt" -o "$tmp/nock.out" -w '%{http_code}' "$base/api/v1/dashboard/late-shipments/charts")
  if tr -d '\r' < "$tmp/h2.txt" | grep -qi '^x-ocudocket-proxy: gate$' && ! grep -q '"result"' "$tmp/nock.out"; then pass "no gate cookie: a read by the report's name is the gate page, with no result"; else fail "no gate cookie: a read answered $nock"; fi

  if DEMO_GATE_PASSWORD="$gate_password" bash "$root/demo/check-exposure.sh" --insecure --more "$root/demo/release-paths.txt" "$base" > "$tmp/exposure.out" 2>&1; then
    pass "check-exposure.sh --more demo/release-paths.txt passes, the Superset rows in three states ($(grep -c '^PASS' "$tmp/exposure.out") probes)"
  else
    fail "check-exposure.sh failed: $(grep '^FAIL' "$tmp/exposure.out" | head -n 4 | tr '\n' ' ')"
  fi
  DEMO_GATE_PASSWORD="$gate_password" DEMO_OUTSIDE_PAUSE=2 python3 -I "$root/demo/outside-check.py" --insecure "$base" > "$tmp/outside.out" 2>&1
  if grep -qx 'PASS superset' "$tmp/outside.out"; then pass "outside-check.py prints PASS superset"; else fail "outside-check.py: $(grep -E ' superset' "$tmp/outside.out" | head -n 1)"; fi
  if grep -qF -e "$gate_password" -e "$gate_cookie" "$tmp/outside.out" "$tmp/exposure.out"; then fail "an output holds the gate password or cookie"; else pass "no output holds the gate password or cookie"; fi
  ;;
refusals)
  say_refused() { # <label> <file> [path]
    ask "$tmp/r.out" -X POST -H 'Content-Type: application/json' --data-binary @"$2" "$base${3:-/api/v1/chart/data}"
    if [ "$code" = 404 ] && [ "$(proxy_header)" = refused ] && ! grep -q '"result"' "$tmp/r.out"; then pass "refusal: $1: 404 from the proxy, no result"; else fail "refusal: $1 answered $code (proxy header '$(proxy_header)'), result in body: $(grep -c '"result"' "$tmp/r.out")"; fi
  }
  say_refused "a datasource that is not a table" "$tmp/refuse-not-a-table.json"
  say_refused "another dataset than the report's" "$tmp/refuse-another-dataset.json"
  say_refused "a SQL expression that is not a column, in a column" "$tmp/refuse-own-column-expression.json"
  say_refused "a SQL expression that is not a column, in a metric" "$tmp/refuse-own-metric-expression.json"
  say_refused "a SQL expression that is not a column, in a filter" "$tmp/refuse-own-filter-expression.json"
  say_refused "the visitor's own WHERE text" "$tmp/refuse-own-where.json"
  say_refused "the visitor's own HAVING text" "$tmp/refuse-own-having.json"
  say_refused "the result format csv" "$tmp/refuse-csv.json"
  say_refused "the result format xlsx" "$tmp/refuse-xlsx.json"
  # DW-393: queries that are not the report's own, however near. The path is the recorded one unless the case names another.
  ranked_path=$(cat "$tmp/rec-ranked.path")
  say_refused "a column-only query on the report's dataset, with no query string" "$tmp/refuse-column-only.json"
  say_refused "a column-only query on the report's dataset, under the ranked chart's query string" "$tmp/refuse-column-only.json" "$ranked_path"
  say_refused "the ranked chart's body with an extra column" "$tmp/refuse-ranked-extra-column.json" "$ranked_path"
  say_refused "the ranked chart's body with an extra metric" "$tmp/refuse-ranked-extra-metric.json" "$ranked_path"
  say_refused "the ranked chart's body with another row limit" "$tmp/refuse-ranked-row-limit.json" "$ranked_path"
  say_refused "the ranked chart's body with WHERE text" "$tmp/refuse-ranked-where.json" "$ranked_path"
  say_refused "the ranked chart's body with HAVING text" "$tmp/refuse-ranked-having.json" "$ranked_path"
  say_refused "the ranked chart's body as csv" "$tmp/refuse-ranked-csv.json" "$ranked_path"
  say_refused "the ranked chart's body with whitespace added" "$tmp/refuse-ranked-whitespace.json" "$ranked_path"
  say_refused "the ranked chart's body written with indentation" "$tmp/refuse-ranked-pretty.json" "$ranked_path"
  say_refused "the ranked chart's body form-encoded" "$tmp/refuse-ranked-form.json" "$ranked_path"
  say_refused "the ranked chart's body under another chart id" "$tmp/rec-ranked.body" "$(cat "$tmp/refuse-ranked-other-chart.path")"
  say_refused "the ranked chart's body with no query string" "$tmp/rec-ranked.body"
  # U-105 condition 3: one request to each refused area, from outside through the proxy, with the gate cookie and no account. Each is
  # a 404 from the proxy (its refused header) with no result. The list is the one of demo/outside-check.py (SUPERSET_DOORS).
  nareas=0
  while read -r method path aname; do
    [ -n "$method" ] || continue
    nareas=$((nareas + 1))
    if [ "$aname" = chart-other ]; then ask "$tmp/a.out" -X POST -H 'Content-Type: application/json' --data-binary @"$tmp/refuse-column-only.json" "$base$path"
    elif [ "$method" = GET ]; then ask "$tmp/a.out" "$base$path"; else ask "$tmp/a.out" -X "$method" -H 'Content-Type: application/json' --data-binary '{}' "$base$path"; fi
    if [ "$code" = 404 ] && [ "$(proxy_header)" = refused ] && ! grep -qE '"(result|ids)"' "$tmp/a.out"; then pass "refused area $aname: $method $path answers 404 from the proxy, no result"; else fail "refused area $aname: $method $path answered $code (proxy header '$(proxy_header)')"; fi
  done <<'AREAS'
GET /login/ login-page
POST /api/v1/security/login login-api
GET /users/list/ users-screen
GET /roles/list/ roles-screen
GET /sqllab/ sqllab
POST /api/v1/sqllab/execute/ sqllab-execute
GET /explore/ chart-editor
GET /tablemodelview/list/ dataset-editor
POST /api/v1/dataset/ dataset-create
PUT /api/v1/chart/1 chart-update
DELETE /api/v1/chart/1 chart-delete
GET /api/v1/dashboard/ dashboard-list
GET /api/v1/chart/ chart-list
GET /api/v1/database/ database-list
GET /api/v1/dataset/ dataset-list
GET /superset/dashboard/1/ dashboard-1
GET /api/v1/dashboard/1 dashboard-api-1
POST /api/v1/chart/data chart-other
AREAS
  if [ "$nareas" -ge 18 ]; then pass "$nareas refused areas were asked through the proxy"; else fail "only $nareas refused areas were asked"; fi
  # The report's own recorded requests answer 200 with rows, with no proxy header.
  for q in filter-values ranked weekly table; do
    post_recorded "$tmp/r.out" "$q"
    rows=$(python3 -I -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["result"][0]["data"]))' "$tmp/r.out" 2>/dev/null)
    if [ "$code" = 200 ] && [ "${rows:-0}" -gt 0 ] && [ -z "$(proxy_header)" ]; then pass "the report's recorded $q request answers 200 with $rows row(s)"; else fail "the report's recorded $q request answered $code with '${rows:-}' rows"; fi
  done
  post_recorded "$tmp/ranked.out" ranked
  first=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["result"][0]["data"][0]["supplier"])' "$tmp/ranked.out" 2>/dev/null)
  picked=$(python3 -I -c 'import json,sys; print(json.dumps([sys.argv[1]], separators=(",", ":")))' "$first")
  # The weekly chart's rows have no supplier column: its late shipments, added up over the weeks, equal the ranked chart's bar for that supplier.
  post_recorded "$tmp/r.out" weekly-picked "$picked"
  rows=$(python3 -I -c 'import json,sys
d = json.load(open(sys.argv[1]))["result"][0]["data"]
ranked = json.load(open(sys.argv[2]))["result"][0]["data"]
bar = [r["Late shipments"] for r in ranked if r["supplier"] == sys.argv[3]]
print(len(d), len(bar) == 1 and sum(r["Late shipments"] for r in d) == bar[0])' "$tmp/r.out" "$tmp/ranked.out" "$first" 2>/dev/null)
  if [ "$code" = 200 ] && [ "${rows%% *}" -gt 0 ] && [ "${rows#* }" = True ] && [ -z "$(proxy_header)" ]; then pass "the recorded weekly-picked request answers 200 with ${rows%% *} week(s) whose late shipments add up to the ranked chart's bar for that supplier"; else fail "the recorded weekly-picked request answered $code, rows '$rows'"; fi
  post_recorded "$tmp/r.out" table-picked "$picked"
  rows=$(python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1]))["result"][0]["data"]; print(len(d), all(r.get("supplier") == sys.argv[2] for r in d))' "$tmp/r.out" "$first" 2>/dev/null)
  if [ "$code" = 200 ] && [ "${rows%% *}" -gt 0 ] && [ "${rows#* }" = True ] && [ -z "$(proxy_header)" ]; then pass "the recorded table-picked request with a picked supplier answers 200 with rows of that supplier only (${rows%% *})"; else fail "the recorded table-picked request with a picked supplier answered $code, rows '$rows'"; fi
  post_recorded "$tmp/r.out" table-picked "$(python3 -I -c 'import json,sys; print(json.dumps([sys.argv[1], "Other Supplier"], separators=(",", ":")))' "$first")"
  if [ "$code" = 200 ] && grep -q '"result"' "$tmp/r.out"; then pass "the recorded table request with two suppliers picked answers 200"; else fail "two suppliers picked answered $code"; fi
  # U-105 condition 4: the cap is the Caddyfile's. A body of exactly the cap passes (the recorded request with its supplier values padded to
  # the cap, 200 with rows), and one byte more answers 413 from the proxy with no result.
  cap=$(awk -v h="handle @supersetdata {" 'index($0, h) { f = 1 } f && /max_size/ { sub(/KiB/, "", $2); print $2; exit }' "$root/demo/caddy/Caddyfile")
  python3 -I - "$tmp" "$((${cap:-0} * 1024))" "$first" <<'PY'
import json, sys
t, cap, first = sys.argv[1], int(sys.argv[2]), sys.argv[3]
text = open(t + "/rec-weekly-picked.body").read()
head, middle, tail = text.split("<suppliers>")
for name, size in (("at-cap", cap), ("over-cap", cap + 1)):
    own = json.dumps([first], separators=(",", ":"))
    empty = head + own + middle + json.dumps([first, ""], separators=(",", ":")) + tail
    pad = size - len(empty.encode())
    body = head + own + middle + json.dumps([first, "x" * pad], separators=(",", ":")) + tail
    assert len(body.encode()) == size, (len(body.encode()), size)
    open("%s/%s.json" % (t, name), "w").write(body)
PY
weekly_path=$(cat "$tmp/rec-weekly-picked.path")
  ask "$tmp/r.out" -X POST -H 'Content-Type: application/json' --data-binary @"$tmp/over-cap.json" "$base$weekly_path"
  if [ "$code" = 413 ] && ! grep -q '"result"' "$tmp/r.out"; then pass "a chart-data body of ${cap:-0} KiB and one byte answers 413 with no result"; else fail "an over-cap chart-data body answered $code"; fi
  ask "$tmp/r.out" -X POST -H 'Content-Type: application/json' --data-binary @"$tmp/at-cap.json" "$base$weekly_path"
  if [ "$code" = 200 ] && grep -q '"result"' "$tmp/r.out" && [ -z "$(proxy_header)" ]; then pass "a chart-data body of exactly ${cap:-0} KiB passes the cap and the rule and answers 200 with rows"; else fail "a chart-data body of exactly the cap answered $code (proxy header '$(proxy_header)')"; fi
  # DW-395: a body that stops arriving is cut at about 10 s.
  if DEMO_GATE_PASSWORD="$gate_password" python3 -I "$root/demo/slow-body.py" --insecure "$base" /api/v1/chart/data > "$tmp/slow.out" 2>&1; then pass "a chart-data body that stops arriving is cut by the proxy: $(cat "$tmp/slow.out")"; else fail "slow body: $(cat "$tmp/slow.out")"; fi
  ;;
restore)
  post_recorded "$tmp/r.out" table
  if [ "$code" = 200 ]; then pass "before the restore the chart data answers 200"; else fail "before the restore the chart data answered $code"; fi
  sid=$(cd "$dir" && docker compose ps -q superset </dev/null)
  started=$(docker inspect -f '{{.State.StartedAt}}' "$sid")
  t1=$SECONDS
  if bash "$stack" restore --name "$name" >"$tmp/restore.out" 2>&1 </dev/null; then pass "ci/stack.sh restore (./reset.sh) runs on the overlay stack"; else fail "ci/stack.sh restore failed: $(tail -n 3 "$tmp/restore.out")"; fi
  wait_healthy 300 || fail "the instance is not healthy after the restore"
  # the 120 s run from the moment the instance is healthy again; a call that answers after them does not count
  t2=$SECONDS
  back=""
  while [ $((SECONDS - t2)) -lt 120 ]; do
    post_recorded "$tmp/r.out" table
    if [ "$code" = 200 ] && grep -q '"result"' "$tmp/r.out" && [ $((SECONDS - t2)) -le 120 ]; then back=$((SECONDS - t1)); break; fi
    sleep 3
  done
  if [ -n "$back" ]; then pass "after the restore the chart data answers 200 again within 120 s of the instance being healthy ($back s after the restore began)"; else fail "the chart data did not answer 200 within 120 s of the instance being healthy after the restore (last $code)"; fi
  now=$(docker inspect -f '{{.State.StartedAt}}' "$(cd "$dir" && docker compose ps -q superset </dev/null)")
  restarted=$([ "$started" = "$now" ] && echo no || echo yes)
  echo "RESULT superset-restore seconds_to_chart_data=${back:-none} superset_restarted=$restarted"
  if [ "$restarted" = no ]; then pass "Superset's container was not restarted by the restore"; else fail "Superset's container restarted during the restore"; fi
  ;;
memory)
  mkdir -p "$dir/demo"
  cp "$root/demo/units.sh" "$root/demo/session.sh" "$dir/demo/"
  sleep 20
  idle=$(cd "$dir" && bash demo/units.sh 2>/dev/null </dev/null)
  printf '%s\n' "$idle" | grep -E '^(MEMORY|INSTALL) ' | sed 's/^/RESULT idle /'
  if printf '%s\n' "$idle" | grep -qE '^MEMORY iris_mib=[0-9]+ superset_mib=[0-9]+ host_available_mib=([0-9]+|unknown)$'; then pass "units.sh with Superset idle prints the MEMORY line with both figures"; else fail "the MEMORY line: $(printf '%s\n' "$idle" | grep '^MEMORY')"; fi
  if printf '%s\n' "$idle" | grep -qE '^INSTALL hour=(none|[0-9]+) now=[0-9]+ window=(yes|no)$'; then pass "units.sh prints the INSTALL line"; else fail "the INSTALL line: $(printf '%s\n' "$idle" | grep '^INSTALL')"; fi
  if printf '%s\n' "$idle" | grep '^HOLDER' | grep -qE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+|[0-9A-Fa-f]*:[0-9A-Fa-f:]*:'; then fail "a HOLDER line holds an address"; else pass "no HOLDER line holds an address"; fi
  out=$(cd "$dir" && DEMO_GATE_PASSWORD="$gate_password" DEMO_CAPACITY_SAMPLE="bash demo/units.sh" python3 -I "$root/demo/capacity-test.py" --insecure "$base" visitors --superset 4 2>&1 </dev/null)
  rc=$?
  printf '%s\n' "$out" | grep -E '^(RESULT|PASS|FAIL|failed=)'
  if [ "$rc" -eq 0 ]; then pass "capacity-test.py visitors --superset 4: exit 0"; else fail "capacity-test.py visitors --superset 4: exit $rc"; fi
  if printf '%s\n' "$out" | grep -qE '^RESULT visitors .* superset=4 .* superset_mib_peak=[0-9]+ host_available_min_mib=([0-9]+|unknown) '; then pass "RESULT visitors holds superset_mib_peak and host_available_min_mib"; else fail "RESULT visitors: $(printf '%s\n' "$out" | grep '^RESULT visitors')"; fi
  for check in gate visitors memory eleventh; do
    if printf '%s\n' "$out" | grep -q "^PASS $check "; then pass "$check passed"; else fail "$check did not pass"; fi
  done
  ;;
esac

overlay_teardown

[ "$fails" -eq 0 ]
