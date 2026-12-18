#!/usr/bin/env bash
# The demo overlay on a real instance (Story 18.1), on the throwaway stack demo181 that ci/stack.sh starts and removes. Pins:
#   - the instance publishes no host port and sits on one internal network, with no default route;
#   - ./install.sh and ./reset.sh work under the overlay;
#   - a real API sign-in, refresh and sign-out through the proxy, with the https Origin of the proxy's own address, are not refused;
#   - demo/check-exposure.sh passes against the proxy;
#   - from inside the instance, the weather source's address answers through the gateway (200 from the stand-in) and every other
#     destination is refused or unreachable;
#   - the browser spec (demo/tests/browser/gate.spec.mjs) passes: the gate, "Enter the demo", a reload, a new tab, the dashboard
#     portal and the viewer;
#   - the proxy's pages (Story 18.3): with the marker demo/state/daily-install created by hand, /ocudocket/ answers the long form and
#     the API's status call still reaches the instance (401), and when the marker goes /ocudocket/ reaches the instance again;
#   - the browser spec demo/tests/browser/fresh.spec.mjs passes across a ./reset.sh: the short page for a reload during the restart, the
#     failure notice in the open tab, and both tabs back, signed in, on their own address with banner 2 once. One RESTART line prints the
#     seconds each status was seen from the proxy and from the screen;
#   - after teardown no container, volume or network of the stack remains.
# Needs Docker with Compose, the instance's image, curl, python3, node and web/node_modules (npm ci --ignore-scripts in web/) with
# Chromium for Playwright. Prints one PASS or FAIL line per case; takes several minutes (the stack's install is most of it).
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
stack=$root/ci/stack.sh
name=demo181
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-demostack.XXXXXX") || exit 1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
. "$root/demo/tests/overlay.sh"

cleanup() {
  overlay_cleanup
  if [ -n "${tmp:-}" ] && [ -d "$tmp" ]; then rm -rf -- "$tmp"; fi
}
trap cleanup EXIT

for need in docker curl python3 node; do
  command -v "$need" >/dev/null 2>&1 || { echo "FAIL $need is not available"; exit 1; }
done
[ -x "$root/web/node_modules/.bin/playwright" ] || { echo "FAIL web/node_modules is not installed: run npm ci --ignore-scripts in web/"; exit 1; }

overlay_prepare
overlay_up --env OCUDOCKET_DEMO=1 --env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast || exit 1

# --- the overlay: the proxy, the gateway and a stand-in weather source, with the instance on the internal network ---

overlay_configure || exit 1
overlay_start || exit 1

