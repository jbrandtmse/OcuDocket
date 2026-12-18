# Default run, in this order: the README's `install` block (timed; over 300 s fails), then the status call with a token,
# with no token, with a wrong password and with HTTP Basic (each answer must validate against the 200 schema of the tree's contract/status.json, through ci/contract.py validate),
# a path and a method no area serves (404 with exactly {code, message}), a refresh with grant_type, a logout and the token's
# refusal after it, and the README's `api-status` block; a repeat of the installer's steps (it prints the 17 CHECK lines
# again, and every product table's count and MAX(%ID) stay as they were); the resource gate
# (an account that holds a role without OcuDocket_Api is refused); the README's `reset` block (timed until the status call
# answers; over 60 s fails) and what it must do (reset number plus 1, restoredAt set, as-of date unchanged, an account
# created after the capture gone). The README install's output holds the 17 dataset checks in manifest order, the instance's
# /durable/ocudocket/log holds the STEP language-server line before the first CHECK line of that install, and the first
# stack's checks end with final_check (before the second stack's): a token sign-in, the status call, and the 17 tables at the
# manifest's counts. Right after the install it opens the README's printed `Open:` address (localhost kept) in Chromium, with the
# Playwright specs of the checkout's web/browser/ (a FAIL, not a skip, when web/node_modules/.bin/playwright is missing), signed in as
# the README's account through OCD_SCREEN_USER and OCD_SCREEN_PASSWORD: screen.spec.ts (the address opens the sign-in, a sign-in opens
# ocu-home with the URL ending #/, no page error or console error, every request to the same origin), look.spec.ts (the look in
# light and dark: tokens, wordmark and mark, type, fonts, focus ring, reduced motion, favicons and title) and sign-in.spec.ts (a tab with
# no token calls only sign-in.json, the layout of the sign-in in both modes and on the online demo, a refusal with no browser dialog,
# Enter in the Name field, a good sign-in that keeps the tokens in the tab, a reload and a new tab, sign-out, and one refresh of a
# refused token), frame.spec.ts (the app frame: the header with the as-of text, the first view at 1024 by 768 with and without banner 2,
# the keyboard, an address that leads nowhere, the status read at least every 5 s). reset.spec.ts (a reset under an open screen: with
# OCD_SCREEN_RESET_DIR naming this tree, ./reset.sh runs while the screen is open; the failure notice shows during it, the sign-in shows
# afterward with the session-ended notice, and the same address opens after a new sign-in with banner 2) runs once, after final_check of
# the first stack, because it resets the tree; the tier fails unless that spec ran and passed. The default run also checks that /ocudocket/sign-in.json answers {"demo":false} as
# application/json, no-cache, and that 20 token sign-ins, each followed by a status call, give the account no license unit (the active
# units, those not in Grace, are sampled with their holders against the baseline sample; a rise held by another identity passes, named;
# it prints lu_signin_before= and lu_signin_peak=). After the reset block and after the container is
# re-created on the same volume, /ocudocket/ still answers the tree's web/dist/index.html byte for byte, and after the install,
# the reset and the re-create the bundle is in /durable/iris/mgr/ocudocket/web/. Every license-unit row first lets the baseline settle
# (three equal readings, 2 s apart, up to 60 s), then proves the sampler with a positive control (a portal page session of the
# account on /csp/sc, seen as the baseline plus 1 with a holder named <account>@, then signed out), and lists the holders in each
# sample (a unit held by the account under test fails the row; a rise held by another identity passes with the holder printed). The
# default run also checks that the local install left the image's accounts and settings as they are (the nine accounts of the image,
# sam and ocudocket_service, no demo account, no password rule, the wrong-password limit 5, no shipped password changed), and how many
# license units 20 HTTP Basic status calls take and for how long (it prints lu_basic_before=, lu_basic_peak=, lu_basic_holder= and
# lu_basic_held_seconds=; the row passes when all 20 answer 200 and every reading is a number). It prints install_seconds=
# and reset_seconds=, and appends them to $GITHUB_STEP_SUMMARY when that is set. Right after the install it reads the container's log: the
# step after the install said `STEP changes started`, `STEP analysis started`, `STEP reconciler started`, `STEP production updated` or `STEP production up to date` (read as `settled`), `STEP install-commands sent OcuDocket.Flow.Recompute applied`, `STEP install-commands sent OcuDocket.Flow.Reconcile applied` and `STEP listed none declared`.
# The tree's .env gets its own compose project (readme-<folder>-<checksum of the folder's path>) and a free port from 25000-25999 (tree_env)
# before the README's block runs, so two lanes that build trees in folders of one name do not tear down each other's containers.
# A second stack (the tree's folder name plus -custom, with a project and a port of its own by tree_env, always removed at the end) is installed twice from the README's block: first with
# OCUDOCKET_USER naming an existing product account (the install must fail with the installer's message, exit 1), then, with a
# root-owned obstacle in the sibling folder, with a custom account, password and as-of date in .env: the re-run never prints the
# product-account failure's message (the `failed` file of the earlier run is not of this run's identity), the capture fails (the flag and
# the earlier folder stay, install.sh prints the plain line and exits 1 within 60 s of the failing start), and once the obstacle is
# gone a restart completes the capture (it prints capture_recovery_seconds=) and the status call and the sign-in follow .env; and
# sign-in.spec.ts runs in Chromium against it with that account (pat signs in, sam with the default password is refused), and
# frame.spec.ts --grep as-of shows "Data as of Monday, December 14, 2026" in the header, from the status envelope's asOfText.
# The README install also starts Superset (Story 8.5, the compose profile bi that install.sh pins on a first run): right after the
# install the superset container is running and healthy and published at 127.0.0.1:<OCUDOCKET_BI_PORT> only, .env holds the profile,
# the BI port and three distinct 64-hex secrets at mode 600, and the install's output prints the Superset address and none of the three
# values (counted with grep -F -f over a private scratch file; only the count is printed). The local account check allows ocudocket_bi,
# which must hold exactly OcuDocket_BiReader and need no password change. The second stack (-custom) sets COMPOSE_PROFILES= in its
# .env, so it runs no Superset. install_seconds= includes the wait for Superset. The report of Story 8.6 is there too: with no sign-in
# GET /api/v1/dashboard/late-shipments answers 200 with the dashboard's title.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
user=sam
pw=ocudocket
tree_env "$tree"
t0=$SECONDS
install_ok=0
run_block "$tree" install > "$scratch/install.out" 2>&1 && install_ok=1
install_seconds=$((SECONDS - t0))
# The install's output is printed without the lines that hold one of the three generated values of .env, so that a value that
# leaked into it never reaches the job's log (the row below counts them).
(umask 077; for secret_name in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do env_value "$tree" "$secret_name"; done | grep . > "$scratch/install-bi-mask")
if [ "$install_ok" -eq 1 ]; then
  tr -d '\r' < "$scratch/install.out" | grep -v '^Waiting, ' | grep -v -F -f "$scratch/install-bi-mask"
  pass "install: the README command ran"
else
  grep -v -F -f "$scratch/install-bi-mask" "$scratch/install.out"
  fail "install: the README command failed"
  (cd "$tree" && docker compose logs --tail 80 iris 2>&1 | grep -v -i 'password')
  echo "install_seconds=$install_seconds"
  exit 1
