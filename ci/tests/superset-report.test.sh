#!/usr/bin/env bash
# Tier 1, hermetic, no Docker, no Superset (Story 8.6): the report that Superset imports at start, committed as the bundle
# superset/report/ (Superset 6.1's export layout), and the text that describes it. Pins that:
#   - the bundle has one database file, whose UUID is the one in superset/sco-data.uuid, whose URI carries no password (only
#     Superset's mask) and whose allow_dml is false; one dataset, which is a SQL (virtual) dataset on that database with a
#     non-empty sql (DW-191: no physical dataset), and three charts, each on that dataset;
#   - the dataset's SQL is the on-time KPI's rule of "late": delivered (actualTimeOfArrival recorded) and either no requested
#     arrival or the date part of the arrival after the date part of the requested arrival; it never reads hoursDelayed, and it
#     reads only the three tables the read-only role has (SupplyShipment, Supplier, SupplyShipmentLine);
#   - the dataset's columns and metric, the dashboard's title and slug, the three charts' titles and the text block read as the
#     public text of Story 8.6 (Decided in-stage 3), and the dashboard is published; no other text shows: every axis title is
#     empty or the metric's name, and neither the charts nor the dataset carry a description;
#   - the dashboard holds exactly one native filter, a select on the column supplier of the dataset, with no default value, whose
#     scope leaves out the ranked chart (all suppliers stay visible there) and holds the weekly chart and the table;
#   - the ranked chart sorts by the late count, descending, with a row limit; the weekly chart groups by delivered at the week
#     grain with the time range "No filter"; the table lists the five columns as raw rows with dates written %Y-%m-%d;
#   - database.py's fixed list of the permissions of the role Public holds no write on a chart, dashboard, dataset or database,
#     no SQL Lab permission, and no access to every database or every dataset; superset_config.py makes Public the anonymous role
#     and copies it from no other role;
#   - superset_config.py's chart-data rule for a caller who is not signed in (run with a stand-in for sqlglot) lets through the
#     saved query of each of the three charts and the filter's own query, and refuses SQL of the caller's own: a SQL metric,
#     column, filter column or sort, a WHERE or HAVING clause, SQL in the form data, an expression that is not text, and a datasource that is not a table;
#     FLASK_APP_MUTATOR is set, so that Superset applies the rule;
#   - no 64-hex literal and no name of a secret stands in the bundle;
#   - docs/details/15-superset.md gives the report's address with the slug, says it opens with no sign-in and is read-only, names
#     the decision it supports, and states no figure (no number but the default port 8088).
# Needs bash, python3 and ruby (YAML). Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
bundle=$root/superset/report
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# check_ruby <pass text> <fail label>: the ruby program on standard input prints one line for each problem; no line is a pass.
check_ruby() {
  local out
  out=$(ruby -ryaml -rjson -rdate -e "$(cat)" "$bundle" "$root" 2>&1)
  if [ -z "$out" ]; then pass "$1"; else fail "$2: $(printf '%s\n' "$out" | head -n 4 | tr '\n' ';')"; fi
}

[ -d "$bundle" ] || { fail "superset/report/ is missing"; exit 1; }

check_ruby "bundle: one metadata file of the Dashboard type, one database, one SQL dataset on it and three charts, one dashboard" "bundle layout" <<'RB'
dir = ARGV[0]
bad = []
meta = YAML.safe_load(File.read(File.join(dir, "metadata.yaml")), permitted_classes: [Time, Date])
bad << "metadata #{meta.inspect}" unless meta["type"] == "Dashboard" && meta["version"].to_s == "1.0.0"
want = { "databases" => 1, "datasets" => 1, "charts" => 3, "dashboards" => 1 }
want.each { |folder, n| bad << "#{folder}: #{Dir.glob(File.join(dir, folder, "**", "*.yaml")).length}, wanted #{n}" unless Dir.glob(File.join(dir, folder, "**", "*.yaml")).length == n }
extra = Dir.glob(File.join(dir, "**", "*")).select { |f| File.file?(f) }.map { |f| f.sub(dir + "/", "") }.reject { |f| f == "metadata.yaml" || f =~ %r{\A(databases|datasets|charts|dashboards)/} }
bad << "other files: #{extra.inspect}" unless extra.empty?
puts bad
RB

