#!/usr/bin/env bash
# The release test (Story 18.7) on real instances, on throwaway stacks that ci/stack.sh starts and removes.
#
#   bash demo/tests/release.test.sh shipped   the stack demo187s: the demo setting off, read only after the install
#   bash demo/tests/release.test.sh demo      the stack demo187: the demo overlay and OCUDOCKET_DEMO=1
#
# The password the image's accounts are created with is never written down here. Each part reads it at run time, inside an `iris
# session`, from the platform's own definition (the security advisor's method %CSP.UI.System.SecurityAdvisorPane.GetUserRecommendations,
# whose source is in the instance), into a shell variable that is never echoed, and hands it on only through the environment of a
# command or the standard input of a session. Every output is checked with no_secret before the test ends.
#
# shipped:
#   1. the accounts of the instance, apart from `sam` and `ocudocket_service`, are the tuple of demo/release-test.py (the nine names);
#   2. one SHIPPED line prints, per account, 1 when Security.Users.CheckPassword accepts the value and 0 when it does not; the
#      web gateway's account (CSPSystem) is 1, and the call changes neither LastModifiedDateTime nor InvalidLoginAttempts;
#   3. no quoted literal equal to the value is in a tracked or new file under demo/ or in ci/tests/demo-*.test.sh.
# demo:
#   1. CheckPassword(CSPSystem) is 1 (the installer leaves the web gateway's account as shipped), and the accounts are the tuple plus
#      `demo` and `ocudocket_service`;
#   2. demo/release-test.py --insecure exits 0 with six PASS lines, and demo/accounts-check.sh, run in the stack's folder, exits 0;
#      one RELEASE line gives the seconds of the release test and the number of requests the proxy logged for it;
#   3. with the password rule lifted and Admin given the shipped value, the release test exits 1 with FAIL shipped-sign-in Admin and
#      no other failed check (failed=1), and accounts-check.sh exits 1 and names Admin;
#   4. after ./reset.sh, accounts-check.sh exits 0 and Admin's JSON login answers 401 again (a restore brings back the install's
#      passwords and the rule);
#   5. demo/tests/browser/broker-query.spec.mjs writes its outcome, and one DW74 line prints it (a measurement, not a check).
# Each part ends with the teardown (nothing of its stack is left). Needs Docker with Compose, the instance's image, curl, python3
# and, for the demo part, node, web/node_modules (npm ci --ignore-scripts in web/) and Chromium for Playwright. Prints one PASS or
# FAIL line per case; a part takes several minutes.
set -u

part=${1:-}
case $part in
  shipped) name=demo187s ;;
  demo) name=demo187 ;;
  *)
    echo "usage: bash demo/tests/release.test.sh shipped|demo" >&2
    exit 2
    ;;
esac

root=$(cd "$(dirname "$0")/../.." && pwd)
stack=$root/ci/stack.sh
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-release.XXXXXX") || exit 1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
. "$root/demo/tests/overlay.sh"

shipped=""
shared=""
cleanup() {
  overlay_cleanup
  shipped=""
  shared=""
  if [ -n "${tmp:-}" ] && [ -d "$tmp" ]; then rm -rf -- "$tmp"; fi
}
trap cleanup EXIT

need="docker curl python3"
[ "$part" = demo ] && need="$need node"
for tool in $need; do
  command -v "$tool" >/dev/null 2>&1 || { echo "FAIL $tool is not available"; exit 1; }
done
if [ "$part" = demo ] && [ ! -x "$root/web/node_modules/.bin/playwright" ]; then
  echo "FAIL web/node_modules is not installed: run npm ci --ignore-scripts in web/"
  exit 1
fi

# session <namespace>: the RES lines of the session text on standard input, in the stack's iris container.
session() {
  (cd "$dir" && docker compose exec -T iris iris session IRIS -U "$1" 2>/dev/null | tr -d '\r' | sed -n 's/^RES //p')
}

