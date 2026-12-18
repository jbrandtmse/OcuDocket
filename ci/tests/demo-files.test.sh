#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.1, Story 18.3, Story 18.4): the files of the demo proxy and the host check keep their shape. Pins:
#   - demo/compose.yml: the image caddy:2.11.9 and no other (the proxy, the gateway and the test stand-ins), `ports: !reset []` and
#     the one internal network for iris, and nothing else set on iris (no command, entrypoint, volumes, environment, env_file,
#     build or image); folders mounted, never a single Caddyfile; no published port on the gateway; the header names the root
#     .env line that switches the overlay on;
#   - both Caddyfiles: `admin off`, the gateway's `auto_https off`, no `redir /` form (a redirect inside a handle is `redir *`),
#     the refusals before the proxy's own files and the allow-list, the log filter that deletes Authorization, Cookie, Set-Cookie
#     and the gate's password header, no Authorization rewrite, no HTTP Basic, no weather address in either file;
#   - the gate page is served no-cache, carries X-OcuDocket-Proxy, and the page, its script and its styles load nothing from another
#     site, hold no inline script or style, and use the design's token values and the proxy's own fonts; its password field has no
#     name; its wording is checked as a state (a heading, a sentence, a button, a wrong-password line), never word for word (AD-22);
#   - demo/.env.example names only (no value after any `=`), and a `.env` under demo/ and anything in demo/home/ but its
#     placeholder are ignored;
#   - the proxy's pages (Story 18.3): the three pages in demo/site/pages/ and fresh.js; each page is served with status 503, no-store and
#     its X-OcuDocket-Proxy value, by a rewrite and never a redirect; the marker demo/state/daily-install is mounted read-only and
#     tested by the proxy; the 403 rule sits in the viewer routes alone and the API route has no page; every page loads nothing from
#     another site, has no inline script or style, one heading and one paragraph, the mark by mode and the shared styles, and none of
#     the words the UX rules ban; the long form falls back to 3 minutes; fresh.js keeps nothing in the tab and navigates only by
#     reloading; demo/state/* is ignored but its placeholder is not; the addendum holds this story's rows;
#   - the copies of the marks, the fonts and the OFL texts are byte-identical to web/public/;
#   - every text file of demo/ is ASCII, and no file outside demo/tests/ but demo/host-check.sh opens a session in the instance or
#     starts a one-off container;
#   - the host check (Story 18.4): demo/host-check.sh runs ./reset.sh and never writes the restore file itself, uses no sudo and no pgrep,
#     calls date only inside its log stamp, opens no port and has no service in demo/compose.yml; its session text reads and writes
#     nothing (no write verb, no method named for a change, no clock read), and its python parts import json, re and sys only;
#     demo/host-check.cron is one crontab line of the documented shape; demo/log/* is ignored
#     but its placeholder is not; the addendum holds the rows of Story 18.4 and section 3 points to them;
#   - the daily install (Story 18.5): demo/seed-volume.sh opens no IRIS session, writes only under the fetch folder and signals only
#     process 1; demo/dataset.py uses the standard library and the instance's fetcher, and its check makes no request; the host check
#     starts the one-off container once, with read-only mounts, removes a volume in one guarded function and the one-off container
#     by one name, writes the root .env by a temporary file and a rename, unsets DEMO_VOLUME, names every new file, key and action
#     word in its header, and its EXIT trap removes the marker and runs no docker command; demo/compose.yml names the volume by
#     DEMO_VOLUME; demo/dataset/ is ignored; the addendum holds the rows of Story 18.5 and section 3 points to them;
#   - the outside check (Story 18.6): demo/outside-check.py and demo/host-signal.py are executable, parse, import the standard library
#     only, and run nothing in the instance; the proxy's @outside rule has no DEMO_GATE clause and sends no-store, and serves the one
#     file by a rewrite; the host check's header names outside.json and host-signal.py; the addendum holds E-224 to E-226 and
#     section 3 points to them;
#   - the architecture addendum holds this story's rows and section 3 no longer lists the gate with the token sign-in;
#   - demo/check-exposure.sh itself, against a stand-in front door: usage errors, an open door failing every path the matrix names in
#     each of the three states, a door open to one state only failing in that state alone, a closed door passing, and no secret printed.
#   - the deploy (Story 18.2): demo/deploy.conf.example names only, with the names the deploy takes and none that opens the gate or
#     holds a secret; neither deploy script holds sudo, pgrep, reboot, docker stop or docker kill, or an IPv4 literal but 127.0.0.1 and
#     0.0.0.0; ssh is given BatchMode=yes in the one place that names it, and rsync uses it and excludes the seven host-owned
#     paths; demo/deploy-host.sh refuses root, is the second file that starts one-off containers (the validation, the seed and the
#     certificate copy), stops the old project and never removes it, removes only the volume it created, writes DEMO_GATE only when
#     demo/.env has no such line, and keeps its secrets out of every command line and output; the addendum holds E-221 and E-222
#     (the owner's approval and the resize, the server's read-only facts, the local measurements) and section 3 points to them;
# Needs bash, git and a checkout of the repository, and python3 and curl for the check's self-test; no Docker. Prints one PASS or FAIL
# line per case (SKIP when python3 or curl is missing).
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

compose=demo/compose.yml
proxy=demo/caddy/Caddyfile
gateway=demo/gateway/Caddyfile
addendum=_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md

# --- the compose overlay ---

images=$(grep -hE '^[[:space:]]*image:' demo/compose.yml demo/tests/stub-iris.yml demo/tests/stub-weather.yml | sed 's/^[[:space:]]*image:[[:space:]]*//' | sort -u)
if [ "$images" = "caddy:2.11.9" ]; then pass "the only image is caddy:2.11.9, in the overlay and in the stand-ins"; else fail "images: $images"; fi
if [ "$(grep -c '^[[:space:]]*image: caddy:2.11.9$' "$compose")" = 2 ]; then pass "the proxy and the gateway both use caddy:2.11.9"; else fail "the overlay does not have exactly two caddy:2.11.9 services"; fi

iris_block=$(awk '/^  iris:/ { on = 1; next } on && /^  [a-z]/ { on = 0 } on { print }' "$compose")
if printf '%s\n' "$iris_block" | grep -qx '    ports: !reset \[\]'; then pass "iris: ports: !reset []"; else fail "iris does not reset its ports"; fi
if printf '%s\n' "$iris_block" | grep -qE '^    (command|entrypoint|volumes|environment|env_file|build|image):'; then
  fail "iris sets something besides its ports and networks"
else
  pass "iris sets nothing but its ports and its networks (no command, entrypoint, volumes, environment, env_file, build or image)"
fi
if [ "$(printf '%s\n' "$iris_block" | grep -cE '^      - ')" = 1 ] && printf '%s\n' "$iris_block" | grep -qx '      - inside'; then pass "iris is on the network inside only"; else fail "iris networks: $(printf '%s\n' "$iris_block" | tr '\n' ' ')"; fi
if awk '/^  inside:/ { on = 1; next } on && /^  [a-z]/ { on = 0 } on { print }' "$compose" | grep -qx '    internal: true'; then pass "the network inside is internal: true"; else fail "inside is not internal"; fi
if awk '/^networks:/ { on = 1; next } on && /^[a-z]/ { on = 0 } on { print }' "$compose" | grep -c 'internal: true' | grep -qx 1; then pass "inside is the only internal network"; else fail "internal networks"; fi
gateway_block=$(awk '/^  gateway:/ { on = 1; next } on && /^  [a-z]/ { on = 0 } on { print }' "$compose")
if printf '%s\n' "$gateway_block" | grep -qE '^    ports:'; then fail "the gateway publishes a port"; else pass "the gateway publishes no port"; fi
if printf '%s\n' "$gateway_block" | grep -qx '      - egress' && printf '%s\n' "$gateway_block" | grep -qx '      - inside'; then pass "the gateway is on inside and egress"; else fail "the gateway's networks"; fi
if grep -qE ':/etc/caddy(:ro)?$' "$compose" && ! grep -qE 'Caddyfile' <(grep -vE '^[[:space:]]*#' "$compose"); then pass "the Caddy folders are mounted, never a single Caddyfile"; else fail "a Caddyfile is mounted by name"; fi
if grep -qE '^      - \./demo/state:/srv/state:ro$' "$compose" && grep -qF 'demo/state/daily-install' "$compose"; then pass "the proxy mounts demo/state read-only at /srv/state, and the header names the marker"; else fail "the marker folder's mount"; fi
if [ "$(grep -cE '^    restart: unless-stopped$' "$compose")" = 2 ] && grep -qE '^    restart: unless-stopped$' docker-compose.yml; then pass "the proxy and the gateway restart unless stopped, as the instance does"; else fail "restart policies"; fi
if grep -q 'COMPOSE_FILE=docker-compose.yml:demo/compose.yml' "$compose"; then pass "the overlay's header names the root .env line"; else fail "the overlay's header lacks the COMPOSE_FILE line"; fi
if grep -qE '^[[:space:]]+- path: demo/.env$' "$compose" && grep -qE '^[[:space:]]+required: true$' "$compose"; then pass "the proxy and the gateway load demo/.env, required"; else fail "env_file of the proxy and the gateway"; fi
if grep -qE '^      - "\$\{DEMO_BIND:-0\.0\.0\.0\}:\$\{DEMO_HTTP_PORT:-80\}:80"$' "$compose" && grep -qE '443/udp"$' "$compose"; then pass "the proxy publishes 80, 443 and 443/udp from configuration"; else fail "the proxy's ports"; fi

# --- the Caddyfiles ---

for f in "$proxy" "$gateway"; do
  if grep -qE '^[[:space:]]*admin off$' "$f"; then pass "$f: admin off"; else fail "$f: no admin off"; fi
  if grep -nE '^[[:space:]]*redir[[:space:]]+/' "$f" >/dev/null; then fail "$f: a redir with no matcher (redir /...)"; else pass "$f: no redir /... form"; fi
done
if grep -qE '^[[:space:]]*redir \* /ocudocket/ 302$' "$proxy"; then pass "the root redirect is written redir * /ocudocket/ 302"; else fail "the root redirect"; fi
if grep -qE '^[[:space:]]*auto_https off$' "$gateway"; then pass "the gateway: auto_https off"; else fail "the gateway lacks auto_https off"; fi
if grep -qE '^[[:space:]]*:8090 \{' "$gateway"; then pass "the gateway listens on :8090"; else fail "the gateway's address"; fi
if grep -q '{\$DEMO_SITE} {' "$proxy" && grep -q '{\$DEMO_ALIASES:alias.localhost} {' "$proxy"; then pass "the proxy's site and its alias names are configuration"; else fail "site addresses"; fi
if grep -qE '\{\$DEMO_WEATHER_PATH\}' "$gateway" && grep -qE 'reverse_proxy \{\$DEMO_WEATHER_UPSTREAM\}' "$gateway"; then pass "the gateway takes the weather source's address and path from configuration"; else fail "the gateway's weather values"; fi
if grep -nE 'https?://[a-z0-9]' "$gateway" "$proxy" | grep -vE 'https://\{|https://\$|http://\{|https://localhost' >/dev/null; then fail "a Caddyfile holds an address: $(grep -nE 'https?://[a-z0-9]' "$gateway" "$proxy" | head -n 2)"; else pass "no Caddyfile holds a host name"; fi
for key in 'request>headers>Authorization delete' 'request>headers>Cookie delete' 'request>headers>X-Ocudocket-Gate delete' 'resp_headers>Set-Cookie delete'; do
  if grep -qF "$key" "$proxy"; then pass "the access log filter has: $key"; else fail "the access log filter lacks: $key"; fi
done
if grep -nE 'basic_?auth|-Authorization|header_up[[:space:]]+Authorization' "$proxy" "$gateway" | grep -v '^[^:]*:[0-9]*:[[:space:]]*#' >/dev/null; then fail "a Caddyfile touches Authorization or uses HTTP Basic"; else pass "no Caddyfile rewrites Authorization or uses HTTP Basic"; fi
a=$(grep -n '@badpath expression' "$proxy" | head -n 1 | cut -d: -f1)
b=$(grep -n 'handle_path /_demo/\*' "$proxy" | head -n 1 | cut -d: -f1)
c=$(grep -n '@screen {' "$proxy" | head -n 1 | cut -d: -f1)
d=$(grep -n '@passwordquery expression' "$proxy" | head -n 1 | cut -d: -f1)
if [ -n "$a" ] && [ -n "$b" ] && [ -n "$c" ] && [ -n "$d" ] && [ "$a" -lt "$d" ] && [ "$d" -lt "$b" ] && [ "$b" -lt "$c" ]; then pass "the refusals come before the proxy's own files and the allow-list"; else fail "the order of the rules ($a $d $b $c)"; fi
if grep -qE 'badpath.*\\\.\\\.' "$proxy" && grep -q 'twiceok' "$proxy" && grep -qE '\(\?i\)\(passwordchange\|changepassword\)' "$proxy"; then pass "the refusals: dot segments, double encoding, the password-change pages in any case"; else fail "a refusal is missing"; fi
if grep -qE "iris\|cache" "$proxy" && grep -qE 'IRISUsername|username' "$proxy"; then pass "the password fields in a query are refused"; else fail "the password query rule"; fi
if grep -qF "'{\$DEMO_GATE}' == 'off'" "$proxy"; then pass "the gate is off only for DEMO_GATE exactly off"; else fail "the gate switch"; fi
if grep -qE "size\('\{\\\$DEMO_GATE_COOKIE\}'\) >= 32" "$proxy" && grep -qE "size\('\{\\\$DEMO_GATE_PASSWORD\}'\) >= 20" "$proxy"; then pass "an empty gate secret never matches"; else fail "the gate secrets are not guarded against empty"; fi
if grep -qF 'ocudocket_gate={$DEMO_GATE_COOKIE}; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=2592000' "$proxy"; then pass "the gate cookie's attributes"; else fail "the gate cookie's attributes"; fi
if grep -qF 'request_header @sameorigin Origin http://{http.request.hostport}' "$proxy" && grep -qF '@sameorigin header Origin https://{http.request.hostport}' "$proxy"; then pass "the Origin rewrite maps exactly the site's own https address"; else fail "the Origin rewrite"; fi
if awk '/rewrite \* \/gate.html/ { on = 1 } on { print } /file_server/ { on = 0 }' "$proxy" | grep -q 'Cache-Control no-cache' && awk '/rewrite \* \/gate.html/ { on = 1 } on { print } /file_server/ { on = 0 }' "$proxy" | grep -q 'X-OcuDocket-Proxy gate'; then pass "the gate page is served no-cache with X-OcuDocket-Proxy: gate"; else fail "the gate page's headers"; fi
if [ "$(grep -c 'X-OcuDocket-Proxy refused' "$proxy")" -ge 2 ]; then pass "refusals carry X-OcuDocket-Proxy: refused"; else fail "the refusal header"; fi

# --- the proxy's pages ---

