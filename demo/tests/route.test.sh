#!/usr/bin/env bash
# The juror's route and the outside job's figures on real stacks (Story 18.9), each part on a throwaway stack that ci/stack.sh starts
# and this script removes. One part a call; each part ends with the teardown (no container, volume or network of its project left).
#
#   bash demo/tests/route.test.sh route      the stack demo189r
#   bash demo/tests/route.test.sh presses    the stack demo189p
#   bash demo/tests/route.test.sh nws        the stack demo189w
#   bash demo/tests/route.test.sh timing     the stack demo189t
#
# route: the demo setting on, steps 1 and 2a, the restore 1 minute after the last change (10 on the demo), and the stand-in weather
#   source. A loop in the background of this script acts as cron: `bash demo/host-check.sh` of the stack's folder every 10 s, from another
#   folder with only PATH and HOME set. demo/tests/browser/route.spec.mjs runs the route: the gate, "Enter the demo", stop buying, Approve and
#   Agree, the log's newest entry, and the reset with the tab open (the short page for a reload, the tab back and signed in, banner 2
#   once, "10 minutes after a change", the rows equal the expected count). One ROUTE line prints the seconds from the press to the first short page and from
#   there to the tab's return. Then the loop ends and demo/outside-check.py --insecure --no-superset exits 0 with PASS task-checks (4 task
#   checks), PASS decisions (2 expected) and PASS reading, and prints nothing of the gate password, the cookie or the shared password.
# presses: the same stack; demo/tests/browser/race.spec.mjs (two browsers agree together on stop-buying: one applied, one refused, one log
#   entry), then ./reset.sh, then demo/presses.py --insecure with DEMO_PRESSES_ROWS="bash demo/press-rows.sh" in the stack's folder (6
#   presses at once: each answer applied, failed or refused, at most one 200 for each decision, the log, the list, the changes-stopped flag
#   and the rows of the purchase order lines all as the tool checks them), then ./reset.sh and the outside check exits 0. One RESULT line
#   prints the tool's own.
# nws: the gateway runs the National Weather Service rule (DEMO_WEATHER_SERVICE=nws) against the stand-in's second site, which answers
#   the feed's three paths with the repository's recorded samples; the instance's source is the gateway's bare address and step 1 is on.
#   Within 240 s the humidity task check shows a live reading from the weather source whose dataTime is later than the status call's
#   capturedAt (so the install's own reading is not the one seen); the outside check exits 0 with PASS reading; and the gateway's log holds
#   only the feed's three path kinds, each answered 200, from the User-Agent "OcuDocket (weather feed)".
# timing: bash demo/executor-timing.sh in the stack's folder prints TIMING applied=<s> putback=<s> and PASS executor-timing, then ./reset.sh
#   puts the stack back. One TIMING line prints the helper's own.
# Needs Docker with Compose, the instance's image, curl, python3, node and, for route and presses, web/node_modules (npm ci
# --ignore-scripts in web/) with Chromium for Playwright. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
stack=$root/ci/stack.sh
part=${1:-}
case $part in
  route) name=demo189r ;;
  presses) name=demo189p ;;
  nws) name=demo189w ;;
  timing) name=demo189t ;;
  *)
    echo "usage: bash demo/tests/route.test.sh route|presses|nws|timing" >&2
    exit 2
    ;;
esac
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-route.XXXXXX") || exit 1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
. "$root/demo/tests/overlay.sh"

hc_loop=""
cleanup() {
  : > "$tmp/hc.stop" 2>/dev/null
  if [ -n "$hc_loop" ]; then kill "$hc_loop" 2>/dev/null; fi
  overlay_cleanup
  if [ -n "${tmp:-}" ] && [ -d "$tmp" ]; then rm -rf -- "$tmp"; fi
}
trap cleanup EXIT

for need in docker curl python3 node; do
  command -v "$need" >/dev/null 2>&1 || { echo "FAIL $need is not available"; exit 1; }
done
case $part in
  route | presses) [ -x "$root/web/node_modules/.bin/playwright" ] || { echo "FAIL web/node_modules is not installed: run npm ci --ignore-scripts in web/"; exit 1; } ;;
