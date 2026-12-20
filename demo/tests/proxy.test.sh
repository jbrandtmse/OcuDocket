#!/usr/bin/env bash
# The demo proxy and gateway against stand-ins (no IRIS). Pins, for every row of Story 18.1's matrix:
#   - both Caddyfiles validate, the proxy's also with the demo's own site and its two alias names;
#   - the allow-list: screen, API, the viewer's paths and methods, every other path 404 with X-OcuDocket-Proxy: refused (the
#     stand-in never sees it), the same through demo/check-exposure.sh;
#   - the root with and without a home page, and the proxy's own files;
#   - the gate: page, 403 for an API call, the right password and its cookie, every wrong form, DEMO_GATE=off;
#   - the Origin rewrite and the Authorization header as the stand-in saw them;
#   - the platform's password-change pages and password fields in any encoding, with a keep-alive connection that is answered
#     correctly after a refused 64 KB body;
#   - the access log holds no credential;
#   - the gateway passes GET requests under the forecast path and refuses the rest, the stand-in weather source is unreachable from the instance's network,
#     whose container has no default route,
#     and the certificate comes from Caddy's local authority;
#   - the gateway's rule for the National Weather Service feed (DEMO_WEATHER_SERVICE=nws): the three GET paths pass with the feed's
#     generic User-Agent, the request's Accept header and the upstream's Host; a query, another grid or station form, another path,
#     a POST and a dot-dot refuse 403; any other value refuses everything; an empty value keeps the forecast-path rule;
#   - a stand-in that answers after 65 seconds on a screen path, an API path and a viewer path: each answer reaches the client through
#     the proxy with its own status and body;
#   - the body limits (Story 18.11): a body that stops arriving on the API, the viewer's broker and chart data is cut at 10 s
#     (demo/slow-body.py); a body of exactly each path's cap passes (the API's and the broker's, which the stand-in echoes in full) and
#     a body one byte over answers 413 from the proxy, which the stand-in never sees;
#   - the viewer's broker (Story 18.11): a POST passes only with no query string, the form content type and a body that is one of the
#     request states that the dashboards and the IRIS BI user portal send (demo/broker-states.json): a sample of each of the twenty-one
#     kinds passes, and every changed sample (a part of the state changed, a field left out or added, a statement put in) answers 404
#     from the proxy; the stand-in logs a request's marker from a header, never the query;
#   - the proxy's pages (Story 18.3): the short "starting fresh" page for a page path when the instance is stopped or answers 502, 503
#     or 504 (and for a page path, 500), the long form while the marker demo/state/daily-install exists (with the minutes from DEMO_INSTALL_MINUTES, 3 for any
#     other value, and no request to the instance), the dashboards-busy page for a 403 from a viewer path, each 503 with no-store
#     at the asked-for address, and an API path or any other 403 left unchanged; the gate comes first, and the proxy's own files
#     hold the pages' script but never a page's template;
#   - demo/tests/browser/pages.spec.mjs in Chromium against the stand-ins: the three pages and the gate page in light and dark, and the
#     automatic return to the asked-for address with the tab's storage untouched;
#   - the host signal (Story 18.6): /_demo/outside.json is served, no-store, only to a request that carries the gate cookie, with the gate
#     on or off and not with an empty secret, and no other file of demo/state/ is served; demo/host-signal.py on the gateway's own
#     access log (the last forecast 200, the run of non-200 answers after it, the gateway's refusals not counted); and
#     demo/outside-check.py --insecure against the stand-ins: all well, the instance down (the short page on every try), and the
#     daily install's marker, where host-check reads the signal against the proxy's Date header (a fresh signal passes, one an
#     hour old alerts);
#   - the project, its volumes and its networks are all gone at the end.
# Needs Docker with Compose and the image caddy:2.11.9 (pulled when absent), curl, openssl and python3, and for pages.spec.mjs node,
# web/node_modules (npm ci --ignore-scripts in web/) and Chromium for Playwright. It starts the compose project
# ocd-epic18-proxy-<random> from a scratch copy of demo/, on free 127.0.0.1 ports, and removes only that project.
# Prints one PASS or FAIL line per case; takes about two minutes.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-proxytest.XXXXXX") || exit 1
work=$tmp/work
mkdir -p "$work" "$tmp/bk"
# the dashboards' request states as bodies: pass-NN.body (one sample of each kind) and refuse-NNN.body with its label
bk_counts=$(python3 -I "$root/ci/tests/demo-broker-states-lib.py" write "$tmp/bk") || { echo "FAIL ci/tests/demo-broker-states-lib.py write did not run: no request states to send"; exit 1; }
unset COMPOSE_FILE COMPOSE_PROJECT_NAME COMPOSE_PROFILES

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

suffix=$(LC_ALL=C tr -dc 'a-z0-9' </dev/urandom | head -c 8)
project=ocd-epic18-proxy-$suffix
secret() { LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c "$1"; }
gate_password=$(secret 24)
gate_cookie=$(secret 40)

port_taken() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }
free_port() {
  local p i=0
  while [ "$i" -lt 200 ]; do
    p=$((25000 + RANDOM % 1000))
    if ! port_taken "$p"; then
      printf '%s' "$p"
      return 0
    fi
    i=$((i + 1))
  done
  return 1
}

dc() {
  docker compose -p "$project" --project-directory "$work" \
    -f "$work/docker-compose.yml" -f "$work/demo/compose.yml" -f "$work/demo/tests/stub-iris.yml" -f "$work/demo/tests/stub-weather.yml" "$@"
}

cleanup() {
  dc down -v --remove-orphans >/dev/null 2>&1 </dev/null
  if [ -n "${tmp:-}" ] && [ -d "$tmp" ]; then rm -rf -- "$tmp"; fi
}
trap cleanup EXIT

if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
  echo "FAIL Docker with Compose is not available"
  exit 1
fi

# --- the scratch project: the base compose file, a copy of demo/, a demo/.env of generated values ---

cp "$root/docker-compose.yml" "$work/"
# The copy leaves out the host's own files: a live demo/.env, whatever sits in demo/home and the marker in demo/state.
tar -C "$root" -cf - --exclude demo/.env --exclude 'demo/home/*' --exclude 'demo/state/*' demo | tar -C "$work" -xf -
mkdir -p "$work/demo/home" "$work/demo/state"
http_port=$(free_port)
https_port=$(free_port)
[ -n "$http_port" ] && [ -n "$https_port" ] && [ "$http_port" != "$https_port" ] || { echo "FAIL no free port"; exit 1; }
printf 'DEMO_BIND=127.0.0.1\nDEMO_HTTP_PORT=%s\nDEMO_HTTPS_PORT=%s\n' "$http_port" "$https_port" > "$work/.env"
install_minutes=""
weather_service=""
write_env() {
  {
    printf 'DEMO_SITE=localhost\nDEMO_ALIASES=www.localhost\nDEMO_GATE=%s\n' "$1"
    printf 'DEMO_INSTALL_MINUTES=%s\n' "$install_minutes"
    printf 'DEMO_GATE_PASSWORD=%s\nDEMO_GATE_COOKIE=%s\n' "$gate_password" "$gate_cookie"
    printf 'DEMO_WEATHER_UPSTREAM=http://weather-stub:8080\nDEMO_WEATHER_PATH=/zz-forecast\nDEMO_WEATHER_SERVICE=%s\n' "$weather_service"
  } > "$work/demo/.env"
  chmod 600 "$work/demo/.env"
}
write_env on
base="https://localhost:$https_port"
marker=zzmark$(secret 8)

# curl against the proxy, with localhost pinned to the loopback address. Sets code, hdrs (lower-case names) and body.
code=""
hdrs=""
body=""
req() {
  code=$(curl -sk --path-as-is -m 20 --resolve "localhost:$https_port:127.0.0.1" --resolve "www.localhost:$https_port:127.0.0.1" \
    -D "$tmp/h" -o "$tmp/b" -w '%{http_code}' "$@" 2>/dev/null)
  [ -n "$code" ] || code=000
  hdrs=$(tr -d '\r' < "$tmp/h" 2>/dev/null | awk '{ i = index($0, ":"); if (i > 0) { print tolower(substr($0, 1, i - 1)) substr($0, i) } else { print tolower($0) } }')
  body=$(cat "$tmp/b" 2>/dev/null)
}
has() { printf '%s\n' "$hdrs" | grep -q "^$1:"; }
hdr() { printf '%s\n' "$hdrs" | sed -n "s/^$1: *//p" | head -n 1; }
gate_ck="Cookie: ocudocket_gate=$gate_cookie"

# expect <name> <code> <proxy-header: refused | gate | none>
expect() {
  local got
  got=$(hdr x-ocudocket-proxy)
  [ -n "$got" ] || got=none
  if [ "$code" = "$2" ] && [ "$got" = "$3" ]; then pass "$1"; else fail "$1 (status $code, proxy header $got; wanted $2, $3)"; fi
}

# settle <code> <curl arguments>: repeats the request for up to 10 s until it answers <code> (a folder mounted from the host shows a
# new file a moment later). Leaves code, hdrs and body of the last answer.
settle() {
  local want=$1 w=0
  shift
  while [ "$w" -lt 20 ]; do
    req "$@"
    [ "$code" = "$want" ] && return 0
    sleep 0.5
    w=$((w + 1))
  done
  return 1
}

# page_row <name> <code> <fresh | install | busy> [head]: the last answer is one of the proxy's pages: the status, its own
# X-OcuDocket-Proxy value, no-store, HTML, no redirect, and (unless the request was HEAD) the page itself.
page_row() {
  local why=""
  expect "$1" "$2" "$3"
  [ "$(hdr cache-control)" = no-store ] || why="$why cache-control '$(hdr cache-control)'"
  case $(hdr content-type) in text/html*) ;; *) why="$why content-type '$(hdr content-type)'" ;; esac
  [ -z "$(hdr location)" ] || why="$why a redirect"
  has server && why="$why a Server header"
  [ "$(hdr x-content-type-options)" = nosniff ] || why="$why no nosniff"
  has strict-transport-security || why="$why no HSTS"
  if [ "${4:-}" != head ]; then
    printf '%s' "$body" | grep -q '<h1>' || why="$why no heading"
    case $3 in
      fresh | install) printf '%s' "$body" | grep -q "data-form=\"$3\"" || why="$why not the $3 form" ;;
    esac
  fi
  if [ -z "$why" ]; then pass "  $1: no-store, HTML, at the asked-for address"; else fail "  $1:$why"; fi
}

# --- 1. both Caddyfiles validate ---

if docker run --rm -e DEMO_SITE=localhost -e DEMO_ALIASES=www.localhost -e DEMO_GATE=on -e DEMO_GATE_PASSWORD="$gate_password" \
  -e DEMO_GATE_COOKIE="$gate_cookie" -v "$work/demo/caddy:/etc/caddy:ro" caddy:2.11.9 caddy validate --config /etc/caddy/Caddyfile >/dev/null 2>&1; then
  pass "caddy validate: the proxy's Caddyfile is valid"
else
  fail "caddy validate: the proxy's Caddyfile is not valid"
fi
if docker run --rm --network none -e DEMO_SITE=demo.ocudocket.com -e 'DEMO_ALIASES=ocudocket.com www.ocudocket.com' -e DEMO_GATE=on \
  -e DEMO_GATE_PASSWORD="$gate_password" -e DEMO_GATE_COOKIE="$gate_cookie" -v "$work/demo/caddy:/etc/caddy:ro" caddy:2.11.9 \
  caddy validate --config /etc/caddy/Caddyfile >/dev/null 2>&1; then
  pass "caddy validate: the proxy's Caddyfile is valid with the demo's site and its two alias names"
else
  fail "caddy validate: the proxy's Caddyfile is not valid with the demo's site and its two alias names"
fi
if docker run --rm -e DEMO_WEATHER_PATH=/zz-forecast -e DEMO_WEATHER_UPSTREAM=http://weather-stub:8080 \
  -v "$work/demo/gateway:/etc/caddy:ro" caddy:2.11.9 caddy validate --config /etc/caddy/Caddyfile >/dev/null 2>&1; then
  pass "caddy validate: the gateway's Caddyfile is valid"
else
  fail "caddy validate: the gateway's Caddyfile is not valid"
fi
for svc in nws ""; do
  if docker run --rm -e DEMO_WEATHER_SERVICE="$svc" -e DEMO_WEATHER_PATH= -e DEMO_WEATHER_UPSTREAM=https://weather.example \
    -v "$work/demo/gateway:/etc/caddy:ro" caddy:2.11.9 caddy validate --config /etc/caddy/Caddyfile >/dev/null 2>&1; then
    pass "caddy validate: the gateway's Caddyfile is valid with DEMO_WEATHER_SERVICE='$svc' and no forecast path"
  else
    fail "caddy validate: the gateway's Caddyfile is not valid with DEMO_WEATHER_SERVICE='$svc'"
  fi