check_ruby "database: the UUID of sco-data.uuid, a URI with only Superset's mask for the password, allow_dml false, no file upload" "database file" <<'RB'
dir, root = ARGV
want = File.read(File.join(root, "superset", "sco-data.uuid")).strip
db = YAML.safe_load(File.read(Dir.glob(File.join(dir, "databases", "*.yaml")).first))
bad = []
bad << "uuid #{db["uuid"].inspect} is not the one of sco-data.uuid" unless db["uuid"] == want
bad << "uri #{db["sqlalchemy_uri"].to_s.sub(/:[^:@]*@/, ":(password)@")}" unless db["sqlalchemy_uri"] =~ %r{\Airis://ocudocket_bi:X+@iris:1972/SC\z}
bad << "allow_dml #{db["allow_dml"].inspect}" unless db["allow_dml"] == false
bad << "allow_file_upload #{db["allow_file_upload"].inspect}" unless db["allow_file_upload"] == false
bad << "name #{db["database_name"].inspect}" unless db["database_name"] == "SCO data"
puts bad
RB

check_ruby "dataset: a SQL (virtual) dataset with a non-empty sql on the SCO data UUID, five columns, delivered marked temporal, the metric Late shipments" "dataset" <<'RB'
dir, root = ARGV
want = File.read(File.join(root, "superset", "sco-data.uuid")).strip
files = Dir.glob(File.join(dir, "datasets", "**", "*.yaml"))
bad = []
files.each do |file|
  ds = YAML.safe_load(File.read(file))
  bad << "#{File.basename(file)}: no sql (a physical dataset)" if ds["sql"].to_s.strip.empty?
  bad << "#{File.basename(file)}: database_uuid #{ds["database_uuid"].inspect}" unless ds["database_uuid"] == want
  cols = (ds["columns"] || []).map { |c| [c["column_name"], c["verbose_name"], c["is_dttm"]] }.sort
  expected = [["daysLate", "Days late", false], ["delivered", "Delivery date", true], ["purchaseOrder", "Purchase order", false],
              ["requestedDelivery", "Requested delivery date", false], ["supplier", "Supplier", false]]
  bad << "columns #{cols.inspect}" unless cols == expected
  metrics = (ds["metrics"] || []).map { |m| [m["metric_name"], m["verbose_name"], m["expression"]] }
  bad << "metrics #{metrics.inspect}" unless metrics == [["Late shipments", "Late shipments", "COUNT(*)"]]
end
puts bad
RB

check_ruby "dataset SQL: the on-time KPI's rule of late (delivered, and no requested arrival or the arrival's date after the requested date), hoursDelayed never read, only the three tables of the role" "dataset SQL" <<'RB'
dir, root = ARGV
sql = YAML.safe_load(File.read(Dir.glob(File.join(dir, "datasets", "**", "*.yaml")).first))["sql"].gsub(/\s+/, " ")
bad = []
bad << "no delivered test" unless sql.include?("WHERE sh.actualTimeOfArrival IS NOT NULL")
bad << "no late test" unless sql.include?("AND (sh.requestedTimeOfArrival IS NULL OR CAST(sh.actualTimeOfArrival AS DATE) > CAST(sh.requestedTimeOfArrival AS DATE))")
bad << "reads hoursDelayed" if sql =~ /hoursDelayed/i
bad << "a >= or < comparison of the dates" if sql =~ />=|<=|(?<![A-Z])<(?!\w)/
tables = sql.scan(/\b(?:FROM|JOIN)\s+(SC_Data\.\w+)/i).flatten.map { |t| t.sub(/\ASC_Data\./i, "") }.sort
bad << "tables #{tables.inspect}" unless tables == %w[Supplier SupplyShipment SupplyShipmentLine]
bad << "no supplier name or id column" unless sql.include?("%EXACT(COALESCE(s.name, sh.supplierId)) AS supplier")
bad << "no purchase order" unless sql.include?("MIN(purchaseOrderId) AS purchaseOrder")
bad << "no days late" unless sql.include?("DATEDIFF('dd', CAST(sh.requestedTimeOfArrival AS DATE), CAST(sh.actualTimeOfArrival AS DATE)) AS daysLate")
bad << "requestedDelivery or delivered are not date casts" unless sql.include?("CAST(sh.requestedTimeOfArrival AS DATE) AS requestedDelivery") && sql.include?("CAST(sh.actualTimeOfArrival AS DATE) AS delivered")
puts bad
RB

check_ruby "dashboard: the slug late-shipments, published, the title, and the text block, as Decided in-stage 3 has them" "dashboard text" <<'RB'
dir, root = ARGV
d = YAML.safe_load(File.read(Dir.glob(File.join(dir, "dashboards", "*.yaml")).first))
bad = []
bad << "slug #{d["slug"].inspect}" unless d["slug"] == "late-shipments"
bad << "published #{d["published"].inspect}" unless d["published"] == true
bad << "title #{d["dashboard_title"].inspect}" unless d["dashboard_title"] == "Late supplier shipments"
bad << "header #{d["position"]["HEADER_ID"]["meta"]["text"].inspect}" unless d["position"]["HEADER_ID"]["meta"]["text"] == "Late supplier shipments"
text = "Pick a supplier to see its late shipments and decide whom to call. A shipment is late when it was delivered after its requested delivery date, the rule of OcuDocket's on-time share."
blocks = d["position"].values.select { |v| v.is_a?(Hash) && v["type"] == "MARKDOWN" }.map { |v| v["meta"]["code"].to_s.gsub(/\s+/, " ").strip }
bad << "text blocks #{blocks.inspect}" unless blocks == [text]
puts bad
RB

check_ruby "charts: the three titles, each on the dataset, each laid out once on the dashboard with the uuid that ties it to the chart file" "chart titles and layout" <<'RB'
dir, root = ARGV
ds_uuid = YAML.safe_load(File.read(Dir.glob(File.join(dir, "datasets", "**", "*.yaml")).first))["uuid"]
d = YAML.safe_load(File.read(Dir.glob(File.join(dir, "dashboards", "*.yaml")).first))
charts = Dir.glob(File.join(dir, "charts", "*.yaml")).map { |f| YAML.safe_load(File.read(f)) }
bad = []
titles = charts.map { |c| c["slice_name"] }.sort
bad << "titles #{titles.inspect}" unless titles == ["Late shipments", "Late shipments by supplier", "Late shipments by week of delivery"]
charts.each { |c| bad << "#{c["slice_name"]}: dataset #{c["dataset_uuid"].inspect}" unless c["dataset_uuid"] == ds_uuid }
placed = d["position"].values.select { |v| v.is_a?(Hash) && v["type"] == "CHART" }
bad << "laid out #{placed.length} chart(s), wanted 3" unless placed.length == 3
bad << "layout uuids #{placed.map { |v| v["meta"]["uuid"] }.sort.inspect}" unless placed.map { |v| v["meta"]["uuid"] }.sort == charts.map { |c| c["uuid"] }.sort
placed.each { |v| bad << "#{v["meta"]["sliceName"]}: sliceName differs from its chart file" unless charts.any? { |c| c["uuid"] == v["meta"]["uuid"] && c["slice_name"] == v["meta"]["sliceName"] } }
puts bad
RB

check_ruby "public text: every axis title is empty or the metric's name, and neither the charts nor the dataset carry a description" "text outside Decided in-stage 3" <<'RB'
dir, root = ARGV
bad = []
Dir.glob(File.join(dir, "charts", "*.yaml")).map { |f| YAML.safe_load(File.read(f)) }.each do |c|
  [c["params"], JSON.parse(c["query_context"])["form_data"]].each do |p|
    bad << "#{c["slice_name"]}: x axis title #{p["x_axis_title"].inspect}" unless p["x_axis_title"].to_s.empty?
    bad << "#{c["slice_name"]}: y axis title #{p["y_axis_title"].inspect}" unless ["", "Late shipments"].include?(p["y_axis_title"].to_s)
  end
  bad << "#{c["slice_name"]}: description #{c["description"].inspect}" unless c["description"].nil?
end
ds = YAML.safe_load(File.read(Dir.glob(File.join(dir, "datasets", "**", "*.yaml")).first))
bad << "dataset description #{ds["description"].inspect}" unless ds["description"].nil?
puts bad
RB

check_ruby "native filter: one select on the column supplier of the dataset, no default value, scope leaves out the ranked chart and holds the weekly chart and the table" "native filter" <<'RB'
dir, root = ARGV
ds_uuid = YAML.safe_load(File.read(Dir.glob(File.join(dir, "datasets", "**", "*.yaml")).first))["uuid"]
d = YAML.safe_load(File.read(Dir.glob(File.join(dir, "dashboards", "*.yaml")).first))
charts = Dir.glob(File.join(dir, "charts", "*.yaml")).map { |f| YAML.safe_load(File.read(f)) }
filters = d["metadata"]["native_filter_configuration"] || []
bad = []
bad << "#{filters.length} native filters, wanted 1" unless filters.length == 1
f = filters.first || {}
bad << "name #{f["name"].inspect}" unless f["name"] == "Supplier"
bad << "type #{f["filterType"].inspect}" unless f["filterType"] == "filter_select"
bad << "targets #{f["targets"].inspect}" unless f["targets"] == [{ "column" => { "name" => "supplier" }, "datasetUuid" => ds_uuid }]
default = f["defaultDataMask"] || {}
bad << "a default value: #{default.inspect}" unless default["filterState"] == {} && default["extraFormData"] == {}
bad << "defaultToFirstItem" if (f["controlValues"] || {})["defaultToFirstItem"]
layout = d["position"].values.select { |v| v.is_a?(Hash) && v["type"] == "CHART" }
id_of = lambda { |title| layout.find { |v| v["meta"]["sliceName"] == title }["meta"]["chartId"] }
ranked = id_of.call("Late shipments by supplier")
others = [id_of.call("Late shipments by week of delivery"), id_of.call("Late shipments")]
scope = f["scope"] || {}
bad << "scope #{scope.inspect}" unless scope["rootPath"] == ["ROOT_ID"] && scope["excluded"] == [ranked]
bad << "the weekly chart or the table is excluded" unless (scope["excluded"] & others).empty?
puts bad
RB

check_ruby "ranked chart sorts by the late count, descending, with a row limit; the weekly chart is delivered at P1W with the time range No filter; the table is the five columns as raw rows with %Y-%m-%d dates" "chart queries" <<'RB'
dir, root = ARGV
charts = Dir.glob(File.join(dir, "charts", "*.yaml")).map { |f| YAML.safe_load(File.read(f)) }.map { |c| [c["slice_name"], c] }.to_h
bad = []
r = charts["Late shipments by supplier"]
rq = JSON.parse(r["query_context"])["queries"][0]
bad << "ranked viz #{r["viz_type"]}" unless r["viz_type"] == "echarts_timeseries_bar"
bad << "ranked x axis #{r["params"]["x_axis"].inspect}, sort #{r["params"]["x_axis_sort"].inspect}, asc #{r["params"]["x_axis_sort_asc"].inspect}" unless r["params"]["x_axis"] == "supplier" && r["params"]["x_axis_sort"] == "Late shipments" && r["params"]["x_axis_sort_asc"] == false
bad << "ranked row limit #{r["params"]["row_limit"].inspect}" unless r["params"]["row_limit"].is_a?(Integer) && r["params"]["row_limit"] > 0
bad << "ranked saved query orderby #{rq["orderby"].inspect}, row_limit #{rq["row_limit"].inspect}" unless rq["orderby"] == [["Late shipments", false]] && rq["row_limit"] == r["params"]["row_limit"] && rq["metrics"] == ["Late shipments"]
w = charts["Late shipments by week of delivery"]
wq = JSON.parse(w["query_context"])["queries"][0]
bad << "weekly grain #{w["params"]["time_grain_sqla"].inspect}, x axis #{w["params"]["x_axis"].inspect}" unless w["params"]["time_grain_sqla"] == "P1W" && w["params"]["x_axis"] == "delivered"
bad << "weekly time range #{w["params"]["adhoc_filters"].inspect}" unless w["params"]["adhoc_filters"].length == 1 && w["params"]["adhoc_filters"][0].values_at("subject", "operator", "comparator") == ["delivered", "TEMPORAL_RANGE", "No filter"]
bad << "weekly saved query #{wq["columns"].inspect} #{wq["filters"].inspect}" unless wq["columns"] == [{ "timeGrain" => "P1W", "columnType" => "BASE_AXIS", "sqlExpression" => "delivered", "label" => "delivered", "expressionType" => "SQL" }] && wq["filters"] == [{ "col" => "delivered", "op" => "TEMPORAL_RANGE", "val" => "No filter" }]
t = charts["Late shipments"]
tq = JSON.parse(t["query_context"])["queries"][0]
cols = %w[supplier purchaseOrder requestedDelivery delivered daysLate]
bad << "table viz #{t["viz_type"]}, mode #{t["params"]["query_mode"].inspect}" unless t["viz_type"] == "table" && t["params"]["query_mode"] == "raw"
bad << "table columns #{t["params"]["all_columns"].inspect}" unless t["params"]["all_columns"] == cols
bad << "table dates #{t["params"]["table_timestamp_format"].inspect}" unless t["params"]["table_timestamp_format"] == "%Y-%m-%d"
bad << "table saved query columns #{tq["columns"].inspect}" unless tq["columns"] == cols
bad << "the table's saved query has a metrics key (it would group the rows): #{tq["metrics"].inspect}" if tq.key?("metrics")
bad << "table row limit #{t["params"]["row_limit"].inspect}" unless t["params"]["row_limit"].is_a?(Integer) && t["params"]["row_limit"] >= 1000
puts bad
RB

# --- database.py's list of the permissions of Public, and the settings ---

public=$(python3 -I - "$root/superset/database.py" <<'PY'
import ast, sys
tree = ast.parse(open(sys.argv[1]).read())
for node in tree.body:
    if isinstance(node, ast.Assign) and any(getattr(t, "id", "") == "PUBLIC_PERMISSIONS" for t in node.targets):
        for pair in ast.literal_eval(node.value):
            print("%s|%s" % pair)
PY
)
bad=""
[ -n "$public" ] || bad="$bad empty-or-missing-list"
while IFS='|' read -r permission view; do
  [ -n "$permission" ] || continue
  case $permission in
    can_write | can_add | can_edit | can_delete)
      case $view in Chart | Dashboard | Dataset | Database | Datasource) bad="$bad $permission($view)" ;; esac ;;
    all_database_access | all_datasource_access | database_access | datasource_access) bad="$bad $permission($view)" ;;
  esac
  case $view in *[Ss]ql[Ll]ab* | *SQL\ Lab* | *Query* | *Saved*) bad="$bad $permission($view)" ;; esac
  case $permission in *sqllab* | *sql_lab*) bad="$bad $permission($view)" ;; esac
