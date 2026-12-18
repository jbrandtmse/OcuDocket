# --tableau  runs only the Tableau case (Story 31.1), on a stack that ci/stack.sh starts with OCUDOCKET_TABLEAU=1 under a scratch
#         OCD_STACK_ROOT and always removes: up --env OCUDOCKET_TABLEAU=1 from the tree, then
#         - the stack's .env: one COMPOSE_FILE line that names bi/tableau/compose.yml, a Tableau port from 1972 to 2071, one 64-hex
#           password of the Tableau reader, and mode 600; the listing of the instance's ports holds exactly one mapping to 1972, on
#           127.0.0.1 and at the Tableau port, and the web port's mapping;
#         - the instance: the schema OcuDocket_BI_Tableau holds the three views, and the account ocudocket_tableau holds only the role
#           OcuDocket_TableauReader;
#         - as that account over JDBC 3.10.5 (the driver Tableau uses, taken from the instance's own image and run in a one-off container
#           of that image, with the password on standard input): each view answers the stack's own count, the late shipments and the
#           orders at stake of each supplier equal expected/<dataset>/<as-of>/tableau-views.json of the tree under test when the
#           instance holds the supplied dataset at 2026-12-11, and IRIS refuses an INSERT, an UPDATE and a DELETE on LateShipments
#           (SQLCODE -35 for an INSERT or a DELETE, -21 or -35 for an UPDATE: the view is not updatable) and on SC_Data.Supplier (-99), and a SELECT on SC_Data.SupplyShipment
#           and on SC_Data.PurchaseOrder (-99) (only the codes and counts are printed); a wrong password does not sign in;
#         - the same reads and refusals after ci/stack.sh restore, and again after a second ./install.sh in the stack, which changes
#           nothing in .env and prints the two Tableau lines;
#         - the password stands in none of the up output, the second install's output, the compose logs or the container's
#           /durable/ocudocket/log (grep -F -f over a scratch file; only counts are printed).
#         - the workbook's queries (Stories 31.2 and 31.3): once, after the install, the JDBC client's mode workbook runs the two statements
#           that the worksheets of bi/tableau/OcuDocket.twb imply (the late shipments and the sales orders at stake of one supplier, each
#           read from its own view with no join, the name bound as ? against the view's own SupplierName, grouped by every shown
#           field) for each row of the Suppliers view: the rows, the days late and the sorted sales order ids equal tableau-views.json,
#           the supplier sets are equal, the workbook's default pick and the members of its Supplier parameter (read from the tree's
#           .twb) are the names of the Suppliers view (the pick is the name of exactly one supplier and the members are the six
#           names), the rows over all picks are the counts of LateShipments and OrdersAtStake (every row belongs to a listed
#           supplier), and a pick that matches nothing gives 0 and 0. The same two statements grouped by position (GROUP BY 1, 2, ...)
#           run for each supplier too, and for the default pick the named form gives the figures of tableau-views.json while the
#           ordinal form gives other counts (DW-534: IRIS reads GROUP BY 1 as a constant, which the workbook's connection
#           customization keeps Tableau from writing). The client and its statements come from this script's folder; the workbook and
#           tableau-views.json come from the tree under test.
#         It prints tableau_seconds= (the whole case) and removes the stack at the end.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
export OCD_STACK_ROOT="$scratch/stacks"
mkdir -p "$OCD_STACK_ROOT"
sname="tab$$"
trap 'bash "$stack" down --name "$sname" >/dev/null 2>&1; cleanup' EXIT
tableau_t0=$SECONDS
reader_java="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/tableau-reader.java"
jar=/usr/irissys/dev/java/lib/1.8/intersystems-jdbc-3.10.5.jar
[ -f "$reader_java" ] || { echo "install-tier: ci/install-tier/tableau-reader.java is missing" >&2; exit 2; }
image=$(sed -n 's/^FROM \([^ ]*\).*/\1/p' "$tree/Dockerfile" 2>/dev/null | head -n 1)
[ -n "$image" ] || { echo "install-tier: the tree's Dockerfile names no FROM image" >&2; exit 2; }
# Docker Desktop reaches the host's published 127.0.0.1 ports through host.docker.internal; elsewhere the one-off container shares the host's network.
if docker info --format '{{.OperatingSystem}}' </dev/null 2>/dev/null | grep -q 'Docker Desktop'; then
  jdbc_host=host.docker.internal
  jdbc_network=""