esac

json() { python3 -I -c 'import json,sys; j=json.loads(sys.argv[1]); print(j.get(sys.argv[2], ""))' "$1" "$2" 2>/dev/null; }

# shared_login: signs in as the shared account through the proxy; sets tok. shared_logout signs it out.
shared_login() {
  local signin user pw login
  tok=""
  signin=$(curl -sk -m 20 -H "Cookie: $cookie_hdr" "$base/ocudocket/sign-in.json")
  user=$(json "$signin" name)
  pw=$(json "$signin" password)
  shared_pw=$pw
  login=$(curl -sk -m 20 -X POST -H "Cookie: $cookie_hdr" -H "Origin: $base" -H 'Content-Type: application/json' -d "{\"user\":\"$user\",\"password\":\"$pw\"}" "$base/ocudocket/api/login")
  tok=$(json "$login" access_token)
  pw=""
  login=""
}
shared_logout() {
  curl -sk -m 20 -o /dev/null -X POST -H "Cookie: $cookie_hdr" -H "Origin: $base" -H "Authorization: Bearer $tok" "$base/ocudocket/api/logout"
  tok=""
}
# api_get <path under /ocudocket/api/v1>: the answer's body, read with a token of its own.
api_get() {
  shared_login
  curl -sk -m 30 -H "Cookie: $cookie_hdr" -H "Authorization: Bearer $tok" "$base/ocudocket/api/v1$1"
  shared_logout
}
# due_is_null: whether the status call says nothing is due.
due_is_null() { api_get /status | python3 -I -c 'import json,sys; sys.exit(0 if json.load(sys.stdin)["data"]["startsFreshAt"] is None else 1)' 2>/dev/null; }
wait_nothing_due() {
  local t=$SECONDS
  while [ $((SECONDS - t)) -lt "$1" ]; do
    due_is_null && return 0
    sleep 3
  done
  return 1
}

# start_stack <ci/stack.sh up arguments>: the overlay on a new stack, the proxy answering and the gate open.
start_stack() {
  overlay_prepare
  overlay_up "$@" || exit 1
  overlay_configure || exit 1
  printf 'DEMO_MIN_FREE_MB=1\n' >> "$dir/demo/.env"
  if [ "$overlay_weather" = nws ]; then overlay_nws_fixtures; fi
  overlay_start || exit 1
  if wait_proxy 60; then pass "the proxy answers"; else fail "the proxy does not answer ($proxy_code)"; exit 1; fi
  open_gate
  if [ -n "$cookie_hdr" ]; then pass "the gate password opens the gate"; else fail "no gate cookie"; exit 1; fi
  # the shared password, read here in this shell (api_get runs in a subshell) so that no_secret searches for it
  shared_pw=$(json "$(curl -sk -m 20 -H "Cookie: $cookie_hdr" "$base/ocudocket/sign-in.json")" password)
  if [ -n "$shared_pw" ]; then pass "sign-in.json gives the shared password, which no output may hold"; else fail "sign-in.json gave no shared password"; exit 1; fi
}

# hc_once: one host-check run, as cron runs it, then waits until the proxy serves the signal it wrote.
hc_once() {
  (cd / && env -i PATH="$PATH" HOME="$HOME" bash "$dir/demo/host-check.sh") >> "$tmp/hc.all" 2>&1 </dev/null
  local want served n=0
  want=$(json "$(cat "$dir/demo/state/outside.json" 2>/dev/null)" written)
  while [ -n "$want" ] && [ "$n" -lt 30 ]; do
    served=$(json "$(curl -sk -m 2 -H "Cookie: $cookie_hdr" "$base/_demo/outside.json")" written)
    [ "$served" = "$want" ] && return 0
    sleep 1
    n=$((n + 1))
  done
  return 1
}
hc_loop_start() {
  (
    while [ ! -e "$tmp/hc.stop" ]; do
      (cd / && env -i PATH="$PATH" HOME="$HOME" bash "$dir/demo/host-check.sh") >> "$tmp/hc.all" 2>&1 </dev/null
      sleep 10
    done
  ) &
  hc_loop=$!
}
hc_loop_stop() {
  : > "$tmp/hc.stop"
  if [ -n "$hc_loop" ]; then wait "$hc_loop" 2>/dev/null; hc_loop=""; fi
}