done

# --- 2. up ---

if dc up -d >"$tmp/up.log" 2>&1 </dev/null; then
  pass "the overlay and both stand-ins start as project $project"
else
  fail "docker compose up failed: $(tail -n 5 "$tmp/up.log")"
  exit 1
fi
waited=0
while [ "$waited" -lt 60 ]; do
  req "$base/_demo/gate.html"
  [ "$code" = 200 ] && break
  sleep 1
  waited=$((waited + 1))
done
if [ "$code" = 200 ]; then pass "the proxy serves its own files ($waited s)"; else fail "the proxy does not answer"; dc logs caddy 2>&1 </dev/null | tail -n 15; exit 1; fi

# The stand-in instance answers before the first row that reaches it.
waited=0
while [ "$waited" -lt 60 ]; do
  req "$base/ocudocket/ready" -H "Cookie: ocudocket_gate=$gate_cookie"
  [ "$code" = 200 ] && break
  sleep 1
  waited=$((waited + 1))
done
if [ "$code" = 200 ]; then pass "the stand-in instance answers behind the proxy ($waited s)"; else fail "the stand-in instance does not answer"; exit 1; fi

iris_json() { printf '%s\n' "$body" | python3 -I -c 'import json,sys; j=json.load(sys.stdin); print(j.get(sys.argv[1], ""))' "$1" 2>/dev/null; }

# --- 3. the gate page, gate on ---

for path in /ocudocket/ /ocudocket/x.js /csp/sc/_DeepSee.UserPortal.Home.zen "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=Ens%2FA.dashboard" "/csp/sc/%25ZEN.SVGComponent.svgPage.cls?a=b" /csp/sc/ZEN_Utils.js /csp/sc/images/a.png; do
  req "$base$path"
  expect "gate on, no cookie: GET $path shows the gate page" 200 gate
  if [ "$(hdr cache-control)" = no-cache ] && printf '%s' "$body" | grep -q 'id="gate-form"'; then pass "  the gate page for $path is no-cache and is the page itself (no redirect)"; else fail "  the gate page for $path: cache-control '$(hdr cache-control)'"; fi
done
req -I "$base/ocudocket/"
expect "gate on, no cookie: HEAD /ocudocket/ shows the gate page" 200 gate
req "$base/ocudocket/" -H "Cookie: ocudocket_gate=wrong$gate_cookie"
expect "gate on, a cookie that is not the gate's: the gate page" 200 gate
req "$base/ocudocket/" -H "Cookie: ocudocket_gate=${gate_cookie}x"
expect "gate on, a cookie that starts with the right value: the gate page" 200 gate
req "$base/ocudocket/" -H "Cookie: ocudocket_gate=${gate_cookie%?}"
expect "gate on, a cookie that is a prefix of the right value: the gate page" 200 gate
req "$base/ocudocket/" -H "Cookie: ocudocket_gate="
expect "gate on, an empty cookie: the gate page" 200 gate

# --- 4. the gate, API and broker, no cookie ---

req "$base/ocudocket/api/v1/status"
expect "gate on, no cookie: GET /ocudocket/api/v1/status is 403 from the proxy" 403 refused
req "$base/ocudocket/api" -X POST -d x
expect "gate on, no cookie: POST /ocudocket/api is 403 from the proxy" 403 refused
req "$base/ocudocket/api/login" -X POST -H 'Authorization: Bearer abc' -d x
expect "gate on, no cookie: POST /ocudocket/api/login with a token is 403 from the proxy" 403 refused
req "$base/csp/sc/%25CSP.Broker.cls" -X POST -d x
expect "gate on, no cookie: POST to the broker is 403 from the proxy" 403 refused
req "$base/_demo/gate"
expect "GET /_demo/gate is refused" 404 refused

# --- 5. the right password and every wrong form ---

req "$base/_demo/gate" -X POST -H "X-OcuDocket-Gate: $gate_password"
set_cookie=$(hdr set-cookie)
expect "the right password answers 204" 204 none
if [ "$set_cookie" = "ocudocket_gate=$gate_cookie; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=2592000" ]; then pass "the right password sets the cookie with its attributes"; else fail "the cookie's attributes differ"; fi
wrong_forms="wrong|${gate_password%??}|${gate_password}x|x${gate_password}|$(printf '%s' "$gate_password" | tr 'A-Za-z' 'a-zA-Z')"
IFS='|' read -r w1 w2 w3 w4 w5 <<EOT
$wrong_forms
EOT
for w in "$w1" "$w2" "$w3" "$w4" "$w5"; do
  req "$base/_demo/gate" -X POST -H "X-OcuDocket-Gate: $w"
  if [ "$code" = 403 ] && ! has set-cookie; then pass "a wrong password ($(printf '%s' "$w" | wc -c | tr -d ' ') characters) answers 403 with no cookie"; else fail "a wrong password answered $code"; fi
done
req "$base/_demo/gate" -X POST -H "X-OcuDocket-Gate;"
if [ "$code" = 403 ] && ! has set-cookie; then pass "an empty password answers 403 with no cookie"; else fail "an empty password answered $code"; fi
req "$base/_demo/gate" -X POST
if [ "$code" = 403 ] && ! has set-cookie; then pass "no password header answers 403 with no cookie"; else fail "no password header answered $code"; fi
req "$base/_demo/gate" -X POST -H "Authorization: Basic $(printf 'u:%s' "$gate_password" | base64)"
if [ "$code" = 403 ] && ! has set-cookie; then pass "the password sent as Basic credentials does not open the gate"; else fail "Basic credentials answered $code"; fi

# --- 6. passed paths, with the cookie ---

req "$base/ocudocket/" -H "$gate_ck"
if [ "$code" = 200 ] && [ "$(iris_json method)" = GET ] && ! has x-ocudocket-proxy; then pass "allowed screen: GET /ocudocket/ reaches the instance"; else fail "allowed screen answered $code"; fi
req -I "$base/ocudocket/x" -H "$gate_ck"
if [ "$code" = 200 ] && ! has x-ocudocket-proxy; then pass "allowed screen: HEAD reaches the instance"; else fail "allowed screen HEAD answered $code"; fi
req "$base/ocudocket" -H "$gate_ck"
if [ "$code" = 200 ] && ! has x-ocudocket-proxy; then pass "allowed screen: /ocudocket with no slash reaches the instance"; else fail "/ocudocket answered $code"; fi
for m in GET POST PUT DELETE PATCH; do
  req "$base/ocudocket/api/v1/x?y=1" -X "$m" -H "$gate_ck" -H 'Authorization: Bearer tok.en-1' --data-binary 'hello'
  if [ "$code" = 200 ] && [ "$(iris_json method)" = "$m" ] && [ "$(iris_json authorization)" = 'Bearer tok.en-1' ] && [ "$(iris_json uri)" = '/ocudocket/api/v1/x?y=1' ] && ! has x-ocudocket-proxy; then
    pass "allowed API: $m passes with its Authorization header and URI unchanged"
  else
    fail "allowed API $m: status $code, body $body"
  fi
done
req "$base/ocudocket/api" -X POST -H "$gate_ck" --data-binary 'hello'
if [ "$code" = 200 ] && [ "$(iris_json length)" = 5 ]; then pass "allowed API: /ocudocket/api itself passes and the body arrives (5 bytes)"; else fail "/ocudocket/api answered $code"; fi
req "$base/ocudocket/api/zz-401" -H "$gate_ck"
if [ "$code" = 401 ] && ! has x-ocudocket-proxy; then pass "the instance's own 401 passes through"; else fail "401 row answered $code"; fi
req "$base/ocudocket/api/v1/x" -X POST -H "$gate_ck" -H 'Authorization: Basic dTpw'
if [ "$(iris_json authorization)" = 'Basic dTpw' ]; then pass "a Basic Authorization header passes untouched"; else fail "Basic header changed"; fi

# --- 7. the viewer's allow-list ---

for path in /csp/sc/_DeepSee.UserPortal.Home.zen "/csp/sc/_DeepSee.UserPortal.Home.zen?a=b" "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=Ens%2FAnalytics%2FActivityVolumeAndDuration.dashboard" "/csp/sc/%25ZEN.SVGComponent.svgPage.cls?x=y" /csp/sc/ZEN_Utils.js /csp/sc/DeepSee_Component_SVG.css /csp/sc/deepsee/ds2_dashboard_44.png /csp/sc/images/spacer.gif /csp/sc/portal/favicon.ico; do
  req "$base$path" -H "$gate_ck"
  if [ "$code" = 200 ] && [ "$(iris_json method)" = GET ] && ! has x-ocudocket-proxy; then pass "viewer: GET $path is passed"; else fail "viewer GET $path answered $code"; fi
done
req "$base/csp/sc/%25CSP.Broker.cls" -X POST -H "$gate_ck" -H "Origin: https://localhost:$https_port" --data-binary @"$tmp/bk/pass-00.body"
if [ "$code" = 200 ] && [ "$(iris_json method)" = POST ] && [ "$(iris_json uri)" = '/csp/sc/%25CSP.Broker.cls' ] && [ "$(iris_json origin)" = "http://localhost:$https_port" ]; then pass "viewer: POST to the broker is passed, with its Origin in the http form"; else fail "broker POST answered $code, $body"; fi
for spec in "POST /csp/sc/_DeepSee.UserPortal.Home.zen" "POST /csp/sc/_DeepSee.UserPortal.DashboardViewer.zen" "PUT /csp/sc/%25CSP.Broker.cls" "GET /csp/sc/%25CSP.Broker.cls" "POST /csp/sc/%25ZEN.SVGComponent.svgPage.cls" "POST /csp/sc/ZEN_Utils.js" "POST /csp/sc/images/spacer.gif" "POST /ocudocket/x.html" "PUT /ocudocket/x.html" "DELETE /ocudocket/"; do
  set -- $spec
  req "$base$2?$marker=1" -X "$1" -H "$gate_ck" -d x
  expect "any other method on a page path: $1 $2 is 404 refused" 404 refused
done

# --- 8. outside the list: the exposure check's three states, then the stand-in's own log ---

if DEMO_GATE_PASSWORD="$gate_password" bash "$work/demo/check-exposure.sh" --insecure "$base" > "$tmp/exposure.out" 2>&1; then
  pass "check-exposure.sh passes against the proxy ($(grep -c '^PASS' "$tmp/exposure.out") probes)"
else
  fail "check-exposure.sh failed: $(grep '^FAIL' "$tmp/exposure.out" | head -n 3 | tr '\n' ' ')"
fi
if grep -q "$gate_password" "$tmp/exposure.out"; then fail "check-exposure.sh printed the gate password"; else pass "check-exposure.sh does not print the gate password"; fi
for path in /csp/sys/UtilHome.csp /api/atelier/ /csp/broker/cspxmlhttp.js /csp/documatic/x /csp/user/x /isc/studio/x /ui/interop/ /csp/sc/EnsPortal.ProductionConfig.zen /csp/sc/_DeepSee.UI.Analyzer.zen /csp/sc/_DeepSee.UserPortal.Analyzer.zen /csp/sc/_DeepSee.UI.Architect.zen /csp/sc/_DeepSee.UI.MDXQuery.zen "/csp/sc/_DeepSee.UI.MDXExcel.zen?MDX=SELECT" /csp/sc/_DeepSee.UI.Dialog.CubeBuild.zen /csp/sc/_CSP.UI.Portal.About.zen /csp/sc/%25CSP.Login.cls /csp/sc/ /csp/ /index.html /ocudocket-x /_demo/nothing.css /_demo/fonts /_demo/../csp/sys/UtilHome.csp; do
  sep='?'
  case $path in *\?*) sep='&' ;; esac
  req "$base$path${sep}$marker=1"
  expect "outside the list, no cookie: $path" 404 refused
  req "$base$path${sep}$marker=1" -H "$gate_ck" -H 'Authorization: Bearer abc' -H 'Cookie: CSPSESSIONID-X=1'
  expect "outside the list, gate cookie with a token and a session cookie: $path" 404 refused
done
iris_log=$(dc logs --no-log-prefix iris 2>/dev/null </dev/null)
if printf '%s\n' "$iris_log" | grep -q "$marker"; then fail "a refused request reached the stand-in instance"; else pass "no refused request reached the stand-in instance"; fi
if printf '%s\n' "$iris_log" | grep -q '/ocudocket/api/v1/x'; then pass "the stand-in instance saw the passed requests"; else fail "the stand-in instance saw no passed request"; fi

# --- 9. the root and the home folder ---