else
  jdbc_host=127.0.0.1
  jdbc_network="--network host"
fi

up_out=$(bash "$stack" up --env OCUDOCKET_TABLEAU=1 --name "$sname" --from "$tree" 2>&1)
up_rc=$?
tableau_up_seconds=$((SECONDS - tableau_t0))
sdir=$(stack_field "$up_out" dir)
sport=$(stack_field "$up_out" port)
surl=$(stack_field "$up_out" url)
sproject=$(stack_field "$up_out" project)
umask 077
values="$scratch/tableau-values"
: > "$values"
env_value "$sdir" OCUDOCKET_TABLEAU_PASSWORD >> "$values" 2>/dev/null
# leaked <text>: the number of lines of the text that hold the password (0 is the answer a check wants).
leaked() { printf '%s\n' "$1" | grep -c -F -f "$values"; }
# masked: standard input without the lines that hold the password, so that a failure line never prints it.
masked() { grep -v -F -f "$values"; }
if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -s "$values" ]; then
  pass "tableau: ci/stack.sh up --env OCUDOCKET_TABLEAU=1 started the stack ($tableau_up_seconds s): $surl"
else
  fail "tableau: ci/stack.sh up --env OCUDOCKET_TABLEAU=1 exit $up_rc: $(printf '%s\n' "$up_out" | tail -n 8 | masked)"
  echo "tableau_seconds=$((SECONDS - tableau_t0))"
  exit 1
fi

# The stack's .env.
tport=$(env_value "$sdir" OCUDOCKET_TABLEAU_PORT)
hex_ok=1
case $(cat "$values") in *[!0-9a-f]* | '') hex_ok=0 ;; esac
[ "$(wc -c < "$values" | tr -d ' ')" -eq 65 ] || hex_ok=0
mode=$(ls -l "$sdir/.env" | cut -c1-10)
compose_lines=$(grep -c '^COMPOSE_FILE=' "$sdir/.env")
password_lines=$(grep -c '^OCUDOCKET_TABLEAU_PASSWORD=' "$sdir/.env")
port_lines=$(grep -c '^OCUDOCKET_TABLEAU_PORT=' "$sdir/.env")
if [ "$(env_value "$sdir" COMPOSE_FILE)" = "docker-compose.yml:bi/tableau/compose.yml" ] && [ "$compose_lines" = 1 ] && [ "$password_lines" = 1 ] && [ "$port_lines" = 1 ] \
  && [ "$tport" -ge 1972 ] 2>/dev/null && [ "$tport" -le 2071 ] && [ "$hex_ok" = 1 ] && [ "$mode" = "-rw-------" ]; then
  pass "tableau: .env holds one COMPOSE_FILE line that names bi/tableau/compose.yml, the Tableau port $tport, one 64-hex password, and is mode 600"
else
  fail "tableau: .env COMPOSE_FILE '$(env_value "$sdir" COMPOSE_FILE)' ($compose_lines lines), Tableau port '$tport' ($port_lines lines), password lines $password_lines, hex $hex_ok, mode $mode"
fi

# The instance's ports: one mapping to 1972, on 127.0.0.1 and at the Tableau port, and the web port's.
ports=$(cd "$sdir" && docker compose ps --format '{{.Ports}}' </dev/null 2>/dev/null)
mapped=$(printf '%s\n' "$ports" | tr ', ' '\n\n' | grep -c -e '->1972/tcp')
if [ "$mapped" = 1 ] && printf '%s\n' "$ports" | tr ', ' '\n\n' | grep -qx "127.0.0.1:$tport->1972/tcp" && printf '%s\n' "$ports" | grep -q ":$sport->52773"; then
  pass "tableau: the instance publishes 127.0.0.1:$tport->1972/tcp and no other mapping to 1972, and the web port $sport"
else
  fail "tableau: the listing of the ports is: ${ports//$'\n'/ | }"
fi