fi
if checks_ok plain 17 "$scratch/install.out"; then
  pass "install: the output holds the 17 dataset checks, in manifest order"
else
  fail "install: the output does not hold the 17 dataset checks in manifest order: $(grep -c '^SC_Data\.' "$scratch/install.out") lines"
fi
fetched_files=$(in_tree "$tree" sh -c 'ls /durable/iris/mgr/ocudocket/fetched/supplied/load/*.csv 2>/dev/null | wc -l' | tr -d ' \r')
data_files=$(in_tree "$tree" sh -c 'ls /durable/iris/mgr/ocudocket/data/supplied/*.csv 2>/dev/null | wc -l' | tr -d ' \r')
tree_files=$(ls "$tree"/data/supplied/*.csv 2>/dev/null | wc -l | tr -d ' ')
if [ "$fetched_files" = 17 ] && [ "$data_files" = 0 ] && [ "$tree_files" = 0 ]; then
  pass "install: the instance's fetched/supplied/load/ holds 17 CSV files, its data/supplied/ holds none, and the release tree holds none"
else
  fail "install: fetched/supplied/load/ holds '$fetched_files' CSV files (want 17), data/supplied/ '$data_files' and the tree '$tree_files' (want 0)"
fi
install_steps=$(in_tree "$tree" cat /durable/ocudocket/log | tr -d '\r' | awk '/install begins/ { out = "" } match($0, /STEP (changes|analysis|reconciler|production|install-commands|listed) .*/) { line = substr($0, RSTART, RLENGTH); sub(/^STEP production (updated|up to date)$/, "STEP production settled", line); out = out line "|" } END { print out }')
if [ "$install_steps" = 'STEP changes started|STEP analysis started|STEP reconciler started|STEP production settled|STEP install-commands sent OcuDocket.Flow.Recompute applied|STEP install-commands sent OcuDocket.Flow.Reconcile applied|STEP listed none declared|' ]; then
  pass "install: the step after the install started the change item, the analysis item and the reconciler item, sent the recompute and then the reconcile (the two install-time commands) and found no head object, and said so"
else
  fail "install: the STEP lines of the step after the install are: $install_steps"
fi
language_step=$(in_tree "$tree" cat /durable/ocudocket/log | tr -d '\r' | awk '/install begins/ { found = 0; checked = 0 } /^CHECK / { checked = 1 } !checked && /^STEP language-server answered after [0-9]+ s \(try [0-9]+, budget [0-9]+ s\)$/ { found = 1 } END { print found + 0 }')
# The line itself goes into the pass message, so a hosted job's log shows how long the step waited and on which try.
language_line=$(in_tree "$tree" cat /durable/ocudocket/log | tr -d '\r' | grep '^STEP language-server answered' | tail -n 1)
if [ "$language_step" = 1 ]; then
  pass "install: the log shows the STEP language-server line (the External Language Server answered) before the first CHECK line: $language_line"
else
  fail "install: the log shows no STEP language-server line before the first CHECK line"
fi
if [ "$install_seconds" -le 300 ]; then pass "install: $install_seconds s is within 300 s"; else fail "install: $install_seconds s is over 300 s"; fi

port=$(env_value "$tree" OCUDOCKET_WEB_PORT)
if [ -n "$port" ]; then pass "install: the port $port is pinned in .env"; else fail "install: no port is pinned in .env"; fi
# Superset (Story 8.5): the README's install turned it on. Its container is running and healthy, its port is published on 127.0.0.1
# only, .env holds the profile, the BI port and three distinct 64-hex secrets at mode 600, and the install's output holds none of them.
bi_port=$(env_value "$tree" OCUDOCKET_BI_PORT)
bi_line=$(cd "$tree" && docker compose ps --all --format '{{.State}} {{.Health}}' superset </dev/null 2>/dev/null)
bi_published=$(cd "$tree" && docker compose port superset 8088 </dev/null 2>/dev/null)
if [ "$bi_line" = "running healthy" ] && [ -n "$bi_port" ] && [ "$bi_published" = "127.0.0.1:$bi_port" ]; then
  pass "install: the superset container is running and healthy, published at $bi_published only"
else
  fail "install: superset is '$bi_line', published at '$bi_published', BI port '$bi_port'"
fi
# The report of Story 8.6 came with it: with no sign-in, the dashboard late-shipments answers 200 (the start imports it before the server).
bi_report_code=$(http "$scratch/install-report.json" "http://127.0.0.1:${bi_port:-0}/api/v1/dashboard/late-shipments")
if [ "$bi_report_code" = 200 ] && [ "$(json "$scratch/install-report.json" 'j["result"]["dashboard_title"]')" = "Late supplier shipments" ]; then
  pass "install: with no sign-in the report's dashboard late-shipments answers 200 on Superset's port"
else
  fail "install: the report's dashboard late-shipments answers $bi_report_code with no sign-in"
fi
bi_values="$scratch/install-bi-values"
(umask 077; : > "$bi_values")
for secret_name in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do env_value "$tree" "$secret_name" >> "$bi_values"; done
bi_hex=1
while IFS= read -r secret_value; do
  case $secret_value in *[!0-9a-f]* | '') bi_hex=0 ;; esac
  [ "${#secret_value}" -eq 64 ] || bi_hex=0
done < "$bi_values"
if [ "$(env_value "$tree" COMPOSE_PROFILES)" = bi ] && [ "$bi_hex" = 1 ] && [ "$(sort -u "$bi_values" | wc -l | tr -d ' ')" = 3 ] && [ "$(ls -l "$tree/.env" | cut -c1-10)" = "-rw-------" ]; then
  pass "install: .env holds COMPOSE_PROFILES=bi, the BI port, and three distinct 64-hex secrets, at mode 600"
else
  fail "install: .env profile '$(env_value "$tree" COMPOSE_PROFILES)', hex $bi_hex, mode $(ls -l "$tree/.env" | cut -c1-10)"
fi
if [ "$bi_hex" = 1 ] && [ "$(grep -c -F -f "$bi_values" "$scratch/install.out")" = 0 ] && grep -q "^  Superset:  http://localhost:$bi_port/" "$scratch/install.out"; then
  pass "install: the output prints the Superset address and none of the three secret values (count 0)"
else
  fail "install: the output holds $(grep -c -F -f "$bi_values" "$scratch/install.out") of the secret values, or lacks the Superset address"
fi
base="http://127.0.0.1:${port:-0}/ocudocket/api"
if ! wait_status "$base" "$user" "$pw" 60; then
  fail "status: the call does not answer 200 after the install"
  (cd "$tree" && docker compose logs --tail 80 iris 2>&1 | grep -v -i 'password')
  exit 1
fi

# The screen: the README's printed address opens the built screen in Chromium.
open_url=$(sed -n 's/^ *Open: *//p' "$scratch/install.out" | tr -d '\r' | head -n 1)
case $open_url in
  http://localhost:*/ocudocket/) pass "screen: the install printed the address $open_url" ;;
  *) fail "screen: the install printed no Open: address ending /ocudocket/ ('$open_url')" ;;