req "$base/"
if [ "$code" = 302 ] && [ "$(hdr location)" = /ocudocket/ ]; then pass "root with an empty home folder: 302 to /ocudocket/"; else fail "root answered $code, location $(hdr location)"; fi
req -I "$base/"
if [ "$code" = 302 ] && [ "$(hdr location)" = /ocudocket/ ]; then pass "root HEAD: 302 to /ocudocket/"; else fail "root HEAD answered $code"; fi
req "$base/" -X POST -d x
expect "root POST is 404 refused" 404 refused
printf '<!doctype html><title>Coming soon</title>\n' > "$work/demo/home/index.html"
printf 'sample\n' > "$work/demo/home/note.txt"
printf 'x\n' > "$work/demo/home/.hidden"
mkdir -p "$work/demo/home/sub"
printf 'y\n' > "$work/demo/home/sub/inner.txt"
req "$base/"
if [ "$code" = 200 ] && printf '%s' "$body" | grep -q 'Coming soon' && [ "$(hdr cache-control)" = no-cache ] && ! has x-ocudocket-proxy; then pass "root with a home page: 200 from the home folder, no gate, no-cache"; else fail "root with a home page answered $code"; fi
req "$base/index.html"
if [ "$code" = 200 ] && [ "$(hdr cache-control)" = no-cache ]; then pass "/index.html is served from the home folder, no-cache"; else fail "/index.html answered $code"; fi
req "$base/note.txt"
if [ "$code" = 200 ] && printf '%s' "$body" | grep -q sample; then pass "a top-level file of the home folder is served"; else fail "note.txt answered $code"; fi
req "$base/.hidden"
expect "a dot file of the home folder is refused" 404 refused
req "$base/sub/inner.txt"
expect "a file below the home folder's top level is refused" 404 refused
req "$base/nothing.txt"
expect "a name that is not in the home folder is refused" 404 refused
req "$base/ocudocket/"
expect "with a home page, /ocudocket/ is still behind the gate" 200 gate
req "$base/csp/sys/UtilHome.csp"
expect "with a home page, the allow-list is unchanged" 404 refused
rm -f "$work/demo/home/index.html" "$work/demo/home/note.txt" "$work/demo/home/.hidden" "$work/demo/home/sub/inner.txt"
rmdir "$work/demo/home/sub" 2>/dev/null
req "$base/"
if [ "$code" = 302 ]; then pass "root after the home page is removed: 302 again, with no change to the proxy"; else fail "root answered $code"; fi

# --- 10. the proxy's own files ---

for f in demo.css gate.js fresh.js gate.html OcuDocket-Mark-light.png OcuDocket-Mark-dark.png fonts/Inter-Regular.woff2 fonts/Inter-SemiBold.woff2 fonts/Montserrat-Bold.woff2 fonts/OFL-Inter.txt; do
  req "$base/_demo/$f"
  if [ "$code" = 200 ] && ! has x-ocudocket-proxy; then pass "/_demo/$f is served with no gate"; else fail "/_demo/$f answered $code"; fi
done
req "$base/_demo/gate.html"
if [ "$(hdr cache-control)" = no-cache ]; then pass "/_demo/gate.html is no-cache"; else fail "/_demo/gate.html cache-control '$(hdr cache-control)'"; fi
req "$base/_demo/demo.css" -X POST -d x
expect "POST to a proxy file is refused" 404 refused
req "$base/_demo/fresh.js"
if [ "$code" = 200 ] && [ "$(hdr cache-control)" = no-cache ]; then pass "/_demo/fresh.js is served, no-cache"; else fail "/_demo/fresh.js answered $code, cache-control '$(hdr cache-control)'"; fi
if grep -rn 'http://\|https://' "$work/demo/site/gate.html" "$work/demo/site/gate.js" "$work/demo/site/demo.css" "$work/demo/site/fresh.js" "$work/demo/site/pages" >/dev/null 2>&1; then fail "a page of the proxy names another site"; else pass "the pages, their scripts and their styles name no other site"; fi
req "$base/_demo/gate.html"
if printf '%s\n' "$hdrs" | grep -q '^strict-transport-security:' && ! has server && [ "$(hdr x-content-type-options)" = nosniff ]; then pass "security headers are set and Server is not"; else fail "security headers"; fi

# --- 11. the password-change pages, password fields and double encoding ---

pw_names="%25CSP.PasswordChange.cls %25csp.passwordchange.cls %25CSP.PASSWORDCHANGE.CLS %25CSP.PaSsWoRdChAnGe.cls %25CSP.Pass%77ordChange.cls %25CSP.Pass%2577ordChange.cls
%25CSP.UI.Portal.Dialog.ChangePassword.cls %25csp.ui.portal.dialog.changepassword.cls %25CSP.UI.PORTAL.DIALOG.CHANGEPASSWORD.CLS %25CSP.UI.Portal.Dialog.cHaNgEpAsSwOrD.cls %25CSP.UI.Portal.Dialog.Change%50assword.cls %25CSP.UI.Portal.Dialog.Change%2550assword.cls
_CSP.PasswordChange.cls _csp.passwordchange.cls _CSP.PASSWORDCHANGE.CLS _CSP.PaSsWoRdChAnGe.cls _CSP.Pass%77ordChange.cls _CSP.Pass%2577ordChange.cls
_CSP.UI.Portal.Dialog.ChangePassword.cls _csp.ui.portal.dialog.changepassword.cls _CSP.UI.PORTAL.DIALOG.CHANGEPASSWORD.CLS _CSP.UI.Portal.Dialog.cHaNgEpAsSwOrD.cls _CSP.UI.Portal.Dialog.Change%50assword.cls _CSP.UI.Portal.Dialog.Change%2550assword.cls"
for p in /csp/sc /ocudocket /ocudocket/api; do
  for v in $pw_names; do
    for full in "$p/$v" "$p/./$v" "$p//$v"; do
      req "$base$full?$marker=1" -H "$gate_ck"
      expect "password page GET $full" 404 refused
    done
  done
done
head -c 65536 /dev/zero | tr '\0' 'a' > "$tmp/body64k"
for full in /csp/sc/%25CSP.PasswordChange.cls /ocudocket/%25CSP.UI.Portal.Dialog.ChangePassword.cls /ocudocket/api/%25CSP.PasswordChange.cls /csp/sc/%25csp.passwordchange.cls /ocudocket/_CSP.PasswordChange.cls /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.cls /ocudocket/api/_CSP.PasswordChange.cls /ocudocket/api/_csp.ui.portal.dialog.changepassword.cls /csp/sc/_CSP.PasswordChange.cls; do
  req "$base$full?$marker=1" -H "$gate_ck" -X POST --data-binary @"$tmp/body64k"
  expect "password page POST with a 64 KB body $full" 404 refused
done
req "$base/csp/sc/%CSP.PasswordChange.cls?$marker=1" -H "$gate_ck"
if [ "$code" = 400 ] || [ "$code" = 000 ] || { [ "$code" = 404 ] && [ "$(hdr x-ocudocket-proxy)" = refused ]; }; then pass "the page with a bare percent sign is not passed (server answer $code, a malformed address)"; else fail "bare percent answered $code"; fi
req --http1.1 "$base/csp/sc/%CSP.PasswordChange.cls?$marker=1" -H "$gate_ck"
if [ "$code" = 400 ] || [ "$code" = 000 ] || { [ "$code" = 404 ] && [ "$(hdr x-ocudocket-proxy)" = refused ]; }; then pass "the same over HTTP/1.1 is not passed (server answer $code)"; else fail "bare percent over HTTP/1.1 answered $code"; fi
for q in IRISOldPassword=a CacheOldPassword=a IRISPassword=a IRISUsername=a CacheUsername=a "x=1&IRISPassword=a" irispassword=a "IRISP%61ssword=a" "IRISPassword" "a=1&IRISOldPassword"; do
  for p in /ocudocket/x /ocudocket/api/v1/status /csp/sc/_DeepSee.UserPortal.Home.zen /ocudocket/; do
    req "$base$p?$q&$marker=1" -H "$gate_ck"
    expect "password field in the query: $p?$q" 404 refused
  done
done
req "$base/ocudocket/x?note=IRISPassword&k=v" -H "$gate_ck"
if [ "$code" = 200 ]; then pass "a password name in a query value is not a password field"; else fail "a query value answered $code"; fi
for path in /ocudocket/a%2577b /csp/sc/%2525CSP.Broker.cls "/csp/sc/%25CSP.Broker.cls%2500" /ocudocket/x%252fy /csp/sc/_DeepSee.UserPortal.Home.zen%2500 "/csp/sc/%25ZEN.SVGComponent.svgPage.cls%2500" /ocudocket/%2e%2e/csp/sys/UtilHome.csp /ocudocket/x%5cy /ocudocket/x%00y /ocudocket/x%0ay /ocudocket/x%0d%0ay /ocudocket/x%7fy /csp/sc/_DeepSee.UserPortal.Home.zen%00; do
  req "$base$path?$marker=1" -H "$gate_ck"
  expect "double encoding or a dot segment: $path" 404 refused
done
req "$base/csp/sc/%25ZEN.SVGComponent.svgPage.cls?a=1" -H "$gate_ck"
if [ "$code" = 200 ]; then pass "the two allowed percent paths still pass once"; else fail "svgPage answered $code"; fi

iris_log=$(dc logs --no-log-prefix iris 2>/dev/null </dev/null)
if printf '%s\n' "$iris_log" | grep -q "$marker"; then fail "a refused password-page, password-field or double-encoding request reached the stand-in instance"; else pass "none of the password-page, password-field or double-encoding requests reached the stand-in instance"; fi

# --- 12. a refused request's body is read, so the next request on the same connection is answered correctly ---

python3 -I - "$https_port" "$gate_cookie" > "$tmp/keepalive.out" 2>&1 <<'PY'
import socket, ssl, sys

port = int(sys.argv[1])
cookie = sys.argv[2]
ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE
raw = socket.create_connection(("127.0.0.1", port), timeout=10)
conn = ctx.wrap_socket(raw, server_hostname="localhost")


def read_response():
    data = b""
    while b"\r\n\r\n" not in data:
        chunk = conn.recv(65536)
        if not chunk:
            return None, None, data
        data += chunk
    head, _, rest = data.partition(b"\r\n\r\n")
    lines = head.decode("latin-1").split("\r\n")
    status = int(lines[0].split()[1])
    headers = {}
    for line in lines[1:]:
        k, _, v = line.partition(":")
        headers[k.strip().lower()] = v.strip()
    length = int(headers.get("content-length", "0"))
    while len(rest) < length:
        chunk = conn.recv(65536)
        if not chunk:
            break
        rest += chunk
    return status, headers, rest


def send(method, path, body=b""):
    head = "%s %s HTTP/1.1\r\nHost: localhost:%d\r\nCookie: ocudocket_gate=%s\r\nContent-Length: %d\r\nContent-Type: application/octet-stream\r\n\r\n" % (
        method, path, port, cookie, len(body))
    conn.sendall(head.encode() + body)
    return read_response()


body = b"a" * 65536
results = []
for path in ("/csp/sc/%25CSP.PasswordChange.cls", "/ocudocket/%25csp.ui.portal.dialog.changepassword.cls"):
    status, headers, _ = send("POST", path, body)
    results.append((status, (headers or {}).get("x-ocudocket-proxy")))
    status, headers, payload = send("GET", "/")
    results.append((status, (headers or {}).get("location")))
    status, headers, payload = send("GET", "/ocudocket/x")
    results.append((status, b'"method":"GET"' in (payload or b"")))
print(results)
ok = results == [(404, "refused"), (302, "/ocudocket/"), (200, True)] * 2
print("OK" if ok else "BAD")
PY
if tail -n 1 "$tmp/keepalive.out" | grep -q '^OK$'; then
  pass "after a refused POST with a 64 KB body, the next requests on the same connection are answered correctly"
else
  fail "keep-alive after a refused body: $(tr '\n' ' ' < "$tmp/keepalive.out" | cut -c1-300)"
fi

# --- 13. the Origin ---

