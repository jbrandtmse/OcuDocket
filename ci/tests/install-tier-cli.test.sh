#!/usr/bin/env bash
# Tier 1, hermetic: the command line of ci/install-tier.sh, with no Docker. The script is copied into a temporary ci/ folder next to
# stub case files (ci/install-tier/<case>.sh) that print `CASE <name> down=<down> ipm=<ipm_cases> stops=<stops_cases>` and exit with
# OCD_STUB_RC (0 unless a row sets it), and it runs against a fixture tree that holds only README.md. Pins that:
#   - each case flag (none, --no-bash, --stack, --rules, --adapter, --marker, --changes, --screen, --offline, --on-time, --dashboards, --demo, --bi, --tableau, --repeat, --second, --stops, --ipm, --rehearsal), with and
#     without --down, runs its own case file (default.sh when no case flag is given), and a case's exit code is the script's;
#   - --rehearsal names the word docker when none is given and keeps docker or ipm, and --rehearsal runs rehearsal.sh with that word
#     (the stub prints `CASE rehearsal down=<down> word=<word>`); a docker or ipm word with no --rehearsal is refused; --ipm names all nine IPM cases and --stops both stops cases when none is named, a named case list keeps its order and drops
#     a repeat, and the case words are read as cases only after their own flag;
#   - every bad command line (no --tree, a --tree with no value, two case flags, --ipm after-install, --stops clean, a case word
#     with no flag, an unknown flag, a folder that is not there, a folder with no README.md) exits 2 with its own stderr text and
#     sources no case file;
#   - the real ci/install-tier/ holds exactly the twenty-one case files, lib.sh and license.sh (and tableau-reader.java, the Tableau case's Java client), and the first line of each case file that is not a
#     comment is the line that sources lib.sh;
#   - DW-596: the notes file that ci/install-tier.sh exports as OCD_STACK_NOTES: when a case's stack wrote the first attempt's evidence
#     there (from ci/stack.sh, a child process), lib.sh's cleanup prints it under `FAIL install: a stack's install passed only on its
#     second attempt` and exits 1; an empty file changes nothing; every case that sets an EXIT trap of its own calls cleanup last;
#   - DW-588: settings.sh installs a second stack with steps 1, 2a and soft-goods and runs soft-goods.spec.ts on it after the settings
#     journey, printing soft_goods_seconds=; DW-469: the held check of ipm.sh waits for the job process (State and routine) and holds no
#     fixed Hang;
#   - DW-732: log.sh's removal check of the decision log stack, run with a stub ci/stack.sh (its ls lists what the run sets, its up
#     records the call and exits 1): with no project and no folder left it prints PASS `the decision log stack is removed` and starts the
#     full-plan stack once; with a project or the folder left it prints FAIL `the decision log stack is still there (N projects)` and
#     starts no second stack;
#   - tree_env of lib.sh (DW-165), sourced with stub values: two folders of one name get two compose projects (readme-<folder>-<checksum>,
#     never ocd-) and two ports in 25000-25999; a second call on one folder changes nothing and prints the same line; the lines a
#     .env already holds are kept, with a newline added after a last line that has none; a port held by a listener is skipped, and
#     with no free port the exit is 2 with a plain line; --no-port writes the project line and the weather pin only and prints `port default`; the weather pin (OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid) is added once, and a weather line already there is kept; a folder name
#     of capitals and punctuation gives a name of [a-z0-9-].
# Needs bash and python3 (a listener).
set -u
# A notes file of a caller (ci/tier.sh or ci/install-tier.sh) is not this test's: ci/install-tier.sh must set and export its own.
unset OCD_STACK_NOTES

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-tier-cli.XXXXXX") || exit 1
listener_pid=""
cleanup() {
  if [ -n "$listener_pid" ]; then
    kill "$listener_pid" 2>/dev/null
    wait "$listener_pid" 2>/dev/null
  fi
  rm -rf "$tmp"
}
trap cleanup EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cases="default no-bash stack rules adapter marker changes screen offline on-time dashboards settings demo bi tableau repeat decisions log second stops ipm rehearsal"
work=$tmp/work
tree=$tmp/tree
mkdir -p "$work/ci/install-tier" "$tree" "$tmp/scratch" "$tmp/nodoc"
cp "$root/ci/install-tier.sh" "$work/ci/install-tier.sh"
printf '# fixture\n' > "$tree/README.md"
for name in $cases; do
  printf 'printf "CASE %%s down=%%s ipm=%%s stops=%%s\\n" %s "$down" "$ipm_cases" "$stops_cases"\nexit "${OCD_STUB_RC:-0}"\n' "$name" > "$work/ci/install-tier/$name.sh"
done
# The rehearsal case is told its word: its stub prints it.
printf 'printf "CASE rehearsal down=%%s word=%%s\\n" "$down" "$rehearsal_case"\nexit "${OCD_STUB_RC:-0}"\n' > "$work/ci/install-tier/rehearsal.sh"

usage="usage: ci/install-tier.sh --tree <dir> [--down] [--no-bash | --stack | --rules | --adapter | --marker | --changes | --screen | --offline | --on-time | --dashboards | --settings | --demo | --bi | --tableau | --repeat | --decisions | --log | --second | --stops [figures|after-install ...] | --ipm [clean|hash|unreachable|manifest|loaded|other|unchecked|nobom|figures ...] | --rehearsal [docker|ipm]]"
all_ipm=" clean hash unreachable manifest loaded other unchecked nobom figures"
all_stops=" figures after-install"

# line <case> <down> [ipm cases [stops cases]]: the line a stub prints. A list that the command line does not name is its default.
line() { printf 'CASE %s down=%s ipm=%s stops=%s' "$1" "$2" "${3-$all_ipm}" "${4-$all_stops}"; }

# rline <down> <word>: the line the rehearsal stub prints.
rline() { printf 'CASE rehearsal down=%s word=%s' "$1" "$2"; }

