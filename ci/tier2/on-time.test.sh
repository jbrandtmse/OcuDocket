#!/usr/bin/env bash
# Tier 2: the on-time KPI over HTTP as sam, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh).
# It switches step 1 on ("0 1"), runs the installer's declarations for it (OcuDocket.Ops.Installer.RunDeclarations: step 1's
# readings object among them, which a step 1 recompute reads) and OcuDocket.Test.Product.KpiFixture.Declared in an SC session (the loaded declarations are
# applied and the cube OcuDocketOnTime is built), and then, signed in as sam with HTTP Basic, reads GET /v1/kpis:
#   1. it answers 200 and the body validates against the 200 response of listKpis in contract/kpis.json (ci/contract.py validate);
#   2. the list holds OcuOnTime after every declaration of a lower grid place (the places and class names are read in a session
#      and sorted here), and has no other order;
#   3. the OcuOnTime tile has the Fixed name and muted line, and six rows, in supplier uid order, whose name is the supplier's name
#      in SC_Data.Supplier and whose share text, value and two counts equal the engine owner's file
#      expected/<dataset>/<as-of>/step-1-engine.json (on-time.<uid>.delivered, .on-time and .share), for the dataset and the
#      as-of date that the stack's install recorded (Config.Dataset and Config.AsOf); a missing file fails the run.
# The step list is put back as it was, also on a failure. The script prints on_time_fails=<n> and exits non-zero when n > 0, and
# also when the exit trap cannot remove the extra suppliers of the tier 2 mode (its FAIL line comes after on_time_fails).
# With OCD_ON_TIME_FRESH=1 (the install tier's --on-time case, on a stack installed with step 1 on) it changes no step list (the
# exit trap writes back, unchanged, the one it read) and calls nothing that builds: instead of the fixture it asserts in a session that step 1 is on as installed, that the step after the
# install passed with the line "STEP install-commands sent OcuDocket.Flow.Recompute applied", and that the cube holds one fact for
# each supply shipment (and at least one); the checks of the list are the same, and they are followed by the checks of task check 1
# (GET /v1/kpis/task-checks as sam: contract-valid, task 1 with six rows in supplier uid order; on the supplied dataset at 2026-12-11 each
# row's now and README texts equal "<share>% <counts text>" from the engine owner's file and its mark is matches; on any other install
# task 1 compares nothing, with the other-data line, the file's now texts and no expected value and no mark).
# In the tier 2 mode, after its checks, OcuDocket.Test.BI.OnTimeMembers.Make adds two suppliers (zz-ontime-a, which has the name of
# the second supplier and one of two deliveries on time, and zz-ontime-b, with none of two on time) and one Recompute, and
# GET /v1/kpis and GET /v1/kpis/task-checks as sam show them: contract-valid, eight rows in uid order, the two rows of one name and
# the none-on-time row with their own counts, the six suppliers' tile rows as they were before, and in task check 1 the README's
# value and the mark matches on the six rows, and no README value on the two extra ones (their own keys have none; marked
# differs). The exit trap removes the rows (Make's Remove) before it puts the step list back.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-on-time.XXXXXX") || exit 1

fresh=${OCD_ON_TIME_FRESH:-0}
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

# The step list as the stack holds it now, as <$Data>|<value>.
original=$(session <<'LINES' | sed -n 's/^RES steps //p'
Write !,"RES steps ",$Data(^OcuDocket.Config("steps")),"|",$Get(^OcuDocket.Config("steps"))
LINES
)
if [ -z "$original" ]; then
  echo "FAIL on-time: the stack's step list could not be read"
  echo "on_time_fails=1"
  exit 1
fi

