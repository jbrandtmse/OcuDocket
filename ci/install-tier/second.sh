# --second  runs only the install of the second dataset (data/second, made by the dataset generator), on a copy of the tree
#         (<tree>-second, whose .env holds COMPOSE_PROFILES= (no Superset), OCUDOCKET_DATASET=second and OCUDOCKET_STEPS=1 2a
#         second-dataset 3 (the release's release/steps holds step 0 only and stays as it is), and its own compose project and a port
#         from 25000-25999, by tree_env). It runs the README's `install` block word for word on a bare container, with the output kept,
#         and checks, over the API as sam (every call made through second_get, and the minimum days change, is counted: the status,
#         decision, task check and lots calls, not the sign-in or the waits; none may answer 5xx or 000), what the install
#         of the second dataset must do:
#           install   the output holds the 17 row-count lines of the copy's data/second/manifest.json (the lines of Dataset.CheckLine,
#                     one for each entry, in manifest order, without the CHECK prefix) and then one figure line for each figure of the
#                     copy's expected/second/<snapshotDate>/ files of the owners that the case's steps switch on (expected.owners over
#                     plugins.scan, worked on the host: owners sorted, then file order; the line is Figures.FigureLine without its CHECK
#                     prefix), and no line that says the figure comparison is skipped; the container's log holds the 17 lines with
#                     the CHECK prefix and then the same figure lines with the CHECK prefix, in the latest install session, and no SKIP
#                     line; the instance's fetched/second/ holds load/ with the 17 CSV files and no upstream/ (the files were copied,
#                     nothing was fetched);
#           agree     the in-instance agreement of the readers (ocudocket_io.agreement:differences, through Rules.Bridge.Call in an
#                     iris session of the copy's container, over the copy's data/second, its CSV files, the package's expected/ and the dataset second) finds
#                     no difference, compares at least one cell or figure, and compares the figures of the step 1, step 2a and step 3
#                     engines of 2026-12-11 (AD-21);
#           status    GET /v1/status answers dataset second, asOf 2026-12-11 and asOfText Friday, December 11, 2026;
#           decisions GET /v1/decisions lists at least one decision and each of the five kinds (shipping-rule, stop-buying,
#                     order-short-parts, short-today and move-suppliers, the uid's prefix before __; a kind with none fails and is named:
#                     the API carries no reason for a kind with no decision, and the second dataset raises one of each), every
#                     decision's detail and rows answer 200, and the instance's decision uids are the rules core's: the same set as
#                     the uids of group kinds that ocudocket.plugins finds over the CSV files of the copy's data/second (run on the
#                     host with the case's steps and the default minimum days; AD-21: the two must agree);
#           checks    the four task checks (GET /v1/kpis/task-checks for tasks 1 and 4, /v1/lots/next-expiring/task-check,
#                     /v1/humidity/task-check) compare nothing (compared false), carry the line of the other data verbatim (UX-DR95),
#                     hold rows, and no row has an expected figure or a mark;
#           lots      GET /v1/lots/next-expiring?part=PART001 answers 200 with a lot (DW-167: the example part is there);
#           browser   web/browser/second-dataset.spec.ts runs in Chromium (OCD_SCREEN_DATASET=second) and passes, with exit 0, the spec
#                     named in the output, `2 passed` reported and no skipped test: the header's date and dataset, the decision list, the four task checks;
#           generate  the README's `generate-in-instance` block runs word for word twice (the copy goes into a folder that exists
#                     the second time), and the folder it copies out (generated-1) is byte for byte the copy's data/second/ (diff -r);
#           change    the minimum days change from 21 to 14 (PUT /v1/settings/minimum-days) is applied, and the status call's change
#                     number moves off the install's, so that the reset has a change to undo;
#           reset     the copy's .env is flipped to OCUDOCKET_DATASET=supplied and the container is recreated (the volume and its saved copy
#                     stay), so that the dataset can only come from the saved copy; then the README's `reset` block runs: the reset
#                     number is plus 1, stateVersion is <reset number>-<the install's change number> (the change is undone), the dataset
#                     and the as-of date are the same, and the decisions are the same set as after the install.
#         The copy's project is always removed at the end (and on failure). It prints second_seconds= and appends it to
#         $GITHUB_STEP_SUMMARY when that is set.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  user=sam
  pw=ocudocket
  custom="$tree-second"
  trap 'down_tree "$custom"; cleanup' EXIT
  second_t0=$SECONDS
  second_codes="$scratch/second-codes"
  : > "$second_codes"
  # The UX-DR95 line, word for word.
  other_data="The README's answers are for the supplied dataset as of Friday, December 11, 2026. This screen is on other data, so nothing is compared."

  # second_get <out file> <path under the API> [token]: a GET of the API with the bearer token; prints the status code, and keeps it
  # in the list that the last check reads (no call made through it may answer 5xx or 000).
  second_get() {
    local code
    code=$(http "$1" -H "Authorization: Bearer ${3:-$tok}" "$base$2")
    printf '%s\n' "$code" >> "$second_codes"
    printf '%s' "$code"
  }

  # second_lines: the 17 row-count lines of the copy's manifest, in manifest order, as the install prints them (prefix empty) or the log
  # holds them (prefix CHECK ). The wording is the class's own: Dataset's CheckLine.
  second_lines() {
    python3 -I - "$custom" "$1" <<'PY'
import json
import re
import sys

root, prefix = sys.argv[1], sys.argv[2]
text = open(root + "/src/OcuDocket/Product/Dataset.cls", encoding="utf-8").read()
template = re.search(r'^Parameter CheckLine = "CHECK (.*)";$', text, re.M).group(1)
for entry in json.load(open(root + "/data/second/manifest.json", encoding="utf-8"))["files"]:
    print(prefix + template.replace("{table}", entry["table"]).replace("{rows}", str(entry["rows"])).replace("{file}", entry["file"]))
PY
  }

  # second_figure_lines <prefix>: one line for each figure of the copy's expected/second/<snapshotDate>/ files of the owners that the case's
  # steps (and step 0) switch on, as the install writes it when the figure matches: owners sorted, then file order, the template read out
  # of the copy's Figures.cls (FigureLine) with its CHECK prefix replaced by the argument. It follows ipm.sh's engine_lines.
  second_figure_lines() {
    python3 -I -B - "$custom" "$(env_value "$custom" OCUDOCKET_STEPS)" "$1" <<'PY'
import re
import sys

root, words, prefix = sys.argv[1], sys.argv[2].split(), sys.argv[3]
sys.path.insert(0, root + "/python")
from ocudocket import plugins
from ocudocket_io import expected, manifest

steps = ["0"] + words
text = open(root + "/src/OcuDocket/Ops/Figures.cls", encoding="utf-8").read()
template = re.search(r'^Parameter FigureLine = "CHECK (.*)";$', text, re.M).group(1)
as_of = manifest.load(root + "/data/second")["snapshotDate"]
for entry in expected.read(root + "/expected", "second", as_of, expected.owners(plugins.scan(steps), steps)):
    for name, value in entry["figures"].items():
        print(prefix + template.replace("{figure}", "%s/%s" % (entry["owner"], name)).replace("{value}", str(value)).replace("{file}", entry["file"]))
PY
  }

  # second_install_figures <install text>: the figure lines of the install's output, the lines after its last row-count line that are
  # a figure of a file of expected/second.
  second_install_figures() {
    awk '/^SC_Data\./ { rows = NR } { line[NR] = $0 } END { for (i = rows + 1; i <= NR; i++) if (line[i] ~ / is .*, as expected\/second\/[0-9-]+\/[a-z0-9-]+\.json says$/) print line[i] }' "$1"
  }

  # second_agree_ok <json file>: the agreement answer holds no difference, compared something, and compared the figures of each of the
  # three engines for the snapshot date.
  second_agree_ok() {
    python3 -I - "$1" <<'PY'
import json
import sys

j = json.load(open(sys.argv[1]))
assert j["differences"] == [], "differences: %r" % (j["differences"][:3],)
assert j["compared"] > 0, "compared nothing"
for owner in ("step-1-engine", "step-2a-engine", "step-3-engine"):
    assert "2026-12-11" in j["engines"].get(owner, []), "%s did not compare 2026-12-11" % owner
PY
  }

  down_tree "$custom"
  rm -rf "$custom"
  cp -R "$tree" "$custom" && printf 'COMPOSE_PROFILES=\nOCUDOCKET_DATASET=second\nOCUDOCKET_STEPS=1 2a second-dataset 3\n' > "$custom/.env"
  tree_env "$custom"
  if [ ! -f "$custom/data/second/manifest.json" ] || [ "$(ls "$custom"/data/second/*.csv 2>/dev/null | wc -l | tr -d ' ')" != 17 ]; then
    fail "tree: the release tree holds no data/second with 17 CSV files"
    exit 1
  fi

  # --- the install -------------------------------------------------------------------------------------------------------------
  t0=$SECONDS
  install_ok=0
  run_block "$custom" install > "$scratch/second-install.out" 2>&1 < /dev/null && install_ok=1
  install_seconds=$((SECONDS - t0))
  tr -d '\r' < "$scratch/second-install.out" | grep -v '^Waiting, ' > "$scratch/second-install.txt"
  cat "$scratch/second-install.txt"
  if [ "$install_ok" -eq 1 ]; then
    pass "install: the README command ran on a bare container with OCUDOCKET_DATASET=second ($install_seconds s)"
  else
    fail "install: the README command failed"
    (cd "$custom" && docker compose logs --tail 80 iris 2>&1 | grep -v -i 'password')
    echo "second_seconds=$((SECONDS - second_t0))"
    exit 1
  fi
  second_lines '' > "$scratch/second-want.txt"
  grep '^SC_Data\.' "$scratch/second-install.txt" > "$scratch/second-got.txt"
  if [ "$(wc -l < "$scratch/second-want.txt" | tr -d ' ')" = 17 ] && cmp -s "$scratch/second-want.txt" "$scratch/second-got.txt"; then
    pass "install: the output holds the 17 row-count lines of data/second's manifest, in manifest order"
  else
    fail "install: the row-count lines are not the manifest's 17: $(diff "$scratch/second-want.txt" "$scratch/second-got.txt" | head -n 4 | tr '\n' '|')"
  fi
  second_figure_lines '' > "$scratch/second-figures-want.txt"
  second_install_figures "$scratch/second-install.txt" > "$scratch/second-figures-got.txt"
  skips=$(grep -c "The figure comparison is skipped" "$scratch/second-install.txt")
  if [ -s "$scratch/second-figures-want.txt" ] && [ "$skips" = 0 ] && cmp -s "$scratch/second-figures-want.txt" "$scratch/second-figures-got.txt"; then
    pass "install: after the 17 row-count lines the output holds the $(wc -l < "$scratch/second-figures-want.txt" | tr -d ' ') figure lines of the files under expected/second, owners sorted, then file order, and no skip line"
  else
    fail "install: the figure lines are not the files' ($(wc -l < "$scratch/second-figures-got.txt" | tr -d ' ') of $(wc -l < "$scratch/second-figures-want.txt" | tr -d ' ')) or a skip line is there ($skips): $(diff "$scratch/second-figures-want.txt" "$scratch/second-figures-got.txt" | head -n 4 | tr '\n' '|')"
  fi
  in_tree "$custom" cat /durable/ocudocket/log | tr -d '\r' | awk '/install begins/ { out = "" } /^(CHECK|SKIP) / { out = out $0 "\n" } END { printf "%s", out }' > "$scratch/second-log.txt"
  { second_lines 'CHECK '; second_figure_lines 'CHECK '; } > "$scratch/second-log-want.txt"
  if cmp -s "$scratch/second-log-want.txt" "$scratch/second-log.txt"; then
    pass "install: the container's log holds the 17 row-count lines and then the figure lines, all with the CHECK prefix, and no SKIP line"
  else
    fail "install: the CHECK and SKIP lines of the container's log are not the expected $(wc -l < "$scratch/second-log-want.txt" | tr -d ' '): $(diff "$scratch/second-log-want.txt" "$scratch/second-log.txt" | head -n 4 | tr '\n' '|')"
  fi
  copied=$(in_tree "$custom" sh -c 'ls /durable/iris/mgr/ocudocket/fetched/second/load/*.csv 2>/dev/null | wc -l' | tr -d ' \r')
  if [ "$copied" = 17 ] && ! in_tree "$custom" test -e /durable/iris/mgr/ocudocket/fetched/second/upstream; then
    pass "install: the instance's fetched/second/load/ holds the 17 CSV files and there is no upstream/: nothing was fetched"
  else
    fail "install: fetched/second/load/ holds '$copied' CSV files (want 17), or fetched/second/upstream/ exists"
  fi

  # --- the agreement of the readers in the instance --------------------------------------------------------------------------------
  # One Bridge.Call in an iris session of the copy's container (session_lines: the lines on stdin, then Halt): the CSV reader over the
  # copy's files and the tables reader over the loaded tables, for every worked figure of the engines that have a file under expected/second.
  # A failed call leaves its error text in the file instead of the JSON, so the FAIL line shows it.
  session_lines "$custom" SC <<'COS' | sed -n 's/^RES agree [01]|//p' | head -n 1 > "$scratch/second-agree.json"
