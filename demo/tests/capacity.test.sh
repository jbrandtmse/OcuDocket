#!/usr/bin/env bash
# The demo's capacity and license on a real instance (Story 18.8), one part for each call:
#
#   bash demo/tests/capacity.test.sh render|visitors|sessions|abandon|hostcheck|busy
#
# Each part starts its own throwaway stack of ci/stack.sh with the demo setting and step 1 on (--env OCUDOCKET_DEMO=1 --env
# OCUDOCKET_STEPS=1), the demo overlay with the stand-in weather source, and removes it at the end (render: demo188r, visitors:
# demo188v, sessions: demo188s, abandon: demo188a, hostcheck: demo188h, busy: demo188b). It copies demo/units.sh and demo/session.sh
# into the stack's own demo/ folder and runs them there, so that nothing reads another instance. Pins:
#   render     demo/tests/browser/dashboard.spec.mjs in Chromium (the "Dashboards" entry through the proxy: no sign-in form, seven titles,
#              seven charts equal to the tiles, every request 2xx or 304 and none from the proxy), the kinds of request it saw
#              (RESULT render lines), and demo/check-exposure.sh --more demo/release-paths.txt;
#   visitors   demo/capacity-test.py visitors (exit 0), then basic, with the RESULT lines;
#   sessions   demo/capacity-test.py sessions --counts 10,30 --hold-max 300 --skip-abandon (DW-251), with the RESULT lines;
#   abandon    demo/capacity-test.py sessions --only-abandon --hold-max 480;
#   hostcheck  DW-97: with 10 dashboard sessions open, one host check with nothing due, one outside check, and one host check that
#              starts the stopped instance, each with the units and holders before and after and whether the sessions' viewers still
#              open, and the units and holders at their peak while the last one runs (sampled every 2 s); the RESULT lines record them;
#   busy       demo/capacity-test.py busy with demo/units.sh hold --fill 90 (the platform's own answer on each viewer path).
# Needs Docker with Compose, the instance's image, curl, python3, node, and for render web/node_modules (npm ci --ignore-scripts in
# web/) with Chromium for Playwright. Prints one PASS or FAIL line per case, and the RESULT lines for the addendum.
set -u

part=${1:-}
case $part in
  render) name=demo188r ;;
  visitors) name=demo188v ;;
  sessions) name=demo188s ;;
  abandon) name=demo188a ;;
  hostcheck) name=demo188h ;;
  busy) name=demo188b ;;
  *)
    echo "usage: bash demo/tests/capacity.test.sh render|visitors|sessions|abandon|hostcheck|busy" >&2
    exit 2
    ;;
esac

root=$(cd "$(dirname "$0")/../.." && pwd)
stack=$root/ci/stack.sh
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-capacity-stack.XXXXXX") || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
. "$root/demo/tests/overlay.sh"

sampler_pid=""
keep_pid=""
cleanup() {
  if [ -n "$sampler_pid" ]; then kill "$sampler_pid" 2>/dev/null; fi
  if [ -n "$keep_pid" ]; then kill "$keep_pid" 2>/dev/null; fi
  overlay_cleanup
  if [ -n "${tmp:-}" ] && [ -d "$tmp" ]; then rm -rf -- "$tmp"; fi
}
trap cleanup EXIT

for need in docker curl python3; do
  command -v "$need" >/dev/null 2>&1 || { echo "FAIL $need is not available"; exit 1; }
done
if [ "$part" = render ]; then
  command -v node >/dev/null 2>&1 || { echo "FAIL node is not available"; exit 1; }
  [ -x "$root/web/node_modules/.bin/playwright" ] || { echo "FAIL web/node_modules is not installed: run npm ci --ignore-scripts in web/"; exit 1; }
fi

overlay_prepare
overlay_up --env OCUDOCKET_DEMO=1 --env OCUDOCKET_STEPS=1 --env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast || exit 1
overlay_configure || exit 1
overlay_start || exit 1
if wait_proxy 90; then pass "the proxy answers"; else fail "the proxy does not answer ($proxy_code)"; exit 1; fi