# The instance's own figures and the account, read in the stack's session.
tableau_figures() {
  session_lines "$1" SC <<'COS'
Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_BI_Tableau.Suppliers") Do rs.%Next() Write !, "RES count Suppliers ", rs.n
Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_BI_Tableau.LateShipments") Do rs.%Next() Write !, "RES count LateShipments ", rs.n
Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_BI_Tableau.OrdersAtStake") Do rs.%Next() Write !, "RES count OrdersAtStake ", rs.n
Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'OcuDocket_BI_Tableau' ORDER BY TABLE_NAME") Set names = "" While rs.%Next() { Set names = names _ $Select(names = "": "", 1: ",") _ rs.%GetData(1) } Write !, "RES views ", names
Write !, "RES roles ", ##class(OcuDocket.Ops.ServiceAccount).RolesHeld("ocudocket_tableau")
Write !, "RES dataset ", ##class(OcuDocket.Core.Config).Dataset(), " ", ##class(OcuDocket.Core.Config).AsOf()
COS
}
figures=$(tableau_figures "$sdir")
if [ "$(printf '%s\n' "$figures" | sed -n 's/^RES views //p')" = "LateShipments,OrdersAtStake,Suppliers" ] && [ "$(printf '%s\n' "$figures" | sed -n 's/^RES roles //p')" = OcuDocket_TableauReader ]; then
  pass "tableau: the schema OcuDocket_BI_Tableau holds the three views, and the account ocudocket_tableau holds only the role OcuDocket_TableauReader"
else
  fail "tableau: views '$(printf '%s\n' "$figures" | sed -n 's/^RES views //p')', the account's roles '$(printf '%s\n' "$figures" | sed -n 's/^RES roles //p')'"
fi
dataset_line=$(printf '%s\n' "$figures" | sed -n 's/^RES dataset //p')

# tableau_client <mode>: the JDBC client in a one-off container of the instance's image; the password of the stack's .env is on its
# standard input. Prints its lines (counts, SQL codes, and in the mode workbook supplier ids and names and sales order ids; never the
# password).
tableau_client() {
  env_value "$sdir" OCUDOCKET_TABLEAU_PASSWORD | docker run --rm -i $jdbc_network -v "$reader_java:/work/TableauReader.java:ro" --entrypoint java "$image" \
    -cp "$jar" /work/TableauReader.java "$jdbc_host" "$tport" ocudocket_tableau "$1" 2>/dev/null
}

# tableau_expected <file> <kind> <field>: the rows "<SUPPLIER UID> <value>" of tableau-views.json for one kind (late, at-stake) and one
# field (shipments, days, orders, ids), the uid in upper case as the views show it.
tableau_expected() {
  python3 -I - "$1" "$2" "$3" <<'PY'
import json, sys
figures = json.load(open(sys.argv[1]))["figures"]
for name, value in figures.items():
    parts = name.split(".")
    if parts[0] == sys.argv[2] and parts[2] == sys.argv[3]:
        print(parts[1].upper(), value)
PY
}

