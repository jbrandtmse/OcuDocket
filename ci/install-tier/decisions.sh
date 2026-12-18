# --decisions  runs only the decisions tier, on a stack that ci/stack.sh starts from the tree and the tier always removes: the rows of a
#         decision and of a job read over HTTP, and Epic 11's real screens reading this API. The test kind zz-test-decision (with a
#         subject that holds a space and an e acute, besides all) and the test job zz-test-job are test-only plug-ins, planted in the
#         instance's Python package with OcuDocket.Test.Product.CandidateKpiFixture.Plant as the first act after the stack is up. A
#         process that loaded the package before the plant refuses its bridge calls while the files exist, and the install's own
#         recompute loaded it in the change item's, so the instance is restarted once after the plant (restart_seconds=). Then one
#         session brings the instance to the state of a step 1 install with step 2a on (CandidateKpiFixture.LoadHeads: the declarations
#         run, the recorded storm warning listed, and the recompute that writes the test plug-ins' candidates), compiles the three test
#         catalogs with no issue KPI (so no reconcile raises an issue), lists the three test records (ListsCase.ListNow) and runs Bridge.RecordFeatures.
#         Over HTTP as sam it checks that GET /v1/decisions holds the test decisions, and that the rows of the decision and of the job
#         (getDecisionRows, getJobRows) answer 200, validate against the contract, hold the total row first and the left-out row last with
#         its note, and for the decision equal the main number (rows_seconds= is printed); that the rows path the decision with the space
#         and the e acute carries, taken as served, answers 200 with its rows (DW-242); that a hostile uid (a quote, a semicolon and a
#         percent sign) on the rows routes answers 404 not-found; and that a path with an encoded slash is answered by the web server
#         before the call reaches OcuDocket (encoded_slash_status= is printed, not judged). Last, on the same stack,
#         web/browser/decisions-api.spec.ts runs in Chromium (OCD_SCREEN_STACK names the stack): the home view's count, the
#         decisions' rows, an opened decision, its rows with the served hide words and the strip's job rows all equal what the API serves, and
#         the list is visible within 3 s (decision_list_visible_ms=). It passes only on exit code 0 with no skipped test. Every record of the
#         head objects, the log entries and the press records are the same after the reads and the spec as before them. It prints
#         decisions_seconds=.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname="decisions$$"
  decisions_cleanup() {
    bash "$stack" down --name "$sname" >/dev/null 2>&1
  }
  trap 'decisions_cleanup; cleanup' EXIT
  user=sam
  pw=ocudocket
  fixture=OcuDocket.Test.Product.CandidateKpiFixture
  [ -f "$tree/web/dist/index.html" ] || { echo "install-tier: $tree has no web/dist/index.html: build the tree with ci/release-tree.sh" >&2; exit 2; }

  decisions_t0=$SECONDS
  t0=$SECONDS
  up_out=$(bash "$stack" up --name "$sname" --from "$tree" 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$surl" ]; then
    pass "decisions stack: up from the tree ($((SECONDS - t0)) s)"
  else
    fail "decisions stack: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    exit 1
  fi
  sbase="http://127.0.0.1:$sport"
  session() { { cat; echo Halt; } | bash "$stack" session --name "$sname" SC | LC_ALL=C tr -d '\r' | LC_ALL=C grep '^RES '; }

  # The first act after the stack is up, before any call of the API but the status: the test plug-ins, with the extra subject.
  planted=$(session <<LINES | sed -n 's/^RES planted //p'
Set sc = ##class($fixture).Plant("zz-te st " _ \$Char(233))
Write !,"RES planted ",\$Select(sc: "ok", 1: \$System.Status.GetErrorText(sc))
LINES
)
  if [ "$planted" = ok ]; then pass "plant: the two test plug-ins are in the instance's Python package"; else fail "plant: $planted"; exit 1; fi

  # The change item loaded the package at the install, before the plant: one restart of the instance makes every process load it after.
  t0=$SECONDS
  (cd "$sdir" && docker compose restart iris </dev/null >/dev/null 2>&1)
  if wait_healthy "$sdir" 240 && wait_status "$surl" "$user" "$pw" 120; then
    pass "restart: the instance runs again with the plug-ins planted"
  else
    fail "restart: the instance did not answer after the restart"
    exit 1
  fi
  echo "restart_seconds=$((SECONDS - t0))"

  loaded=$(session <<LINES | sed -n 's/^RES loaded //p'
Set sc = ##class($fixture).LoadHeads()
If sc Set sc = ##class($fixture).LoadCatalogs()
If sc Set sc = ##class(OcuDocket.Rules.Bridge).RecordFeatures()
If sc { Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.OcuCandidate WHERE uid LIKE 'zz-test-%' AND (listedAt IS NULL OR listedAt = '')") While rs.%Next() { Set uids(rs.%Get("uid")) = "" } }
Set uid = "" For { Set uid = \$Order(uids(uid)) Quit:uid=""  If sc Set sc = ##class(OcuDocket.Test.Api.ListsCase).ListNow(uid) }
Write !,"RES loaded ",\$Select(sc: "ok", 1: \$System.Status.GetErrorText(sc))
LINES
)
  if [ "$loaded" = ok ]; then pass "seed: step 2a is on, the test catalogs are compiled, the test records are listed and the features are recorded"; else fail "seed: $loaded"; exit 1; fi

  # fingerprint <file>: what a read could change, as the tier 2 test class works it, ASCII only.
  fingerprint() {
    session <<LINES | sed -n 's/^RES print //p' > "$1"
Write !,"RES print ",##class(OcuDocket.Test.Flow.ShapeTest).Ascii(##class(OcuDocket.Test.Api.DecisionsAreaTest).Fingerprint())
LINES
  }
  fingerprint "$scratch/print-before.txt"

  get() { curl -s -m 60 -o "$2" -w '%{http_code}|%{time_total}' -u "$user:$pw" "$1" 2> /dev/null; }
  validate() { python3 -I "$contract_py" validate "contract/$4.json" "$1" "$2" "$3" "$tree" 2>&1; }

  # The list holds the test decisions.
  answer=$(get "$surl/v1/decisions" "$scratch/list.json")
  if [ "${answer%%|*}" = 200 ] && validate listDecisions 200 "$scratch/list.json" decisions > "$scratch/list.verdict" && python3 -I -c '
import json, sys
uids = [row["uid"] for group in json.load(open(sys.argv[1]))["data"]["groups"] for row in group["decisions"]]
sys.exit(0 if "zz-test-decision__all" in uids and "zz-test-decision__zz-te st \u00e9" in uids else 1)
' "$scratch/list.json"; then
    pass "list: GET /v1/decisions answers 200, validates, and holds the two test decisions"
  else
    fail "list: GET /v1/decisions answered ${answer%%|*}: $(head -c 300 "$scratch/list.json") $(head -n 2 "$scratch/list.verdict" 2>/dev/null | tr '\n' ' ')"
  fi

  # rows_check <kind: decision|job> <answer file>: the total first, the left-out row last with its note, and the total equal to
  # the main number the API serves (the decision's money at risk in the list, the job's amount in the strip).
  rows_check() {
    python3 -I - "$1" "$2" "$scratch/list.json" "$scratch/strip.json" <<'PY'
import json
import sys

rows = json.load(open(sys.argv[2]))["data"]["rows"]
assert rows[0]["kind"] == "total", rows[0]
assert rows[-1]["kind"] == "left-out" and rows[-1].get("note"), rows[-1]
assert all(row["kind"] == "row" for row in rows[1:-1]), [row["kind"] for row in rows]
if sys.argv[1] == "decision":
    served = [row for group in json.load(open(sys.argv[3]))["data"]["groups"] for row in group["decisions"] if row["uid"] == "zz-test-decision__all"]
    assert served and rows[0]["cells"][1]["value"] == served[0]["moneyAtRisk"]["value"], (rows[0], served)
else:
    served = [job for job in json.load(open(sys.argv[4]))["data"]["jobs"] if job["uid"] == "zz-test-job__all"]
    assert served and rows[0]["cells"][0]["value"] == served[0]["amount"]["value"], (rows[0], served)
PY
  }
  get "$surl/v1/strip" "$scratch/strip.json" > /dev/null
  answer=$(get "$surl/v1/decisions/zz-test-decision__all/rows" "$scratch/drows.json")
  echo "rows_seconds=${answer##*|}"
  if [ "${answer%%|*}" = 200 ] && validate getDecisionRows 200 "$scratch/drows.json" decisions > "$scratch/drows.verdict" && rows_check decision "$scratch/drows.json" 2> "$scratch/drows.err"; then
    pass "rows: the decision's rows answer 200, validate against getDecisionRows, hold the total first and the left-out row last, and the total is the money at risk"
  else
    fail "rows: the decision's rows answered ${answer%%|*}: $(head -c 300 "$scratch/drows.json") $(head -n 2 "$scratch/drows.verdict" 2>/dev/null | tr '\n' ' ') $(tail -n 1 "$scratch/drows.err" 2>/dev/null)"
  fi
  answer=$(get "$surl/v1/strip/zz-test-job__all/rows" "$scratch/jrows.json")
  if [ "${answer%%|*}" = 200 ] && validate getJobRows 200 "$scratch/jrows.json" strip > "$scratch/jrows.verdict" && rows_check job "$scratch/jrows.json" 2> "$scratch/jrows.err"; then
    pass "rows: the job's rows answer 200, validate against getJobRows, hold the total first and the left-out row last, and the total is the job's amount"
  else
    fail "rows: the job's rows answered ${answer%%|*}: $(head -c 300 "$scratch/jrows.json") $(head -n 2 "$scratch/jrows.verdict" 2>/dev/null | tr '\n' ' ') $(tail -n 1 "$scratch/jrows.err" 2>/dev/null)"
  fi

  # DW-242: the decision with a space and an e acute, asked for percent-encoded, carries a rows path that answers 200 as served.
  odd="zz-test-decision__zz-te%20st%20%C3%A9"
  answer=$(get "$surl/v1/decisions/$odd" "$scratch/odd.json")
  path=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["data"]["rows"]["path"])' "$scratch/odd.json" 2> /dev/null)
  answer=$(get "$sbase$path" "$scratch/oddrows.json")
  if [ "$path" = "/ocudocket/api/v1/decisions/$odd/rows" ] && [ "${answer%%|*}" = 200 ] && validate getDecisionRows 200 "$scratch/oddrows.json" decisions > /dev/null && rows_check decision "$scratch/oddrows.json" 2> /dev/null; then
    pass "DW-242: the rows path of the decision with a space and an e acute ($path) answers 200 with its rows"
  else
    fail "DW-242: the rows path '$path' answered ${answer%%|*}: $(head -c 300 "$scratch/oddrows.json")"
  fi
  echo "encoded_slash_status=$(curl -s -m 20 -o /dev/null -w '%{http_code}' -u "$user:$pw" "$surl/v1/decisions/zz-test-decision__zz%2Fte/rows" 2> /dev/null)"

  # The hostile uid: a quote, a semicolon and a percent sign.
  hostile="zz-test-decision__a%27b%3Bc%25d"
  for path in "/v1/decisions/$hostile/rows" "/v1/strip/$hostile/rows" "/v1/decisions/zz-test-decision__gone/rows"; do
    answer=$(get "$surl$path" "$scratch/nf.json")
    if [ "${answer%%|*}" = 404 ] && [ "$(json "$scratch/nf.json" 'j["code"]')" = not-found ]; then pass "not-found: $path answers 404 not-found"; else fail "not-found: $path answered ${answer%%|*}: $(head -c 200 "$scratch/nf.json")"; fi
  done

  # The screens, on the production build the stack serves.
  checkout_web="$(cd "$(dirname "$0")/.." && pwd)/web"
  if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="$sbase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/decisions-api.spec.ts) > "$scratch/playwright-decisions.raw" 2>&1; then
      spec_rc=0
    else
      spec_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/playwright-decisions.raw" > "$scratch/playwright-decisions.out"
    grep -h 'decision_list_visible_ms=' "$scratch/playwright-decisions.out"
    if [ "$spec_rc" -eq 0 ] && grep -q 'decisions-api\.spec\.ts' "$scratch/playwright-decisions.out" && ! grep -qi 'skipped' "$scratch/playwright-decisions.out"; then
      pass "screen: decisions-api.spec.ts ran and passed on the stack: the home view's count and rows, an opened decision, its rows with the served hide words and the strip's job rows are what the real API serves, and the list is visible within 3 s"
    else
      fail "screen: decisions-api.spec.ts did not run, was skipped or failed"
      tail -n 40 "$scratch/playwright-decisions.out"
    fi
  else
    fail "screen: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium"
  fi

  # Nothing the reads and the screens did changed a record, the log or the press records.
  fingerprint "$scratch/print-after.txt"
  if [ -s "$scratch/print-before.txt" ] && cmp -s "$scratch/print-before.txt" "$scratch/print-after.txt"; then pass "unchanged: the records of the head objects, the log entries and the press records are the same after the reads and the screens"; else fail "unchanged: the fingerprint of the records changed"; fi

  decisions_seconds=$((SECONDS - decisions_t0))
  bash "$stack" down --name "$sname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$sname" 'index($1, n)' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "down: the decisions stack is removed"; else fail "down: the decisions stack is still there ($left projects)"; fi
  echo "decisions_seconds=$decisions_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo "### Decisions tier"
      echo ""
      echo "- decisions_seconds=$decisions_seconds"
    } >> "$GITHUB_STEP_SUMMARY"
  fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
