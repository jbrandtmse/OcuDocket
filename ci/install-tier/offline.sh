# --offline  runs only the offline tier: the humidity tile and the health view on a stack whose outbound network is cut. ci/stack.sh starts a stack from the
#         tree under a scratch OCD_STACK_ROOT, with step 1 and the step health-view on (OCUDOCKET_STEPS="1 health-view"), the weather source at https://weather-source.invalid
#         (an address that never resolves, so no test can reach the real service even if the cut failed) and one minute between
#         reads (OCUDOCKET_WEATHER_MINUTES=1); the install fetches the dataset, so the network is cut only after it: ci/stack.sh cut
#         deletes the default route of the instance's network namespace and proves it (a connect to a public address from inside
#         fails with "Network is unreachable", and the web port still answers). Then web/browser/humidity.spec.ts runs in Chromium
#         (OCD_SCREEN_STACK names the stack): it waits for the weather item's failed read, finds the committed sample in the readings
#         (the install seeds its rows; the spec writes none), signs in, and checks that the humidity tile is last and spans three
#         columns, shows the no-live state with the sample's figure and time, that no part of the screen fails, that no request goes to
#         another origin and that no console error shows. It passes only on exit code 0 with the spec's tests run and none skipped (the
#         stack's password is scrubbed from the output). Right after it (Story 20.3, UX-DR156's failure path) web/browser/feed-health.spec.ts
#         runs the same way: with two failed attempts it checks that "To do and watch" is unchanged across one more attempt (step 2a is off
#         here, so the strip is absent and must stay absent), that the humidity tile keeps its reading, source and time, and that the view "Data feed health" shows the attempts, the errors and the errors of
#         the types that the stored outcomes hold, text for text with the page's own answer, and that one more attempt updates the attempts
#         in place with no reload (it prints feed_health_seconds=). Before the browser run (Story 7.2) it checks the recorded storm warning on
#         the cut stack: it is the one record of its kind and source, open, holds its issue and was listed within 120 s of the sample's
#         load (it prints storm_listed_seconds=) and at or before the ready capture; the install holds the sample's 80 rows, no reading
#         of the weather source, no good feed event and no action scenario; the log reports every candidate listed before it starts the weather item; and
#         GET /v1/humidity as sam validates against contract/humidity.json and serves that one warning with humidity.json's figures and
#         the catalog's texts and no today, tomorrow or now. After the tile's check (Story 7.5) it reads task check 3 on the fresh install:
#         ci/tier2/humidity-task.test.sh in its fresh mode (HTTP as sam: the three rows, the rule and the marks) and
#         web/browser/humidity-task.spec.ts (Chromium: guide step 7, the rows each "Matches the README", the rule, the time it was
#         raised and the line that the source has not answered; with the two humidity calls stubbed from the real answers, the line
#         that no recorded warning is listed, and with the recorded warning failed its sentence and the next step); then ci/stack.sh restore (its seconds are printed), ci/stack.sh cut
#         again (the restore's restart gives the container its route back) and the same two again, "after a reset". Each passes only on exit code 0 with the script or spec named and none skipped. Right after those
#         (Story 17.5, the health view's counts after a restore) it reads, as sam, restoredAt from GET /v1/status and then GET /v1/feeds, once an attempt has followed
#         the restore and the call counts every feed event stored before the read (every 5 s for up to 90 s), and checks that countingSince equals restoredAt, that no stored feed event is older than restoredAt (the saved
#         copy holds none) and that the attempts the call counts lie between the feed events stored just before and just after the read; it prints
#         feeds_restore_seconds= (the seconds the check took, from its read of the status to the end of the poll). The stack is always
#         removed. It prints task_three_seconds= (the part of the case that reads task check 3, the reset included), feeds_restore_seconds= and offline_seconds=.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  oname="off$$"
  offline_cleanup() { bash "$stack" down --name "$oname" >/dev/null 2>&1; }
  trap 'offline_cleanup; cleanup' EXIT
  user=sam
  pw=ocudocket
  [ -f "$tree/web/dist/index.html" ] || { echo "install-tier: $tree has no web/dist/index.html: build the tree with ci/release-tree.sh" >&2; exit 2; }

  offline_t0=$SECONDS
  up_out=$(bash "$stack" up --name "$oname" --from "$tree" --env 'OCUDOCKET_STEPS=1 health-view' --env OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid --env OCUDOCKET_WEATHER_MINUTES=1 2>&1)
  up_rc=$?
  odir=$(stack_field "$up_out" dir)
  oport=$(stack_field "$up_out" port)
  if [ "$up_rc" -eq 0 ] && [ -d "$odir" ] && [ -n "$oport" ]; then
    pass "offline stack: up from the tree with steps 1 and health-view, the weather source at weather-source.invalid and one minute between reads ($((SECONDS - offline_t0)) s)"
  else
    fail "offline stack: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    exit 1
  fi
  obase="http://127.0.0.1:$oport"

  cut_out=$(bash "$stack" cut --name "$oname" 2>&1)
  cut_rc=$?
  if [ "$cut_rc" -eq 0 ] && [ "$(stack_field "$cut_out" cut)" = 1 ]; then
    pass "offline stack: the outbound network is cut and proven (Network is unreachable from inside, the web port answers)"
  else
    fail "offline stack: ci/stack.sh cut exited $cut_rc: $(printf '%s\n' "$cut_out" | tail -n 4)"
    exit 1
  fi

  # The recorded storm warning the install raised and listed before the network was cut (Story 7.2): the matrix rows "Step 1 install
  # (offline)" and "Area, recorded". The expected values are those of the tree's expected/supplied/2026-12-11/humidity.json and the
  # catalogs' texts those of ci/catalogs.py dump; no value of either is restated here.
  checkout_root="$(cd "$(dirname "$0")/.." && pwd)"
  . "$checkout_root/ci/storm-checks.sh"
  session() { { cat; echo Halt; } | bash "$stack" session --name "$oname" SC | tr -d '\r' | grep '^RES '; }
  in_stack() { (cd "$odir" && docker compose exec -T iris "$@" < /dev/null 2> /dev/null); }
  humidity_file="$tree/expected/supplied/2026-12-11/humidity.json"
  expect_start=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["figures"]["humid-period.start"])' "$humidity_file")
  expect_hours=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["figures"]["humid-period.hours"])' "$humidity_file")
  expect_highest=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["figures"]["humid-period.highest"])' "$humidity_file")
  expect_recorded=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["figures"]["sample.recorded-at"])' "$humidity_file")
  sample_rows=$(python3 -I -c 'import json, sys; print(len(json.load(open(sys.argv[1]))))' "$tree/data/weather-sample-readings.json")
  capture=$(in_stack cat /durable/ocudocket/capture-time | tr -d '\r\n ')
  storm_record
  storm_listed_checks "offline" "$capture"
  if [ "$storm_sample_rows" = "$sample_rows" ]; then pass "offline: the install holds the seed's $sample_rows rows of the recorded sample"; else fail "offline: the install holds '$storm_sample_rows' rows of the recorded sample, not $sample_rows"; fi
  if [ "$storm_start|$storm_hours|$storm_highest|$storm_source|$storm_data_time" = "$expect_start|$expect_hours|$expect_highest|recorded-sample|$expect_recorded" ]; then
    pass "offline: the record's start, hours, highest humidity, source and time are those of humidity.json"
  else
    fail "offline: the record holds '$storm_start|$storm_hours|$storm_highest|$storm_source|$storm_data_time', humidity.json states '$expect_start|$expect_hours|$expect_highest|recorded-sample|$expect_recorded'"
  fi
  storm_issue_checks "offline"
  live=$(session << 'LINES'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source'") Do r.%Next() Write !,"RES live ",+r.%Get("n")
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.OcuFeedEvent WHERE outcome = 'good'") Do r.%Next() Write !,"RES good ",+r.%Get("n")
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Core_Data_Internal.ActionScenario") Do r.%Next() Write !,"RES scenarios ",r.%Get("n")
LINES
)
  if [ "$(printf '%s\n' "$live" | sed -n 's/^RES live //p')" = 0 ] && [ "$(printf '%s\n' "$live" | sed -n 's/^RES good //p')" = 0 ]; then
    pass "offline: no reading of the weather source is stored and no feed event has the outcome good"
  else
    fail "offline: readings of the weather source or good feed events exist: $(printf '%s' "$live" | tr '\n' ' ')"
  fi
  scenarios=$(printf '%s\n' "$live" | sed -n 's/^RES scenarios //p')
  if [ "$scenarios" = 0 ]; then pass "offline: the product holds no action scenario"; else fail "offline: the product holds '$scenarios' action scenario(s)"; fi
  steps=$(in_stack cat /durable/ocudocket/log | tr -d '\r' | awk '/install begins/ { out = "" } match($0, /STEP (listed|weather) .*/) { out = out substr($0, RSTART, RLENGTH) "|" } END { print out }')
  case $steps in
    'STEP listed every candidate is listed|STEP weather started|') pass "offline: the log reports every candidate listed before it starts the weather item" ;;
    *) fail "offline: the STEP lines of the listing and of the weather item read: $steps" ;;
  esac
  oapi=$(stack_field "$up_out" url)
  code=$(http "$scratch/offline-humidity.json" -u "$user:$pw" "$oapi/v1/humidity")
  if [ "$code" = 200 ]; then
    if validate_out=$(python3 -I "$contract_py" validate contract/humidity.json getHumidity 200 "$scratch/offline-humidity.json" "$tree" 2>&1); then
      pass "offline: GET /v1/humidity as $user answers 200 and the body validates against the 200 response of contract/humidity.json"
    else
      fail "offline: GET /v1/humidity does not validate: $(printf '%s\n' "$validate_out" | head -n 2 | tr '\n' ' ')"
    fi
    catalog_json="$scratch/offline-catalog.json"
    python3 -I "$checkout_root/ci/catalogs.py" dump "$tree" > "$catalog_json"
    served=$(python3 -I - "$scratch/offline-humidity.json" "$catalog_json" "$expect_start" "$expect_hours" "$expect_highest" "$expect_recorded" << 'PY'
import json, re, sys

body, catalog, start, hours, highest, recorded = sys.argv[1:7]
data = json.load(open(body))["data"]
texts = json.load(open(catalog))
problems = []
warnings = data["warnings"]
if len(warnings) != 1:
    problems.append("%d warnings are served, not one" % len(warnings))
else:
    warning = warnings[0]
    facts = {fact["name"]: fact for fact in warning["facts"]}
    names = [texts["storm-warning.start.name"], texts["storm-warning.length.name"], texts["storm-warning.highest.name"]]
    if list(facts) != names:
        problems.append("the fact names are %r" % list(facts))
    else:
        if facts[names[0]].get("at") != start:
            problems.append("the start fact is %r" % facts[names[0]].get("at"))
        if facts[names[1]]["figure"]["value"] != str(hours):
            problems.append("the length value is %r" % facts[names[1]]["figure"]["value"])
        if facts[names[2]]["figure"]["value"] != str(highest):
            problems.append("the highest value is %r" % facts[names[2]]["figure"]["value"])
        title = texts["storm-warning.warning.title"].replace("{length}", facts[names[1]]["figure"]["text"]).replace("{highest}", facts[names[2]]["figure"]["text"])
        if warning["title"] != title or "humidity" not in title:
            problems.append("the title is %r" % warning["title"])
    if warning["source"] != "recorded-sample" or warning["dataTime"] != recorded:
        problems.append("source %r, dataTime %r" % (warning["source"], warning["dataTime"]))
    if warning["assumption"] != texts["storm-warning.warning.assumption"]:
        problems.append("the assumption is %r" % warning["assumption"])
    if "softGoods" in warning:
        problems.append("a soft goods block is served")
    if warning["state"] != "open" or not warning["listedAt"] or not warning["issueUid"]:
        problems.append("state %r, listedAt %r, issueUid %r" % (warning["state"], warning["listedAt"], warning["issueUid"]))
    said = [warning["title"], warning["assumption"]] + [fact["name"] for fact in warning["facts"]]
    if any(re.search(r"\b(today|tomorrow|now)\b", text, re.I) for text in said):
        problems.append("a text says today, tomorrow or now")
print("ok" if not problems else "; ".join(problems))
PY
)
    if [ "$served" = ok ]; then
      pass "offline: the area serves the one recorded warning: humidity.json's start, length and highest humidity, the catalog's title and assumption, source recorded-sample, the recorded time, listed with its issue, no soft goods and no today, tomorrow or now"
    else
      fail "offline: the served warning is wrong: $served"
    fi
  else
    fail "offline: GET /v1/humidity as $user answered $code"
  fi

  checkout_web="$(cd "$(dirname "$0")/.." && pwd)/web"
  if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$oname" OCD_SCREEN_URL="$obase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/humidity.spec.ts) > "$scratch/playwright-humidity.raw" 2>&1; then
      humidity_rc=0
    else
      humidity_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/playwright-humidity.raw" > "$scratch/playwright-humidity.out"
    if [ "$humidity_rc" -eq 0 ] && grep -q 'humidity\.spec\.ts' "$scratch/playwright-humidity.out" && ! grep -qi 'skipped' "$scratch/playwright-humidity.out"; then
      pass "offline: humidity.spec.ts ran and passed on the cut stack: the humidity tile is last and spans three columns, shows the no-live state with the sample's figure and time, no part fails, no request leaves the origin and no console error shows"
    else
      fail "offline: humidity.spec.ts did not run, was skipped or failed"
      tail -n 30 "$scratch/playwright-humidity.out"
    fi
  else
    fail "offline: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium"
  fi

  # The health view on the same cut stack (Story 20.3): the failure path of UJ-2. It writes nothing and sends no command.
  feed_health_t0=$SECONDS
  if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$oname" OCD_SCREEN_URL="$obase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/feed-health.spec.ts) > "$scratch/playwright-feed-health.raw" 2>&1; then
      feed_health_rc=0
    else
      feed_health_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/playwright-feed-health.raw" > "$scratch/playwright-feed-health.out"
    if [ "$feed_health_rc" -eq 0 ] && grep -q 'feed-health\.spec\.ts' "$scratch/playwright-feed-health.out" && ! grep -qi 'skipped' "$scratch/playwright-feed-health.out"; then
      pass "offline: feed-health.spec.ts ran and passed on the cut stack: with two failed attempts the humidity tile is unchanged and To do and watch stays absent (step 2a is off), the view shows the attempts, the errors and the errors of the stored types text for text with the page's answer, and one more attempt updates it in place"
    else
      fail "offline: feed-health.spec.ts did not run, was skipped or failed"
      tail -n 30 "$scratch/playwright-feed-health.out"
    fi
  fi
  feed_health_seconds=$((SECONDS - feed_health_t0))

  # Task check 3 (Story 7.5): the tier 2 script in its fresh mode, then the browser spec, on the fresh install and again after a reset.
  # Neither changes the step list or sends a command.
  task_three_checks() {
    local label=$1
    if (cd "$checkout_root" && OCD_HUMIDITY_TASK_FRESH=1 OCD_TIER_STACK="$oname" OCD_TIER_URL="$oapi" OCD_TIER_ROOT="$checkout_root" bash ci/tier2/humidity-task.test.sh) > "$scratch/humidity-task-tier2.out" 2>&1; then
      pass "$label: ci/tier2/humidity-task.test.sh in its fresh mode passed: $(grep -c '^PASS' "$scratch/humidity-task-tier2.out") checks"
    else
      fail "$label: ci/tier2/humidity-task.test.sh in its fresh mode failed"
      grep -v '^PASS' "$scratch/humidity-task-tier2.out" | tail -n 30
    fi
    if grep -q '^PASS humidity task: task check 3 compares on the supplied dataset at 2026-12-11$' "$scratch/humidity-task-tier2.out"; then
      pass "$label: task check 3 compares on the supplied dataset at 2026-12-11, so its rows carry the README's marks"
    else
      fail "$label: task check 3 did not compare on the supplied dataset at 2026-12-11"
    fi
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$oname" OCD_SCREEN_URL="$obase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/humidity-task.spec.ts) > "$scratch/humidity-task-spec.raw" 2>&1; then
      task_rc=0
    else
      task_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/humidity-task-spec.raw" > "$scratch/humidity-task-spec.out"
    if [ "$task_rc" -eq 0 ] && grep -q 'humidity-task\.spec\.ts' "$scratch/humidity-task-spec.out" && ! grep -qi 'skipped' "$scratch/humidity-task-spec.out"; then
      pass "$label: humidity-task.spec.ts ran and passed on the stack: step 7, three rows matching the README, the rule, the time it was raised, the line for a source that has not answered, and the none-listed, failed and next-step lines"
    else
      fail "$label: humidity-task.spec.ts did not run, was skipped or failed"
      tail -n 30 "$scratch/humidity-task-spec.out"
    fi
  }
  # The count of the stored feed events and of those attempted before an instant, in one session: "<total> <older>", or empty when the
  # session answered neither.
  feed_event_counts() {
    local answer total older
    answer=$(session << LINES
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.OcuFeedEvent") Do r.%Next() Write:r.%SQLCODE'<0 !,"RES total ",+r.%Get("n")
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.OcuFeedEvent WHERE %EXACT(attemptedAt) < ?","$1") Do r.%Next() Write:r.%SQLCODE'<0 !,"RES older ",+r.%Get("n")
LINES
)
    total=$(printf '%s\n' "$answer" | sed -n 's/^RES total \([0-9][0-9]*\)$/\1/p')
    older=$(printf '%s\n' "$answer" | sed -n 's/^RES older \([0-9][0-9]*\)$/\1/p')
    if [ -n "$total" ] && [ -n "$older" ]; then echo "$total $older"; fi
  }
  # After a restore (Story 17.5, AD-20): the health view counts since the restore, and the attempts are the feed events stored since. The
  # saved copy holds no feed event, and the first fetch follows the restore at once, so the poll ends within a minute or so.
  feeds_restore_seconds="not run"
  feeds_after_restore() {
    local label=$1 t0=$SECONDS restored since attempts before after total older code
    code=$(http "$scratch/restore-status.json" -u "$user:$pw" "$oapi/v1/status")
    restored=$(json "$scratch/restore-status.json" 'j["data"]["restoredAt"]')
    case $restored in
      [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z) ;;
      *) feeds_restore_seconds=$((SECONDS - t0)); fail "$label: GET /v1/status answered $code and restoredAt is '$restored'"; return ;;
    esac
    attempts="?"
    while :; do
      before=$(feed_event_counts "$restored")
      code=$(http "$scratch/restore-feeds.json" -u "$user:$pw" "$oapi/v1/feeds")
      after=$(feed_event_counts "$restored")
      attempts=$(json "$scratch/restore-feeds.json" 'j["data"]["attempts"]["value"]')
      # A fetch stores its event before its recompute builds the cube the attempts are read from, so a read between the two counts
      # fewer attempts than the events stored before it: such a read is made again, within the 90 s.
      if [ "$code" = 200 ]; then
        case $attempts in '' | *[!0-9]*) ;; *) [ "$attempts" -ge 1 ] && { [ -z "$before" ] || [ "$attempts" -ge "${before%% *}" ]; } && break ;; esac
      fi
      [ $((SECONDS - t0)) -lt 90 ] || break
      sleep 5
    done
    feeds_restore_seconds=$((SECONDS - t0))
    since=$(json "$scratch/restore-feeds.json" 'j["data"]["countingSince"]')
    if [ "$code" = 200 ] && [ "$since" = "$restored" ]; then
      pass "$label: GET /v1/feeds counts since the restore: countingSince is $since, the restoredAt of GET /v1/status"
    else
      fail "$label: GET /v1/feeds answered $code with countingSince '$since', the restoredAt of GET /v1/status is '$restored'"
    fi
    if [ -z "$before" ] || [ -z "$after" ]; then
      fail "$label: the stored feed events could not be counted (before '$before', after '$after')"
      return
    fi
    older=${after#* }
    total=${after%% *}
    if [ "$older" = 0 ]; then
      pass "$label: no stored feed event is older than the restore ($total stored, the saved copy held none)"
    else
      fail "$label: $older of $total stored feed events were attempted before the restore ($restored)"
    fi
    case $attempts in '' | *[!0-9]*) fail "$label: GET /v1/feeds holds no attempts count ('$attempts') within 90 s of the restore"; return ;; esac
    if [ "$attempts" -ge 1 ] && [ "$attempts" -ge "${before%% *}" ] && [ "$attempts" -le "$total" ]; then
      pass "$label: the $attempts attempts of GET /v1/feeds lie between the ${before%% *} feed events stored before the read and the $total stored after it (the check took $feeds_restore_seconds s)"
    else
      fail "$label: the attempts of GET /v1/feeds are $attempts, the feed events stored before the read ${before%% *} and after it $total (at least one attempt was wanted within 90 s)"
    fi
  }
  task_three_t0=$SECONDS
  if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
    task_three_checks "fresh"
    reset_t0=$SECONDS
    if bash "$stack" restore --name "$oname" > "$scratch/offline-restore.out" 2>&1 && wait_status "$oapi" "$user" "$pw" 120; then
      pass "ci/stack.sh restore exited 0 ($((SECONDS - reset_t0)) s)"
      # The restore restarts the container, which gives it its default route back: the network is cut again for the second pass.
      recut_out=$(bash "$stack" cut --name "$oname" 2>&1)
      recut_rc=$?
      if [ "$recut_rc" -eq 0 ] && [ "$(stack_field "$recut_out" cut)" = 1 ]; then
        pass "after a reset: the outbound network is cut again and proven"
        task_three_checks "after a reset"
        feeds_after_restore "after a reset"
      else
        fail "after a reset: ci/stack.sh cut exited $recut_rc: $(printf '%s\n' "$recut_out" | tail -n 4)"
      fi
    else
      fail "ci/stack.sh restore did not exit 0 or the instance did not answer after it: $(tail -n 4 "$scratch/offline-restore.out" | tr '\n' ' ')"
    fi
  fi
  echo "task_three_seconds=$((SECONDS - task_three_t0))"

  offline_seconds=$((SECONDS - offline_t0))
  bash "$stack" down --name "$oname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$oname" 'index($1, n)' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$odir" ]; then pass "down: the offline stack is removed"; else fail "down: the offline stack is still there ($left projects)"; fi
  echo "feed_health_seconds=$feed_health_seconds"
  echo "feeds_restore_seconds=$feeds_restore_seconds"
  echo "offline_seconds=$offline_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo "### Offline tier"
      echo ""
      echo "- offline_seconds=$offline_seconds"
      echo "- feed_health_seconds=$feed_health_seconds"
      echo "- feeds_restore_seconds=$feeds_restore_seconds"
    } >> "$GITHUB_STEP_SUMMARY"
  fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