# ready: a token sign-in through the proxy whose token answers the status call ten times in a row, two seconds apart. The instance
# is healthy before its sign-in is steady, and a measurement that starts earlier measures the start.
json() { python3 -I -c 'import json,sys; j=json.loads(sys.argv[1]); print(j.get(sys.argv[2], ""))' "$1" "$2" 2>/dev/null; }
ready() {
  local tries=0 user pw tok n ok answer
  open_gate
  while [ "$tries" -lt 8 ]; do
    form=$(curl -sk -m 20 -H "Cookie: $cookie_hdr" "$base/ocudocket/sign-in.json")
    user=$(json "$form" name)
    pw=$(json "$form" password)
    tok=""
    if [ -n "$user" ] && [ -n "$pw" ]; then
      # the body goes on standard input, so the password is on no command line
      answer=$(printf '{"user":"%s","password":"%s"}' "$user" "$pw" | curl -sk -m 20 -X POST -H "Cookie: $cookie_hdr" -H "Origin: $base" \
        -H 'Content-Type: application/json' --data-binary @- "$base/ocudocket/api/login")
      tok=$(json "$answer" access_token)
    fi
    pw=""
    ok=0
    if [ -n "$tok" ]; then
      n=0
      while [ "$n" -lt 10 ]; do
        [ "$(curl -sk -m 20 -o /dev/null -w '%{http_code}' -H "Cookie: $cookie_hdr" -H "Authorization: Bearer $tok" "$base/ocudocket/api/v1/status")" = 200 ] || break
        n=$((n + 1))
        sleep 2
      done
      [ "$n" = 10 ] && ok=1
      curl -sk -m 20 -o /dev/null -X POST -H "Cookie: $cookie_hdr" -H "Origin: $base" -H "Authorization: Bearer $tok" "$base/ocudocket/api/logout"
    fi
    tok=""
    [ "$ok" = 1 ] && return 0
    tries=$((tries + 1))
    sleep 10
  done
  return 1
}
if ready; then pass "a token from the sign-in answers the status call ten times in a row through the proxy"; else fail "the instance's sign-in is not steady"; exit 1; fi
mkdir -p "$dir/demo"
cp "$root/demo/units.sh" "$root/demo/session.sh" "$dir/demo/"

# tool <capacity-test.py arguments>: runs the capacity test from the stack's folder, its units sample read there.
tool() {
  (cd "$dir" && DEMO_GATE_PASSWORD="$gate_password" DEMO_CAPACITY_SAMPLE="bash demo/units.sh" DEMO_CAPACITY_HOLD="bash demo/units.sh hold --fill 90" \
    python3 -I "$root/demo/capacity-test.py" --insecure "$base" "$@" 2>&1 </dev/null)
}
# show <text>: the RESULT, PASS and FAIL lines of a tool run, as they are (they hold no secret).
show() { printf '%s\n' "$1" | grep -E '^(RESULT|PASS|FAIL|failed=)'; }
# sample: the units.sh lines of the stack now.
sample() { (cd "$dir" && bash demo/units.sh 2>/dev/null </dev/null); }
units_of() { printf '%s\n' "$1" | sed -n 's/^UNITS consumed=\([0-9]*\) .*/\1/p'; }
holders_of() { printf '%s\n' "$1" | sed -n 's/^HOLDER \([^ ]*\) lu=\([0-9]*\) .*/\1=\2/p' | grep -v '=0$' | tr '\n' ',' | sed 's/,$//'; }
run_tool() { # <label> <arguments>: runs the tool, shows its lines, and PASS or FAIL by its exit code
  local label=$1 out rc
  shift
  out=$(tool "$@")
  rc=$?
  show "$out"
  if [ "$rc" -eq 0 ]; then pass "$label: exit 0"; else fail "$label: exit $rc"; fi
  tool_out=$out
}