members_made=0
cleanup() {
  local rc=$?
  if [ "$members_made" = 1 ]; then
    removed=$(session <<'LINES' | sed -n 's/^RES removed //p'
Set ^OcuDocket.Config("steps") = "0 1"
Set sc = ##class(OcuDocket.Test.BI.OnTimeMembers).Remove()
Write !,"RES removed ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
    if [ "$removed" != ok ]; then
      echo "FAIL on-time: the extra suppliers were not removed: $removed"
      rc=1
    fi
  fi
  if [ "${original%%|*}" = 0 ]; then
    session > /dev/null <<'LINES'
Kill ^OcuDocket.Config("steps")
LINES
  else
    session > /dev/null <<LINES
Set ^OcuDocket.Config("steps") = "${original#*|}"
LINES
  fi
  exit "$rc"
}
trap cleanup EXIT

if [ "$fresh" = 1 ]; then
  # The install's own work, read only: this block writes no step list and builds nothing.
  session > "$scratch/fresh.out" <<'LINES'
Write !,"RES step1 ",##class(OcuDocket.Core.Config).IsOn("1")
Write !,"RES after ",##class(OcuDocket.Core.Config).AfterInstallOutcome()
Set i = "" For { Set i = $Order(^OcuDocket.Config("afterInstall", "line", i)) Quit:i=""  Write !,"RES line ",^OcuDocket.Config("afterInstall", "line", i) }
Set r = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) n FROM OcuDocket_BI_OnTime.Fact") Do r.%Next() Write !,"RES facts ",r.n
Set r = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) n FROM SC_Data.SupplyShipment") Do r.%Next() Write !,"RES shipments ",r.n
LINES
  if grep -qx 'RES step1 1' "$scratch/fresh.out"; then pass "on-time: step 1 is on as installed"; else fail "on-time: step 1 is not on as installed"; fi
  if grep -qx 'RES after passed' "$scratch/fresh.out"; then pass "on-time: the step after the install passed"; else fail "on-time: the step after the install is '$(sed -n 's/^RES after //p' "$scratch/fresh.out")'"; fi
  if grep -qx 'RES line STEP install-commands sent OcuDocket.Flow.Recompute applied' "$scratch/fresh.out"; then pass "on-time: the install's recompute was sent and applied"; else fail "on-time: the step after the install holds no line for the applied recompute"; fi
  facts=$(sed -n 's/^RES facts //p' "$scratch/fresh.out")
  shipments=$(sed -n 's/^RES shipments //p' "$scratch/fresh.out")
  case $facts$shipments in
    '' | *[!0-9]*) fail "on-time: the cube's facts and the supply shipments could not be counted ($facts, $shipments)" ;;
    *)
      if [ "$facts" -gt 0 ] && [ "$facts" = "$shipments" ]; then pass "on-time: the install's recompute built the cube: $facts facts, one for each of $shipments supply shipments"; else fail "on-time: the cube holds $facts facts for $shipments supply shipments"; fi
      ;;
  esac