# tableau_rows <label>: the read and refusal rows of the integration, for one point of the case.
tableau_rows() {
  local got want expected_file late_ok=1 stake_ok=1 name n lc code refused_ok=1 label uid
  figures=$(tableau_figures "$sdir")
  got=$(tableau_client read | tr -d '\r')
  if printf '%s\n' "$got" | grep -qx 'login ok'; then pass "tableau: $1: the account ocudocket_tableau signs in over JDBC at 127.0.0.1:$tport"; else fail "tableau: $1: the sign-in answers '$(printf '%s\n' "$got" | head -n 1)'"; return; fi
  for name in Suppliers LateShipments OrdersAtStake; do
    want=$(printf '%s\n' "$figures" | sed -n "s/^RES count $name //p")
    n=$(printf '%s\n' "$got" | sed -n "s/^count $name //p")
    if [ -n "$want" ] && [ "$n" = "$want" ]; then pass "tableau: $1: $name answers the instance's own count ($n)"; else fail "tableau: $1: $name answers '$n', the instance counts '$want'"; fi
  done
  expected_file="$tree/expected/supplied/2026-12-11/tableau-views.json"
  # The figures of tableau-views.json are compared on the supplied dataset at 2026-12-11, which a stack of this tree holds; any other
  # state, a missing file or a file without figures fails, so that a row never passes with nothing compared.
  late_want=""
  stake_want=""
  [ -f "$expected_file" ] && late_want=$(tableau_expected "$expected_file" late shipments 2>/dev/null) && stake_want=$(tableau_expected "$expected_file" at-stake orders 2>/dev/null)
  if [ "$dataset_line" = "supplied 2026-12-11" ] && [ -n "$late_want" ] && [ -n "$stake_want" ]; then
    while read -r uid want; do
      n=$(printf '%s\n' "$got" | sed -n "s/^late $uid //p")
      [ "${n:-0}" = "$want" ] || { late_ok=0; fail "tableau: $1: $uid has ${n:-0} late shipments, tableau-views.json says $want"; }
    done <<< "$late_want"
    while read -r uid want; do
      n=$(printf '%s\n' "$got" | sed -n "s/^stake $uid //p")
      [ "${n:-0}" = "$want" ] || { stake_ok=0; fail "tableau: $1: $uid has ${n:-0} orders at stake, tableau-views.json says $want"; }
    done <<< "$stake_want"
    [ "$late_ok" = 1 ] && pass "tableau: $1: the late shipments of $(printf '%s\n' "$late_want" | wc -l | tr -d ' ') suppliers equal tableau-views.json"
    [ "$stake_ok" = 1 ] && pass "tableau: $1: the orders at stake of $(printf '%s\n' "$stake_want" | wc -l | tr -d ' ') suppliers equal tableau-views.json"
  else
    fail "tableau: $1: nothing to compare with tableau-views.json (the instance holds '$dataset_line', the file is $([ -f "$expected_file" ] && echo present || echo missing), figures read: late $(printf '%s' "$late_want" | grep -c .), at stake $(printf '%s' "$stake_want" | grep -c .))"
  fi
  # The views are not updatable (IRIS answers -35 to an INSERT or a DELETE and -21 or -35 to an UPDATE of a view before it looks at
  # a privilege, for every account); the tables and the two base-table reads answer the privilege violation -99.
  for label in insert-view:-35 update-view:-21,-35 delete-view:-35 insert-table:-99 update-table:-99 delete-table:-99 select-shipments:-99 select-orders:-99; do
    code=$(printf '%s\n' "${got}" | sed -n "s/^refused ${label%%:*} //p")
    case ",${label##*:}," in
      *",$code,"*) [ -n "$code" ] || { refused_ok=0; fail "tableau: $1: ${label%%:*} answers nothing"; } ;;
      *) refused_ok=0; fail "tableau: $1: ${label%%:*} answers '${code:-nothing}' (SQLCODE ${label##*:} wanted)" ;;
    esac
  done
  [ "$refused_ok" = 1 ] && pass "tableau: $1: IRIS refuses an INSERT, an UPDATE and a DELETE on LateShipments (SQLCODE -35, -21 or -35, and -35: not updatable) and on SC_Data.Supplier (-99), and a SELECT on SC_Data.SupplyShipment and on SC_Data.PurchaseOrder (-99)"
  lc=$(printf '%s\n' "$got" | grep -c '^allowed ')
  [ "$lc" = 0 ] || fail "tableau: $1: $lc statement(s) that must be refused ran"
}

tableau_rows "after the install"