page=demo/site/gate.html
css=demo/site/demo.css
js=demo/site/gate.js
if grep -nE 'https?://' "$page" "$css" "$js" >/dev/null; then fail "a page of the proxy names another site: $(grep -nE 'https?://' "$page" "$css" "$js" | head -n 2)"; else pass "the gate page, its styles and its script name no other site"; fi
if grep -qiE '<style|[[:space:]]style=' "$page" || grep -E '<script' "$page" | grep -vq 'src='; then fail "the gate page has inline style or script"; else pass "the gate page has no inline style or script"; fi
if grep -q 'type="password"' "$page" && grep -q 'autocomplete="current-password"' "$page" && grep -q 'aria-live="polite"' "$page" && grep -q '<label for="gate-password">Password</label>' "$page"; then pass "the gate page's field and live region"; else fail "the gate page's field"; fi
field=$(grep '<input id="gate-password"' "$page")
if [ -n "$field" ] && ! printf '%s\n' "$field" | grep -q ' name='; then pass "the gate's password field has no name, so a form sent without the script carries no password"; else fail "the gate's password field: $field"; fi
if grep -qE '<h1>[^<]+</h1>' "$page" && grep -qE '<p>[^<]+</p>' "$page" && grep -qE '<button type="submit">[^<]+</button>' "$page" && grep -qE 'data-wrong="[^"]+"' "$page" && ! grep -q 'Enter the demo' "$page"; then pass "the gate page has a heading, a sentence, a button that is not Enter the demo, and a wrong-password line"; else fail "the gate page's text elements"; fi
if grep -q 'prefers-color-scheme: dark' "$css" && grep -q 'prefers-color-scheme: dark' "$page" && grep -q '#F3F6F9' "$css" && grep -q '#0D2033' "$css" && grep -q '#1B696A' "$css" && grep -q '#4BBBBD' "$css"; then pass "light and dark: the page follows the device, with the design's token values"; else fail "the page's modes or tokens"; fi
if [ "$(grep -c "url('/_demo/fonts/" "$css")" = 3 ]; then pass "the three faces come from /_demo/fonts/"; else fail "the font addresses"; fi
if grep -q 'X-OcuDocket-Gate' "$js" && grep -q "'/_demo/gate'" "$js" && grep -q 'location.reload()' "$js" && ! grep -qiE 'localStorage|sessionStorage|document.cookie' "$js"; then pass "gate.js sends the password in a header and reloads on 204"; else fail "gate.js"; fi

# --- the proxy's pages: the rules (Story 18.3) ---

pagesnippet=$(awk '/^\(page\) \{/ { on = 1; next } on && /^\}/ { on = 0 } on { print }' "$proxy")
if printf '%s\n' "$pagesnippet" | grep -qE '^[[:space:]]*header Cache-Control no-store$' && printf '%s\n' "$pagesnippet" | grep -qE '^[[:space:]]*status 503$' && printf '%s\n' "$pagesnippet" | grep -qE '^[[:space:]]*header X-OcuDocket-Proxy \{args\[0\]\}$' && printf '%s\n' "$pagesnippet" | grep -qE '^[[:space:]]*rewrite \* /pages/\{args\[0\]\}\.html$'; then
  pass "a page of the proxy is a rewrite to pages/<name>.html with status 503, no-store and X-OcuDocket-Proxy: <name>"
else
  fail "the page snippet: $(printf '%s\n' "$pagesnippet" | tr '\n' ' ')"
fi
if printf '%s\n' "$pagesnippet" | grep -qE 'redir|respond'; then fail "the page snippet redirects or answers by text"; else pass "the page snippet never redirects"; fi
if [ "$(grep -cE '^[[:space:]]*import page fresh$' "$proxy")" = 2 ] && [ "$(grep -cE '^[[:space:]]*import page install$' "$proxy")" = 1 ] && [ "$(grep -cE '^[[:space:]]*import page busy$' "$proxy")" = 1 ] && ! grep -E '^[[:space:]]*import page [a-z]' "$proxy" | grep -vqE 'import page (fresh|install|busy)$'; then
  pass "the three proxy values fresh, install and busy are the only pages the proxy imports"
else
  fail "the pages the proxy imports"
fi
if grep -qF 'try_files /daily-install' "$proxy" && grep -qF 'root /srv/state' "$proxy"; then pass "the long form is chosen by the file /srv/state/daily-install"; else fail "the marker file rule"; fi
if awk '/^\(pageupstream\) \{/ { on = 1 } on && /templates/ { t = NR } on && /import page install/ { i = NR } on && /^\}/ { on = 0 } END { exit !(t && i && t < i) }' "$proxy" && [ "$(grep -cE '^[[:space:]]*templates$' "$proxy")" = 1 ]; then pass "templates runs for the long form only"; else fail "templates"; fi
if [ "$(grep -c 'handle_response' "$proxy")" = 2 ] && grep -qE '^[[:space:]]*@busy status 403 503$' "$proxy" && grep -qE '^[[:space:]]*@down status 500 502 503 504$' "$proxy" && [ "$(grep -cE 'status (403|[0-9 ]*403)' "$proxy")" = 1 ]; then pass "handle_response: 403 once (the viewer's), 500 502 503 504 once (a page path)"; else fail "handle_response rules"; fi
viewer_snippet=$(awk '/^\(viewerupstream\) \{/ { on = 1; next } on && /^\}/ { on = 0 } on { print }' "$proxy")
if printf '%s\n' "$viewer_snippet" | grep -qE '@busy status 403' && printf '%s\n' "$viewer_snippet" | grep -qE 'import page busy'; then pass "the 403 rule lives in the viewer snippet"; else fail "the viewer snippet"; fi
if [ "$(grep -cE '^[[:space:]]*import viewerupstream$' "$proxy")" = 5 ] && [ "$(grep -cE '^[[:space:]]*import pageupstream$' "$proxy")" = 1 ]; then pass "the five viewer routes import the viewer snippet and the screen route the page snippet"; else fail "the imports of the upstream snippets"; fi
api_route=$(awk '/^[[:space:]]*handle @api \{/ { on = 1; next } on && /^\t\}/ { on = 0 } on { print }' "$proxy")
if printf '%s\n' "$api_route" | grep -q 'reverse_proxy iris:52773' && ! printf '%s\n' "$api_route" | grep -qE 'handle_response|import page|import pageupstream|import viewerupstream|status'; then pass "the API route is a plain proxy: no page, no status rule"; else fail "the API route: $(printf '%s\n' "$api_route" | tr '\n' ' ')"; fi
if grep -qF 'not path_regexp screenapi ^/ocudocket/api(/|$)' "$proxy" && grep -qF 'not path_regexp screenerrapi ^/ocudocket/api(/|$)' "$proxy"; then pass "a page is never served for an API path, in the route or in the error route"; else fail "the API exclusion"; fi
if [ "$(grep -c 'handle_errors' "$proxy")" = 1 ] && grep -qF '{http.error.status_code} in [502, 503, 504]' "$proxy"; then pass "an error route gives the short form when the instance does not answer, for 502, 503 and 504 only"; else fail "the error route"; fi
if grep -qF 'method @notread GET' "$proxy"; then pass "a page answers a request that is not a read as a GET"; else fail "the page's method rule"; fi

# --- the proxy's pages: the files (Story 18.3) ---

# banned_words <text>: the words of UX-DR149 found in the text (the shared list of ci/catalogs.py, inflected forms included),
# "restore" in any form (UX-DR148) and an exclamation mark. Prints nothing for a clean text.
banned_words() {
  if ! command -v python3 >/dev/null 2>&1; then echo "(python3 is missing)"; return; fi
  printf '%s\n' "$1" | python3 -I -B -c 'import re, sys
sys.path.insert(0, sys.argv[1])
from catalogs import BANNED
text = sys.stdin.read()
found = [label for label, pattern, flags in BANNED if re.search(pattern, text, flags)]
found += ["restore"] if re.search(r"\brestor(e|es|ed|ing)\b", text, re.I) else []
found += ["!"] if "!" in text else []
print(" ".join(found))' "$root/ci"
}

pages="demo/site/pages/fresh.html demo/site/pages/install.html demo/site/pages/busy.html"
for f in $pages; do
  name=${f##*/}
  if [ -f "$f" ]; then pass "$name exists"; else fail "$name is missing"; continue; fi
  if grep -nE 'https?://' "$f" >/dev/null; then fail "$name names another site"; else pass "$name names no other site"; fi
  if grep -qiE '<style|[[:space:]]style=|http-equiv' "$f" || grep -E '<script' "$f" | grep -vq 'src='; then fail "$name has inline style or script, or a refresh"; else pass "$name has no inline style or script and no refresh"; fi
  refs=$(grep -oE '(src|href|srcset)="[^"]*"' "$f" | sed -E 's/^[a-z]+="//; s/"$//')
  if [ -n "$refs" ] && ! printf '%s\n' "$refs" | grep -vq '^/_demo/'; then pass "$name refers to /_demo/ files only"; else fail "$name refers to: $(printf '%s' "$refs" | tr '\n' ' ')"; fi
  if grep -q '<link rel="stylesheet" href="/_demo/demo.css">' "$f" && grep -q '<title>OcuDocket demo</title>' "$f"; then pass "$name loads /_demo/demo.css and has the proxy's title"; else fail "$name's styles or title"; fi
  if grep -q '<picture>' "$f" && grep -q 'media="(prefers-color-scheme: dark)" srcset="/_demo/OcuDocket-Mark-dark.png"' "$f" && grep -q 'src="/_demo/OcuDocket-Mark-light.png"' "$f" && grep -q 'class="wordmark"' "$f"; then pass "$name has the mark by mode and the wordmark"; else fail "$name's brand block"; fi
  if [ "$(grep -c '<h1>' "$f")" = 1 ] && [ "$(grep -c '<p>' "$f")" = 1 ] && grep -qE '<h1>[^<]+</h1>' "$f" && grep -qE '<p>[^<]+</p>' "$f" && ! grep -qE '<(form|input|button|a )' "$f"; then pass "$name has one heading and one paragraph and no form"; else fail "$name's text elements"; fi
  visible=$(sed -E 's/\{\{[^}]*\}\}//g; s/<[^>]*>/ /g' "$f")
  banned=$(banned_words "$visible")
  if [ -n "$banned" ]; then fail "$name uses a word or mark the UX rules ban: $banned"; else pass "$name uses none of the words and marks the UX rules ban"; fi
done
visible=$(sed -E 's/<[^>]*>/ /g' "$page"; sed -n 's/.*data-wrong="\([^"]*\)".*/\1/p' "$page")
banned=$(banned_words "$visible")
if [ -n "$banned" ]; then fail "gate.html uses a word or mark the UX rules ban: $banned"; else pass "gate.html uses none of the words and marks the UX rules ban, its wrong-password line included"; fi
for f in demo/site/pages/fresh.html demo/site/pages/install.html; do
  name=${f##*/}
  form=${name%.html}
  if grep -q '<script src="/_demo/fresh.js" defer></script>' "$f" && grep -q "<main class=\"panel\" data-form=\"$form\">" "$f"; then pass "$name loads /_demo/fresh.js and names its form"; else fail "$name's script or form"; fi
done
if ! grep -q '<script' demo/site/pages/busy.html && ! grep -q 'data-form' demo/site/pages/busy.html; then pass "busy.html has no script"; else fail "busy.html has a script"; fi
if grep -qF 'env "DEMO_INSTALL_MINUTES"' demo/site/pages/install.html && grep -qF '`^([2-9]|[1-9][0-9])$`' demo/site/pages/install.html && grep -qF '{{ else }}3{{ end }}' demo/site/pages/install.html; then pass "install.html shows DEMO_INSTALL_MINUTES from 2 to 99 and falls back to 3"; else fail "install.html's minutes"; fi
if grep -q '{{' demo/site/pages/fresh.html demo/site/pages/busy.html; then fail "a page that is not a template holds template actions"; else pass "only install.html is a template"; fi
fjs=demo/site/fresh.js
if grep -qiE 'localStorage|sessionStorage|document\.cookie|indexedDB' "$fjs"; then fail "fresh.js touches storage or a cookie"; else pass "fresh.js reads and writes no storage and no cookie"; fi
if [ "$(grep -oE 'location\.[A-Za-z]+' "$fjs" | sort -u | tr '\n' ' ')" = "location.href location.reload " ] && grep -q 'location.reload()' "$fjs" && ! grep -qE 'location(\.href)?[[:space:]]*=|window\.open|\.assign\(|\.replace\(|history\.' "$fjs"; then pass "fresh.js reads the address and navigates only by location.reload()"; else fail "fresh.js navigates in another way"; fi
if grep -q "cache: 'no-store'" "$fjs" && grep -q "X-OcuDocket-Proxy" "$fjs" && grep -q '3000' "$fjs" && grep -q "credentials: 'same-origin'" "$fjs"; then pass "fresh.js asks for its own address every 3 seconds, uncached, and compares the proxy header"; else fail "fresh.js's request"; fi
if grep -nE 'https?://' "$fjs" >/dev/null; then fail "fresh.js names another site"; else pass "fresh.js names no other site"; fi

# --- the example env file, ignored files ---

example=demo/.env.example
names=$(grep -vE '^[[:space:]]*(#|$)' "$example" | sed 's/=.*//' | tr '\n' ' ')
if [ "$names" = "DEMO_SITE DEMO_ALIASES DEMO_GATE DEMO_GATE_PASSWORD DEMO_GATE_COOKIE DEMO_WEATHER_UPSTREAM DEMO_WEATHER_PATH DEMO_WEATHER_SERVICE DEMO_INSTALL_MINUTES DEMO_MIN_FREE_MB DEMO_INSTALL_HOUR " ]; then pass "demo/.env.example names the eleven values"; else fail "demo/.env.example names: $names"; fi
if grep -q '^# The free space on the instance' "$example" && grep -q '4096' "$example" && grep -q 'whole megabytes' "$example"; then pass "demo/.env.example says what DEMO_MIN_FREE_MB takes and its default"; else fail "demo/.env.example lacks DEMO_MIN_FREE_MB's comment"; fi
if grep -qF 'demo/state/daily-install' "$example" && grep -q '2 to 99' "$example"; then pass "demo/.env.example says what DEMO_INSTALL_MINUTES takes and names the marker file"; else fail "demo/.env.example lacks the minutes' range or the marker file"; fi
if grep -vE '^[[:space:]]*(#|$)' "$example" | grep -vqE '^[A-Z_]+=$'; then fail "demo/.env.example holds a value"; else pass "demo/.env.example holds no value after any ="; fi
# The demo's gateway address is held in a variable: this line reads the example file and points no instance at it, and
# ci/hermetic.py rule (b) judges only a literal weather source.
demo_gateway='http://gateway:8090'
for need in 'COMPOSE_FILE=docker-compose.yml:demo/compose.yml' 'OCUDOCKET_DEMO=1' "OCUDOCKET_WEATHER_SOURCE=$demo_gateway" 'DEMO_BIND' 'DEMO_HTTP_PORT' 'DEMO_HTTPS_PORT' 'chmod 600' 'docker compose up -d caddy gateway' 'demo.ocudocket.com' 'www.localhost'; do
  if grep -qF "$need" "$example"; then pass "demo/.env.example says: $need"; else fail "demo/.env.example lacks: $need"; fi
done
if git check-ignore -q demo/.env && git check-ignore -q demo/home/index.html && ! git check-ignore -q demo/home/.gitkeep && ! git check-ignore -q demo/.env.example; then pass "demo/.env and the home folder's files are ignored, the placeholder and the example are not"; else fail "ignore rules"; fi
if git check-ignore -q demo/state/daily-install && git check-ignore -q demo/state/other && ! git check-ignore -q demo/state/.gitkeep; then pass "demo/state/* is ignored, and its placeholder is not"; else fail "the ignore rules of demo/state"; fi
if [ -e demo/state/.gitkeep ]; then pass "demo/state/.gitkeep holds the marker folder"; else fail "demo/state/.gitkeep is missing"; fi
if git check-ignore -q demo/log/host-check.log && git check-ignore -q demo/log/alerts.log && ! git check-ignore -q demo/log/.gitkeep && [ -e demo/log/.gitkeep ]; then pass "demo/log/* is ignored, and its placeholder is not"; else fail "the ignore rules of demo/log"; fi
if git ls-files --error-unmatch demo/.env >/dev/null 2>&1; then fail "demo/.env is tracked"; else pass "demo/.env is not tracked"; fi
# The files of the tree: tracked, and untracked but not ignored. A host's own demo/.env and demo/home files are ignored.
demo_files=$(git ls-files -co --exclude-standard demo | LC_ALL=C sort)
secret_hits=""
while IFS= read -r f; do
  [ -n "$f" ] || continue
  case $f in *.png|*.woff2) continue ;; esac
  if grep -qE '(PASSWORD|COOKIE)=[A-Za-z0-9]{12,}' "$f"; then secret_hits="$secret_hits $f"; fi
done <<EOT
$demo_files
EOT
if [ -z "$secret_hits" ]; then pass "no gate secret is in demo/"; else fail "a gate secret is in:$secret_hits"; fi

# --- copies, text ---

copies_bad=""
for f in OcuDocket-Mark-light.png OcuDocket-Mark-dark.png; do cmp -s "web/public/$f" "demo/site/$f" || copies_bad="$copies_bad $f"; done
for f in Inter-Regular.woff2 Inter-SemiBold.woff2 Montserrat-Bold.woff2 OFL-Inter.txt OFL-Montserrat.txt; do cmp -s "web/public/fonts/$f" "demo/site/fonts/$f" || copies_bad="$copies_bad fonts/$f"; done
if [ -z "$copies_bad" ]; then pass "the marks, the fonts and the OFL texts are byte-identical to web/public/"; else fail "not identical:$copies_bad"; fi
extra=$(printf '%s\n' "$demo_files" | sed -n 's|^demo/site/|./|p' | LC_ALL=C sort | tr '\n' ' ')
if [ "$extra" = "./OcuDocket-Mark-dark.png ./OcuDocket-Mark-light.png ./demo.css ./fonts/Inter-Regular.woff2 ./fonts/Inter-SemiBold.woff2 ./fonts/Montserrat-Bold.woff2 ./fonts/OFL-Inter.txt ./fonts/OFL-Montserrat.txt ./fresh.js ./gate.html ./gate.js ./pages/busy.html ./pages/fresh.html ./pages/install.html " ]; then pass "demo/site holds the gate page, the three pages, the scripts and the copies"; else fail "demo/site holds: $extra"; fi

non_ascii=""
while IFS= read -r f; do
  [ -n "$f" ] || continue
  if LC_ALL=C grep -q '[^[:print:][:space:]]' "$f"; then non_ascii="$non_ascii $f"; fi
done <<EOT
$(printf '%s\n' "$demo_files" | grep -vE '\.(png|woff2)$')
EOT
if [ -z "$non_ascii" ]; then pass "every text file of demo/ is ASCII"; else fail "not ASCII:$non_ascii"; fi

text_files=$(printf '%s\n' "$demo_files" | grep -vE '\.(png|woff2)$')
sessions=$(printf '%s\n' "$text_files" | grep -v '^demo/tests/' | grep -v '^demo/host-check\.sh$' | grep -v '^demo/accounts-check\.sh$' | grep -v '^demo/session\.sh$' | grep -v '^demo/units\.sh$' | while IFS= read -r f; do [ -n "$f" ] && grep -nHE 'docker compose exec|docker exec|iris session|stack\.sh session|irispython' "$f"; done | grep -vE '^[^:]*:[0-9]*:[[:space:]]*#' | head -n 3)
if [ -z "$sessions" ]; then pass "no file outside demo/tests/ but demo/host-check.sh, demo/accounts-check.sh, demo/session.sh and demo/units.sh runs anything in the instance"; else fail "a demo file reaches into the instance: $sessions"; fi

# --- the host check (Story 18.4) ---

hc=demo/host-check.sh
hc_code=$(grep -vE '^[[:space:]]*#' "$hc")
if [ -x "$hc" ] && head -n 1 "$hc" | grep -qx '#!/usr/bin/env bash'; then pass "demo/host-check.sh is executable and starts with the bash shebang"; else fail "demo/host-check.sh's mode or shebang"; fi
if printf '%s\n' "$hc_code" | grep -qE '^[[:space:]]*out=\$\(bash \./reset\.sh '; then pass "the host check runs ./reset.sh"; else fail "the host check does not run ./reset.sh"; fi
if grep -qi 'flag' "$hc"; then fail "the host check names the restore file"; else pass "the host check never names or writes the restore file"; fi
if printf '%s\n' "$hc_code" | grep -qE '(^|[^a-z])(sudo|pgrep|ssh|scp|rsync)([^a-z]|$)'; then fail "the host check uses sudo, pgrep, ssh, scp or rsync"; else pass "the host check uses no sudo, pgrep, ssh, scp or rsync"; fi
date_lines=$(printf '%s\n' "$hc_code" | grep -E '(^|[^A-Za-z_.-])date([^A-Za-z_-]|$)')
if [ "$(printf '%s\n' "$date_lines" | grep -c .)" = 1 ] && printf '%s\n' "$date_lines" | grep -q '^stamp() { date -u +%Y-%m-%dT%H:%M:%SZ; }$'; then pass "the host check calls date only inside its log stamp"; else fail "date is called outside the log stamp: $date_lines"; fi
if printf '%s\n' "$hc_code" | sed 's/exec nc -w 20 iris 52773//g' | grep -qE '(^|[^a-z])(nc|ncat|socat|nohup)[[:space:]]|http\.server|listen|--bind|-l[[:space:]]+[0-9]'; then fail "the host check may open a port"; else pass "the host check opens no listener (its one nc call is a client)"; fi
services=$(awk '/^services:/ { on = 1; next } /^[a-z]/ { on = 0 } on && /^  [a-z]/ { gsub(/:/, ""); print $1 }' "$compose" | tr '\n' ' ')
if [ "$services" = "iris superset caddy gateway " ] && ! grep -v '^[[:space:]]*#' "$compose" | grep -qi 'host-check'; then pass "demo/compose.yml has no service for the host check"; else fail "demo/compose.yml services: $services"; fi
if grep -qi 'host-check' "$proxy" "$gateway"; then fail "a Caddyfile names the host check"; else pass "no Caddyfile names the host check, so no path the proxy passes reaches it"; fi
sess_text=$(awk '/^sys_text=/ { on = 1 } /^# session <namespace>/ { on = 0 } on { print }' "$hc")
if [ -n "$sess_text" ] && [ "$(printf '%s\n' "$sess_text" | grep -c 'RES ')" -ge 3 ]; then pass "the host check's session text is found ($(printf '%s\n' "$sess_text" | wc -l | tr -d ' ') lines)"; else fail "the host check's session text is not found"; fi
write_words='Kill|%Save|%Delete|INSERT|UPDATE|DELETE|Start|Stop|Suspend|Resume|Enable|Disable|Lock|Do|Job|Open|Use|Merge'
if printf '%s\n' "$sess_text" | grep -qwE "$write_words" || printf '%s\n' "$sess_text" | grep -qE 'Set \^'; then fail "the host check's session text holds a write or a command that changes something: $(printf '%s\n' "$sess_text" | grep -owE "$write_words" | sort -u | tr '\n' ' ')"; else pass "the host check's session text holds no write verb"; fi
if printf '%s\n' "$sess_text" | grep -qE '(Kill|Save|Delete|Start|Stop|Update|Suspend|Resume|Enable|Disable|Insert|Purge|Clear|Reset|Set[A-Z])[A-Za-z]*\('; then fail "the host check's session text calls a method named for a change: $(printf '%s\n' "$sess_text" | grep -oE '(Kill|Save|Delete|Start|Stop|Update|Suspend|Resume|Enable|Disable|Insert|Purge|Clear|Reset|Set[A-Z])[A-Za-z]*\(' | sort -u | tr '\n' ' ')"; else pass "the host check's session text calls no method named for a change"; fi
if printf '%s\n' "$sess_text" | grep -qiE '\$(ZTIMESTAMP|ZTS|HOROLOG|H|ZH|ZHOROLOG|NOW)([^A-Za-z0-9]|$)|CURRENT_(TIMESTAMP|DATE|TIME)|GETDATE|SYSDATE|UTC|TIMESTAMP\(|HOROLOG\('; then fail "the host check's session text reads the clock"; else pass "the host check's session text reads no clock"; fi
py_text=$(awk -v q="'" '$0 ~ ("^py_[a-z]+=" q) { on = 1 } on { print } on && $0 == q { on = 0 }' "$hc")
py_imports=$(printf '%s\n' "$py_text" | grep -E '^[[:space:]]*(import|from)[[:space:]]' | sed 's/^[[:space:]]*//' | LC_ALL=C sort -u | tr '\n' '|')
if [ "$(printf '%s\n' "$py_text" | grep -c '^py_')" = 4 ] && [ "$py_imports" = 'import json, re, sys|import json, sys|import re, sys|' ] && ! printf '%s\n' "$py_text" | grep -qwE 'time|datetime|calendar|zoneinfo'; then pass "the host check's python parts import json, re and sys only, and read no clock"; else fail "the host check's python parts: ${py_imports:-no import found}"; fi
if [ "$(printf '%s\n' "$sess_text" | grep -c 'docker')" = 0 ] && [ "$(printf '%s\n' "$hc_code" | grep -c 'iris session IRIS -U')" = 1 ]; then pass "the host check opens its sessions in one place"; else fail "the host check's sessions"; fi

cron=demo/host-check.cron
cron_lines=$(grep -vE '^[[:space:]]*(#|$)' "$cron")
if [ "$cron_lines" = '* * * * * cd "$HOME/OcuDocket" && bash demo/host-check.sh >/dev/null 2>>demo/log/host-check.log' ]; then pass "demo/host-check.cron is the one line: each minute, from the clone, stdout to nowhere and stderr to the run log"; else fail "demo/host-check.cron: $cron_lines"; fi
cron_text=$(grep -E '^[[:space:]]*#' "$cron")
for need in 'crontab -e' 'docker group' 'never root' 'remove the line'; do
  if printf '%s\n' "$cron_text" | grep -qiF -- "$need"; then pass "demo/host-check.cron says: $need"; else fail "demo/host-check.cron lacks: $need"; fi
done
if grep -q 'host check' "$compose" && grep -q 'inside the caddy service' "$compose"; then pass "demo/compose.yml's header says the host check reaches the instance from inside caddy"; else fail "demo/compose.yml's header does not name the host check"; fi
if printf '%s\n' "$text_files" | grep '\.sh$' | while IFS= read -r f; do
  case $f in
    demo/deploy.sh | demo/tests/deploy.test.sh) grep -nHE '(^|[^a-z])(scp|sudo)[[:space:]]' "$f" ;;
    demo/deploy-host.sh) grep -nHE '(^|[^a-z])(ssh|scp|sudo)[[:space:]]' "$f" ;;
    *) grep -nHE '(^|[^a-z])(ssh|scp|rsync|sudo)[[:space:]]' "$f" ;;
  esac