esac
checkout_web="$(cd "$(dirname "$0")/.." && pwd)/web"
if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
  if (cd "$checkout_web" && OCD_SCREEN_URL="$open_url" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test --grep-invert 'a reset under an open screen') > "$scratch/playwright.out" 2>&1; then
    pass "screen: Chromium opens $open_url: the sign-in shows, a sign-in opens ocu-home, no page, console or policy error, every request on one origin; the sign-in, the look, the frame and the screen specs pass"
  else
    fail "screen: the browser check failed"
    tail -n 30 "$scratch/playwright.out"
  fi
else
  fail "screen: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium"
fi
screen_index_check "screen" "http://127.0.0.1:$port/ocudocket/" "$tree"
signin_json_check "sign-in.json: /ocudocket/sign-in.json" "http://127.0.0.1:$port/ocudocket/sign-in.json"
if in_tree "$tree" test -f /durable/iris/mgr/ocudocket/web/index.html; then pass "screen: /durable/iris/mgr/ocudocket/web/index.html is there, on the volume"; else fail "screen: /durable/iris/mgr/ocudocket/web/index.html is not there"; fi

# The status call, with a token.
tok=$(token "$base" "$user" "$pw" "$scratch/login.json")
if [ -n "$tok" ] && [ "$tok" != "?" ]; then pass "status: the platform's sign-in returns an access token"; else fail "status: the sign-in returned no token"; fi
code=$(http "$scratch/s1.json" -H "Authorization: Bearer $tok" "$base/v1/status")
if [ "$code" = 200 ]; then pass "status: a token answers 200"; else fail "status: a token answers $code"; fi
check_envelope() { # check_envelope <label> <file>
  local f=$2 asof dataset sv rn cap rest st
  asof=$(json "$f" 'j["asOf"]')
  dataset=$(json "$f" 'j["dataset"]')
  sv=$(json "$f" 'j["stateVersion"]')
  rn=$(json "$f" 'j["data"]["resetNumber"]')
  cap=$(json "$f" 'j["data"]["capturedAt"]')
  rest=$(json "$f" 'j["data"]["restoredAt"]')
  st=$(json "$f" 'j["data"]["serverTime"]')
  [ "$asof" = 2026-12-11 ] && pass "$1: asOf is 2026-12-11" || fail "$1: asOf is $asof"
  [ "$(json "$f" 'j["asOfText"]')" = "Friday, December 11, 2026" ] && pass "$1: asOfText is Friday, December 11, 2026" || fail "$1: asOfText is $(json "$f" 'j["asOfText"]')"
  [ "$(json "$f" 'j["data"]["startsFreshAt"]')" = null ] && pass "$1: startsFreshAt is null" || fail "$1: startsFreshAt is $(json "$f" 'j["data"]["startsFreshAt"]')"
  [ "$(json "$f" 'j["data"]["changesStopped"]')" = False ] && pass "$1: changesStopped is false" || fail "$1: changesStopped is $(json "$f" 'j["data"]["changesStopped"]')"
  [ "$(json "$f" 'j["data"]["features"]')" = "['status']" ] && pass "$1: features is [\"status\"]" || fail "$1: features is $(json "$f" 'j["data"]["features"]')"
  validate_out=$(python3 -I "$contract_py" validate contract/status.json getStatus 200 "$f" "$tree" 2>&1) && pass "$1: the answer validates against the 200 schema of the tree's contract/status.json (the envelope, the payload, every type, null and pattern, with no field more or less)" || fail "$1: the answer does not validate against contract/status.json: $(printf '%s\n' "$validate_out" | head -n 3 | tr '\n' ' ')"
  [ "$dataset" = supplied ] && pass "$1: dataset is supplied" || fail "$1: dataset is $dataset"
  [ "$sv" = "$rn-0" ] && [ "$rn" != "?" ] && pass "$1: stateVersion is <resetNumber>-0 ($sv)" || fail "$1: stateVersion is $sv, resetNumber $rn"
  [ "$(json "$f" 'j["data"]["stateVersion"]')" = "$sv" ] && pass "$1: data.stateVersion equals the envelope's" || fail "$1: data.stateVersion differs"
  [ "$rest" = null ] && pass "$1: restoredAt is null" || fail "$1: restoredAt is $rest"
  python3 - "$cap" "$rn" "$st" <<'PY' && pass "$1: instants are ISO 8601 UTC with Z, and resetNumber is the epoch seconds of capturedAt" || fail "$1: capturedAt $cap, resetNumber $rn, serverTime $st"
import calendar, re, sys, time
cap, rn, st = sys.argv[1:4]
iso = re.compile(r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$")
ok = bool(iso.match(cap)) and bool(iso.match(st)) and str(calendar.timegm(time.strptime(cap, "%Y-%m-%dT%H:%M:%SZ"))) == rn
sys.exit(0 if ok else 1)
PY
}
check_envelope "status (token)" "$scratch/s1.json"
before_reset=$(json "$scratch/s1.json" 'j["data"]["resetNumber"]')
server_time_1=$(json "$scratch/s1.json" 'j["data"]["serverTime"]')
python3 - "$server_time_1" <<'PY' && pass "status: serverTime is within 600 s of this host's clock" || fail "status: serverTime $server_time_1 is not within 600 s of this host's clock"
import calendar, sys, time
t = calendar.timegm(time.strptime(sys.argv[1], "%Y-%m-%dT%H:%M:%SZ"))
sys.exit(0 if abs(time.time() - t) <= 600 else 1)
PY
before_asof=$(json "$scratch/s1.json" 'j["asOf"]')

# No token, a wrong password, and HTTP Basic.
code=$(http "$scratch/s2.json" "$base/v1/status")
if [ "$code" = 401 ] && [ ! -s "$scratch/s2.json" ]; then pass "status: no token answers 401 with an empty body"; else fail "status: no token answers $code, body $(wc -c < "$scratch/s2.json") bytes"; fi
code=$(http "$scratch/s3.json" -X POST -H 'Content-Type: application/json' -d "{\"user\":\"$user\",\"password\":\"wrong-$$\"}" "$base/login")
if [ "$code" = 401 ] && [ ! -s "$scratch/s3.json" ]; then pass "status: a wrong password answers 401 with an empty body"; else fail "status: a wrong password answers $code"; fi
code=$(http "$scratch/s4.json" -u "$user:$pw" "$base/v1/status")
if [ "$code" = 200 ]; then pass "status: HTTP Basic answers 200"; else fail "status: HTTP Basic answers $code"; fi
check_envelope "status (basic)" "$scratch/s4.json"

# A path or a method no area serves: 404 with exactly {code, message}.
tok=$(token "$base" "$user" "$pw" "$scratch/login-n.json")
not_found() { # not_found <label> <file> <code>
  local f=$2
  if [ "$3" = 404 ] && [ "$(json "$f" 'sorted(j.keys())')" = "['code', 'message']" ] && [ "$(json "$f" 'j["code"]')" = not-found ] \
    && [ "$(json "$f" 'j["message"]')" = "OcuDocket has no such call or item." ]; then
    pass "$1: answers 404 with exactly the not-found code and message"
  else
    fail "$1: answers $3, body $(head -c 200 "$f")"
  fi
}
code=$(http "$scratch/n1.json" -H "Authorization: Bearer $tok" "$base/v1/no-such-area")
not_found "GET /v1/no-such-area" "$scratch/n1.json" "$code"
code=$(http "$scratch/n2.json" -X POST -H "Authorization: Bearer $tok" "$base/v1/status")
not_found "POST /v1/status" "$scratch/n2.json" "$code"

# Refresh with grant_type gives a new pair; logout with the Bearer token ends the sign-in.
code=$(http "$scratch/r0.json" -X POST -H 'Content-Type: application/json' -d "{\"user\":\"$user\",\"password\":\"$pw\"}" "$base/login")
refresh_token=$(json "$scratch/r0.json" 'j["refresh_token"]')
code=$(http "$scratch/r1.json" -X POST -H 'Content-Type: application/json' -d "{\"grant_type\":\"refresh_token\",\"refresh_token\":\"$refresh_token\"}" "$base/refresh")
new_access=$(json "$scratch/r1.json" 'j["access_token"]')
if [ "$code" = 200 ] && [ "$new_access" != "?" ] && [ -n "$new_access" ] && [ "$new_access" != "$(json "$scratch/r0.json" 'j["access_token"]')" ] \
  && [ "$(json "$scratch/r1.json" 'sorted(j.keys())')" = "['access_token', 'exp', 'iat', 'refresh_token', 'sub']" ]; then
  pass "refresh: a refresh token with grant_type gives a new token pair"
else
  fail "refresh: answers $code with $(json "$scratch/r1.json" 'sorted(j.keys())')"
fi
code=$(http "$scratch/r2.json" -H "Authorization: Bearer $new_access" "$base/v1/status")
if [ "$code" = 200 ]; then pass "refresh: the new access token answers 200"; else fail "refresh: the new access token answers $code"; fi
code=$(http "$scratch/r3.json" -X POST -H "Authorization: Bearer $new_access" "$base/logout")
if [ "$code" = 200 ]; then pass "logout: a Bearer token answers 200"; else fail "logout: answers $code"; fi
code=$(http "$scratch/r4.json" -H "Authorization: Bearer $new_access" "$base/v1/status")
if [ "$code" = 401 ] && [ ! -s "$scratch/r4.json" ]; then pass "logout: the old access token answers 401 with an empty body"; else fail "logout: the old access token answers $code"; fi

# License units: 20 token sign-ins, each followed by a status call with its token, one after another, never take the instance above the
# units it had before them. The baseline settles first (three equal readings), the sampler's positive control comes next (a portal page
# session of the account, which it must see as the baseline plus 1), the baseline settles again, and every sample lists the holders, so
# that a unit the account holds fails the row and a unit another identity holds is printed.
lu_control_account "$tree" || fail "license control: the control's account ocdcontrol could not be made"
lu_control "$tree" ocdcontrol "$lu_control_pw"
lu_signin_before=$(lu_settle "$tree") || lu_signin_before=""
lu_signin_ok=0
: > "$scratch/lu-rise.txt"
lu_signin_before=$(lu_baseline "$tree" "$lu_signin_before" "$scratch/lu-base.txt")
lu_signin_peak=$lu_signin_before
note_signin_sample() { # note_signin_sample: reads the units and the holders now, keeps the peak and what rose
  local value
  value=$(lu_note "$tree" "$scratch/lu-base.txt" "$scratch/lu-now.txt" "$scratch/lu-rise.txt")
  [ -z "$value" ] || [ "$value" -le "$lu_signin_peak" ] 2>/dev/null || lu_signin_peak=$value
}
# The sample comes right after the sign-in and again after the status call: a call that carries an account's credentials or token
# takes that account's unit away again when it ends.
for i in $(seq 1 20); do
  lu_tok=$(token "$base" "$user" "$pw" "$scratch/lu-login.json")
  note_signin_sample
  if [ -n "$lu_tok" ] && [ "$lu_tok" != "?" ] && [ "$(http "$scratch/lu-status.json" -H "Authorization: Bearer $lu_tok" "$base/v1/status")" = 200 ]; then lu_signin_ok=$((lu_signin_ok + 1)); fi
  note_signin_sample
done
echo "lu_signin_before=$lu_signin_before"
echo "lu_signin_peak=$lu_signin_peak"
if [ "$lu_signin_ok" -ne 20 ]; then
  fail "license units: only $lu_signin_ok of 20 sign-ins and status calls answered 200"
elif [ -z "$lu_signin_before" ]; then
  fail "license units: the baseline did not settle for the sign-ins"
else
  lu_verdict "license units" "$user" "$lu_signin_before" "$lu_signin_peak" "$scratch/lu-rise.txt" "20 token sign-ins, each followed by a status call"
fi

# License units of HTTP Basic: 20 status calls as the account, a sample after each, then a sample every second for up to 60 s until
# the account holds no unit and the units are back at the baseline. Any unit held is reported, never a gate: the row passes when all
# 20 calls answer 200 and every reading is a number.
lu_basic_before=$(lu_settle "$tree") || lu_basic_before=""
lu_basic_holder=none
lu_basic_ok=0
lu_basic_numeric=1
: > "$scratch/lu-rise.txt"
lu_basic_before=$(lu_baseline "$tree" "$lu_basic_before" "$scratch/lu-base.txt")
lu_basic_peak=$lu_basic_before
note_basic_sample() { # note_basic_sample <value>: counts the reading, keeps the peak and the account's holder
  local holder
  case $1 in
    '' | *[!0-9]*) lu_basic_numeric=0 ;;
    *)
      if [ -n "$lu_basic_before" ]; then
        [ "$1" -le "$lu_basic_peak" ] || lu_basic_peak=$1
        if [ "$1" -gt "$lu_basic_before" ]; then lu_rise "$tree" "$scratch/lu-base.txt" "$scratch/lu-now.txt" "$scratch/lu-rise.txt"; fi
      fi
      ;;
  esac
  holder=$(grep -o "^RES holder $user@[^ ]*" "$scratch/lu-now.txt" | head -n 1 | sed 's/^RES holder //')
  if [ -n "$holder" ] && [ "$lu_basic_holder" = none ]; then lu_basic_holder=$holder; fi
}
for i in $(seq 1 20); do
  if [ "$(http "$scratch/lu-basic.json" -u "$user:$pw" "$base/v1/status")" = 200 ]; then lu_basic_ok=$((lu_basic_ok + 1)); fi
  note_basic_sample "$(lu_sample_into "$tree" "$scratch/lu-now.txt")"