# The workbook's queries (Stories 31.2 and 31.3): the two tables of bi/tableau/OcuDocket.twb (python/tests/test_tableau_workbook.py ties the client's
# statements to the worksheets), run as the account through the published port for the workbook's default pick and for every supplier.
tableau_workbook_rows() {
  local workbook="$tree/bi/tableau/OcuDocket.twb" expected_file="$tree/expected/supplied/2026-12-11/tableau-views.json"
  local got parameter pick members uid name have bad=0 compared=0 failed_lines pick_uid="" sum_late sum_stake all_line none_line
  local late_n late_d stake_n stake_ids late_days_want stake_ids_want late_want stake_want want ordinal named_late named_stake
  got=$(tableau_client workbook | tr -d '\r')
  failed_lines=$(printf '%s\n' "$got" | grep '^workbook failed ')
  [ "$(leaked "$got")" = 0 ] || { fail "tableau: workbook: the password stands in $(leaked "$got") lines of the client output"; return; }
  if ! printf '%s\n' "$got" | grep -qx 'login ok'; then fail "tableau: workbook: the sign-in answers '$(printf '%s\n' "$got" | head -n 1)'"; return; fi
  [ -z "$failed_lines" ] || { fail "tableau: workbook: a statement failed: $(printf '%s\n' "$failed_lines" | tr '\n' ';')"; return; }
  # The workbook's Supplier parameter ([Parameter 1] of the data source Parameters): its default value and its members, quotes removed.
  parameter=$(python3 -I - "$workbook" <<'PY'
import sys
import xml.etree.ElementTree as ET


def plain(value):
    value = value or ""
    return value[1:-1] if len(value) > 1 and value[0] == value[-1] == '"' else value


for source in ET.parse(sys.argv[1]).getroot().find("datasources").findall("datasource"):
    if source.get("name") == "Parameters":
        for column in source.findall("column"):
            if column.get("name") == "[Parameter 1]":
                print("pick", plain(column.get("value")))
                for member in column.iter("member"):
                    print("member", plain(member.get("value")))
PY
)
  pick=$(printf '%s\n' "$parameter" | sed -n 's/^pick //p')
  members=$(printf '%s\n' "$parameter" | sed -n 's/^member //p')
  late_want=""
  stake_want=""
  late_days_want=""
  stake_ids_want=""
  if [ -f "$expected_file" ]; then
    late_want=$(tableau_expected "$expected_file" late shipments 2>/dev/null)
    late_days_want=$(tableau_expected "$expected_file" late days 2>/dev/null)
    stake_want=$(tableau_expected "$expected_file" at-stake orders 2>/dev/null)
    stake_ids_want=$(tableau_expected "$expected_file" at-stake ids 2>/dev/null)
  fi
  if [ "$dataset_line" != "supplied 2026-12-11" ] || [ -z "$late_want" ] || [ -z "$stake_want" ] || [ -z "$late_days_want" ] || [ -z "$stake_ids_want" ] || [ -z "$pick" ] || [ -z "$members" ]; then
    fail "tableau: workbook: nothing to compare with tableau-views.json (the instance holds '$dataset_line', the default pick is '$pick', the parameter's members read: $(printf '%s' "$members" | grep -c .), figures read: late $(printf '%s' "$late_want" | grep -c .), days $(printf '%s' "$late_days_want" | grep -c .), at stake $(printf '%s' "$stake_want" | grep -c .), ids $(printf '%s' "$stake_ids_want" | grep -c .))"
    return
  fi
  # Each supplier of the view: the four figures of the two tables.
  while read -r _ _ uid name; do
    [ -n "$uid" ] || continue
    compared=$((compared + 1))
    [ "$name" != "$pick" ] || pick_uid="$uid"
    have=$(printf '%s\n' "$got" | sed -n "s/^workbook late $uid //p")
    late_n=${have%% *}; late_d=${have#* }
    have=$(printf '%s\n' "$got" | sed -n "s/^workbook stake $uid //p")
    stake_n=${have%% *}; stake_ids=${have#"$stake_n"}; stake_ids=${stake_ids# }; stake_ids=${stake_ids% }
    want=$(printf '%s\n' "$late_want" | sed -n "s/^$uid //p")
    [ "$late_n" = "$want" ] || { bad=1; fail "tableau: workbook: $name ($uid) shows ${late_n:-no} late shipments, tableau-views.json says ${want:-none}"; }
    want=$(printf '%s\n' "$late_days_want" | sed -n "s/^$uid //p")
    [ "$late_d" = "$want" ] || { bad=1; fail "tableau: workbook: $name ($uid) shows ${late_d:-no} days late in all, tableau-views.json says ${want:-none}"; }
    want=$(printf '%s\n' "$stake_want" | sed -n "s/^$uid //p")
    [ "$stake_n" = "$want" ] || { bad=1; fail "tableau: workbook: $name ($uid) shows ${stake_n:-no} sales orders at stake, tableau-views.json says ${want:-none}"; }
    want=$(printf '%s\n' "$stake_ids_want" | sed -n "s/^$uid //p")
    [ "$stake_ids" = "$want" ] || { bad=1; fail "tableau: workbook: $name ($uid) shows other sales orders at stake than tableau-views.json (${stake_n:-no} against $(printf '%s' "$want" | wc -w | tr -d ' ') ids)"; }
  done < <(printf '%s\n' "$got" | grep '^workbook name ')
  # The supplier sets are equal.
  have=$(printf '%s\n' "$got" | sed -n 's/^workbook name \([^ ]*\) .*/\1/p' | sort)
  if [ "$have" = "$(printf '%s\n' "$late_want" | cut -d' ' -f1 | sort)" ] && [ "$have" = "$(printf '%s\n' "$stake_want" | cut -d' ' -f1 | sort)" ]; then
    pass "tableau: workbook: the view lists the $(printf '%s\n' "$late_want" | wc -l | tr -d ' ') suppliers of tableau-views.json and no other"
  else
    bad=1; fail "tableau: workbook: the suppliers of the view ($(printf '%s\n' "$got" | grep -c '^workbook name ')) are not the suppliers of tableau-views.json ($(printf '%s\n' "$late_want" | wc -l | tr -d ' '))"
  fi
  if [ "$compared" -gt 0 ] && [ "$bad" = 0 ]; then
    pass "tableau: workbook: for each of $compared suppliers the late shipments, the days late and the sales orders at stake of the two tables equal tableau-views.json"
  fi
  # The default pick.
  if [ -n "$pick_uid" ] && [ "$(printf '%s\n' "$got" | grep '^workbook name ' | cut -d' ' -f4- | grep -Fxc -- "$pick")" = 1 ]; then
    pass "tableau: workbook: the default pick '$pick' is the supplier $pick_uid ($(printf '%s\n' "$late_want" | sed -n "s/^$pick_uid //p") late shipments, $(printf '%s\n' "$stake_want" | sed -n "s/^$pick_uid //p") sales orders at stake)"
  else
    fail "tableau: workbook: the default pick '$pick' is not the name of exactly one supplier of the view"
  fi
  # The members of the Supplier parameter are the names of the Suppliers view, as sets, six each.
  have=$(printf '%s\n' "$got" | grep '^workbook name ' | cut -d' ' -f4- | LC_ALL=C sort)
  if [ "$(printf '%s\n' "$members" | LC_ALL=C sort)" = "$have" ] && [ "$(printf '%s\n' "$members" | grep -c .)" = "$(printf '%s\n' "$have" | grep -c .)" ]; then
    pass "tableau: workbook: the $(printf '%s\n' "$members" | grep -c .) members of the Supplier parameter are the names of the Suppliers view, and no other"
  else
    fail "tableau: workbook: the Supplier parameter lists $(printf '%s\n' "$members" | grep -c .) names, the Suppliers view $(printf '%s\n' "$have" | grep -c .), and they are not the same set"
  fi
  # DW-534: for the default pick the named GROUP BY gives one row for each shipment and each order; the ordinal form gives other counts.
  ordinal=$(printf '%s\n' "$got" | sed -n "s/^workbook ordinal $pick_uid //p")
  named_late=$(printf '%s\n' "$late_want" | sed -n "s/^$pick_uid //p")
  named_stake=$(printf '%s\n' "$stake_want" | sed -n "s/^$pick_uid //p")
  have=$(printf '%s\n' "$got" | sed -n "s/^workbook late $pick_uid //p")
  have=${have%% *}
  want=$(printf '%s\n' "$got" | sed -n "s/^workbook stake $pick_uid //p")
  want=${want%% *}
  if [ -n "$pick_uid" ] && [ -n "$ordinal" ] && [ -n "$named_late" ] && [ -n "$named_stake" ] && [ "$have" = "$named_late" ] && [ "$want" = "$named_stake" ] && [ "${ordinal%% *}" != "$named_late" ] && [ "${ordinal#* }" != "$named_stake" ]; then
    pass "tableau: workbook: DW-534: for '$pick' the named GROUP BY gives $have late shipments and $want sales orders, the ordinal GROUP BY gives ${ordinal%% *} and ${ordinal#* }"
  else
    fail "tableau: workbook: DW-534: for '$pick' the named GROUP BY gives '${have:-nothing}' and '${want:-nothing}' rows (tableau-views.json says '$named_late' and '$named_stake'), the ordinal GROUP BY gives '${ordinal:-nothing}', which must differ"
  fi
  # Every row belongs to a listed supplier: the rows over all picks are the counts of the two views.
  sum_late=$(printf '%s\n' "$got" | awk '$1 == "workbook" && $2 == "late" { s += $4 } END { print s + 0 }')
  sum_stake=$(printf '%s\n' "$got" | awk '$1 == "workbook" && $2 == "stake" { s += $4 } END { print s + 0 }')
  all_line=$(printf '%s\n' "$got" | sed -n 's/^workbook all //p')
  if [ -n "$all_line" ] && [ "$sum_late $sum_stake" = "$all_line" ]; then
    pass "tableau: workbook: the rows over all picks ($sum_late late shipments, $sum_stake sales orders) are the counts of LateShipments and OrdersAtStake: every row belongs to a listed supplier"
  else
    fail "tableau: workbook: the rows over all picks are '$sum_late $sum_stake', the views count '${all_line:-nothing}'"
  fi
  # A pick that matches nothing.
  none_line=$(printf '%s\n' "$got" | sed -n 's/^workbook none //p')
  if [ "$none_line" = "0 0" ]; then pass "tableau: workbook: a pick that matches no supplier gives 0 late shipments and 0 sales orders at stake"; else fail "tableau: workbook: a pick that matches no supplier gives '${none_line:-nothing}'"; fi
}

tableau_workbook_rows

# A wrong password does not sign in (the refusal's code is printed, never the password).
wrong=$(printf 'not-the-password\n' | docker run --rm -i $jdbc_network -v "$reader_java:/work/TableauReader.java:ro" --entrypoint java "$image" \
  -cp "$jar" /work/TableauReader.java "$jdbc_host" "$tport" ocudocket_tableau login 2>/dev/null | tr -d '\r')
case $wrong in
  'login refused '*) pass "tableau: a wrong password does not sign in ($wrong)" ;;
  *) fail "tableau: a wrong password answers '$wrong'" ;;