# run <args...>: sets out, err and rc.
run() {
  out=$(cd "$work" && TMPDIR="$tmp/scratch" bash ci/install-tier.sh "$@" 2> "$tmp/err")
  rc=$?
  err=$(cat "$tmp/err")
}

# ok <name> <expected stdout> <args...>: exit 0, the expected line, and nothing on stderr.
ok() {
  local name=$1 want=$2
  shift 2
  run "$@"
  if [ "$rc" -eq 0 ] && [ "$out" = "$want" ] && [ -z "$err" ]; then pass "$name"; else fail "$name: rc $rc, out '$out', err '$err'; wanted '$want'"; fi
}

# refused <name> <expected stderr> <args...>: exit 2, that stderr text, and no case file sourced.
refused() {
  local name=$1 want=$2
  shift 2
  run "$@"
  if [ "$rc" -eq 2 ] && [ "$err" = "$want" ] && [ -z "$out" ]; then pass "$name"; else fail "$name: rc $rc, out '$out', err '$err'; wanted exit 2 with '$want'"; fi
}

for down in 0 1; do
  flag=""
  if [ "$down" -eq 1 ]; then flag=--down; fi
  ok "no case flag runs default.sh, down=$down" "$(line default $down)" --tree "$tree" $flag
  ok "--no-bash runs no-bash.sh, down=$down" "$(line no-bash $down)" --tree "$tree" $flag --no-bash
  ok "--stack runs stack.sh, down=$down" "$(line stack $down)" --tree "$tree" $flag --stack
  ok "--rules runs rules.sh, down=$down" "$(line rules $down)" --tree "$tree" $flag --rules
  ok "--adapter runs adapter.sh, down=$down" "$(line adapter $down)" --tree "$tree" $flag --adapter
  ok "--marker runs marker.sh, down=$down" "$(line marker $down)" --tree "$tree" $flag --marker
  ok "--changes runs changes.sh, down=$down" "$(line changes $down)" --tree "$tree" $flag --changes
  ok "--screen runs screen.sh, down=$down" "$(line screen $down)" --tree "$tree" $flag --screen
  ok "--offline runs offline.sh, down=$down" "$(line offline $down)" --tree "$tree" $flag --offline
  ok "--on-time runs on-time.sh, down=$down" "$(line on-time $down)" --tree "$tree" $flag --on-time
  ok "--dashboards runs dashboards.sh, down=$down" "$(line dashboards $down)" --tree "$tree" $flag --dashboards
  ok "--settings runs settings.sh, down=$down" "$(line settings $down)" --tree "$tree" $flag --settings
  ok "--demo runs demo.sh, down=$down" "$(line demo $down)" --tree "$tree" $flag --demo
  ok "--bi runs bi.sh, down=$down" "$(line bi $down)" --tree "$tree" $flag --bi
  ok "--tableau runs tableau.sh, down=$down" "$(line tableau $down)" --tree "$tree" $flag --tableau
  ok "--repeat runs repeat.sh, down=$down" "$(line repeat $down)" --tree "$tree" $flag --repeat
  ok "--decisions runs decisions.sh, down=$down" "$(line decisions $down)" --tree "$tree" $flag --decisions
  ok "--log runs log.sh, down=$down" "$(line log $down)" --tree "$tree" $flag --log
  ok "--second runs second.sh, down=$down" "$(line second $down)" --tree "$tree" $flag --second
  ok "--stops runs stops.sh with both cases, down=$down" "$(line stops $down)" --tree "$tree" $flag --stops
  ok "--ipm runs ipm.sh with all nine cases, down=$down" "$(line ipm $down)" --tree "$tree" $flag --ipm
  ok "--rehearsal runs rehearsal.sh with the word docker, down=$down" "$(rline $down docker)" --tree "$tree" $flag --rehearsal
  ok "--rehearsal docker runs rehearsal.sh with the word docker, down=$down" "$(rline $down docker)" --tree "$tree" $flag --rehearsal docker
  ok "--rehearsal ipm runs rehearsal.sh with the word ipm, down=$down" "$(rline $down ipm)" --tree "$tree" $flag --rehearsal ipm
done
ok "--rehearsal ipm --down" "$(rline 1 ipm)" --tree "$tree" --rehearsal ipm --down
ok "--rehearsal --down: the flag after the case flag" "$(rline 1 docker)" --tree "$tree" --rehearsal --down
ok "--rehearsal docker --down" "$(rline 1 docker)" --tree "$tree" --rehearsal docker --down
ok "--down may come before --tree" "$(line default 1)" --down --tree "$tree"
ok "--stops after-install keeps that case only" "$(line stops 0 "$all_ipm" " after-install")" --tree "$tree" --stops after-install
ok "--stops figures after-install keeps the order given" "$(line stops 0 "$all_ipm" " figures after-install")" --tree "$tree" --stops figures after-install
ok "--stops after-install figures keeps the order given" "$(line stops 0 "$all_ipm" " after-install figures")" --tree "$tree" --stops after-install figures
ok "--stops figures figures drops the repeat" "$(line stops 0 "$all_ipm" " figures")" --tree "$tree" --stops figures figures
ok "--ipm hash clean keeps the order given" "$(line ipm 0 " hash clean")" --tree "$tree" --ipm hash clean
ok "--ipm figures names the IPM case, not the stops case" "$(line ipm 0 " figures")" --tree "$tree" --ipm figures
ok "--ipm clean clean drops the repeat" "$(line ipm 0 " clean")" --tree "$tree" --ipm clean clean
ok "--ipm clean --down" "$(line ipm 1 " clean")" --tree "$tree" --ipm clean --down
ok "--ipm unchecked nobom --down" "$(line ipm 1 " unchecked nobom")" --tree "$tree" --ipm unchecked nobom --down
for case_flag in "" --marker; do
  out=$(cd "$work" && OCD_STUB_RC=3 TMPDIR="$tmp/scratch" bash ci/install-tier.sh --tree "$tree" $case_flag 2> "$tmp/err")
  rc=$?
  if [ "$rc" -eq 3 ] && [ -n "$out" ]; then pass "a case that exits 3 makes the script exit 3 (${case_flag:-no case flag})"; else fail "a case that exits 3 (${case_flag:-no case flag}): rc $rc, out '$out'"; fi
