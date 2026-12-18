#!/usr/bin/env bash
# Tier 1, no daemon (Story 18.11, the run's part: DW-82 and DW-95). Pins:
#   - DW-82: demo/tests/all.sh is executable and says it is the recorded local run; `all.sh --list` prints exactly the parts that the usage
#     line of each demo/tests/*.test.sh lists (a file with no usage line is the one part `all`); demo/tests/expected-totals.txt holds one
#     line `<file> <part> <pass count>` for each of those parts and for no other, each count a whole number of 1 or more; and, on a scratch
#     copy with stand-in test files, all.sh agrees with a part that prints its expected PASS lines, refuses a part whose count differs, a
#     part that prints a FAIL line, a part that exits 1, a part with no line in the totals file and a file that is not a test, and ends
#     with a TOTAL line whose exit status is 0 only when every part agrees;
#   - DW-95: the host check sends the status call and the sign-out as raw requests on the standard input of nc, in the proxy's container,
#     and no wget call of it carries a header (the token is on no command line); the sign-in and sign-in.json calls stay on wget.
#   - the addendum's section for this story: rows E-258 to E-263 follow E-257 once each and in order, the DW-82 row holds each line of
#     expected-totals.txt, and the open item of section 3 about the viewer's query names the row that settles it.
# Needs bash and python3. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-burndown-run.XXXXXX") || exit 1
trap 'rm -rf "$scratch"' EXIT

all=demo/tests/all.sh
totals=demo/tests/expected-totals.txt

# --- DW-82: the parts ---