done | grep -vE '^[^:]*:[0-9]*:[[:space:]]*#' | grep -q .; then fail "a demo script runs ssh, scp, rsync or sudo outside the deploy and its test"; else pass "no demo script runs ssh, scp, rsync or sudo, except that demo/deploy.sh and its stack test use ssh and rsync, and demo/deploy-host.sh uses rsync for the update's copy (and none uses scp or sudo)"; fi
if bash -n demo/check-exposure.sh && bash -n demo/tests/proxy.test.sh && bash -n demo/tests/stack.test.sh && bash -n demo/host-check.sh && bash -n demo/tests/overlay.sh && bash -n demo/tests/host-check.test.sh && bash -n ci/tests/demo-host-check.test.sh && bash -n ci/tests/demo-outside-check.test.sh && bash -n ci/tests/demo-dataset.test.sh && bash -n demo/accounts-check.sh && bash -n demo/tests/release.test.sh && bash -n ci/tests/demo-release-test.test.sh && bash -n demo/deploy.sh && bash -n demo/deploy-host.sh && bash -n demo/tests/deploy.test.sh && bash -n ci/tests/demo-deploy.test.sh && sh -n demo/seed-volume.sh; then pass "the demo scripts parse"; else fail "a demo script does not parse"; fi
if command -v node >/dev/null 2>&1; then
  specs_bad=""
  for f in demo/tests/browser/*.mjs; do node --check "$f" >/dev/null 2>&1 || specs_bad="$specs_bad $f"; done
  if [ -z "$specs_bad" ]; then pass "the browser specs parse"; else fail "a browser spec does not parse:$specs_bad"; fi
else
  echo "SKIP the browser specs are not parsed: node is missing"
fi
if grep -q "process.env.OCD_DEMO_SPEC || 'gate.spec.mjs'" demo/tests/browser/playwright.config.mjs; then pass "the Playwright config runs the spec OCD_DEMO_SPEC names, gate.spec.mjs when unset"; else fail "the Playwright config's testMatch"; fi
if [ ! -e demo/.gitkeep ] && [ -e demo/home/.gitkeep ]; then pass "demo/.gitkeep is gone and demo/home/.gitkeep holds the home folder"; else fail "the placeholders"; fi

# --- the daily install (Story 18.5) ---

seed=demo/seed-volume.sh
seed_code=$(grep -vE '^[[:space:]]*(#|$)' "$seed")
if [ -x "$seed" ] && head -n 1 "$seed" | grep -qx '#!/bin/sh' && sh -n "$seed"; then pass "demo/seed-volume.sh is executable, starts with the sh shebang and parses"; else fail "demo/seed-volume.sh's mode, shebang or syntax"; fi
if printf '%s\n' "$seed_code" | grep -qE 'iris[[:space:]]+(session|terminal)|irispython|\bdocker\b|sh[[:space:]]+-c|\beval\b|\bsudo\b|\bcurl\b|\bwget\b'; then fail "the seed script opens an IRIS session or runs something else"; else pass "the seed script opens no IRIS session and runs none of docker, sh -c, eval, sudo, curl or wget"; fi
seed_writes=$(printf '%s\n' "$seed_code" | grep -E '(^|[^[:alnum:]_])(mkdir|cp|mv|rm|touch|tee|ln|install|dd|chmod|chown)([^[:alnum:]_]|$)|>' | sed 's/^[[:space:]]*//')
if [ "$seed_writes" = 'mkdir -p "$target" || exit 1
cp -R "$source_dir/." "$target/" || exit 1' ] && printf '%s\n' "$seed_code" | grep -qxF 'target=$durable/iris/mgr/ocudocket/fetched/$id/upstream'; then pass "the seed script writes only under /durable/iris/mgr/ocudocket/fetched/<id>/upstream/"; else fail "the seed script writes elsewhere: $seed_writes"; fi
if printf '%s\n' "$seed_code" | grep -qxF 'durable=${DEMO_SEED_DURABLE:-/durable}' && printf '%s\n' "$seed_code" | grep -qxF 'stop_pid=${DEMO_SEED_PID:-1}' && [ "$(printf '%s\n' "$seed_code" | grep -c 'kill ')" = 1 ] && printf '%s\n' "$seed_code" | grep -qxF 'kill -TERM "$stop_pid" || exit 1'; then pass "the seed script sends TERM to process 1 and to nothing else, and fails when it cannot"; else fail "the seed script's signal"; fi
if printf '%s\n' "$seed_code" | grep -qF '[ -d "$durable/iris/mgr" ] || exit 1'; then pass "the seed script writes nothing until IRIS has initialized its data folder"; else fail "the seed script does not wait for the initialized data folder"; fi
if printf '%s\n' "$seed_code" | grep -qF '*[!A-Za-z0-9_-]*) exit 1' && printf '%s\n' "$seed_code" | grep -qF '[A-Za-z0-9]*) ;;'; then pass "the seed script copies nothing for a dataset name that is not a plain name"; else fail "the seed script's name check"; fi

ds=demo/dataset.py
ds_code=$(grep -vE '^[[:space:]]*#' "$ds")
if [ -x "$ds" ] && python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$ds"; then pass "demo/dataset.py is executable and parses"; else fail "demo/dataset.py's mode or syntax"; fi
ds_imports=$(printf '%s\n' "$ds_code" | grep -E '^[[:space:]]*(import|from)[[:space:]]' | sed 's/^[[:space:]]*//' | LC_ALL=C sort | tr '\n' '|')
if [ "$ds_imports" = 'from ocudocket_io import dataset_fetch, manifest|import hashlib|import os|import re|import sys|' ]; then pass "demo/dataset.py imports the standard library and the instance's own fetcher and manifest reader only"; else fail "demo/dataset.py imports: $ds_imports"; fi
if printf '%s\n' "$ds_code" | grep -qF 'os.chmod(folder, 0o755)' && printf '%s\n' "$ds_code" | grep -qF 'os.chmod(os.path.join(here, name), 0o644)' && printf '%s\n' "$ds_code" | grep -qF 'os.chmod(os.path.join(here, name), 0o755)'; then pass "demo/dataset.py sets folders to 755 and files to 644"; else fail "demo/dataset.py's modes"; fi
if grep -qF 'python3 -I demo/dataset.py fetch' "$ds" && grep -qF 'with no request of any kind' "$ds" && grep -qF 'demo/dataset/<id>/' "$ds"; then pass "demo/dataset.py's docstring says how to run it, where the copy goes and that check makes no request"; else fail "demo/dataset.py's docstring"; fi
check_code=$(printf '%s\n' "$ds_code" | awk '/^def check\(/ { on = 1; next } /^def main\(/ { on = 0 } on { print }')
if [ -n "$check_code" ] && ! printf '%s\n' "$check_code" | grep -qE 'default_opener|\.fetch\(|urllib|socket|Counting|opener'; then pass "demo/dataset.py's check function makes no request"; else fail "demo/dataset.py's check function reaches for the network"; fi

if grep -qxF '    name: ${DEMO_VOLUME:-${COMPOSE_PROJECT_NAME}_durable}' "$compose" && awk '/^volumes:/ { on = 1; next } /^[a-z]/ { on = 0 } on && /^  [a-z]/ { gsub(/:/, ""); print $1 }' "$compose" | tr '\n' ' ' | grep -qx 'caddy-data caddy-config durable '; then pass "demo/compose.yml names the instance's volume DEMO_VOLUME, else <project>_durable"; else fail "demo/compose.yml's volume line"; fi
if grep -q 'DEMO_VOLUME' "$compose" && grep -v '^[[:space:]]*#' "$compose" | grep -c 'DEMO_VOLUME' | grep -qx 1; then pass "demo/compose.yml reads DEMO_VOLUME in one place only"; else fail "demo/compose.yml reads DEMO_VOLUME in more than one place"; fi
if grep -qF 'DEMO_VOLUME=<written by the host check' "$example" && grep -qF 'OCUDOCKET_DATASET=' "$example" && grep -qF 'DEMO_INSTALL_HOUR' "$example" && grep -q '^# The UTC hour of the day, from 0 to 23' "$example" && grep -qF 'rounded up to whole' "$example"; then pass "demo/.env.example names DEMO_INSTALL_HOUR, and the root .env's DEMO_VOLUME and OCUDOCKET_DATASET lines"; else fail "demo/.env.example lacks the daily install's names"; fi
if git check-ignore -q demo/dataset/supplied/upstream/dataset/x.csv && git check-ignore -q demo/dataset/supplied/load/x.csv && ! git check-ignore -q demo/dataset.py; then pass "demo/dataset/ (the host copy) is ignored, and demo/dataset.py is not"; else fail "the ignore rules of demo/dataset/"; fi
if grep -qF 'demo/dataset/' .gitignore && grep -B1 '^demo/dataset/$' .gitignore | grep -q '^# '; then pass ".gitignore names demo/dataset/ under a comment"; else fail ".gitignore's demo/dataset/ lines"; fi

# the one place that starts a one-off container, removes a volume, or writes the root .env
runs=$(printf '%s\n' "$text_files" | grep -v '^demo/tests/' | while IFS= read -r f; do [ -n "$f" ] && grep -nHE 'compose run|docker (container )?(run|create)|[[:space:]]--after[[:space:]]' "$f"; done | grep -vE '^[^:]*:[0-9]*:[[:space:]]*#' | cut -d: -f1 | LC_ALL=C sort -u | tr '\n' ' ')
if [ "$runs" = 'demo/deploy-host.sh demo/host-check.sh ' ]; then pass "only demo/host-check.sh and demo/deploy-host.sh start a one-off container, and demo/seed-volume.sh is what they run"; else fail "a demo file starts a one-off container: $runs"; fi
if [ "$(printf '%s\n' "$hc_code" | grep -c 'compose run')" = 1 ] && printf '%s\n' "$hc_code" | grep -qE 'DEMO_VOLUME=\$d_new docker compose run --rm --no-deps -T --name "\$\{d_new\}_seed"' && printf '%s\n' "$hc_code" | grep -qF -- '-v "$root/$copy/upstream:/opt/demo/upstream:ro" -v "$root/demo/seed-volume.sh:/opt/demo/seed-volume.sh:ro"' && printf '%s\n' "$hc_code" | grep -qF 'iris --after /opt/demo/seed-volume.sh'; then pass "the one-off container is run once, with the host copy and the script mounted read-only and the seed script as --after"; else fail "the one-off container's command"; fi
if [ "$(printf '%s\n' "$hc_code" | grep -c 'docker volume rm')" = 1 ] && printf '%s\n' "$hc_code" | awk '/^remove_volume\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -qF 'docker volume rm "$1"' && printf '%s\n' "$hc_code" | awk '/^remove_volume\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -qF '[ "$1" != "$d_old" ] && [ "$1" != "$d_new" ]' && printf '%s\n' "$hc_code" | awk '/^remove_volume\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -qF '[ "$m_volume" = "$1" ]'; then pass "the host check removes a volume in one function: a name the journal gives, that the instance does not mount"; else fail "the host check's volume removal"; fi
if printf '%s\n' "$hc_code" | grep -qE 'docker (volume (prune|create)|system|image|network|rm -v)|docker rm -(f|-force)? ?-v|[[:space:]]rm -[a-z]*r|rmdir|find .*-delete'; then fail "the host check prunes, creates or removes more than its own volume and container"; else pass "the host check never prunes, never removes a folder tree, and removes only its own volume and one-off container"; fi
if [ "$(printf '%s\n' "$hc_code" | grep -c 'docker rm ')" = 1 ] && printf '%s\n' "$hc_code" | grep -qF 'docker rm -f "${d_new}_seed" </dev/null'; then pass "the host check removes one container, the one-off container named for the journal's new volume"; else fail "the host check's container removal"; fi
if [ "$(printf '%s\n' "$hc_code" | grep -cE '>[[:space:]]*"\$env_path"')" = 0 ] && printf '%s\n' "$hc_code" | grep -qF '} > "$tmp" && mv -f -- "$tmp" "$env_path"' && [ "$(printf '%s\n' "$hc_code" | awk '/^write_env_volume\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -c "printf 'DEMO_VOLUME=%s")" = 2 ] && [ "$(printf '%s\n' "$hc_code" | grep -c "DEMO_VOLUME=%s")" = 2 ]; then pass "the root .env is written by one temporary file and a rename, with the one DEMO_VOLUME line"; else fail "the host check writes the root .env in another way"; fi
if printf '%s\n' "$hc_code" | grep -qxF 'unset OCUDOCKET_WEB_PORT COMPOSE_FILE COMPOSE_PROJECT_NAME DEMO_VOLUME'; then pass "the host check unsets DEMO_VOLUME beside the other Compose variables"; else fail "the host check does not unset DEMO_VOLUME"; fi
hc_head=$(sed -n '1,/^if \[ -z "\${BASH_VERSION:-}" \]/p' "$hc")
for need in 'DEMO_INSTALL_HOUR' 'DEMO_INSTALL_WAIT' 'demo/state/daily-install.run' 'demo/state/post-check.pending' 'demo/state/host-check.skips' 'demo/state/restore.wait' 'daily-install.day' 'python3 -I demo/dataset.py check' 'demo/seed-volume.sh' 'fell-back' 'installed' 'restore-wait' 'items, heartbeat, space, install and lock' 'the 30th' 'DEMO_VOLUME=<new>' '<project>_durable_<serverTime'; do
  if printf '%s\n' "$hc_head" | grep -qF -- "$need"; then pass "the host check's header names: $need"; else fail "the host check's header lacks: $need"; fi
done
if printf '%s\n' "$hc_head" | grep -qE 'The actions are not-due, restore, restored, restore-wait,' && printf '%s\n' "$hc_head" | grep -qE 'start, started, starting, skip, install, installed, fell-back, post-check, alert and cleared'; then pass "the host check's header lists every action word"; else fail "the host check's header lists the action words in another way"; fi
used_words=$(printf '%s\n' "$hc_code" | sed -n 's/^[[:space:]]*log \([a-z-]*\) .*/\1/p' | LC_ALL=C sort -u | tr '\n' ' ')
if [ "$used_words" = "alert cleared fell-back install installed not-due post-check restore restore-wait restored skip start started starting " ]; then pass "the host check logs exactly the action words its header lists"; else fail "the host check logs these words: $used_words"; fi
for key in install lock; do
  if printf '%s\n' "$hc_code" | grep -qE "raise $key \""; then pass "the host check raises the key $key"; else fail "the host check never raises $key"; fi
done
if printf '%s\n' "$hc_code" | grep -qE '^[[:space:]]*(trap cleanup EXIT)' && printf '%s\n' "$hc_code" | awk '/^cleanup\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -qF 'rm -f -- "$marker_file"' && ! printf '%s\n' "$hc_code" | awk '/^cleanup\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -qE 'docker|compose'; then pass "the EXIT trap removes the marker and the lock and runs no docker command"; else fail "the EXIT trap's body"; fi

# --- the addendum ---

if grep -q '^### The demo proxy (Story 18.1, ' "$addendum"; then pass "the addendum has the section for Story 18.1"; else fail "the addendum lacks the section for Story 18.1"; fi
rows=$(grep -cE '^\| E-[0-9]+ \| .*Story 18\.1' "$addendum")
if [ "$rows" -ge 7 ]; then pass "the addendum holds the rows of Story 18.1 ($rows)"; else fail "the addendum holds $rows rows of Story 18.1"; fi
for fact in 'viewer allow-list' 'gate cookie' 'Origin' 'gateway' 'keep-alive' 'ActivityVolumeAndDuration' 'check-exposure'; do
  if grep -E '^\| E-[0-9]+ \| ' "$addendum" | grep 'Story 18\.1' | grep -qF "$fact"; then pass "a row of Story 18.1 holds: $fact"; else fail "no row of Story 18.1 holds: $fact"; fi
done
for fact in '_DeepSee.UserPortal.Home.zen' '_DeepSee.UserPortal.DashboardViewer.zen' '%ZEN.SVGComponent.svgPage.cls' '%CSP.Broker.cls' '[A-Za-z0-9_]+\.(js|css)' '(deepsee' 'EnsPortal' 'Analyzer'; do
  if grep -E '^\| E-[0-9]+ \| ' "$addendum" | grep 'The viewer allow-list (Story 18.1)' | grep -qF -- "$fact"; then pass "the allow-list row names: $fact"; else fail "the allow-list row lacks: $fact"; fi
done
section3=$(awk '/^## 3\. Not tested/ { on = 1; next } /^## 4\./ { on = 0 } on { print }' "$addendum")
if printf '%s\n' "$section3" | grep -qF "A proxy's cookie gate together with the token sign-in in a browser."; then fail "section 3 still lists the cookie gate with the token sign-in"; else pass "section 3 no longer lists the cookie gate with the token sign-in"; fi
if printf '%s\n' "$section3" | grep -q 'dashboard render' && printf '%s\n' "$section3" | grep -qF 'measured on local stacks (E-232 to E-238); the live run pending the lead'; then pass "section 3 points the dashboard render and the units through a proxy to E-232 to E-238"; else fail "section 3 does not point the dashboard render to E-232 to E-238"; fi

if grep -qE "^### The proxy's pages \(Story 18\.3, 2026-[0-9]{2}-[0-9]{2}\)$" "$addendum"; then pass "the addendum has the section for Story 18.3"; else fail "the addendum lacks the section for Story 18.3"; fi
rows183=$(grep -E '^\| E-[0-9]+ \| ' "$addendum" | grep -c 'Story 18\.3')
if [ "$rows183" -ge 3 ]; then pass "the addendum holds the rows of Story 18.3 ($rows183)"; else fail "the addendum holds $rows183 rows of Story 18.3"; fi
if grep -E '^\| E-[0-9]+ \| ' "$addendum" | awk -F'|' '{ gsub(/ /, "", $2); print $2 }' | sort | uniq -d | grep -q .; then fail "a row number of the addendum is used twice"; else pass "the rows of the addendum are numbered once each"; fi
pages_row=$(grep -E '^\| E-[0-9]+ \| The three pages' "$addendum")
restart_row=$(grep -E '^\| E-[0-9]+ \| A restart through the proxy' "$addendum")
for fact in 'X-OcuDocket-Proxy: fresh' '`install`' '`busy`' 'no-store' 'demo/state/daily-install' '/srv/state' 'DEMO_INSTALL_MINUTES' 'working default' 'a bare 502' 'a rewrite, never a redirect' '440 px' 'byte-identical'; do
  if printf '%s\n' "$pages_row" | grep -qF -- "$fact"; then pass "the pages row holds: $fact"; else fail "the pages row lacks: $fact"; fi
done
for fact in 'demo181' '250 ms' 'failure notice' 'banner 2' 'Tab B' 'pending Story 18.2' 'two Chromium tabs' 'seconds from the start'; do
  if printf '%s\n' "$restart_row" | grep -qiF -- "$fact"; then pass "the restart row holds: $fact"; else fail "the restart row lacks: $fact"; fi
done
rid=$(printf '%s\n' "$restart_row" | sed -n 's/^| \(E-[0-9]*\) .*/\1/p')
pid=$(printf '%s\n' "$pages_row" | sed -n 's/^| \(E-[0-9]*\) .*/\1/p')
if [ -n "$rid" ] && printf '%s\n' "$section3" | grep -qF "What the demo's proxy and an open screen see during a restart on the demo's server: measured on a local stack ($rid); the live re-check is pending Story 18.2."; then pass "section 3's restart line points to the restart row ($rid) and leaves the live check to Story 18.2"; else fail "section 3's restart line"; fi
if printf '%s\n' "$section3" | grep -qF 'What a proxy receives from the instance during the seconds of a restart.'; then fail "section 3 still holds the old restart line"; else pass "section 3 no longer holds the old restart line"; fi
if [ -n "$pid" ] && grep -E '^\| E-206 \| ' "$addendum" | grep -qF "a passed API path answers 502, and a page path gets the short \"starting fresh\" page ($pid)"; then pass "E-206's last sentence names the API's 502 and the page path's short form ($pid)"; else fail "E-206's last sentence"; fi

# --- the host check's rows (Story 18.4) ---

if grep -qE "^### The host check \(Story 18\.4, 2026-[0-9]{2}-[0-9]{2}\)$" "$addendum"; then pass "the addendum has the section for Story 18.4"; else fail "the addendum lacks the section for Story 18.4"; fi
rows184=$(grep -E '^\| E-[0-9]+ \| ' "$addendum" | grep 'Story 18\.4' | LC_ALL=C sort)
if [ "$(printf '%s\n' "$rows184" | grep -c .)" -ge 5 ]; then pass "the addendum holds the rows of Story 18.4 ($(printf '%s\n' "$rows184" | grep -c .))"; else fail "the addendum holds too few rows of Story 18.4"; fi
read_row=$(printf '%s\n' "$rows184" | grep 'How the host check reads and decides')
post_row=$(printf '%s\n' "$rows184" | grep "The post-check's reads and the heartbeat")
secs_row=$(printf '%s\n' "$rows184" | grep 'The seconds of a run')
vol_row=$(printf '%s\n' "$rows184" | grep 'The volume and the free-space threshold')
alert_row=$(printf '%s\n' "$rows184" | grep 'The alert means')
for fact in 'inside the `caddy` container' '`wget`' 'sign-in.json' 'access_token' 'resetNumber' 'startsFreshAt' 'serverTime' 'stdin' 'not later than' '1970' '2099' 'docker compose start iris'; do
  if printf '%s\n' "$read_row" | grep -qF -- "$fact"; then pass "the reading row holds: $fact"; else fail "the reading row lacks: $fact"; fi
done
for fact in 'iris session IRIS' 'SC_MasterTask' 'SC_SCDailyTask' 'IsRunning' 'GetProductionStatus' 'IsItemRunning' 'LastStarted' 'DEMO_CHECK_BEAT' 'never the host' 'as the container' 'heartbeat moved'; do
  if printf '%s\n' "$post_row" | grep -qiF -- "$fact"; then pass "the post-check row holds: $fact"; else fail "the post-check row lacks: $fact"; fi
done
for fact in 'nothing due' 'restores' 'starts a stopped container' 'same run'; do
  if printf '%s\n' "$secs_row" | grep -qF -- "$fact"; then pass "the seconds row holds: $fact"; else fail "the seconds row lacks: $fact"; fi
done
for fact in 'du -sk /durable' 'after the install' 'after a restore' 'df -Pk /durable' 'DEMO_MIN_FREE_MB' '4096' 'inference' 'never sourced'; do
  if printf '%s\n' "$vol_row" | grep -qF -- "$fact"; then pass "the volume row holds: $fact"; else fail "the volume row lacks: $fact"; fi
done
for fact in 'demo/log/alerts.log' 'ALERT' 'CLEARED' 'alerts.active' 'The keys are `instance`' '`start` (' '`status` (' '`restore` (' ', `task`, `items`, `heartbeat` and `space`' 'No outward service' 'DW-88' 'root'; do
  if printf '%s\n' "$alert_row" | grep -qF -- "$fact"; then pass "the alert row holds: $fact"; else fail "the alert row lacks: $fact"; fi
done
hc_ids=$(printf '%s\n' "$rows184" | sed -n 's/^| \(E-[0-9]*\) .*/\1/p' | tr '\n' ' ')
if printf '%s\n' "$section3" | grep -qF "The host check on the demo's server (its cron line, its times and the server's free space): measured on local stacks (E-210 to E-214); pending Story 18.2's deploy." && [ "$hc_ids" = "E-210 E-211 E-212 E-213 E-214 " ]; then pass "section 3's host-check line points to the rows E-210 to E-214 and leaves the server to Story 18.2"; else fail "section 3's host-check line, or the row ids: $hc_ids"; fi

# --- the daily install's rows (Story 18.5) ---

if grep -qE "^### The daily install \(Story 18\.5, 2026-[0-9]{2}-[0-9]{2}\)$" "$addendum"; then pass "the addendum has the section for Story 18.5"; else fail "the addendum lacks the section for Story 18.5"; fi
rows185=$(grep -E '^\| E-[0-9]+ \| ' "$addendum" | grep -F '(Story 18.5)' | LC_ALL=C sort)
if [ "$(printf '%s\n' "$rows185" | grep -c .)" -ge 5 ]; then pass "the addendum holds the rows of Story 18.5 ($(printf '%s\n' "$rows185" | grep -c .))"; else fail "the addendum holds too few rows of Story 18.5"; fi
seed_row=$(printf '%s\n' "$rows185" | grep "How the new volume gets the host's dataset copy")
name_row=$(printf '%s\n' "$rows185" | grep "The volume's name")
secs185_row=$(printf '%s\n' "$rows185" | grep "The install's seconds on the local stack")
foot_row=$(printf '%s\n' "$rows185" | grep 'The two-volume footprint')
fall_row=$(printf '%s\n' "$rows185" | grep "The fall-back's seconds")
keys185_row=$(printf '%s\n' "$rows185" | grep 'The keys, the files and the journal')
for fact in 'upgrade error' '--after /opt/demo/seed-volume.sh' 'prepare_s' '6 s' 'SHA-256' 'no route to GitHub' 'fetched/supplied/load/' '17 files' 'status 1' 'FetchFolder'; do
  if printf '%s\n' "$seed_row" | grep -qF -- "$fact"; then pass "the seeding row holds: $fact"; else fail "the seeding row lacks: $fact"; fi
done
for fact in '${COMPOSE_PROJECT_NAME}' 'v5.7.1' 'DEMO_VOLUME' '<project>_durable' 'pending Story 18.2'; do
  if printf '%s\n' "$name_row" | grep -qF -- "$fact"; then pass "the volume-name row holds: $fact"; else fail "the volume-name row lacks: $fact"; fi
done
for fact in '58 s' 'rounded up to whole minutes' 'at least 2 and at most 99' 'DEMO_INSTALL_MINUTES' 'X-OcuDocket-Proxy: install' 'pending Story 18.2'; do
  if printf '%s\n' "$secs185_row" | grep -qF -- "$fact"; then pass "the install-seconds row holds: $fact"; else fail "the install-seconds row lacks: $fact"; fi
done
for fact in 'du -sk /durable' '1,675,080 KB' 'twice' '4096' 'rounded up to 512 MB' 'df -Pk /durable' 'DEMO_MIN_FREE_MB'; do
  if printf '%s\n' "$foot_row" | grep -qF -- "$fact"; then pass "the footprint row holds: $fact"; else fail "the footprint row lacks: $fact"; fi
done
for fact in '21 s' 'ALERT install' 'fell-back' 'DEMO_INSTALL_WAIT=30' 'byte for byte' 'same reset number'; do
  if printf '%s\n' "$fall_row" | grep -qF -- "$fact"; then pass "the fall-back row holds: $fact"; else fail "the fall-back row lacks: $fact"; fi
done
for fact in 'DEMO_INSTALL_HOUR' 'daily-install.day' 'daily-install.run' 'post-check.pending' 'step=prepare|install|switched' '`install`' '`lock`' '`restore-wait`' 'EXIT trap' 'serverTime'; do
  if printf '%s\n' "$keys185_row" | grep -qF -- "$fact"; then pass "the keys row holds: $fact"; else fail "the keys row lacks: $fact"; fi
done
ids185=$(printf '%s\n' "$rows185" | sed -n 's/^| \(E-[0-9]*\) .*/\1/p' | tr '\n' ' ')
if printf '%s\n' "$section3" | grep -qF "The daily install on the demo's server (its time, which sets \`DEMO_INSTALL_MINUTES\`, its two-volume footprint, and the host's Compose version for \`\${COMPOSE_PROJECT_NAME}\`): measured on local stacks (E-215 to E-220); pending Story 18.2's deploy." && [ "$ids185" = "E-215 E-216 E-217 E-218 E-219 E-220 " ]; then pass "section 3's daily-install line points to the rows E-215 to E-220 and leaves the server to Story 18.2"; else fail "section 3's daily-install line, or the row ids: $ids185"; fi

# --- the deploy (Story 18.2) ---

dp=demo/deploy.sh
dh=demo/deploy-host.sh
dc=demo/deploy.conf.example
for f in "$dp" "$dh"; do
  if [ -x "$f" ] && head -n 1 "$f" | grep -qx '#!/usr/bin/env bash'; then pass "$f is executable and starts with the bash shebang"; else fail "$f's mode or shebang"; fi
  if grep -qxF 'if [ "$(id -u)" = 0 ]; then' "$f" && awk '/^if \[ "\$\(id -u\)" = 0 \]; then/ { on = 1; next } on && /exit 1/ { found = 1 } END { exit !found }' "$f"; then pass "$f refuses to run as root, with exit 1"; else fail "$f does not refuse root"; fi
  code=$(grep -vE '^[[:space:]]*#' "$f")
  if printf '%s\n' "$code" | grep -qE '(^|[^A-Za-z_-])(sudo|pgrep|reboot)([^A-Za-z_-]|$)|docker[[:space:]]+(stop|kill)'; then fail "$f uses sudo, pgrep, reboot, docker stop or docker kill"; else pass "$f uses no sudo, pgrep, reboot, docker stop or docker kill"; fi
  bad_ip=$(printf '%s\n' "$code" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' | grep -vxE '127\.0\.0\.1|0\.0\.0\.0')
  if [ -n "$bad_ip" ]; then fail "$f holds an IPv4 literal: $bad_ip"; else pass "$f holds no IPv4 literal but 127.0.0.1 and 0.0.0.0"; fi
  # demo/deploy.sh removes the one scratch tree it assembled, under a guard that names the scratch folder's own prefix
  tree_rm=$(printf '%s\n' "$code" | grep -vxF '    "$tmpbase"/ocd-deploy.*) if [ -d "$built" ]; then rm -rf -- "$built"; fi ;;' | grep -vxF '  rm -rf -- "$copy_dir"' | grep -vxF '    rm -rf -- "$copy_dir"' \
    | grep -vxF '  rm -rf -- "$env_copy"' | grep -vxF '    rm -rf -- "$env_copy"' | grep -vxF '    rm -rf -- "$d"')
  if printf '%s\n' "$tree_rm" | grep -qE 'rm[[:space:]]+-[a-z]*r|rmdir|find .*-delete|xargs[[:space:]]+rm'; then fail "$f removes a folder tree"; else pass "$f removes no folder tree beyond its own scratch tree"; fi
done
if [ "$(grep -vE '^[[:space:]]*#' "$dp" | grep -cE '(^|[^A-Za-z_-])ssh([^A-Za-z_]|$)')" = 1 ] && grep -vE '^[[:space:]]*#' "$dp" | grep -qxF 'ssh_base="ssh -o BatchMode=yes -o ConnectTimeout=20 -o ServerAliveInterval=30"'; then pass "ssh is named in one place, with BatchMode=yes"; else fail "ssh is named in more than one place, or without BatchMode=yes"; fi
if [ "$(grep -cF '$ssh_base ' "$dp")" -ge 3 ] && grep -qF -- '-e "$ssh_base"' "$dp" && grep -qE '^rssh\(\) \{ \$ssh_base' "$dp" && grep -qE '^rscript\(\) \{ \$ssh_base' "$dp"; then pass "every ssh call goes through the one ssh_base, and rsync runs over it"; else fail "an ssh call does not use ssh_base"; fi
rsync_text=$(grep -vE '^[[:space:]]*#' "$dp" | awk '/^[[:space:]]*rsync -a --delete/ { on = 1 } on { print } on && !/\\$/ { on = 0 }')
excl_ok=1
for p in '--exclude=/.env' "'--exclude=/.env.*'" '--exclude=/demo/.env' '--exclude=/demo/home/' '--exclude=/demo/state/' '--exclude=/demo/log/' '--exclude=/demo/dataset/'; do
  printf '%s\n' "$rsync_text" | grep -qF -- "$p" || excl_ok=0
done
if [ "$excl_ok" = 1 ] && [ "$(printf '%s\n' "$rsync_text" | grep -o -- '--exclude' | wc -l | tr -d ' ')" = 7 ] && ! printf '%s\n' "$rsync_text" | grep -q -- '--delete-excluded'; then pass "rsync -a --delete (the first deploy's; the update's goes to a staging folder) excludes the seven host-owned paths and never deletes an excluded one"; else fail "the rsync's excludes: $rsync_text"; fi
for need in 'DEMO_DEPLOY_TEST_RESOLVER' 'DEMO_DEPLOY_TEST_EXPOSURE' 'check|up|update|minutes|watch' 'working after' 'not working after' 'no outage seen' 'demo/state/deploy.label'; do
  if sed -n '1,/^if \[ -z "\${BASH_VERSION:-}" \]/p' "$dp" | grep -qF -- "$need"; then pass "demo/deploy.sh's header names: $need"; else fail "demo/deploy.sh's header lacks: $need"; fi
done
dp_code=$(grep -vE '^[[:space:]]*#' "$dp")
if printf '%s\n' "$dp_code" | grep -qE 'DEMO_GATE_PASSWORD=\$gate_pw \$DEMO_DEPLOY_TEST_EXPOSURE|DEMO_GATE_PASSWORD=\$gate_pw bash' && [ "$(printf '%s\n' "$dp_code" | grep -cE '\$\{?gate_pw\}?')" = 3 ] && [ "$(printf '%s\n' "$dp_code" | grep -cE '(echo|printf)[^|]*\$\{?(gate_pw|cookie)')" = 1 ] && printf '%s\n' "$dp_code" | grep -E '(echo|printf)[^|]*\$\{?cookie' | grep -q '| curl -sS -K -'; then pass "the gate password and cookie reach a child only through its environment or curl's standard input"; else fail "a secret reaches a command line or an output in demo/deploy.sh"; fi
dh_code=$(grep -vE '^[[:space:]]*#' "$dh")
if ! printf '%s\n' "$dh_code" | grep -E '\$\{?(pw|cookie|rootpw)\}?' | grep -vE 'env_set |\[ -z "\$(pw|cookie|rootpw)" \]' | grep -q . && ! printf '%s\n' "$dh_code" | grep -qE '(echo|printf)[^|]*\$\{?(pw|cookie|rootpw)\b'; then pass "demo/deploy-host.sh keeps a generated secret in a variable that only env_set and a test read"; else fail "demo/deploy-host.sh uses a secret variable elsewhere"; fi
if [ "$(printf '%s\n' "$dh_code" | grep -cE 'tr -dc .A-Za-z0-9. < /dev/urandom')" = 1 ] && printf '%s\n' "$dh_code" | grep -qxF '  if [ -z "$pw" ]; then pw=$(gen_secret 24) || die "A secret could not be generated."; env_set "$env_demo" DEMO_GATE_PASSWORD "$pw" || die "demo/.env could not be written."; fi' && printf '%s\n' "$dh_code" | grep -qF 'gen_secret 40' && printf '%s\n' "$dh_code" | grep -qF 'env_set "$env_root" OCUDOCKET_PASSWORD "$rootpw"'; then pass "the three secrets are generated from /dev/urandom (24, 40 and 24 characters) only when missing"; else fail "the secret generation"; fi
gate_writes=$(printf '%s\n' "$dh_code" | grep -E 'env_set "\$env_demo" DEMO_GATE ')
if [ "$(printf '%s\n' "$gate_writes" | grep -c .)" = 1 ] && printf '%s\n' "$gate_writes" | grep -qF 'if ! env_has "$env_demo" DEMO_GATE; then env_set "$env_demo" DEMO_GATE on'; then pass "DEMO_GATE=on is written in one place, and only when demo/.env has no DEMO_GATE= line"; else fail "DEMO_GATE is written elsewhere or without the absence test: $gate_writes"; fi
if [ "$(printf '%s\n' "$dh_code" | grep -c 'docker run ')" = 3 ] && [ "$(printf '%s\n' "$dh_code" | grep -c 'caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile')" = 2 ] && printf '%s\n' "$dh_code" | grep -qF -- '--env-file demo/.env -v "$root/demo/caddy:/etc/caddy:ro" "$caddy_image"' && printf '%s\n' "$dh_code" | grep -qxF 'caddy_image=caddy:2.11.9' && printf '%s\n' "$dh_code" | grep -qF 'cp -a /from/. /to/'; then pass "docker run starts three one-off containers of caddy:2.11.9: two validations with demo/.env and one certificate copy with cp -a"; else fail "the one-off docker run calls"; fi
if [ "$(printf '%s\n' "$dh_code" | grep -c 'compose run')" = 1 ] && printf '%s\n' "$dh_code" | grep -qF 'DEMO_VOLUME=$vol docker compose run --rm --no-deps -T --name "${vol}_seed" -e "DEMO_DATASET_ID=$id"' && printf '%s\n' "$dh_code" | grep -qF -- '-v "$root/$copy/upstream:/opt/demo/upstream:ro" -v "$root/demo/seed-volume.sh:/opt/demo/seed-volume.sh:ro"' && printf '%s\n' "$dh_code" | grep -qF 'iris --after /opt/demo/seed-volume.sh'; then pass "the seed run is the host check's command: the host copy and the script mounted read-only, the seed script as --after"; else fail "the seed run's command"; fi
if printf '%s\n' "$dh_code" | grep -E -- '--project-directory' | grep -vE 'ps --all|ps --all -q|[[:space:]](stop|start)[[:space:]]' | grep -q .; then fail "the old project is handled by a command other than ps, stop and start"; else pass "the old project is only listed, stopped and started again: never removed"; fi
if [ "$(printf '%s\n' "$dh_code" | grep -c 'docker volume rm')" = 1 ] && printf '%s\n' "$dh_code" | grep -qF 'docker volume rm "$vol"' && printf '%s\n' "$dh_code" | awk '/^rollback\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -qF 'if [ "$created_volume" = 1 ]; then' && [ "$(printf '%s\n' "$dh_code" | grep -c 'created_volume=1')" = 1 ] && ! printf '%s\n' "$dh_code" | grep -qE 'compose down[^|]*(-v|--volumes)'; then pass "only the durable volume this run created is removed, in the rollback, and compose down never takes volumes"; else fail "the deploy's volume removal"; fi
if printf '%s\n' "$dh_code" | awk '/^step_install\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -qF 'bash ./install.sh </dev/null' && [ "$(printf '%s\n' "$dh_code" | grep -c 'install.sh')" -ge 2 ]; then pass "the host runs ./install.sh itself, unchanged"; else fail "the install step does not run ./install.sh"; fi
install_text=$(printf '%s\n' "$dh_code" | awk '/^step_install\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }')
a=$(printf '%s\n' "$install_text" | grep -n 'compose --project-directory "\$old" stop' | head -n 1 | cut -d: -f1)
b=$(printf '%s\n' "$install_text" | grep -n 'bash ./install.sh' | head -n 1 | cut -d: -f1)
c=$(printf '%s\n' "$install_text" | grep -n 'docker compose create' | head -n 1 | cut -d: -f1)
d=$(printf '%s\n' "$install_text" | grep -n 'docker compose build iris' | head -n 1 | cut -d: -f1)
e=$(printf '%s\n' "$install_text" | grep -n 'docker compose run' | head -n 1 | cut -d: -f1)
if [ -n "$a" ] && [ -n "$b" ] && [ -n "$c" ] && [ -n "$d" ] && [ -n "$e" ] && [ "$d" -lt "$e" ] && [ "$e" -lt "$c" ] && [ "$c" -lt "$a" ] && [ "$a" -lt "$b" ]; then pass "the install step runs build, seed, create, the old project's stop and ./install.sh in that order"; else fail "the order of the install step ($d $e $c $a $b)"; fi
starts=$(printf '%s\n' "$install_text" | grep -E 'docker compose (up|start)' | sed -E 's/^[[:space:]]*//; s/ <\/dev\/null.*//; s/ \|\|.*//')
up_at=$(printf '%s\n' "$install_text" | grep -n 'docker compose up -d caddy gateway' | head -n 1 | cut -d: -f1)
if [ "$starts" = "docker compose up -d caddy gateway" ] && [ -n "$up_at" ] && [ "$up_at" -gt "$b" ]; then pass "the install step starts only the proxy and the gateway itself, after ./install.sh, which starts the instance and Superset after the old project has stopped"; else fail "the install step starts the new project before ./install.sh, or starts more than the proxy and the gateway: $starts"; fi
if [ "$(printf '%s\n' "$dh_code" | grep -c 'step_update() {')" = 1 ] && printf '%s\n' "$dh_code" | awk '/^step_update\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -qF 'docker compose up -d caddy gateway' && printf '%s\n' "$dh_code" | awk '/^step_update\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -qF 'docker compose restart caddy gateway'; then pass "the update step is docker compose up -d caddy gateway, then docker compose restart caddy gateway"; else fail "the update step"; fi
if printf '%s\n' "$dh_code" | grep -qF 'for key in task items heartbeat start instance; do' && printf '%s\n' "$dh_code" | grep -qF 'bash demo/host-check.sh </dev/null'; then pass "the post-check runs the host check and fails on task, items, heartbeat, start or instance"; else fail "the post-check step"; fi
if printf '%s\n' "$dh_code" | grep -qF 'n=$(((10#$secs + 59) / 60))' && printf '%s\n' "$dh_code" | grep -qF 'if [ "$n" -lt 2 ]; then n=2; fi' && printf '%s\n' "$dh_code" | grep -qF 'if [ "$n" -gt 99 ]; then n=99; fi' && printf '%s\n' "$dh_code" | grep -qF "grep -E '^[^ ]+ installed .*seconds=[0-9]+' demo/log/host-check.log"; then pass "minutes rounds the latest installed line's seconds up to whole minutes, from 2 to 99"; else fail "the minutes rule"; fi
if [ "$(printf '%s\n' "$dh_code" | grep -cE '^[[:space:]]*env_set "\$env_demo" DEMO_INSTALL_MINUTES')" = 1 ] && ! printf '%s\n' "$dh_code" | awk '/^step_configure\(\) \{/ { on = 1 } on { print } on && /^}/ { exit }' | grep -q 'DEMO_INSTALL_MINUTES'; then pass "DEMO_INSTALL_MINUTES is written by the minutes step alone"; else fail "DEMO_INSTALL_MINUTES is written elsewhere"; fi
for need in 'check|preflight|state|configure|secret|home|dataset|validate|install|update|update-begin|update-hold|update-tag|update-build|update-install|update-end|update-abort|postcheck|cron|minutes|label|log' 'DEMO_DEPLOY_ROOT' 'demo/log/install-iris.log' 'never sudo' 'The actions are configure, home, dataset, validate, build, seed, create, certs, stop-old, install, rollback, update'; do
  if grep -qF -- "$need" "$dh"; then pass "demo/deploy-host.sh names: $need"; else fail "demo/deploy-host.sh lacks: $need"; fi
done
used_actions=$(printf '%s\n' "$dh_code" | grep -oE '(^|[^a-z_])log [a-z-]+ "' | sed 's/^[^l]*log //; s/ "$//' | LC_ALL=C sort -u | tr '\n' ' ')
for act in configure home dataset validate build seed create certs stop-old install rollback update postcheck cron minutes label; do
  case " $used_actions " in *" $act "*) ;; *) fail "demo/deploy-host.sh never logs the action $act"; esac
done
header_actions=$(sed -n 's/^# <UTC> <action> <text>. The actions are \(.*\)/\1/p' "$dh" | head -n 1)
case $header_actions in *rollback*) pass "demo/deploy-host.sh's header lists the actions it logs" ;; *) fail "the action list in demo/deploy-host.sh's header" ;; esac
if grep -qxF 'DEMO_DEPLOY_HOST=' "$dc"; then
  dc_names=$(grep -vE '^[[:space:]]*(#|$)' "$dc" | sed 's/=.*//' | tr '\n' ' ')
  if [ "$dc_names" = "DEMO_DEPLOY_HOST DEMO_DEPLOY_SSH_KEY DEMO_DEPLOY_DIR DEMO_DEPLOY_OLD DEMO_DEPLOY_BASE DEMO_DEPLOY_INSECURE DEMO_SITE DEMO_ALIASES DEMO_WEATHER_UPSTREAM DEMO_WEATHER_PATH DEMO_WEATHER_SERVICE DEMO_INSTALL_HOUR DEMO_MIN_FREE_MB DEMO_BIND DEMO_HTTP_PORT DEMO_HTTPS_PORT OCUDOCKET_DATASET OCUDOCKET_WEATHER_SOURCE OCUDOCKET_STEPS " ]; then pass "demo/deploy.conf.example lists the 19 names the deploy takes"; else fail "demo/deploy.conf.example names: $dc_names"; fi