for path in /ocudocket/api/v1/x /ocudocket/api /csp/sc/%25CSP.Broker.cls; do
  # the broker takes only a dashboard's request state as a body
  case $path in
    /csp/sc/*) send=(--data-binary @"$tmp/bk/pass-00.body") ;;
    *) send=(-d x) ;;
  esac
  req "$base$path" -X POST -H "$gate_ck" -H "Origin: https://localhost:$https_port" "${send[@]}"
  if [ "$(iris_json origin)" = "http://localhost:$https_port" ]; then pass "Origin https://<own address> reaches the instance as http:// on $path"; else fail "Origin on $path: $(iris_json origin)"; fi
  for other in "http://localhost:$https_port" "https://other.example" "https://localhost" "https://localhost:$https_port.evil.example" "null"; do
    req "$base$path" -X POST -H "$gate_ck" -H "Origin: $other" "${send[@]}"
    if [ "$(iris_json origin)" = "$other" ]; then pass "any other Origin passes unchanged on $path ($other)"; else fail "Origin $other on $path became $(iris_json origin)"; fi
  done
done
req "$base/ocudocket/api/v1/x" -X POST -H "$gate_ck" -d x
if [ "$code" = 200 ] && [ "$(iris_json method)" = POST ] && [ "$(iris_json origin)" = "" ]; then pass "no Origin stays no Origin"; else fail "no Origin: status $code, origin '$(iris_json origin)'"; fi

# --- 14. the access log ---

req "$base/ocudocket/api/v1/x" -X POST -H "$gate_ck" -H 'Authorization: Bearer logtokenzz1' -d x
req "$base/_demo/gate" -X POST -H "X-OcuDocket-Gate: $gate_password"
access_log=$(dc exec -T caddy cat /data/access.log 2>/dev/null </dev/null)
if [ -n "$access_log" ] && printf '%s\n' "$access_log" | grep -q '/ocudocket/api/v1/x'; then pass "the access log records the requests"; else fail "the access log is empty"; fi
leak=""
for needle in "$gate_password" "$gate_cookie" logtokenzz1; do
  if printf '%s\n' "$access_log" | grep -q "$needle"; then leak=1; fi
done
if [ -z "$leak" ]; then pass "the access log holds no password, cookie value or token"; else fail "the access log holds a credential"; fi
if printf '%s\n' "$access_log" | grep -qi 'x-ocudocket-gate'; then fail "the access log names the gate's password header"; else pass "the access log does not hold the gate's password header"; fi

# --- 15. the aliases, and the certificate ---

req "https://www.localhost:$https_port/ocudocket/x?a=1&b=%2F"
if [ "$code" = 302 ] && [ "$(hdr location)" = 'https://localhost/ocudocket/x?a=1&b=%2F' ]; then pass "an alias name redirects 302 to the site's address"; else fail "alias answered $code, location $(hdr location)"; fi
issuer=$(printf '' | openssl s_client -connect "127.0.0.1:$https_port" -servername localhost 2>/dev/null | openssl x509 -noout -issuer 2>/dev/null)
case $issuer in *"Caddy Local Authority"*) pass "the certificate comes from Caddy's local authority" ;; *) fail "the certificate's issuer is: $issuer" ;; esac

# --- 16. the gateway, from the instance's network ---

fetch() { dc exec -T iris wget -S -O - -T 5 "$@" 2>&1 </dev/null; }
waited=0
while [ "$waited" -lt 60 ]; do
  out=$(fetch 'http://gateway:8090/zz-forecast')
  printf '%s' "$out" | grep -q 'HTTP/1.1 200' && break
  sleep 1
  waited=$((waited + 1))
done
out=$(fetch 'http://gateway:8090/zz-forecast?lat=1&lon=2')
if printf '%s' "$out" | grep -q 'HTTP/1.1 200' && printf '%s' "$out" | grep -q '"uri":"/zz-forecast?lat=1&lon=2"' && printf '%s' "$out" | grep -q '"host":"weather-stub"'; then
  pass "the gateway passes the forecast path with its query, to the weather source's own host name"
else
  fail "gateway forecast: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-300)"
fi
out=$(fetch 'http://gateway:8090/zz-forecast-down')
if printf '%s' "$out" | grep -q 'HTTP/1.1 503'; then pass "the upstream's 503 comes back through the gateway"; else fail "gateway 503: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-200)"; fi
for url in http://gateway:8090/ http://gateway:8090/other http://gateway:8090/zz-forec 'http://gateway:8090/zz-forecast/../x' http://gateway:8090/zz-forecast/../../x; do
  out=$(fetch "$url")
  if printf '%s' "$out" | grep -q 'HTTP/1.1 403'; then pass "the gateway refuses $url"; else fail "gateway $url: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-200)"; fi
done
out=$(dc exec -T iris wget -S -O - -T 5 --post-data x http://gateway:8090/zz-forecast 2>&1 </dev/null)
if printf '%s' "$out" | grep -q 'HTTP/1.1 403'; then pass "the gateway refuses a POST to the forecast path"; else fail "gateway POST: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-200)"; fi
for url in http://weather-stub:8080/zz-forecast http://192.0.2.1/ http://10.255.255.1/; do
  out=$(dc exec -T iris wget -S -O - -T 3 "$url" 2>&1 </dev/null)
  if printf '%s' "$out" | grep -q 'HTTP/1.1 [0-9]'; then fail "the instance's network reached $url"; else pass "the instance's network cannot reach $url"; fi
done
routes=$(dc exec -T iris cat /proc/net/route 2>/dev/null </dev/null)
if printf '%s\n' "$routes" | grep -q '^[a-z]'; then
  if printf '%s\n' "$routes" | awk 'NR > 1 && $2 == "00000000"' | grep -q .; then fail "the instance's container has a default route"; else pass "the instance's container has no default route, so no address outside its network is reachable"; fi
else
  fail "the instance's route table could not be read"
fi
glog=$(dc logs --no-log-prefix gateway 2>/dev/null </dev/null)
if printf '%s\n' "$glog" | grep -q '"status":200' && printf '%s\n' "$glog" | grep -q '"status":503' && printf '%s\n' "$glog" | grep -q '"status":403'; then pass "the gateway's access log holds the statuses (200, 503, 403)"; else fail "the gateway's log lacks a status"; fi
if printf '%s\n' "$glog" | grep -q '"uri":"/zz-forecast?lat=1&lon=2"'; then pass "the gateway's access log holds the path"; else fail "the gateway's log lacks the path"; fi
sig_out=$(printf '%s\n' "$glog" | python3 -I "$work/demo/host-signal.py" 2026-12-11T12:00:00Z 0 - 2>/dev/null)
sig_get() { printf '%s\n' "$sig_out" | python3 -I -c 'import json,sys; print(json.dumps(json.load(sys.stdin)[sys.argv[1]]))' "$1" 2>/dev/null; }
if [ "$(sig_get weatherLastOk)" != null ] && [ -n "$(sig_get weatherLastOk)" ] && [ "$(sig_get weatherFailedRun)" = 1 ] && [ "$(sig_get weatherFailedSince)" != null ] && [ "$(sig_get gatewayStartedAt)" = null ]; then
  pass "host-signal.py on the gateway's own log: a last 200, a run of 1 after it (the 503), and none of the gateway's refusals counted"
else
  fail "host-signal.py on the gateway's log: $sig_out"
fi

# --- 16b. the gateway's rule for the National Weather Service feed, and the slow answers ---

gateway_up() { # gateway_up <service>: the gateway with that DEMO_WEATHER_SERVICE, once it answers
  weather_service=$1
  write_env on
  dc up -d --force-recreate gateway >/dev/null 2>&1 </dev/null
  local w=0 o
  while [ "$w" -lt 60 ]; do
    o=$(fetch 'http://gateway:8090/zz-ready')
    printf '%s' "$o" | grep -q 'HTTP/1.1 [0-9]' && return 0
    sleep 1
    w=$((w + 1))
  done
  return 1
}
out=$(fetch 'http://gateway:8090/gridpoints/CTP/109,38')
if printf '%s' "$out" | grep -q 'HTTP/1.1 403'; then pass "the gateway's default rule refuses a National Weather Service path"; else fail "default rule, grid path: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-200)"; fi
if gateway_up nws; then
  for path in /gridpoints/CTP/109,38 /gridpoints/CTP/109,38/stations /stations/KMDT/observations/latest /stations/KAB/observations/latest /stations/K1B23/observations/latest; do
    out=$(fetch --header 'Accept: application/geo+json' "http://gateway:8090$path")
    if printf '%s' "$out" | grep -q 'HTTP/1.1 200' && printf '%s' "$out" | grep -q "\"uri\":\"$path\"" && printf '%s' "$out" | grep -q '"host":"weather-stub"' \
      && printf '%s' "$out" | grep -q '"agent":"OcuDocket (weather feed)"' && printf '%s' "$out" | grep -q '"accept":"application/geo+json"'; then
      pass "nws: the gateway passes GET $path with the generic User-Agent, the Accept header and the upstream's Host"
    else
      fail "nws $path: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-300)"
    fi
  done
  for path in '/gridpoints/CTP/109,38?a=1' '/gridpoints/CTP/109,38/stations?limit=3' '/gridpoints/CTP/110,38' '/gridpoints/LWX/109,38' /gridpoints/CTP/109,38/forecast \
    /gridpoints/CTP/109,38/ '/points/40.2,-76.9' /stations/AB/observations/latest /stations/ABCDEF/observations/latest '/stations/AB-C/observations/latest' \
    /stations//observations/latest /stations/KMDT/observations /stations/KMDT/observations/latest/x '/gridpoints/CTP/109,38/../x' /gridpoints/CTP/../109,38 \
    /zz-forecast /zz-forecast/x / /stations; do
    out=$(fetch "http://gateway:8090$path")
    if printf '%s' "$out" | grep -q 'HTTP/1.1 403'; then pass "nws: the gateway refuses $path"; else fail "nws $path: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-200)"; fi
  done
  out=$(dc exec -T iris wget -S -O - -T 5 --post-data x http://gateway:8090/gridpoints/CTP/109,38 2>&1 </dev/null)
  if printf '%s' "$out" | grep -q 'HTTP/1.1 403'; then pass "nws: the gateway refuses a POST to a passed path"; else fail "nws POST: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-200)"; fi
  out=$(dc exec -T iris wget -S -O - -T 5 --header 'X-HTTP-Method-Override: DELETE' http://gateway:8090/gridpoints/CTP/109,38 2>&1 </dev/null)
  if printf '%s' "$out" | grep -q 'HTTP/1.1 200'; then pass "nws: a method-override header changes nothing: the GET is passed as a GET"; else fail "nws override header: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-200)"; fi
  glog=$(dc logs --no-log-prefix gateway 2>/dev/null </dev/null)
  if printf '%s\n' "$glog" | grep -q '"status":403' && printf '%s\n' "$glog" | grep -q '"status":200'; then pass "nws: the gateway's access log holds the statuses (200, 403)"; else fail "nws: the gateway's log lacks a status"; fi
else
  fail "the gateway did not answer with DEMO_WEATHER_SERVICE=nws"
fi
if gateway_up other; then
  for path in /gridpoints/CTP/109,38 /zz-forecast /; do
    out=$(fetch "http://gateway:8090$path")
    if printf '%s' "$out" | grep -q 'HTTP/1.1 403'; then pass "any other DEMO_WEATHER_SERVICE: the gateway refuses $path"; else fail "other service $path: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-200)"; fi
  done
else
  fail "the gateway did not answer with another DEMO_WEATHER_SERVICE"
fi
if gateway_up ""; then
  out=$(fetch 'http://gateway:8090/zz-forecast?lat=1&lon=2')
  if printf '%s' "$out" | grep -q 'HTTP/1.1 200'; then pass "an empty DEMO_WEATHER_SERVICE keeps the forecast-path rule"; else fail "empty service, forecast: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-200)"; fi
else
  fail "the gateway did not answer with an empty DEMO_WEATHER_SERVICE"
fi

# Three requests that the instance answers after 65 s, started together: a screen path, an API path and a viewer path. Each must reach
# the client with the stand-in's own status and body (no proxy page, no 502 or 504 from a timeout).
instance_log_all() { dc logs --no-log-prefix iris 2>/dev/null </dev/null; }
# instance_log_has <label>: the stand-in logged a request that carried the header X-Zz-Echo with the label. instance_log_has_answer <label>:
# and answered it with a thousand bytes or more (the stand-in echoes the body it received).
instance_log_has() { instance_log_all | grep -q "\"$1\""; }
instance_log_has_answer() { instance_log_all | grep "\"$1\"" | grep -qE '"size":[0-9]{4,}'; }
slow_start=$SECONDS
slow_case() { # slow_case <name> <path> <status> <body>
  curl -sk --path-as-is -m 150 --resolve "localhost:$https_port:127.0.0.1" -H "$gate_ck" -D "$tmp/slow-$1.h" -o "$tmp/slow-$1.b" -w '%{http_code}' \
    "$base$2" > "$tmp/slow-$1.code" 2>/dev/null
}
slow_case screen /ocudocket/zz-slow &
slow_pid1=$!
slow_case api /ocudocket/api/zz-slow &
slow_pid2=$!
slow_case viewer /csp/sc/zzslow.js &
slow_pid3=$!
# The slow bodies run beside them: each stops sending after ten bytes of a body that announced a thousand.
slow_body_case() { # slow_body_case <name> <path>
  DEMO_GATE_PASSWORD="$gate_password" python3 -I "$work/demo/slow-body.py" --insecure "$base" "$2" > "$tmp/sb-$1.out" 2>&1
  echo $? > "$tmp/sb-$1.rc"
}
slow_body_case api "/ocudocket/api/zz-body" &
sb_pid1=$!
slow_body_case broker "/csp/sc/%25CSP.Broker.cls" &
sb_pid2=$!
slow_body_case data "/api/v1/chart/data" &
sb_pid3=$!
wait "$slow_pid1" "$slow_pid2" "$slow_pid3" "$sb_pid1" "$sb_pid2" "$sb_pid3"
slow_seconds=$((SECONDS - slow_start))
for row in 'screen|200|slow-1' 'api|201|slow-2' 'viewer|202|slow-3'; do
  kind=${row%%|*}
  rest=${row#*|}
  want_code=${rest%%|*}
  want_body=${rest#*|}
  got_code=$(cat "$tmp/slow-$kind.code" 2>/dev/null)
  got_body=$(cat "$tmp/slow-$kind.b" 2>/dev/null)
  if [ "$got_code" = "$want_code" ] && [ "$got_body" = "$want_body" ] && ! grep -qi '^x-ocudocket-proxy' "$tmp/slow-$kind.h" && [ "$slow_seconds" -ge 65 ]; then
    pass "slow answer: a $kind path answered after 65 s reaches the client with status $want_code and its own body ($slow_seconds s for the three)"
  else
    fail "slow answer, $kind path: status '$got_code' (wanted $want_code), body '$got_body' (wanted $want_body), $slow_seconds s"
  fi
done

# The slow bodies of the same stretch: each was cut at about 10 s.
for kind in api broker data; do
  if grep -q "^PASS slow-body " "$tmp/sb-$kind.out" 2>/dev/null && [ "$(cat "$tmp/sb-$kind.rc" 2>/dev/null)" = 0 ]; then
    pass "slow body: a body that stops arriving on the $kind path is cut by the proxy ($(cut -d' ' -f3- "$tmp/sb-$kind.out"))"
  else
    fail "slow body, $kind path: $(tr '\n' ' ' < "$tmp/sb-$kind.out" 2>/dev/null | cut -c1-200)"
  fi
done

# The caps: each is read from the Caddyfile. A body of exactly the cap passes (the stand-in echoes it in full); one byte more answers 413
# from the proxy and the stand-in never sees the request.
cap_of() { awk -v h="handle @$1 {" 'index($0, h) { f = 1 } f && /max_size/ { sub(/KiB/, "", $2); print $2 * 1024; exit }' "$root/demo/caddy/Caddyfile"; }
cap_body() { head -c "$1" /dev/zero | tr '\0' 'a' > "$tmp/cap.body"; }
for row in 'api|/ocudocket/api/zz-body|api|application/json' 'broker|/csp/sc/%25CSP.Broker.cls|broker|application/x-www-form-urlencoded'; do
  kind=${row%%|*}
  rest=${row#*|}
  path=${rest%%|*}
  rest=${rest#*|}
  cap=$(cap_of "${rest%%|*}")
  ctype=${rest#*|}
  if [ -z "$cap" ]; then fail "cap, $kind path: no max_size in the Caddyfile"; continue; fi
  cap_body "$cap"
  req "$base$path" -H "$gate_ck" -H "X-Zz-Echo: at-$kind" -X POST -H "Content-Type: $ctype" --data-binary @"$tmp/cap.body"
  if [ "$kind" = broker ]; then
    # no state of the dashboards is that long: a body of exactly the cap is read in full and refused by the rule, not cut by the cap
    if [ "$code" = 404 ] && [ "$(hdr x-ocudocket-proxy)" = refused ] && ! instance_log_has "at-$kind"; then pass "cap: a body of exactly $cap bytes on the broker path is read in full and answers 404 refused (it is no state of the dashboards)"; else fail "cap, broker path at $cap bytes: $code, proxy header '$(hdr x-ocudocket-proxy)'"; fi
  else
    if [ "$code" = 200 ] && ! has x-ocudocket-proxy && [ "$(wc -c < "$tmp/b" | tr -d ' ')" = "$cap" ]; then pass "cap: a body of exactly $cap bytes passes on the $kind path and the stand-in has all of it"; else fail "cap, $kind path at $cap bytes: $code, proxy header '$(hdr x-ocudocket-proxy)', $(wc -c < "$tmp/b" | tr -d ' ') bytes back"; fi
    if instance_log_has_answer "at-$kind"; then pass "cap, $kind path: the stand-in's log records its answer to the body of exactly the cap, in full"; else fail "cap, $kind path: the stand-in's log does not record the full answer"; fi
  fi
  cap_body $((cap + 1))
  req "$base$path" -H "$gate_ck" -H "X-Zz-Echo: over-$kind" -X POST -H "Content-Type: $ctype" --data-binary @"$tmp/cap.body"
  if [ "$code" = 413 ] && [ "$(wc -c < "$tmp/b" | tr -d ' ')" -lt 200 ]; then pass "cap: a body of $((cap + 1)) bytes answers 413 on the $kind path"; else fail "cap, $kind path over: $code"; fi
  if instance_log_has "over-$kind"; then fail "cap, $kind path: the stand-in saw the request over the cap"; else pass "cap, $kind path: the stand-in never saw the request over the cap"; fi
done
cap=$(cap_of supersetdata)
if [ -n "$cap" ]; then
  cap_body "$cap"
  req "$base/api/v1/chart/data" -H "$gate_ck" -X POST -H 'Content-Type: application/json' --data-binary @"$tmp/cap.body"
  expect "cap: chart data of exactly $cap bytes that is not a recorded request answers 404 from the proxy" 404 refused
  cap_body $((cap + 1))
  req "$base/api/v1/chart/data" -H "$gate_ck" -X POST -H 'Content-Type: application/json' --data-binary @"$tmp/cap.body"
  if [ "$code" = 413 ]; then pass "cap: chart data of $((cap + 1)) bytes answers 413"; else fail "cap, chart data over: $code"; fi
else
  fail "cap, chart data: no max_size in the Caddyfile"
fi

# The viewer's broker (DW-74): a sample of each kind of request state that the dashboards send (demo/broker-states.json) passes to the
# instance; every change of a sample that ci/tests/demo-broker-states-lib.py writes answers 404 from the proxy. Each request carries a
# header that the stand-in logs, because a query string never passes on this path.
broker_path='/csp/sc/%25CSP.Broker.cls'
broker_try() { # broker_try <label> <body file> [curl arguments]: a POST that the stand-in logs under the label
  local label=$1 file=$2
  shift 2
  req "$base$broker_path" -X POST -H "$gate_ck" -H "X-Zz-Echo: $label" --data-binary @"$file" "$@"
}
n_kinds=${bk_counts%% *}
n_changes=${bk_counts##* }
if [ "$n_kinds" = 21 ] && [ "$n_changes" -ge 1000 ]; then pass "the states file gives $n_kinds kinds of request state and $n_changes changed samples"; else fail "the states file gives '$bk_counts'"; fi
for f in "$tmp"/bk/pass-*.body; do
  n=${f##*/pass-}
  n=${n%.body}
  broker_try "state-$n" "$f"
  if [ "$code" = 200 ] && ! has x-ocudocket-proxy && instance_log_has "state-$n"; then pass "broker: a sample of request state kind $n passes to the instance"; else fail "broker, request state kind $n: $code $(hdr x-ocudocket-proxy)"; fi
