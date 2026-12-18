# --bi  runs only the Superset case (Story 8.5, and the report of Story 8.6), on a stack that ci/stack.sh starts with --bi and step 1
#         (OCUDOCKET_STEPS=1, so that the OcuOnTime tile exists) under a scratch OCD_STACK_ROOT and always removes: up --bi from the tree,
#         then, with Superset's REST API as the account admin and the instance's own SQL as the reference:
#         - the stack's .env: COMPOSE_PROFILES=bi, a BI port in 24000-24999 that is not the web port, three distinct 64-hex secrets,
#           mode 600; the superset container is running and healthy, its published port is 127.0.0.1 only, and its packages are
#           Superset 6.1.0, sqlalchemy-iris 0.18.1 and OcuDocket's engine spec (it registers as InterSystems IRIS);
#         - a second ./install.sh in the stack changes nothing in .env, prints the Superset address and the account line, and admin
#           still signs in; a wrong password does not;
#         - the connection SCO data (the fixed UUID of superset/sco-data.uuid, allow_dml off, no file upload) works and lists exactly the
#           three tables of SC_Data that the role reads (SupplyShipment, Supplier and SupplyShipmentLine);
#         - a ranked chart (a test dataset over SC_Data.SupplyShipment, a SQL metric "late": delivered, with the date part of
#           actualTimeOfArrival after the date part of requestedTimeOfArrival, grouped by supplierId, ordered by it descending, row limit 3):
#           the executed SQL has TOP 3 and ORDER BY and no LIMIT, and the rows are the 3 highest late counts, each equal to the supplier's
#           delivered minus on-time of expected/<dataset>/<as-of>/step-1-engine.json of the tree under test; the same chart with a limit
#           above the supplier count answers every supplier's count, in non-increasing order;
#         - the time grains P1D, P1W (Monday weeks), P1M and P1Y of actualShipDate: one row for each bucket, and each bucket start and
#           count equals the instance's own day counts (SQL in the stack's session) grouped by day, Monday week, first of the month
#           and first of the year;
#         - a time series by month with a series limit of 2 shows the 2 suppliers with the most late shipments (Superset ranks
#           them in a subquery with TOP, whose ORDER BY the engine spec keeps);
#         - a SQL Lab query with TOP and ORDER BY runs (it parses under the Teradata mapping);
#         - as ocudocket_bi from the Superset container (the dialect, the password from the container's environment): SELECT on the three
#           tables answers the instance's own row counts, SELECT on SC_Data.SalesOrder and an UPDATE of SC_Data.SupplyShipment are
#           refused by IRIS (only the SQLCODEs are printed); the account is refused on the API (HTTP Basic) and on the portal, where
#           sam, the control, is let in;
#         - the report (Story 8.6), read by a viewer with no account (no sign-in, no token) unless it says admin: the dashboard
#           late-shipments answers 200 with its three charts and one dataset that has a sql (DW-191); the ranked chart as saved has TOP
#           and ORDER BY ... DESC and no LIMIT, and each supplier's late count equals delivered minus on-time of expected and the same
#           count of the OcuOnTime tile of GET /v1/kpis as sam, in non-increasing order; its saved query with a row limit of 3 answers the
#           3 highest of expected; for each supplier the weekly chart and the table, with the native filter's IN filter, sum and count to its
#           late count, each table row of that supplier with days late equal to the difference of its dates; the native filter is one select
#           on supplier whose scope leaves out the ranked chart; a PUT of a chart, dataset or database, a POST of a chart, a DELETE of the
#           dashboard, SQL Lab and the list of databases are refused (401 or 403) and no changed_on moves; Public holds exactly database.py's
#           fixed list and the access to the report's dataset; a TEMPORAL_RANGE 2026-11-01 : 2026-12-01 on delivered (DATE) and on actualShipDate
#           (%DateTime) counts what the instance counts (DW-187); the Chromium spec browser/supplier-report.spec.ts passes; a second
#           import leaves one dashboard, three charts, one report dataset and one database (admin's lists, by slug, title and table name);
#           with no BI password the step imports nothing;
#         - the QA stage of Story 8.6: the ranked chart's saved query with every row limit from 1 to the supplier count answers the highest
#           late counts of expected (and turned ascending the lowest), with the data checked to be one where a missing ORDER BY would show;
#           TEMPORAL_RANGE on one day (the busiest) on delivered and actualShipDate counts what the instance counts; as admin a scratch SQL
#           dataset over SC_Data.SupplyShipmentLine and a chart on it are made, and then a viewer with no account: lists only the report's
#           own charts and dashboard, gets 403 and no result on chart data of any other dataset (five result types), is sent to the sign-in
#           page by SQL Lab, the explorer and the lists of databases and datasets, is refused a sub-query, a column the dataset lacks and
#           SQL of their own in the report's dataset (a SQL metric or column, a WHERE or HAVING clause: superset_config.py's rule), and is
#           refused 15 changing or reading calls on datasets, dashboards, databases, imports, exports and SQL Lab; admin's bearer token alone
#           is answered as Public on a dataset that Public cannot read, a garbled token is refused, admin's token with no CSRF token changes
#           nothing; admin's SQL Lab refuses DML; the ids of dashboards, charts, datasets and databases are the same after all of it; ocudocket_bi is also
#           refused INSERT, DELETE and UPDATE on the lines, DROP, TRUNCATE, ALTER, CREATE (-99) and GRANT (-112), and the three row counts
#           stay;
#         - Superset started with an empty SUPERSET_SECRET_KEY refuses with one plain line and exit 1;
#         - a restore of the stack, and then, once the status call answers, the ranked chart answers the same rows;
#         - none of the three generated values stands in the second install's output, in the logs of both services, or in the
#           container's /durable/ocudocket/log (grep -F -f over a scratch file; only counts are printed, and a failure line drops
#           every line that holds a value).
#         It prints bi_up_seconds= (the up --bi) and bi_seconds= (the whole case), and removes the stack at the end.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname="bi$$"
  trap 'bash "$stack" down --name "$sname" >/dev/null 2>&1; cleanup' EXIT
  checkout_web="$(cd "$(dirname "$0")/.." && pwd)/web"
  [ -x "$checkout_web/node_modules/.bin/playwright" ] || { echo "install-tier: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium" >&2; exit 2; }
  bi_t0=$SECONDS
  pw=ocudocket

  up_out=$(bash "$stack" up --bi --env OCUDOCKET_STEPS=1 --name "$sname" --from "$tree" 2>&1)
  up_rc=$?
  bi_up_seconds=$((SECONDS - bi_t0))
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  bi_url=$(stack_field "$up_out" bi_url)
  # masked: standard input without the lines that hold one of the three generated values of the stack's .env (all lines when it has
  # none), so that a failure line never prints a value.
  masked() {
    (umask 077; sed -n -e 's/^SUPERSET_SECRET_KEY=//p' -e 's/^SUPERSET_ADMIN_PASSWORD=//p' -e 's/^OCUDOCKET_BI_PASSWORD=//p' "$sdir/.env" 2>/dev/null | grep . > "$scratch/bi-mask")
    grep -v -F -f "$scratch/bi-mask"
  }
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$bi_url" ]; then
    pass "bi: ci/stack.sh up --bi started the stack ($bi_up_seconds s): $bi_url"
  else
    fail "bi: ci/stack.sh up --bi exit $up_rc: $(printf '%s\n' "$up_out" | tail -n 8 | masked)"
    echo "bi_up_seconds=$bi_up_seconds"
    exit 1
  fi
  bport=$(env_value "$sdir" OCUDOCKET_BI_PORT)
  base_web="http://127.0.0.1:$sport"

  # The values: three lines in a private scratch file, matched with grep -F -f. A value is never in an argument, a log or an output.
  umask 077
  values="$scratch/bi-values"
  : > "$values"
  for name in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do
    env_value "$sdir" "$name" >> "$values"
  done
  # leaked <text>: the number of the three values that the text holds (0 is the answer a check wants).
  leaked() { printf '%s\n' "$1" | grep -c -F -f "$values"; }
  # env_secret <name>: the value of that secret of the stack's .env, for a pipe into a command that reads it from standard input.
  env_secret() { env_value "$sdir" "$1"; }
  hex_ok=1
  while IFS= read -r value; do
    case $value in *[!0-9a-f]* | '') hex_ok=0 ;; esac
    [ "${#value}" -eq 64 ] || hex_ok=0
  done < "$values"
  distinct=$(sort -u "$values" | wc -l | tr -d ' ')
  mode=$(ls -l "$sdir/.env" | cut -c1-10)
  if [ "$(env_value "$sdir" COMPOSE_PROFILES)" = bi ] && [ "$bport" -ge 24000 ] 2>/dev/null && [ "$bport" -le 24999 ] && [ "$bport" != "$sport" ] \
    && [ "$hex_ok" = 1 ] && [ "$distinct" = 3 ] && [ "$mode" = "-rw-------" ]; then
    pass "bi: .env holds COMPOSE_PROFILES=bi, the BI port $bport, three distinct 64-hex secrets, and is mode 600"
  else
    fail "bi: .env profile '$(env_value "$sdir" COMPOSE_PROFILES)', BI port '$bport', hex $hex_ok, distinct $distinct, mode $mode"
  fi

  # The container: running and healthy, published on 127.0.0.1 only, and its packages.
  line=$(cd "$sdir" && docker compose ps --all --format '{{.State}} {{.Health}}' superset </dev/null)
  published=$(cd "$sdir" && docker compose port superset 8088 </dev/null 2>/dev/null)
  if [ "$line" = "running healthy" ] && [ "$published" = "127.0.0.1:$bport" ]; then
    pass "bi: the superset container is running and healthy, published at $published only"
  else
    fail "bi: superset is '$line', published at '$published' (wanted 127.0.0.1:$bport)"
  fi
  versions=$(cd "$sdir" && docker compose exec -T superset python -c "import importlib.metadata as m; print(m.version('apache-superset'), m.version('sqlalchemy-iris'), m.version('ocudocket-superset'))" </dev/null 2>/dev/null | tr -d '\r')
  if [ "$versions" = "6.1.0 0.18.1 0.1.0" ]; then pass "bi: the image holds Superset 6.1.0, sqlalchemy-iris 0.18.1 and the engine spec 0.1.0"; else fail "bi: the image's packages read '$versions'"; fi
  ports=$(cd "$sdir" && docker compose ps --format '{{.Ports}}' </dev/null 2>/dev/null)
  if bi_ports_ok "$ports" "$sport"; then pass "bi: port 1972 of the instance is not published (the listing holds the web port $sport)"; else fail "bi: port 1972 is published, or the listing lacks the web port: ${ports//$'\n'/ | }"; fi

  # A second ./install.sh in the stack: .env is as it was, the output prints the address and the account line and no value.
  cp "$sdir/.env" "$scratch/bi-env-before"
  second=$(cd "$sdir" && ./install.sh 2>&1 </dev/null)
  second_rc=$?
  if [ "$second_rc" -eq 0 ] && cmp -s "$sdir/.env" "$scratch/bi-env-before" && [ "$(ls -l "$sdir/.env" | cut -c1-10)" = "-rw-------" ] \
    && printf '%s\n' "$second" | grep -qx "  Superset:  http://localhost:$bport/" \
    && printf '%s\n' "$second" | grep -qx '  Superset user:  admin (its password is SUPERSET_ADMIN_PASSWORD in .env)' && [ "$(leaked "$second")" = 0 ]; then
    pass "bi: a second ./install.sh changes nothing in .env, prints the Superset address and the account line, and prints none of the three values (count 0)"
  else
    fail "bi: the second ./install.sh exit $second_rc, .env changed $(cmp -s "$sdir/.env" "$scratch/bi-env-before" && echo no || echo yes), values printed $(leaked "$second"): $(printf '%s\n' "$second" | grep -v '^Waiting, ' | tail -n 4 | masked)"
  fi

  # The instance's own figures, read in the stack's session: the day counts of actualShipDate, the row counts of the three tables, the
  # suppliers' names, the counts of the month's time range on delivered and actualShipDate, and the late shipments of each delivery day.
  session_lines "$sdir" SC > "$scratch/bi-days.txt" <<'COS'
Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT CAST(actualShipDate AS DATE) AS d, COUNT(*) AS n FROM SC_Data.SupplyShipment WHERE actualShipDate IS NOT NULL GROUP BY CAST(actualShipDate AS DATE)")
While rs.%Next() { Write !,"RES day ",$ZDate(rs.d,3)," ",rs.n }
Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.SupplyShipment")
Do rs.%Next() Write !,"RES count shipments ",rs.n
Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.Supplier")
Do rs.%Next() Write !,"RES count suppliers ",rs.n
Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.SupplyShipmentLine")
Do rs.%Next() Write !,"RES count lines ",rs.n
Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, name FROM SC_Data.Supplier ORDER BY uid")
While rs.%Next() { Write !,"RES supplier ",rs.uid,"|",rs.name }
Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.SupplyShipment WHERE actualTimeOfArrival IS NOT NULL AND (requestedTimeOfArrival IS NULL OR CAST(actualTimeOfArrival AS DATE) > CAST(requestedTimeOfArrival AS DATE)) AND CAST(actualTimeOfArrival AS DATE) >= {d '2026-11-01'} AND CAST(actualTimeOfArrival AS DATE) < {d '2026-12-01'}")
Do rs.%Next() Write !,"RES range delivered ",rs.n
Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.SupplyShipment WHERE actualShipDate >= {ts '2026-11-01 00:00:00'} AND actualShipDate < {ts '2026-12-01 00:00:00'}")
Do rs.%Next() Write !,"RES range shipped ",rs.n
Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT CAST(actualTimeOfArrival AS DATE) AS d, COUNT(*) AS n FROM SC_Data.SupplyShipment WHERE actualTimeOfArrival IS NOT NULL AND (requestedTimeOfArrival IS NULL OR CAST(actualTimeOfArrival AS DATE) > CAST(requestedTimeOfArrival AS DATE)) GROUP BY CAST(actualTimeOfArrival AS DATE)")
While rs.%Next() { Write !,"RES lateday ",$ZDate(rs.d,3)," ",rs.n }
COS
  sed -n 's/^RES lateday //p' "$scratch/bi-days.txt" > "$scratch/bi-late-days.txt"
  sed -n 's/^RES day //p' "$scratch/bi-days.txt" > "$scratch/bi-day-counts.txt"
  n_shipments=$(sed -n 's/^RES count shipments //p' "$scratch/bi-days.txt")
  n_suppliers=$(sed -n 's/^RES count suppliers //p' "$scratch/bi-days.txt")
  n_lines=$(sed -n 's/^RES count lines //p' "$scratch/bi-days.txt")
  sed -n 's/^RES supplier //p' "$scratch/bi-days.txt" > "$scratch/bi-supplier-names.txt"
  range_delivered=$(sed -n 's/^RES range delivered //p' "$scratch/bi-days.txt")
  range_shipped=$(sed -n 's/^RES range shipped //p' "$scratch/bi-days.txt")
  if [ "$(wc -l < "$scratch/bi-day-counts.txt" | tr -d ' ')" -gt 5 ] && [ "${n_shipments:-0}" -gt 0 ] && [ "${n_suppliers:-0}" -gt 0 ] && [ "${n_lines:-0}" -gt 0 ] \
    && [ "$(wc -l < "$scratch/bi-supplier-names.txt" | tr -d ' ')" = "$n_suppliers" ] && [ "${range_delivered:-0}" -gt 0 ] && [ "${range_shipped:-0}" -gt 0 ] 2>/dev/null; then
    pass "bi: the instance's own SQL gave $(wc -l < "$scratch/bi-day-counts.txt" | tr -d ' ') ship days, $n_shipments shipments, $n_lines shipment lines, $n_suppliers suppliers and the counts of the time range"
  else
    fail "bi: the instance's own counts could not be read: $(head -c 300 "$scratch/bi-days.txt")"
  fi

  # The status call: the as-of date and the dataset name the expected file.
  http "$scratch/bi-st.json" -u "sam:$pw" "$surl/v1/status" >/dev/null
  as_of=$(json "$scratch/bi-st.json" 'j["asOf"]')
  dataset=$(json "$scratch/bi-st.json" 'j["dataset"]')
  expected_file="$tree/expected/$dataset/$as_of/step-1-engine.json"
  if [ -f "$expected_file" ]; then pass "bi: the expected figures are read from expected/$dataset/$as_of/step-1-engine.json of the tree under test"; else fail "bi: no expected file at expected/$dataset/$as_of/step-1-engine.json"; fi

  # The OcuOnTime tile of GET /v1/kpis as sam: the one reader of the product's KPIs. The report's late counts are compared with it.
  kpis_code=$(http "$scratch/bi-kpis.json" -u "sam:$pw" "$surl/v1/kpis")
  if [ "$kpis_code" = 200 ] && [ "$(json "$scratch/bi-kpis.json" 'len([i for i in j["data"] if i["id"] == "OcuOnTime"])')" = 1 ]; then
    pass "bi: GET /v1/kpis as sam answers 200 with the OcuOnTime tile"
  else
    fail "bi: GET /v1/kpis as sam answers $kpis_code, and the OcuOnTime tile is missing"
  fi

  # Superset's REST API: the connection, the report (as a viewer with no account), the ranked chart, every supplier, the time grains,
  # the time range and SQL Lab. The script prints PASS and FAIL lines and never a secret. The ranked rows are written to the file
  # named by its last argument, for the restore row.
  bi_rest() {
    BI_ENV="$sdir/.env" BI_EXPECTED="$expected_file" BI_DAYS="$scratch/bi-day-counts.txt" BI_UUID="$tree/superset/sco-data.uuid" BI_SUPPLIERS="$n_suppliers" \
      BI_NAMES="$scratch/bi-supplier-names.txt" BI_KPIS="$scratch/bi-kpis.json" BI_RANGE_DELIVERED="$range_delivered" BI_RANGE_SHIPPED="$range_shipped" BI_LATE_DAYS="$scratch/bi-late-days.txt" \
      python3 -I - "$bport" "$1" "$2" <<'PY'
import datetime, json, os, re, sys, time, urllib.error, urllib.parse, urllib.request, http.cookiejar

port, mode, rows_file = sys.argv[1], sys.argv[2], sys.argv[3]
env = dict(line.rstrip("\n").split("=", 1) for line in open(os.environ["BI_ENV"]) if "=" in line)
base = "http://127.0.0.1:%s" % port
jar = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar))
failed = []