esac

# Restore: the views and the account are in the saved copy.
bash "$stack" restore --name "$sname" >/dev/null 2>&1
restore_rc=$?
if [ "$restore_rc" -eq 0 ] && wait_status "$surl" sam ocudocket 120; then
  pass "tableau: ci/stack.sh restore ended and the status call answers"
  tableau_rows "after the restore"
else
  fail "tableau: restore ended with $restore_rc or the status call does not answer"
fi

# A second ./install.sh: .env is as it was, the two Tableau lines are printed, and no value is.
cp "$sdir/.env" "$scratch/tableau-env-before"
second=$(cd "$sdir" && ./install.sh 2>&1 </dev/null)
second_rc=$?
if [ "$second_rc" -eq 0 ] && cmp -s "$sdir/.env" "$scratch/tableau-env-before" && [ "$(ls -l "$sdir/.env" | cut -c1-10)" = "-rw-------" ] \
  && printf '%s\n' "$second" | grep -qx "  Tableau:  jdbc:IRIS://127.0.0.1:$tport/SC" \
  && printf '%s\n' "$second" | grep -qx '  Tableau account:  ocudocket_tableau (its password is OCUDOCKET_TABLEAU_PASSWORD in .env)' && [ "$(leaked "$second")" = 0 ]; then
  pass "tableau: a second ./install.sh changes nothing in .env, prints the Tableau address and the account line, and prints no password (count 0)"
