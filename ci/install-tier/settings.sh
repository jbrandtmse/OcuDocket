# --settings  runs only the fresh-install proof of the settings journey and the guide's route, on one stack that ci/stack.sh starts from the tree and the tier
#         always removes. The stack is a fresh install with steps 1 and 2a on (--env 'OCUDOCKET_STEPS=1 2a': the release's
#         release/steps holds step 0 only and stays as it is) at the default as-of date (2026-12-11). Nothing that sends a command or
#         changes the step list runs on it before the two settings specs: only the install's own recompute has built the cubes, so the
#         minimum days are 21. It checks that ci/stack.sh up exits 0 (with its seconds); that GET /v1/status as sam answers 200 with asOf
#         2026-12-11; and that, one after the other on that one install, web/browser/shippable-stock.spec.ts (the eighth tile at 21
#         days, which changes nothing) and web/browser/settings.spec.ts (the journey "Sam returns to 21 days" in light and dark, which
#         ends at 21 days) run in Chromium (OCD_SCREEN_STACK names the stack), each passing only on exit code 0, with the spec named in
#         the output and no skipped test. Epic 19's specs then run on the same stack, each with the same pass rule and with
#         OCD_SCREEN_RESET_DIR naming the stack's folder (its reset.sh): the guide route's two specs, from a fresh list and from a used
#         list (each restores the stack at its start and its end, and passes only when it prints its guide_route_<clean|used>_seconds=
#         line, which the tier echoes and appends to $GITHUB_STEP_SUMMARY), the size-aware Approve bound of the guide route
#         (guide-route-bound.spec.ts, which needs no stack and runs here), then web/browser/guide-part1.spec.ts (it starts with a
#         restore), web/browser/guide-part1-nothing-open.spec.ts (it ends with a restore), the route across a reset with the page open
#         (guide-route-reset.spec.ts), what a reset leaves in the product (guide-route-restore.spec.ts) and, last, because it cuts the
#         stack's network, guide-route-cut.spec.ts. The password is masked in the output. The stack is then removed and its removal
#         checked. A second stack with the demo setting on and steps 1 and 2a (--env OCUDOCKET_DEMO=1) then runs
#         web/browser/guide-route-demo.spec.ts with OCD_SCREEN_DEMO=1 and the shared account `demo`, whose password is read from the
#         stack's sign-in.json and masked; it is removed and its removal checked too.
#         A third stack follows it (DW-588), a fresh install with steps 1, 2a and soft-goods on (--env 'OCUDOCKET_STEPS=1 2a soft-goods')
#         at the same default as-of date and minimum days of 21: it checks that ci/stack.sh up exits 0 and that GET /v1/status answers 200
#         with asOf 2026-12-11, runs web/browser/soft-goods.spec.ts on it with the same pass rule (it cannot share the first stack: the
#         settings journey there expects five rows), and removes the stack and checks its removal. It prints soft_goods_seconds= (the
#         third stack's install, its spec and its removal).
#         It prints settings_seconds= (all three stacks) and appends it and soft_goods_seconds= to $GITHUB_STEP_SUMMARY when that is set.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  settings_names=""
  sg_name="sg$$"
  settings_cleanup() {
    local name
    for name in $settings_names; do
      bash "$stack" down --name "$name" >/dev/null 2>&1
    done
  }
  trap 'settings_cleanup; cleanup' EXIT
  user=sam
  pw=ocudocket
  checkout_root="$(cd "$(dirname "$0")/.." && pwd)"
  checkout_web="$checkout_root/web"
  [ -x "$checkout_web/node_modules/.bin/playwright" ] || { echo "install-tier: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium" >&2; exit 2; }

  # settings_spec <spec file> <label> <port> <name> [duration key]: one browser spec on the stack; it passes only on exit 0 with the spec
  # named and no skipped test, and, when a duration key is given, with its <key>= line printed (the line is echoed, and kept in
  # durations for the step summary, under the tier's heading). The account is $user and $pw unless spec_user and spec_pw name another;
  # the password is put out of the output by a literal replace.
  durations=""
  settings_spec() {
    local spec=$1 label=$2 sport=$3 name=$4 duration=${5:-} base out line suser=${spec_user:-$user} spw=${spec_pw:-$pw}
    base=$(basename "$spec")
    out="$scratch/${base%.spec.ts}-spec.out"
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$name" OCD_SCREEN_URL="http://127.0.0.1:$sport/ocudocket/" OCD_SCREEN_USER="$suser" OCD_SCREEN_PASSWORD="$spw" OCD_SCREEN_RESET_DIR="$sdir" node_modules/.bin/playwright test "$spec") > "$out.raw" 2>&1; then
      spec_rc=0
    else
      spec_rc=1
    fi
    P="$spw" python3 -I -c 'import os, sys; p = os.environ["P"]; t = sys.stdin.read(); sys.stdout.write(t.replace(p, "(password)") if p else t)' < "$out.raw" > "$out"
    line=""
    if [ -n "$duration" ]; then line=$(grep -m 1 "^${duration}=" "$out"); fi
    if [ "$spec_rc" -eq 0 ] && grep -q "${base//./\\.}" "$out" && ! grep -qi 'skipped' "$out" && { [ -z "$duration" ] || [ -n "$line" ]; }; then
      pass "$base ran and passed on the fresh install: $label"
      if [ -n "$line" ]; then
        echo "$line"
        durations="$durations- $line"$'\n'
      fi
    else
      fail "$base did not run, was skipped or failed${duration:+, or printed no $duration= line}"
      tail -n 30 "$out"
    fi
  }

  settings_t0=$SECONDS
  name="set$$"
  settings_names="$name"
  t0=$SECONDS
  up_out=$(bash "$stack" up --name "$name" --from "$tree" --env 'OCUDOCKET_STEPS=1 2a' 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$surl" ]; then
    pass "a fresh install with steps 1 and 2a on is up ($((SECONDS - t0)) s)"
    code=$(http "$scratch/settings-status.json" -u "$user:$pw" "$surl/v1/status")
    if [ "$code" = 200 ] && [ "$(json "$scratch/settings-status.json" 'j["asOf"]')" = 2026-12-11 ]; then
      pass "GET /v1/status as $user answers 200 with asOf 2026-12-11"
    else
      fail "GET /v1/status answered $code with asOf $(json "$scratch/settings-status.json" 'j["asOf"]'), not 2026-12-11"
    fi
    settings_spec browser/shippable-stock.spec.ts "the eighth tile reads the 21-day figure and no cell of the grid is empty" "$sport" "$name"
    settings_spec browser/settings.spec.ts "21 to 14 and back to 21 in light and dark, with the notices, the tile's mark and the log entries" "$sport" "$name"
    settings_spec browser/guide-route-clean.spec.ts "the guide's whole route from a fresh list, and with the guide hidden" "$sport" "$name" guide_route_clean_seconds
    settings_spec browser/guide-route-used.spec.ts "the guide's whole route from a used list, and with the guide hidden" "$sport" "$name" guide_route_used_seconds
    settings_spec browser/guide-route-bound.spec.ts "the size-aware Approve bound of the guide route (needs no stack)" "$sport" "$name"
    settings_spec browser/guide-part1.spec.ts "Part 1 of the guide on the real decisions and strip" "$sport" "$name"
    settings_spec browser/guide-part1-nothing-open.spec.ts "Part 1 with nothing open, to the finish, and across a restore with the page open" "$sport" "$name"
    settings_spec browser/guide-route-reset.spec.ts "the guide's route across a reset with the page open, at step 2 and after the Approve, and under another session's Approve" "$sport" "$name"
    settings_spec browser/guide-route-restore.spec.ts "what a reset leaves in the product: the settled decision, the confirmed job, the failed warning and the Approve in flight" "$sport" "$name"
    settings_spec browser/guide-route-cut.spec.ts "the home view across a failed weather attempt with the network cut" "$sport" "$name"
    bash "$stack" down --name "$name" >/dev/null 2>&1
    left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$name" 'index($1, n)' | wc -l | tr -d ' ')
    if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "the stack is removed"; else fail "the stack is still there ($left projects)"; fi
  else
    fail "ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    bash "$stack" down --name "$name" >/dev/null 2>&1
  fi

  # The second stack: the demo setting on, steps 1 and 2a on. The demo route spec signs in only by "Enter the demo", as the shared
  # account whose password sign-in.json serves; the password is read here and never printed.
  demo_name="setdemo$$"
  settings_names="$settings_names $demo_name"
  t0=$SECONDS
  demo_out=$(bash "$stack" up --name "$demo_name" --from "$tree" --env OCUDOCKET_DEMO=1 --env 'OCUDOCKET_STEPS=1 2a' 2>&1)
  demo_rc=$?
  sdir=$(stack_field "$demo_out" dir)
  sport=$(stack_field "$demo_out" port)
  if [ "$demo_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ]; then
    pass "a fresh install with the demo setting and steps 1 and 2a on is up ($((SECONDS - t0)) s)"
    demo_pw=$(curl -s -m 20 "http://127.0.0.1:$sport/ocudocket/sign-in.json" | python3 -I -c 'import json, sys
try:
    j = json.load(sys.stdin)
    print(j["password"] if j.get("demo") is True and j.get("name") == "demo" and isinstance(j.get("password"), str) else "")
except Exception:
    print("")')
    if [ -n "$demo_pw" ]; then
      spec_user=demo spec_pw="$demo_pw" OCD_SCREEN_DEMO=1 settings_spec browser/guide-route-demo.spec.ts "the guide's route on the demo setting, and across a reset with the page open" "$sport" "$demo_name"
    else
      fail "sign-in.json of the demo stack is not the demo form with a password"
    fi
    bash "$stack" down --name "$demo_name" >/dev/null 2>&1
    left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$demo_name" 'index($1, n)' | wc -l | tr -d ' ')
    if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "the demo stack is removed"; else fail "the demo stack is still there ($left projects)"; fi
  else
    fail "ci/stack.sh up with the demo setting exited $demo_rc: $(printf '%s\n' "$demo_out" | tail -n 8)"
    bash "$stack" down --name "$demo_name" >/dev/null 2>&1
  fi

  # The soft goods spec needs its own fresh install, with the step soft-goods on besides 1 and 2a (DW-588).
  sg_t0=$SECONDS
  settings_names="$settings_names $sg_name"
  up_out=$(bash "$stack" up --name "$sg_name" --from "$tree" --env 'OCUDOCKET_STEPS=1 2a soft-goods' 2>&1)
  up_rc=$?
  sgdir=$(stack_field "$up_out" dir)
  sgport=$(stack_field "$up_out" port)
  sgurl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -d "$sgdir" ] && [ -n "$sgport" ] && [ -n "$sgurl" ]; then
    pass "a fresh install with steps 1, 2a and soft-goods on is up ($((SECONDS - sg_t0)) s)"
    code=$(http "$scratch/settings-sg-status.json" -u "$user:$pw" "$sgurl/v1/status")
    if [ "$code" = 200 ] && [ "$(json "$scratch/settings-sg-status.json" 'j["asOf"]')" = 2026-12-11 ]; then
      pass "GET /v1/status as $user answers 200 with asOf 2026-12-11 (soft goods on)"
    else
      fail "GET /v1/status (soft goods on) answered $code with asOf $(json "$scratch/settings-sg-status.json" 'j["asOf"]'), not 2026-12-11"
    fi
    settings_spec browser/soft-goods.spec.ts "the storm warning's soft goods figure with the step on and then off" "$sgport" "$sg_name"
    bash "$stack" down --name "$sg_name" >/dev/null 2>&1
    left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$sg_name" 'index($1, n)' | wc -l | tr -d ' ')
    if [ "$left" = 0 ] && [ ! -e "$sgdir" ]; then pass "the soft goods stack is removed"; else fail "the soft goods stack is still there ($left projects)"; fi
  else
    fail "ci/stack.sh up (soft goods on) exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    bash "$stack" down --name "$sg_name" >/dev/null 2>&1
  fi
  soft_goods_seconds=$((SECONDS - sg_t0))
  echo "soft_goods_seconds=$soft_goods_seconds"
  settings_seconds=$((SECONDS - settings_t0))
  echo "settings_seconds=$settings_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then printf '### Settings tier\n\n- settings_seconds=%s\n- soft_goods_seconds=%s\n%s' "$settings_seconds" "$soft_goods_seconds" "$durations" >> "$GITHUB_STEP_SUMMARY"; fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
