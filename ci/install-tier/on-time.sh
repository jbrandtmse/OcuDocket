# --on-time  runs only the on-time tile's fresh-install proof, on two stacks that ci/stack.sh starts from the tree, one at a time, and
#         the tier always removes. Each stack is a fresh install with step 1 on (--env OCUDOCKET_STEPS=1: the release's
#         release/steps holds step 0 only and stays as it is); the first keeps the default as-of date (2026-12-11), the second is
#         installed with --env OCUDOCKET_AS_OF=2026-12-14 (the as-of date is set at install only, so the Monday date is its own install).
#         Nothing that builds the cube, sends a command or changes the step list runs on a stack after its install: only the install's
#         own recompute builds the cube (the tier 2 script's exit trap writes back, unchanged, the step list it read). For each
#         stack it checks that ci/stack.sh up exits 0 (with its seconds); that GET /v1/status as sam answers 200 with the stack's
#         asOf; that ci/tier2/on-time.test.sh in its fresh mode (OCD_ON_TIME_FRESH=1) exits 0 (step 1 is on as installed, the step
#         after the install passed with the line "STEP install-commands sent OcuDocket.Flow.Recompute applied", the cube holds one
#         fact for each supply shipment, and GET /v1/kpis as sam serves the OcuOnTime tile, contract-valid, with six rows equal to
#         the engine owner's file expected/<dataset>/<as-of>/step-1-engine.json); and that web/browser/on-time.spec.ts runs in
#         Chromium (OCD_SCREEN_STACK names the stack) and passes only on exit code 0, with the spec named in the output and no
#         skipped test. Both also read task check 1 (GET /v1/kpis/task-checks as sam, in the tier 2 script's fresh mode; the
#         browser spec opens task check 1 from guide step 5): on the default stack every supplier row is marked "Matches the README",
#         on the Monday stack the check shows the figures, the one other-data line and no mark. The default stack is also reset
#         once: after the browser spec, ci/stack.sh restore --name must exit 0 (its seconds are printed), and then the tier 2 fresh
#         mode and on-time.spec.ts run again ("after a reset") with the same pass rules; a reset is neither a build nor a command,
#         it brings back the saved copy, which holds the built cube. The Monday stack also passes --env OCUDOCKET_WEATHER_SOURCE= (present
#         and empty): it must record an empty weather source ($Data 1, value empty) and hold no feed event at the end of its checks; the
#         default stack records the pin https://weather-source.invalid. It prints on_time_seconds= and appends it to
#         $GITHUB_STEP_SUMMARY when that is set.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  on_time_names=""
  on_time_cleanup() {
    local name
    for name in $on_time_names; do
      bash "$stack" down --name "$name" >/dev/null 2>&1
    done
  }
  trap 'on_time_cleanup; cleanup' EXIT
  user=sam
  pw=ocudocket
  checkout_root="$(cd "$(dirname "$0")/.." && pwd)"
  checkout_web="$checkout_root/web"
  [ -x "$checkout_web/node_modules/.bin/playwright" ] || { echo "install-tier: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium" >&2; exit 2; }

  # on_time_checks <label> <name> <stack's web port> <stack's url> <expected as-of>: the tier 2 script in its fresh mode, then the
  # browser spec, on a stack that is up.
  on_time_checks() {
    local label=$1 name=$2 sport=$3 surl=$4 want=$5
    # The tier 2 checks in their fresh mode: nothing builds, and the step list stays as installed (the exit trap writes back,
    # unchanged, the one it read).
    if (cd "$checkout_root" && OCD_ON_TIME_FRESH=1 OCD_TIER_STACK="$name" OCD_TIER_URL="$surl" OCD_TIER_ROOT="$checkout_root" bash ci/tier2/on-time.test.sh) > "$scratch/on-time-tier2.out" 2>&1; then
      pass "$label: ci/tier2/on-time.test.sh in its fresh mode passed: $(grep -c '^PASS' "$scratch/on-time-tier2.out") checks"
      if grep -q "expected/supplied/$want/step-1-engine.json is there" "$scratch/on-time-tier2.out"; then
        pass "$label: the checks read the engine owner's file of the as-of date $want"
      else
        fail "$label: the checks did not read the engine owner's file of the as-of date $want"
      fi
    else
      fail "$label: ci/tier2/on-time.test.sh in its fresh mode failed"
      grep -v '^PASS' "$scratch/on-time-tier2.out" | tail -n 30
    fi

    # The home view in Chromium on the same stack.
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$name" OCD_SCREEN_URL="http://127.0.0.1:$sport/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/on-time.spec.ts) > "$scratch/on-time-spec.raw" 2>&1; then
      spec_rc=0
    else
      spec_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/on-time-spec.raw" > "$scratch/on-time-spec.out"
    if [ "$spec_rc" -eq 0 ] && grep -q 'on-time\.spec\.ts' "$scratch/on-time-spec.out" && ! grep -qi 'skipped' "$scratch/on-time-spec.out"; then
      pass "$label: on-time.spec.ts ran and passed on the stack: the tile's six supplier rows and task check 1 equal the engine owner's file of the install's as-of date"
    else
      fail "$label: on-time.spec.ts did not run, was skipped or failed"
      tail -n 30 "$scratch/on-time-spec.out"
    fi
  }

  # on_time_stack <label> <name> <expected as-of> <reset 0 or 1> [up arguments...]: one fresh install with step 1 on, checked (and, with
  # reset 1, reset and checked again), then removed.
  on_time_stack() {
    local label=$1 name=$2 want=$3 reset=$4 up_out up_rc sdir sport surl t0 t1 code
    shift 4
    on_time_names="$on_time_names $name"
    t0=$SECONDS
    up_out=$(bash "$stack" up --name "$name" --from "$tree" --env OCUDOCKET_STEPS=1 "$@" 2>&1)
    up_rc=$?
    sdir=$(stack_field "$up_out" dir)
    sport=$(stack_field "$up_out" port)
    surl=$(stack_field "$up_out" url)
    if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$surl" ]; then
      pass "$label: a fresh install with step 1 on is up ($((SECONDS - t0)) s)"
    else
      fail "$label: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
      bash "$stack" down --name "$name" >/dev/null 2>&1
      return 1
    fi

    code=$(http "$scratch/on-time-status-$name.json" -u "$user:$pw" "$surl/v1/status")
    if [ "$code" = 200 ] && [ "$(json "$scratch/on-time-status-$name.json" 'j["asOf"]')" = "$want" ]; then
      pass "$label: GET /v1/status as $user answers 200 with asOf $want"
    else
      fail "$label: GET /v1/status answered $code with asOf $(json "$scratch/on-time-status-$name.json" 'j["asOf"]'), not $want"
    fi

    on_time_checks "$label" "$name" "$sport" "$surl" "$want"
    # The weather source: empty on purpose (OCUDOCKET_WEATHER_SOURCE= in the stack's .env) is recorded empty and the item makes no
    # attempt, so no feed event exists after all the checks above; otherwise it is the pin.
    weather=$(weather_probe "$sdir")
    case " $* " in
      *" OCUDOCKET_WEATHER_SOURCE= "*)
        if [ "$weather" = "1|||0|0" ]; then
          pass "$label: OCUDOCKET_WEATHER_SOURCE= is recorded empty (present, no value), WeatherSource() is empty and no feed event exists"
        else
          fail "$label: weather probe (record|source|WeatherSource()|events|not good) answered '$weather', not 1|||0|0"
        fi
        ;;
      *)
        if [ "$(printf '%s' "$weather" | cut -d'|' -f1-3)" = "1|https://weather-source.invalid|https://weather-source.invalid" ]; then
          pass "$label: the weather source is the pin https://weather-source.invalid"
        else
          fail "$label: weather probe (record|source|WeatherSource()|events|not good) answered '$weather'"
        fi
        ;;
    esac
    if [ "$reset" = 1 ]; then
      t1=$SECONDS
      if bash "$stack" restore --name "$name" > "$scratch/on-time-restore-$name.out" 2>&1 && wait_status "$surl" "$user" "$pw" 120; then
        pass "$label: ci/stack.sh restore exited 0 ($((SECONDS - t1)) s)"
        on_time_resets=$((on_time_resets + 1))
        on_time_checks "$label after a reset" "$name" "$sport" "$surl" "$want"
      else
        fail "$label: ci/stack.sh restore did not exit 0 or the instance did not answer after it: $(tail -n 4 "$scratch/on-time-restore-$name.out" | tr '\n' ' ')"
      fi
    fi

    bash "$stack" down --name "$name" >/dev/null 2>&1
    left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$name" 'index($1, n)' | wc -l | tr -d ' ')
    if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "$label: the stack is removed"; else fail "$label: the stack is still there ($left projects)"; fi
  }

  on_time_t0=$SECONDS
  on_time_resets=0
  on_time_stack "default date" "on$$a" 2026-12-11 1
  on_time_stack "Monday date" "on$$m" 2026-12-14 0 --env OCUDOCKET_AS_OF=2026-12-14 --env OCUDOCKET_WEATHER_SOURCE=
  if [ "$on_time_resets" -eq 1 ]; then pass "the default stack was reset once and checked again"; else fail "the default stack was reset and checked again $on_time_resets times, not once"; fi
  on_time_seconds=$((SECONDS - on_time_t0))
  echo "on_time_seconds=$on_time_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then printf '### On-time tier\n\n- on_time_seconds=%s\n' "$on_time_seconds" >> "$GITHUB_STEP_SUMMARY"; fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