done
lu_basic_last=$SECONDS
lu_basic_held_seconds=0
while :; do
  value=$(lu_sample_into "$tree" "$scratch/lu-now.txt")
  note_basic_sample "$value"
  if ! grep -q "^RES holder $user@" "$scratch/lu-now.txt" && [ "$value" -le "$lu_basic_before" ] 2>/dev/null; then break; fi
  lu_basic_held_seconds=$((SECONDS - lu_basic_last))
  [ "$lu_basic_held_seconds" -lt 60 ] || break
  sleep 1
done
echo "lu_basic_before=$lu_basic_before"
echo "lu_basic_peak=$lu_basic_peak"
echo "lu_basic_holder=$lu_basic_holder"
echo "lu_basic_held_seconds=$lu_basic_held_seconds"
if [ "$lu_basic_ok" -eq 20 ] && [ "$lu_basic_numeric" -eq 1 ] && [ -n "$lu_basic_before" ]; then
  pass "license units: 20 HTTP Basic status calls answered 200; before $lu_basic_before, peak $lu_basic_peak, the account's holder $lu_basic_holder, held $lu_basic_held_seconds s after the last call"
else
  fail "license units: HTTP Basic: $lu_basic_ok of 20 calls answered 200, readings numeric $lu_basic_numeric, baseline '${lu_basic_before:-unsettled}'"