done
refused=0
bad_rows=""
for f in "$tmp"/bk/refuse-*.body; do
  broker_try "changed-state" "$f"
  if [ "$code" = 404 ] && [ "$(hdr x-ocudocket-proxy)" = refused ] && [ "$(hdr cache-control)" = no-store ]; then
    refused=$((refused + 1))
  else
    bad_rows="$bad_rows ${f##*/}:$code"
  fi
done
if [ "$refused" = "$n_changes" ]; then pass "broker: each of $n_changes changed samples answers 404 refused with no-store"; else fail "broker: $refused of $n_changes changed samples were refused; passed:$(printf '%s' "$bad_rows" | cut -c1-300)"; fi
if instance_log_has changed-state; then fail "broker: a changed sample reached the stand-in"; else pass "broker: no changed sample reached the stand-in"; fi
# the same changes, one of each kind of change, by name, so that a red row says which
labels_ok=0
for want in 'a literal of the state followed by a space' 'a value outside what the slot or the list allows' 'left out' 'in the other order' 'one more field after the state' 'a statement as one more field' 'the state twice' 'replaced by another' 'a filter put in' 'a restriction put in' 'a class name put in' 'text typed into the portal.s search box' 'a final newline' 'an empty body' 'a statement as the whole body'; do
  if grep -lq -- "$want" "$tmp"/bk/refuse-*.label 2>/dev/null; then labels_ok=$((labels_ok + 1)); else fail "broker: no changed sample is labeled '$want'"; fi
done
if [ "$labels_ok" = 15 ]; then pass "broker: the changed samples include each of the 15 kinds of change by name"; fi
# a query string, a multipart body and any other content type answer 404, whatever the body
first_ok="$tmp/bk/pass-00.body"
req "$base$broker_path?k1=1" -X POST -H "$gate_ck" -H "X-Zz-Echo: shape-query" --data-binary @"$first_ok"
if [ "$code" = 404 ] && [ "$(hdr x-ocudocket-proxy)" = refused ] && ! instance_log_has shape-query; then pass "broker: a sample with a query string answers 404 refused and the stand-in never sees it"; else fail "broker, query string: $code $(hdr x-ocudocket-proxy)"; fi
req "$base$broker_path?" -X POST -H "$gate_ck" -H "X-Zz-Echo: shape-bare" --data-binary @"$first_ok"
if [ "$code" = 200 ] && instance_log_has shape-bare; then pass "broker: a sample with an empty query string passes"; else fail "broker, empty query string: $code"; fi
printf -- '--zzb\r\nContent-Disposition: form-data; name="k1"\r\n\r\n1\r\n--zzb--\r\n' > "$tmp/multipart.body"
req "$base$broker_path" -X POST -H "$gate_ck" -H "X-Zz-Echo: shape-multipart" -H 'Content-Type: multipart/form-data; boundary=zzb' --data-binary @"$tmp/multipart.body"
if [ "$code" = 404 ] && [ "$(hdr x-ocudocket-proxy)" = refused ] && ! instance_log_has shape-multipart; then pass "broker: a multipart body answers 404 refused and the stand-in never sees it"; else fail "broker, multipart: $code $(hdr x-ocudocket-proxy)"; fi
for ctype in 'application/json' 'text/plain' 'application/x-www-form-urlencoded; charset=UTF-8'; do
  req "$base$broker_path" -X POST -H "$gate_ck" -H "X-Zz-Echo: shape-type" -H "Content-Type: $ctype" --data-binary @"$first_ok"
  if [ "$code" = 404 ] && [ "$(hdr x-ocudocket-proxy)" = refused ]; then pass "broker: a sample with the content type '$ctype' answers 404 refused"; else fail "broker, content type '$ctype': $code $(hdr x-ocudocket-proxy)"; fi
done
req "$base$broker_path" -X POST -H "$gate_ck" -H "X-Zz-Echo: shape-type" -H 'Content-Type: application/x-www-form-urlencoded' -H 'Content-Type: text/plain' --data-binary @"$first_ok"
if [ "$code" = 404 ] && [ "$(hdr x-ocudocket-proxy)" = refused ]; then pass "broker: two content types in one request answer 404 refused"; else fail "broker, two content types: $code $(hdr x-ocudocket-proxy)"; fi
if instance_log_has shape-type; then fail "broker: a request with another content type reached the stand-in"; else pass "broker: no request with another content type reached the stand-in"; fi

# --- 17. networks: the instance is on the internal network only ---

nets=$(docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$(dc ps -q iris)" 2>/dev/null)
n=$(printf '%s' "$nets" | wc -w | tr -d ' ')
if [ "$n" = 1 ] && [ "$(docker network inspect -f '{{.Internal}}' $nets 2>/dev/null)" = true ]; then pass "the instance's service sits on one network, and it is internal"; else fail "the instance's networks: $nets"; fi
if [ -z "$(docker port "$(dc ps -q iris)" 2>/dev/null)" ]; then pass "the instance's service publishes no host port"; else fail "the instance's service publishes a port"; fi
wnets=$(docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$(dc ps -q weather-stub)" 2>/dev/null)
case $wnets in *inside*) fail "the stand-in weather source is on the instance's network" ;; *) pass "the stand-in weather source is not on the instance's network" ;; esac

# --- 17b. the host signal: the one file of demo/state/ the proxy serves, and only with the gate cookie ---