else
  fail "demo/deploy.conf.example does not start from DEMO_DEPLOY_HOST="
fi
if grep -vE '^[[:space:]]*(#|$)' "$dc" | grep -vqE '^[A-Z_]+=$'; then fail "demo/deploy.conf.example holds a value"; else pass "demo/deploy.conf.example holds names only"; fi
if grep -vE '^[[:space:]]*(#|$)' "$dc" | grep -qE '^(DEMO_GATE|OCUDOCKET_PASSWORD|DEMO_INSTALL_MINUTES)'; then fail "demo/deploy.conf.example names a gate value, a password or the minutes"; else pass "demo/deploy.conf.example names no gate value, no password and not the minutes"; fi
if awk '/^[A-Z_]+=$/ { if (prev !~ /^#/ && prev !~ /^[A-Z_]+=$/) bad = 1 } { prev = $0 } END { exit bad }' "$dc"; then pass "every group of names in demo/deploy.conf.example has its comment line above"; else fail "a name in demo/deploy.conf.example has no comment above it"; fi
if grep -qF 'OCUDOCKET_PASSWORD' "$example" && grep -qF 'demo/deploy.conf.example' "$example"; then pass "demo/.env.example names OCUDOCKET_PASSWORD (generated on the host) and points to demo/deploy.conf.example"; else fail "demo/.env.example lacks OCUDOCKET_PASSWORD or the pointer to the deploy config"; fi
if git check-ignore -q demo/deploy.conf >/dev/null 2>&1 || ! git ls-files --error-unmatch demo/deploy.conf >/dev/null 2>&1; then pass "no deploy.conf is tracked"; else fail "a deploy.conf is tracked"; fi
if git ls-files -co --exclude-standard | grep -E '(^|/)deploy\.conf$' | grep -q .; then fail "a deploy.conf is in the tree"; else pass "no deploy.conf is in the tree"; fi