# outside: the outside check against the proxy; sets oc_out and oc_rc, and keeps the output for the secret scan.
: > "$tmp/oc.all"
outside() {
  oc_out=$(DEMO_GATE_PASSWORD="$gate_password" DEMO_OUTSIDE_PAUSE=2 python3 -I "$root/demo/outside-check.py" --insecure --no-superset "$base" 2>"$tmp/oc.err")
  oc_rc=$?
  { printf '%s\n' "$oc_out"; cat "$tmp/oc.err"; } >> "$tmp/oc.all"
}
oc_line() { printf '%s\n' "$oc_out" | grep -E "^[A-Z]+ $1( |$)" | head -n 1; }

# the browser: a scratch copy of the specs, with node_modules linked to web/node_modules.
prepare_browser() {
  browser=$tmp/browser
  mkdir -p "$browser"
  cp "$root"/demo/tests/browser/*.spec.mjs "$root/demo/tests/browser/playwright.config.mjs" "$browser/"
  ln -s "$root/web/node_modules" "$browser/node_modules"
}
# run_spec <spec> <output file>
run_spec() {
  api_cap=$(awk -v h="handle @api {" 'index($0, h) { f = 1 } f && /max_size/ { sub(/KiB/, "", $2); print $2; exit }' "$root/demo/caddy/Caddyfile")
  (cd "$browser" && OCD_DEMO_SPEC="$1" OCD_DEMO_PROXY_URL="$base" DEMO_GATE_PASSWORD="$gate_password" OCD_DEMO_ROOT="$root" OCD_DEMO_TIMELINE="$tmp/route.txt" \
    OCD_DEMO_BODIES="$tmp/api-bodies.txt" OCD_DEMO_CAP_BYTES="$((${api_cap:-0} * 1024))" \
    ./node_modules/.bin/playwright test -c playwright.config.mjs >"$2" 2>&1 </dev/null)
}
# api_bodies <label>: DW-395: the largest body the spec's tabs posted to the API is a quarter of the proxy's cap or less.
api_bodies() {
  local posts="" biggest=""
  [ -r "$tmp/api-bodies.txt" ] && read -r posts biggest < "$tmp/api-bodies.txt"
  echo "RESULT $1-body api_posts=${posts:-none} largest_body_bytes=${biggest:-none} proxy_cap_bytes=$((${api_cap:-0} * 1024))"
  if [ -n "${api_cap:-}" ] && [ "${posts:-0}" -ge 1 ] && [ "${biggest:-0}" -gt 0 ] && [ $((${biggest:-0} * 4)) -le $((${api_cap:-0} * 1024)) ]; then pass "the largest API body of the $1 (${biggest} bytes, ${posts} posts) is at most a quarter of the proxy's cap (${api_cap} KiB)"; else fail "$1 API bodies: ${posts:-none} posts, largest ${biggest:-none} bytes, cap ${api_cap:-none} KiB"; fi
  : > "$tmp/api-bodies.txt"
}
# spec_green <output file>: both tests passed (the guide's test and the route's or the race's), none was skipped, and nothing failed or was flaky.
spec_green() { grep -qE '^ +2 passed' "$1" && ! grep -qE '^ +[0-9]+ skipped' "$1" && ! grep -qE '^ +[0-9]+ (failed|flaky)' "$1"; }
spec_text() { grep -vi "$gate_password" "$1" | tail -n 30 | tr '\n' ' ' | cut -c1-2000; }

# no_secret <files...>: nothing the check printed holds the gate password, the gate cookie or the shared password.
no_secret() {
  if ! grep -qF -e "$gate_password" -e "$gate_cookie" -e "${shared_pw:-zz-no-password}" "$@" 2>/dev/null; then pass "nothing the outside check or the host check printed holds the gate password, the gate cookie or the shared password"; else fail "a secret appears in an output"; fi
}

if [ "$part" = route ]; then
  start_stack --env OCUDOCKET_DEMO=1 --env OCUDOCKET_STEPS=1,2a --env OCUDOCKET_FRESH_AFTER=1 --env OCUDOCKET_FRESH_CAP=2 --env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast
  features=$(api_get /status | python3 -I -c 'import json,sys; print(" ".join(json.load(sys.stdin)["data"]["features"]))' 2>/dev/null)
  case " $features " in *" stop-buying "*" shipping-rule "* | *" shipping-rule "*" stop-buying "*) pass "the status call lists the two decision kinds with steps 1 and 2a on ($features)" ;; *) fail "the features are: $features"; exit 1 ;; esac
  if wait_nothing_due 60; then pass "nothing is due at the start"; else fail "something is due at the start"; exit 1; fi
  : > "$tmp/hc.all"
  prepare_browser
  hc_loop_start
  run_spec route.spec.mjs "$tmp/route.out"
  rc=$?
  if [ "$rc" -eq 0 ] && spec_green "$tmp/route.out"; then pass "the route spec passes: $(grep -E '^ +[0-9]+ passed' "$tmp/route.out" | tr -s ' ' | tr '\n' ',')"; else fail "the route spec failed: $(spec_text "$tmp/route.out")"; fi
  if [ -s "$tmp/route.txt" ]; then echo "ROUTE $(tr -d '\n' < "$tmp/route.txt")"; else fail "the route spec wrote no timeline"; fi
  api_bodies route
  hc_loop_stop
  if grep -q ' restore ' "$dir/demo/log/host-check.log" 2>/dev/null; then pass "the host check restored the list (its log holds a restore line)"; else fail "the host check log has no restore line"; fi
  wait_healthy 300 || fail "the instance is not healthy after the restore"
  if wait_nothing_due 120; then pass "nothing is due after the restore"; else fail "something is due after the restore"; fi
  if hc_once; then pass "one more host-check run, and the proxy serves the signal it wrote"; else fail "the proxy did not serve the new signal"; fi
  outside
  if [ "$oc_rc" -eq 0 ] && printf '%s\n' "$oc_out" | grep -qx 'alerts=0'; then pass "the outside check exits 0 with alerts=0 on a real stack"; else fail "the outside check: exit $oc_rc: $(printf '%s' "$oc_out" | tr '\n' '|' | cut -c1-600)"; fi
  if oc_line task-checks | grep -qE '^PASS task-checks 4 task checks, [0-9]+ rows$'; then pass "task-checks reads 4 task checks: $(oc_line task-checks | sed 's/^PASS //')"; else fail "task-checks: $(oc_line task-checks)"; fi
  if [ "$(oc_line decisions)" = "PASS decisions" ]; then pass "decisions: the 2 open decisions are what the expected files give"; else fail "decisions: $(oc_line decisions)"; fi
  if [ "$(oc_line reading)" = "PASS reading" ]; then pass "reading: the newest of the live reading, the restore and the capture is under 3,600 s old"; else fail "reading: $(oc_line reading)"; fi
  no_secret "$tmp/oc.all" "$tmp/hc.all" "$tmp/route.out" "$dir/demo/log/host-check.log" "$dir/demo/log/alerts.log" "$dir/demo/state/outside.json"
  # U-46: the secrets of the stack's two env files, searched for in the host-check log, the outputs above and every tracked file
  if python3 -I "$root/demo/secrets-scan.py" --env-file "$dir/.env" --env-file "$dir/demo/.env" --tracked "$dir/demo/log" "$tmp/oc.all" "$tmp/hc.all" "$tmp/route.out" >"$tmp/scan.out" 2>&1 </dev/null; then
    pass "secrets-scan.py finds no secret of the stack's env files in the logs, the outputs or any tracked file"
    echo "SCAN $(head -n 1 "$tmp/scan.out")"
  else
    fail "secrets-scan.py: $(head -n 3 "$tmp/scan.out" | tr '\n' '|')"
  fi
fi

if [ "$part" = presses ]; then
  start_stack --env OCUDOCKET_DEMO=1 --env OCUDOCKET_STEPS=1,2a --env OCUDOCKET_FRESH_AFTER=1 --env OCUDOCKET_FRESH_CAP=2 --env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast
  if wait_nothing_due 60; then pass "nothing is due at the start"; else fail "something is due at the start"; exit 1; fi
  : > "$tmp/hc.all"
  prepare_browser
  run_spec race.spec.mjs "$tmp/race.out"
  rc=$?
  if [ "$rc" -eq 0 ] && spec_green "$tmp/race.out"; then pass "the race spec passes: $(grep -E '^ +[0-9]+ passed' "$tmp/race.out" | tr -s ' ' | tr '\n' ',')"; else fail "the race spec failed: $(spec_text "$tmp/race.out")"; fi
  api_bodies race
  if (cd "$dir" && ./reset.sh >"$tmp/reset1.out" 2>&1 </dev/null); then pass "./reset.sh puts the stack back after the race"; else fail "./reset.sh failed: $(tail -n 3 "$tmp/reset1.out")"; fi
  wait_healthy 300 || fail "the instance is not healthy after the reset"
  if wait_nothing_due 120; then pass "nothing is due after the reset"; else fail "something is due after the reset"; exit 1; fi
  DEMO_GATE_PASSWORD="$gate_password" DEMO_PRESSES_ROWS="bash $dir/demo/press-rows.sh" python3 -I "$root/demo/presses.py" --insecure "$base" > "$tmp/presses.out" 2> "$tmp/presses.err" </dev/null
  rc=$?
  if [ "$rc" -eq 0 ] && grep -qx 'failed=0' "$tmp/presses.out"; then pass "presses.py: $(grep -c '^PASS' "$tmp/presses.out") checks pass (outcomes, log, list, stopped and rows among them)"; else fail "presses.py exited $rc: $(grep -v '^PASS' "$tmp/presses.out" | tr '\n' '|' | cut -c1-600) $(head -c 300 "$tmp/presses.err")"; fi
  for c in outcomes log list stopped rows; do
    if grep -qE "^PASS $c( |$)" "$tmp/presses.out"; then pass "presses.py: $c passes"; else fail "presses.py: $c: $(grep -E "^[A-Z]+ $c( |$)" "$tmp/presses.out")"; fi
  done
  if grep -qE '^RESULT presses count=6 ' "$tmp/presses.out"; then echo "$(grep '^RESULT presses' "$tmp/presses.out")"; else fail "presses.py printed no RESULT line"; fi
  if (cd "$dir" && ./reset.sh >"$tmp/reset2.out" 2>&1 </dev/null); then pass "./reset.sh puts the stack back after the presses"; else fail "./reset.sh failed: $(tail -n 3 "$tmp/reset2.out")"; fi
  wait_healthy 300 || fail "the instance is not healthy after the second reset"
  if wait_nothing_due 120; then pass "nothing is due after the second reset"; else fail "something is due after the second reset"; fi
  if hc_once; then pass "one host-check run, and the proxy serves the signal it wrote"; else fail "the proxy did not serve the new signal"; fi
  outside
  if [ "$oc_rc" -eq 0 ] && printf '%s\n' "$oc_out" | grep -qx 'alerts=0'; then pass "the outside check exits 0 after the presses and the reset"; else fail "the outside check: exit $oc_rc: $(printf '%s' "$oc_out" | tr '\n' '|' | cut -c1-600)"; fi
  no_secret "$tmp/oc.all" "$tmp/hc.all" "$tmp/race.out" "$tmp/presses.out" "$tmp/presses.err"
fi

if [ "$part" = nws ]; then
  overlay_weather=nws
  start_stack --env OCUDOCKET_DEMO=1 --env OCUDOCKET_STEPS=1 --env OCUDOCKET_WEATHER_SOURCE="$overlay_gateway"
  : > "$tmp/hc.all"
  # the feed reads the weather through the gateway: wait for a live reading that the install did not make
  seen=""
  t=$SECONDS
  while [ $((SECONDS - t)) -lt 240 ]; do
    seen=$(python3 -I -c '
import json, sys
check = json.loads(sys.argv[1])
status = json.loads(sys.argv[2])
live = (check.get("data") or {}).get("live") or {}
captured = (status.get("data") or {}).get("capturedAt") or ""
if live.get("source") == "weather-source" and captured and live.get("dataTime", "") > captured:
    print("seen %s %s" % (live["dataTime"], captured))
' "$(api_get /humidity/task-check)" "$(api_get /status)" 2>/dev/null)
    [ -n "$seen" ] && break
    sleep 10
  done
  if [ -n "$seen" ]; then pass "the humidity task check shows a live reading of the weather source fetched after the install ($((SECONDS - t)) s)"; else fail "no live reading of the weather source in 240 s"; fi
  if hc_once; then pass "one host-check run, and the proxy serves the signal it wrote"; else fail "the proxy did not serve the new signal"; fi
  outside
  if [ "$oc_rc" -eq 0 ] && [ "$(oc_line reading)" = "PASS reading" ] && printf '%s\n' "$oc_out" | grep -qx 'alerts=0'; then pass "the outside check exits 0 with PASS reading"; else fail "the outside check: exit $oc_rc: $(printf '%s' "$oc_out" | tr '\n' '|' | cut -c1-600)"; fi
  (cd "$dir" && docker compose logs --no-log-prefix gateway </dev/null 2>/dev/null) > "$tmp/gateway.log"
  verdict=$(python3 -I -c '
import json, re, sys
paths = {"grid": 0, "stations": 0, "observation": 0}
other = []
bad = []
agents = set()
for line in open(sys.argv[1]):
    try:
        e = json.loads(line)
    except ValueError:
        continue
    if not str(e.get("logger", "")).startswith("http.log.access") or not isinstance(e.get("request"), dict):
        continue
    uri = e["request"].get("uri", "")
    if uri == "/gridpoints/CTP/109,38":
        paths["grid"] += 1
    elif uri == "/gridpoints/CTP/109,38/stations":
        paths["stations"] += 1
    elif re.fullmatch(r"/stations/[A-Za-z0-9]{3,5}/observations/latest", uri):
        paths["observation"] += 1
    else:
        other.append(uri)
    if e.get("status") != 200:
        bad.append(e.get("status"))
    for value in e["request"].get("headers", {}).get("User-Agent", []):
        agents.add(value)
ok = not other and not bad and all(paths.values()) and agents == {"OcuDocket (weather feed)"}
print("%s grid=%d stations=%d observation=%d other=%d not200=%d agents=%d" % ("ok" if ok else "bad", paths["grid"], paths["stations"], paths["observation"], len(other), len(bad), len(agents)))
' "$tmp/gateway.log")
  case $verdict in ok*) pass "the gateway's log holds only the feed's three path kinds, each answered 200, from one User-Agent, OcuDocket (weather feed): $verdict" ;; *) fail "the gateway's log: $verdict" ;; esac
  no_secret "$tmp/oc.all" "$tmp/hc.all"
fi

if [ "$part" = timing ]; then
  overlay_prepare
  overlay_up || exit 1
  (cd "$dir" && bash demo/executor-timing.sh >"$tmp/timing.out" 2>&1 </dev/null)
  rc=$?
  if grep -qE '^TIMING applied=[0-9]+\.[0-9]{3} putback=[0-9]+\.[0-9]{3}$' "$tmp/timing.out"; then echo "$(grep '^TIMING' "$tmp/timing.out")"; else fail "the helper printed no TIMING line: $(tail -n 5 "$tmp/timing.out" | tr '\n' '|')"; fi
  if [ "$rc" -eq 0 ] && grep -qx 'PASS executor-timing' "$tmp/timing.out"; then pass "executor-timing.sh passes: both times are under 5 s"; else fail "executor-timing.sh exited $rc: $(tail -n 5 "$tmp/timing.out" | tr '\n' '|')"; fi
  if (cd "$dir" && ./reset.sh >"$tmp/reset.out" 2>&1 </dev/null); then pass "./reset.sh puts the stack back after the run"; else fail "./reset.sh failed: $(tail -n 3 "$tmp/reset.out")"; fi
  wait_healthy 300 || fail "the instance is not healthy after the reset"
fi

overlay_teardown

[ "$fails" -eq 0 ]
