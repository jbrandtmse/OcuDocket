# --dashboards  runs only the IRIS BI dashboards' fresh-install proof, on one stack that ci/stack.sh starts from the tree and the
#         tier always removes. The stack is a fresh install with step 1 on (--env OCUDOCKET_STEPS=1: the release's release/steps
#         holds step 0 only and stays as it is) at the default as-of date (2026-12-11). Nothing that builds a cube, sends a command or
#         changes the step list runs on it after its install: only the install's own recompute builds the cubes. It checks that
#         ci/stack.sh up exits 0 (with its seconds); that GET /v1/status as sam answers 200 with asOf 2026-12-11; that
#         ci/tier2/dashboards.test.sh in its fresh mode (OCD_DASHBOARDS_FRESH=1) exits 0 (every cell of the seven pivots of the
#         dashboard "OcuDocket KPIs" equals the tile's figure and the engine owner's file, the viewer with the named dashboard answers
#         200 for sam, and the Analyzer, the Architect, the production configuration and the system pages answer 403); and that
#         web/browser/dashboards.spec.ts runs in Chromium (OCD_SCREEN_STACK names the stack) and passes only on exit code 0, with the
#         spec named in the output and no skipped test: the "Dashboards" entry, the dashboard in a new tab with no sign-in form, the
#         license units and holders read before and after (after the license control of the E-122 sampler: a page session of the
#         account ocdcontrol seen as the baseline plus 1), and the DW-55 sequence of a Bearer call and an HTTP Basic call of sam from
#         the same address, each followed by a reload of the tab. The stack is then reset once (ci/stack.sh restore, its seconds are
#         printed) and the tier 2 fresh mode and the spec run again ("after a reset") with the same pass rules; a reset is neither a
#         build nor a command, it brings back the saved copy, which holds the folder items and the built cubes. The spec's
#         dashboard_units_ and dashboard_holders_ lines are printed, and each pass requires the four of each (before, open,
#         after_bearer, after_basic; the units a number). On the same stack, fresh and after the reset, it then checks task check 4
#         (Story 8.4): ci/tier2/task-four.test.sh in its fresh mode (OCD_TASK_FOUR_FRESH=1) exits 0 and says that task check 4
#         compares on the supplied dataset at 2026-12-11 (so the after-reset run cannot pass on other data), with its task_checks_seconds=
#         printed (task 4 holds five rows and each reads matches against the engine owner's file), and web/browser/warehouse-task.spec.ts
#         runs in Chromium and passes with the spec named in the output and no skipped test (the way and step 8, the five rows each
#         matching the README with a Definition, the late sales orders' open on arrival, the 44 px link to the dashboard, step 8 done,
#         and the guide hidden). On the fresh install it also reads the weather source (the pin, https://weather-source.invalid) and waits for the
#         item OcuDocket Weather's first attempt at it: a feed event whose outcome is not good. It prints dashboards_seconds= and appends it to $GITHUB_STEP_SUMMARY when that is set.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  dashboards_names=""
  dashboards_cleanup() {
    local name
    for name in $dashboards_names; do
      bash "$stack" down --name "$name" >/dev/null 2>&1
    done
  }
  trap 'dashboards_cleanup; cleanup' EXIT
  user=sam
  pw=ocudocket
  checkout_root="$(cd "$(dirname "$0")/.." && pwd)"
  checkout_web="$checkout_root/web"
  [ -x "$checkout_web/node_modules/.bin/playwright" ] || { echo "install-tier: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium" >&2; exit 2; }

  # dashboards_checks <label> <name> <stack's web port> <stack's url> <stack's folder>: the tier 2 script in its fresh mode, then the
  # license control, then the browser spec, on a stack that is up.
  dashboards_checks() {
    local label=$1 name=$2 sport=$3 surl=$4 sdir=$5
    if (cd "$checkout_root" && OCD_DASHBOARDS_FRESH=1 OCD_TIER_STACK="$name" OCD_TIER_URL="$surl" OCD_TIER_ROOT="$checkout_root" bash ci/tier2/dashboards.test.sh) > "$scratch/dashboards-tier2.out" 2>&1; then
      pass "$label: ci/tier2/dashboards.test.sh in its fresh mode passed: $(grep -c '^PASS' "$scratch/dashboards-tier2.out") checks"
    else
      fail "$label: ci/tier2/dashboards.test.sh in its fresh mode failed"
      grep -v '^PASS' "$scratch/dashboards-tier2.out" | tail -n 30
    fi

    # The sampler's positive control, as the other license rows have it (E-122).
    lu_control_account "$sdir" || fail "$label: license control: the control's account ocdcontrol could not be made"
    lu_control "$sdir" ocdcontrol "$lu_control_pw"

    if (cd "$checkout_web" && OCD_SCREEN_STACK="$name" OCD_SCREEN_URL="http://127.0.0.1:$sport/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/dashboards.spec.ts) > "$scratch/dashboards-spec.raw" 2>&1; then
      spec_rc=0
    else
      spec_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/dashboards-spec.raw" > "$scratch/dashboards-spec.out"
    grep -E 'dashboard_(units|holders)_' "$scratch/dashboards-spec.out" | sed "s/^ */$label: /"
    if [ "$spec_rc" -eq 0 ] && grep -q 'dashboards\.spec\.ts' "$scratch/dashboards-spec.out" && ! grep -qi 'skipped' "$scratch/dashboards-spec.out"; then
      pass "$label: dashboards.spec.ts ran and passed on the stack: the entry, the dashboard in a new tab and the DW-55 reloads"
    else
      fail "$label: dashboards.spec.ts did not run, was skipped or failed"
      tail -n 30 "$scratch/dashboards-spec.out"
    fi
    units=$(grep -c -E '^[[:space:]]*dashboard_units_(before|open|after_bearer|after_basic)=[0-9]+[[:space:]]*$' "$scratch/dashboards-spec.out")
    holders=$(grep -c -E '^[[:space:]]*dashboard_holders_(before|open|after_bearer|after_basic)=' "$scratch/dashboards-spec.out")
    if [ "$units" -eq 4 ] && [ "$holders" -eq 4 ]; then pass "$label: the spec printed the license units and holders before, open, after the Bearer call and after the Basic call"; else
      fail "$label: the spec printed $units of the 4 dashboard_units_ lines with a number and $holders of the 4 dashboard_holders_ lines"
    fi

    # Task check 4: the tier 2 script in its fresh mode, then the browser spec. Neither builds, sends a command or changes the step list.
    if (cd "$checkout_root" && OCD_TASK_FOUR_FRESH=1 OCD_TIER_STACK="$name" OCD_TIER_URL="$surl" OCD_TIER_ROOT="$checkout_root" bash ci/tier2/task-four.test.sh) > "$scratch/task-four-tier2.out" 2>&1; then
      pass "$label: ci/tier2/task-four.test.sh in its fresh mode passed: $(grep -c '^PASS' "$scratch/task-four-tier2.out") checks"
    else
      fail "$label: ci/tier2/task-four.test.sh in its fresh mode failed"
      grep -v '^PASS' "$scratch/task-four-tier2.out" | tail -n 30
    fi
    if grep -q '^PASS task four: task check 4 compares on the supplied dataset at 2026-12-11$' "$scratch/task-four-tier2.out"; then
      pass "$label: task check 4 compares on the supplied dataset at 2026-12-11, so its rows carry the README's marks"
    else
      fail "$label: task check 4 did not compare on the supplied dataset at 2026-12-11"
    fi
    grep -E '^task_checks_seconds=' "$scratch/task-four-tier2.out" | sed "s/^/$label: /"
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$name" OCD_SCREEN_URL="http://127.0.0.1:$sport/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/warehouse-task.spec.ts) > "$scratch/warehouse-spec.raw" 2>&1; then
      spec_rc=0
    else
      spec_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/warehouse-spec.raw" > "$scratch/warehouse-spec.out"
    if [ "$spec_rc" -eq 0 ] && grep -q 'warehouse-task\.spec\.ts' "$scratch/warehouse-spec.out" && ! grep -qi 'skipped' "$scratch/warehouse-spec.out"; then
      pass "$label: warehouse-task.spec.ts ran and passed on the stack: step 8, the five rows matching the README, and the link to the dashboard"
    else
      fail "$label: warehouse-task.spec.ts did not run, was skipped or failed"
      tail -n 30 "$scratch/warehouse-spec.out"
    fi
  }

  dashboards_t0=$SECONDS
  name="dash$$"
  dashboards_names="$name"
  t0=$SECONDS
  up_out=$(bash "$stack" up --name "$name" --from "$tree" --env OCUDOCKET_STEPS=1 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$surl" ]; then
    pass "a fresh install with step 1 on is up ($((SECONDS - t0)) s)"
    code=$(http "$scratch/dashboards-status.json" -u "$user:$pw" "$surl/v1/status")
    if [ "$code" = 200 ] && [ "$(json "$scratch/dashboards-status.json" 'j["asOf"]')" = 2026-12-11 ]; then
      pass "GET /v1/status as $user answers 200 with asOf 2026-12-11"
    else
      fail "GET /v1/status answered $code with asOf $(json "$scratch/dashboards-status.json" 'j["asOf"]'), not 2026-12-11"
    fi
    dashboards_checks "fresh" "$name" "$sport" "$surl" "$sdir"
    # The weather source is the pin, and the item's first attempt at it was made at once when the instance was ready: at least one feed
    # event whose outcome is not good (the address never resolves). Waits up to 120 s for the first attempt.
    weather=""
    for _ in $(seq 1 24); do
      weather=$(weather_probe "$sdir")
      [ "${weather##*|}" -ge 1 ] 2>/dev/null && break
      sleep 5
    done
    if [ "${weather%%|*}" = 1 ] && [ "$(printf '%s' "$weather" | cut -d'|' -f2-3)" = "https://weather-source.invalid|https://weather-source.invalid" ] && [ "${weather##*|}" -ge 1 ] 2>/dev/null; then
      pass "fresh: the weather source is https://weather-source.invalid and the item OcuDocket Weather made its first attempt at it: $(printf '%s' "$weather" | cut -d'|' -f4) feed event(s), $(printf '%s' "${weather##*|}") not good"
    else
      fail "fresh: weather probe (record|source|WeatherSource()|events|not good) answered '$weather'"
    fi
    t1=$SECONDS
    if bash "$stack" restore --name "$name" > "$scratch/dashboards-restore.out" 2>&1 && wait_status "$surl" "$user" "$pw" 120; then
      pass "ci/stack.sh restore exited 0 ($((SECONDS - t1)) s)"
      dashboards_resets=1
      dashboards_checks "after a reset" "$name" "$sport" "$surl" "$sdir"
    else
      dashboards_resets=0
      fail "ci/stack.sh restore did not exit 0 or the instance did not answer after it: $(tail -n 4 "$scratch/dashboards-restore.out" | tr '\n' ' ')"
    fi
    if [ "${dashboards_resets:-0}" -eq 1 ]; then pass "the stack was reset once and checked again"; else fail "the stack was not reset and checked again"; fi
    bash "$stack" down --name "$name" >/dev/null 2>&1
    left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$name" 'index($1, n)' | wc -l | tr -d ' ')
    if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "the stack is removed"; else fail "the stack is still there ($left projects)"; fi
  else
    fail "ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    bash "$stack" down --name "$name" >/dev/null 2>&1
  fi
  dashboards_seconds=$((SECONDS - dashboards_t0))
  echo "dashboards_seconds=$dashboards_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then printf '### Dashboards tier\n\n- dashboards_seconds=%s\n' "$dashboards_seconds" >> "$GITHUB_STEP_SUMMARY"; fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