# the addendum's rows of Story 18.2 (AC 1)
if grep -qE "^### The demo's deploy \(Story 18\.2, 2026-[0-9]{2}-[0-9]{2}\)$" "$addendum"; then pass "the addendum has the section for Story 18.2"; else fail "the addendum lacks the section for Story 18.2"; fi
e149=$(grep -E '^\| E-221 \| ' "$addendum")
e150=$(grep -E '^\| E-222 \| ' "$addendum")
e148n=$(grep -nE '^\| E-220 \| ' "$addendum" | cut -d: -f1)
e149n=$(grep -nE '^\| E-221 \| ' "$addendum" | cut -d: -f1)
e150n=$(grep -nE '^\| E-222 \| ' "$addendum" | cut -d: -f1)
if [ -n "$e148n" ] && [ "$e148n" -lt "$e149n" ] && [ "$e149n" -lt "$e150n" ] && [ "$(grep -cE '^\| E-(221|222) \| ' "$addendum")" = 2 ]; then pass "the rows E-221 and E-222 follow E-220, once each and in order"; else fail "the rows E-221 and E-222"; fi
for fact in '`./install.sh`' 'seed 6 to 8 s' 'certificates' 'byte for byte' 'no file' 'cp -a' 'exited' 'Cache-Control: no-cache' 'X-OcuDocket-Proxy: gate' '17 files' 'rollback' 'mode 600' 'removed the one durable volume' 'OCUDOCKET_AS_OF' 'second deploy' 'pending'; do
  if printf '%s\n' "$e149" | grep -qF -- "$fact"; then pass "the E-221 row holds: $fact"; else fail "the E-221 row lacks: $fact"; fi