done <<EOF
$public
EOF
if [ -z "$bad" ]; then
  pass "database.py: Public's fixed list ($(printf '%s\n' "$public" | grep -c .) permissions) holds no write on a chart, dashboard, dataset or database, no SQL Lab permission, no access to every database or dataset"
else
  fail "database.py: Public's fixed list holds:$bad"
fi
measured="can_dashboard|Superset can_read|Chart can_read|Dashboard"
if [ "$(printf '%s\n' "$public" | sort | tr '\n' ' ' | sed 's/ $//')" = "$measured" ]; then
  pass "database.py: Public's fixed list is the three measured permissions and no other"
else
  fail "database.py: Public's fixed list is not the three measured permissions: $(printf '%s\n' "$public" | sort | tr '\n' ' ')"
fi
config=$root/superset/superset_config.py
if grep -qxF 'AUTH_ROLE_PUBLIC = "Public"' "$config" && grep -qxF 'PUBLIC_ROLE_LIKE = None' "$config"; then
  pass "superset_config.py: Public is the anonymous role and is copied from no other role"
else
  fail "superset_config.py: AUTH_ROLE_PUBLIC or PUBLIC_ROLE_LIKE is not as written"
fi

# --- superset_config.py's chart-data rule for a caller who is not signed in, run with a stand-in for sqlglot ---

tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-supersetreport.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
cp "$config" "$tmp/superset_config.py"
printf 'class Dialects:\n    TERADATA = "teradata"\n' > "$tmp/sqlglot.py"
ruby -ryaml -rjson -e 'dir = ARGV[0]
ds = YAML.safe_load(File.read(Dir.glob(File.join(dir, "datasets", "**", "*.yaml")).first))
charts = Dir.glob(File.join(dir, "charts", "*.yaml")).map { |f| y = YAML.safe_load(File.read(f)); [y["slice_name"], JSON.parse(y["query_context"])] }.to_h
puts JSON.generate({ "columns" => ds["columns"].map { |c| c["column_name"] }, "charts" => charts })' "$bundle" > "$tmp/bundle.json"
guard=$(cd "$tmp" && SUPERSET_SECRET_KEY=$(printf '%032d' 0) python3 -I - "$tmp" <<'PY' 2>&1
import json, sys
sys.path.insert(0, sys.argv[1])
import superset_config as c
b = json.load(open(sys.argv[1] + "/bundle.json"))
cols = set(b["columns"])
bad = [] if callable(c.FLASK_APP_MUTATOR) else ["FLASK_APP_MUTATOR is not set"]
bad += ["the saved query of %s is refused" % t for t, context in sorted(b["charts"].items()) if c.chart_data_refusal(context, cols) is not None]
table = {"id": 1, "type": "table"}
pick = {"datasource": table, "queries": [{"columns": ["supplier"], "metrics": [], "orderby": [["supplier", True]], "extras": {"where": "", "having": ""},
                                          "filters": [{"col": "supplier", "op": "IN", "val": ["a"]}]}]}
bad += ["the filter's own query is refused"] if c.chart_data_refusal(pick, cols) is not None else []
sql = lambda text: {"expressionType": "SQL", "sqlExpression": text, "label": "x"}
for label, body in (
    ("a SQL metric", {"datasource": table, "queries": [{"columns": [], "metrics": [sql("COUNT(*)")]}]}),
    ("a SQL column", {"datasource": table, "queries": [{"columns": [sql("daysLate + 1")], "metrics": []}]}),
    ("a SQL filter column", {"datasource": table, "queries": [{"columns": ["supplier"], "filters": [{"col": sql("1"), "op": "==", "val": 1}]}]}),
    ("a SQL sort", {"datasource": table, "queries": [{"columns": ["supplier"], "orderby": [[sql("1"), True]]}]}),
    ("an expression that is not text", {"datasource": table, "queries": [{"columns": [{"expressionType": "SQL", "sqlExpression": ["supplier"], "label": "x"}]}]}),
    ("a WHERE clause", {"datasource": table, "queries": [{"columns": ["supplier"], "extras": {"where": "daysLate > 0"}}]}),
    ("a HAVING clause", {"datasource": table, "queries": [{"columns": ["supplier"], "extras": {"having": "COUNT(*) > 0"}}]}),
    ("SQL in the form data", {"datasource": table, "queries": [{"columns": ["supplier"]}], "form_data": {"adhoc_filters": [sql("1 = 1")]}}),
    ("a SQL Lab query as the datasource", {"datasource": {"id": 1, "type": "query"}, "queries": [{"columns": ["supplier"]}]}),
    ("no datasource", {"queries": [{"columns": ["supplier"]}]}),
):
    bad += ["%s is let through" % label] if c.chart_data_refusal(body, cols) is None else []
print("\n".join(bad))
PY
)
if [ -z "$guard" ] && [ -s "$tmp/bundle.json" ]; then
  pass "superset_config.py: a caller who is not signed in may send the three charts' saved queries and the filter's query, and is refused SQL of their own (a SQL metric, column, filter column or sort, WHERE, HAVING, SQL in the form data, an expression that is not text, a datasource that is not a table)"