def say(ok, text):
    print(("PASS " if ok else "FAIL ") + text)
    if not ok:
        failed.append(text)


def call(method, path, body=None, headers=None, who=None, tries=5):
    """One request. Superset answers 429 past 50 requests a second from one address; such an answer is waited out and sent again."""
    head = {"Content-Type": "application/json"} if body is not None else {}
    head.update(headers or {})
    data = json.dumps(body).encode() if body is not None else None
    request = urllib.request.Request(base + path, data=data, method=method, headers=head)
    try:
        answer = (who or opener).open(request, timeout=120)
        raw = answer.read()
        try:
            return answer.status, json.loads(raw or b"null")
        except ValueError:
            return answer.status, {"raw": raw[:200].decode("utf-8", "replace")}
    except urllib.error.HTTPError as error:
        if error.code == 429 and tries > 1:
            time.sleep(1)
            return call(method, path, body, headers, who, tries - 1)
        raw = error.read()
        try:
            return error.code, json.loads(raw)
        except ValueError:
            return error.code, {"raw": raw[:200].decode("utf-8", "replace")}


def form_token(who):
    """The CSRF token of Superset's sign-in page, which it hands to anyone, read with the opener who."""
    page = who.open(base + "/login/", timeout=60).read().decode("utf-8", "replace")
    found = re.search(r'name="csrf_token"[^>]*value="([^"]+)"|value="([^"]+)"[^>]*name="csrf_token"', page)
    return (found.group(1) or found.group(2)) if found else ""


# The sign-in: admin signs in with the generated password; a wrong password does not.
status, answer = call("POST", "/api/v1/security/login", {"username": "admin", "password": "wrong-" + env["SUPERSET_ADMIN_PASSWORD"][:8], "provider": "db", "refresh": True})
wrong_refused = status in (401, 403)
status, answer = call("POST", "/api/v1/security/login", {"username": "admin", "password": env["SUPERSET_ADMIN_PASSWORD"], "provider": "db", "refresh": True})
if status != 200 or "access_token" not in answer:
    say(False, "bi: admin does not sign in to Superset (HTTP %s)" % status)
    sys.exit(0)