done

# DW-596: lib.sh's cleanup prints the notes that ci/stack.sh wrote (a stack that passed only on its second install attempt), fails with
# the evidence and exits 1 although the case itself exits 0; an empty notes file changes nothing. The stub case here sources the real
# lib.sh (which sources license.sh) and runs a fake ci/stack.sh, a child process as the real one is, that writes the file
# OCD_STACK_NOTES names: the note reaches it only when ci/install-tier.sh exports the variable.
work2=$tmp/work2
mkdir -p "$work2/ci/install-tier"
cp "$root/ci/install-tier.sh" "$work2/ci/install-tier.sh"
cp "$root/ci/install-tier/lib.sh" "$root/ci/install-tier/license.sh" "$work2/ci/install-tier/"
cat > "$work2/ci/stack.sh" <<'EOS'
#!/usr/bin/env bash
if [ "$1" = up ] && [ -n "${OCD_STUB_NOTE:-}" ]; then printf 'install.sh exited 1 after 9 s\nContainer: state exited, health none\n' >> "${OCD_STACK_NOTES:-}"; fi
EOS
cat > "$work2/ci/install-tier/default.sh" <<'EOS'
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
echo "case ran, notes file $([ -f "$OCD_STACK_NOTES" ] && echo present)"
if declare -F lu_active lu_baseline lu_control lu_rise lu_settle lu_verdict portal_sign_in >/dev/null 2>&1; then echo "license helpers sourced"; fi
bash "$stack" up --name stub > /dev/null 2>&1
pass "the case itself"
exit 0
EOS
out=$(cd "$work2" && OCD_STUB_NOTE=1 TMPDIR="$tmp/scratch" bash ci/install-tier.sh --tree "$tree" 2> "$tmp/err")
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL install: a stack's install passed only on its second attempt" && printf '%s\n' "$out" | grep -qx 'install.sh exited 1 after 9 s' \
  && printf '%s\n' "$out" | grep -qx 'Container: state exited, health none' && printf '%s\n' "$out" | grep -qx 'PASS the case itself'; then
  pass "a case whose stack passed only on its second attempt: cleanup prints the notes under the FAIL line and the run exits 1"
else
  fail "notes through lib.sh cleanup: rc $rc, out '$out'"
fi
out=$(cd "$work2" && TMPDIR="$tmp/scratch" bash ci/install-tier.sh --tree "$tree" 2> "$tmp/err")
rc=$?
if [ "$rc" -eq 0 ] && ! printf '%s\n' "$out" | grep -q '^FAIL' && printf '%s\n' "$out" | grep -qx 'case ran, notes file present'; then
  pass "an empty notes file changes nothing: the run exits 0 with no FAIL line"
else
  fail "empty notes through lib.sh cleanup: rc $rc, out '$out'"
fi
# DW-388: no case file changed when the license helpers moved, so lib.sh itself must source license.sh: a case that sources only lib.sh
# finds the lu_* and portal_* functions the screen, dashboards, demo and default cases call.
if printf '%s\n' "$out" | grep -qx 'license helpers sourced'; then
  pass "a case that sources lib.sh finds the license helpers (lib.sh sources license.sh)"
else
  fail "the license helpers are not defined after a case sources lib.sh: out '$out'"
fi

refused "no --tree" "$usage"
refused "no --tree, with a case flag" "$usage" --stack
refused "--tree with no value" "$usage" --tree
refused "two case flags" "$usage" --tree "$tree" --stack --rules
refused "--no-bash with --demo" "$usage" --tree "$tree" --no-bash --demo
refused "--offline with --screen" "$usage" --tree "$tree" --offline --screen
refused "--offline with a case word" "$usage" --tree "$tree" --offline clean
refused "--bi with --stack" "$usage" --tree "$tree" --bi --stack
refused "--on-time with --screen" "$usage" --tree "$tree" --on-time --screen
refused "--dashboards with --on-time" "$usage" --tree "$tree" --dashboards --on-time
refused "--settings with --dashboards" "$usage" --tree "$tree" --settings --dashboards
refused "--settings with a case word" "$usage" --tree "$tree" --settings clean
refused "--repeat with --bi" "$usage" --tree "$tree" --repeat --bi
refused "--tableau with --bi" "$usage" --tree "$tree" --tableau --bi
refused "--tableau with a case word" "$usage" --tree "$tree" --tableau clean
refused "--repeat with --stops" "$usage" --tree "$tree" --repeat --stops
refused "--decisions with --repeat" "$usage" --tree "$tree" --decisions --repeat
refused "--decisions with --stops" "$usage" --tree "$tree" --decisions --stops
refused "--decisions with a case word" "$usage" --tree "$tree" --decisions clean
refused "--log with --decisions" "$usage" --tree "$tree" --log --decisions
refused "--log with --stops" "$usage" --tree "$tree" --log --stops
refused "--log with a case word" "$usage" --tree "$tree" --log clean
refused "--stops with --ipm" "$usage" --tree "$tree" --stops --ipm
refused "--ipm after-install" "$usage" --tree "$tree" --ipm after-install
refused "--stops clean" "$usage" --tree "$tree" --stops clean
refused "a case word with no flag" "$usage" --tree "$tree" clean
refused "figures with no flag" "$usage" --tree "$tree" figures
refused "--ipm and --stops together, each with a case" "$usage" --tree "$tree" --ipm --stops after-install clean
refused "a rehearsal word docker with no flag" "$usage" --tree "$tree" docker
refused "a rehearsal word ipm with no flag" "$usage" --tree "$tree" ipm
refused "--rehearsal with two words" "$usage" --tree "$tree" --rehearsal docker ipm
refused "--rehearsal with an --ipm case word" "$usage" --tree "$tree" --rehearsal clean
refused "--rehearsal with --ipm" "$usage" --tree "$tree" --rehearsal --ipm
refused "--rehearsal with --stops" "$usage" --tree "$tree" --rehearsal ipm --stops
refused "--ipm with the rehearsal word docker" "$usage" --tree "$tree" --ipm docker
refused "--stops with the rehearsal word ipm" "$usage" --tree "$tree" --stops ipm
refused "an unknown flag" "$usage" --tree "$tree" --bogus
refused "a stray word" "$usage" --tree "$tree" bogus
refused "a folder that is not there" "install-tier: no such folder: " --tree "$tmp/absent"
nodoc=$(cd "$tmp/nodoc" && pwd)
refused "a folder with no README.md" "install-tier: $nodoc has no README.md" --tree "$tmp/nodoc"