if [ -x "$all" ] && head -n 1 "$all" | grep -qx '#!/usr/bin/env bash' && sed -n 2p "$all" | grep -qF 'recorded local run' && grep -qF 'release procedure' "$all"; then pass "DW-82: demo/tests/all.sh is executable and names itself the recorded local run the release procedure names"; else fail "DW-82: all.sh's mode or header"; fi
want=$(for f in demo/tests/*.test.sh; do
  name=$(basename "$f")
  usage=$(sed -n 's/^ *echo "usage: bash demo\/tests\/[A-Za-z0-9.-]* \(.*\)" >&2$/\1/p' "$f" | head -n 1)
  if [ -z "$usage" ]; then echo "$name all"; else printf '%s\n' "$usage" | tr '|' '\n' | sed "s/^/$name /"; fi
done)
listed=$(bash "$all" --list)
if [ -n "$want" ] && [ "$listed" = "$want" ]; then pass "DW-82: all.sh --list prints the $(printf '%s\n' "$listed" | grep -c .) parts that the usage lines of the test files list"; else fail "DW-82: all.sh --list differs from the usage lines"; fi
have=$(awk '{ print $1, $2 }' "$totals")
if [ "$(printf '%s\n' "$have" | sort)" = "$(printf '%s\n' "$want" | sort)" ] && [ "$(printf '%s\n' "$have" | sort | uniq -d | grep -c .)" = 0 ]; then pass "DW-82: expected-totals.txt names each part once and no other"; else fail "DW-82: expected-totals.txt and the parts differ: $(printf '%s\n%s\n' "$have" "$want" | sort | uniq -u | head -n 4 | tr '\n' '|')"; fi
if ! awk 'NF != 3 || $3 !~ /^[0-9]+$/ || $3 < 1 { bad = 1 } END { exit bad }' "$totals"; then fail "DW-82: a line of expected-totals.txt is not '<file> <part> <count of 1 or more>'"; else pass "DW-82: every line of expected-totals.txt is '<file> <part> <count of 1 or more>'"; fi

# --- DW-82: the checks of all.sh, on a scratch copy with stand-in test files ---

mk() { # mk <dir> <expected count>: a copy of all.sh with one stand-in file, proxy.test.sh, whose one part prints three PASS lines
  mkdir -p "$1"
  cp "$all" "$1/all.sh"
  printf 'echo PASS a\necho PASS b\necho PASS c\n' > "$1/proxy.test.sh"
  printf 'proxy.test.sh all %s\n' "$2" > "$1/expected-totals.txt"
}
run() { out=$(TMPDIR="$scratch" bash "$1/all.sh" "${@:2}" 2>&1 </dev/null); rc=$?; }

mk "$scratch/ok" 3
run "$scratch/ok"
if [ "$rc" = 0 ] && printf '%s\n' "$out" | grep -qx 'PASS proxy.test.sh all 3' && printf '%s\n' "$out" | grep -qx 'TOTAL parts=1 passed=3 failed=0'; then pass "DW-82: a part with its expected count passes, and the TOTAL line says so"; else fail "DW-82: an agreeing part: rc $rc: $out"; fi
mk "$scratch/count" 4
run "$scratch/count"
if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -q '^FAIL proxy.test.sh all .*3 PASS (expected 4)' && printf '%s\n' "$out" | grep -qx 'TOTAL parts=1 passed=0 failed=1'; then pass "DW-82: a part whose PASS count differs from the totals file fails"; else fail "DW-82: a differing count: rc $rc: $out"; fi
mk "$scratch/failline" 3
printf 'echo FAIL d\n' >> "$scratch/failline/proxy.test.sh"
run "$scratch/failline"
if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -q '^FAIL proxy.test.sh all .*1 FAIL'; then pass "DW-82: a part that prints a FAIL line fails, whatever its PASS count"; else fail "DW-82: a FAIL line: rc $rc: $out"; fi
mk "$scratch/exit" 3
printf 'exit 1\n' >> "$scratch/exit/proxy.test.sh"
run "$scratch/exit"
if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -q '^FAIL proxy.test.sh all exit 1'; then pass "DW-82: a part that exits 1 fails, whatever it printed"; else fail "DW-82: an exit status: rc $rc: $out"; fi
mk "$scratch/none" 3
: > "$scratch/none/expected-totals.txt"
run "$scratch/none"
if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -qx 'FAIL proxy.test.sh all no line in expected-totals.txt'; then pass "DW-82: a part with no line in expected-totals.txt fails, and its test is not run"; else fail "DW-82: a missing line: rc $rc: $out"; fi
mk "$scratch/extra" 3
printf 'stack.test.sh all 5\n' >> "$scratch/extra/expected-totals.txt"
run "$scratch/extra"
if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -qx 'FAIL stack.test.sh all is in expected-totals.txt and is not a part'; then pass "DW-82: a line of expected-totals.txt that names no part fails the run"; else fail "DW-82: an extra line: rc $rc: $out"; fi
run "$scratch/ok" nothing.test.sh all
if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -q '^FAIL nothing.test.sh all '; then pass "DW-82: a file that is not a test fails"; else fail "DW-82: an unknown file: rc $rc: $out"; fi
run "$scratch/ok" proxy.test.sh all
if [ "$rc" = 0 ] && printf '%s\n' "$out" | grep -qx 'TOTAL parts=1 passed=3 failed=0'; then pass "DW-82: all.sh <file> <part> runs and checks that one part"; else fail "DW-82: one part: rc $rc: $out"; fi

# --- DW-95: the token is on no command line ---

hc=demo/host-check.sh
hc_code=$(grep -vE '^[[:space:]]*#' "$hc")
if [ "$(printf '%s\n' "$hc_code" | grep -c "exec nc -w 20 iris 52773")" = 2 ] && printf '%s\n' "$hc_code" | grep -q "^  raw=\$(printf 'GET /ocudocket/api/v1/status HTTP/1.0" && printf '%s\n' "$hc_code" | grep -q "^  printf 'POST /ocudocket/api/logout HTTP/1.0"; then pass "DW-95: the status call and the sign-out are raw requests that printf writes to nc, in the proxy's container"; else fail "DW-95: the status call or the sign-out is not sent over nc"; fi
if [ "$(printf '%s\n' "$hc_code" | grep -c 'exec wget')" = 2 ] && ! printf '%s\n' "$hc_code" | grep 'exec wget' | grep -qE -- '--header "Authorization|Bearer|\$t\b|\$token'; then pass "DW-95: the two wget calls that remain (sign-in.json and the sign-in) carry no token and no Authorization header"; else fail "DW-95: a wget call carries a token"; fi
if ! printf '%s\n' "$hc_code" | grep -qE '(docker|dc) exec[^|]*(Bearer|\$token|\$t[^a-z])' && ! printf '%s\n' "$hc_code" | grep -qE "read -r t"; then pass "DW-95: no docker exec line of the host check holds the token or reads it into a shell variable of the container"; else fail "DW-95: a docker exec line holds the token"; fi

# --- the addendum ---

addendum=_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md
if grep -qE '^### Epic 18 burn-down \(Story 18\.11, 2026-12-[0-9]{2}\)$' "$addendum"; then pass "the addendum has the section for Story 18.11"; else fail "the addendum lacks the section for Story 18.11"; fi
ids=$(grep -E '^\| E-[0-9]+ \| ' "$addendum" | sed 's/ |.*//; s/^| //' | tr '\n' ' ')
# A later epic's rows (E-264 and up) follow E-263, so E-263 need not end the table (Epic 32 integrate forward: E-321 follows E-263).
after=${ids##*E-257 }
if [ "${ids#*E-256 E-257 E-258 E-259 E-260 E-261 E-262 E-263 }" != "$ids" ] && [ "${after#E-258 E-259 E-260 E-261 E-262 E-263 }" != "$after" ] && [ "$(printf '%s' "$ids" | tr ' ' '\n' | grep -cE '^E-2(5[89]|6[0-3])$')" = 6 ]; then pass "the rows E-258 to E-263 follow E-257, once each and in order"; else fail "the rows of the addendum are: $ids"; fi
row=$(grep -E '^\| E-262 \| ' "$addendum")
missing=""
while read -r f p n; do
  printf '%s\n' "$row" | grep -qF "$f $p $n" || missing="$missing $f/$p"
done < "$totals"
if [ -z "$missing" ] && printf '%s\n' "$row" | grep -qF 'bash demo/tests/all.sh'; then pass "DW-82: the row E-262 names the command and holds every line of expected-totals.txt"; else fail "DW-82: the row E-262 lacks:$missing"; fi
if grep -F 'DW-74' "$addendum" | grep -F 'Whether the dashboard viewer runs a query' | grep -qF 'E-261'; then pass "section 3's open item about the viewer's query names E-261"; else fail "section 3's DW-74 item does not name E-261"; fi
if grep -E '^\| E-(25[89]|26[0-3]) \| ' "$addendum" | grep -qiE 'blocked|weak|vulnerab|exploit|attack'; then fail "a row of Story 18.11 holds a word the project keeps out of public text"; else pass "no row of Story 18.11 holds blocked, weak, vulnerab, exploit or attack"; fi

[ "$fails" -eq 0 ]