say(wrong_refused, "bi: admin signs in with the generated password (200), and a wrong password is refused")
head = {"Authorization": "Bearer " + answer["access_token"]}
status, answer = call("GET", "/api/v1/security/csrf_token/", headers=head)
head["X-CSRFToken"] = answer.get("result", "")
head["Referer"] = base + "/"
# The role Public holds can_read on Chart and Dashboard, and Superset serves a call whose endpoint Public may use as the anonymous
# role, whatever token it carries. So the case also signs in with the login form (the cookie jar is admin's), and its calls are admin's.
form = urllib.parse.urlencode({"username": "admin", "password": env["SUPERSET_ADMIN_PASSWORD"], "csrf_token": form_token(opener)}).encode()
opener.open(urllib.request.Request(base + "/login/", data=form, method="POST"), timeout=60)
status, answer = call("GET", "/api/v1/security/csrf_token/", headers=head)
head["X-CSRFToken"] = answer.get("result", "")

# The expected late counts: delivered minus on-time for each supplier, from the expected file of the tree under test.
figures = json.load(open(os.environ["BI_EXPECTED"]))["figures"]
expected = {}
for name, value in figures.items():
    match = re.match(r"^on-time\.(.+)\.delivered$", name)
    if match:
        expected[match.group(1).upper()] = int(value) - int(figures["on-time.%s.on-time" % match.group(1)])
suppliers = int(os.environ["BI_SUPPLIERS"])

# The connection SCO data.
status, answer = call("GET", "/api/v1/database/", headers=head)
databases = answer.get("result", []) if status == 200 else []
want_uuid = open(os.environ["BI_UUID"]).read().strip()
found = [d for d in databases if d.get("database_name") == "SCO data"]
good = len(databases) == 1 and len(found) == 1 and found[0].get("backend") == "iris" and found[0].get("allow_dml") is False and found[0].get("allow_file_upload") is False
dbid = found[0]["id"] if found else 0
status, detail = call("GET", "/api/v1/database/%d" % dbid, headers=head)
good = good and status == 200 and detail["result"].get("uuid") == want_uuid
say(good, "bi: the database SCO data is the only one, with the fixed UUID, the iris backend, allow_dml off and no file upload")
status, answer = call("GET", "/api/v1/database/%d/tables/?q=%s" % (dbid, urllib.parse.quote("(force:!f,schema_name:SC_Data)")), headers=head)
tables = sorted(t["value"] for t in answer.get("result", [])) if status == 200 else []
say(tables == ["Supplier", "SupplyShipment", "SupplyShipmentLine"], "bi: the connection works as ocudocket_bi and lists exactly the three tables Supplier, SupplyShipment and SupplyShipmentLine of SC_Data (%d listed)" % len(tables))
status, answer = call("GET", "/api/v1/database/available/", headers=head)
names = [d.get("name") for d in answer.get("databases", []) if d.get("engine") == "iris"] if status == 200 else []
say(names == ["InterSystems IRIS"], "bi: the engine spec of the iris engine is OcuDocket's (InterSystems IRIS)")

# The test dataset over SC_Data.SupplyShipment and its SQL metric "late".
LATE = "SUM(CASE WHEN actualTimeOfArrival IS NOT NULL AND CAST(actualTimeOfArrival AS DATE) > CAST(requestedTimeOfArrival AS DATE) THEN 1 ELSE 0 END)"
table = "ocd_bi_shipments"
status, answer = call("POST", "/api/v1/dataset/", {"database": dbid, "schema": "SC_Data", "table_name": table, "sql": "SELECT * FROM SC_Data.SupplyShipment"}, head)
if status == 201:
    dsid = answer["id"]
else:
    status, answer = call("GET", "/api/v1/dataset/?q=%s" % urllib.parse.quote("(filters:!((col:table_name,opr:eq,value:%s)))" % table), headers=head)
    dsid = answer["result"][0]["id"] if status == 200 and answer.get("result") else 0
status, answer = call("GET", "/api/v1/dataset/%d" % dsid, headers=head)
if status == 200 and "late" in [m["metric_name"] for m in answer["result"]["metrics"]]:
    status = 200
else:
    status, answer = call("PUT", "/api/v1/dataset/%d" % dsid, {"metrics": [{"metric_name": "late", "expression": LATE}]}, head)
say(dsid > 0 and status == 200, "bi: the test dataset over SC_Data.SupplyShipment has its SQL metric late (dataset %s)" % ("made" if dsid else "missing"))


def chart(query, dataset=None):
    body = {"datasource": {"id": dataset or dsid, "type": "table"}, "force": True, "queries": [query], "result_format": "json", "result_type": "full"}
    status, answer = call("POST", "/api/v1/chart/data", body, head)
    if status != 200:
        return status, None
    return status, answer["result"][0]


def ranked(limit):
    return chart({"columns": ["supplierId"], "metrics": ["late"], "orderby": [["late", False]], "row_limit": limit, "filters": []})


if mode in ("all", "ranked"):
    status, result = ranked(3)
    rows = result["data"] if result else []
    sql = result["query"] if result else ""
    shaped = bool(re.search(r"\bSELECT\s+TOP\s+3\b", sql)) and bool(re.search(r"\bGROUP BY\b.*\bORDER BY\b", sql, re.S)) and not re.search(r"\bLIMIT\b", sql, re.I)
    say(shaped, "bi: the ranked chart's executed SQL has TOP 3 and ORDER BY after GROUP BY and no LIMIT")
    top = sorted(expected.values(), reverse=True)[:3]
    mismatch = [(r["supplierId"], r["late"], expected.get(r["supplierId"])) for r in rows if expected.get(r["supplierId"]) != r["late"]]
    if rows and not mismatch and [r["late"] for r in rows] == top and len(rows) == 3:
        say(True, "bi: the ranked chart answers the 3 highest late counts, each equal to its supplier's delivered minus on-time of the expected file")
    else:
        say(False, "bi: the ranked chart's rows differ from expected (rows %s, expected top %s, mismatches %s)" % ([(r["supplierId"], r["late"]) for r in rows], top, mismatch))
    if mode == "all":
        open(rows_file, "w").write(json.dumps([(r["supplierId"], r["late"]) for r in rows]))
    else:
        before = json.load(open(rows_file))
        say(before and [(r["supplierId"], r["late"]) for r in rows] == [tuple(x) for x in before], "bi: after the restore the ranked chart answers the same rows")

if mode == "all":
    status, result = ranked(max(suppliers + 10, 100))
    rows = result["data"] if result else []
    values = [r["late"] for r in rows]
    wrong = [(r["supplierId"], r["late"], expected.get(r["supplierId"])) for r in rows if expected.get(r["supplierId"]) != r["late"]]
    missing = sorted(s for s, n in expected.items() if s not in {r["supplierId"] for r in rows})
    say(bool(rows) and not wrong and not missing and values == sorted(values, reverse=True),
        "bi: with a row limit above the supplier count every supplier's late count equals its expected count, in non-increasing order (%d rows; wrong %s, missing %s)" % (len(rows), wrong, missing))

    # The time grains, against the instance's own day counts.
    days = {}
    for line in open(os.environ["BI_DAYS"]):
        day, count = line.split()
        days[datetime.date.fromisoformat(day)] = int(count)
    start = {
        "P1D": lambda d: d,
        "P1W": lambda d: d - datetime.timedelta(days=d.weekday()),
        "P1M": lambda d: d.replace(day=1),
        "P1Y": lambda d: d.replace(month=1, day=1),
    }
    def whole_day(value):
        if isinstance(value, (int, float)):
            return float(value) % 86400000 == 0
        text = str(value)
        return len(text) <= 10 or text[11:19] == "00:00:00"

    for grain, bucket in start.items():
        want = {}
        for day, count in days.items():
            want[bucket(day)] = want.get(bucket(day), 0) + count
        status, result = chart({"columns": [{"timeGrain": grain, "columnType": "BASE_AXIS", "sqlExpression": "actualShipDate", "label": "actualShipDate", "expressionType": "SQL"}],
                                "metrics": [{"expressionType": "SQL", "sqlExpression": "COUNT(*)", "label": "n"}], "orderby": [], "row_limit": 100000, "filters": []})
        got = {}
        rows_n = 0
        whole = True
        if result:
            for row in result["data"]:
                value = row["actualShipDate"]
                if value is None:
                    continue
                rows_n += 1
                whole = whole and whole_day(value)
                stamp = datetime.datetime.fromtimestamp(float(value) / 1000, datetime.timezone.utc).date() if isinstance(value, (int, float)) else datetime.date.fromisoformat(str(value)[:10])
                got[stamp] = got.get(stamp, 0) + int(row["n"])
        first = next((k for k in sorted(set(want) | set(got)) if want.get(k) != got.get(k)), None)
        say(result is not None and first is None and want and rows_n == len(got) and whole,
            "bi: time grain %s: %d bucket(s), one row each (%d rows), each a whole day, each bucket start and count equal the instance's own day counts grouped the same way%s" % (grain, len(got), rows_n, "" if first is None else " (first bucket that differs: %s, instance %s, Superset %s)" % (first, want.get(first), got.get(first))))

    # The series limit: a time series by month with one series for each supplier, limited to the 2 suppliers with the most late
    # shipments. Superset ranks the series in a subquery with TOP; without its ORDER BY, TOP keeps any 2.
    status, result = chart({"columns": [{"timeGrain": "P1M", "columnType": "BASE_AXIS", "sqlExpression": "actualShipDate", "label": "actualShipDate", "expressionType": "SQL"}, "supplierId"],
                            "series_columns": ["supplierId"], "series_limit": 2, "series_limit_metric": "late", "metrics": ["late"], "orderby": [["late", False]], "row_limit": 10000, "filters": []})
    series = sorted({r["supplierId"] for r in result["data"]}) if result else []
    others = [n for supplier, n in expected.items() if supplier not in series]
    say(len(series) == 2 and bool(others) and min(expected.get(supplier, -1) for supplier in series) >= max(others),
        "bi: a series limit of 2 keeps the 2 suppliers with the most late shipments of the expected file (%s)" % series)

    # SQL Lab: a query with TOP and ORDER BY parses under the Teradata mapping and runs.
    status, answer = call("POST", "/api/v1/sqllab/execute/", {"database_id": dbid, "sql": "SELECT TOP 2 supplierId, COUNT(*) AS n FROM SC_Data.SupplyShipment GROUP BY supplierId ORDER BY n DESC", "runAsync": False, "schema": "SC_Data", "client_id": "ocdbi001", "queryLimit": 100, "ctas_method": "TABLE"}, head)
    say(status == 200 and len(answer.get("data", [])) == 2, "bi: a SQL Lab query with TOP and ORDER BY runs and answers 2 rows (HTTP %s)" % status)