# The real folder.
dir=$root/ci/install-tier
want=$(printf '%s\n' $cases lib license | LC_ALL=C sort | sed 's/$/.sh/' | tr '\n' ' ')
have=$(cd "$dir" 2>/dev/null && LC_ALL=C ls | grep -v -x 'tableau-reader.java' | tr '\n' ' ')
if [ "$have" = "$want" ]; then pass "ci/install-tier/ holds exactly the twenty-one case files, lib.sh and license.sh (and the Tableau case's Java client)"; else fail "ci/install-tier/ holds '$have', not '$want'"; fi
if [ -f "$dir/tableau-reader.java" ]; then pass "ci/install-tier/ holds tableau-reader.java, the Java client of the Tableau case"; else fail "ci/install-tier/tableau-reader.java is missing"; fi
source_line='. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"'
for name in $cases; do
  first=$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$dir/$name.sh" 2>/dev/null | head -n 1)
  if [ "$first" = "$source_line" ]; then pass "$name.sh: its first line that is not a comment sources lib.sh"; else fail "$name.sh: its first line that is not a comment is '$first'"; fi
done
# DW-596: lib.sh's cleanup prints the notes and fails the run, so a case that sets an EXIT trap of its own must still call cleanup last.
bad_traps=""
for name in $cases; do
  if grep -E "^[[:space:]]*trap .* EXIT[[:space:]]*$" "$dir/$name.sh" 2>/dev/null | grep -qvE "; cleanup' EXIT[[:space:]]*$"; then bad_traps="$bad_traps $name.sh"; fi
done
if [ -z "$bad_traps" ]; then pass "every case that sets an EXIT trap of its own still calls lib.sh's cleanup last"; else fail "an EXIT trap that does not call lib.sh's cleanup last:$bad_traps"; fi

# The --settings case runs the two settings specs on the one fresh install, the shippable stock spec first (it needs the install's
# 21 days) and the journey after it (it ends at 21 days), each passing only on exit 0 with no skipped test.
settings_case=$dir/settings.sh
shippable_at=$(grep -n 'settings_spec browser/shippable-stock\.spec\.ts' "$settings_case" 2>/dev/null | head -n 1 | cut -d: -f1)
journey_at=$(grep -n 'settings_spec browser/settings\.spec\.ts' "$settings_case" 2>/dev/null | head -n 1 | cut -d: -f1)
if [ -n "$shippable_at" ] && [ -n "$journey_at" ] && [ "$shippable_at" -lt "$journey_at" ]; then pass "settings.sh runs shippable-stock.spec.ts and then settings.spec.ts on its one install"; else fail "settings.sh runs the shippable stock spec at line '$shippable_at' and the journey at line '$journey_at'"; fi
if grep -q "OCUDOCKET_STEPS=1 2a" "$settings_case" && grep -q 'skipped' "$settings_case" && grep -q 'spec_rc" -eq 0' "$settings_case"; then pass "settings.sh installs with steps 1 and 2a and passes a spec only on exit 0 with no skipped test"; else fail "settings.sh does not install with steps 1 and 2a or does not hold its spec's pass rule"; fi
# Epic 19's local specs follow the settings journey on that install, in this order: the guide route from a fresh list and from a used
# list (each passes only with its duration line printed), the Part 1 spec, the nothing-open spec, the route across a reset, what a
# reset leaves in the product and, last because it cuts the network, the cut-network spec; each gets the stack's reset folder.
prev=${journey_at:-0}
epic19_ok=1
for spec in guide-route-clean guide-route-used guide-part1 guide-part1-nothing-open guide-route-reset guide-route-restore guide-route-cut; do
  at=$(grep -n "settings_spec browser/$spec\\.spec\\.ts" "$settings_case" 2>/dev/null | head -n 1 | cut -d: -f1)
  if [ -z "$at" ] || [ "$at" -le "$prev" ]; then epic19_ok=0; fail "settings.sh runs $spec.spec.ts at line '$at', not after line '$prev'"; else prev=$at; fi