# The text that reads the shipped value into the session variable v (nothing prints it).
read_text='Set d = ##class(%Dictionary.MethodDefinition).%OpenId("%CSP.UI.System.SecurityAdvisorPane||GetUserRecommendations")
Set st = d.Implementation
Set v = "", n = 0
While '"'"'st.AtEnd { Set l = st.ReadLine() If l [ "CheckPassword(User," { Set n = n + 1 Set v = $Translate($Piece($Piece(l, "CheckPassword(User,", 2), ")", 1), """", "") } }'

# read_shipped: the value, into the variable shipped, from the instance under test.
read_shipped() {
  local out
  out=$(printf '%s\nWrite !, "RES count ", n\nWrite !, "RES value ", v\nHalt\n' "$read_text" | session %SYS)
  if [ "$(printf '%s\n' "$out" | grep -c '^count 1$')" = 1 ]; then
    shipped=$(printf '%s\n' "$out" | sed -n 's/^value //p')
  else
    shipped=""
  fi
  out=""
  [ -n "$shipped" ]
}

# accounts: the account names of the instance, sorted, one a line.
accounts() {
  printf '%s\n' 'Set rs = ##class(%ResultSet).%New("Security.Users:List")
Set sc = rs.Execute("*")
While rs.Next() { Write !, "RES name ", rs.Get("Name") }
Halt' | session %SYS | sed -n 's/^name //p' | LC_ALL=C sort
}

# tuple: the accounts demo/release-test.py names, sorted, one a line.
tuple() {
  python3 -I -c '
import ast, sys
tree = ast.parse(open(sys.argv[1]).read())
for node in tree.body:
    if isinstance(node, ast.Assign) and any(getattr(t, "id", "") == "ACCOUNTS" for t in node.targets):
        print("\n".join(sorted(ast.literal_eval(node.value))))
' "$root/demo/release-test.py" | LC_ALL=C sort
}

# bits: one line per account, "<name> <bit> <before> <after>", where bit is what Security.Users.CheckPassword says about the shipped
# value and before and after are the record's LastModifiedDateTime and InvalidLoginAttempts around the call; the record is closed
# after the call, so after is read again from the database.
bits() {
  printf '%s\nSet rs = ##class(%%ResultSet).%%New("Security.Users:List")\nSet sc = rs.Execute("*")\n%s\nHalt\n' "$read_text" \
    'While rs.Next() { Set n = rs.Get("Name") If ##class(Security.Users).Exists(n, .u) { Set b = u.LastModifiedDateTime _ "/" _ u.InvalidLoginAttempts Set ok = ##class(Security.Users).CheckPassword(.u, v) Kill u If ##class(Security.Users).Exists(n, .w) { Write !, "RES bit ", n, " ", +ok, " ", b, " ", w.LastModifiedDateTime _ "/" _ w.InvalidLoginAttempts } } }
Write !, "RES done"' | session %SYS | sed -n 's/^bit //p'
}

# no_secret <file>...: the files hold none of the secrets this part knows (as whole words).
no_secret() {
  local f
  for f in "$@"; do
    if printf '%s\n%s\n%s\n' "$gate_password" "$gate_cookie" "$shipped" | grep -v '^$' | grep -Fwq -f - "$f" 2>/dev/null; then
      return 1
    fi
    if [ -n "$shared" ] && printf '%s\n' "$shared" | grep -Fwq -f - "$f" 2>/dev/null; then
      return 1
    fi
  done
  return 0
}

gate_password=""
gate_cookie=""

overlay_prepare

# --- the stack ---

if [ "$part" = shipped ]; then
  up_out=$(bash "$stack" up --name "$name" 2>&1)
  up_rc=$?
  dir=$(stack_field "$up_out" dir)
  project=$(stack_field "$up_out" project)
  if [ "$up_rc" -eq 0 ] && [ -d "$dir" ] && [ -n "$project" ]; then
    pass "stack $name is up, with the demo setting off"
  else
    fail "ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | grep -vi password | tail -n 6)"
    exit 1
  fi
else
  overlay_up --env OCUDOCKET_DEMO=1 --env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast || exit 1
  overlay_configure || exit 1
  overlay_start || exit 1
  if wait_proxy 60; then pass "the proxy answers"; else fail "the proxy does not answer ($proxy_code)"; exit 1; fi
fi

if read_shipped; then pass "the shipped value was read from the instance, and is not printed"; else fail "the shipped value could not be read from the instance"; exit 1; fi
wanted=$(tuple)
have=$(accounts)

if [ "$part" = shipped ]; then
  # --- the shipped part ---
  if [ "$(printf '%s\n' "$wanted" | wc -l | tr -d ' ')" = 9 ]; then pass "demo/release-test.py names nine accounts"; else fail "demo/release-test.py names $(printf '%s\n' "$wanted" | wc -l | tr -d ' ') accounts"; fi
  rest=$(printf '%s\n' "$have" | grep -vx -e sam -e ocudocket_service)
  if [ "$rest" = "$wanted" ]; then pass "the instance's accounts, apart from sam and ocudocket_service, are the nine of the tuple"; else fail "the accounts differ from the tuple: $(printf '%s\n' "$have" | tr '\n' ' ')"; fi
  bits > "$tmp/bits.txt"
  if [ "$(wc -l < "$tmp/bits.txt" | tr -d ' ')" -ge 9 ]; then pass "CheckPassword answered for every account"; else fail "CheckPassword answered for $(wc -l < "$tmp/bits.txt" | tr -d ' ') accounts"; fi
  line="SHIPPED"
  while read -r account bit before after; do
    line="$line $account=$bit"
  done < "$tmp/bits.txt"
  echo "$line"
  if grep -qx 'CSPSystem 1 .*' "$tmp/bits.txt"; then pass "CheckPassword accepts the value for CSPSystem"; else fail "CheckPassword does not accept the value for CSPSystem"; fi
  if awk '{ if ($3 != $4) bad = 1 } END { exit bad }' "$tmp/bits.txt"; then pass "CheckPassword changes neither LastModifiedDateTime nor InvalidLoginAttempts of any account"; else fail "CheckPassword changed a record"; fi
  hits=$(cd "$root" && { git ls-files -co --exclude-standard demo; ls ci/tests/demo-*.test.sh; } | sort -u | while IFS= read -r f; do
    [ -f "$f" ] && printf '%s\n' "$f"
  done | while IFS= read -r f; do
    if printf '"%s"\n'"'"'%s'"'"'\n' "$shipped" "$shipped" | grep -Fq -f - "$f"; then printf '%s\n' "$f"; fi
  done)
  if [ -z "$hits" ]; then pass "no quoted literal equal to the value is in a file under demo/ or in ci/tests/demo-*.test.sh"; else fail "a file holds the value as a quoted literal: $hits"; fi
else
  # --- the demo part ---
  bits > "$tmp/bits.txt"
  if grep -qx 'CSPSystem 1 .*' "$tmp/bits.txt"; then pass "under the demo setting CheckPassword still accepts the value for CSPSystem"; else fail "CheckPassword does not accept the value for CSPSystem under the demo setting"; fi
  wanted_demo=$(printf '%s\ndemo\nocudocket_service\n' "$wanted" | LC_ALL=C sort)
  if [ "$have" = "$wanted_demo" ]; then pass "the accounts are the nine of the tuple, demo and ocudocket_service"; else fail "the accounts differ: $(printf '%s\n' "$have" | tr '\n' ' ')"; fi

  open_gate
  if [ -n "$cookie_hdr" ]; then pass "the gate password opens the gate"; else fail "no gate cookie"; fi
  shared=$(curl -sk -m 20 -H "Cookie: $cookie_hdr" "$base/ocudocket/sign-in.json" | python3 -I -c 'import json,sys; print(json.load(sys.stdin).get("password", ""))' 2>/dev/null)

  count_log() { (cd "$dir" && docker compose exec -T caddy sh -c 'wc -l < /data/access.log' 2>/dev/null </dev/null | tr -d ' \r'); }
  log_before=$(count_log)
  t0=$SECONDS
  DEMO_GATE_PASSWORD="$gate_password" DEMO_SHIPPED_PASSWORD="$shipped" python3 -I "$root/demo/release-test.py" --insecure "$base" > "$tmp/release1.out" 2> "$tmp/release1.err" </dev/null
  rc=$?
  secs=$((SECONDS - t0))
  log_after=$(count_log)
  if [ "$rc" -eq 0 ] && [ "$(grep -c '^PASS ' "$tmp/release1.out")" = 6 ] && grep -qx 'failed=0' "$tmp/release1.out"; then pass "release-test.py exits 0 with six PASS lines ($(grep -E '^PASS (shipped-sign-in|shipped-change|shared-change|exposure) ' "$tmp/release1.out" | tr '\n' ' '))"; else fail "release-test.py exited $rc: $(grep -v '^PASS' "$tmp/release1.out" | cut -c1-300 | head -n 6 | tr '\n' ' ')"; fi
  case "$log_before$log_after" in
    '' | *[!0-9]*) echo "RELEASE seconds=$secs requests=unknown" ;;
    *) echo "RELEASE seconds=$secs requests=$((log_after - log_before))" ;;
  esac
  if (cd "$dir" && bash demo/accounts-check.sh > "$tmp/accounts1.out" 2>&1 </dev/null); then pass "accounts-check.sh passes in the stack's folder: $(cut -c1-120 "$tmp/accounts1.out")"; else fail "accounts-check.sh: $(cat "$tmp/accounts1.out")"; fi

  # An account given the shipped value must be seen by both scripts.
  lift_out=$(printf '%s\nWrite !, "RES lifted ", +$Get(w)\nHalt\n' 'Do ##class(OcuDocket.Ops.DemoSetting).LiftRule(.w)' | session SC)
  give_out=$(printf '%s\nSet p("Password") = v\nSet sc = ##class(Security.Users).Modify("Admin", .p)\nWrite !, "RES modify ", +sc\nHalt\n' "$read_text" | session %SYS)
  if printf '%s\n' "$lift_out" | grep -qx 'lifted 1' && printf '%s\n' "$give_out" | grep -qx 'modify 1'; then pass "the password rule is lifted and Admin has the shipped value"; else fail "the rule or Admin's password could not be changed"; fi
  DEMO_GATE_PASSWORD="$gate_password" DEMO_SHIPPED_PASSWORD="$shipped" DEMO_RELEASE_DETAIL="$tmp/release2.detail" python3 -I "$root/demo/release-test.py" --insecure "$base" > "$tmp/release2.out" 2> "$tmp/release2.err" </dev/null
  rc=$?
  if [ "$rc" -eq 1 ] && grep -q '^FAIL shipped-sign-in Admin ' "$tmp/release2.out" && grep -qx 'failed=1' "$tmp/release2.out"; then pass "with Admin given the shipped value, release-test.py exits 1, names Admin and fails nothing else: $(grep '^FAIL' "$tmp/release2.out" | cut -c1-160 | head -n 1)"; else fail "release-test.py exited $rc with Admin given the shipped value: $(grep -v '^PASS' "$tmp/release2.out" | cut -c1-200 | head -n 4 | tr '\n' ' ')"; fi
  # U-58: the FAIL line holds the account name and a count; the attempt that got in is only in the detail file, mode 600.
  if grep -qE '^FAIL shipped-sign-in Admin [0-9]+$' "$tmp/release2.out" && grep -q '^shipped-sign-in Admin ' "$tmp/release2.detail" 2>/dev/null && [ "$(stat -c %a "$tmp/release2.detail" 2>/dev/null || stat -f %Lp "$tmp/release2.detail" 2>/dev/null)" = 600 ] && ! grep -qE 'api-|viewer-|svg-' "$tmp/release2.out"; then pass "the FAIL line is FAIL shipped-sign-in Admin <count>, and the attempt is in the detail file (mode 600) only"; else fail "the FAIL line or the detail file: $(grep '^FAIL' "$tmp/release2.out" | head -n 1 | cut -c1-120)"; fi
  (cd "$dir" && bash demo/accounts-check.sh > "$tmp/accounts2.out" 2>&1 </dev/null)
  rc=$?
  if [ "$rc" -eq 1 ] && grep -qx 'FAIL accounts Admin password changed after the install' "$tmp/accounts2.out"; then pass "accounts-check.sh exits 1 and names Admin"; else fail "accounts-check.sh exited $rc: $(cat "$tmp/accounts2.out")"; fi

  # The restore brings back the install's passwords and the rule.
  if (cd "$dir" && ./reset.sh >"$tmp/reset.out" 2>&1 </dev/null); then pass "./reset.sh works"; else fail "./reset.sh failed: $(tail -n 3 "$tmp/reset.out")"; fi
  wait_healthy 300 || fail "the instance is not healthy after the reset"
  if (cd "$dir" && bash demo/accounts-check.sh > "$tmp/accounts3.out" 2>&1 </dev/null); then pass "after the restore, accounts-check.sh passes again"; else fail "after the restore, accounts-check.sh: $(cat "$tmp/accounts3.out")"; fi
  open_gate
  code=$(printf '{"user":"Admin","password":"%s"}' "$shipped" | curl -sk -m 20 -o /dev/null -w '%{http_code}' -X POST -H "Cookie: $cookie_hdr" -H "Origin: $base" -H 'Content-Type: application/json' --data-binary @- "$base/ocudocket/api/login")
  if [ "$code" = 401 ]; then pass "after the restore, Admin's JSON login with the shipped value answers 401 again"; else fail "Admin's login answered $code after the restore"; fi

  # DW-74: a measurement.
  browser=$tmp/browser
  mkdir -p "$browser"
  cp "$root"/demo/tests/browser/*.spec.mjs "$root/demo/tests/browser/playwright.config.mjs" "$browser/"
  ln -s "$root/web/node_modules" "$browser/node_modules"
  if (cd "$browser" && OCD_DEMO_SPEC=broker-query.spec.mjs OCD_DEMO_OUTCOME="$tmp/dw74.txt" OCD_DEMO_PROXY_URL="$base" DEMO_GATE_PASSWORD="$gate_password" ./node_modules/.bin/playwright test -c playwright.config.mjs >"$tmp/browser.out" 2>&1 </dev/null) && [ -s "$tmp/dw74.txt" ]; then
    pass "the broker-query spec ran"
    head -n 1 "$tmp/dw74.txt"
  else
    fail "the broker-query spec failed: $(grep -vi "$gate_password" "$tmp/browser.out" | tail -n 12 | tr '\n' ' ' | cut -c1-800)"
  fi
fi

# --- no secret in any output ---

outputs=$(ls "$tmp"/*.out "$tmp"/*.err "$tmp"/bits.txt 2>/dev/null)
# shellcheck disable=SC2086
if no_secret $outputs; then pass "no output holds the gate password, the gate cookie, the shared password or the shipped value"; else fail "an output holds a secret"; fi

# --- teardown ---

shipped=""
overlay_teardown

[ "$fails" -eq 0 ]