case $part in
render)
  browser=$tmp/browser
  mkdir -p "$browser"
  cp "$root/demo/tests/browser/dashboard.spec.mjs" "$root/demo/tests/browser/playwright.config.mjs" "$browser/"
  ln -s "$root/web/node_modules" "$browser/node_modules"
  cap=$(awk -v h="handle @broker {" 'index($0, h) { f = 1 } f && /max_size/ { sub(/KiB/, "", $2); print $2; exit }' "$root/demo/caddy/Caddyfile")
  if (cd "$browser" && OCD_DEMO_SPEC=dashboard.spec.mjs OCD_DEMO_PROXY_URL="$base" DEMO_GATE_PASSWORD="$gate_password" OCD_DEMO_OUTCOME="$tmp/outcome.txt" \
    OCD_DEMO_BODIES="$tmp/bodies.txt" OCD_DEMO_CAP_BYTES="$((${cap:-0} * 1024))" \
    ./node_modules/.bin/playwright test -c playwright.config.mjs >"$tmp/dashboard.out" 2>&1 </dev/null) && grep -qE '^ +1 passed' "$tmp/dashboard.out" && ! grep -qE '^ +[0-9]+ (skipped|flaky|failed)' "$tmp/dashboard.out"; then
    pass "the dashboard spec passes in Chromium through the proxy: $(grep -E '^ +[0-9]+ passed' "$tmp/dashboard.out" | tr -s ' ')"
  else
    fail "the dashboard spec failed: $(grep -viF -f <(printf '%s\n' "$gate_password") "$tmp/dashboard.out" | tail -n 30 | tr '\n' ' ' | cut -c1-2500)"
  fi
  if [ -s "$tmp/outcome.txt" ]; then
    echo "RESULT render requests=$(awk '{ n += $NF } END { print n + 0 }' "$tmp/outcome.txt") kinds=$(wc -l < "$tmp/outcome.txt" | tr -d ' ')"
    sed 's/^/RESULT render-kind /' "$tmp/outcome.txt"
  else
    fail "the dashboard spec wrote no request list"
  fi
  # DW-395: the largest body the viewer posts to the broker is a quarter of the proxy's cap or less.
  posts=""
  biggest=""
  [ -r "$tmp/bodies.txt" ] && read -r posts biggest < "$tmp/bodies.txt"
  echo "RESULT render-body broker_posts=${posts:-none} largest_body_bytes=${biggest:-none} proxy_cap_bytes=$((${cap:-0} * 1024))"
  if [ -n "${cap:-}" ] && [ "${posts:-0}" -ge 1 ] && [ "${biggest:-0}" -gt 0 ] && [ $((${biggest:-0} * 4)) -le $((${cap:-0} * 1024)) ]; then pass "the dashboard's largest broker body (${biggest} bytes, ${posts} posts) is at most a quarter of the proxy's cap (${cap} KiB)"; else fail "broker bodies: ${posts:-none} posts, largest ${biggest:-none} bytes, cap ${cap:-none} KiB"; fi
  if DEMO_GATE_PASSWORD="$gate_password" bash "$root/demo/check-exposure.sh" --insecure --more "$root/demo/release-paths.txt" "$base" > "$tmp/exposure.out" 2>&1; then
    pass "check-exposure.sh --more demo/release-paths.txt passes against the real instance ($(grep -c '^PASS' "$tmp/exposure.out") probes)"
  else
    fail "check-exposure.sh failed: $(grep '^FAIL' "$tmp/exposure.out" | head -n 4 | tr '\n' ' ')"
  fi
  ;;
visitors)
  run_tool "capacity-test.py visitors" visitors
  for check in gate visitors memory eleventh; do
    if printf '%s\n' "$tool_out" | grep -q "^PASS $check "; then pass "$check passed"; else fail "$check did not pass"; fi
  done
  run_tool "capacity-test.py basic" basic
  ;;
sessions)
  run_tool "capacity-test.py sessions" sessions --counts 10,30 --hold-max 300 --skip-abandon
  ;;
abandon)
  run_tool "capacity-test.py sessions --only-abandon" sessions --counts 1 --hold-max 480 --only-abandon
  ;;