fi

# The README's api-status command prints an envelope: word for word on the default port, else with the pinned port put in.
api_text=$(block "$tree/README.md" api-status) || api_text=""
default_port=$(sed -n 's/.*\${OCUDOCKET_WEB_PORT:-\([0-9][0-9]*\)}.*/\1/p' "$tree/docker-compose.yml" | head -n 1)
if [ -z "$api_text" ]; then
  fail "api-status: the README has no api-status block"
else
  if [ "$port" != "$default_port" ]; then
    api_text=${api_text//localhost:$default_port/localhost:$port}
    echo "api-status: the default port $default_port was replaced by the pinned port $port in the README command"
  fi
  if (cd "$tree" && bash -e -c "$api_text") > "$scratch/api.json" 2>/dev/null && [ "$(json "$scratch/api.json" 'j["asOf"]')" = 2026-12-11 ] \
    && [ "$(json "$scratch/api.json" 'sorted(j.keys())')" = "['asOf', 'asOfText', 'data', 'dataset', 'stateVersion']" ]; then
    pass "api-status: the README command prints an envelope"
  else
    fail "api-status: the README command printed $(head -c 200 "$scratch/api.json")"
  fi
fi

# The installer's steps are safe to repeat: they print the same 17 dataset checks, and load and replace nothing (every table's count
# and MAX(%ID) stay as they were).
cat > "$scratch/repeat.cos" <<'EOF'
Set sc1 = ##class(OcuDocket.Ops.Installer).Roles()
Write !,"RES roles ",sc1
Set sc2 = ##class(OcuDocket.Ops.Installer).Install()
Write !,"RES install ",sc2
Halt
EOF
state_before=$(table_state "$tree")
bash "$stack" session --dir "$tree" SC < "$scratch/repeat.cos" > "$scratch/repeat.out"
repeat=$(grep '^RES ' "$scratch/repeat.out")
case $repeat in
  *'RES roles 1'*'RES install 1'*) pass "installer: Roles and Install run again with status 1" ;;
  *) fail "installer: a repeat did not return 1 twice: $repeat" ;;
esac
if checks_ok prefixed 17 "$scratch/repeat.out"; then pass "installer: the repeat prints the 17 dataset checks, in manifest order"; else fail "installer: the repeat does not print the 17 dataset checks in manifest order"; fi
if grep -Eq 'Loaded\.|LOAD DATA' "$scratch/repeat.out"; then fail "installer: the repeat ran the product's loader"; else pass "installer: the repeat ran no loader (its output has no loader line)"; fi
state_after=$(table_state "$tree")
if [ -n "$state_before" ] && [ "$state_before" = "$state_after" ] && [ "$(printf '%s\n' "$state_after" | wc -l | tr -d ' ')" = 17 ]; then
  pass "installer: the repeat deletes and replaces nothing (the count and MAX(%ID) of all 17 tables are unchanged)"
else
  fail "installer: the tables changed over the repeat: before $(printf '%s' "$state_before" | awk '{printf "%s=%s/%s ", $3, $4, $5}') after $(printf '%s' "$state_after" | awk '{printf "%s=%s/%s ", $3, $4, $5}')"
fi

# The local install leaves the image's accounts and security settings as they are: the nine accounts of the image, sam and
# ocudocket_service, no account named demo, no password rule, the wrong-password limit 5, and no password changed since the image
# was made (every one earlier than the service account's creation).
accounts_lines "$tree" > "$scratch/accounts-local.txt"
if reason=$(accounts_check local "$scratch/accounts-local.txt"); then
  pass "local install: the image's nine accounts, sam, ocudocket_service and ocudocket_bi only, no demo account, no password rule, the wrong-password limit 5, and no shipped account's password changed"
else
  fail "local install: $reason"
fi
bi_account=$(grep '^RES acct ocudocket_bi|' "$scratch/accounts-local.txt" | cut -d'|' -f4-)
if [ "$bi_account" = "OcuDocket_BiReader|1|0|OcuDocket BI reader" ]; then
  pass "local install: ocudocket_bi exists, enabled, with no forced password change, holding only OcuDocket_BiReader"
else
  fail "local install: ocudocket_bi reads '$bi_account'"
fi

# The install-time record of the as-of date and dataset.
cat > "$scratch/cfg.cos" <<'EOF'
Write !,"RES cfg ",$Get(^OcuDocket.Config("asOf")),"|",$Get(^OcuDocket.Config("dataset"))
Halt
EOF
cfg=$(iris_script "$tree" SC < "$scratch/cfg.cos")
case $cfg in
  *'RES cfg 2026-12-11|supplied'*) pass "install: the as-of date and dataset are recorded at install" ;;
  *) fail "install: the install-time record is '$cfg'" ;;
esac

# The volume's root belongs to the instance's user, and the one ready method answers 1 after the installer's end record.
owner=$(in_tree "$tree" stat -c '%u' /durable | tr -d '\r')
if [ "$owner" = 51773 ]; then pass "install: /durable is owned by uid 51773"; else fail "install: /durable is owned by '$owner', not 51773"; fi
cat > "$scratch/ready.cos" <<'EOF'
Write !,"RES ready ",##class(OcuDocket.Core.SavedCopy).IsReady(),"|",##class(OcuDocket.Core.Config).InstallEnded()
Halt
EOF
ready=$(iris_script "$tree" SC < "$scratch/ready.cos")
case $ready in
  'RES ready 1|'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z) pass "install: IsReady() is 1 and the installer's end is recorded (${ready#RES ready 1|})" ;;
  *) fail "install: the ready method and the end record read '$ready'" ;;
esac

# The resource gate, and an account created after the capture.
ptest="Ocd-$(date +%s)-$$"
cat > "$scratch/accounts.cos" <<EOF
Write !,"RES role ",##class(Security.Roles).Create("OcdOtherRole","test role without OcuDocket_Api","%DB_SC:R")
Write !,"RES other ",##class(Security.Users).Create("ocdother","OcdOtherRole","$ptest","Other","SC",,,0,1)
Write !,"RES probe ",##class(Security.Users).Create("ocdprobe","OcuDocket_User","$ptest","Probe","SC",,,0,1)
Halt
EOF
accounts=$(iris_script "$tree" %SYS < "$scratch/accounts.cos")
case $accounts in
  *'RES role 1'*'RES other 1'*'RES probe 1'*) pass "accounts: ocdother and ocdprobe were created" ;;
  *) fail "accounts: not created: $accounts" ;;
esac
tok=$(token "$base" ocdprobe "$ptest" "$scratch/probe.json")
if [ -n "$tok" ] && [ "$tok" != "?" ]; then
  code=$(http "$scratch/p1.json" -H "Authorization: Bearer $tok" "$base/v1/status")
  if [ "$code" = 200 ]; then pass "probe: ocdprobe signs in and reads the status (200)"; else fail "probe: ocdprobe's token answers $code"; fi