else
  declared=$(session <<'LINES' | sed -n 's/^RES declared //p'
Set ^OcuDocket.Config("steps") = "0 1"
Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
If sc Set sc = ##class(OcuDocket.Test.Product.KpiFixture).Declared()
Write !,"RES declared ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
  if [ "$declared" = ok ]; then pass "on-time: the declarations are applied and the cube is built"; else
    fail "on-time: the declarations were not applied: $declared"
    echo "on_time_fails=$fails"
    exit 1
  fi
fi

# The KPI declarations as the Kpi area orders them: <grid place>|<class>|<KPI name>; the suppliers: <uid>|<name>.
session > "$scratch/session.out" <<'LINES'
Set list = ##class(OcuDocket.Api.Kpi).Declarations(0), iterator = list.%GetIterator()
While iterator.%GetNext(.index, .class) { Write !,"RES place ",$Parameter(class, "GridPlace"),"|",class,"|",$Parameter(class, "KpiName") }
Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, name FROM SC_Data.Supplier ORDER BY uid")
While result.%Next() { Write !,"RES supplier ",result.%Get("uid"),"|",result.%Get("name") }
Write !,"RES install ",##class(OcuDocket.Core.Config).Dataset(),"|",##class(OcuDocket.Core.Config).AsOf()
LINES
sed -n 's/^RES place //p' "$scratch/session.out" > "$scratch/places.txt"
sed -n 's/^RES supplier //p' "$scratch/session.out" > "$scratch/suppliers.txt"
install=$(sed -n 's/^RES install //p' "$scratch/session.out")
expected_file="$root/expected/${install%%|*}/${install#*|}/step-1-engine.json"
if [ -n "${install%%|*}" ] && [ -n "${install#*|}" ] && [ -f "$expected_file" ]; then pass "on-time: the engine owner's file ${expected_file#"$root"/} is there"; else fail "on-time: the engine owner's file for the install '$install' is missing: $expected_file"; fi
if [ -s "$scratch/places.txt" ] && [ -s "$scratch/suppliers.txt" ]; then pass "on-time: the declarations and the suppliers are read"; else fail "on-time: the declarations or the suppliers could not be read"; fi

answer=$(curl -s -m 60 -o "$scratch/list.json" -w '%{http_code}|%{content_type}' -u sam:ocudocket "$url/v1/kpis" 2> /dev/null)
code=${answer%%|*}
if [ "$code" = 200 ]; then pass "on-time: GET /v1/kpis as sam answers 200"; else fail "on-time: GET /v1/kpis answered $code with $(head -c 200 "$scratch/list.json")"; fi
case ${answer#*|} in application/json*) pass "on-time: GET /v1/kpis answers JSON" ;; *) fail "on-time: GET /v1/kpis answers the content type '${answer#*|}'" ;; esac
if out=$(python3 -I "$root/ci/contract.py" validate contract/kpis.json listKpis 200 "$scratch/list.json" "$root" 2>&1); then
  pass "on-time: the list validates against contract/kpis.json"
else
  fail "on-time: the list does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
fi

# The checks of the list against the declarations, the suppliers and the engine owner's file: one FAIL or PASS line each.
python3 -I - "$scratch/list.json" "$scratch/places.txt" "$scratch/suppliers.txt" "$expected_file" > "$scratch/checks.out" <<'PY'
import json
import sys

list_file, places_file, suppliers_file, expected_file = sys.argv[1:5]
try:
    data = json.load(open(list_file))["data"]
    declared = [line.rstrip("\n").split("|") for line in open(places_file) if line.strip()]
    suppliers = [line.rstrip("\n").split("|", 1) for line in open(suppliers_file) if line.strip()]
    figures = json.load(open(expected_file))["figures"]
except (OSError, ValueError, KeyError) as error:
    print("FAIL on-time: the inputs could not be read: %s" % error)
    sys.exit(0)

ids = [item["id"] for item in data]
ordered = [kpi for place, cls, kpi in sorted(declared, key=lambda row: (int(row[0]) if row[0] else 1000000, row[1]))]
if ids == ordered and "OcuOnTime" in ids:
    print("PASS on-time: the list holds OcuOnTime after every declaration of a lower grid place, in the declarations' order")
else:
    print("FAIL on-time: the list holds %s, the declarations order %s" % (ids, ordered))

tiles = [item for item in data if item["id"] == "OcuOnTime"]
if len(tiles) != 1:
    print("FAIL on-time: the list holds %d OcuOnTime tiles" % len(tiles))
    sys.exit(0)
tile = tiles[0]
if tile["name"] == "On-time share by supplier":
    print("PASS on-time: the tile has the Fixed name")
else:
    print("FAIL on-time: the tile's name is %r" % tile["name"])
if tile.get("setting") == "Delivered shipments only, against the requested delivery date.":
    print("PASS on-time: the tile has the Fixed muted line")
else:
    print("FAIL on-time: the tile's muted line is %r" % tile.get("setting"))
rows = tile.get("rows", [])
if [row["name"] for row in rows] == [name for uid, name in suppliers] and len(rows) == 6:
    print("PASS on-time: six rows, in supplier uid order, named by SC_Data.Supplier")
else:
    print("FAIL on-time: the rows are %s, the suppliers %s" % ([row["name"] for row in rows], [name for uid, name in suppliers]))
for (uid, name), row in zip(suppliers, rows):
    key = "on-time.%s" % uid.lower()
    try:
        got = (row["value"]["text"], row["value"]["value"], row["counts"]["count"]["value"], row["counts"]["total"]["value"])
    except (KeyError, TypeError):
        got = None
    want = ("%s%%" % figures[key + ".share"], str(figures[key + ".share"]), str(figures[key + ".on-time"]), str(figures[key + ".delivered"])) if key + ".share" in figures else None
    if got is not None and got == want:
        print("PASS on-time: %s has %s%% from %s of %s, as the engine's file says" % (name, want[1], want[2], want[3]))
    else:
        print("FAIL on-time: %s reads %s, the engine's file says %s" % (name, got, want))
PY
py=$?
cat "$scratch/checks.out"
if [ "$py" -ne 0 ] || [ ! -s "$scratch/checks.out" ]; then fail "on-time: the list checks did not run to the end (exit $py)"; fi
fails=$((fails + $(grep -c '^FAIL' "$scratch/checks.out")))

# Task check 1 (fresh mode only: its cube is the install's own, so nothing here builds): GET /v1/kpis/task-checks as sam answers 200,
# validates against listKpiTaskChecks and holds task 1. On the supplied dataset at 2026-12-11 task 1 compares, with six rows in
# supplier uid order whose checked is the supplier's name, whose now and expected texts are "<share>% <the catalog's counts text
# filled with the on-time and the delivered count>" from the engine owner's file, and each marked matches. On any other install it
# compares nothing: notCompared is set, the six rows' now texts are the file's, and no row has an expected value or a mark.
if [ "$fresh" = 1 ]; then
  answer=$(curl -s -m 60 -o "$scratch/checks.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/kpis/task-checks" 2> /dev/null)
  if [ "$answer" = 200 ]; then pass "on-time: GET /v1/kpis/task-checks as sam answers 200"; else fail "on-time: GET /v1/kpis/task-checks answered $answer with $(head -c 200 "$scratch/checks.json")"; fi
  if out=$(python3 -I "$root/ci/contract.py" validate contract/kpis.json listKpiTaskChecks 200 "$scratch/checks.json" "$root" 2>&1); then
    pass "on-time: the task checks validate against contract/kpis.json"
  else
    fail "on-time: the task checks do not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
  fi
  python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null
  python3 -I - "$scratch/checks.json" "$scratch/suppliers.txt" "$expected_file" "$scratch/catalog.json" "$install" > "$scratch/task-checks.out" <<'PY'
import json
import sys

checks_file, suppliers_file, expected_file, catalog_file, install = sys.argv[1:6]
try:
    data = json.load(open(checks_file))["data"]
    suppliers = [line.rstrip("\n").split("|", 1) for line in open(suppliers_file) if line.strip()]
    figures = json.load(open(expected_file))["figures"]
    counts = json.load(open(catalog_file))["kpis.tile.counts"]
except (OSError, ValueError, KeyError) as error:
    print("FAIL on-time: the task check inputs could not be read: %s" % error)
    sys.exit(0)

found = [check for check in data if check.get("task") == 1]
if len(found) != 1:
    print("FAIL on-time: the task checks hold %d checks of task 1" % len(found))
    sys.exit(0)
check = found[0]
rows = check["rows"]
if [row["checked"] for row in rows] == [name for uid, name in suppliers] and len(rows) == 6:
    print("PASS on-time: task check 1 has six rows, in supplier uid order, named by SC_Data.Supplier")
else:
    print("FAIL on-time: task check 1 has the rows %s, the suppliers %s" % ([row["checked"] for row in rows], [name for uid, name in suppliers]))


def text(key):
    return "%s%% %s" % (figures[key + ".share"], counts.replace("{count}", str(figures[key + ".on-time"])).replace("{total}", str(figures[key + ".delivered"])))


compares = install == "supplied|2026-12-11"
if compares:
    if check["compared"] is True and "notCompared" not in check:
        print("PASS on-time: task check 1 compares on the supplied dataset at 2026-12-11")
    else:
        print("FAIL on-time: task check 1 compared %r with notCompared %r" % (check["compared"], check.get("notCompared")))
    for (uid, name), row in zip(suppliers, rows):
        key = "on-time.%s" % uid.lower()
        want = text(key)
        got = (row.get("now", {}).get("text"), row.get("expected", {}).get("text"), row.get("mark"))
        if got == (want, want, "matches"):
            print("PASS on-time: task check 1 marks %s matches: %s" % (name, want))
        else:
            print("FAIL on-time: task check 1 reads %s as %s, the engine's file says %s matches" % (name, got, want))
else:
    if check["compared"] is False and check.get("notCompared"):
        print("PASS on-time: task check 1 compares nothing on this install and says so: %s" % check["notCompared"])
    else:
        print("FAIL on-time: task check 1 compared %r with notCompared %r on the install %s" % (check["compared"], check.get("notCompared"), install))
    for (uid, name), row in zip(suppliers, rows):
        want = text("on-time.%s" % uid.lower())
        if row.get("now", {}).get("text") == want and "expected" not in row and "mark" not in row:
            print("PASS on-time: task check 1 shows %s as %s with no expected value and no mark" % (name, want))
        else:
            print("FAIL on-time: task check 1 reads %s as %s, the engine's file says %s with no expected value and no mark" % (name, row, want))
PY
  py=$?
  cat "$scratch/task-checks.out"
  if [ "$py" -ne 0 ] || [ ! -s "$scratch/task-checks.out" ]; then fail "on-time: the task check 1 checks did not run to the end (exit $py)"; fi
  fails=$((fails + $(grep -c '^FAIL' "$scratch/task-checks.out")))
fi

# The tier 2 mode only: two more suppliers, one with the name of another supplier and one with no delivery on time, read over HTTP.
# The cube is rebuilt by the Recompute that Make sends through the gate; the exit trap removes the rows.
if [ "$fresh" != 1 ]; then
  members_made=1
  made=$(session <<'LINES' | sed -n 's/^RES made //p'
Set ^OcuDocket.Config("steps") = "0 1"
Set sc = ##class(OcuDocket.Test.BI.OnTimeMembers).Make()
Write !,"RES made ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
  if [ "$made" = ok ]; then pass "on-time: the two extra suppliers and their shipments are made and the cube is rebuilt"; else fail "on-time: the extra suppliers were not made: $made"; fi
  answer=$(curl -s -m 60 -o "$scratch/list-more.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/kpis" 2> /dev/null)
  if [ "$answer" = 200 ]; then pass "on-time: GET /v1/kpis as sam answers 200 with the extra suppliers"; else fail "on-time: GET /v1/kpis answered $answer with the extra suppliers"; fi
  if out=$(python3 -I "$root/ci/contract.py" validate contract/kpis.json listKpis 200 "$scratch/list-more.json" "$root" 2>&1); then
    pass "on-time: the list with the extra suppliers validates against contract/kpis.json"
  else
    fail "on-time: the list with the extra suppliers does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
  fi
  answer=$(curl -s -m 60 -o "$scratch/checks-more.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/kpis/task-checks" 2> /dev/null)
  if [ "$answer" = 200 ]; then pass "on-time: GET /v1/kpis/task-checks as sam answers 200 with the extra suppliers"; else fail "on-time: GET /v1/kpis/task-checks answered $answer with the extra suppliers"; fi
  if out=$(python3 -I "$root/ci/contract.py" validate contract/kpis.json listKpiTaskChecks 200 "$scratch/checks-more.json" "$root" 2>&1); then
    pass "on-time: the task checks with the extra suppliers validate against contract/kpis.json"
  else
    fail "on-time: the task checks with the extra suppliers do not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
  fi
  python3 -I - "$scratch/list-more.json" "$scratch/checks-more.json" "$scratch/suppliers.txt" "$scratch/list.json" > "$scratch/more.out" <<'PY'
import json
import sys

list_file, checks_file, suppliers_file, before_file = sys.argv[1:5]
try:
    tile = [item for item in json.load(open(list_file))["data"] if item["id"] == "OcuOnTime"][0]
    check = [item for item in json.load(open(checks_file))["data"] if item.get("task") == 1][0]
    names = [line.rstrip("\n").split("|", 1)[1] for line in open(suppliers_file) if line.strip()]
    before = [item for item in json.load(open(before_file))["data"] if item["id"] == "OcuOnTime"][0]["rows"]
except (OSError, ValueError, KeyError, IndexError) as error:
    print("FAIL on-time: the extra suppliers' inputs could not be read: %s" % error)
    sys.exit(0)

want = names + [names[1], "Zz On-time Bakery"]
for label, rows, key in (("the tile", tile["rows"], "name"), ("task check 1", check["rows"], "checked")):
    got = [row[key] for row in rows]
    if got == want:
        print("PASS on-time: %s has eight rows in uid order, and two of them have the name %s" % (label, names[1]))
    else:
        print("FAIL on-time: %s has the rows %s, not %s" % (label, got, want))
        continue
    if rows[1] != rows[6]:
        print("PASS on-time: %s keeps a row of its own for each of the two suppliers with one name" % label)
    else:
        print("FAIL on-time: %s has one row for two suppliers with one name" % label)

counts = [(row["counts"]["count"]["value"], row["counts"]["total"]["value"]) for row in tile["rows"] if "counts" in row]
if len(counts) == 8 and counts[6] == ("1", "2") and counts[7] == ("0", "2"):
    print("PASS on-time: the tile shows 1 of 2 for the second supplier of that name and 0 of 2 for the one with none on time")
else:
    print("FAIL on-time: the tile's counts are %s" % counts)
values = [row["now"]["value"] for row in check["rows"]]
if len(values) == 8 and values[6].startswith("1|2|") and values[7].startswith("0|2|") and values[1] != values[6]:
    print("PASS on-time: task check 1 shows its own counts for the second supplier of that name and for the one with none on time")
else:
    print("FAIL on-time: task check 1's values are %s" % values)
# The key shows over HTTP only as the README's value and the mark: the six suppliers keep theirs, the two extra rows have none.
if len(before) == 6 and tile["rows"][:6] == before:
    print("PASS on-time: the six suppliers' tile rows, %s's counts among them, are as they were before the extra suppliers" % names[1])
else:
    print("FAIL on-time: the six suppliers' tile rows are %s, not %s as before the extra suppliers" % (tile["rows"][:6], before))
own = [("expected" in row, row.get("mark")) for row in check["rows"]]
if check.get("compared") is True and own == [(True, "matches")] * 6 + [(False, "differs")] * 2 and all(row["expected"]["value"] == row["now"]["value"] for row in check["rows"][:6]):
    print("PASS on-time: task check 1 gives the six suppliers their README values, marked matches, and the two extra rows none (marked differs)")
else:
    print("FAIL on-time: task check 1 compared %r with the README values and marks %s" % (check.get("compared"), [(row.get("expected"), row.get("mark")) for row in check["rows"]]))
PY
  py=$?
  cat "$scratch/more.out"
  if [ "$py" -ne 0 ] || [ ! -s "$scratch/more.out" ]; then fail "on-time: the extra suppliers' checks did not run to the end (exit $py)"; fi
  fails=$((fails + $(grep -c '^FAIL' "$scratch/more.out")))
fi

echo "on_time_fails=$fails"
[ "$fails" -eq 0 ]