# ---- Story 8.6: the report, read by a viewer with no account (a cookie jar of its own and no token) and, where it is said, as admin.
anon = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))


def viewer(method, path, body=None):
    return call(method, path, body, who=anon)


names = {}
for line in open(os.environ["BI_NAMES"]):
    uid, name = line.rstrip("\n").split("|", 1)
    names[uid.upper()] = name
late_by_name = {names[uid]: n for uid, n in expected.items() if uid in names}
tile_late = {}
kpis = json.load(open(os.environ["BI_KPIS"]))["data"]
for item in kpis:
    if item.get("id") == "OcuOnTime":
        for row in item.get("rows", []):
            tile_late[row["name"]] = int(row["counts"]["total"]["value"]) - int(row["counts"]["count"]["value"])
SLUG = "late-shipments"


def report_parts():
    """The dashboard, its charts by title and its datasets as a viewer with no account reads them."""
    status, shown = viewer("GET", "/api/v1/dashboard/%s" % SLUG)
    status_c, charts = viewer("GET", "/api/v1/dashboard/%s/charts" % SLUG)
    status_d, datasets = viewer("GET", "/api/v1/dashboard/%s/datasets" % SLUG)
    return (status, shown.get("result", {}) if status == 200 else {}, status_c,
            {c["slice_name"]: c["id"] for c in charts.get("result", [])} if status_c == 200 else {},
            status_d, datasets.get("result", []) if status_d == 200 else [])


RANKED, WEEKLY, TABLE = "Late shipments by supplier", "Late shipments by week of delivery", "Late shipments"

if mode in ("all", "repeat"):
    status, shown, status_c, by_title, status_d, sets = report_parts()
    missing = []
    if status != 200 or shown.get("dashboard_title") != "Late supplier shipments" or shown.get("published") is not True:
        missing.append("the dashboard %s (HTTP %s)" % (SLUG, status))
    if sorted(by_title) != sorted([RANKED, WEEKLY, TABLE]):
        missing.append("the three charts (HTTP %s, %s)" % (status_c, sorted(by_title)))
    if len(sets) != 1 or not str(sets[0].get("sql") or "").strip() or sets[0].get("table_name") != "late_supplier_shipments":
        missing.append("the one SQL dataset (HTTP %s, %d datasets, sql %s)" % (status_d, len(sets), [bool(str(d.get("sql") or "").strip()) for d in sets]))
    if mode == "all":
        say(not missing, "bi: with no sign-in the dashboard late-shipments answers 200 with its title, three charts and one dataset that is a SQL (virtual) dataset%s" % ("" if not missing else " (missing: %s)" % "; ".join(missing)))
    else:
        listed = {kind: call("GET", "/api/v1/%s/?q=(page_size:100)" % kind, headers=head)[1].get("result", []) for kind in ("dashboard", "chart", "dataset")}
        counts = (len(listed["dashboard"]), sum(c.get("slice_name") in (RANKED, WEEKLY, TABLE) for c in listed["chart"]), sum(d.get("table_name") == "late_supplier_shipments" for d in listed["dataset"]))
        say(not missing and counts == (1, 3, 1), "bi: after a second import admin lists one dashboard, three charts of the report's titles and one report dataset %s%s" % (counts, "" if not missing else " (missing: %s)" % "; ".join(missing)))
        status, answer = call("GET", "/api/v1/database/", headers=head)
        databases = answer.get("result", []) if status == 200 else []
        found = [d for d in databases if d.get("database_name") == "SCO data"]
        status, answer = call("GET", "/api/v1/database/%d/tables/?q=%s" % (found[0]["id"] if found else 0, urllib.parse.quote("(force:!f,schema_name:SC_Data)")), headers=head)
        again = sorted(t["value"] for t in answer.get("result", [])) if status == 200 else []
        say(len(databases) == 1 and again == ["Supplier", "SupplyShipment", "SupplyShipmentLine"],
            "bi: after a second import SCO data is still the only database and still lists its three tables (%d databases)" % len(databases))

if mode == "all":
    ranked_id, weekly_id, table_id = by_title[RANKED], by_title[WEEKLY], by_title[TABLE]
    report_ds = sets[0]["id"]

    # The ranked chart, as saved: TOP and ORDER BY ... DESC and no LIMIT, and every supplier's count equals expected and the tile.
    status, answer = viewer("GET", "/api/v1/chart/%d/data/" % ranked_id)
    result = answer["result"][0] if status == 200 else {}
    sql = result.get("query", "")
    rows = result.get("data", [])
    shaped = bool(re.search(r"\bSELECT\s+TOP\s+\d+\b", sql)) and bool(re.search(r"\bORDER BY\b.*\bDESC\b", sql, re.S)) and not re.search(r"\bLIMIT\b", sql, re.I)
    got = {r["supplier"]: r["Late shipments"] for r in rows}
    wrong = [(name, got.get(name), late_by_name.get(name), tile_late.get(name)) for name in sorted(set(late_by_name) | set(tile_late) | set(got))
             if not (got.get(name) == late_by_name.get(name) == tile_late.get(name))]
    values = [r["Late shipments"] for r in rows]
    say(status == 200 and shaped and not wrong and len(rows) == len(late_by_name) == suppliers and values == sorted(values, reverse=True),
        "bi: the ranked chart read with no sign-in has TOP and ORDER BY DESC and no LIMIT, and each of the %d suppliers' late counts equals expected and the OcuOnTime tile, in non-increasing order%s" % (
            len(late_by_name), "" if not wrong and shaped else " (HTTP %s, shaped %s; supplier, Superset, expected, tile: %s)" % (status, shaped, wrong)))

    # Sorted before TOP: the saved query with a row limit of 3.
    status, answer = viewer("GET", "/api/v1/chart/%d" % ranked_id)
    saved = json.loads(answer["result"]["query_context"]) if status == 200 else None
    top3 = []
    sql3 = ""
    if saved:
        saved["queries"][0]["row_limit"] = 3
        saved["force"] = True
        status, answer = viewer("POST", "/api/v1/chart/data", saved)
        if status == 200:
            top3 = [r["Late shipments"] for r in answer["result"][0]["data"]]
            sql3 = answer["result"][0]["query"]
    say(top3 == sorted(late_by_name.values(), reverse=True)[:3] and bool(re.search(r"\bSELECT\s+TOP\s+3\b", sql3)),
        "bi: the ranked chart's saved query with a row limit of 3 answers the 3 highest late counts of expected (got %s)" % top3)

    # Pick a supplier: the weekly chart and the table, with the filter of the native filter.
    problems = []
    for name, late in sorted(late_by_name.items()):
        parts = {}
        for key, chart_id in (("weekly", weekly_id), ("table", table_id)):
            status, answer = viewer("GET", "/api/v1/chart/%d" % chart_id)
            query_context = json.loads(answer["result"]["query_context"])
            query_context["queries"][0]["filters"] = list(query_context["queries"][0].get("filters", [])) + [{"col": "supplier", "op": "IN", "val": [name]}]
            query_context["force"] = True
            status, answer = viewer("POST", "/api/v1/chart/data", query_context)
            parts[key] = answer["result"][0]["data"] if status == 200 else None
        if parts["weekly"] is None or parts["table"] is None:
            problems.append("%s: no answer" % name)
            continue
        weekly_sum = sum(r["Late shipments"] for r in parts["weekly"])
        wrong_rows = [r for r in parts["table"] if r["supplier"] != name]
        bad_days = [r for r in parts["table"] if not (r["daysLate"] >= 1 and r["daysLate"] == (datetime.date.fromisoformat(str(r["delivered"])[:10]) - datetime.date.fromisoformat(str(r["requestedDelivery"])[:10])).days)]
        no_order = [r for r in parts["table"] if not r.get("purchaseOrder")]
        if weekly_sum != late or len(parts["table"]) != late or wrong_rows or bad_days or no_order:
            problems.append("%s: weekly %s, table %d rows, expected %s, other suppliers %d, wrong days %d, no order %d" % (name, weekly_sum, len(parts["table"]), late, len(wrong_rows), len(bad_days), len(no_order)))
    say(not problems and len(late_by_name) == suppliers,
        "bi: for each of the %d suppliers the weekly chart's buckets sum to its late count and the table has that many rows, each of that supplier with its purchase order and days late equal to the difference of its two dates%s" % (
            len(late_by_name), "" if not problems else " (%s)" % "; ".join(problems)))

    # The dashboard's native filter: one select on supplier of the report dataset, the ranked chart outside its scope.
    status, shown = viewer("GET", "/api/v1/dashboard/%s" % SLUG)
    filters = json.loads(shown["result"]["json_metadata"]).get("native_filter_configuration", []) if status == 200 else []
    one = filters[0] if len(filters) == 1 else {}
    scope = one.get("scope", {})
    say(len(filters) == 1 and one.get("filterType") == "filter_select" and one.get("name") == "Supplier"
        and [(t.get("datasetId"), t.get("column", {}).get("name")) for t in one.get("targets", [])] == [(report_ds, "supplier")]
        and scope.get("excluded") == [ranked_id] and weekly_id not in scope.get("excluded", []) and table_id not in scope.get("excluded", []),
        "bi: the dashboard has one native select filter Supplier on the column supplier of the report dataset, and its scope leaves out the ranked chart (%s)" % scope)

    # Time-range filters (DW-187): the instance's own counts for [2026-11-01, 2026-12-01).
    def counted(dataset, column):
        status, result = chart({"columns": [], "metrics": [{"expressionType": "SQL", "sqlExpression": "COUNT(*)", "label": "n"}], "orderby": [], "row_limit": 10,
                                "filters": [{"col": column, "op": "TEMPORAL_RANGE", "val": "2026-11-01 : 2026-12-01"}]}, dataset)
        if not result:
            return None, "HTTP %s" % status
        return (result["data"][0]["n"] if result["data"] else None), result["query"][result["query"].rfind("WHERE"):].replace("\n", " ")[:200]

    n_delivered, where_delivered = counted(report_ds, "delivered")
    say(n_delivered == int(os.environ["BI_RANGE_DELIVERED"]) > 0,
        "bi: a TEMPORAL_RANGE filter 2026-11-01 : 2026-12-01 on delivered (DATE) counts what the instance counts (Superset %s, instance %s; %s)" % (n_delivered, os.environ["BI_RANGE_DELIVERED"], where_delivered))
    n_shipped, where_shipped = counted(None, "actualShipDate")
    say(n_shipped == int(os.environ["BI_RANGE_SHIPPED"]) > 0,
        "bi: a TEMPORAL_RANGE filter 2026-11-01 : 2026-12-01 on actualShipDate (%%DateTime) counts what the instance counts (Superset %s, instance %s; %s)" % (n_shipped, os.environ["BI_RANGE_SHIPPED"], where_shipped))

    # What the browser spec is told: the supplier with the most late shipments and its count, from expected.
    best = max(late_by_name, key=lambda name: late_by_name[name])
    print("BROWSER_SUPPLIER=%s" % best)
    print("BROWSER_LATE=%d" % late_by_name[best])
    print("BROWSER_SUPPLIERS=%d" % len([n for n in late_by_name.values() if n > 0]))