done
if [ "$epic19_ok" = 1 ]; then pass "settings.sh runs guide-route-clean, guide-route-used, guide-part1, guide-part1-nothing-open, guide-route-reset, guide-route-restore and guide-route-cut, in that order, after settings.spec.ts"; fi
# The demo route spec runs on a second stack, after the first one's removal check: started with the demo setting and steps 1 and 2a on,
# with OCD_SCREEN_DEMO=1 on its spec line, as the shared account whose password is masked by a literal replace.
removed_at=$(grep -n 'pass "the stack is removed"' "$settings_case" 2>/dev/null | head -n 1 | cut -d: -f1)
demo_at=$(grep -n 'OCD_SCREEN_DEMO=1 settings_spec browser/guide-route-demo\.spec\.ts' "$settings_case" 2>/dev/null | head -n 1 | cut -d: -f1)
if [ -n "$removed_at" ] && [ -n "$demo_at" ] && [ "$demo_at" -gt "$removed_at" ]; then pass "settings.sh runs guide-route-demo.spec.ts with OCD_SCREEN_DEMO=1 after the first stack's removal check"; else fail "settings.sh runs the demo spec at line '$demo_at', not after the removal check at line '$removed_at'"; fi
if grep -q -e '--env OCUDOCKET_DEMO=1 --env '"'"'OCUDOCKET_STEPS=1 2a'"'" "$settings_case"; then pass "settings.sh starts the demo stack with the demo setting and steps 1 and 2a"; else fail "settings.sh does not start the demo stack with --env OCUDOCKET_DEMO=1 --env 'OCUDOCKET_STEPS=1 2a'"; fi
# The cut-network spec is the last one on the first stack, which goes down right after it; the demo stack is in the exit trap's list,
# goes down after its spec, and its removal is checked.
cut_next=$(grep -A1 'settings_spec browser/guide-route-cut\.spec\.ts' "$settings_case" 2>/dev/null | sed -n 2p)
if printf '%s\n' "$cut_next" | grep -q 'bash "\$stack" down --name "\$name"'; then pass "settings.sh takes the first stack down right after guide-route-cut.spec.ts"; else fail "settings.sh runs '$cut_next' after guide-route-cut.spec.ts, not the first stack's down"; fi
demo_down_at=$(grep -n 'bash "\$stack" down --name "\$demo_name"' "$settings_case" 2>/dev/null | head -n 1 | cut -d: -f1)
demo_removed_at=$(grep -n 'pass "the demo stack is removed"' "$settings_case" 2>/dev/null | head -n 1 | cut -d: -f1)
if grep -q 'settings_names="\$settings_names \$demo_name"' "$settings_case" && [ -n "$demo_at" ] && [ -n "$demo_down_at" ] && [ -n "$demo_removed_at" ] && [ "$demo_down_at" -gt "$demo_at" ] && [ "$demo_removed_at" -gt "$demo_down_at" ]; then pass "settings.sh puts the demo stack in the exit trap's list, takes it down after its spec and checks its removal"; else fail "settings.sh does not list the demo stack for the exit trap, or does not take it down (line '$demo_down_at') and check its removal (line '$demo_removed_at') after its spec (line '$demo_at')"; fi
if grep -q 'replace(p, "(password)")' "$settings_case" && ! grep -q 'sed "s/\$pw/' "$settings_case"; then pass "settings.sh masks the password with a literal replace"; else fail "settings.sh does not mask the password with a literal replace, or still masks it with sed"; fi
if grep -q 'OCD_SCREEN_RESET_DIR="\$sdir"' "$settings_case"; then pass "settings.sh passes the stack's reset folder to its specs"; else fail "settings.sh does not pass OCD_SCREEN_RESET_DIR=\$sdir to its specs"; fi
if grep -q 'settings_spec browser/guide-route-clean\.spec\.ts .* guide_route_clean_seconds$' "$settings_case" && grep -q 'settings_spec browser/guide-route-used\.spec\.ts .* guide_route_used_seconds$' "$settings_case" && grep -q '"\^\${duration}="' "$settings_case" && grep -q '\[ -z "\$duration" \] || \[ -n "\$line" \]' "$settings_case"; then pass "settings.sh requires each route spec's duration line"; else fail "settings.sh does not require guide_route_clean_seconds and guide_route_used_seconds from the route specs"; fi

# DW-732: the full-plan stack starts only when the decision log stack is gone (one stack at a time). log.sh's block from the log_cleanup
# before the full-plan stack to the fi that ends its removal check runs in a subshell with a stub ci/stack.sh: its ls lists the row a run
# sets, its up records the call and exits 1 (so no browser runs); log_cleanup and stack_field do nothing.
log_case=$dir/log.sh
log_from=$(grep -n '^    log_cleanup$' "$log_case" 2>/dev/null | head -n 1 | cut -d: -f1)
log_to=$(awk -v from="${log_from:-0}" 'from > 0 && NR > from && /^    fi$/ { print NR; exit }' "$log_case" 2>/dev/null)
sed -n "${log_from:-1},${log_to:-0}p" "$log_case" > "$tmp/log-block.sh" 2>/dev/null
cat > "$tmp/log-stack.sh" <<'STUB'
case $1 in
  ls) printf 'NAME STATUS CONFIG FILES\n'; [ -z "${STUB_LS:-}" ] || printf '%s\n' "$STUB_LS" ;;
  up) printf '%s\n' "$*" >> "$STUB_CALLS"; exit 1 ;;
esac
exit 0
STUB
mkdir -p "$tmp/log-folder"
# log_run <ls row> <folder>: runs the block with that row listed and the log stack's folder at <folder>; sets log_out and log_ups (the up calls).
log_run() {
  : > "$tmp/log-calls"
  log_out=$(export STUB_LS="$1" STUB_CALLS="$tmp/log-calls"
    stack=$tmp/log-stack.sh sname=log4242 sdir=$2 staged=1
    log_cleanup() { :; }; stack_field() { :; }; pass() { echo "PASS $1"; }; fail() { echo "FAIL $1"; }
    . "$tmp/log-block.sh" 2>&1)
  log_ups=$(cat "$tmp/log-calls")
}
log_run '' "$tmp/log-gone"
gone_out=$log_out gone_ups=$log_ups
log_run 'ocd-x-log4242 running(1) /x' "$tmp/log-gone"
left_out=$log_out left_ups=$log_ups
log_run '' "$tmp/log-folder"
dir_out=$log_out dir_ups=$log_ups
if [ -n "$log_from" ] && [ -n "$log_to" ] \
  && printf '%s\n' "$gone_out" | grep -qx 'PASS the decision log stack is removed' && [ "$(printf '%s\n' "$gone_ups" | grep -c '^up --name full')" = 1 ] \
  && printf '%s\n' "$left_out" | grep -qx 'FAIL the decision log stack is still there (1 projects)' && [ -z "$left_ups" ] \
  && printf '%s\n' "$dir_out" | grep -qx 'FAIL the decision log stack is still there (0 projects)' && [ -z "$dir_ups" ]; then
  pass "log.sh's removal check, run with a stub ci/stack.sh: with no project and no folder of the decision log stack left it passes and starts the full-plan stack once; with a project or the folder left it fails with the count and starts no second stack"