Set a=[]
Do a.%Push(##class(OcuDocket.Product.Dataset).Folder("second"))
Do a.%Push(##class(OcuDocket.Product.Dataset).FilesFolder("second"))
Do a.%Push(##class(OcuDocket.Core.Config).PackageFolder()_"expected/")
Do a.%Push("second")
Set sc=##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.agreement:differences",a,.r)
Write !,"RES agree ",$SYSTEM.Status.IsOK(sc),"|",$Select($IsObject($Get(r)):r.%ToJSON(),1:$SYSTEM.Status.GetErrorText(sc))
COS
  if [ -s "$scratch/second-agree.json" ] && second_agree_ok "$scratch/second-agree.json" 2> "$scratch/second-agree.err"; then
    pass "agree: in the instance the CSV files and the loaded tables agree on every cell and every worked figure (no difference)"
  else
    fail "agree: the in-instance agreement is not clean: $(tail -n 1 "$scratch/second-agree.err" 2> /dev/null) $(head -c 200 "$scratch/second-agree.json")"
  fi

  # --- the status ----------------------------------------------------------------------------------------------------------------
  port=$(env_value "$custom" OCUDOCKET_WEB_PORT)
  base="http://127.0.0.1:${port:-0}/ocudocket/api"
  if ! wait_status "$base" "$user" "$pw" 60; then
    fail "status: the call does not answer 200 after the install"
    (cd "$custom" && docker compose logs --tail 80 iris 2>&1 | grep -v -i 'password')
    echo "second_seconds=$((SECONDS - second_t0))"
    exit 1
  fi
  tok=$(token "$base" "$user" "$pw" "$scratch/second-login.json")
  if [ -n "$tok" ] && [ "$tok" != "?" ]; then pass "status: $user signs in with a token"; else fail "status: the sign-in returned no token"; fi
  code=$(second_get "$scratch/second-status.json" /v1/status)
  if [ "$code" = 200 ] && [ "$(json "$scratch/second-status.json" 'j["dataset"]')" = second ] && [ "$(json "$scratch/second-status.json" 'j["asOf"]')" = 2026-12-11 ] \
    && [ "$(json "$scratch/second-status.json" 'j["asOfText"]')" = "Friday, December 11, 2026" ]; then
    pass "status: the dataset is second, asOf 2026-12-11 and asOfText Friday, December 11, 2026"
  else
    fail "status: answered $code with dataset $(json "$scratch/second-status.json" 'j["dataset"]'), asOf $(json "$scratch/second-status.json" 'j["asOf"]'), asOfText $(json "$scratch/second-status.json" 'j["asOfText"]')"
  fi
  before_reset=$(json "$scratch/second-status.json" 'j["data"]["resetNumber"]')
  install_changes=$(json "$scratch/second-status.json" 'j["stateVersion"].split("-")[1]')
  if [ "$(json "$scratch/second-status.json" 'j["stateVersion"]')" = "$before_reset-$install_changes" ] && [ "$(plus1 "$install_changes")" != no-number ]; then
    pass "status: stateVersion is <reset number>-<change number> right after the install ($before_reset-$install_changes)"
  else
    fail "status: stateVersion is $(json "$scratch/second-status.json" 'j["stateVersion"]'), reset number $before_reset"
  fi

  # --- the decisions ---------------------------------------------------------------------------------------------------------------
  # second_decisions <list file>: one line "<kind> <uid>" for each decision of the list, in list order.
  second_decisions() {
    python3 -I - "$1" <<'PY'
import json
import sys

for group in json.load(open(sys.argv[1]))["data"]["groups"]:
    for row in group["decisions"]:
        print(row["uid"].split("__")[0], row["uid"])
PY
  }
  code=$(second_get "$scratch/second-list.json" /v1/decisions)
  second_decisions "$scratch/second-list.json" > "$scratch/second-decisions.txt" 2> /dev/null
  count=$(wc -l < "$scratch/second-decisions.txt" | tr -d ' ')
  if [ "$code" = 200 ] && [ "$count" -ge 1 ]; then pass "decisions: the list answers 200 with $count decisions"; else fail "decisions: the list answered $code with $count decisions"; fi
  for kind in shipping-rule stop-buying order-short-parts short-today move-suppliers; do
    n=$(awk -v k="$kind" '$1 == k' "$scratch/second-decisions.txt" | wc -l | tr -d ' ')
    if [ "$n" -ge 1 ]; then pass "decisions: the kind $kind has $n decision(s)"; else fail "decisions: the kind $kind has no decision"; fi
  done
  detail_bad=0
  while read -r kind uid; do
    quoted=$(python3 -I -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$uid")
    one=$(second_get "$scratch/second-detail.json" "/v1/decisions/$quoted")
    two=$(second_get "$scratch/second-rows.json" "/v1/decisions/$quoted/rows")
    if [ "$one" != 200 ] || [ "$two" != 200 ]; then
      detail_bad=$((detail_bad + 1))
      echo "decisions: $uid: detail $one, rows $two"
    fi
  done < "$scratch/second-decisions.txt"
  if [ "$detail_bad" = 0 ] && [ "$count" -ge 1 ]; then pass "decisions: every decision's detail and rows answer 200"; else fail "decisions: $detail_bad decision(s) did not answer 200 for the detail and the rows"; fi
  sort -k2 "$scratch/second-decisions.txt" | awk '{ print $2 }' > "$scratch/second-uids-before.txt"
  # second_core_uids: the uids of group kinds that the rules core finds over the CSV files of the copy's data/second, on the host, with
  # the steps of the copy's .env (and step 0) and the default minimum days: the context of the instance's own decision list.
  second_core_uids() {
    python3 -I -B - "$custom" "$(env_value "$custom" OCUDOCKET_STEPS)" <<'PY'
import json
import sys

root, words = sys.argv[1], sys.argv[2].split()
sys.path.insert(0, root + "/python")
from ocudocket import plugins
from ocudocket.engine import stock
from ocudocket_io import csv_files

folder = root + "/data/second"
with open(folder + "/manifest.json", encoding="utf-8") as handle:
    manifest = json.load(handle)
context = {"dataset": "second", "asOf": manifest["snapshotDate"], "horizon": manifest["horizon"], "settings": {"minimum-days": str(stock.DEFAULT_MINIMUM_DAYS)}}
found = plugins.detect(plugins.scan(["0"] + words), csv_files.read(folder), context, None)
for uid in sorted(one["uid"] for one in found if one["group"] == "kinds"):
    print(uid)
PY
  }
  second_core_uids 2> "$scratch/second-core.err" | LC_ALL=C sort > "$scratch/second-uids-core.txt"
  LC_ALL=C sort "$scratch/second-uids-before.txt" > "$scratch/second-uids-instance.txt"
  if [ -s "$scratch/second-uids-core.txt" ] && cmp -s "$scratch/second-uids-core.txt" "$scratch/second-uids-instance.txt"; then
    pass "decisions: the instance's $(wc -l < "$scratch/second-uids-instance.txt" | tr -d ' ') decision uids are the rules core's kinds uids over data/second, with the case's steps and the default minimum days"
  else
    fail "decisions: the instance's uids differ from the rules core's over data/second: $({ LC_ALL=C comm -23 "$scratch/second-uids-instance.txt" "$scratch/second-uids-core.txt" | sed 's/^/only in the instance: /'; LC_ALL=C comm -13 "$scratch/second-uids-instance.txt" "$scratch/second-uids-core.txt" | sed 's/^/only in the rules core: /'; } | head -n 4 | tr '\n' '|') $(tail -n 1 "$scratch/second-core.err" 2> /dev/null)"
  fi

  # --- the task checks ---------------------------------------------------------------------------------------------------------------
  # second_check <label> <file> <python expression over j: the check object>: the check compares nothing, carries the line of the other
  # data verbatim, holds rows, and no row has an expected figure or a mark.
  second_check() {
    python3 -I - "$2" "$3" "$other_data" <<'PY'
import json
import sys

j = json.load(open(sys.argv[1]))
check = eval(sys.argv[2], {"j": j})
rows = check["rows"]
assert check["compared"] is False, "compared is %r" % (check["compared"],)
assert check["notCompared"] == sys.argv[3], "notCompared is %r" % (check["notCompared"],)
assert rows, "no row"
for row in rows:
    assert "expected" not in row and "mark" not in row, "a row has an expected figure or a mark: %r" % (sorted(row),)
    shown = row["now"]["text"] if isinstance(row["now"], dict) else row["now"]
    assert shown is not None and shown != "", "a row shows no figure"
PY
  }
  code=$(second_get "$scratch/second-kpis.json" /v1/kpis/task-checks)
  for task in 1 4; do
    if [ "$code" = 200 ] && second_check "task $task" "$scratch/second-kpis.json" '[c for c in j["data"] if c["task"] == '"$task"'][0]' 2> "$scratch/second-check.err"; then
      pass "checks: task check $task compares nothing, says the other-data line verbatim, holds rows and no expected figure or mark"
    else
      fail "checks: task check $task ($code): $(tail -n 1 "$scratch/second-check.err" 2> /dev/null)"
    fi
  done
  code=$(second_get "$scratch/second-lots.json" /v1/lots/next-expiring/task-check)
  if [ "$code" = 200 ] && second_check "task 2" "$scratch/second-lots.json" 'j["data"]' 2> "$scratch/second-check.err"; then
    pass "checks: task check 2 compares nothing, says the other-data line verbatim, holds a row and no expected figure or mark"
  else
    fail "checks: task check 2 ($code): $(tail -n 1 "$scratch/second-check.err" 2> /dev/null)"
  fi
  code=$(second_get "$scratch/second-humidity.json" /v1/humidity/task-check)
  if [ "$code" = 200 ] && second_check "task 3" "$scratch/second-humidity.json" 'j["data"]["check"]' 2> "$scratch/second-check.err"; then
    pass "checks: task check 3 compares nothing, says the other-data line verbatim, holds rows and no expected figure or mark"
  else
    fail "checks: task check 3 ($code): $(tail -n 1 "$scratch/second-check.err" 2> /dev/null)"
  fi

  # --- the next-expiring call (DW-167) -------------------------------------------------------------------------------------------------
  code=$(second_get "$scratch/second-next.json" "/v1/lots/next-expiring?part=PART001")
  if [ "$code" = 200 ] && [ "$(json "$scratch/second-next.json" 'j["data"]["lot"]["uid"] != ""')" = True ]; then
    pass "lots: next-expiring?part=PART001 answers 200 with a lot"
  else
    fail "lots: next-expiring?part=PART001 answered $code: $(head -c 200 "$scratch/second-next.json")"
  fi

  # --- the browser -------------------------------------------------------------------------------------------------------------------
  checkout_web="$(cd "$(dirname "$0")/.." && pwd)/web"
  if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
    if (cd "$checkout_web" && OCD_SCREEN_DATASET=second OCD_SCREEN_URL="http://127.0.0.1:$port/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/second-dataset.spec.ts) > "$scratch/second-spec.raw" 2>&1; then
      spec_rc=0
    else
      spec_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/second-spec.raw" > "$scratch/second-spec.out"
    if [ "$spec_rc" -eq 0 ] && grep -q 'second-dataset\.spec\.ts' "$scratch/second-spec.out" && grep -qE '(^|[[:space:]])2 passed' "$scratch/second-spec.out" && ! grep -qi 'skipped' "$scratch/second-spec.out"; then
      pass "browser: second-dataset.spec.ts ran and passed: the header's date and dataset, the decision list and the four task checks"
    else
      fail "browser: second-dataset.spec.ts did not run, did not report 2 passed, was skipped or failed"
      tail -n 30 "$scratch/second-spec.out"
    fi
  else
    fail "browser: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium"
  fi

  # --- the generator in the instance ----------------------------------------------------------------------------------------------------
  # The block runs twice: the second copy goes into the folder the first one made.
  for round in 1 2; do
    if run_block "$custom" generate-in-instance > "$scratch/second-generate-$round.out" 2>&1 < /dev/null; then
      pass "generate: the README's generate-in-instance block ran (run $round of 2)"
    else
      fail "generate: the README's generate-in-instance block failed (run $round of 2): $(tail -n 3 "$scratch/second-generate-$round.out" | tr '\n' ' ')"
    fi
  done
  if diff -r "$custom/generated-1" "$custom/data/second" > "$scratch/second-diff.out" 2>&1; then
    pass "generate: after two runs, the folder the instance wrote for seed 1 is byte for byte data/second"
  else
    fail "generate: generated-1 differs from data/second: $(head -n 4 "$scratch/second-diff.out" | tr '\n' ' ')"
  fi

  # --- a change before the reset ------------------------------------------------------------------------------------------------------------
  # One change that moves what a reader sees, as sam on the screen channel: the minimum days from 21 to 14. The reset must undo it.
  code=$(http "$scratch/second-change.json" -m 70 -X PUT -u "$user:$pw" -H 'Content-Type: application/json' -H 'X-OcuDocket-Channel: screen' -d '{"oldValue":21,"newValue":14}' "$base/v1/settings/minimum-days")
  printf '%s\n' "$code" >> "$second_codes"
  tok=$(token "$base" "$user" "$pw" "$scratch/second-login-change.json")
  status_code=$(second_get "$scratch/second-status-changed.json" /v1/status)
  changed=$(json "$scratch/second-status-changed.json" 'j["stateVersion"]')
  if [ "$code" = 200 ] && [ "$(json "$scratch/second-change.json" 'j["data"]["outcome"]')" = applied ] && [ "$status_code" = 200 ] \
    && [ "$changed" != "?" ] && [ "$changed" != "$before_reset-$install_changes" ]; then
    pass "change: the minimum days change from 21 to 14 is applied, and stateVersion moved from $before_reset-$install_changes to $changed"
  else
    fail "change: the minimum days change answered $code ($(head -c 200 "$scratch/second-change.json")), stateVersion $changed"
  fi

  # --- the reset --------------------------------------------------------------------------------------------------------------------------
  # The dataset must come back from the saved copy alone: the container reads .env when it is created, so the copy's .env is flipped
  # to supplied and the container is recreated (its volume, with the saved copy, stays). Until the reset, the instance still answers second.
  sed 's/^OCUDOCKET_DATASET=second$/OCUDOCKET_DATASET=supplied/' "$custom/.env" > "$scratch/second-env.flipped" && cat "$scratch/second-env.flipped" > "$custom/.env"
  (cd "$custom" && docker compose up -d iris) > "$scratch/second-recreate.out" 2>&1 < /dev/null
  if wait_status "$base" "$user" "$pw" 120; then pass "reset: the status call answers on the recreated container"; else fail "reset: the status call does not answer on the recreated container"; fi
  if [ "$(env_value "$custom" OCUDOCKET_DATASET)" = supplied ] && [ "$(in_tree "$custom" printenv OCUDOCKET_DATASET | tr -d '\r')" = supplied ]; then
    pass "reset: the copy's .env and the recreated container's environment say OCUDOCKET_DATASET=supplied"
  else
    fail "reset: the container's environment does not say OCUDOCKET_DATASET=supplied after the .env flip: $(tail -n 2 "$scratch/second-recreate.out" | tr '\n' ' ')"
  fi
  if run_block "$custom" reset > "$scratch/second-reset.out" 2>&1 < /dev/null; then pass "reset: the README command ran"; else fail "reset: the README command failed: $(tail -n 3 "$scratch/second-reset.out" | tr '\n' ' ')"; fi
  if wait_status "$base" "$user" "$pw" 120; then pass "reset: the status call answers again"; else fail "reset: the status call does not answer after the reset"; fi
  tok=$(token "$base" "$user" "$pw" "$scratch/second-login2.json")
  code=$(second_get "$scratch/second-status2.json" /v1/status)
  after_reset=$(json "$scratch/second-status2.json" 'j["data"]["resetNumber"]')
  if [ "$code" = 200 ] && [ "$after_reset" = "$(plus1 "$before_reset")" ]; then pass "reset: the reset number is $before_reset plus 1"; else fail "reset: the reset number was $before_reset and is $after_reset ($code)"; fi
  # The list starts fresh: the change made above is undone, and the change number is the capture's, which is what the status call
  # showed right after the install (3 with the steps of this case: the install-time commands move it; it is 0 only with step 0 alone,
  # where no decision exists).
  if [ "$after_reset" != "?" ] && [ "$(json "$scratch/second-status2.json" 'j["stateVersion"]')" = "$after_reset-$install_changes" ]; then
    pass "reset: stateVersion is <reset number>-$install_changes, the change number of the install's capture"
  else
    fail "reset: stateVersion is $(json "$scratch/second-status2.json" 'j["stateVersion"]'), not $after_reset-$install_changes"
  fi
  if [ "$(json "$scratch/second-status2.json" 'j["dataset"]')" = second ] && [ "$(json "$scratch/second-status2.json" 'j["asOf"]')" = 2026-12-11 ]; then
    pass "reset: the dataset and the as-of date are unchanged"
  else
    fail "reset: the dataset is $(json "$scratch/second-status2.json" 'j["dataset"]') and asOf $(json "$scratch/second-status2.json" 'j["asOf"]')"
  fi
  code=$(second_get "$scratch/second-list2.json" /v1/decisions)
  second_decisions "$scratch/second-list2.json" 2> /dev/null | sort -k2 | awk '{ print $2 }' > "$scratch/second-uids-after.txt"
  if [ "$code" = 200 ] && [ -s "$scratch/second-uids-after.txt" ] && cmp -s "$scratch/second-uids-before.txt" "$scratch/second-uids-after.txt"; then
    pass "reset: the decisions are the same set as after the install"
  else
    fail "reset: the decisions after the reset differ from those after the install ($code): $(diff "$scratch/second-uids-before.txt" "$scratch/second-uids-after.txt" | head -n 4 | tr '\n' '|')"
  fi

  # --- no second_get call answered 5xx or 000 --------------------------------------------------------------------------------------------------------------
  if [ -s "$second_codes" ] && ! grep -qvE '^[1-4][0-9][0-9]$' "$second_codes"; then
    pass "calls: none of the $(wc -l < "$second_codes" | tr -d ' ') second_get calls of the case answered 5xx or 000"
  else
    fail "calls: a second_get call of the case answered 5xx or 000 (or no code that is a status), or none was counted"
  fi

  second_seconds=$((SECONDS - second_t0))
  echo "second_seconds=$second_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then printf '### Second dataset tier\n\n- second_seconds=%s\n' "$second_seconds" >> "$GITHUB_STEP_SUMMARY"; fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