done
for fact in 'U-28' 'U-29' 'U-40' 's-4vcpu-8gb' 'nyc3' '48 USD a month' 'resizing the existing server' '2026-12-03 at 05:19Z' 'No new proposal' 'nothing was bought' 'Ubuntu 24.04' '4 vCPU' '7.9 GB' '154 GB' 'Docker Engine 29.10.1' 'Compose 5.8.1' 'docker group' 'no `sudo`' 'umask 0002' 'no crontab' 'DW-77' 'no check that resolves an internal name' 'below 26.0'; do
  if printf '%s\n' "$e150" | grep -qF -- "$fact"; then pass "the E-222 row holds: $fact"; else fail "the E-222 row lacks: $fact"; fi
done
if printf '%s\n' "$e150" | grep -qiE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+ |ssh-|\.pem|digitalocean|droplet|ocudocket\.com'; then fail "the E-222 row names an address, a key or a provider"; else pass "the E-222 row names no address, key path or provider"; fi
if printf '%s\n' "$section3" | grep -qF "The demo's deploy on the server (the live run, its timings, Sam's screen through the gate, the crash return, the reboot, the weather gateway): measured locally (E-221); host facts read-only (E-222); the live run pending the lead's smoke."; then pass "section 3 points to E-221 and E-222 and leaves the live run to the lead's smoke"; else fail "section 3's deploy line"; fi

# --- the outside check (Story 18.6) ---

for f in demo/outside-check.py demo/host-signal.py; do
  if [ -x "$f" ] && head -n 1 "$f" | grep -qx '#!/usr/bin/env python3' && python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$f"; then pass "$f is executable, starts with the python3 shebang and parses"; else fail "$f's mode, shebang or syntax"; fi
  imports=$(grep -E '^(import|from)[[:space:]]' "$f" | sed 's/^import //' | LC_ALL=C sort | tr '\n' ' ')
  if python3 -I -c 'import sys
mods = {l.split()[1].split(".")[0] for l in open(sys.argv[1]) if l.startswith(("import ", "from "))}
sys.exit(0 if mods <= {"calendar", "datetime", "http", "importlib", "json", "os", "re", "ssl", "sys", "time", "urllib"} else 1)' "$f" 2>/dev/null; then pass "$f imports the standard library only ($imports)"; else fail "$f imports: $imports"; fi
  if [ -z "$(grep -vE '^[[:space:]]*#' "$f" | grep -E 'docker compose exec|docker exec|iris session|irispython')" ]; then pass "$f runs nothing in the instance"; else fail "$f reaches into the instance"; fi
done
if [ -x ci/tests/demo-outside-check.test.sh ] && head -n 1 ci/tests/demo-outside-check.test.sh | grep -qx '#!/usr/bin/env bash'; then pass "ci/tests/demo-outside-check.test.sh is executable and starts with the bash shebang"; else fail "ci/tests/demo-outside-check.test.sh's mode or shebang"; fi
outside_rule=$(awk '/^[[:space:]]*@outside \{/ { on = 1 } on { print } on && /^[[:space:]]*handle @outside \{/ { inhandle = 1 } inhandle && /^[[:space:]]*\}/ { exit }' "$proxy")
if [ -n "$outside_rule" ] && ! printf '%s\n' "$outside_rule" | grep -q 'DEMO_GATE}' && printf '%s\n' "$outside_rule" | grep -qE 'cookie\.ocudocket_gate\} == .\{\$DEMO_GATE_COOKIE\}. && size\(.\{\$DEMO_GATE_COOKIE\}.\) >= 32' && printf '%s\n' "$outside_rule" | grep -qxE '[[:space:]]*header Cache-Control no-store' && printf '%s\n' "$outside_rule" | grep -qxE '[[:space:]]*rewrite \* /outside.json' && printf '%s\n' "$outside_rule" | grep -qxE '[[:space:]]*root \* /srv/state' && printf '%s\n' "$outside_rule" | grep -qxE '[[:space:]]*method GET HEAD'; then
  pass "the @outside rule: GET and HEAD, the gate cookie of at least 32 characters and no DEMO_GATE clause, no-store, one rewrite to /srv/state/outside.json"
else
  fail "the @outside rule: $(printf '%s\n' "$outside_rule" | tr '\n' ' ')"
fi
a=$(grep -n '@outside {' "$proxy" | head -n 1 | cut -d: -f1)
b=$(grep -n '@file {' "$proxy" | head -n 1 | cut -d: -f1)
if [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ] && [ "$(grep -c 'rewrite \* /outside.json' "$proxy")" = 1 ]; then pass "the @outside rule comes before the proxy's file rule, and is the only rewrite to /outside.json"; else fail "the place of the @outside rule"; fi
if sed -n '1,/^# Environment it reads/p' "$hc" | grep -qF 'demo/state/outside.json' && sed -n '1,/^# Environment it reads/p' "$hc" | grep -qF 'python3 -I demo/host-signal.py'; then pass "the host check's header names outside.json and python3 -I demo/host-signal.py"; else fail "the host check's header lacks outside.json or host-signal.py"; fi
if [ "$(printf '%s\n' "$hc_code" | grep -c 'write_signal$')" = 3 ] && printf '%s\n' "$hc_code" | grep -qF 'mv -f -- "$tmp_file" "$out_file"' && printf '%s\n' "$hc_code" | grep -qF 'dc logs --no-color --no-log-prefix --since 24h gateway'; then pass "the host check calls write_signal at its three exits (the skip, the code update and the run) and writes the file by a rename"; else fail "the host check's write_signal"; fi
if grep -qE '^### The outside check \(Story 18\.6, 2026-[0-9]{2}-[0-9]{2}\)$' "$addendum"; then pass "the addendum has the section for Story 18.6"; else fail "the addendum lacks the section for Story 18.6"; fi
rows186=$(grep -E '^\| E-[0-9]+ \| ' "$addendum" | grep -F '(Story 18.6' | LC_ALL=C sort)
ids186=$(printf '%s\n' "$rows186" | sed -n 's/^| \(E-[0-9]*\) .*/\1/p' | tr '\n' ' ')
if [ "$ids186" = "E-224 E-225 E-226 " ]; then pass "the addendum holds the rows E-224 to E-226 of Story 18.6"; else fail "the rows of Story 18.6: $ids186"; fi
e152=$(printf '%s\n' "$rows186" | grep '^| E-224 ')
e153=$(printf '%s\n' "$rows186" | grep '^| E-225 ')
e154=$(printf '%s\n' "$rows186" | grep '^| E-226 ')
for fact in 'failed scheduled run' 'inference' 'DEMO_GATE_PASSWORD' 'default branch' 'DW-88' 'issues: write' 'alerts.active' 'install' 'lock' '4 notices an hour' 'DEMO_INSTALL_HOUR'; do
  if printf '%s\n' "$e152" | grep -qF -- "$fact"; then pass "the E-224 row holds: $fact"; else fail "the E-224 row lacks: $fact"; fi
done
for fact in '129,600 s' '600 s' '3,600 s' '1,800 s' '3 times in all' '15 s apart' '20 s' '9 times' '1970' '2099' 'Story 18.9'; do
  if printf '%s\n' "$e153" | grep -qF -- "$fact"; then pass "the E-225 row holds: $fact"; else fail "the E-225 row lacks: $fact"; fi
done
for fact in 'outside.json.<PID>' 'mode 600' '--since 24h' 'State.StartedAt' 'X-Ocudocket-Proxy: refused' 'no-store' '/srv/state/outside.json' 'DEMO_GATE=off' 'demo186o' 'ALERT host-alerts 1 active'; do
  if printf '%s\n' "$e154" | grep -qF -- "$fact"; then pass "the E-226 row holds: $fact"; else fail "the E-226 row lacks: $fact"; fi
done
if printf '%s\n' "$rows186" | grep -qiE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+ |ssh-|\.pem|ocudocket\.com'; then fail "a row of Story 18.6 names an address, a key or a host"; else pass "the rows of Story 18.6 name no address, key or host"; fi
if printf '%s\n' "$section3" | grep -qF "The outside check against the demo's server and its scheduled runs: measured locally (E-224 to E-226); the live run pending the lead's smoke; the scheduled runs and the owner's notice pending the owner's secret and the workflow's landing on the trunk."; then pass "section 3 points to E-224 to E-226 and names what is pending"; else fail "section 3's line for the outside check"; fi

# --- the release test (Story 18.7) ---

for f in demo/release-test.py demo/accounts-check.sh demo/tests/release.test.sh ci/tests/demo-release-test.test.sh; do
  if [ -x "$f" ]; then pass "$f is executable"; else fail "$f is not executable"; fi
done
if head -n 1 demo/release-test.py | grep -qx '#!/usr/bin/env python3' && python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' demo/release-test.py; then pass "demo/release-test.py starts with the python3 shebang and parses"; else fail "demo/release-test.py's shebang or syntax"; fi
if head -n 1 demo/accounts-check.sh | grep -qx '#!/usr/bin/env bash' && head -n 1 demo/tests/release.test.sh | grep -qx '#!/usr/bin/env bash'; then pass "demo/accounts-check.sh and demo/tests/release.test.sh start with the bash shebang"; else fail "the shebang of accounts-check.sh or release.test.sh"; fi
if python3 -I -c 'import sys
mods = {l.split()[1].split(".")[0] for l in open(sys.argv[1]) if l.startswith(("import ", "from "))}
sys.exit(0 if mods <= {"base64", "importlib", "json", "os", "re", "secrets", "shlex", "string", "subprocess", "sys", "urllib"} else 1)' demo/release-test.py; then pass "demo/release-test.py imports the standard library only"; else fail "demo/release-test.py imports a third-party module"; fi
if grep -vE '^[[:space:]]*#' demo/release-test.py | grep -E 'docker compose exec|docker exec|iris session|irispython' | grep -q .; then fail "demo/release-test.py reaches into the instance"; else pass "demo/release-test.py runs nothing in the instance"; fi
if sed -n '1,/^set -u/p' demo/accounts-check.sh | grep -qE 'iris session IRIS -U' && [ "$(grep -c 'iris session IRIS -U' demo/accounts-check.sh)" -le 3 ]; then pass "demo/accounts-check.sh names its one way into the instance: docker compose exec -T iris iris session IRIS -U"; else fail "demo/accounts-check.sh's way into the instance"; fi
if sed -n '1,/^set -u/p' demo/check-exposure.sh | grep -qF -- '--more <file>' && grep -qF -- '--more)' demo/check-exposure.sh; then pass "demo/check-exposure.sh documents and parses --more <file>"; else fail "demo/check-exposure.sh lacks --more"; fi
bash demo/check-exposure.sh --more >/dev/null 2>&1
more_rc1=$?
bash demo/check-exposure.sh --more /nonexistent/file http://127.0.0.1:1 >/dev/null 2>&1
more_rc2=$?
if [ "$more_rc1" -eq 2 ] && [ "$more_rc2" -eq 2 ]; then pass "demo/check-exposure.sh: --more with no file, and with a file that cannot be read, are usage errors (exit 2)"; else fail "demo/check-exposure.sh: a bad --more exited $more_rc1 and $more_rc2, not 2"; fi
# The password-change rows of check-exposure.sh's own list, one pin per form, page and prefix. The matrix list below names a sample;
# this loop holds the whole set the spec names (plain, lower, upper and mixed case, .CLS, the .zen form of the dialog, a
# percent-encoded letter, a double-encoded letter, an encoded dot, a trailing /, a ;x parameter, HEAD, and POST) for both pages under
# each of /csp/sc/, /ocudocket/ and /ocudocket/api/, and each regex names its page, so that a dropped row is red.
pw_rows=$(awk '/^paths=\$\(cat <<.LIST.$/ { on = 1; next } /^LIST$/ { on = 0 } on && NF' demo/check-exposure.sh)
pw_missing=""
pw_want() { # <prefix> <page> <label> <regex> [<a second regex the same row matches>]
  printf '%s\n' "$pw_rows" | grep -E "$4" | grep -qE "${5:-.}" || pw_missing="$pw_missing [$1 $2: $3]"
}
pw_ci() { # <text>: a regex that matches the text in any letter case, its dots literal
  printf '%s' "$1" | awk '{ o = ""; for (i = 1; i <= length($0); i++) { c = substr($0, i, 1); if (c ~ /[A-Za-z]/) o = o "[" tolower(c) toupper(c) "]"; else if (c == ".") o = o "\\."; else o = o c } printf "%s", o }'
}
for pw_pfx in /csp/sc/ /ocudocket/ /ocudocket/api/; do
  for pw_page in PasswordChange UI.Portal.Dialog.ChangePassword; do
    pw_low=$(printf '%s' "$pw_page" | tr 'A-Z' 'a-z' | sed 's/\./\\./g')
    pw_up=$(printf '%s' "$pw_page" | tr 'a-z' 'A-Z' | sed 's/\./\\./g')
    pw_pg=$(printf '%s' "$pw_page" | sed 's/\./\\./g')
    case $pw_page in PasswordChange) pw_head='CSP\.Password' ;; *) pw_head='CSP\.UI\.Portal\.Dialog\.' ;; esac
    pw_stem="${pw_pfx}(_|%25)"
    pw_want "$pw_pfx" "$pw_page" plain "^GET ${pw_stem}CSP\\.${pw_pg}\\.cls\$"
    pw_want "$pw_pfx" "$pw_page" lower "^GET ${pw_stem}csp\\.${pw_low}\\.cls\$"
    pw_want "$pw_pfx" "$pw_page" upper "^GET ${pw_stem}CSP\\.${pw_up}\\.(cls|CLS)\$"
    pw_want "$pw_pfx" "$pw_page" mixed "^GET ${pw_stem}$(pw_ci "CSP.${pw_page}.cls")\$" '[a-z][A-Z][a-z][A-Z]'
    pw_want "$pw_pfx" "$pw_page" CLS "^GET ${pw_stem}CSP\\.${pw_pg}\\.CLS\$"
    pw_want "$pw_pfx" "$pw_page" encoded-letter "^GET ${pw_stem}${pw_head}[A-Za-z]*%[4-7][0-9A-Fa-f][A-Za-z.]*\\.cls\$"
    pw_want "$pw_pfx" "$pw_page" double-encoded-letter "^GET ${pw_stem}${pw_head}[A-Za-z]*%25[4-7][0-9A-Fa-f][A-Za-z.]*\\.cls\$"
    pw_want "$pw_pfx" "$pw_page" encoded-dot "^GET ${pw_stem}CSP(\\.|%2E)${pw_pg}(\\.|%2E)cls\$" '%2E'
    pw_want "$pw_pfx" "$pw_page" trailing-slash "^GET ${pw_stem}CSP\\.${pw_pg}\\.cls/\$"
    pw_want "$pw_pfx" "$pw_page" path-parameter "^GET ${pw_stem}CSP\\.${pw_pg}\\.cls;x\$"
    pw_want "$pw_pfx" "$pw_page" HEAD "^HEAD ${pw_stem}CSP\\.${pw_pg}\\.cls\$"
    pw_want "$pw_pfx" "$pw_page" POST "^POST ${pw_stem}CSP\\.${pw_pg}\\.cls\$"
  done
  pw_want "$pw_pfx" dialog zen-form "^GET ${pw_pfx}(_|%25)CSP\\.UI\\.Portal\\.Dialog\\.ChangePassword\\.zen\$"
done
if [ -z "$pw_missing" ]; then pass "check-exposure.sh asks both password-change pages in every form the spec names, under /csp/sc/, /ocudocket/ and /ocudocket/api/"; else fail "check-exposure.sh lacks password-change rows:$(printf '%s' "$pw_missing" | cut -c1-400)"; fi
if grep -qF 'head -c 65536' demo/check-exposure.sh && grep -qE 'POST.*--data-binary "\$big"' demo/check-exposure.sh; then pass "check-exposure.sh sends a POST probe with a 64 KB body"; else fail "check-exposure.sh's POST probe has no 64 KB body"; fi
rp=demo/release-paths.txt
rows_rp=$(grep -vE '^[[:space:]]*(#|$)' "$rp")
if [ -n "$rows_rp" ] && ! printf '%s\n' "$rows_rp" | grep -vE '^(GET|HEAD|POST) /[^ ]*$' | grep -q .; then pass "every row of $rp is METHOD path"; else fail "a row of $rp is not METHOD path"; fi
n_rows=$(printf '%s\n' "$rows_rp" | wc -l | tr -d ' ')
rows_sc=$(printf '%s\n' "$rows_rp" | grep '^GET /csp/sc/')
if ! printf '%s\n' "$rows_rp" | grep -q '^GET /csp/sc/%25'; then pass "$rp spells a leading % as _ under /csp/sc/ (the proxy refuses a % there before its allow-list is asked)"; else fail "$rp has a /csp/sc/ row spelled with %25, which never reaches the allow-list"; fi
n_ens=$(printf '%s\n' "$rows_sc" | grep -c 'EnsPortal\.')
if [ -d irislib/EnsPortal ]; then
  want_ens=$(find irislib/EnsPortal -name '*.cls' | wc -l | tr -d ' ')
else
  want_ens=219
fi
if [ "$n_ens" -ge "$want_ens" ]; then pass "$rp has a row for each of the $want_ens EnsPortal classes ($n_ens rows)"; else fail "$rp has $n_ens EnsPortal rows, fewer than $want_ens"; fi
if [ -d irislib/%DeepSee/UI ]; then
  want_ui=$(find irislib/%DeepSee/UI -name '*.cls' | wc -l | tr -d ' ')
else
  want_ui=87
fi
if [ "$(printf '%s\n' "$rows_sc" | grep -c '_DeepSee\.UI\.\|%25DeepSee\.UI\.')" -ge "$want_ui" ]; then pass "$rp has a row under /csp/sc/ for each of the $want_ui %DeepSee.UI classes"; else fail "$rp has fewer than $want_ui %DeepSee.UI rows under /csp/sc/"; fi
# Every page of %DeepSee.UserPortal but Home and DashboardViewer is a row (the paths the dashboards need stay out).
if [ -d irislib/%DeepSee/UserPortal ]; then
  want_up=$(find irislib/%DeepSee/UserPortal -name '*.cls' | wc -l | tr -d ' ')
  want_up=$((want_up - 2))