hostcheck)
  (cd "$dir" && DEMO_GATE_PASSWORD="$gate_password" DEMO_CAPACITY_SAMPLE="bash demo/units.sh" python3 -I "$root/demo/capacity-test.py" --insecure "$base" \
    sessions --counts 10 --hold-max 0 --skip-abandon --keep 240 > "$tmp/keep.out" 2>&1 </dev/null) &
  keep_pid=$!
  waited=0
  while [ "$waited" -lt 120 ] && ! grep -q '^RESULT sessions count=10' "$tmp/keep.out" 2>/dev/null; do
    sleep 1
    waited=$((waited + 1))
  done
  if grep -q '^RESULT sessions count=10' "$tmp/keep.out"; then pass "10 dashboard sessions are open"; else fail "the 10 sessions did not open: $(tail -n 3 "$tmp/keep.out")"; fi
  grep -E '^RESULT sessions ' "$tmp/keep.out"
  last_keep() { grep '^RESULT keep ' "$tmp/keep.out" | tail -n 1 | sed 's/^RESULT keep //'; }
  wait_keep() { # wait for a keep line newer than the one now
    local n w=0
    n=$(grep -c '^RESULT keep ' "$tmp/keep.out")
    while [ "$w" -lt 30 ] && [ "$(grep -c '^RESULT keep ' "$tmp/keep.out")" -le "$n" ]; do
      sleep 1
      w=$((w + 1))
    done
  }
  step() { # <name> <command...>: samples before and after, runs the command, then the keep line after it
    local label=$1 b a rc kb
    shift
    b=$(sample)
    wait_keep
    kb=$(last_keep)
    "$@" >"$tmp/step.out" 2>&1 </dev/null
    rc=$?
    a=$(sample)
    wait_keep
    echo "RESULT hostcheck step=$label rc=$rc units_before=$(units_of "$b") units_after=$(units_of "$a") holders_before=$(holders_of "$b") holders_after=$(holders_of "$a") keep_before=[$kb] keep_after=[$(last_keep)]"
    step_rc=$rc
  }
  step host-check-not-due bash -c "cd '$dir' && bash demo/host-check.sh"
  if [ "$step_rc" -eq 0 ]; then pass "the host check ran with nothing due and exited 0"; else fail "the host check exited $step_rc: $(tail -n 3 "$tmp/step.out")"; fi
  grep -E ' (not-due|restore|install|starting) ' "$tmp/step.out" | sed 's/^/RESULT hostcheck-line /' | cut -c1-200
  DEMO_GATE_PASSWORD="$gate_password" step outside-check python3 -I "$root/demo/outside-check.py" --insecure --no-superset "$base"
  grep -E '^(PASS|SKIP|ALERT) |^alerts=' "$tmp/step.out" | sed 's/^/RESULT outside-line /' | cut -c1-200
  # the stopped instance is started by the host check; the units and holders are sampled every 2 s while that run goes on
  (cd "$dir" && docker compose stop iris >/dev/null 2>&1 </dev/null)
  : > "$tmp/peak.txt"
  (
    while [ ! -e "$tmp/peak-stop" ]; do
      s=$(sample)
      if [ -n "$s" ]; then printf '%s %s\n' "$(units_of "$s")" "$(holders_of "$s")" >> "$tmp/peak.txt"; fi
      sleep 2
    done
  ) &
  sampler_pid=$!
  (cd "$dir" && bash demo/host-check.sh >"$tmp/start.out" 2>&1 </dev/null)
  start_rc=$?
  waited=0
  while [ "$waited" -lt 240 ] && ! grep -q ' post-check ' "$dir/demo/log/host-check.log" 2>/dev/null; do
    (cd "$dir" && bash demo/host-check.sh >>"$tmp/start.out" 2>&1 </dev/null)
    waited=$((waited + 30))
  done
  : > "$tmp/peak-stop"
  wait "$sampler_pid"
  if [ "$start_rc" -eq 0 ]; then pass "the host check started the stopped instance and exited 0"; else fail "the host check exited $start_rc"; fi
  peak=$(awk '$1 ~ /^[0-9]+$/ && $1 > m { m = $1; h = $2 } END { print m + 0, h }' "$tmp/peak.txt")
  echo "RESULT hostcheck step=start-and-post-check units_peak=${peak%% *} holders_at_peak=${peak#* } samples=$(wc -l < "$tmp/peak.txt" | tr -d ' ')"
  grep -E ' (start|started|post-check|alert) ' "$tmp/start.out" | sed 's/^/RESULT hostcheck-line /' | cut -c1-200
  wait "$keep_pid" 2>/dev/null
  grep -E '^RESULT keep ' "$tmp/keep.out" | tail -n 3
  ;;
busy)
  run_tool "capacity-test.py busy" busy
  for check in gate busy screen-when-full; do
    if printf '%s\n' "$tool_out" | grep -q "^PASS $check "; then pass "$check passed"; else fail "$check did not pass"; fi
  done
  ;;
esac

overlay_teardown

[ "$fails" -eq 0 ]