if mode == "attempts":
    # A viewer with no account is refused every change. The anonymous session first takes the CSRF token that Superset's own sign-in
    # page hands to anyone, so that each attempt reaches the permission check and is not turned away for a missing token.
    status, shown, status_c, by_title, status_d, sets = report_parts()
    token = form_token(anon)
    ranked_id, report_ds = by_title.get(RANKED, 0), (sets[0]["id"] if sets else 0)
    attempts = (
        ("PUT chart", "PUT", "/api/v1/chart/%d" % ranked_id, {"slice_name": "changed"}),
        ("PUT dataset", "PUT", "/api/v1/dataset/%d" % report_ds, {"description": "changed"}),
        ("PUT database", "PUT", "/api/v1/database/%d" % dbid, {"expose_in_sqllab": False}),
        ("POST chart", "POST", "/api/v1/chart/", {"slice_name": "new", "datasource_id": report_ds, "datasource_type": "table", "viz_type": "table"}),
        ("DELETE dashboard", "DELETE", "/api/v1/dashboard/%s" % SLUG, None),
        ("POST sqllab/execute", "POST", "/api/v1/sqllab/execute/", {"database_id": dbid, "sql": "SELECT 1", "runAsync": False, "client_id": "ocdbi002"}),
        ("GET database", "GET", "/api/v1/database/", None),
    )
    codes = {label: call(method, path, body, headers={"X-CSRFToken": token, "Referer": base + "/"}, who=anon)[0] for label, method, path, body in attempts}
    say(bool(token) and bool(ranked_id) and bool(report_ds) and all(code in (401, 403) for code in codes.values()),
        "bi: a viewer with no account, holding the sign-in page's CSRF token, is refused every change and SQL Lab (%s)" % ", ".join("%s %s" % (label, code) for label, code in codes.items()))

# ---- Story 8.6, QA stage: the ranked chart sorted before TOP, the time range on a day, what a viewer with no account cannot read or
# change, and what a call with only a bearer token cannot change.
def text_of(answer):
    return json.dumps(answer)[:400]


if mode == "scratch":
    # Made as admin: a SQL dataset over SC_Data.SupplyShipmentLine (a table the role reads, outside the report's dataset) and a saved
    # chart on it. The role Public has no access to either.
    status, answer = call("POST", "/api/v1/dataset/", {"database": dbid, "schema": "SC_Data", "table_name": "ocd_qa_lines", "sql": "SELECT * FROM SC_Data.SupplyShipmentLine"}, head)
    sid = answer.get("id", 0) if status == 201 else 0
    cid = 0
    if sid:
        context = {"datasource": {"id": sid, "type": "table"}, "force": False, "result_format": "json", "result_type": "full",
                   "queries": [{"columns": [], "metrics": [{"expressionType": "SQL", "sqlExpression": "COUNT(*)", "label": "n"}], "row_limit": 10}]}
        status, answer = call("POST", "/api/v1/chart/", {"slice_name": "ocd qa scratch", "datasource_id": sid, "datasource_type": "table", "viz_type": "table",
                                                         "params": json.dumps({"viz_type": "table", "datasource": "%d__table" % sid}), "query_context": json.dumps(context)}, head)
        cid = answer.get("id", 0) if status == 201 else 0
    say(bool(sid) and bool(cid), "bi: a scratch SQL dataset over SC_Data.SupplyShipmentLine and a saved chart on it are made as admin, outside the report (dataset %s, chart %s)" % (sid, cid))
    json.dump({"dataset": sid, "chart": cid}, open(rows_file, "w"))

if mode == "qa":
    status, shown, status_c, by_title, status_d, sets = report_parts()
    ranked_id = by_title.get(RANKED, 0)
    status, answer = viewer("GET", "/api/v1/chart/%d" % ranked_id)
    saved = json.loads(answer["result"]["query_context"]) if status == 200 else {}
    descending = sorted(late_by_name.values(), reverse=True)
    ascending = sorted(late_by_name.values())
    # The order the instance would give without an ORDER BY (a grouped query comes back in the collation order of its key) must be neither
    # the largest nor the smallest count first, or a missing ORDER BY could pass these rows by chance.
    natural = [late_by_name[name] for name in sorted(late_by_name, key=str.upper)]
    say(len(natural) >= 3 and natural[0] not in (descending[0], ascending[0]),
        "bi: the data lets the sort show: by supplier name the first late count (%s) is neither the largest (%s) nor the smallest (%s)" % (natural[:1], descending[:1], ascending[:1]))

    def ranked_with(limit, flip):
        context = json.loads(json.dumps(saved))
        context["force"] = True
        context["queries"][0]["row_limit"] = limit
        if flip:
            context["queries"][0]["orderby"] = [[order[0], True] for order in context["queries"][0]["orderby"]]
        status, answer = viewer("POST", "/api/v1/chart/data", context)
        if status != 200:
            return [], ""
        return [row["Late shipments"] for row in answer["result"][0]["data"]], answer["result"][0]["query"]

    problems = []
    for limit in range(1, len(descending) + 1):
        values, sql = ranked_with(limit, False)
        if values != descending[:limit] or not re.search(r"\bSELECT\s+TOP\s+%d\b" % limit, sql) or not re.search(r"\bORDER BY\b[^;]*\bDESC\b", sql):
            problems.append("limit %d: %s" % (limit, values))
    say(bool(saved) and len(descending) >= 3 and not problems, "bi: the ranked chart's saved query with each row limit from 1 to %d answers that many of the highest late counts of expected, with TOP and ORDER BY ... DESC%s" % (len(descending), "" if not problems else " (%s)" % "; ".join(problems)))
    problems = []
    for limit in (1, 3):
        values, sql = ranked_with(limit, True)
        if values != ascending[:limit] or not re.search(r"\bSELECT\s+TOP\s+%d\b" % limit, sql) or not re.search(r"\bORDER BY\b[^;]*\bASC\b", sql):
            problems.append("limit %d: %s" % (limit, values))
    say(bool(saved) and len(ascending) >= 3 and not problems, "bi: the same saved query turned ascending, with a row limit of 1 and of 3, answers the lowest late counts of expected, so the sort follows the query and is applied before TOP%s" % ("" if not problems else " (%s)" % "; ".join(problems)))

    # Time range (DW-187) on one day, the busiest one: the instance's own counts for [day, day + 1) on delivered (DATE) and actualShipDate.
    late_days = {}
    for line in open(os.environ["BI_LATE_DAYS"]):
        day, count = line.split()
        late_days[datetime.date.fromisoformat(day)] = int(count)
    ship_days = {}
    for line in open(os.environ["BI_DAYS"]):
        day, count = line.split()
        ship_days[datetime.date.fromisoformat(day)] = int(count)

    def range_count(dataset, column, day):
        text = "%s : %s" % (day.isoformat(), (day + datetime.timedelta(days=1)).isoformat())
        status, result = chart({"columns": [], "metrics": [{"expressionType": "SQL", "sqlExpression": "COUNT(*)", "label": "n"}], "orderby": [], "row_limit": 10,
                                "filters": [{"col": column, "op": "TEMPORAL_RANGE", "val": text}]}, dataset)
        if not result:
            return None, "HTTP %s" % status
        return (result["data"][0]["n"] if result["data"] else None), result["query"][result["query"].rfind("WHERE"):].replace("\n", " ")[:200]

    late_day = min((d for d, n in late_days.items() if n == max(late_days.values())), default=None)
    ship_day = min((d for d, n in ship_days.items() if n == max(ship_days.values())), default=None)
    got, where = range_count(sets[0]["id"], "delivered", late_day) if late_day and sets else (None, "no day")
    say(late_day is not None and got == late_days[late_day] > 1,
        "bi: a TEMPORAL_RANGE filter of one day (%s : the next day) on delivered counts what the instance counts (Superset %s, instance %s; %s)" % (late_day, got, late_days.get(late_day), where))
    got, where = range_count(dsid, "actualShipDate", ship_day) if ship_day else (None, "no day")
    say(ship_day is not None and got == ship_days[ship_day] > 1,
        "bi: a TEMPORAL_RANGE filter of one day (%s : the next day) on actualShipDate counts what the instance counts (Superset %s, instance %s; %s)" % (ship_day, got, ship_days.get(ship_day), where))