else
  fail "tableau: the second ./install.sh exit $second_rc, .env changed $(cmp -s "$sdir/.env" "$scratch/tableau-env-before" && echo no || echo yes), password printed $(leaked "$second"): $(printf '%s\n' "$second" | grep -v '^Waiting, ' | tail -n 4 | masked)"
fi
tableau_rows "after the second install"

# No password in any log.
logs=$(cd "$sdir" && docker compose logs --no-color </dev/null 2>&1)
instlog=$(in_tree "$sdir" cat /durable/ocudocket/log | tr -d '\r')
if [ -n "$logs" ] && [ -n "$instlog" ] && [ "$(leaked "$up_out")" = 0 ] && [ "$(leaked "$logs")" = 0 ] && [ "$(leaked "$instlog")" = 0 ]; then
  pass "tableau: the password stands in none of the up output, the compose logs ($(printf '%s\n' "$logs" | wc -l | tr -d ' ') lines) or /durable/ocudocket/log ($(printf '%s\n' "$instlog" | wc -l | tr -d ' ') lines): count 0"
else
  fail "tableau: the password in the up output $(leaked "$up_out"), in the compose logs $(leaked "$logs"), in the installer log $(leaked "$instlog") (read: $(printf '%s\n' "$logs" | wc -l | tr -d ' ') and $(printf '%s\n' "$instlog" | wc -l | tr -d ' ') lines)"
fi

bash "$stack" down --name "$sname" >/dev/null 2>&1
left=$(bash "$stack" ls 2>/dev/null | awk -v p="$sproject" '$1 == p' | wc -l | tr -d ' ')
if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "tableau: down removed the project, its volumes and the folder"; else fail "tableau: down left projects $left, folder $([ -e "$sdir" ] && echo present || echo gone)"; fi
tableau_seconds=$((SECONDS - tableau_t0))
echo "tableau_seconds=$tableau_seconds"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### Tableau case"
    echo ""
    echo "- tableau_seconds=$tableau_seconds"
  } >> "$GITHUB_STEP_SUMMARY"
fi
if [ "$fails" -ne 0 ]; then
  echo "install-tier: $fails check(s) failed"
  exit 1
fi
echo "install-tier: all checks passed"
exit 0