else
  fail "probe: ocdprobe could not sign in"
fi
tok=$(token "$base" ocdother "$ptest" "$scratch/other.json")
if [ -z "$tok" ]; then
  pass "gate: ocdother's sign-in is refused"
else
  code=$(http "$scratch/o1.json" -H "Authorization: Bearer $tok" "$base/v1/status")
  case $code in
    401 | 403) pass "gate: ocdother's token is refused ($code)" ;;
    *) fail "gate: ocdother's token answers $code" ;;
  esac
fi
code=$(http "$scratch/o2.json" -u "ocdother:$ptest" "$base/v1/status")
case $code in
  401 | 403) pass "gate: ocdother with HTTP Basic is refused ($code)" ;;
  *) fail "gate: ocdother with HTTP Basic answers $code" ;;
esac

# The reset, timed until the status call answers. A token is taken first and used after it.
tok_pre=$(token "$base" "$user" "$pw" "$scratch/pre.json")
pre_code=$(http "$scratch/pre1.json" -H "Authorization: Bearer $tok_pre" "$base/v1/status")
t0=$SECONDS
if run_block "$tree" reset; then pass "reset: the README command ran"; else fail "reset: the README command failed"; fi
if wait_status "$base" "$user" "$pw" 120; then
  reset_seconds=$((SECONDS - t0))
  pass "reset: the status call answers again"
else
  reset_seconds=$((SECONDS - t0))
  fail "reset: the status call does not answer after the reset"
fi
if [ "$reset_seconds" -le 60 ]; then pass "reset: $reset_seconds s is within 60 s"; else fail "reset: $reset_seconds s is over 60 s"; fi
tok=$(token "$base" "$user" "$pw" "$scratch/login2.json")
code=$(http "$scratch/s5.json" -H "Authorization: Bearer $tok" "$base/v1/status")
if [ "$code" = 200 ]; then pass "reset: sam signs in and reads the status (200)"; else fail "reset: sam's token answers $code"; fi
after_reset=$(json "$scratch/s5.json" 'j["data"]["resetNumber"]')
if [ "$before_reset" != "?" ] && [ "$after_reset" = "$((before_reset + 1))" ]; then pass "reset: resetNumber is $before_reset plus 1"; else fail "reset: resetNumber was $before_reset and is $after_reset"; fi
server_time_5=$(json "$scratch/s5.json" 'j["data"]["serverTime"]')
if [ "$server_time_5" != "?" ] && [ "$server_time_5" \> "$server_time_1" ]; then pass "reset: serverTime moved forward ($server_time_1, then $server_time_5)"; else fail "reset: serverTime did not move forward ($server_time_1, then $server_time_5)"; fi
restored=$(json "$scratch/s5.json" 'j["data"]["restoredAt"]')
case $restored in
  [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T*Z) pass "reset: restoredAt is set ($restored)" ;;
  *) fail "reset: restoredAt is $restored" ;;
esac
[ "$(json "$scratch/s5.json" 'j["asOf"]')" = "$before_asof" ] && pass "reset: asOf is unchanged" || fail "reset: asOf changed"
code=$(http "$scratch/p2.json" -X POST -H 'Content-Type: application/json' -d "{\"user\":\"ocdprobe\",\"password\":\"$ptest\"}" "$base/login")
if [ "$code" = 401 ]; then pass "reset: ocdprobe, created after the capture, is refused (401)"; else fail "reset: ocdprobe's sign-in answers $code"; fi
code=$(http "$scratch/pre2.json" -H "Authorization: Bearer $tok_pre" "$base/v1/status")
echo "token_across_restore=$code"
if [ -n "$tok_pre" ] && [ "$pre_code" = 200 ] && [ "$code" = 401 ]; then pass "reset: a token that answered $pre_code before the reset answers $code after it"; else fail "reset: a token that answered $pre_code before the reset answers $code after it (the addendum records 200, then 401)"; fi
screen_index_check "reset" "http://127.0.0.1:$port/ocudocket/" "$tree"
if in_tree "$tree" test -f /durable/iris/mgr/ocudocket/web/index.html; then pass "reset: /durable/iris/mgr/ocudocket/web/index.html is still there"; else fail "reset: /durable/iris/mgr/ocudocket/web/index.html is gone"; fi

# A container re-created on the same volume with no flag keeps the saved copy, the times and the accounts made before.
cat > "$scratch/accounts2.cos" <<EOF
Write !,"RES probe2 ",##class(Security.Users).Create("ocdprobe2","OcuDocket_User","$ptest","Probe","SC",,,0,1)
Halt
EOF
iris_script "$tree" %SYS < "$scratch/accounts2.cos" >/dev/null
code=$(http "$scratch/rc0.json" -H "Authorization: Bearer $(token "$base" ocdprobe2 "$ptest" "$scratch/rc-login.json")" "$base/v1/status")
rc_cap=$(json "$scratch/rc0.json" 'j["data"]["capturedAt"]')
rc_num=$(json "$scratch/rc0.json" 'j["data"]["resetNumber"]')
rc_rest=$(json "$scratch/rc0.json" 'j["data"]["restoredAt"]')
(cd "$tree" && docker compose up -d --force-recreate </dev/null >/dev/null 2>&1)
if wait_healthy "$tree" 180 && wait_status "$base" "$user" "$pw" 60; then
  tok=$(token "$base" ocdprobe2 "$ptest" "$scratch/rc-login2.json")
  code=$(http "$scratch/rc1.json" -H "Authorization: Bearer $tok" "$base/v1/status")
  if [ "$code" = 200 ] && [ "$(json "$scratch/rc1.json" 'j["data"]["capturedAt"]')" = "$rc_cap" ] && [ "$(json "$scratch/rc1.json" 'j["data"]["resetNumber"]')" = "$rc_num" ] \
    && [ "$(json "$scratch/rc1.json" 'j["data"]["restoredAt"]')" = "$rc_rest" ] && [ "$rc_cap" != "?" ]; then
    pass "re-create: the same capturedAt, resetNumber and restoredAt, and an account made before still signs in"
  else
    fail "re-create: status $code, capturedAt $(json "$scratch/rc1.json" 'j["data"]["capturedAt"]') (was $rc_cap), resetNumber $(json "$scratch/rc1.json" 'j["data"]["resetNumber"]') (was $rc_num)"
  fi
  if in_tree "$tree" test -d /durable/ocudocket/saved; then pass "re-create: the saved copy is still there"; else fail "re-create: the saved copy is gone"; fi
  screen_index_check "re-create" "http://127.0.0.1:$port/ocudocket/" "$tree"
  if in_tree "$tree" test -f /durable/iris/mgr/ocudocket/web/index.html; then pass "re-create: /durable/iris/mgr/ocudocket/web/index.html is still there"; else fail "re-create: /durable/iris/mgr/ocudocket/web/index.html is gone"; fi
else
  fail "re-create: the container is not healthy 180 s after docker compose up -d --force-recreate"
fi