iris_id=$(cd "$dir" && docker compose ps -q iris </dev/null)
if [ -z "$(docker port "$iris_id" 2>/dev/null)" ]; then pass "iris publishes no host port"; else fail "iris publishes a port"; fi
nets=$(docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$iris_id")
if [ "$(printf '%s' "$nets" | wc -w | tr -d ' ')" = 1 ] && [ "$(docker network inspect -f '{{.Internal}}' $nets)" = true ]; then pass "iris is attached to one network, and it is internal"; else fail "iris networks: $nets"; fi
routes=$(cd "$dir" && docker compose exec -T iris cat /proc/net/route 2>/dev/null </dev/null)
if ! printf '%s\n' "$routes" | grep -q '^[a-z]'; then fail "the route table of iris could not be read"
elif printf '%s\n' "$routes" | awk 'NR > 1 && $2 == "00000000"' | grep -q .; then fail "iris has a default route"
else pass "iris has no default route, so no address outside its network is reachable"; fi
if [ "$(docker inspect -f '{{.HostConfig.RestartPolicy.Name}}' "$(cd "$dir" && docker compose ps -q caddy </dev/null)")" = unless-stopped ]; then pass "the proxy restarts unless stopped"; else fail "the proxy's restart policy"; fi

if wait_proxy 60; then pass "the proxy answers"; else fail "the proxy does not answer ($proxy_code)"; exit 1; fi

# --- install.sh and reset.sh work unchanged under the overlay ---

if (cd "$dir" && ./install.sh >"$tmp/install.out" 2>&1 </dev/null); then pass "./install.sh works under the overlay"; else fail "./install.sh failed under the overlay: $(tail -n 3 "$tmp/install.out")"; fi
wait_healthy 300 || fail "the instance is not healthy after install.sh"

if (cd "$dir" && ./reset.sh >"$tmp/reset.out" 2>&1 </dev/null); then pass "./reset.sh works under the overlay"; else fail "./reset.sh failed: $(tail -n 3 "$tmp/reset.out")"; fi
wait_healthy 300 || fail "the instance is not healthy after the reset"

# --- a real API sign-in, refresh and sign-out through the proxy, with the https Origin ---

json() { python3 -I -c 'import json,sys; j=json.loads(sys.argv[1]); print(j.get(sys.argv[2], ""))' "$1" "$2" 2>/dev/null; }
open_gate
if [ -n "$cookie_hdr" ]; then pass "the gate password opens the gate in front of the real instance"; else fail "no gate cookie"; fi
signin=$(curl -sk -m 20 -H "Cookie: $cookie_hdr" "$base/ocudocket/sign-in.json")
user=$(json "$signin" name)
pw=$(json "$signin" password)
if [ -n "$user" ] && [ -n "$pw" ]; then pass "sign-in.json reads through the proxy"; else fail "sign-in.json: $(printf '%s' "$signin" | wc -c | tr -d ' ') bytes"; fi
origin_hdr="Origin: $base"
login=$(curl -sk -m 20 -w '\nCODE=%{http_code}' -X POST -H "Cookie: $cookie_hdr" -H "$origin_hdr" -H 'Content-Type: application/json' -d "{\"user\":\"$user\",\"password\":\"$pw\"}" "$base/ocudocket/api/login")
lcode=${login##*CODE=}
lbody=${login%$'\n'CODE=*}
access=$(json "$lbody" access_token)
refresh=$(json "$lbody" refresh_token)
if [ "$lcode" = 200 ] && [ -n "$access" ] && [ -n "$refresh" ]; then pass "POST /login with the https Origin is not refused (200)"; else fail "login answered $lcode"; fi
rcode=$(curl -sk -m 20 -o "$tmp/refresh.json" -w '%{http_code}' -X POST -H "Cookie: $cookie_hdr" -H "$origin_hdr" -H 'Content-Type: application/json' -d "{\"grant_type\":\"refresh_token\",\"refresh_token\":\"$refresh\"}" "$base/ocudocket/api/refresh")
access2=$(json "$(cat "$tmp/refresh.json")" access_token)
if [ "$rcode" = 200 ] && [ -n "$access2" ]; then pass "POST /refresh with the https Origin is not refused (200)"; else fail "refresh answered $rcode"; fi
scode=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' -H "Cookie: $cookie_hdr" -H "Authorization: Bearer $access2" "$base/ocudocket/api/v1/status")
if [ "$scode" = 200 ]; then pass "the token reads the status call through the proxy"; else fail "status answered $scode"; fi
ocode=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' -X POST -H "Cookie: $cookie_hdr" -H "$origin_hdr" -H "Authorization: Bearer $access2" "$base/ocudocket/api/logout")
if [ "$ocode" = 200 ]; then pass "POST /logout with the https Origin is not refused (200)"; else fail "logout answered $ocode"; fi
nocode=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' -H "Cookie: $cookie_hdr" "$base/ocudocket/api/v1/status")
if [ "$nocode" = 401 ]; then pass "with the gate cookie and no token, the platform's own 401 comes through"; else fail "no token answered $nocode"; fi
nocookie=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' "$base/ocudocket/api/v1/status")
if [ "$nocookie" = 403 ]; then pass "with no gate cookie, an API call is 403 from the proxy"; else fail "no cookie answered $nocookie"; fi
pw=""
login=""

# --- the exposure check ---

if DEMO_GATE_PASSWORD="$gate_password" bash "$root/demo/check-exposure.sh" --insecure "$base" > "$tmp/exposure.out" 2>&1; then
  pass "check-exposure.sh passes against the real instance ($(grep -c '^PASS' "$tmp/exposure.out") probes)"
else
  fail "check-exposure.sh failed: $(grep '^FAIL' "$tmp/exposure.out" | head -n 4 | tr '\n' ' ')"
fi

# --- the way out, from inside the instance ---

weather() {
  (cd "$dir" && docker compose exec -T iris sh -c "/usr/irissys/bin/irispython -c \"$1\" 2>&1" </dev/null)
}
out=$(weather "import os, urllib.request; r = urllib.request.urlopen(os.environ['OCUDOCKET_WEATHER_SOURCE'], timeout=10); print('GOT', r.status, r.read(80).decode())")
if printf '%s' "$out" | grep -q '^GOT 200 {"forecast":"fixed"'; then pass "from inside iris, OCUDOCKET_WEATHER_SOURCE answers 200 through the gateway"; else fail "weather source: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-200)"; fi
for url in http://gateway:8090/other http://gateway:8090/ http://weather-stub:8080/zz-forecast http://192.0.2.1/; do
  out=$(weather "import urllib.request, urllib.error
try:
    r = urllib.request.urlopen('$url', timeout=4)
    print('GOT', r.status)
except urllib.error.HTTPError as e:
    print('HTTP', e.code)
except Exception as e:
    print('FAILED', type(e).__name__)")
  case $out in
    "HTTP 403" | FAILED*) pass "from inside iris, $url is refused or unreachable ($(printf '%s' "$out" | tr '\n' ' '))" ;;
    *) fail "from inside iris, $url answered: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-120)" ;;
  esac
done

# --- the marker of the daily install, set by hand (Story 18.5's host check sets it on the demo's server) ---

marker=$dir/demo/state/daily-install
mkdir -p "$dir/demo/state"
settle() {
  local want=$1 w=0
  shift
  while [ "$w" -lt 20 ]; do
    pcode=$(curl -sk -m 20 -D "$tmp/pages.h" -o "$tmp/pages.b" -w '%{http_code}' "$@")
    [ "$pcode" = "$want" ] && return 0
    sleep 0.5
    w=$((w + 1))
  done
  return 1
}
: > "$marker"
if settle 503 -H "Cookie: $cookie_hdr" "$base/ocudocket/" && tr -d '\r' < "$tmp/pages.h" | grep -qi '^x-ocudocket-proxy: install$' && grep -q 'data-form="install"' "$tmp/pages.b"; then
  pass "with the marker set, /ocudocket/ answers the long form (503)"
else
  fail "with the marker set, /ocudocket/ answered $pcode"
fi
acode=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' -H "Cookie: $cookie_hdr" "$base/ocudocket/api/v1/status")
if [ "$acode" = 401 ]; then pass "with the marker set, the API's status call reaches the instance (401)"; else fail "with the marker set, the status call answered $acode"; fi
rm -f "$marker"
if settle 200 -H "Cookie: $cookie_hdr" "$base/ocudocket/" && ! tr -d '\r' < "$tmp/pages.h" | grep -qi '^x-ocudocket-proxy:'; then
  pass "with the marker removed, /ocudocket/ reaches the instance again"
else
  fail "with the marker removed, /ocudocket/ answered $pcode"
fi

# --- the browser ---

browser=$tmp/browser
mkdir -p "$browser"
cp "$root"/demo/tests/browser/*.spec.mjs "$root/demo/tests/browser/playwright.config.mjs" "$browser/"
ln -s "$root/web/node_modules" "$browser/node_modules"
if (cd "$browser" && OCD_DEMO_SPEC=gate.spec.mjs OCD_DEMO_PROXY_URL="$base" DEMO_GATE_PASSWORD="$gate_password" ./node_modules/.bin/playwright test -c playwright.config.mjs >"$tmp/browser.out" 2>&1 </dev/null); then
  pass "the browser spec passes: $(grep -E '^ +[0-9]+ passed' "$tmp/browser.out" | tr -s ' ')"
else
  fail "the browser spec failed: $(grep -vi "$gate_password" "$tmp/browser.out" | tail -n 25 | tr '\n' ' ' | cut -c1-1500)"
fi

# --- a restart through the proxy, seen from the proxy and from two tabs ---

if (cd "$browser" && OCD_DEMO_SPEC=fresh.spec.mjs OCD_DEMO_PROXY_URL="$base" DEMO_GATE_PASSWORD="$gate_password" OCD_DEMO_RESET_DIR="$dir" \
  OCD_DEMO_TIMELINE="$tmp/restart.txt" OCD_DEMO_ROOT="$root" ./node_modules/.bin/playwright test -c playwright.config.mjs >"$tmp/fresh.out" 2>&1 </dev/null) &&
  grep -qE '^ +1 passed' "$tmp/fresh.out" && ! grep -qE '^ +[0-9]+ (skipped|flaky|failed)' "$tmp/fresh.out"; then
  pass "the restart spec passes: $(grep -E '^ +[0-9]+ passed' "$tmp/fresh.out" | tr -s ' ')"
else
  fail "the restart spec failed: $(grep -vi "$gate_password" "$tmp/fresh.out" | tail -n 30 | tr '\n' ' ' | cut -c1-2000)"
fi
if [ -s "$tmp/restart.txt" ]; then echo "RESTART $(tr -d '\n' < "$tmp/restart.txt")"; else fail "the restart spec wrote no timeline"; fi
wait_healthy 300 || fail "the instance is not healthy after the restart spec"

# --- teardown ---

overlay_teardown

[ "$fails" -eq 0 ]