else
  fail "superset_config.py's chart-data rule: $(printf '%s\n' "$guard" | head -n 4 | tr '\n' ';')"
fi

# --- no secret ---

hex=$(grep -rnE '[0-9a-fA-F]{64}' "$bundle" | cut -d: -f1,2)
names=$(grep -rnE 'SUPERSET_SECRET_KEY|SUPERSET_ADMIN_PASSWORD|OCUDOCKET_BI_PASSWORD|SECRET_KEY|api[_-]?key|token' "$bundle" | cut -d: -f1,2)
passwords=$(grep -rnEi 'password' "$bundle" | grep -v 'sqlalchemy_uri: iris://ocudocket_bi:XXXXXXXXXX@iris:1972/SC$' | cut -d: -f1,2)
if [ -z "$hex" ] && [ -z "$names" ] && [ -z "$passwords" ]; then
  pass "bundle: no 64-hex literal, no name of a secret, and no password but Superset's mask in the connection URI"
else
  fail "bundle: 64-hex at '$hex', secret names at '$names', passwords at '$passwords'"
fi

# --- the README part ---

readme=$root/docs/details/15-superset.md
bad=""
grep -qE 'http://localhost:[0-9]+/superset/dashboard/late-shipments/' "$readme" || bad="$bad address"
grep -q 'no sign-in' "$readme" || bad="$bad no-sign-in"
grep -q 'read-only' "$readme" || bad="$bad read-only"
grep -q 'cannot run SQL of their own' "$readme" || bad="$bad no-own-sql"
grep -q 'which supplier to call about late deliveries' "$readme" || bad="$bad decision"
grep -q 'delivered after its requested delivery date' "$readme" || bad="$bad late-rule"
numbers=$(sed 's/8088//g' "$readme" | grep -oE '[0-9]+' | tr '\n' ' ')
[ -z "$numbers" ] || bad="$bad numbers($numbers)"
if grep -qiE 'in transit|alert|\bAI\b|colour|behaviour|centre|organis|favour' "$readme"; then bad="$bad vocabulary"; fi
if [ -z "$bad" ]; then
  pass "README part 15: the report's address with its slug, no sign-in, read-only, the late rule, the decision, and no figure but the port 8088"
else
  fail "README part 15 lacks or holds:$bad"
fi

[ "$fails" -eq 0 ]