# A restore whose copy fails: a root-owned obstacle where the copy is made. The live folder and the flag stay, reset.sh prints the
# plain line and exits 1 within 60 s, and the restore completes once the obstacle is gone.
cat > "$scratch/accounts3.cos" <<EOF
Write !,"RES probe3 ",##class(Security.Users).Create("ocdprobe3","OcuDocket_User","$ptest","Probe","SC",,,0,1)
Halt
EOF
iris_script "$tree" %SYS < "$scratch/accounts3.cos" >/dev/null
in_tree_root "$tree" sh -c 'mkdir -p /durable/iris.tmp && echo x > /durable/iris.tmp/file'
code=$(http "$scratch/f0.json" -u "$user:$pw" "$base/v1/status")
num_before_fail=$(json "$scratch/f0.json" 'j["data"]["resetNumber"]')
t0=$SECONDS
failout=$(run_block "$tree" reset 2>&1)
failrc=$?
fail_seconds=$((SECONDS - t0))
if [ "$failrc" -eq 1 ] && printf '%s\n' "$failout" | grep -q 'could not restore its saved copy' && [ "$fail_seconds" -le 60 ]; then
  pass "restore failure: reset.sh printed the plain line and exited 1 after $fail_seconds s"
else
  fail "restore failure: reset.sh ended with $failrc after $fail_seconds s: $(printf '%s\n' "$failout" | tail -n 3)"
fi
if [ "$(in_tree "$tree" cat /durable/ocudocket/flag | tr -d '\r')" = restore ] && in_tree "$tree" test -f /durable/ocudocket/failed && ! in_tree "$tree" test -f /durable/ocudocket/ready \
  && in_tree "$tree" grep -q 'restore FAILED' /durable/ocudocket/log; then
  pass "restore failure: the flag restore stays, failed is written, the log says restore FAILED, no ready marker"
else
  fail "restore failure: the flag, failed, the log or the marker are not as expected"
fi
if wait_status "$base" "$user" "$pw" 60; then
  code=$(http "$scratch/f1.json" -u "$user:$pw" "$base/v1/status")
  tok=$(token "$base" ocdprobe3 "$ptest" "$scratch/f-login.json")
  if [ -n "$tok" ] && [ "$(json "$scratch/f1.json" 'j["data"]["resetNumber"]')" = "$num_before_fail" ]; then
    pass "restore failure: the container runs, the live folder is kept (an account made after the capture signs in) and resetNumber is unchanged"
  else
    fail "restore failure: the live folder was not kept: the account's sign-in $([ -n "$tok" ] && echo worked || echo failed), resetNumber $(json "$scratch/f1.json" 'j["data"]["resetNumber"]') (was $num_before_fail)"
  fi
else
  fail "restore failure: the status call does not answer while the restore is stuck"
fi
in_tree_root "$tree" rm -rf /durable/iris.tmp
t0=$SECONDS
(cd "$tree" && docker compose restart iris </dev/null >/dev/null 2>&1)
if wait_healthy "$tree" 180 && wait_status "$base" "$user" "$pw" 60; then
  restore_recovery_seconds=$((SECONDS - t0))
  code=$(http "$scratch/f2.json" -u "$user:$pw" "$base/v1/status")
  code2=$(http "$scratch/f3.json" -X POST -H 'Content-Type: application/json' -d "{\"user\":\"ocdprobe3\",\"password\":\"$ptest\"}" "$base/login")
  if [ "$(json "$scratch/f2.json" 'j["data"]["resetNumber"]')" = "$(plus1 "$num_before_fail")" ] && [ "$code2" = 401 ]; then
    pass "restore failure: once the obstacle is gone a restart completes the restore (resetNumber plus 1, the later account gone) in $restore_recovery_seconds s"
  else
    fail "restore failure: after the restart resetNumber is $(json "$scratch/f2.json" 'j["data"]["resetNumber"]') (was $num_before_fail), the later account answers $code2"
  fi
else
  restore_recovery_seconds=999
  fail "restore failure: the container is not healthy 180 s after the obstacle was removed"
fi

# The end of the run: the sign-in, the status call and the tables, after the reset and the failed restore.
final_check "final" "$base" "$tree"