else
  fail "log.sh's removal check of the decision log stack did not hold (block $log_from-$log_to; none left: $(printf '%s' "$gone_out" | tr '\n' '|') up [$gone_ups]; a project left: $(printf '%s' "$left_out" | tr '\n' '|') up [$left_ups]; the folder left: $(printf '%s' "$dir_out" | tr '\n' '|') up [$dir_ups])"
fi

# The held check of --ipm clean (DW-469) waits for the job's own signal and holds no fixed window: the text of held.cos has no
# whole-second Hang (the 0.2 s poll of the wait is allowed), reads the job process's State and its routine, and prints seen=.
ipm_case=$dir/ipm.sh
held_text=$(awk '/cat > "\$scratch\/held.cos" <<.EOF./ { on = 1; next } on && $0 == "EOF" { exit } on { print }' "$ipm_case" 2>/dev/null)
if [ -n "$held_text" ] && ! printf '%s\n' "$held_text" | grep -qE 'Hang +[1-9]' && printf '%s\n' "$held_text" | grep -qF 'process.State' \
  && printf '%s\n' "$held_text" | grep -qF 'OcuDocket.Ops.Installer' && printf '%s\n' "$held_text" | grep -qF '"|seen=",seen' && printf '%s\n' "$held_text" | grep -qF 'ScheduleAfterInstall()' \
  && grep -qF 'seen=1$/' "$ipm_case"; then
  pass "ipm.sh: held.cos waits on the job process's State and routine (up to 60 s) and prints seen=, with no whole-second Hang hold"
else
  fail "ipm.sh: held.cos holds a fixed Hang or does not wait on the job process's State and routine: '$(printf '%s' "$held_text" | tr '\n' '|' | cut -c1-300)'"
fi

# DW-588: the same case then brings up a further fresh stack (after Epic 19's demo stack) with the step soft-goods on and runs web/browser/soft-goods.spec.ts on it,
# with the pass rule of the other specs, after the settings journey; it cannot share the first stack (the settings journey there expects
# five rows).
soft_at=$(grep -n 'settings_spec browser/soft-goods\.spec\.ts' "$settings_case" 2>/dev/null | head -n 1 | cut -d: -f1)
if grep -qF "OCUDOCKET_STEPS=1 2a soft-goods" "$settings_case" && [ -n "$soft_at" ] && [ -n "$journey_at" ] && [ "$journey_at" -lt "$soft_at" ] \
  && grep -qF 'soft_goods_seconds=' "$settings_case" && grep -q 'sg_name' "$settings_case" && grep -q 'settings_names="$settings_names $sg_name"' "$settings_case"; then
  pass "settings.sh installs a further stack with steps 1, 2a and soft-goods and runs soft-goods.spec.ts on it after the settings journey, printing soft_goods_seconds="
else
  fail "settings.sh: the soft goods stack or its spec after the journey (journey at '$journey_at', soft goods at '$soft_at') is missing"
fi

# --- tree_env (DW-165): lib.sh sourced in a subshell with stub values ---
# te <args...>: tree_env <args> in a subshell; sets te_out (stdout), te_err (stderr) and te_rc. stub_port_taken=1 makes every port look held.
te() {
  te_out=$(
    tree=$tmp/stubtree down=0 nobash=0 copy="" custom="" stack=true
    scratch=$(mktemp -d "$tmp/te.XXXXXX")
    . "$root/ci/install-tier/lib.sh"
    if [ "${stub_port_taken:-0}" = 1 ]; then port_taken() { return 0; }; fi
    tree_env "$@" 2>"$tmp/te.err"
  )
  te_rc=$?
  te_err=$(cat "$tmp/te.err")
}
# env_of <dir> <name>: the value lines of NAME in <dir>/.env.
env_of() { sed -n "s/^$2=//p" "$1/.env"; }

lane_a=$tmp/laneA/e7same
lane_b=$tmp/laneB/e7same
mkdir -p "$lane_a" "$lane_b"
OCD_TIER_PORT_START=0 te "$lane_a"
out_a=$te_out
rc_a=$te_rc
OCD_TIER_PORT_START=500 te "$lane_b"
out_b=$te_out
proj_a=$(env_of "$lane_a" COMPOSE_PROJECT_NAME)
proj_b=$(env_of "$lane_b" COMPOSE_PROJECT_NAME)
port_a=$(env_of "$lane_a" OCUDOCKET_WEB_PORT)
port_b=$(env_of "$lane_b" OCUDOCKET_WEB_PORT)
case $proj_a in readme-e7same-[0-9]*) shape_a=1 ;; *) shape_a=0 ;; esac
case $proj_b in readme-e7same-[0-9]*) shape_b=1 ;; *) shape_b=0 ;; esac
if [ "$rc_a" -eq 0 ] && [ "$shape_a" = 1 ] && [ "$shape_b" = 1 ] && [ -n "$proj_a" ] && [ "$proj_a" != "$proj_b" ] && [ "$out_a" = "tree e7same: compose project $proj_a, port $port_a" ]; then
  pass "tree_env: two trees in folders of the same name get two compose project names, readme-e7same-<checksum>, never ocd-, and a line that names them"
else
  fail "tree_env: projects '$proj_a' and '$proj_b', rc $rc_a, out '$out_a' / '$out_b'"
fi
if [ "$port_a" -ge 25000 ] 2>/dev/null && [ "$port_a" -le 25999 ] && [ "$port_b" -ge 25000 ] 2>/dev/null && [ "$port_b" -le 25999 ] && [ "$port_a" != "$port_b" ]; then
  pass "tree_env: from two different starts the two trees get two different ports in 25000-25999"