outside_body='{"written": "2026-12-11T11:59:00Z", "alerts": 0, "gatewayStartedAt": null, "weatherLastOk": null, "weatherFailedRun": 0, "weatherFailedSince": null}'
printf '%s\n' "$outside_body" > "$work/demo/state/outside.json"
printf 'space\n' > "$work/demo/state/alerts.active"
printf '4242\n' > "$work/demo/state/host-check.lock"
printf '%s\n' "$outside_body" > "$work/demo/state/outside.json.bak"
req "$base/_demo/outside.json"
expect "gate on, no cookie: /_demo/outside.json is 404 from the proxy, like an unknown file" 404 refused
req "$base/_demo/outside.json" -H "Cookie: ocudocket_gate=wrong$gate_cookie"
expect "gate on, a wrong cookie: /_demo/outside.json is 404" 404 refused
req "$base/_demo/outside.json" -H "Cookie: ocudocket_gate=${gate_cookie%?}"
expect "gate on, a prefix of the cookie: /_demo/outside.json is 404" 404 refused
req "$base/_demo/outside.json" -H "Cookie: ocudocket_gate="
expect "gate on, an empty cookie: /_demo/outside.json is 404" 404 refused
req "$base/_demo/outside.json" -H "Authorization: Basic $(printf 'u:%s' "$gate_password" | base64)"
expect "gate on, the password but no cookie: /_demo/outside.json is 404" 404 refused
settle 200 "$base/_demo/outside.json" -H "$gate_ck"
if [ "$code" = 200 ] && [ "$(hdr cache-control)" = no-store ] && [ "$body" = "$outside_body" ] && ! has x-ocudocket-proxy && [ "$(hdr content-type)" != "" ]; then pass "gate on, the right cookie: /_demo/outside.json is 200, no-store, the file as written"; else fail "outside.json with the cookie: $code '$(hdr cache-control)' '$body'"; fi
req -I "$base/_demo/outside.json" -H "$gate_ck"
if [ "$code" = 200 ] && [ "$(hdr cache-control)" = no-store ]; then pass "HEAD with the right cookie: 200, no-store"; else fail "outside.json HEAD answered $code"; fi
req "$base/_demo/outside.json" -X POST -H "$gate_ck" -d x
expect "POST to /_demo/outside.json with the cookie is 404" 404 refused
for path in /_demo/alerts.active /_demo/host-check.lock /_demo/outside.json.bak /_demo/outside.json/ /_demo/daily-install /_demo/alerts.log /_demo/state/outside.json /_demo/../state/alerts.active /_demo/outside.js; do
  req "$base$path?$marker=1" -H "$gate_ck"
  expect "another state file with the right cookie: $path is 404" 404 refused
done
iris_log=$(dc logs --no-log-prefix iris 2>/dev/null </dev/null)
if printf '%s\n' "$iris_log" | grep -q "$marker"; then fail "a request for a state file reached the stand-in instance"; else pass "no request for a state file reached the stand-in instance"; fi

# --- 18. the gate off, and every value that keeps it on ---

up_caddy() {
  dc up -d caddy >/dev/null 2>&1 </dev/null
  local w=0
  while [ "$w" -lt 30 ]; do
    req "$base/_demo/gate.html"
    [ "$code" = 200 ] && return 0
    sleep 1
    w=$((w + 1))
  done
  return 1
}
write_env off
if up_caddy; then
  req "$base/ocudocket/"
  if [ "$code" = 200 ] && ! has x-ocudocket-proxy; then pass "DEMO_GATE=off: a page passes with no cookie"; else fail "gate off, page: $code"; fi
  req "$base/ocudocket/api/v1/status" -X POST -d x
  if [ "$code" = 200 ] && ! has x-ocudocket-proxy; then pass "DEMO_GATE=off: an API POST passes with no cookie"; else fail "gate off, API: $code"; fi
  req "$base/csp/sc/%25CSP.Broker.cls" -X POST --data-binary @"$tmp/bk/pass-00.body"
  if [ "$code" = 200 ]; then pass "DEMO_GATE=off: the broker passes a dashboard's request state with no cookie"; else fail "gate off, broker: $code"; fi
  req "$base/csp/sys/UtilHome.csp"
  expect "DEMO_GATE=off: the allow-list is unchanged" 404 refused
  req "$base/csp/sc/%25CSP.PasswordChange.cls"
  expect "DEMO_GATE=off: the password page is still refused" 404 refused
  req "$base/_demo/outside.json"
  expect "DEMO_GATE=off, no cookie: /_demo/outside.json is 404 from the proxy" 404 refused
  req "$base/_demo/outside.json" -H "Cookie: ocudocket_gate=wrong$gate_cookie"
  expect "DEMO_GATE=off, a wrong cookie: /_demo/outside.json is 404" 404 refused
  settle 200 "$base/_demo/outside.json" -H "$gate_ck"
  if [ "$code" = 200 ] && [ "$(hdr cache-control)" = no-store ] && [ "$body" = "$outside_body" ] && ! has x-ocudocket-proxy; then pass "DEMO_GATE=off, the right cookie: /_demo/outside.json is 200, no-store, the file"; else fail "gate off, outside.json with the cookie: $code '$(hdr cache-control)'"; fi
  req "$base/_demo/gate" -X POST -H "X-OcuDocket-Gate: $gate_password"
  expect "DEMO_GATE=off: the gate password still answers 204, as the outside check's sign-in needs" 204 none
  if [ "$(hdr set-cookie)" = "ocudocket_gate=$gate_cookie; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=2592000" ]; then pass "DEMO_GATE=off: the gate password still sets the cookie"; else fail "gate off, the cookie: '$(hdr set-cookie)'"; fi
  if DEMO_GATE_PASSWORD="" bash "$work/demo/check-exposure.sh" --insecure "$base" >"$tmp/exposure-off.out" 2>&1; then pass "DEMO_GATE=off: check-exposure.sh passes with no password"; else fail "check-exposure.sh with the gate off: $(grep '^FAIL' "$tmp/exposure-off.out" | head -n 2 | tr '\n' ' ')"; fi
else
  fail "the proxy did not come back after DEMO_GATE=off"
fi
for v in on OFF Off no false 0 ""; do
  write_env "$v"
  if up_caddy; then
    req "$base/ocudocket/"
    expect "DEMO_GATE='$v' keeps the gate on" 200 gate
  else
    fail "the proxy did not come back for DEMO_GATE='$v'"
  fi
done
sed -i.bak '/^DEMO_GATE=/d' "$work/demo/.env"
if up_caddy; then
  req "$base/ocudocket/"
  expect "no DEMO_GATE value keeps the gate on" 200 gate
else
  fail "the proxy did not come back with no DEMO_GATE value"
fi

# --- 19. an empty secret opens nothing ---

{
  printf 'DEMO_SITE=localhost\nDEMO_ALIASES=www.localhost\nDEMO_GATE=on\nDEMO_GATE_PASSWORD=\nDEMO_GATE_COOKIE=\n'
  printf 'DEMO_WEATHER_UPSTREAM=http://weather-stub:8080\nDEMO_WEATHER_PATH=/zz-forecast\n'
} > "$work/demo/.env"
if up_caddy; then
  req "$base/_demo/gate" -X POST -H "X-OcuDocket-Gate;"
  if [ "$code" = 403 ] && ! has set-cookie; then pass "empty secrets: an empty password does not open the gate"; else fail "empty secrets, empty password: $code"; fi
  req "$base/ocudocket/" -H "Cookie: ocudocket_gate="
  expect "empty secrets: an empty cookie does not pass the gate" 200 gate
  req "$base/_demo/outside.json" -H "Cookie: ocudocket_gate="
  expect "empty secrets: an empty cookie does not open /_demo/outside.json" 404 refused
else
  fail "the proxy did not come back with empty secrets"
fi
write_env on
up_caddy >/dev/null

# --- 19b. (QA) the cookie among a browser's other cookies, the refusals' cache header, the plain-HTTP port, the proxy's file names ---

req "$base/ocudocket/" -H "Cookie: CSPSESSIONID-x=1; ocudocket_gate=$gate_cookie; other=2"
if [ "$code" = 200 ] && [ "$(iris_json method)" = GET ] && ! has x-ocudocket-proxy; then pass "the gate cookie in the middle of other cookies opens the gate"; else fail "cookie in the middle answered $code"; fi
req "$base/ocudocket/" -H "Cookie: ocudocket_gate=$gate_cookie; CSPSESSIONID-x=1"
if [ "$code" = 200 ] && ! has x-ocudocket-proxy; then pass "the gate cookie first among other cookies opens the gate"; else fail "cookie first answered $code"; fi
req "$base/ocudocket/api/v1/x" -X POST -H "Cookie: CSPSESSIONID-x=1; ocudocket_gate=$gate_cookie" -d x
if [ "$code" = 200 ] && [ "$(iris_json method)" = POST ] && ! has x-ocudocket-proxy; then pass "an API POST with the gate cookie among other cookies passes"; else fail "API POST with other cookies answered $code"; fi
req "$base/ocudocket/" -H "Cookie: xocudocket_gate=$gate_cookie"
expect "a cookie whose name only ends with the gate's name does not open the gate" 200 gate
req "$base/ocudocket/" -H "Cookie: other=ocudocket_gate=$gate_cookie"
expect "the gate's value inside another cookie's value does not open the gate" 200 gate

req "$base/csp/sys/UtilHome.csp"
if [ "$(hdr cache-control)" = no-store ]; then pass "a 404 refusal is no-store"; else fail "404 refusal cache-control '$(hdr cache-control)'"; fi
req "$base/ocudocket/api/v1/status"
if [ "$code" = 403 ] && [ "$(hdr cache-control)" = no-store ]; then pass "the gate's 403 for an API call is no-store"; else fail "gate 403 cache-control '$(hdr cache-control)' ($code)"; fi
req "$base/_demo/gate" -X POST -H "X-OcuDocket-Gate: wrong"
if [ "$code" = 403 ] && [ "$(hdr cache-control)" = no-store ]; then pass "a wrong password's 403 is no-store"; else fail "wrong password cache-control '$(hdr cache-control)' ($code)"; fi
req "$base/_demo/gate" -X POST -H "X-OcuDocket-Gate: $gate_password"
if [ "$code" = 204 ] && [ "$(hdr cache-control)" = no-store ]; then pass "the right password's 204 is no-store"; else fail "right password cache-control '$(hdr cache-control)' ($code)"; fi
req "$base/ocudocket/"
if [ "$(hdr cache-control)" = no-cache ] && ! printf '%s\n' "$hdrs" | grep -qi '^cache-control:.*no-store'; then pass "the gate page is no-cache and not no-store"; else fail "gate page cache-control '$(hdr cache-control)'"; fi

for path in /_demo/pages/install.html /_demo/pages/fresh.html /_demo/pages/busy.html /_demo/pages/ /_demo/pages /_demo/fresh.js.bak /_demo/ /_demo /_demo/fonts/ /_demo/.env /_demo/Caddyfile /_demo/gate.html.bak /_demo/gate.json /_demo/fonts/gate.html /_demo/fonts/..%2fgate.html /_demo//gate.html; do
  req "$base$path?$marker=1"
  expect "the proxy's own files: $path is not a file it serves" 404 refused
done

plain=$(curl -s -o /dev/null -m 20 --resolve "localhost:$http_port:127.0.0.1" -D - "http://localhost:$http_port/ocudocket/x?a=1" 2>/dev/null | tr -d '\r')
plain_code=$(printf '%s\n' "$plain" | sed -n '1s/^HTTP[^ ]* \([0-9]*\).*/\1/p')
plain_loc=$(printf '%s\n' "$plain" | sed -n 's/^[Ll]ocation: *//p' | head -n 1)
case $plain_code:$plain_loc in
  30[78]:https://localhost*/ocudocket/x?a=1) pass "the plain-HTTP port redirects to the https address ($plain_code)" ;;
  *) fail "plain-HTTP port answered $plain_code, location '$plain_loc'" ;;
esac
iris_log=$(dc logs --no-log-prefix iris 2>/dev/null </dev/null)
if printf '%s\n' "$iris_log" | grep -q "$marker"; then fail "a request for the proxy's own files or the refused names reached the stand-in instance"; else pass "none of the proxy-file probes reached the stand-in instance"; fi

# --- 19c. the proxy's pages (Story 18.3) ---

marker_file=$work/demo/state/daily-install
down_file=$work/demo/tests/stub/down
instance_log() { dc logs --no-log-prefix iris 2>/dev/null </dev/null; }