# A reset under an open screen, in Chromium, on this stack: it runs after every check that expects the just-installed state, because
# reset.spec.ts runs ./reset.sh in the tree. The tier fails unless that spec ran and passed.
if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
  if (cd "$checkout_web" && OCD_SCREEN_URL="$open_url" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" OCD_SCREEN_RESET_DIR="$tree" node_modules/.bin/playwright test browser/reset.spec.ts) > "$scratch/playwright-reset.raw" 2>&1; then
    reset_rc=0
  else
    reset_rc=1
  fi
  sed "s/$pw/(password)/g" "$scratch/playwright-reset.raw" > "$scratch/playwright-reset.out"
  if [ "$reset_rc" -eq 0 ] && grep 'reset\.spec\.ts' "$scratch/playwright-reset.out" | grep -q $'\xe2\x9c\x93'; then
    pass "screen: reset.spec.ts ran and passed: the failure notice during ./reset.sh, the sign-in with the session-ended notice after it, and the same address with banner 2 after a new sign-in"
  else
    fail "screen: reset.spec.ts did not run, was skipped or failed"
    tail -n 30 "$scratch/playwright-reset.out"
  fi
else
  fail "screen: web/node_modules/.bin/playwright is missing in the checkout"
fi

# ---------------------------------------------------------------------------------------------------------------------
# The second stack: a failed install, then the same tree installed again with a custom account, password and as-of date.
custom="$tree-custom"
down_tree "$custom"
rm -rf "$custom"
cp -R "$tree" "$custom" && rm -f "$custom/.env"
pw2="Ocd2-$(date +%s)-$$"
printf 'COMPOSE_PROFILES=\nOCUDOCKET_USER=SuperUser\nOCUDOCKET_PASSWORD=%s\n' "$pw2" > "$custom/.env"
tree_env "$custom"
failout=$(run_block "$custom" install 2>&1)
failrc=$?
if [ "$failrc" -eq 1 ] && printf '%s\n' "$failout" | grep -q 'already exists and is not an OcuDocket account'; then
  pass "custom stack: OCUDOCKET_USER naming a product account fails the install with the installer's message (exit 1)"
else
  fail "custom stack: the install of a product account's name ended with $failrc: $(printf '%s\n' "$failout" | grep -v -i 'password' | tail -n 5)"
fi
grep -v '^OCUDOCKET_USER=' "$custom/.env" > "$custom/.env.new" && mv "$custom/.env.new" "$custom/.env"
printf 'OCUDOCKET_USER=pat\nOCUDOCKET_AS_OF=2026-12-14\n' >> "$custom/.env"
# A capture whose copy fails: a root-owned obstacle where the copy is made. The install prints the plain line and exits 1, the flag
# capture stays and there is no saved copy, the container runs; once the obstacle is gone a restart completes the capture.
in_tree_root "$custom" sh -c 'mkdir -p /durable/ocudocket/saved.tmp && echo x > /durable/ocudocket/saved.tmp/file'
t0=$SECONDS
capout=$(run_block "$custom" install 2>&1)
caprc=$?
if printf '%s\n' "$capout" | grep -q 'already exists and is not an OcuDocket account'; then
  fail "capture failure: the re-run after the product-account failure printed that earlier failure (it must read only its own run's failed file): $(printf '%s\n' "$capout" | grep 'already exists and is not an OcuDocket account' | head -n 1 | cut -c1-300)"
else
  pass "capture failure: the re-run after the product-account failure does not print that earlier failure"
fi
log_line=$(in_tree "$custom" grep 'capture FAILED' /durable/ocudocket/log | tail -n 1 | tr -d '\r')
since_fail=$(seconds_since "${log_line%% *}")
if [ "$caprc" -eq 1 ] && printf '%s\n' "$capout" | grep -q 'could not save its copy of the install' && [ "$since_fail" != "?" ] && [ "$since_fail" -le 60 ]; then
  pass "capture failure: install.sh printed the plain line and exited 1 within 60 s of the failing start ($since_fail s)"
else
  fail "capture failure: install.sh ended with $caprc, $since_fail s after the failing start: $(printf '%s\n' "$capout" | grep -v -i 'password' | tail -n 3)"
fi
if [ "$(in_tree "$custom" cat /durable/ocudocket/flag | tr -d '\r')" = capture ] && ! in_tree "$custom" test -d /durable/ocudocket/saved && in_tree "$custom" test -f /durable/ocudocket/failed \
  && [ "$(cd "$custom" && docker compose ps --all --format '{{.State}}' iris </dev/null)" = running ]; then
  pass "capture failure: the flag capture stays, there is no saved copy, failed is written, the container runs"
else
  fail "capture failure: the flag, the saved copy, failed or the container state are not as expected"
fi
in_tree_root "$custom" rm -rf /durable/ocudocket/saved.tmp
t0=$SECONDS
(cd "$custom" && docker compose restart iris </dev/null >/dev/null 2>&1)
if wait_healthy "$custom" 180; then
  capture_recovery_seconds=$((SECONDS - t0))
  pass "capture failure: once the obstacle is gone a restart completes the capture in $capture_recovery_seconds s"
  if run_block "$custom" install >/dev/null 2>&1; then pass "custom stack: ./install.sh run again on the recovered stack exits 0"; else fail "custom stack: ./install.sh run again on the recovered stack did not exit 0"; fi
else
  capture_recovery_seconds=999
  fail "capture failure: the container is not healthy 180 s after the obstacle was removed"
fi
base2="http://127.0.0.1:$(env_value "$custom" OCUDOCKET_WEB_PORT)/ocudocket/api"
if wait_status "$base2" pat "$pw2" 60; then
  pass "custom stack: the custom account signs in with HTTP Basic (200)"
  if [ "$(json "$scratch/ws.json" 'j["asOf"]')" = 2026-12-14 ]; then pass "custom stack: asOf follows OCUDOCKET_AS_OF (2026-12-14)"; else fail "custom stack: asOf is $(json "$scratch/ws.json" 'j["asOf"]')"; fi
  if [ "$(json "$scratch/ws.json" 'j["asOfText"]')" = "Monday, December 14, 2026" ]; then pass "custom stack: asOfText is Monday, December 14, 2026"; else fail "custom stack: asOfText is $(json "$scratch/ws.json" 'j["asOfText"]')"; fi
else
  fail "custom stack: the custom account does not sign in"
fi
code=$(http "$scratch/c1.json" -u "sam:ocudocket" "$base2/v1/status")
if [ "$code" = 401 ]; then pass "custom stack: the default account sam does not exist (401)"; else fail "custom stack: sam answers $code"; fi
# The sign-in in Chromium with the configured account: it signs in, and sam with the default password is refused with the app's notice.
# The password reaches the browser spec through the environment only, and the output is scrubbed of it before anything is shown.
if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
  custom_port=$(env_value "$custom" OCUDOCKET_WEB_PORT)
  if (cd "$checkout_web" && OCD_SCREEN_URL="http://127.0.0.1:$custom_port/ocudocket/" OCD_SCREEN_USER=pat OCD_SCREEN_PASSWORD="$pw2" OCD_SCREEN_REFUSED_USER=sam OCD_SCREEN_REFUSED_PASSWORD=ocudocket node_modules/.bin/playwright test browser/sign-in.spec.ts) > "$scratch/playwright-custom.raw" 2>&1; then
    custom_rc=0
  else
    custom_rc=1
  fi
  sed "s/$pw2/(password)/g" "$scratch/playwright-custom.raw" > "$scratch/playwright-custom.out"
  if [ "$custom_rc" -eq 0 ] && ! grep -q 'skipped' "$scratch/playwright-custom.out"; then
    pass "custom stack: sign-in.spec.ts signs in as pat in Chromium, and sam with the default password is refused with the app's notice"
  else
    fail "custom stack: the browser sign-in check failed or skipped a test"
    tail -n 30 "$scratch/playwright-custom.out"
  fi
else
  fail "custom stack: web/node_modules/.bin/playwright is missing in the checkout"
fi
# The as-of readout of the header on the same stack: the installed Monday date shows as "Data as of Monday, December 14, 2026".
if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
  if (cd "$checkout_web" && OCD_SCREEN_URL="http://127.0.0.1:$custom_port/ocudocket/" OCD_SCREEN_USER=pat OCD_SCREEN_PASSWORD="$pw2" OCD_SCREEN_AS_OF_TEXT="Monday, December 14, 2026" node_modules/.bin/playwright test browser/frame.spec.ts --grep as-of) > "$scratch/playwright-asof.raw" 2>&1; then
    asof_rc=0
  else
    asof_rc=1
  fi
  sed "s/$pw2/(password)/g" "$scratch/playwright-asof.raw" > "$scratch/playwright-asof.out"
  if [ "$asof_rc" -eq 0 ] && ! grep -q 'skipped' "$scratch/playwright-asof.out" && grep -q 'passed' "$scratch/playwright-asof.out"; then
    pass "custom stack: frame.spec.ts --grep as-of shows \"Data as of Monday, December 14, 2026\" in the header as pat, from the status envelope's asOfText"
  else
    fail "custom stack: the as-of readout check failed or skipped a test"
    tail -n 30 "$scratch/playwright-asof.out"
  fi
else
  fail "custom stack: web/node_modules/.bin/playwright is missing in the checkout"
fi
cfg2=$(iris_script "$custom" SC < "$scratch/cfg.cos")
case $cfg2 in
  *'RES cfg 2026-12-14|supplied'*) pass "custom stack: the install-time record holds 2026-12-14" ;;
  *) fail "custom stack: the install-time record is '$cfg2'" ;;
esac

echo "install_seconds=$install_seconds"
echo "reset_seconds=$reset_seconds"
echo "restore_recovery_seconds=$restore_recovery_seconds"
echo "capture_recovery_seconds=$capture_recovery_seconds"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### Install tier"
    echo ""
    echo "- install_seconds=$install_seconds"
    echo "- reset_seconds=$reset_seconds"
    echo "- restore_recovery_seconds=$restore_recovery_seconds"
    echo "- capture_recovery_seconds=$capture_recovery_seconds"
  } >> "$GITHUB_STEP_SUMMARY"
fi
if [ "$fails" -ne 0 ]; then
  echo "install-tier: $fails check(s) failed"
  (cd "$tree" && docker compose logs --tail 80 iris 2>&1 | grep -v -i 'password')
  exit 1
fi
echo "install-tier: all checks passed"