if mode == "deny":
    scratch_ids = json.load(open(rows_file))
    sid, scratch_chart = scratch_ids["dataset"], scratch_ids["chart"]
    status, shown, status_c, by_title, status_d, sets = report_parts()
    report_ds = sets[0]["id"] if sets else 0
    report_charts = sorted(by_title.values())
    token = form_token(anon)
    ahead = {"X-CSRFToken": token, "Referer": base + "/"}

    def census():
        out = {}
        for key, path in (("dashboards", "/api/v1/dashboard/"), ("charts", "/api/v1/chart/"), ("datasets", "/api/v1/dataset/"), ("databases", "/api/v1/database/")):
            status, answer = call("GET", path, headers=head)
            out[key] = sorted(answer.get("ids", [])) if status == 200 else None
        return out

    before = census()
    say(all(before.values()) and scratch_chart in before["charts"] and sid in before["datasets"],
        "bi: admin lists %d dashboard(s), %d chart(s), %d dataset(s) and %d database(s), the scratch ones among them" % tuple(len(before[k] or []) for k in ("dashboards", "charts", "datasets", "databases")))

    # 1. Reads outside the report. The viewer sees the report's own objects and nothing else.
    status, answer = viewer("GET", "/api/v1/chart/")
    charts_seen = sorted(answer.get("ids", [])) if status == 200 else None
    status_d2, answer_d = viewer("GET", "/api/v1/dashboard/")
    status_s, answer_s = viewer("GET", "/api/v1/chart/%d" % scratch_chart)
    status_t, answer_t = viewer("GET", "/api/v1/chart/%d/data/" % scratch_chart)
    status_ds, _ = viewer("GET", "/api/v1/dataset/%d" % sid)
    status_dl, _ = viewer("GET", "/api/v1/dataset/")
    say(charts_seen == report_charts and status_d2 == 200 and len(answer_d.get("ids", [])) == 1 and status_s == 404 and status_t == 404 and status_ds == 401 and status_dl == 401,
        "bi: a viewer with no account lists only the report's own %d charts and its one dashboard; the scratch chart answers %s and %s, the scratch dataset %s, the list of datasets %s" % (len(report_charts), status_s, status_t, status_ds, status_dl))
    problems = []
    for label, dataset, column in (("scratch dataset over SupplyShipmentLine", sid, "purchaseOrderId"), ("test dataset over SupplyShipment", dsid, "supplierId")):
        for result_type in ("full", "query", "samples", "results", "columns"):
            body = {"datasource": {"id": dataset, "type": "table"}, "force": True, "result_format": "json", "result_type": result_type,
                    "queries": [{"columns": [column], "metrics": [], "row_limit": 10}]}
            status, answer = viewer("POST", "/api/v1/chart/data", body)
            if status != 403 or "result" in answer:
                problems.append("%s %s: HTTP %s" % (label, result_type, status))
    say(not problems, "bi: a viewer with no account asking chart data of a dataset other than the report's, by one of its column names (two of them, five result types each), is refused with 403 and gets no result%s" % ("" if not problems else " (%s)" % "; ".join(problems)))
    problems = []
    for path in ("/sqllab/", "/explore/?datasource_type=table&datasource_id=%d" % report_ds, "/databaseview/list/", "/tablemodelview/list/"):
        try:
            where = anon.open(base + path, timeout=60).geturl()
        except urllib.error.HTTPError as error:
            where = "HTTP %d" % error.code
        if "/login/" not in where:
            problems.append("%s -> %s" % (path, where))
    where = anon.open(base + "/superset/dashboard/%s/" % SLUG, timeout=60).geturl()
    say(not problems and "/login/" not in where,
        "bi: SQL Lab, the explorer and the lists of databases and datasets send a viewer with no account to the sign-in page, and the report's page does not%s" % ("" if not problems else " (%s)" % "; ".join(problems)))

    # 2. The report's own dataset is no door to SQL of the viewer's own: superset_config.py's rule refuses (403) every SQL expression
    #    that is not a column name of the dataset and every WHERE or HAVING text, and a column the dataset lacks is not read.
    def ask(query):
        body = {"datasource": {"id": report_ds, "type": "table"}, "force": True, "result_format": "json", "result_type": "full", "queries": [query]}
        status, answer = viewer("POST", "/api/v1/chart/data", body)
        return status, answer
    refused = []
    for label, query in (
        ("a sub-query in a metric", {"columns": [], "metrics": [{"expressionType": "SQL", "sqlExpression": "(SELECT COUNT(*) FROM SC_Data.Supplier)", "label": "x"}], "row_limit": 3}),
        ("a sub-query in a column", {"columns": [{"expressionType": "SQL", "sqlExpression": "(SELECT MAX(name) FROM SC_Data.Supplier)", "label": "x"}], "metrics": [], "row_limit": 3}),
        ("a sub-query in a filter", {"columns": ["supplier"], "metrics": [], "row_limit": 3, "filters": [{"col": {"expressionType": "SQL", "sqlExpression": "supplier IN (SELECT name FROM SC_Data.Supplier)", "label": "f"}, "op": "==", "val": 1}]}),
        ("a sub-query in WHERE", {"columns": ["supplier"], "metrics": [], "row_limit": 3, "extras": {"where": "supplier IN (SELECT name FROM SC_Data.Supplier)"}}),
        ("a column the dataset lacks", {"columns": ["hoursDelayed"], "metrics": [], "row_limit": 3}),
    ):
        status, answer = ask(query)
        if status not in (400, 403) or "result" in answer:
            refused.append("%s: HTTP %s %s" % (label, status, text_of(answer)[:120]))
    say(not refused and bool(report_ds), "bi: with no account, a sub-query in a metric, a column, a filter or WHERE, and a column the report's dataset lacks, are refused (400 or 403) and read nothing%s" % ("" if not refused else " (%s)" % "; ".join(refused)))
    refused = []
    free = lambda text: {"expressionType": "SQL", "sqlExpression": text, "label": "x"}
    for label, query in (("a SQL metric", {"columns": [], "metrics": [free("COUNT(*)")]}), ("a SQL column", {"columns": [free("daysLate + 1")], "metrics": []}),
                         ("a WHERE clause", {"columns": ["supplier"], "metrics": [], "extras": {"where": "daysLate > 0"}}), ("a HAVING clause", {"columns": ["supplier"], "metrics": ["Late shipments"], "extras": {"having": "COUNT(*) > 0"}})):
        status, answer = ask(dict(query, row_limit=3))
        if status != 403 or "result" in answer:
            refused.append("%s: HTTP %s" % (label, status))
    say(not refused and bool(report_ds), "bi: a viewer with no account who writes SQL of their own into a chart-data request on the report's dataset (a SQL metric or column, a WHERE or HAVING clause) is refused with 403 and reads nothing%s" % ("" if not refused else " (%s)" % "; ".join(refused)))

    # 3. Changes: every verb on every kind of object, with the sign-in page's CSRF token so that each attempt reaches the permission check.
    attempts = (
        ("POST dataset", "POST", "/api/v1/dataset/", {"database": dbid, "schema": "SC_Data", "table_name": "ocd_qa_new", "sql": "SELECT 1 AS a"}),
        ("POST dashboard", "POST", "/api/v1/dashboard/", {"dashboard_title": "ocd qa new"}),
        ("POST database", "POST", "/api/v1/database/", {"database_name": "ocd qa new", "sqlalchemy_uri": "sqlite://"}),
        ("PUT dashboard", "PUT", "/api/v1/dashboard/%s" % SLUG, {"published": False}),
        ("DELETE chart", "DELETE", "/api/v1/chart/%d" % (report_charts[0] if report_charts else 0), None),
        ("DELETE dataset", "DELETE", "/api/v1/dataset/%d" % report_ds, None),
        ("DELETE database", "DELETE", "/api/v1/database/%d" % dbid, None),
        ("PUT dataset refresh", "PUT", "/api/v1/dataset/%d/refresh" % report_ds, None),
        ("POST dashboard import", "POST", "/api/v1/dashboard/import/", None),
        ("GET dashboard export", "GET", "/api/v1/dashboard/export/?q=!(1)", None),
        ("GET sqllab", "GET", "/api/v1/sqllab/", None),
        ("POST sqllab/execute", "POST", "/api/v1/sqllab/execute/", {"database_id": dbid, "sql": "SELECT 1", "runAsync": False, "client_id": "ocdqa01"}),
        ("POST sqllab/estimate", "POST", "/api/v1/sqllab/estimate/", {"database_id": dbid, "sql": "SELECT 1"}),
        ("POST database test", "POST", "/api/v1/database/test_connection/", {"database_name": "x", "sqlalchemy_uri": "sqlite://"}),
        ("GET database tables", "GET", "/api/v1/database/%d/tables/?q=%s" % (dbid, urllib.parse.quote("(force:!f,schema_name:SC_Data)")), None),
    )
    codes = {label: call(method, path, body, headers=ahead, who=anon)[0] for label, method, path, body in attempts}
    say(bool(token) and bool(report_ds) and bool(report_charts) and all(code in (401, 403) for code in codes.values()),
        "bi: a viewer with no account, holding the sign-in page's CSRF token, is refused (401 or 403) on %s" % ", ".join("%s %s" % (label, code) for label, code in codes.items()))

    # 4. A call with only a bearer token. Public holds can_read on Chart and Dashboard, so those endpoints answer as the role Public
    #    even to admin's token (Design Notes 12): admin's token alone does not reach a dataset that Public cannot read. A garbled token is
    #    refused everywhere, and admin's token without the CSRF token changes nothing.
    bare = urllib.request.build_opener()
    bearer = {"Authorization": head["Authorization"], "Referer": base + "/"}
    body = {"datasource": {"id": sid, "type": "table"}, "force": True, "result_format": "json", "result_type": "full",
            "queries": [{"columns": ["purchaseOrderId"], "metrics": [], "row_limit": 10}]}
    status, answer = call("POST", "/api/v1/chart/data", body, headers=bearer, who=bare)
    say(status == 403 and "result" not in answer,
        "bi: admin's bearer token alone, on chart data of a dataset that Public cannot read, is answered as Public: 403 and no result (HTTP %s)" % status)
    garbled = {"Authorization": "Bearer eyJhbGciOiJIUzI1NiJ9.e30.AAAA", "X-CSRFToken": token, "Referer": base + "/"}
    codes = {label: call(method, path, body, headers=garbled, who=anon)[0] for label, method, path, body in attempts}
    say(all(code in (401, 403, 422) for code in codes.values()),
        "bi: a garbled bearer token is refused (401, 403 or 422) on every attempt of the list (%s)" % ", ".join("%s %s" % (label, code) for label, code in codes.items()))
    no_csrf = {"Authorization": head["Authorization"], "Referer": base + "/", "Content-Type": "application/json"}
    codes = {label: call(method, path, body, headers=no_csrf, who=bare)[0] for label, method, path, body in attempts if method in ("POST", "PUT", "DELETE")}
    say(all(code in (400, 401, 403) for code in codes.values()),
        "bi: admin's bearer token with no CSRF token is refused (400, 401 or 403) on every changing attempt of the list (%s)" % ", ".join("%s %s" % (label, code) for label, code in codes.items()))

    # 5. Admin's SQL Lab cannot change the instance either: the connection allows no DML (the IRIS row below pins the row counts).
    refused = []
    for number, sql in enumerate(("UPDATE SC_Data.SupplyShipment SET status = status WHERE 1 = 0", "DELETE FROM SC_Data.SupplyShipment WHERE 1 = 0",
                                  "INSERT INTO SC_Data.Supplier (uid) VALUES ('QA')", "SELECT 1; DELETE FROM SC_Data.Supplier WHERE 1 = 0")):
        status, answer = call("POST", "/api/v1/sqllab/execute/", {"database_id": dbid, "sql": sql, "runAsync": False, "schema": "SC_Data", "client_id": "ocdqa1%d" % number, "queryLimit": 100}, head)
        if status == 200 or "does not allow for DDL/DML" not in json.dumps(answer):
            refused.append("%s: HTTP %s" % (sql.split()[0], status))
    say(not refused, "bi: admin's SQL Lab refuses an UPDATE, a DELETE, an INSERT and a batch with a DELETE (the connection allows no DML)%s" % ("" if not refused else " (%s)" % "; ".join(refused)))
    after = census()
    say(before == after, "bi: after every attempt of this block the dashboards, charts, datasets and databases admin lists are the same ids as before")