# The instance answers 502, 503 or 504 on a page path: the short form, at that address. Any other status passes.
req "$base/ocudocket/zz-503" -H "$gate_ck"
page_row "a page path, the instance answers 503: the short form" 503 fresh
req -I "$base/ocudocket/zz-503" -H "$gate_ck"
page_row "a page path, HEAD, the instance answers 503: the short form" 503 fresh head
req "$base/ocudocket/zz-502" -H "$gate_ck"
page_row "a page path, the instance answers 502: the short form" 503 fresh
req "$base/ocudocket/zz-504" -H "$gate_ck"
page_row "a page path, the instance answers 504: the short form" 503 fresh
req "$base/ocudocket/zz-500" -H "$gate_ck"
page_row "a page path, the instance answers 500: the short form" 503 fresh
req -I "$base/ocudocket/zz-500" -H "$gate_ck"
page_row "a page path, HEAD, the instance answers 500: the short form" 503 fresh head
req "$base/ocudocket/api/zz-500" -H "$gate_ck"
if [ "$code" = 500 ] && ! has x-ocudocket-proxy && [ "$body" = "Internal API" ]; then pass "an API path answered 500 by the instance passes unchanged, with no proxy page"; else fail "an API 500 answered $code, proxy header '$(hdr x-ocudocket-proxy)'"; fi
req "$base/ocudocket/api/zz-500" -H "$gate_ck" -X POST -d x
if [ "$code" = 500 ] && ! has x-ocudocket-proxy && [ "$body" = "Internal API" ]; then pass "a POST to the API answered 500 passes unchanged, with no proxy page"; else fail "an API POST 500 answered $code, proxy header '$(hdr x-ocudocket-proxy)'"; fi
req "$base/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=a&zz=err500" -H "$gate_ck"
if [ "$code" = 500 ] && ! has x-ocudocket-proxy && [ "$body" = "Internal viewer" ]; then pass "a viewer path answered 500 by the instance passes unchanged, with no proxy page"; else fail "a viewer 500 answered $code, proxy header '$(hdr x-ocudocket-proxy)'"; fi
req "$base/ocudocket/zz-403" -H "$gate_ck"
if [ "$code" = 403 ] && ! has x-ocudocket-proxy && [ "$body" = Forbidden ]; then pass "a 403 from /ocudocket/ is unchanged: no busy page"; else fail "a 403 from /ocudocket/ answered $code, proxy header '$(hdr x-ocudocket-proxy)'"; fi

# An API path keeps the status it gets, and no page.
req "$base/ocudocket/api/zz-503" -H "$gate_ck"
if [ "$code" = 503 ] && ! has x-ocudocket-proxy && [ "$(iris_json error)" = unavailable ]; then pass "an API path answered 503 by the instance passes with its own body and no page"; else fail "API 503 answered $code, proxy header '$(hdr x-ocudocket-proxy)'"; fi
req "$base/ocudocket/api/zz-403" -H "$gate_ck"
if [ "$code" = 403 ] && ! has x-ocudocket-proxy && [ "$body" = Forbidden ]; then pass "a 403 from /ocudocket/api is unchanged: no busy page"; else fail "API 403 answered $code, proxy header '$(hdr x-ocudocket-proxy)'"; fi
req "$base/ocudocket/api/zz-503" -H "$gate_ck" -X POST -d x
if [ "$code" = 503 ] && ! has x-ocudocket-proxy; then pass "a POST to the API answered 503 passes with no page"; else fail "API POST 503 answered $code"; fi

# A 403 from a viewer path is the busy page, whatever the method; the gate's own 403 and any other 403 are not.
for path in "/csp/sc/_DeepSee.UserPortal.Home.zen?zz=busy" "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=a&zz=busy" "/csp/sc/ZEN_Utils.js?zz=busy" "/csp/sc/DeepSee_Component_SVG.css?zz=busy" "/csp/sc/%25ZEN.SVGComponent.svgPage.cls?zz=busy" "/csp/sc/images/spacer.gif?zz=busy"; do
  req "$base$path" -H "$gate_ck"
  page_row "a viewer path answering 403: the busy page ($path)" 503 busy
done
req -I "$base/csp/sc/ZEN_Utils.js?zz=busy" -H "$gate_ck"
page_row "a viewer script, HEAD, answering 403: the busy page" 503 busy head
# The platform answers a page session that needs a license unit, when none is free, with 503 (measured on a real stack, Story 18.8).
for path in "/csp/sc/_DeepSee.UserPortal.Home.zen?zz=busy503" "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=a&zz=busy503" "/csp/sc/%25ZEN.SVGComponent.svgPage.cls?zz=busy503"; do
  req "$base$path" -H "$gate_ck"
  page_row "a viewer path answering 503: the busy page ($path)" 503 busy
done
req "$base/ocudocket/api/zz-503" -H "$gate_ck"
if [ "$code" = 503 ] && ! has x-ocudocket-proxy; then pass "a 503 from the API is still bare, with no busy page"; else fail "API 503 after the viewer rule answered $code"; fi
req "$base/csp/sc/%25CSP.Broker.cls" -X POST -H "$gate_ck" -H 'X-Zz-Busy: 1' --data-binary @"$tmp/bk/pass-00.body"
page_row "the broker, POST, answering 403: the busy page" 503 busy
req "$base/csp/sc/ZEN_Utils.js?other=1" -H "$gate_ck"
if [ "$code" = 200 ] && ! has x-ocudocket-proxy; then pass "a viewer path the instance answers 200 passes"; else fail "viewer 200 answered $code"; fi
req "$base/ocudocket/api/v1/status"
if [ "$code" = 403 ] && [ "$(hdr x-ocudocket-proxy)" = refused ] && [ "$body" = Forbidden ]; then pass "the gate's own 403 for an API call is unchanged: not the busy page"; else fail "gate 403 answered $code, proxy header '$(hdr x-ocudocket-proxy)'"; fi
req "$base/_demo/gate" -X POST -H "X-OcuDocket-Gate: wrong"
if [ "$code" = 403 ] && [ "$(hdr x-ocudocket-proxy)" = refused ] && [ "$body" = Forbidden ]; then pass "a wrong password's 403 is unchanged: not the busy page"; else fail "wrong password answered $code"; fi
req "$base/csp/sc/_DeepSee.UserPortal.Home.zen?zz=busy"
expect "gate on, no cookie, a viewer path the instance would refuse: the gate page, never the busy page" 200 gate

# The marker: the long form, the minutes from DEMO_INSTALL_MINUTES, and the instance is not asked.
install_minutes=7
write_env on
up_caddy >/dev/null
imarker=zzinst$(secret 8)
: > "$marker_file"
settle 503 "$base/ocudocket/settle-$imarker" -H "$gate_ck"
req "$base/ocudocket/$imarker" -H "$gate_ck"
page_row "the marker set, a page path: the long form" 503 install
if printf '%s' "$body" | grep -E '<p>' | grep -qE '(^|[^0-9])7([^0-9]|$)' && ! printf '%s' "$body" | grep -q '{{'; then pass "  the long form shows 7 minutes, from DEMO_INSTALL_MINUTES, rendered"; else fail "  the long form's minutes: $(printf '%s' "$body" | grep '<p>')"; fi
req -I "$base/ocudocket/$imarker" -H "$gate_ck"
page_row "the marker set, a page path, HEAD: the long form" 503 install head
req "$base/ocudocket/" -H "$gate_ck"
page_row "the marker set, /ocudocket/: the long form" 503 install
req "$base/ocudocket/zz-503" -H "$gate_ck"
page_row "the marker set, a page path the instance would answer 503: the long form, not the short form" 503 install
req "$base/ocudocket/zz-403" -H "$gate_ck"
page_row "the marker set, a page path the instance would answer 403: the long form" 503 install
req "$base/ocudocket/$imarker"
expect "gate on, no cookie, the marker set: the gate page, never the long form" 200 gate
req "$base/ocudocket/api/v1/x?$imarker=1" -H "$gate_ck"
if [ "$code" = 200 ] && [ "$(iris_json method)" = GET ] && ! has x-ocudocket-proxy; then pass "the marker set: an API path still reaches the instance"; else fail "API with the marker answered $code"; fi
req "$base/ocudocket/api/zz-503" -H "$gate_ck"
if [ "$code" = 503 ] && ! has x-ocudocket-proxy; then pass "the marker set: an API path gets the instance's own status and no page"; else fail "API 503 with the marker answered $code"; fi
req "$base/csp/sc/ZEN_Utils.js?zz=busy" -H "$gate_ck"
page_row "the marker set, a viewer path answering 403: the busy page" 503 busy
req "$base/csp/sc/ZEN_Utils.js" -H "$gate_ck"
if [ "$code" = 200 ] && ! has x-ocudocket-proxy; then pass "the marker set: a viewer path still reaches the instance"; else fail "viewer with the marker answered $code"; fi
req "$base/ocudocket/x.html?$imarker=1" -X POST -H "$gate_ck" -d x
expect "the marker set: POST to a page path is still 404 refused" 404 refused
if instance_log | grep -q "/ocudocket/$imarker"; then fail "a page request reached the instance while the marker was set"; else pass "no page request reached the instance while the marker was set"; fi
for spec in 2:2 99:99 1:3 100:3 007:3 abc:3 -5:3 :3; do
  install_minutes=${spec%%:*}
  write_env on
  up_caddy >/dev/null
  settle 503 "$base/ocudocket/" -H "$gate_ck"
  shown=$(printf '%s' "$body" | grep '<p>' | sed -n 's/[^0-9]*\([0-9][0-9]*\).*/\1/p')
  if [ "$shown" = "${spec##*:}" ]; then pass "DEMO_INSTALL_MINUTES='${spec%%:*}' shows ${spec##*:} minutes"; else fail "DEMO_INSTALL_MINUTES='${spec%%:*}' shows '$shown', wanted ${spec##*:}"; fi
done
sed -i.bak '/^DEMO_INSTALL_MINUTES=/d' "$work/demo/.env"
up_caddy >/dev/null
settle 503 "$base/ocudocket/" -H "$gate_ck"
if [ "$(printf '%s' "$body" | grep '<p>' | sed -n 's/[^0-9]*\([0-9][0-9]*\).*/\1/p')" = 3 ]; then pass "no DEMO_INSTALL_MINUTES value shows 3 minutes"; else fail "no value did not show 3 minutes"; fi
rm -f "$marker_file"
settle 200 "$base/ocudocket/$imarker" -H "$gate_ck"
if [ "$code" = 200 ] && [ "$(iris_json method)" = GET ] && ! has x-ocudocket-proxy; then pass "the marker removed: the page path reaches the instance again, with no restart of the proxy"; else fail "after the marker went, a page answered $code"; fi
if instance_log | grep -q "/ocudocket/$imarker"; then pass "the instance's log holds the request made after the marker went"; else fail "the instance's log lacks the request made after the marker went"; fi

# The instance answers 503 to everything (the stand-in's down file): the short form for a page, the instance's status for the rest.
: > "$down_file"
settle 503 "$base/ocudocket/zz-down" -H "$gate_ck"
page_row "the instance answers 503 to everything, a page path: the short form" 503 fresh
req "$base/ocudocket/api/v1/x" -H "$gate_ck"
if [ "$code" = 503 ] && ! has x-ocudocket-proxy; then pass "the instance answers 503 to everything: an API path gets that 503 and no page"; else fail "API with the instance down answered $code"; fi
req "$base/ocudocket/sign-in.json" -H "$gate_ck"
page_row "the instance answers 503 to everything, sign-in.json: the short form" 503 fresh
req "$base/ocudocket/apiary" -H "$gate_ck"
page_row "(QA) the instance answers 503 to everything, /ocudocket/apiary (a name that only starts with api): a page path, the short form" 503 fresh
req "$base/ocudocket/api-view?a=1" -H "$gate_ck"
page_row "(QA) the instance answers 503 to everything, /ocudocket/api-view with a query: a page path, the short form" 503 fresh
req "$base/csp/sc/ZEN_Utils.js" -H "$gate_ck"
page_row "the instance answers 503 to everything: a viewer path gets the dashboards-busy page, the one 503 a viewer path cannot tell from a full license" 503 busy
rm -f "$down_file"
settle 200 "$base/ocudocket/zz-up" -H "$gate_ck"
if [ "$code" = 200 ] && ! has x-ocudocket-proxy; then pass "the instance answering again: the page path passes"; else fail "after the stand-in answered again, a page path answered $code"; fi

# --- 19d. the outside check against the stand-ins (Story 18.6) ---