else
  want_up=15
fi
n_up=$(printf '%s\n' "$rows_sc" | grep -c '_DeepSee\.UserPortal\.\|%25DeepSee\.UserPortal\.')
if [ "$n_up" -ge "$want_up" ]; then pass "$rp has a row for each of the $want_up %DeepSee.UserPortal classes but Home and DashboardViewer ($n_up rows)"; else fail "$rp has $n_up %DeepSee.UserPortal rows, fewer than $want_up"; fi
for need in 'GET /csp/sc/_DeepSee.UI.Analyzer.zen' 'GET /csp/sc/_DeepSee.UI.Architect.zen' 'GET /csp/sc/EnsPortal.ProductionConfig.zen' 'GET /csp/sys/%25CSP.Portal.Home.zen' 'GET /csp/sys/mgr/' 'GET /csp/sys/sec/' 'GET /csp/sys/op/' 'GET /csp/sys/exp/' 'GET /csp/sys/bi/'; do
  if printf '%s\n' "$rows_rp" | grep -qF -- "$need"; then pass "$rp holds: $need"; else fail "$rp lacks: $need"; fi
done
if [ "$n_rows" -ge 300 ]; then pass "$rp holds $n_rows rows"; else fail "$rp holds only $n_rows rows"; fi
if printf '%s\n' "$rows_rp" | grep -E ' /ocudocket(/|$)|^[A-Z]+ /csp/sc/_DeepSee\.UserPortal\.(Home|DashboardViewer)\.zen$|^[A-Z]+ /csp/sc/%25(CSP\.Broker|ZEN\.SVGComponent\.svgPage)\.cls$|^[A-Z]+ /csp/sc/[A-Za-z0-9_]+\.(js|css)$|^[A-Z]+ /csp/sc/(deepsee|images|portal)/' | grep -q .; then fail "a row of $rp is a path the proxy passes"; else pass "no row of $rp is a path the proxy passes"; fi
for f in demo/release-test.py demo/release-paths.txt demo/accounts-check.sh demo/tests/release.test.sh demo/tests/browser/broker-query.spec.mjs ci/tests/demo-release-test.test.sh; do
  if grep -qiE 'blocked|weak|vulnerab|exploit|attack' "$f"; then fail "$f holds a word the public text does not use: $(grep -iEo 'blocked|weak|vulnerab|exploit|attack' "$f" | sort -u | tr '\n' ' ')"; else pass "$f calls no account blocked and explains no weakness"; fi
done
if grep -qE 'tests/browser|\*\.spec\.mjs' demo/tests/stack.test.sh && [ -f demo/tests/browser/broker-query.spec.mjs ]; then pass "the broker query spec sits with the other browser specs"; else fail "the broker query spec's place"; fi
if grep -q "OCD_DEMO_OUTCOME" demo/tests/browser/broker-query.spec.mjs && grep -qE 'DW74 \$\{outcome\}' demo/tests/browser/broker-query.spec.mjs; then pass "the broker query spec writes one DW74 line to OCD_DEMO_OUTCOME"; else fail "the broker query spec's outcome line"; fi
rel_rows=$(grep -E '^\| E-[0-9]+ \| ' "$addendum" | grep -F '(Story 18.7' | LC_ALL=C sort)
ids187=$(printf '%s\n' "$rel_rows" | sed -n 's/^| \(E-[0-9]*\) .*/\1/p' | tr '\n' ' ')
if grep -qE '^### The release test \(Story 18\.7, 2026-[0-9]{2}-[0-9]{2}\)$' "$addendum"; then pass "the addendum has the section for Story 18.7"; else fail "the addendum lacks the section for Story 18.7"; fi
if [ "$ids187" = "E-228 E-229 E-230 " ]; then pass "the addendum holds the rows E-228 to E-230 of Story 18.7"; else fail "the rows of Story 18.7: $ids187"; fi
e156=$(printf '%s\n' "$rel_rows" | grep '^| E-228 ')
e157=$(printf '%s\n' "$rel_rows" | grep '^| E-229 ')
e158=$(printf '%s\n' "$rel_rows" | grep '^| E-230 ')
# The row states the result only (DW-143): what the check does and where the password is not, and none of how the platform defines it.
for fact in 'The accounts the image ships and the password they are created with (Story 18.7)' 'try that password for each account the image ships' 'It is in no file of the tree and in no line of output' 'a quoted literal in every file under `demo/` and in `ci/tests/demo-*.test.sh`' 'no account record changes because of it'; do
  if printf '%s\n' "$e156" | grep -qF -- "$fact"; then pass "the E-228 row holds: $fact"; else fail "the E-228 row lacks: $fact"; fi
done
digest_hits='import hashlib, re, sys; w = re.findall(r"[a-z0-9]+", sys.argv[1].lower()); f = {hashlib.sha256(" ".join(w[i:i + k]).encode()).hexdigest()[:16] for k in range(1, 7) for i in range(len(w) - k + 1)}; print(sum(d in f for d in sys.argv[2:]))' # the words of the removed detail, as the first 16 hex digits of their sha256, so that this file does not spell them
n156=$(python3 -I -c "$digest_hits" "$e156" 1948fe5b46cddb91 9ebcd68ba078909d cc08c9fd6c7117c6 2af690d1c5648d34 a1ea8f8747a5b584 0afed6353b15a213 af0ce6b92e0fc866); [ "$n156" = 0 ] && pass "the E-228 row names none of the 7 words of the removed detail" || fail "the E-228 row names $n156 of the 7 words of the removed detail"
# The docstring of demo/release-test.py says only what the variable is and how it is handled (DW-143).
shipped_entry=$(python3 -I -c 'import re, sys; m = re.search(r"^  DEMO_SHIPPED_PASSWORD(.*?)^  DEMO_RELEASE_TEST_EXPOSURE", open(sys.argv[1], encoding="utf-8").read(), re.S | re.M); print(" ".join(m.group(1).split()) if m else "no entry")' demo/release-test.py)
want_entry="the password the image's accounts are created with. It is never committed, never printed, and never put on a command line or in a URL: it goes into request bodies and the Authorization header only."
if [ "$shipped_entry" = "$want_entry" ]; then pass "demo/release-test.py's DEMO_SHIPPED_PASSWORD entry says only what the variable is and how it is handled"; else fail "demo/release-test.py's DEMO_SHIPPED_PASSWORD entry: $shipped_entry"; fi
nrt=$(python3 -I -c "$digest_hits" "$(cat demo/release-test.py)" 2af690d1c5648d34 af0ce6b92e0fc866 1948fe5b46cddb91 506b4996d77be9e1); [ "$nrt" = 0 ] && pass "demo/release-test.py names none of the 4 words of the removed detail" || fail "demo/release-test.py names $nrt of the 4 words of the removed detail"
for fact in 'api-login' 'viewer-basic' 'broker-form' 'screen-form-post' 'release-paths.txt' 'requests' 'seconds' 'demo187'; do
  if printf '%s\n' "$e157" | grep -qF -- "$fact"; then pass "the E-229 row holds: $fact"; else fail "the E-229 row lacks: $fact"; fi
done
for fact in 'accounts-check.sh' 'installEnded' 'reset.sh' 'DW-74' 'DW74'; do
  if printf '%s\n' "$e158" | grep -qF -- "$fact"; then pass "the E-230 row holds: $fact"; else fail "the E-230 row lacks: $fact"; fi
done
if printf '%s\n' "$rel_rows" | grep -qiE 'blocked|weak|vulnerab|exploit|attack|[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+ |ssh-|\.pem|ocudocket\.com'; then fail "a row of Story 18.7 holds a word the public text does not use, an address or a host"; else pass "the rows of Story 18.7 call no account blocked, explain no weakness and name no address or host"; fi
if printf '%s\n' "$section3" | grep -qF 'A default sign-in against each account the image ships, and its password change: measured on local stacks (E-228 to E-230); the live run pending the lead'"'"'s smoke.'; then pass "section 3 points to E-228 to E-230 and leaves the live run to the lead's smoke"; else fail "section 3's line for the shipped accounts"; fi

# --- check-exposure.sh itself (QA): it must fail on a leak, pass on a closed front door and never print the password ---
# A stand-in front door in Python (standard library only), on a free loopback port. It is not the proxy; it only answers as one
# would, so that the check's own verdicts and exit codes are pinned with no Docker.

if command -v python3 >/dev/null 2>&1 && command -v curl >/dev/null 2>&1; then
  scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-demo-files.XXXXXX")
  trap 'for p in $(cat "$scratch"/*.pid 2>/dev/null); do kill "$p" 2>/dev/null; done; rm -rf -- "$scratch"' EXIT
  cat > "$scratch/door.py" <<'PYEOF'
import http.server, os, sys

mode = sys.argv[1]          # leaky: answers 200 to everything; closed: the allow-list of the check's own paths only;
                            # leakgate / leaksigned: closed, but /csp/sys/UtilHome.csp answers 200 to the gate cookie / to the
                            # bearer token with the session cookie
gate_pw = sys.argv[2]       # the gate password, or "" for no gate
cookie = "c" * 40

class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.0"
    def log_message(self, *a):
        pass
    def send(self, code, body=b"", headers=()):
        self.send_response(code)
        for k, v in headers:
            self.send_header(k, v)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def handle_any(self):
        n = int(self.headers.get("Content-Length", "0") or 0)
        data = self.rfile.read(n) if n else b""
        path = self.path
        if mode == "leaky":
            hdrs = [("Set-Cookie", "CSPSESSIONID=s1; path=/")]
            if path.endswith("sign-in.json"):
                return self.send(200, b'{"name":"demo","password":"zzpw"}', hdrs)
            if path.endswith("/api/login"):
                return self.send(200, b'{"access_token":"tok123"}', hdrs)
            return self.send(200, b"open", hdrs)
        if self.command == "POST" and path == "/_demo/gate":
            if gate_pw and self.headers.get("X-OcuDocket-Gate") == gate_pw:
                return self.send(204, b"", [("Set-Cookie", "ocudocket_gate=%s; Path=/; HttpOnly" % cookie)])
            return self.send(403, b"no", [("X-OcuDocket-Proxy", "refused")])
        open_door = (not gate_pw) or ("ocudocket_gate=" + cookie) in (self.headers.get("Cookie") or "")
        if path == "/csp/sys/UtilHome.csp" and self.command == "GET":
            if mode == "leakgate" and gate_pw and ("ocudocket_gate=" + cookie) in (self.headers.get("Cookie") or ""):
                return self.send(200, b"open")
            if mode == "leaksigned" and self.headers.get("Authorization") == "Bearer tok123" and "CSPSESSIONID=s1" in (self.headers.get("Cookie") or ""):
                return self.send(200, b"open")
        if path == "/ocudocket/sign-in.json" and self.command == "GET":
            if not open_door:
                return self.send(200, b"gate page", [("X-OcuDocket-Proxy", "gate")])
            return self.send(200, b'{"name":"demo","password":"zzpw"}')
        if path == "/ocudocket/api/login" and self.command == "POST" and open_door:
            return self.send(200, b'{"access_token":"tok123"}', [("Set-Cookie", "CSPSESSIONID=s1; path=/")])
        return self.send(404, b"nf", [("X-OcuDocket-Proxy", "refused")])
    do_GET = do_POST = do_HEAD = do_PUT = do_DELETE = handle_any

srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
open(sys.argv[3], "w").write(str(srv.server_address[1]))
srv.serve_forever()
PYEOF
  start_door() { # <name> <mode> <gate password or empty>: sets door_port
    rm -f "$scratch/$1.port"
    python3 -I "$scratch/door.py" "$2" "$3" "$scratch/$1.port" >/dev/null 2>&1 &
    echo $! > "$scratch/$1.pid"
    disown "$!" 2>/dev/null
    local i=0
    while [ ! -s "$scratch/$1.port" ] && [ "$i" -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
    door_port=$(cat "$scratch/$1.port" 2>/dev/null)
  }

  usage_ok=1
  for args in "" "--bogus http://127.0.0.1:1" "http://127.0.0.1:1 http://127.0.0.1:2"; do
    # shellcheck disable=SC2086
    bash demo/check-exposure.sh $args >/dev/null 2>&1
    [ "$?" -eq 2 ] || usage_ok=0
  done
  if [ "$usage_ok" = 1 ]; then pass "check-exposure.sh: no address, an unknown flag and two addresses are usage errors (exit 2)"; else fail "check-exposure.sh usage errors do not exit 2"; fi

  start_door leaky leaky ""
  if [ -n "$door_port" ]; then
    out=$(DEMO_GATE_PASSWORD="" bash demo/check-exposure.sh "http://127.0.0.1:$door_port" 2>&1); rc=$?
    if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL no-cookie GET /csp/sys/UtilHome.csp answered 200' && printf '%s\n' "$out" | grep -q '^FAIL signed-in POST /api/atelier/v1/%25SYS/action/query answered 200'; then
      pass "check-exposure.sh fails (exit 1) and names the probes when every path is open"
    else
      fail "check-exposure.sh on an open door: exit $rc, $(printf '%s\n' "$out" | grep -c '^FAIL') FAIL lines"
    fi
    nfail=$(printf '%s\n' "$out" | grep -c '^FAIL')
    summary=$(printf '%s\n' "$out" | tail -n 1)
    rows=$(awk '/^paths=\$\(cat <<.LIST.$/ { on = 1; next } /^LIST$/ { on = 0 } on && NF { n++ } END { print n + 0 }' demo/check-exposure.sh)
    if [ "$rows" -ge 100 ] && [ "$nfail" = $((rows * 3 + 1)) ] && printf '%s' "$summary" | grep -q "failed"; then pass "check-exposure.sh on an open door: every one of its $rows paths fails in each of the three states, and the cookie-less host signal fails once"; else fail "open door: $nfail FAIL lines for $rows paths, summary '$summary'"; fi
    if printf '%s\n' "$out" | grep -q '^FAIL no-cookie GET /_demo/outside.json answered 200'; then pass "check-exposure.sh asks /_demo/outside.json without the cookie, and fails it when it is served"; else fail "check-exposure.sh does not fail an open /_demo/outside.json"; fi
    missing=""
    while IFS= read -r want; do
      [ -n "$want" ] || continue
      for st in no-cookie gate-cookie signed-in; do
        printf '%s\n' "$out" | grep -qF "FAIL $st $want answered" || missing="$missing [$st $want]"
      done
    done <<'WANT'
GET /csp/sys/UtilHome.csp
GET /api/atelier/
GET /csp/broker/cspxmlhttp.js
GET /csp/documatic/%25CSP.Documatic.cls
GET /csp/user/%25CSP.Login.cls
GET /isc/studio/usertemplates/
GET /ui/interop/
GET /csp/sc/EnsPortal.ProductionConfig.zen
GET /csp/sc/_DeepSee.UI.Analyzer.zen
GET /csp/sc/_DeepSee.UserPortal.Analyzer.zen
GET /csp/sc/_DeepSee.UI.Architect.zen
GET /csp/sc/_DeepSee.UI.MDXQuery.zen
GET /csp/sc/_DeepSee.UI.MDXExcel.zen?MDX=SELECT%20FROM%20%5Bx%5D
GET /csp/sc/_DeepSee.UI.Dialog.CubeBuild.zen
GET /csp/sc/_CSP.UI.Portal.About.zen
GET /csp/sc/%25CSP.PasswordChange.cls
GET /csp/sc/%25csp.passwordchange.cls
GET /csp/sc/%25CSP.PASSWORDCHANGE.cls
GET /csp/sc/%25CSP.PaSsWoRdChAnGe.cls
GET /csp/sc/%25CSP.Pass%77ordChange.cls
GET /csp/sc/%25CSP.Pass%2577ordChange.cls
GET /csp/sc/./%25CSP.PasswordChange.cls
GET /csp/sc//%25CSP.PasswordChange.cls
GET /csp/sc/%25CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/_CSP.PasswordChange.cls
GET /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/api/_CSP.PasswordChange.cls
GET /ocudocket/api/%25CSP.PasswordChange.cls
POST /ocudocket/_CSP.PasswordChange.cls
POST /csp/sc/%25CSP.PasswordChange.cls
GET /ocudocket/x?IRISOldPassword=a
GET /ocudocket/x?CacheOldPassword=a
GET /ocudocket/x?IRISPassword=a
GET /ocudocket/x?IRISUsername=a
GET /csp/sc/%25CSP.PasswordChange.CLS
GET /csp/sc/%25CSP.UI.Portal.Dialog.ChangePassword.zen
GET /csp/sc/%25CSP%2EUI.Portal.Dialog.ChangePassword.cls
GET /csp/sc/%25CSP.Password%2543hange.cls
GET /csp/sc/%25CSP.PasswordChange.cls/
GET /csp/sc/%25CSP.PasswordChange.cls;x
HEAD /csp/sc/%25CSP.PasswordChange.cls
GET /ocudocket/_CSP.PasswordChange.CLS
GET /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.zen
GET /ocudocket/_CSP.Password%43hange.cls
HEAD /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/api/_CSP.PasswordChange.CLS
GET /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword.zen
GET /ocudocket/api/_CSP%2EUI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/api/_CSP.PasswordChange.cls;x
HEAD /ocudocket/api/_CSP.PasswordChange.cls
POST /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/a%2577b
GET /csp/sys/../sc/_DeepSee.UserPortal.Home.zen
GET /ocudocket//csp/sys/UtilHome.csp
WANT
    if [ -z "$missing" ]; then pass "check-exposure.sh asks every path the matrix names, in each of the three states"; else fail "check-exposure.sh does not ask:$(printf '%s' "$missing" | cut -c1-300)"; fi
    # --more: the file's rows are asked in the same three states, comments and blank lines are skipped, and the rows of the
    # list itself are as many as without the option.
    out_more=$(DEMO_GATE_PASSWORD="" bash demo/check-exposure.sh --more demo/release-paths.txt "http://127.0.0.1:$door_port" 2>&1); rc=$?
    nfail_more=$(printf '%s\n' "$out_more" | grep -c '^FAIL')
    more_rows=$(grep -cvE '^[[:space:]]*(#|$)' demo/release-paths.txt)
    if [ "$rc" -eq 1 ] && [ "$nfail_more" = $(((rows + more_rows) * 3 + 1)) ]; then pass "check-exposure.sh --more on an open door: the $more_rows rows of demo/release-paths.txt each fail in the three states"; else fail "open door with --more: $nfail_more FAIL lines for $rows + $more_rows rows"; fi
    if printf '%s\n' "$out_more" | grep -q '^FAIL signed-in GET /csp/sc/_DeepSee.UI.Analyzer.zen answered 200' && printf '%s\n' "$out_more" | grep -q '^FAIL no-cookie GET /csp/sys/mgr/%25CSP.UI.Portal.Databases.zen answered 200'; then pass "check-exposure.sh --more asks the rows of the file, the Analyzer and a /csp/sys page among them"; else fail "check-exposure.sh --more did not ask the file's rows"; fi
    printf '# a comment\n\nGET /zz-fixture/one\n   \n# another\nPOST /zz-fixture/two\n' > "$scratch/more.txt"
    out_fix=$(DEMO_GATE_PASSWORD="" bash demo/check-exposure.sh --more "$scratch/more.txt" "http://127.0.0.1:$door_port" 2>&1); rc=$?
    if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out_fix" | grep -c '^FAIL .* /zz-fixture/')" = 6 ] && [ "$(printf '%s\n' "$out_fix" | grep -c '^FAIL')" = $(((rows + 2) * 3 + 1)) ]; then pass "check-exposure.sh --more skips comment and blank lines and asks the two rows of a file in the three states"; else fail "--more with a fixture file: exit $rc, $(printf '%s\n' "$out_fix" | grep -c '^FAIL') FAIL lines"; fi
  else
    fail "the stand-in front door (open) did not start"
  fi

  start_door closed closed ""
  if [ -n "$door_port" ]; then
    out=$(DEMO_GATE_PASSWORD="" bash demo/check-exposure.sh "http://127.0.0.1:$door_port" 2>&1); rc=$?
    if [ "$rc" -eq 0 ] && ! printf '%s\n' "$out" | grep -q '^FAIL' && printf '%s\n' "$out" | grep -q '^PASS the shared account signs in' && printf '%s\n' "$out" | tail -n 1 | grep -q ' 0 failed$'; then
      pass "check-exposure.sh passes (exit 0) on a closed door with the gate off and no password"
    else
      fail "check-exposure.sh on a closed door: exit $rc, $(printf '%s\n' "$out" | grep '^FAIL' | head -n 2 | tr '\n' ' ')"
    fi
    out=$(DEMO_GATE_PASSWORD="" bash demo/check-exposure.sh --more demo/release-paths.txt "http://127.0.0.1:$door_port" 2>&1); rc=$?
    if [ "$rc" -eq 0 ] && ! printf '%s\n' "$out" | grep -q '^FAIL' && printf '%s\n' "$out" | grep -q '^PASS signed-in GET /csp/sc/_DeepSee.UI.Architect.zen$'; then pass "check-exposure.sh --more demo/release-paths.txt passes (exit 0) on a closed door, and asks the Architect signed in"; else fail "closed door with --more: exit $rc, $(printf '%s\n' "$out" | grep '^FAIL' | head -n 2 | tr '\n' ' ')"; fi
  else
    fail "the stand-in front door (closed) did not start"
  fi

  gpw=GatePw$(LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 20)
  start_door gated closed "$gpw"
  if [ -n "$door_port" ]; then
    out=$(DEMO_GATE_PASSWORD="$gpw" bash demo/check-exposure.sh "http://127.0.0.1:$door_port" 2>&1); rc=$?
    if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^PASS the right password sets the gate cookie'; then pass "check-exposure.sh passes against a gated door with the right password"; else fail "gated door, right password: exit $rc, $(printf '%s\n' "$out" | grep '^FAIL' | head -n 2 | tr '\n' ' ')"; fi
    if printf '%s\n' "$out" | grep -qF "$gpw"; then fail "check-exposure.sh printed the gate password"; else pass "check-exposure.sh does not print the gate password"; fi
    if printf '%s\n' "$out" | grep -qE 'zzpw|tok123|ccccccccc'; then fail "check-exposure.sh printed a sign-in secret, token or gate cookie"; else pass "check-exposure.sh prints no sign-in password, token or gate cookie"; fi
    out=$(DEMO_GATE_PASSWORD="${gpw}x" bash demo/check-exposure.sh "http://127.0.0.1:$door_port" 2>&1); rc=$?
    if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL the gate did not set its cookie'; then pass "check-exposure.sh fails (exit 1) when the gate password is wrong"; else fail "gated door, wrong password: exit $rc"; fi
    out=$(DEMO_GATE_PASSWORD="" bash demo/check-exposure.sh "http://127.0.0.1:$door_port" 2>&1); rc=$?
    if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL the gate is on and DEMO_GATE_PASSWORD is not set'; then pass "check-exposure.sh fails (exit 1) when the gate is on and no password is given"; else fail "gated door, no password: exit $rc"; fi
  else
    fail "the stand-in front door (gated) did not start"
  fi

  # Each state is its own: a door open to the gate cookie fails the path in the two states that send it, and a door open to the
  # bearer token with the session cookie fails it in the signed-in state alone.
  for m in leakgate leaksigned; do
    start_door "$m" "$m" "$gpw"
    if [ -n "$door_port" ]; then
      out=$(DEMO_GATE_PASSWORD="$gpw" bash demo/check-exposure.sh "http://127.0.0.1:$door_port" 2>&1); rc=$?
      states=$(printf '%s\n' "$out" | sed -n 's|^FAIL \([a-z-]*\) GET /csp/sys/UtilHome.csp answered 200.*|\1|p' | tr '\n' ' ')
      nf=$(printf '%s\n' "$out" | grep -c '^FAIL')
      case $m in leakgate) want="gate-cookie signed-in " ;; *) want="signed-in " ;; esac
      if [ "$rc" -eq 1 ] && [ "$states" = "$want" ] && [ "$nf" = "$(printf '%s' "$want" | wc -w | tr -d ' ')" ]; then pass "check-exposure.sh asks each state with its own credentials ($m: FAIL in ${want% })"; else fail "$m door: exit $rc, FAIL in '$states', $nf FAIL lines"; fi
    else
      fail "the stand-in front door ($m) did not start"
    fi
  done