else
  fail "tree_env: ports '$port_a' and '$port_b'"
fi

# With no OCD_TIER_PORT_START the start is random: three fresh trees do not all get one port (by chance about 1 in a million).
unset OCD_TIER_PORT_START
r_ports=""
for k in 1 2 3; do
  mkdir -p "$tmp/rand$k/e7rand"
  te "$tmp/rand$k/e7rand"
  r_ports="$r_ports$(env_of "$tmp/rand$k/e7rand" OCUDOCKET_WEB_PORT) "
done
r_in=1
for p in $r_ports; do [ "$p" -ge 25000 ] 2>/dev/null && [ "$p" -le 25999 ] || r_in=0; done
if [ "$(printf '%s\n' $r_ports | wc -l | tr -d ' ')" = 3 ] && [ "$r_in" = 1 ] && [ "$(printf '%s\n' $r_ports | sort -u | wc -l | tr -d ' ')" -ge 2 ]; then
  pass "tree_env: with no OCD_TIER_PORT_START the start is random (three trees: ports$(printf ' %s' $r_ports))"
else
  fail "tree_env: three trees with a random start got the ports '$r_ports'"
fi

# A second call on the same folder.
before=$(cat "$lane_a/.env")
OCD_TIER_PORT_START=250 te "$lane_a"
if [ "$te_rc" -eq 0 ] && [ "$te_out" = "$out_a" ] && [ "$(cat "$lane_a/.env")" = "$before" ] && [ "$(grep -c '^COMPOSE_PROJECT_NAME=' "$lane_a/.env")" = 1 ] && [ "$(grep -c '^OCUDOCKET_WEB_PORT=' "$lane_a/.env")" = 1 ]; then
  pass "tree_env: a second call on one tree adds no line and prints the same project and port"
else
  fail "tree_env: the second call printed '$te_out' (first '$out_a'), .env '$(cat "$lane_a/.env")'"
fi

# The same folder gives the same project when its .env is written again, also when it is reached through a symlink (pwd -P).
ln -s "$tmp/laneA" "$tmp/laneA-link"
: > "$lane_a/.env"
te "$tmp/laneA-link/e7same" --no-port
if [ "$te_rc" -eq 0 ] && [ "$(env_of "$lane_a" COMPOSE_PROJECT_NAME)" = "$proj_a" ]; then
  pass "tree_env: the same folder, its .env emptied and reached through a symlink, gets the same project $proj_a"
else
  fail "tree_env: the same folder through a symlink got '$(env_of "$lane_a" COMPOSE_PROJECT_NAME)' (first '$proj_a')"
fi

# The lines a .env holds are kept, and a missing final newline is added first.
keep=$tmp/keep/e7keep
mkdir -p "$keep"
printf 'OCUDOCKET_USER=SuperUser\nOCUDOCKET_PASSWORD=x' > "$keep/.env"
te "$keep"
if [ "$te_rc" -eq 0 ] && [ "$(sed -n 1p "$keep/.env")" = OCUDOCKET_USER=SuperUser ] && [ "$(sed -n 2p "$keep/.env")" = OCUDOCKET_PASSWORD=x ] \
  && [ "$(sed -n 3p "$keep/.env")" = "COMPOSE_PROJECT_NAME=$(env_of "$keep" COMPOSE_PROJECT_NAME)" ] && [ "$(sed -n 4p "$keep/.env" | cut -c1-19)" = OCUDOCKET_WEB_PORT= ] && [ "$(sed -n 5p "$keep/.env")" = OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid ] && [ "$(wc -l < "$keep/.env" | tr -d ' ')" = 5 ]; then
  pass "tree_env: the lines of an existing .env are kept, the project, port and weather pin lines follow on lines of their own"
else
  fail "tree_env: the .env is '$(cat "$keep/.env")'"
fi

# A weather line already in .env is kept as it is and no pin is added; a second call adds none either.
wset=$tmp/wset/e7wset
mkdir -p "$wset"
printf 'OCUDOCKET_WEATHER_SOURCE=\n' > "$wset/.env"
te "$wset" --no-port
te "$wset" --no-port
if [ "$te_rc" -eq 0 ] && [ "$(grep -c '^OCUDOCKET_WEATHER_SOURCE=' "$wset/.env")" = 1 ] && [ -z "$(env_of "$wset" OCUDOCKET_WEATHER_SOURCE)" ]; then
  pass "tree_env: a weather line the .env holds (here empty) is kept and no pin line is added"
else
  fail "tree_env: the .env is '$(cat "$wset/.env")'"
fi
[ "$(grep -c '^OCUDOCKET_WEATHER_SOURCE=' "$keep/.env")" = 1 ] && pass "tree_env: the pin is one line" || fail "tree_env: the pin is not one line"