status_file=$work/demo/tests/stub/status.json
printf '{"data":{"stateVersion":"1","capturedAt":"2026-12-11T11:00:00Z","resetNumber":1,"startsFreshAt":null,"serverTime":"2026-12-11T12:00:00Z","features":[]}}\n' > "$status_file"
printf '{"written": "2026-12-11T11:59:00Z", "alerts": 0, "gatewayStartedAt": null, "weatherLastOk": null, "weatherFailedRun": 0, "weatherFailedSince": null}\n' > "$work/demo/state/outside.json"
rm -f "$work/demo/state/alerts.active" "$work/demo/state/host-check.lock" "$work/demo/state/outside.json.bak"
settle 200 "$base/ocudocket/api/v1/status" -H "$gate_ck"
settle 200 "$base/_demo/outside.json" -H "$gate_ck"
oc() { DEMO_GATE_PASSWORD="$gate_password" DEMO_OUTSIDE_PAUSE=0 DEMO_OUTSIDE_TIMEOUT=5 python3 -I "$work/demo/outside-check.py" --insecure --no-superset "$base" > "$tmp/oc.out" 2> "$tmp/oc.err"; oc_rc=$?; }
oc_line() { grep -E "^[A-Z]+ $1( |$)" "$tmp/oc.out" | head -n 1 | cut -d' ' -f1; }
oc
if [ "$oc_rc" -eq 0 ] && [ "$(for c in gate page sign-in status saved-copy host-signal host-check host-alerts; do oc_line $c; done | tr '\n' ' ')" = "PASS PASS PASS PASS PASS PASS PASS PASS " ] && [ "$(oc_line weather)" = SKIP ] && [ "$(for c in task-checks decisions reading; do oc_line $c; done | tr '\n' ' ')" = "SKIP SKIP SKIP " ] && grep -qx 'alerts=0' "$tmp/oc.out"; then
  pass "outside-check.py against the proxy and the stand-ins: PASS for the eight checks, SKIP weather and the three figure checks (no area is listed), exit 0"
else
  fail "outside-check.py, all well: exit $oc_rc, $(tr '\n' '|' < "$tmp/oc.out" | cut -c1-400) $(head -c 200 "$tmp/oc.err")"
fi
if grep -qF -e "$gate_password" -e "$gate_cookie" -e StubPassw0rd -e stubaccess "$tmp/oc.out" "$tmp/oc.err"; then fail "outside-check.py printed a secret"; else pass "outside-check.py prints no gate password, cookie, shared password or token"; fi
: > "$down_file"
settle 503 "$base/ocudocket/zz-oc-down" -H "$gate_ck" >/dev/null
oc
if [ "$oc_rc" -eq 1 ] && [ "$(oc_line page)" = ALERT ] && [ "$(oc_line sign-in)" = SKIP ] && [ "$(oc_line status)" = SKIP ] && [ "$(oc_line saved-copy)" = SKIP ] && [ "$(oc_line host-signal)" = PASS ] && [ "$(oc_line gate)" = PASS ]; then
  pass "outside-check.py with the instance down: ALERT page after the proxy's short page, the instance checks SKIP, the proxy's own signal still read, exit 1"
else
  fail "outside-check.py, instance down: exit $oc_rc, $(tr '\n' '|' < "$tmp/oc.out" | cut -c1-400)"
fi
rm -f "$down_file"
settle 200 "$base/ocudocket/zz-oc-up" -H "$gate_ck" >/dev/null
DEMO_GATE_PASSWORD="$gate_password" DEMO_OUTSIDE_PAUSE=0 DEMO_OUTSIDE_TIMEOUT=5 python3 -I "$work/demo/outside-check.py" "$base" > "$tmp/oc-strict.out" 2> "$tmp/oc-strict.err"
oc_strict_rc=$?
if [ "$oc_strict_rc" -eq 1 ] && grep -q '^ALERT page ' "$tmp/oc-strict.out" && ! grep -qE '^PASS (sign-in|status)' "$tmp/oc-strict.out"; then
  pass "outside-check.py without --insecure refuses the proxy's local certificate: ALERT page, exit 1"
else
  fail "outside-check.py without --insecure: exit $oc_strict_rc, $(tr '\n' '|' < "$tmp/oc-strict.out" | cut -c1-300)"
fi
# signal_aged <seconds>: the signal file, written that many seconds before this machine's clock. With the install marker the status
# call is skipped, so host-check compares the signal with the Date header of the proxy's answer, which comes from the same clock.
signal_aged() {
  printf '{"written": "%s", "alerts": 0, "gatewayStartedAt": null, "weatherLastOk": null, "weatherFailedRun": 0, "weatherFailedSince": null}\n' "$(python3 -I -c 'import sys, time; print(time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() - int(sys.argv[1]))))' "$1")" > "$work/demo/state/outside.json"
}
: > "$marker_file"
signal_aged 0
settle 503 "$base/ocudocket/zz-oc-marker" -H "$gate_ck" >/dev/null
oc
if [ "$oc_rc" -eq 0 ] && [ "$(oc_line page)" = PASS ] && [ "$(oc_line sign-in)" = SKIP ] && [ "$(oc_line status)" = SKIP ] && [ "$(oc_line saved-copy)" = SKIP ] && [ "$(oc_line host-signal)" = PASS ] && [ "$(oc_line host-check)" = PASS ] && [ "$(oc_line host-alerts)" = PASS ]; then
  pass "outside-check.py with the daily install's marker: SKIP for sign-in, status and saved-copy, host-check read against the proxy's Date header, no alert, exit 0"
else
  fail "outside-check.py, install marker: exit $oc_rc, $(tr '\n' '|' < "$tmp/oc.out" | cut -c1-400)"
fi
signal_aged 3600
oc
if [ "$oc_rc" -eq 1 ] && [ "$(oc_line host-check)" = ALERT ] && [ "$(oc_line host-signal)" = PASS ] && [ "$(oc_line host-alerts)" = PASS ] && grep -qx 'alerts=1' "$tmp/oc.out"; then
  pass "outside-check.py with the daily install's marker and a signal an hour old: ALERT host-check against the real proxy's Date header, exit 1"
else
  fail "outside-check.py, install marker, a signal an hour old: exit $oc_rc, $(tr '\n' '|' < "$tmp/oc.out" | cut -c1-400)"
fi
rm -f "$marker_file"
settle 200 "$base/ocudocket/zz-oc-after" -H "$gate_ck" >/dev/null
if grep -q "/ocudocket/zz-oc-marker" <(instance_log); then fail "a page request reached the instance while the marker was set"; else pass "the marker kept the outside check's page request from the instance"; fi
rm -f "$status_file" "$work/demo/state/outside.json"

# --- 20. the proxy serves while the instance is down ---

install_minutes=""
write_env on
up_caddy >/dev/null
dc stop iris >/dev/null 2>&1 </dev/null
req "$base/_demo/gate.html"
if [ "$code" = 200 ]; then pass "the proxy serves its own files while the instance is stopped"; else fail "proxy with the instance stopped: $code"; fi
req "$base/ocudocket/" -H "$gate_ck"
page_row "the instance stopped, a page path: the short form" 503 fresh
req -I "$base/ocudocket/" -H "$gate_ck"
page_row "the instance stopped, a page path, HEAD: the short form" 503 fresh head
req "$base/ocudocket/sign-in.json" -H "$gate_ck"
page_row "the instance stopped, sign-in.json: the short form" 503 fresh
req "$base/ocudocket/apiary" -H "$gate_ck"
page_row "(QA) the instance stopped, /ocudocket/apiary (a name that only starts with api): a page path, the short form" 503 fresh
req "$base/ocudocket/api/v1/status" -H "$gate_ck"
if [ "$code" = 502 ] && ! has x-ocudocket-proxy && [ -z "$body" ] && ! has server && [ "$(hdr x-content-type-options)" = nosniff ]; then pass "the instance stopped, an API path: a bare 502, no page, the site's headers and no Server"; else fail "stopped instance, API: $code, proxy header '$(hdr x-ocudocket-proxy)', server '$(hdr server)'"; fi
req "$base/ocudocket/api/login" -X POST -H "$gate_ck" -d x
if [ "$code" = 502 ] && ! has x-ocudocket-proxy; then pass "the instance stopped, a POST to the API: a bare 502 and no page"; else fail "stopped instance, API POST: $code"; fi
req "$base/ocudocket/api" -H "$gate_ck"
if [ "$code" = 502 ] && ! has x-ocudocket-proxy; then pass "the instance stopped, /ocudocket/api itself: a bare 502 and no page"; else fail "stopped instance, /ocudocket/api: $code"; fi
req "$base/csp/sc/_DeepSee.UserPortal.Home.zen" -H "$gate_ck"
if [ "$code" = 502 ] && ! has x-ocudocket-proxy; then pass "the instance stopped, a viewer path: a bare 502 and no page"; else fail "stopped instance, viewer: $code"; fi
# This stack runs no Superset service, so the Superset upstream cannot be dialed: the report's page and its chart-data call answer a bare 502.
req "$base/superset/dashboard/late-shipments/" -H "$gate_ck"
if [ "$code" = 502 ] && ! has x-ocudocket-proxy && [ -z "$body" ]; then pass "Superset unreachable, the report's page: a bare 502 and no proxy page"; else fail "Superset unreachable, report page: $code, proxy header '$(hdr x-ocudocket-proxy)'"; fi
req "$base/api/v1/chart/data" -X POST -H "$gate_ck" -H "Content-Type: application/json" -d '{}'
expect "a chart-data POST that is not one of the report's recorded requests answers 404 from the proxy, with Superset unreachable" 404 refused
python3 -I - "$root/demo/superset-queries.json" "$tmp/recorded.path" "$tmp/recorded.body" <<'PY'
import json, sys
entry = [r for r in json.load(open(sys.argv[1]))["requests"] if r["name"] == "ranked"][0]
open(sys.argv[2], "w").write(entry["path"])
open(sys.argv[3], "w").write(entry["body"])
PY
req "$base$(cat "$tmp/recorded.path")" -X POST -H "$gate_ck" -H "Content-Type: application/json" --data-binary @"$tmp/recorded.body"
if [ "$code" = 502 ] && ! has x-ocudocket-proxy && [ -z "$body" ]; then pass "Superset unreachable, a recorded chart-data POST: a bare 502 and no proxy page (it passed the proxy's rule)"; else fail "Superset unreachable, recorded chart data: $code, proxy header '$(hdr x-ocudocket-proxy)'"; fi
req "$base/ocudocket/"
expect "gate on, no cookie, the instance stopped: the gate page" 200 gate
req "$base/csp/sys/UtilHome.csp" -H "$gate_ck"
expect "the instance stopped: a path outside the list is still 404 refused" 404 refused
: > "$marker_file"
for _ in $(seq 1 20); do
  req "$base/ocudocket/" -H "$gate_ck"
  [ "$(hdr x-ocudocket-proxy)" = install ] && break
  sleep 0.5
done
page_row "the instance stopped and the marker set, a page path: the long form" 503 install
rm -f "$marker_file"
dc start iris >/dev/null 2>&1 </dev/null
if settle 200 "$base/ocudocket/zz-back" -H "$gate_ck"; then pass "the instance started again: the page path passes"; else fail "the instance did not answer again ($code)"; fi

# --- 20b. the pages in Chromium, against the stand-ins ---

if [ -x "$root/web/node_modules/.bin/playwright" ] && command -v node >/dev/null 2>&1; then
  browser=$tmp/browser
  mkdir -p "$browser"
  cp "$root/demo/tests/browser/pages.spec.mjs" "$root/demo/tests/browser/playwright.config.mjs" "$browser/"
  ln -s "$root/web/node_modules" "$browser/node_modules"
  install_minutes=7
  write_env on
  up_caddy >/dev/null
  settle 200 "$base/ocudocket/zz-ready" -H "$gate_ck" >/dev/null
  if (cd "$browser" && OCD_DEMO_SPEC=pages.spec.mjs OCD_DEMO_PROXY_URL="$base" DEMO_GATE_PASSWORD="$gate_password" OCD_DEMO_STATE_DIR="$work/demo/state" \
    OCD_DEMO_STUB_DIR="$work/demo/tests/stub" OCD_DEMO_MINUTES=7 ./node_modules/.bin/playwright test -c playwright.config.mjs >"$tmp/pages.out" 2>&1 </dev/null) &&
    grep -qE '^ +11 passed' "$tmp/pages.out" && ! grep -qE '^ +[0-9]+ (skipped|flaky|failed)' "$tmp/pages.out"; then
    pass "the pages spec passes in Chromium: $(grep -E '^ +[0-9]+ passed' "$tmp/pages.out" | tr -s ' ')"
  else
    fail "the pages spec failed: $(grep -vi "$gate_password" "$tmp/pages.out" | tail -n 30 | tr '\n' ' ' | cut -c1-2000)"
  fi
  rm -f "$marker_file" "$down_file"
else
  fail "web/node_modules or node is not available: npm ci --ignore-scripts in web/"
fi

# --- 21. teardown ---

dc down -v --remove-orphans >/dev/null 2>&1 </dev/null
left=$(docker ps -a -q --filter "label=com.docker.compose.project=$project" | wc -l | tr -d ' ')
left_vol=$(docker volume ls -q --filter "label=com.docker.compose.project=$project" | wc -l | tr -d ' ')
left_net=$(docker network ls -q --filter "label=com.docker.compose.project=$project" | wc -l | tr -d ' ')
if [ "$left" = 0 ] && [ "$left_vol" = 0 ] && [ "$left_net" = 0 ]; then pass "teardown: no container, volume or network of $project remains"; else fail "teardown left $left containers, $left_vol volumes, $left_net networks"; fi

[ "$fails" -eq 0 ]