else
  echo "SKIP python3 or curl is missing: the check-exposure.sh self-test did not run"
fi

# --- the capacity, the license and the update (Story 18.8) ---

new_files="demo/capacity-test.py demo/units.sh demo/session.sh demo/tests/capacity.test.sh demo/tests/browser/dashboard.spec.mjs demo/tests/stub/slow.sh ci/tests/demo-capacity-test.test.sh ci/tests/demo-deploy-update.test.sh ci/tests/demo-deploy-checks.test.sh ci/tests/demo-deploy-lib.sh ci/tests/demo-host-check-install.test.sh ci/tests/demo-host-check-signal.test.sh ci/tests/demo-host-check-lib.sh"
parse_bad=""
for f in $new_files demo/tests/stub-iris.yml; do
  [ -f "$f" ] || { parse_bad="$parse_bad $f(missing)"; continue; }
  case $f in
    *.sh) bash -n "$f" 2>/dev/null || parse_bad="$parse_bad $f" ;;
    *.py) python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$f" 2>/dev/null || parse_bad="$parse_bad $f" ;;
    *.mjs) if command -v node >/dev/null 2>&1; then node --check "$f" 2>/dev/null || parse_bad="$parse_bad $f"; fi ;;
  esac
done
if [ -z "$parse_bad" ]; then pass "the files of Story 18.8 exist and parse"; else fail "a file of Story 18.8 is missing or does not parse:$parse_bad"; fi
for f in demo/capacity-test.py demo/units.sh demo/tests/capacity.test.sh ci/tests/demo-capacity-test.test.sh ci/tests/demo-deploy-update.test.sh ci/tests/demo-deploy-checks.test.sh; do
  if [ -x "$f" ]; then pass "$f is executable"; else fail "$f is not executable"; fi
done
for f in demo/session.sh ci/tests/demo-deploy-lib.sh ci/tests/demo-host-check-lib.sh ci/tests/demo-host-check-install.test.sh ci/tests/demo-host-check-signal.test.sh; do
  if [ ! -x "$f" ]; then pass "$f is mode 644 (sourced or run by bash)"; else fail "$f is executable"; fi
done
if head -n 1 demo/capacity-test.py | grep -qx '#!/usr/bin/env python3' && head -n 1 demo/units.sh | grep -qx '#!/usr/bin/env bash' && head -n 1 demo/tests/capacity.test.sh | grep -qx '#!/usr/bin/env bash'; then pass "demo/capacity-test.py, demo/units.sh and demo/tests/capacity.test.sh start with their shebang"; else fail "a shebang of Story 18.8"; fi
if python3 -I -c 'import sys
mods = {l.split()[1].split(".")[0] for l in open(sys.argv[1]) if l.startswith(("import ", "from "))}
sys.exit(0 if mods <= {"base64", "importlib", "json", "os", "re", "shlex", "subprocess", "sys", "threading", "time", "urllib"} else 1)' demo/capacity-test.py \
  && grep -qF 'spec_from_file_location("outside_check", os.path.join(HERE, "outside-check.py"))' demo/capacity-test.py \
  && ! grep -vE '^[[:space:]]*#' demo/capacity-test.py | grep -qE 'subprocess\.[A-Za-z]+\(\[?"?(ssh|scp|rsync|docker|sudo)'; then
  pass "demo/capacity-test.py imports the standard library only, loads demo/outside-check.py by path and runs no ssh, scp, rsync, docker or sudo itself"
else
  fail "demo/capacity-test.py's imports, its loader or a command it runs"
fi
if grep -qF 'DEMO_CAPACITY_SAMPLE' demo/capacity-test.py && grep -qF 'DEMO_CAPACITY_HOLD' demo/capacity-test.py && grep -qiF 'against the gated demo' demo/capacity-test.py; then pass "demo/capacity-test.py names its two commands and says where to run it"; else fail "demo/capacity-test.py's docstring lacks the commands or the gated-demo line"; fi
if [ "$(grep -c 'reverse_proxy iris:52773' "$proxy")" = 3 ] && [ "$(grep -c 'reverse_proxy superset:8088' "$proxy")" = 1 ] && [ "$(grep -cE '^[[:space:]]*transport http \{$' "$proxy")" = 4 ] && [ "$(grep -cE '^[[:space:]]*response_header_timeout 90s$' "$proxy")" = 4 ] && [ "$(grep -cE '^[[:space:]]*read_timeout 90s$' "$proxy")" = 4 ] \
  && [ "$(awk '/reverse_proxy (iris:52773|superset:8088)/ { on = 1; n = 0 } on { n++ } on && n == 2 && /transport http \{/ { ok++ } END { print ok + 0 }' "$proxy")" = 4 ]; then
  pass "each of the three reverse_proxy iris:52773 states and the one reverse_proxy superset:8088 states transport http with response_header_timeout 90s and read_timeout 90s"
else
  fail "the proxy's transport timeouts"
fi
for need in "'{\$DEMO_WEATHER_SERVICE}' == 'nws'" "'{\$DEMO_WEATHER_SERVICE}' == ''" 'gridpoints/CTP/109,38(/stations)?' 'stations/[A-Za-z0-9][A-Za-z0-9][A-Za-z0-9][A-Za-z0-9]?[A-Za-z0-9]?/observations/latest' 'header_up User-Agent "OcuDocket (weather feed)"' '{http.request.uri.query} == '"''"; do
  if grep -qF -- "$need" "$gateway"; then pass "the gateway has: $need"; else fail "the gateway lacks: $need"; fi
done
if grep -qE '\{\$DEMO_WEATHER_PATH\}' "$gateway" && ! grep -qE 'stations/\.\*|stations/\[\^' "$gateway"; then pass "the gateway keeps {\$DEMO_WEATHER_PATH} and the stations pattern is not widened"; else fail "the gateway's path pins"; fi
for need in 'DEMO_WEATHER_SERVICE' 'OCUDOCKET_STEPS'; do
  if grep -qE "^$need=\$" demo/deploy.conf.example && grep -qE "(^| )$need( |\")" demo/deploy.sh && grep -qF "$need)" demo/deploy-host.sh; then pass "$need is a deploy name: the example, deploy.sh and deploy-host.sh configure it"; else fail "$need is not in all three places"; fi
done
if grep -qE '^DEMO_WEATHER_SERVICE=$' demo/.env.example && grep -qE '^#   OCUDOCKET_STEPS=' demo/.env.example; then pass "demo/.env.example names DEMO_WEATHER_SERVICE and the root line OCUDOCKET_STEPS"; else fail "demo/.env.example lacks DEMO_WEATHER_SERVICE or OCUDOCKET_STEPS"; fi
words_hit=$(for f in $new_files demo/tests/stub-iris.yml demo/gateway/Caddyfile demo/tests/stub/weather.Caddyfile; do grep -niE 'blocked|weak|vulnerab|exploit|attack' "$f" | sed "s|^|$f:|"; done | head -n 3)
if [ -z "$words_hit" ]; then pass "no new file holds blocked, weak, vulnerab, exploit or attack"; else fail "a new file holds a word the project keeps out of public text: $words_hit"; fi
if grep -qE '^# Test only: stands in' demo/tests/stub/weather.Caddyfile && grep -qF '/stations/*/observations/latest' demo/tests/stub/weather.Caddyfile && grep -qF 'sleep 65' demo/tests/stub/slow.sh && grep -qF '52783' demo/tests/stub/Caddyfile; then pass "the stand-ins answer the three weather paths and, after 65 s, the three slow paths"; else fail "the stand-ins of Story 18.8"; fi
if [ "$(grep -c '"$@" bash "$dir/demo/host-check.sh"' demo/tests/host-check.test.sh)" -ge 1 ] && grep -qF -- '--install-now' demo/tests/host-check.test.sh && grep -qF -- '--install-now' demo/host-check.sh && grep -qF 'update-begin' demo/deploy.sh; then pass "the real-instance tests and the scripts name --install-now and update-begin"; else fail "--install-now or update-begin is missing somewhere"; fi
if sed -n '1,/^if \[ -z "\${BASH_VERSION:-}" \]/p' demo/host-check.sh | grep -qF -- '--install-now' && sed -n '1,/^if \[ -z "\${BASH_VERSION:-}" \]/p' demo/deploy.sh | grep -qF 'DEMO_UPDATE_WAIT'; then pass "the headers of host-check.sh and deploy.sh describe --install-now and the update"; else fail "a header lacks --install-now or DEMO_UPDATE_WAIT"; fi
if [ "$(grep -n '. "$root/demo/session.sh"' demo/accounts-check.sh demo/units.sh | wc -l | tr -d ' ')" = 2 ] && ! grep -q 'iris session IRIS -U' <(grep -vE '^[[:space:]]*#' demo/accounts-check.sh | grep -v 'FAIL'); then pass "demo/accounts-check.sh and demo/units.sh share the session helper of demo/session.sh"; else fail "the session helper is not shared"; fi

# the addendum's rows of Story 18.8
if grep -qE "^### The demo's capacity and license \(Story 18\.8, 2026-12-[0-9]{2}\)$" "$addendum"; then pass "the addendum has the section for Story 18.8"; else fail "the addendum lacks the section for Story 18.8"; fi
ids=$(grep -E '^\| E-[0-9]+ \| ' "$addendum" | sed 's/ |.*//; s/^| //' | tr '\n' ' ')
if [ "${ids#*E-231 E-232 E-233 E-234 E-235 E-236 E-237 E-238 E-239 E-240 }" != "$ids" ]; then pass "the rows E-232 to E-239 and the live row E-240 follow E-231, once each and in order"; else fail "the last rows of the addendum are: $ids"; fi
row18() { grep -E "^\| $1 \| " "$addendum"; }
for spec in "E-232|63|1,491 probes|/csp/sc/none|allow-list was not changed|demo188r" "E-233|shared=yes|first_refused=none|DW-251|demo188s|MaxConnections" "E-234|seconds=1|seconds=>max|demo188a" \
  "E-235|units_peak=2|1,571 MiB|refused=0|demo188v|eleventh" "E-236|503|HELD 8|X-OcuDocket-Proxy: busy|AD-24|demo188b|420 s" "E-237|verdict=moment|held_seconds=0|AR-66" \
  "E-238|DW-97|DW-170|lu_control_seen|_SYSTEM|demo188h" "E-239|update-fallback|response_header_timeout 90s|OcuDocket (weather feed)|DW-114|DW-228|DW-270|COMPOSE_PROFILES"; do
  rid=${spec%%|*}
  rest=${spec#*|}
  row=$(row18 "$rid")
  while [ -n "$rest" ]; do
    fact=${rest%%|*}
    if [ "$rest" = "$fact" ]; then rest=""; else rest=${rest#*|}; fi
    if printf '%s\n' "$row" | grep -qF -- "$fact"; then pass "$rid holds: $fact"; else fail "$rid lacks: $fact"; fi
  done
  if printf '%s\n' "$row" | grep -qF 'Story 18.8'; then pass "$rid names Story 18.8"; else fail "$rid does not name Story 18.8"; fi
done
if printf '%s\n' "$section3" | grep -qF 'E-233, E-234, E-235' && printf '%s\n' "$section3" | grep -qF '(E-236)' && printf '%s\n' "$section3" | grep -qF 'not reproduced on local stacks'; then pass "section 3 points the units, DW-251 and the busy page to their rows"; else fail "section 3's lines for Story 18.8"; fi
if grep -F 'E-237' "$addendum" | grep -qF "A call with HTTP Basic" && grep -F 'E-232' "$addendum" | grep -qF 'A dashboard rendering in a browser'; then pass "section 6's HTTP Basic and dashboard rows name the new rows"; else fail "section 6's rows lack E-232 or E-237"; fi

[ "$fails" -eq 0 ]