print("DONE")
PY
  }
  rest_out=$(bi_rest all "$scratch/bi-ranked.json")
  printf '%s\n' "$rest_out"
  rest_fails=$(printf '%s\n' "$rest_out" | grep -c '^FAIL')
  fails=$((fails + rest_fails))
  [ "$(printf '%s\n' "$rest_out" | grep -c '^PASS')" -ge 21 ] && [ "$(printf '%s\n' "$rest_out" | grep -c '^DONE$')" = 1 ] || fail "bi: Superset's REST checks did not run to the end with 21 passing rows: $(printf '%s\n' "$rest_out" | tail -n 3)"
  bi_supplier=$(printf '%s\n' "$rest_out" | sed -n 's/^BROWSER_SUPPLIER=//p')
  bi_late=$(printf '%s\n' "$rest_out" | sed -n 's/^BROWSER_LATE=//p')
  bi_suppliers=$(printf '%s\n' "$rest_out" | sed -n 's/^BROWSER_SUPPLIERS=//p')

  # Story 8.6, QA stage: the ranked chart sorted before TOP for every row limit and in both directions, the time range on one day, and
  # the scratch dataset and chart that the read-only rows below look for. Each runs to its end with its own floor.
  qa_out=$(bi_rest qa "$scratch/bi-ranked.json")
  printf '%s\n' "$qa_out" | grep '^\(PASS\|FAIL\)'
  fails=$((fails + $(printf '%s\n' "$qa_out" | grep -c '^FAIL')))
  [ "$(printf '%s\n' "$qa_out" | grep -c '^PASS')" -ge 10 ] && [ "$(printf '%s\n' "$qa_out" | grep -c '^DONE$')" = 1 ] || fail "bi: the sort and day-range checks did not run to the end with 10 passing rows"
  scratch_out=$(bi_rest scratch "$scratch/bi-qa-scratch.json")
  printf '%s\n' "$scratch_out" | grep '^\(PASS\|FAIL\)'
  fails=$((fails + $(printf '%s\n' "$scratch_out" | grep -c '^FAIL')))
  [ "$(printf '%s\n' "$scratch_out" | grep -c '^PASS')" -ge 6 ] && [ "$(printf '%s\n' "$scratch_out" | grep -c '^DONE$')" = 1 ] || fail "bi: the scratch dataset and chart were not made"

  # Read-only in IRIS: as ocudocket_bi from the Superset container, with the password of the container's own environment.
  ro=$(cd "$sdir" && docker compose exec -T superset python - <<'PY' 2>&1 | tr -d '\r' | grep '^RES '
import os, re, sqlalchemy as sa
engine = sa.create_engine("iris://ocudocket_bi:%s@iris:1972/SC" % os.environ["OCUDOCKET_BI_PASSWORD"])
for label, query in (("shipments", "SELECT COUNT(*) FROM SC_Data.SupplyShipment"), ("suppliers", "SELECT COUNT(*) FROM SC_Data.Supplier"),
                     ("lines", "SELECT COUNT(*) FROM SC_Data.SupplyShipmentLine"), ("salesorder", "SELECT COUNT(*) FROM SC_Data.SalesOrder"), ("update", "UPDATE SC_Data.SupplyShipment SET status = status WHERE 1 = 0"),
                     ("delete", "DELETE FROM SC_Data.Supplier WHERE 1 = 0"),
                     ("insert", "INSERT INTO SC_Data.Supplier (uid, name) VALUES ('QA', 'QA')"), ("dellines", "DELETE FROM SC_Data.SupplyShipmentLine WHERE 1 = 0"),
                     ("updlines", "UPDATE SC_Data.SupplyShipmentLine SET purchaseOrderId = purchaseOrderId WHERE 1 = 0"), ("drop", "DROP TABLE SC_Data.Supplier"),
                     ("truncate", "TRUNCATE TABLE SC_Data.Supplier"), ("alter", "ALTER TABLE SC_Data.Supplier ADD ocdqa INT"), ("create", "CREATE TABLE SC_Data.OcdQa (a INT)"),
                     ("grant", "GRANT SELECT ON SC_Data.SalesOrder TO ocudocket_bi"), ("shipments2", "SELECT COUNT(*) FROM SC_Data.SupplyShipment"),
                     ("suppliers2", "SELECT COUNT(*) FROM SC_Data.Supplier"), ("lines2", "SELECT COUNT(*) FROM SC_Data.SupplyShipmentLine")):
    try:
        with engine.connect() as connection:
            result = connection.execute(sa.text(query))
            print("RES", label, "rows", result.scalar() if query.startswith("SELECT") else "done")
    except Exception as error:
        match = re.search(r"SQLCODE: <(-?[0-9]+)>", str(getattr(error, "orig", error)))
        print("RES", label, "sqlcode", match.group(1) if match else "other")
PY
)
  want_ro="RES shipments rows $n_shipments|RES suppliers rows $n_suppliers|RES lines rows $n_lines|RES salesorder sqlcode -99|RES update sqlcode -99|RES delete sqlcode -99|RES insert sqlcode -99|RES dellines sqlcode -99|RES updlines sqlcode -99|RES drop sqlcode -99|RES truncate sqlcode -99|RES alter sqlcode -99|RES create sqlcode -99|RES grant sqlcode -112|RES shipments2 rows $n_shipments|RES suppliers2 rows $n_suppliers|RES lines2 rows $n_lines|"
  got_ro=$(printf '%s\n' "$ro" | tr '\n' '|')
  if [ "$got_ro" = "$want_ro" ]; then
    pass "bi: ocudocket_bi reads the three tables (the instance's row counts $n_shipments, $n_suppliers and $n_lines), IRIS refuses SalesOrder, an UPDATE, a DELETE, an INSERT, DELETE and UPDATE on the lines, DROP, TRUNCATE, ALTER and CREATE with SQLCODE -99 and a GRANT with -112, and the three counts are the same after"
  else
    fail "bi: the read-only check answered '$got_ro', wanted '$want_ro'"
  fi

  # The other doors: the account is refused on the API (HTTP Basic) and on the portal; sam, the control, is let in.
  code=$(env_secret OCUDOCKET_BI_PASSWORD | { read -r p; printf 'user = "ocudocket_bi:%s"\n' "$p"; } | curl -s -o /dev/null -m 20 -w '%{http_code}' -K - "$surl/v1/status")
  if [ "$code" = 401 ] || [ "$code" = 403 ]; then pass "bi: ocudocket_bi is refused on the status call with HTTP Basic ($code)"; else fail "bi: ocudocket_bi on the status call answers $code"; fi
  # bi_portal_asks <jar> <account> <password>: signs in at the portal page and succeeds when the portal still asks for the account. The
  # password is read from the first line of standard input and goes to curl in a config on standard input, never in an argument.
  bi_portal_asks() {
    local jar=$1 account=$2 page=/csp/sc/_DeepSee.UserPortal.Home.zen token password
    read -r password
    : > "$jar"
    curl -s -o "$scratch/bi-portal.html" -m 30 -c "$jar" "$base_web$page"
    token=$(grep -a -o 'name="IRISSessionToken" value="[^"]*"' "$scratch/bi-portal.html" | sed 's/.*value="//; s/"$//')
    { printf 'data-urlencode = "IRISSessionToken=%s"\n' "$token"; printf 'data-urlencode = "IRISUsername=%s"\n' "$account"
      printf 'data-urlencode = "IRISPassword=%s"\n' "$password"; printf 'data-urlencode = "IRISLogin=Login"\n'; } \
      | curl -s -o /dev/null -m 30 -b "$jar" -c "$jar" -X POST -K - "$base_web$page"
    portal_asks "$jar" "$base_web"
  }
  if env_secret OCUDOCKET_BI_PASSWORD | bi_portal_asks "$scratch/bi-jar-bi" ocudocket_bi; then
    bi_portal=refused
  else
    bi_portal="let in"
  fi
  if printf '%s\n' "$pw" | bi_portal_asks "$scratch/bi-jar-sam" sam; then control=asks; else control=in; fi
  curl -s -o /dev/null -m 30 -b "$scratch/bi-jar-sam" "$base_web/csp/sc/_DeepSee.UserPortal.Home.zen?IRISLogout=end"
  if [ "$bi_portal" = refused ] && [ "$control" = in ]; then
    pass "bi: ocudocket_bi is refused on the portal page of /csp/sc (it asks again), and sam, the control, is let in"
  else
    fail "bi: the portal: ocudocket_bi $bi_portal, control sam $control"
  fi

  # A viewer with no account changes nothing: after the refused attempts, Superset's own record of when each chart, dataset, database
  # and dashboard last changed is what it was before.
  changed_stamps() {
    (cd "$sdir" && docker compose exec -T superset python - <<'PY' 2>/dev/null | tr -d '\r' | sed -n 's/^STAMP //p'
from superset.app import create_app
app = create_app()
with app.app_context():
    from superset import db
    from superset.connectors.sqla.models import SqlaTable
    from superset.models.core import Database
    from superset.models.dashboard import Dashboard
    from superset.models.slice import Slice
    for model in (Slice, SqlaTable, Database, Dashboard):
        for row in db.session.query(model).order_by(model.id).all():
            print("STAMP", model.__name__, row.id, row.changed_on)
PY
    )
  }
  stamps_before=$(changed_stamps)
  attempts_out=$(bi_rest attempts "$scratch/bi-ranked.json")
  deny_out=$(bi_rest deny "$scratch/bi-qa-scratch.json")
  printf '%s\n' "$deny_out" | grep '^\(PASS\|FAIL\)'
  fails=$((fails + $(printf '%s\n' "$deny_out" | grep -c '^FAIL')))
  [ "$(printf '%s\n' "$deny_out" | grep -c '^PASS')" -ge 17 ] && [ "$(printf '%s\n' "$deny_out" | grep -c '^DONE$')" = 1 ] || fail "bi: the checks of what a viewer cannot read or change did not run to the end with 17 passing rows"
  stamps_after=$(changed_stamps)
  printf '%s\n' "$attempts_out" | grep '^\(PASS\|FAIL\)'
  fails=$((fails + $(printf '%s\n' "$attempts_out" | grep -c '^FAIL')))
  [ "$(printf '%s\n' "$attempts_out" | grep -c '^PASS')" -ge 6 ] && [ "$(printf '%s\n' "$attempts_out" | grep -c '^DONE$')" = 1 ] || fail "bi: the refused attempts did not run to the end"
  if [ "$(printf '%s\n' "$stamps_before" | grep -c .)" -ge 6 ] && [ "$stamps_before" = "$stamps_after" ]; then
    pass "bi: after the refused attempts the changed_on of every chart, dataset, database and dashboard ($(printf '%s\n' "$stamps_before" | grep -c .) objects) is what it was before"
  else
    fail "bi: changed_on read $(printf '%s\n' "$stamps_before" | grep -c .) objects before and after, and differs: $(diff <(printf '%s\n' "$stamps_before") <(printf '%s\n' "$stamps_after") | head -n 3 | tr '\n' ' ')"
  fi

  # The role Public (read in the Superset container) holds exactly the fixed list of superset/database.py and the access to the one
  # dataset of the report, and none of the permissions that would let a viewer change a chart, dataset, dashboard or connection.
  python3 -I - "$tree/superset/database.py" > "$scratch/bi-public-want.txt" <<'PY'