# A pinned port and a project name already in .env are kept as they are.
pinned=$tmp/pinned/e7pinned
mkdir -p "$pinned"
printf 'COMPOSE_PROJECT_NAME=readme-mine\nOCUDOCKET_WEB_PORT=25777\n' > "$pinned/.env"
te "$pinned"
if [ "$te_rc" -eq 0 ] && [ "$te_out" = "tree e7pinned: compose project readme-mine, port 25777" ] && [ "$(wc -l < "$pinned/.env" | tr -d ' ')" = 3 ] && [ "$(env_of "$pinned" OCUDOCKET_WEATHER_SOURCE)" = https://weather-source.invalid ]; then
  pass "tree_env: a project name and a port already in .env are kept, and the weather pin follows"
else
  fail "tree_env: out '$te_out', .env '$(cat "$pinned/.env")'"
fi

# The case files call tree_env on the trees they install (the helper's rows above do not read the case files).
cases=$root/ci/install-tier
if [ "$(grep -c '^tree_env "\$tree"$' "$cases/default.sh")" = 1 ] && grep -q '^tree_env "\$custom"$' "$cases/default.sh" \
   && grep -q '^  tree_env "\$custom"$' "$cases/stops.sh" && grep -q '^  tree_env "\$copy" --no-port$' "$cases/no-bash.sh"; then
  pass "case files: default.sh, stops.sh and no-bash.sh call tree_env on their trees (no-bash with --no-port)"
else
  fail "case files: a tree_env call is missing or has changed in default.sh, stops.sh or no-bash.sh"
fi
# in_order <file> <text>...: the first line that holds each text comes after the first line that holds the text before it.
in_order() {
  local f=$1 prev=0 n t
  shift
  for t in "$@"; do
    n=$(grep -nF -- "$t" "$f" | head -n 1 | cut -d: -f1)
    [ -n "$n" ] && [ "$n" -gt "$prev" ] || return 1
    prev=$n
  done
}
if in_order "$cases/default.sh" 'tree_env "$tree"' 'run_block "$tree" install' \
  && in_order "$cases/default.sh" '> "$custom/.env"' 'tree_env "$custom"' 'run_block "$custom" install' \
  && in_order "$cases/stops.sh" '> "$custom/.env"' 'tree_env "$custom"' 'run_block "$custom"' \
  && in_order "$cases/no-bash.sh" 'rm -f "$copy/.env"' 'tree_env "$copy" --no-port' 'run_block "$copy" no-bash'; then
  pass "case files: each tree_env call comes after its tree's .env is written or removed, and before the tree's first README block"
else
  fail "case files: a tree_env call is not between its tree's .env write and the tree's first README block"
fi

# The rehearsal case gives its tree the project line and the weather pin only (the README's install picks the port), before the
# README's install block.
if grep -q '^ *tree_env "\$tree" --no-port$' "$cases/rehearsal.sh" 2>/dev/null && in_order "$cases/rehearsal.sh" 'tree_env "$tree" --no-port' 'run_block "$tree" install'; then
  pass "case files: rehearsal.sh calls tree_env with --no-port before the README's install block"
else
  fail "case files: rehearsal.sh does not call tree_env \"\$tree\" --no-port before run_block \"\$tree\" install"
fi

# A port held by a listener is skipped.
base=""
for b in 25850 25750 25650 25550 25450 25350 25250 25150; do
  if python3 - "$b" <<'PY'
import socket, sys
b = int(sys.argv[1])
for p in (b, b + 1):
    s = socket.socket()
    s.settimeout(1)
    if s.connect_ex(("127.0.0.1", p)) == 0:
        sys.exit(1)
sys.exit(0)
PY
  then
    base=$b
    break
  fi
done
python3 - "${base:-25850}" <<'PY' &
import socket, sys, time
s = socket.socket()
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
try:
    s.bind(("127.0.0.1", int(sys.argv[1])))
    s.listen(5)
    time.sleep(60)
except OSError:
    pass
PY
listener_pid=$!
listening=0
for _ in $(seq 1 50); do
  if [ -n "$base" ] && (exec 3<>"/dev/tcp/127.0.0.1/$base") 2>/dev/null; then listening=1; break; fi
  sleep 0.2
done
held=$tmp/held/e7held
mkdir -p "$held"
if [ "$listening" = 1 ]; then
  OCD_TIER_PORT_START=$((base - 25000)) te "$held"
  if [ "$te_rc" -eq 0 ] && [ "$(env_of "$held" OCUDOCKET_WEB_PORT)" = $((base + 1)) ]; then
    pass "tree_env: a port with a listener is skipped, the next free one is pinned"
  else
    fail "tree_env: the listener held $base, the port pinned is '$(env_of "$held" OCUDOCKET_WEB_PORT)' (wanted $((base + 1))): $te_out"
  fi
elif [ -z "$base" ]; then
  echo "SKIP tree_env port: no two free ports in a row could be held here"
else
  fail "tree_env: the listener on $base did not come up within 10 s"
fi
kill "$listener_pid" 2>/dev/null
wait "$listener_pid" 2>/dev/null
listener_pid=""

# With no free port the exit is 2 with a plain line and no port line.
full=$tmp/full/e7full
mkdir -p "$full"
stub_port_taken=1 te "$full"
if [ "$te_rc" -eq 2 ] && [ "$te_err" = "install-tier: no host port from 25000 to 25999 is free." ] && [ -z "$(env_of "$full" OCUDOCKET_WEB_PORT)" ]; then
  pass "tree_env: with no free port in 25000-25999 it exits 2 with a plain line and pins none"
else
  fail "tree_env: no free port gave rc $te_rc, stderr '$te_err', .env '$(cat "$full/.env" 2>/dev/null)'"
fi

# --no-port: the project line only.
nop=$tmp/nop/e7nop
mkdir -p "$nop"
te "$nop" --no-port
if [ "$te_rc" -eq 0 ] && [ "$(cat "$nop/.env")" = "$(printf 'COMPOSE_PROJECT_NAME=%s\nOCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid' "$(env_of "$nop" COMPOSE_PROJECT_NAME)")" ] && [ "$te_out" = "tree e7nop: compose project $(env_of "$nop" COMPOSE_PROJECT_NAME), port default" ]; then
  pass "tree_env --no-port: the project line and the weather pin only, and the line says port default"
else
  fail "tree_env --no-port: out '$te_out', .env '$(cat "$nop/.env")'"
fi

# A folder name of capitals and punctuation gives a name of [a-z0-9-].
odd=$tmp/odd/My_Dir.7
mkdir -p "$odd"
te "$odd" --no-port
case $(env_of "$odd" COMPOSE_PROJECT_NAME) in
  readme-my-dir-7-[0-9]*) pass "tree_env: the folder name My_Dir.7 gives a lowercase [a-z0-9-] project name" ;;
  *) fail "tree_env: the project of My_Dir.7 is '$(env_of "$odd" COMPOSE_PROJECT_NAME)'" ;;
esac

[ "$fails" -eq 0 ]