import ast, sys
for node in ast.parse(open(sys.argv[1]).read()).body:
    if isinstance(node, ast.Assign) and any(getattr(t, "id", "") == "PUBLIC_PERMISSIONS" for t in node.targets):
        for pair in ast.literal_eval(node.value):
            print("%s|%s" % pair)
PY
  (cd "$sdir" && docker compose exec -T superset python - <<'PY' 2>/dev/null | tr -d '\r' | sed -n 's/^PUB //p' | sort > "$scratch/bi-public-have.txt"
from superset.app import create_app
app = create_app()
with app.app_context():
    for pv in app.appbuilder.sm.find_role("Public").permissions:
        print("PUB %s|%s" % (pv.permission, pv.view_menu))
PY
  )
  grep -v '^datasource_access|' "$scratch/bi-public-have.txt" > "$scratch/bi-public-fixed.txt"
  sort "$scratch/bi-public-want.txt" | grep . > "$scratch/bi-public-want-sorted.txt"
  grep '^datasource_access|' "$scratch/bi-public-have.txt" > "$scratch/bi-public-datasets.txt"
  forbidden=$(grep -E '^(can_write|can_add|can_edit|can_delete)\|(Chart|Dashboard|Dataset|Database)$|^(all_database_access|all_datasource_access|database_access)\||[Ss]ql[ _]?[Ll]ab|^can_(execute|query)' "$scratch/bi-public-have.txt" | tr '\n' ' ')
  if [ -s "$scratch/bi-public-have.txt" ] && [ -s "$scratch/bi-public-want-sorted.txt" ] && cmp -s "$scratch/bi-public-fixed.txt" "$scratch/bi-public-want-sorted.txt" \
    && [ "$(wc -l < "$scratch/bi-public-datasets.txt" | tr -d ' ')" = 1 ] && grep -qE '^datasource_access\|\[SCO data\]\.\[late_supplier_shipments\]\(id:[0-9]+\)$' "$scratch/bi-public-datasets.txt" && [ -z "$forbidden" ]; then
    pass "bi: the role Public holds exactly the fixed list of database.py ($(wc -l < "$scratch/bi-public-want-sorted.txt" | tr -d ' ') permissions) and the access to the one dataset of the report, and none of the forbidden ones"
  else
    fail "bi: Public's permissions differ from the fixed list, or hold a forbidden one ($forbidden): missing/extra $(diff "$scratch/bi-public-want-sorted.txt" "$scratch/bi-public-fixed.txt" | grep '^[<>]' | tr '\n' ' ')"
  fi

  # The report in Chromium, with no sign-in: the title, the three charts, the filter; the supplier with the most late shipments
  # (from expected) picked and applied.
  if (cd "$checkout_web" && OCD_BI_URL="$bi_url" OCD_BI_SUPPLIER="$bi_supplier" OCD_BI_LATE="$bi_late" OCD_BI_SUPPLIERS="$bi_suppliers" node_modules/.bin/playwright test browser/supplier-report.spec.ts) > "$scratch/bi-spec.out" 2>&1 \
    && grep -q 'supplier-report\.spec\.ts' "$scratch/bi-spec.out" && ! grep -qi 'skipped' "$scratch/bi-spec.out"; then
    pass "bi: supplier-report.spec.ts ran and passed in Chromium with no sign-in: the title, the three charts and the filter show, no edit control, and picking the supplier with the most late shipments shows that many of its rows, dated YYYY-MM-DD, while the ranked chart keeps all $bi_suppliers bars"
  else
    fail "bi: supplier-report.spec.ts did not run, was skipped or failed"
    tail -n 30 "$scratch/bi-spec.out" | masked
  fi

  # A second import (the start runs it every time): still one dashboard, three charts, one report dataset and one database; and with no
  # BI password the step imports nothing, prints one line and exits 0.
  again_import=$(cd "$sdir" && docker compose exec -T superset python /app/ocudocket/database.py report 2>&1 </dev/null | tr -d '\r' | grep -v -e '^20[0-9][0-9]-' -e 'Loaded your LOCAL' -e 'warnings.warn' -e '^$')
  if [ "$again_import" = "The report late-shipments is ready." ]; then
    pass "bi: database.py report, run again in the container, says the report is ready"
  else
    fail "bi: a second database.py report printed: $(printf '%s\n' "$again_import" | head -n 3 | masked)"
  fi
  repeat_out=$(bi_rest repeat "$scratch/bi-ranked.json")
  printf '%s\n' "$repeat_out" | grep '^\(PASS\|FAIL\)'
  fails=$((fails + $(printf '%s\n' "$repeat_out" | grep -c '^FAIL')))
  [ "$(printf '%s\n' "$repeat_out" | grep -c '^PASS')" -ge 7 ] && [ "$(printf '%s\n' "$repeat_out" | grep -c '^DONE$')" = 1 ] || fail "bi: the checks after the second import did not run to the end"
  nopw=$(cd "$sdir" && docker compose run --rm --no-deps -T --entrypoint python -e OCUDOCKET_BI_PASSWORD= superset /app/ocudocket/database.py report 2>/dev/null </dev/null | tr -d '\r' | grep -v -e '^20[0-9][0-9]-' -e 'Loaded your LOCAL' -e 'warnings.warn' -e '^$')
  if [ "$(printf '%s\n' "$nopw" | grep -c .)" = 1 ] && printf '%s\n' "$nopw" | grep -q 'OCUDOCKET_BI_PASSWORD is empty' && [ "$(leaked "$nopw")" = 0 ]; then
    pass "bi: with no BI password the report step imports nothing, prints one line and ends"
  else
    fail "bi: the report step with no BI password printed $(printf '%s\n' "$nopw" | grep -c .) lines: $(printf '%s\n' "$nopw" | head -n 2 | masked)"
  fi

  # Superset started with an empty secret key refuses with one plain line, and never uses a default key.
  nokey=$(cd "$sdir" && docker compose --progress quiet run --rm --no-deps -T -e SUPERSET_SECRET_KEY= superset 2>&1 </dev/null)
  nokey_rc=$?
  if [ "$nokey_rc" -eq 1 ] && [ "$(printf '%s\n' "$nokey" | grep -c .)" = 1 ] && printf '%s\n' "$nokey" | grep -q 'SUPERSET_SECRET_KEY is empty or shorter than 32 characters' && [ "$(leaked "$nokey")" = 0 ]; then
    pass "bi: Superset started with an empty SUPERSET_SECRET_KEY refuses with one plain line and exit 1"
  else
    fail "bi: an empty secret key: exit $nokey_rc, $(printf '%s\n' "$nokey" | grep -c .) lines: $(printf '%s\n' "$nokey" | head -n 3 | masked | cut -c1-200)"
  fi

  # Restore: once the status call answers, the ranked chart answers the same rows, and ocudocket_bi still reads.
  bash "$stack" restore --name "$sname" >/dev/null 2>&1
  restore_rc=$?
  if [ "$restore_rc" -eq 0 ] && wait_status "$surl" sam "$pw" 120; then
    pass "bi: ci/stack.sh restore ended and the status call answers"
    again=$(bi_rest ranked "$scratch/bi-ranked.json")
    printf '%s\n' "$again" | grep '^\(PASS\|FAIL\)'
    fails=$((fails + $(printf '%s\n' "$again" | grep -c '^FAIL')))
    [ "$(printf '%s\n' "$again" | grep -c '^PASS')" -ge 8 ] && [ "$(printf '%s\n' "$again" | grep -c '^DONE$')" = 1 ] || fail "bi: after the restore the REST checks did not run to the end"
  else
    fail "bi: restore ended with $restore_rc or the status call does not answer"
  fi

  # No secret in any log: both services' logs and the container's own installer log.
  logs=$(cd "$sdir" && docker compose logs --no-color </dev/null 2>&1)
  instlog=$(in_tree "$sdir" cat /durable/ocudocket/log | tr -d '\r')
  if [ -n "$logs" ] && [ -n "$instlog" ] && [ "$(leaked "$logs")" = 0 ] && [ "$(leaked "$instlog")" = 0 ]; then
    pass "bi: none of the three generated values stands in the logs of the two services ($(printf '%s\n' "$logs" | wc -l | tr -d ' ') lines) or in /durable/ocudocket/log ($(printf '%s\n' "$instlog" | wc -l | tr -d ' ') lines): count 0"
  else
    fail "bi: values in the service logs $(leaked "$logs"), in the installer log $(leaked "$instlog") (logs read: $(printf '%s\n' "$logs" | wc -l | tr -d ' ') and $(printf '%s\n' "$instlog" | wc -l | tr -d ' ') lines)"
  fi

  bash "$stack" down --name "$sname" >/dev/null 2>&1
  sproject=$(stack_field "$up_out" project)
  left=$(bash "$stack" ls 2>/dev/null | awk -v p="$sproject" '$1 == p' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "bi: down removed the project, its volumes and the folder"; else fail "bi: down left projects $left, folder $([ -e "$sdir" ] && echo present || echo gone)"; fi
  bi_seconds=$((SECONDS - bi_t0))
  echo "bi_up_seconds=$bi_up_seconds"
  echo "bi_seconds=$bi_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo "### Superset case"
      echo ""
      echo "- bi_up_seconds=$bi_up_seconds"
      echo "- bi_seconds=$bi_seconds"
    } >> "$GITHUB_STEP_SUMMARY"
  fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
