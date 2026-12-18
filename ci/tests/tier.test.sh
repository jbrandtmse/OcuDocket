#!/usr/bin/env bash
# Tier 1, hermetic, no instance: ci/tier.sh --list and its zero-test run against copies of the tree. Pins that on a copy of the shipped tree without any tier 3 test
# tier 2 lists every class OcuDocket.Test.*Test with its Test methods and tier 3 lists none (tier 3 then prints `PASS tier 3: 0
# tests` and starts no stack, which the test shows by giving the script a stack.sh that fails when it is called); that a probe class
# under src/OcuDocket/Test/Tier3/ is listed for tier 3 with its one method and is not listed for tier 2; that a probe script
# under ci/tier2/ is listed for tier 2 and not for tier 3, and one under ci/tier3/ for tier 3 only; that a class that does not end
# in Test is listed for neither; that the Test methods of a class are counted; and that a wrong tier, a missing tier, an unknown
# flag and a missing folder each give exit 2; and (DW-85) that a run of two classes, against a fake ci/stack.sh, starts one IRIS
# session for each class, each holding exactly one DebugRunTestCase, counts the totals in a session after the classes from the one range of
# results after the first session's last run, and passes; and (DW-192) that a stack whose `up` prints attempt=2 (the install passed
# only on its second attempt) or no attempt= line fails the run with the FAIL line and the first attempt's lines and exit 1, while
# attempt=1 passes, and that ci/tier3/listed-install.test.sh, against a fake ci/stack.sh and a fake docker, fails on attempt=2
# with one more counted failure than on attempt=1 and prints no such FAIL line on attempt=1; and that ci/tier.sh,
# listed-install.test.sh and settled-reset.test.sh look for the start of the line that ci/stack.sh writes on a second-attempt pass.
# A failed unit test is named: a session that answers eleven failed methods makes ci/tier.sh exit 1 and print every `RES method` line
# (not cut at 10) and the `RES assert` line after the FAIL line.
# Story 33.1, the timing lines: the unit session asks, in constant SQL, for every LogMessage that holds `_seconds=`, and a session
# that answers two `RES timing` lines (FAKE_TIMING=1) makes ci/tier.sh print both lines and exit 0 on a passing run, and print them
# on a failing run too.
# A failed class's text (a class clean-up that gave up) is printed on one line of `RES failed`, cut at 2,000 characters with its line
# breaks made spaces, so that a long give-up message reaches the run log whole: the unit session's text pins it. The text of a failed
# method and of each failed assert (a give-up that a test asserts) is cut at 2,000 characters on its `RES method` or `RES assert` line.
# DW-510, the uncompleted analyses of tier 2: the fake answers `RES open-before` and `RES open-after` for each class's session (and for the
# first session and the one after the scripts, which are the tier's start and end), zero by default, and FAKE_OPEN sets them. A class that
# leaves one analysis (0 then 1) and a next class whose clean-up lowers the count (1 then 0) make the run exit 1 with a FAIL that names
# the first class, its counts and the IssueUid and CandidateUid of its row, and not the second; equal counts pass; a missing count after
# a class fails naming the class, and a missing count before a class or before the first class fails naming the class or the tier; a
# count that grows over the whole run (0 at the start, 1 at the end) fails the tier; the SQL of the class's session, of the re-reads and
# of the row read is constant and holds `%IsCompleted = 0` (in a run of the check's own); and a tier 3 run writes no count into any session.
# DW-537, the settle wait: ci/tier.sh reads a grown count again in sessions of their own for OCD_TIER_SETTLE_SECONDS (0 in these cases
# unless given; 90 when it is not set, which ci/tier.sh's text pins). FAKE_SETTLE=<class>=<k> makes the k-th re-read answer the count
# before; a count high on the first reads that then drops passes after exactly the re-reads it took and reads no rows, one that never
# drops fails naming the class after more than one re-read, and the tier's end count settles the same way.
# Story 33.4, DW-635, the two parts of tier 2: `ci/tier.sh 2 --list --part 1|2` on a copy of the shipped tree gives the classes, and
# separately the scripts, at the odd and at the even sorted positions, with no line in both, the two together being the whole list and
# their counts (classes, methods, scripts and count=) adding up to the whole's; a bad part (0, 3, x, none, twice) and --part with tier 3
# exit 2 and start no stack; a fake two-class, two-script run with --part 2 runs only the second class and script, every call on the
# stack tier2-part2, prints the part line, and counts the part's methods (a session that answers the whole tier's totals fails the
# verdict), and --part 1 the first; a run with no --part names the stack tier2 and prints no part line.
# Story 33.4, DW-636, the teardown lines: the unit session's timing query holds the clause for ` uncompleted analysis(es)` as well as
# `_seconds=`, constant SQL, and prints each row as `RES timing` or `RES teardown`; a session that answers a teardown line
# (FAKE_TEARDOWN=1, which only answers when the session asked for it, between its two timing lines) makes ci/tier.sh print it in that
# order, before the unit tests' PASS line on a passing run and before the FAIL line on a failing one; and the phrase the query selects
# is the one that ShippingRuleCase.EndRunning and DecisionPlanCase.EndRaised log. The query also selects `status check answered an
# error`, the phrase of ShippingRuleCase.KeptLine (the product's status check errors that LogKept logs after a test).
# DW-596, the first attempt's evidence: a script's own OCD_STACK_NOTES file, when not empty, is printed under its "==" line and fails the
# tier naming the script (a script after it is neither blamed nor shown the note); a script that exits non-zero fails the tier, with or
# without a note; and the tier's own stack failing twice prints both attempts' evidence, the first attempt's included.
# Story 33.10, the disk lines, the leftovers and the prune: a fake two-script run prints `tier 2: disk before the first class: <the
# fake's disk line>` before the classes run and `tier 2: disk before <script>: ...` before each script's "==" line, every disk call naming the
# tier's own stack; a script whose stack the fake `up` recorded in OCD_STACK_STARTED and that `ls` still lists gets `tier 2: <script> left the
# stack <project>: removed` and one `down --dir <dir>`, a stack that `ls` no longer lists gets neither, and the run still passes; and
# `prune` is called once after each script and its line is printed.
# Needs bash, git and tar.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-tiertest.XXXXXX") || exit 1
trap 'kill "$(cat "$tmp/web.pid" 2> /dev/null)" 2> /dev/null; rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- src/OcuDocket/Test ci/tier2 ci/tier3 | while IFS= read -r -d '' file; do
  case $file in src/OcuDocket/Test/Tier3/* | ci/tier3/*) continue ;; esac
  [ -e "$file" ] && printf '%s\0' "$file"
done | tar -c --null -T - -f -) | tar -x -C "$base"
mkdir -p "$base/src/OcuDocket/Test"

# list_of <tier> <tree>: sets out and rc.
list_of() {
  out=$(bash "$root/ci/tier.sh" "$1" --list --from "$2" 2>&1)
  rc=$?
}

expected_classes=$(find "$root/src/OcuDocket/Test" -name '*Test.cls' -not -path '*/Tier3/*' | wc -l | tr -d ' ')
list_of 2 "$base"
if [ "$rc" -eq 0 ] && echo "$out" | grep -q "^tier 2 lists: $expected_classes classes, " && ! echo "$out" | grep -q 'Tier3'; then pass "tier 2 lists the $expected_classes classes of the shipped tree: $(echo "$out" | grep '^tier 2 lists')"; else fail "tier 2 on the shipped tree: rc $rc: $(echo "$out" | tail -n 3)"; fi
list_of 3 "$base"
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^tier 3 lists: 0 classes, 0 methods, 0 scripts$' && echo "$out" | grep -qx 'count=0'; then pass "tier 3 lists none on the shipped tree"; else fail "tier 3 on the shipped tree: rc $rc: $out"; fi

# The zero-test run starts no stack: the copy of the script's folder holds a stack.sh that fails when it is called.
dir=$tmp/zero
mkdir -p "$dir/ci" "$dir/src/OcuDocket/Test"
cp "$root/ci/tier.sh" "$dir/ci/tier.sh"
printf '#!/usr/bin/env bash\necho "stack.sh was called" >&2\nexit 9\n' > "$dir/ci/stack.sh"
out=$(bash "$dir/ci/tier.sh" 3 --from "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "PASS tier 3: 0 tests" ]; then pass "tier 3 with no test prints PASS tier 3: 0 tests and starts no stack"; else fail "tier 3 with no test: rc $rc: $out"; fi

# A probe class of tier 3.
dir=$tmp/probe3
cp -R "$base" "$dir"
mkdir -p "$dir/src/OcuDocket/Test/Tier3"
cat > "$dir/src/OcuDocket/Test/Tier3/ZzProbeTest.cls" <<'CLS'
Class OcuDocket.Test.Tier3.ZzProbeTest Extends %UnitTest.TestCase
{

Method TestProbe()
{
    Do $$$AssertEquals(1, 1)
}

}
CLS
list_of 3 "$dir"
if [ "$rc" -eq 0 ] && echo "$out" | grep -qx 'class OcuDocket.Test.Tier3.ZzProbeTest' && echo "$out" | grep -qx 'tier 3 lists: 1 classes, 1 methods, 0 scripts' && echo "$out" | grep -qx 'count=1'; then pass "a probe class under Test/Tier3/ is listed for tier 3: 1 class, 1 method"; else fail "tier 3 with a probe class: rc $rc: $out"; fi
list_of 2 "$dir"
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q 'ZzProbe' && echo "$out" | grep -q "^tier 2 lists: $expected_classes classes, "; then pass "the same copy's tier 2 list does not hold the probe class"; else fail "tier 2 with a tier 3 probe class: rc $rc: $(echo "$out" | grep -c ZzProbe) lines name it"; fi

# A class that does not end in Test is listed for neither tier, and a method that does not start with Test is not counted.
dir=$tmp/helper
cp -R "$base" "$dir"
printf 'Class OcuDocket.Test.Tier3.ZzHelper Extends %%RegisteredObject\n{\n\nMethod TestNot()\n{\n}\n\n}\n' > "$dir/src/OcuDocket/Test/ZzHelper.cls"
mkdir -p "$dir/src/OcuDocket/Test/Tier3" && printf 'Class OcuDocket.Test.Tier3.ZzHelper Extends %%RegisteredObject\n{\n}\n' > "$dir/src/OcuDocket/Test/Tier3/ZzHelper.cls"
list_of 2 "$dir"
out2=$out
rc2=$rc
list_of 3 "$dir"
if [ "$rc2" -eq 0 ] && [ "$rc" -eq 0 ] && echo "$out2" | grep -q "^tier 2 lists: $expected_classes classes, " && echo "$out" | grep -qx 'tier 3 lists: 0 classes, 0 methods, 0 scripts' \
  && ! echo "$out2" | grep -q 'ZzHelper' && ! echo "$out" | grep -q 'ZzHelper'; then pass "a class that does not end in Test is listed for neither tier"; else fail "a helper class: rc $rc2 and $rc: $(echo "$out2" | tail -n 2 | tr '\n' ' ') $(echo "$out" | tail -n 2 | tr '\n' ' ')"; fi

# Only the methods whose names start with Test are counted, and a ClassMethod counts as a Method does.
dir=$tmp/methods
cp -R "$base" "$dir"
mkdir -p "$dir/src/OcuDocket/Test/Tier3"
cat > "$dir/src/OcuDocket/Test/Tier3/ZzMethodsTest.cls" <<'CLS'
Class OcuDocket.Test.Tier3.ZzMethodsTest Extends %UnitTest.TestCase
{

Method TestOne()
{
}

ClassMethod TestTwo()
{
}

Method Helper()
{
}

Method OnTestEnd()
{
}

}
CLS
list_of 3 "$dir"
if [ "$rc" -eq 0 ] && echo "$out" | grep -qx 'tier 3 lists: 1 classes, 2 methods, 0 scripts'; then pass "a class with two Test methods and two others counts 2 methods"; else fail "the method count: rc $rc: $out"; fi

# Probe scripts.
dir=$tmp/scripts
cp -R "$base" "$dir"
mkdir -p "$dir/ci/tier2" "$dir/ci/tier3"
printf '#!/usr/bin/env bash\nexit 0\n' > "$dir/ci/tier2/zz.test.sh"
printf '#!/usr/bin/env bash\nexit 0\n' > "$dir/ci/tier3/zz3.test.sh"
printf 'not a test\n' > "$dir/ci/tier2/helper.sh"
list_of 2 "$dir"
if [ "$rc" -eq 0 ] && echo "$out" | grep -qx 'script ci/tier2/zz.test.sh' && ! echo "$out" | grep -q 'zz3\|helper.sh'; then pass "a probe script under ci/tier2/ is listed for tier 2 only, and a file that is not *.test.sh is not"; else fail "tier 2 with a probe script: rc $rc: $out"; fi
list_of 3 "$dir"
if [ "$rc" -eq 0 ] && echo "$out" | grep -qx 'script ci/tier3/zz3.test.sh' && echo "$out" | grep -qx 'tier 3 lists: 0 classes, 0 methods, 1 scripts' && echo "$out" | grep -qx 'count=1'; then pass "a probe script under ci/tier3/ is listed for tier 3, and counts"; else fail "tier 3 with a probe script: rc $rc: $out"; fi

# The verdict of a run: unit_verdict is cut out of ci/tier.sh by name and given the counts of one run.
verdict_fn=$(awk '$0 == "unit_verdict() {" { on = 1 } on { print } on && $0 == "}" { exit }' "$root/ci/tier.sh")
if [ -z "$verdict_fn" ]; then fail "ci/tier.sh has no unit_verdict function"; else
  eval "$verdict_fn"
  verdict() { unit_verdict "$@" && echo ok || echo red; }
  # classes-with-case failed-cases methods-in-instance methods-ran failed-methods classes-in-source methods-in-source
  [ "$(verdict 3 0 20 20 0 3 20)" = ok ] && pass "unit verdict: every class has a case and every Test method ran and passed" || fail "unit verdict: a clean run is red"
  [ "$(verdict 3 1 20 20 0 3 20)" = red ] && pass "unit verdict: a failed test case is red" || fail "unit verdict: a failed test case is not red"
  [ "$(verdict 3 0 20 20 1 3 20)" = red ] && pass "unit verdict: a failed method is red" || fail "unit verdict: a failed method is not red"
  [ "$(verdict 2 0 20 20 0 3 20)" = red ] && pass "unit verdict: a class without a test case is red" || fail "unit verdict: a class without a case is not red"
  [ "$(verdict 3 0 20 19 0 3 20)" = red ] && pass "unit verdict: fewer methods ran than the instance holds is red" || fail "unit verdict: a short run is not red"
  [ "$(verdict 3 0 19 20 0 3 20)" = red ] && pass "unit verdict: a method count that differs from the instance's is red" || fail "unit verdict: an instance count mismatch is not red"
  [ "$(verdict 3 0 20 20 0 3 21)" = red ] && pass "unit verdict: a method count that differs from source's is red" || fail "unit verdict: a source count mismatch is not red"
  [ "$(verdict 3 0 0 0 0 3 0)" = red ] && pass "unit verdict: a run in which no method ran is red" || fail "unit verdict: an empty run is not red"
  [ "$(verdict "" "" "" "" "" 3 20)" = red ] && pass "unit verdict: no result line is red" || fail "unit verdict: a missing result is not red"
fi

# DW-85: each class runs in its own session. The tree is a copy of tier.sh beside a fake ci/stack.sh: `up` prints the stack's url and
# project, `info` fails (no such stack), `session` keeps each stdin in its own file and answers the lines the real instance would
# (the classes, the first result index, and the totals of two classes with three Test methods), and `down` succeeds.
dir=$tmp/sessions
mkdir -p "$dir/ci" "$dir/src/OcuDocket/Test" "$dir/log"
cp "$root/ci/tier.sh" "$dir/ci/tier.sh"
printf 'Class OcuDocket.Test.ZzAATest Extends %%UnitTest.TestCase\n{\n\nMethod TestOne()\n{\n}\n\nMethod TestTwo()\n{\n}\n\n}\n' > "$dir/src/OcuDocket/Test/ZzAATest.cls"
printf 'Class OcuDocket.Test.ZzBBTest Extends %%UnitTest.TestCase\n{\n\nMethod TestOne()\n{\n}\n\n}\n' > "$dir/src/OcuDocket/Test/ZzBBTest.cls"
cat > "$dir/ci/stack.sh" <<'FAKE'
#!/usr/bin/env bash
log=$(cd "$(dirname "$0")/.." && pwd)/log
echo "$*" >> "$log.calls"
case $1 in
  up)
    if [ -n "${OCD_STACK_STARTED:-}" ]; then
      each="$*"
      each=${each#*--name }
      each=${each%% *}
      echo "ocd-fake-$each /left/$each" >> "$OCD_STACK_STARTED"
    fi
    if [ "${FAKE_ATTEMPT:-1}" = twice ]; then
      printf 'The install failed twice, each time on a new volume.\nFirst attempt:\ninstall.sh exited 1 after 3 s\ninstall says no #1\nContainer: state exited, health none\nSecond attempt:\ninstall.sh exited 1 after 4 s\ninstall says no #2\nContainer: state exited, health none\nContainer log, last 20 lines:\nlog line 1\nlog line 2\n' >&2
      exit 1
    fi
    if [ "${FAKE_ATTEMPT:-1}" = 2 ]; then printf 'The install failed on its first attempt and passed on its second, on a new volume and port 1. First attempt:\ninstall says no #1\n' >&2; fi
    printf 'project=ocd-fake-tier2\ndir=/nowhere\nport=1\nurl=%s\n' "${FAKE_URL:-http://127.0.0.1:1/ocudocket/api}"
    if [ "${FAKE_ATTEMPT:-1}" != none ]; then printf 'attempt=%s\n' "${FAKE_ATTEMPT:-1}"; fi
    exit 0 ;;
  info) exit 1 ;;
  down) exit 0 ;;
  # Story 33.10: disk and prune answer a line; ls lists the projects named in FAKE_LS (as `ocd-fake-<name>`); up appends the stack
  # it creates for a script (OCD_STACK_STARTED is set) as `ocd-fake-<name> /left/<name>`.
  disk) printf 'docker 10%% used, 50000 MB free; tmp 20%% used, 9000 MB free; memory 4000 MB available; images 1GB, containers 2GB, volumes 3GB, build cache 4GB\n'; exit 0 ;;
  prune) printf 'prune=%s\n' "${FAKE_PRUNE:-skipped}"; exit 0 ;;
  ls) printf 'NAME STATUS CONFIG FILES\n'; for each in ${FAKE_LS:-}; do printf 'ocd-fake-%s running(1) /x\n' "$each"; done; exit 0 ;;
  restore)
    # DW-484: each restore is one line naming how many sessions had read the first result and had run a class before it. With
    # FAKE_STATUS_HELD the status call answers again only two seconds after the restore (the file moves back to FAKE_STATUS_FILE).
    printf 'restored first=%s classes=%s\n' "$(grep -l 'RES first' "$log"/session-*.cos 2> /dev/null | wc -l | tr -d ' ')" "$(grep -l 'DebugRunTestCase' "$log"/session-*.cos 2> /dev/null | wc -l | tr -d ' ')" >> "$log.restore"
    [ "${FAKE_RESTORE_FAIL:-}" = 1 ] && { echo 'the restore failed' >&2; exit 1; }
    if [ -n "${FAKE_STATUS_HELD:-}" ]; then (sleep 2; mv "$FAKE_STATUS_HELD" "$FAKE_STATUS_FILE") < /dev/null > /dev/null 2>&1 & fi
    exit 0 ;;
  session)
    n=$(( $(ls "$log" | wc -l) + 1 ))
    cat > "$log/session-$n.cos"
    # DW-484: with FAKE_STATUS_FILE, a session that runs a class records whether the status call answered when it began.
    if [ -n "${FAKE_STATUS_FILE:-}" ] && grep -q 'DebugRunTestCase' "$log/session-$n.cos"; then
      if [ -e "$FAKE_STATUS_FILE" ]; then echo up; else echo down; fi >> "$log.status"
    fi
    # DW-484: the session of recorded_fresh reads the recorded storm warning's state (FAKE_RECORDED, listed by default).
    if grep -q 'RecordedState' "$log/session-$n.cos"; then printf 'RES recorded-state [%s]\n' "${FAKE_RECORDED-listed}"; fi
    if grep -q 'WeatherSource' "$log/session-$n.cos" && [ "${FAKE_WEATHER:-https://weather-source.invalid}" != none ]; then printf 'RES weather %s\n' "${FAKE_WEATHER-https://weather-source.invalid}"; fi
    if grep -q 'Name LIKE' "$log/session-$n.cos"; then printf 'RES class OcuDocket.Test.ZzAATest\nRES class OcuDocket.Test.ZzBBTest\n'; fi
    if grep -q 'RES first' "$log/session-$n.cos"; then printf 'RES first 7\n'; fi
    # DW-510: FAKE_OPEN is a comma-separated list of <class>=<before>:<after>, the class as ZzAATest or tier (the tier's start and end);
    # a count that is not given is 0, and a before or an after of none is not answered. The session that runs a class (or the one after the scripts)
    # answers the after count once. A session that holds `Set reread=<k>` is the k-th re-read of the count for the class (or the tier)
    # read last: it answers the after count while k is below the number FAKE_SETTLE gives for that class (<class>=<k>, comma-separated),
    # and the before count from the k-th read on; a class FAKE_SETTLE does not name never settles. A session that holds `RES open-row`
    # answers a row for the class read last.
    if grep -q 'RES open-before' "$log/session-$n.cos" || grep -q 'RES open-after' "$log/session-$n.cos" || grep -q 'RES open-row' "$log/session-$n.cos"; then
      key=$(sed -n 's/.*DebugRunTestCase("OcuDocket\/Test", "OcuDocket\.Test\.\([A-Za-z0-9]*\)".*/\1/p' "$log/session-$n.cos")
      if [ -n "$key" ]; then printf '%s' "$key" > "$log.key"
      elif grep -q 'Set reread=' "$log/session-$n.cos" || grep -q 'RES open-row' "$log/session-$n.cos"; then key=$(cat "$log.key")
      else key=tier; printf '%s' tier > "$log.key"; fi
      pair=$(printf '%s' "${FAKE_OPEN:-}" | tr ',' '\n' | sed -n "s/^$key=//p" | head -n 1)
      pair=${pair:-0:0}
      ob=${pair%%:*}
      oa=${pair#*:}
      if grep -q 'RES open-before' "$log/session-$n.cos" && [ "$ob" != none ] && { [ "$key" != tier ] || grep -q 'RES first' "$log/session-$n.cos"; }; then printf 'RES open-before %s\n' "$ob"; fi
      if grep -q 'RES open-after' "$log/session-$n.cos" && [ "$oa" != none ]; then
        k=$(sed -n 's/^Set reread=\([0-9]*\)$/\1/p' "$log/session-$n.cos")
        settle=$(printf '%s' "${FAKE_SETTLE:-}" | tr ',' '\n' | sed -n "s/^$key=//p" | head -n 1)
        if [ -n "$k" ] && [ -n "$settle" ] && [ "$k" -ge "$settle" ]; then printf 'RES open-after %s\n' "$ob"; else printf 'RES open-after %s\n' "$oa"; fi
      fi
      if grep -q 'RES open-row' "$log/session-$n.cos"; then printf 'RES open-row issue-%s cand-%s\n' "$key" "$key"; fi
    fi
    if grep -q 'RES unit' "$log/session-$n.cos"; then
      if [ "${FAKE_TIMING:-}" = 1 ]; then
        printf 'RES timing OcuDocket.Test.ZzAATest:TestOne executor_172_applied_seconds=1.747 executor_172_putback_seconds=2.372\n'
      fi
      # DW-636: a teardown line, answered only when the session asked for the rows that hold ` uncompleted analysis(es)`, and between
      # the two timing lines, as the session's one query answers rows logged in that order.
      if [ "${FAKE_TEARDOWN:-}" = 1 ] && grep -qF ' uncompleted analysis(es)' "$log/session-$n.cos"; then
        printf 'RES teardown OcuDocket.Test.ZzAATest:TestOne OcuDocket.Test.ZzAATest TestOne: ended 1 uncompleted analysis(es) of the issue zz-issue-1\n'
      fi
      if [ "${FAKE_TIMING:-}" = 1 ]; then
        printf 'RES timing OcuDocket.Test.ZzBBTest:TestTwo approve_outside_seconds=1.863\n'
      fi
      if [ "${FAKE_UNITFAIL:-}" = 1 ]; then
        printf 'RES method OcuDocket.Test.ZzAATest:TestOne ERROR #5001: a method error text\nRES assert OcuDocket.Test.ZzAATest:TestOne AssertEquals the totals differ: 1 and 2\n'
        for k in 2 3 4 5 6 7 8 9 10 11; do printf 'RES method OcuDocket.Test.ZzBBTest:TestMore%s  \n' "$k"; done
        printf 'RES unit 2 0 3 3 1\n'
      else
        printf 'RES unit %s\n' "${FAKE_UNITLINE:-2 0 3 3 0}"
      fi
    fi
    exit 0 ;;
  *) exit 9 ;;
esac
FAKE
cp -R "$dir" "$tmp/sessions-a2"
cp -R "$dir" "$tmp/sessions-a0"
cp -R "$dir" "$tmp/sessions-w"
cp -R "$dir" "$tmp/sessions-u"
cp -R "$dir" "$tmp/sessions-n"
cp -R "$dir" "$tmp/sessions-t2"
mkdir -p "$tmp/sessions-n/ci/tier2"
cat > "$tmp/sessions-n/ci/tier2/zz.test.sh" <<'EOS'
#!/usr/bin/env bash
echo "the script ran"
for each in ${FAKE_LEAVE:-}; do bash ci/stack.sh up --name "$each" > /dev/null 2>&1; done
if [ -n "${FAKE_NOTE:-}" ]; then
  printf 'install.sh exited 1 after 3 s\ninstall says no #1\nContainer: state exited, health none\n' >> "$OCD_STACK_NOTES"
fi
exit "${FAKE_EXIT:-0}"
EOS
printf '#!/usr/bin/env bash\necho "the second script ran"\nexit 0\n' > "$tmp/sessions-n/ci/tier2/zzz.test.sh"
out=$(cd "$dir" && TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
rc=$?
run_sessions=$(grep -l 'DebugRunTestCase' "$dir"/log/session-*.cos 2>/dev/null | wc -l | tr -d ' ')
run_calls=$(cat "$dir"/log/session-*.cos 2>/dev/null | grep -c 'DebugRunTestCase')
one_each=1
for each in ZzAATest ZzBBTest; do
  [ "$(grep -l "DebugRunTestCase(\"OcuDocket/Test\", \"OcuDocket.Test.$each\"" "$dir"/log/session-*.cos 2>/dev/null | wc -l | tr -d ' ')" = 1 ] || one_each=0
done
for file in "$dir"/log/session-*.cos; do
  [ "$(grep -c 'DebugRunTestCase' "$file")" -le 1 ] || one_each=0
done
if [ "$rc" -eq 0 ] && [ "$run_sessions" = 2 ] && [ "$run_calls" = 2 ] && [ "$one_each" = 1 ]; then
  pass "two classes run in two sessions, each holding one DebugRunTestCase of its own class"
else
  fail "the sessions of a two-class run: rc $rc, $run_sessions sessions and $run_calls calls hold DebugRunTestCase, one each $one_each: $(printf '%s\n' "$out" | tail -n 4 | tr '\n' '|')"
fi
last=$(grep -l 'RES unit' "$dir"/log/session-*.cos | tail -n 1)
if grep -q 'Set first = 7' "$last" && grep -q 'RES unit' "$last" && ! grep -q 'DebugRunTestCase' "$last" && printf '%s\n' "$out" | grep -qx 'PASS tier 2: 2 classes, 3 methods, 0 scripts'; then
  pass "the totals are counted in a session after the classes from the range after the first session's last run, and the run passes"
else
  fail "the last session of a two-class run: $(printf '%s\n' "$out" | tail -n 3 | tr '\n' '|')"
fi

# DW-510: the uncompleted analyses of tier 2. Each case runs the fake stack in a copy of the tree with FAKE_OPEN.
open_run() { # open_run <FAKE_OPEN> [<FAKE_SETTLE> [<settle seconds>]]: sets out and rc, in a fresh copy of the two-class tree; the settle wait is 0 s unless given
  local d
  d=$(mktemp -d "$tmp/open.XXXXXX")
  cp -R "$tmp/sessions-w/ci" "$tmp/sessions-w/src" "$d/"
  mkdir "$d/log"
  out=$(cd "$d" && FAKE_OPEN="$1" FAKE_SETTLE="${2:-}" OCD_TIER_SETTLE_SECONDS="${3:-0}" TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
  rc=$?
  open_dir=$d
}
open_run "ZzAATest=0:1,ZzBBTest=1:0"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'FAIL tier 2: OcuDocket.Test.ZzAATest left 1 uncompleted analyses (0 before it, 1 after it): IssueUid issue-ZzAATest CandidateUid cand-ZzAATest' \
  && ! printf '%s\n' "$out" | grep -q 'FAIL tier 2: OcuDocket.Test.ZzBBTest'; then
  pass "a class that leaves an uncompleted analysis fails the tier naming it, its counts and its row, and the next class, whose clean-up lowers the count, is not blamed"
else
  fail "a class that leaves an analysis: rc $rc: $(printf '%s\n' "$out" | grep 'uncompleted\|^FAIL' | head -n 4 | tr '\n' '|')"
fi
open_run "ZzAATest=2:2,ZzBBTest=0:0,tier=0:0"
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qx 'PASS tier 2: 2 classes, 3 methods, 0 scripts' && ! printf '%s\n' "$out" | grep -q 'uncompleted'; then
  pass "equal counts before and after each class pass, also when the count is not zero"
else
  fail "equal counts: rc $rc: $(printf '%s\n' "$out" | tail -n 3 | tr '\n' '|')"
fi
open_run "ZzAATest=0:none"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'FAIL tier 2: OcuDocket.Test.ZzAATest: the uncompleted analyses were not counted' && ! printf '%s\n' "$out" | grep -q 'ZzBBTest: the uncompleted'; then
  pass "a class whose count after it cannot be read fails naming the class"
else
  fail "a missing count: rc $rc: $(printf '%s\n' "$out" | grep 'uncompleted\|^FAIL' | head -n 4 | tr '\n' '|')"
fi
open_run "ZzAATest=none:0,tier=none:0"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'FAIL tier 2: OcuDocket.Test.ZzAATest: the uncompleted analyses were not counted' \
  && printf '%s\n' "$out" | grep -qx 'FAIL tier 2: the tier: the uncompleted analyses were not counted' && ! printf '%s\n' "$out" | grep -q 'ZzBBTest: the uncompleted'; then
  pass "a count before a class, or before the first class, that cannot be read fails naming the class, or the tier"
else
  fail "a missing count before: rc $rc: $(printf '%s\n' "$out" | grep 'uncompleted\|^FAIL' | head -n 4 | tr '\n' '|')"
fi
open_run "tier=0:1"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'FAIL tier 2: the tier left 1 uncompleted analyses (0 before the first class, 1 after the scripts): IssueUid issue-tier CandidateUid cand-tier' \
  && ! printf '%s\n' "$out" | grep -q 'FAIL tier 2: OcuDocket.Test'; then
  pass "the tier is judged as a whole: 0 uncompleted analyses at the start and 1 after the scripts fails the tier"
else
  fail "the tier's count: rc $rc: $(printf '%s\n' "$out" | grep 'uncompleted\|^FAIL' | head -n 4 | tr '\n' '|')"
fi
# DW-537: the settle wait. A count that is high on the first reads and drops to the count before after two re-reads passes (the
# wait ends at the drop, after exactly two re-read sessions and no row read); a count that never drops fails after the wait, naming
# the class, its counts and its row, and the wait read it more than once.
open_run "ZzAATest=0:3" "ZzAATest=2" 8
rereads=$(grep -l 'Set reread=' "$open_dir"/log/session-*.cos 2>/dev/null | wc -l | tr -d ' ')
rows_read=$(grep -l 'RES open-row' "$open_dir"/log/session-*.cos 2>/dev/null | wc -l | tr -d ' ')
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qx 'PASS tier 2: 2 classes, 3 methods, 0 scripts' && ! printf '%s\n' "$out" | grep -q 'uncompleted' \
  && [ "$rereads" = 2 ] && [ "$rows_read" = 0 ]; then
  pass "a class whose count is high after it and drops to the count before it within the wait passes ($rereads re-reads, no rows read)"
else
  fail "a count that settles: rc $rc, $rereads re-reads, $rows_read row reads: $(printf '%s\n' "$out" | grep 'uncompleted\|^FAIL\|^PASS tier' | head -n 4 | tr '\n' '|')"
fi
open_run "ZzAATest=0:3" "" 3
rereads=$(grep -l 'Set reread=' "$open_dir"/log/session-*.cos 2>/dev/null | wc -l | tr -d ' ')
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'FAIL tier 2: OcuDocket.Test.ZzAATest left 3 uncompleted analyses (0 before it, 3 after it): IssueUid issue-ZzAATest CandidateUid cand-ZzAATest' \
  && ! printf '%s\n' "$out" | grep -q 'FAIL tier 2: OcuDocket.Test.ZzBBTest' && [ "$rereads" -ge 2 ]; then
  pass "a class whose count never drops fails naming it after the wait, which read the count again ($rereads re-reads)"
else
  fail "a count that never settles: rc $rc, $rereads re-reads: $(printf '%s\n' "$out" | grep 'uncompleted\|^FAIL\|^PASS tier' | head -n 4 | tr '\n' '|')"
fi
open_run "tier=0:2" "tier=1" 8
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qx 'PASS tier 2: 2 classes, 3 methods, 0 scripts' && ! printf '%s\n' "$out" | grep -q 'uncompleted'; then
  pass "the tier's count after the scripts is read again as well: high at first and back to the start's count after one re-read passes"
else
  fail "a tier count that settles: rc $rc: $(printf '%s\n' "$out" | grep 'uncompleted\|^FAIL\|^PASS tier' | head -n 4 | tr '\n' '|')"
fi
if grep -qF 'limit=${OCD_TIER_SETTLE_SECONDS:-90}' "$root/ci/tier.sh"; then pass "the settle wait is 90 s unless the test-only variable is set"; else fail "ci/tier.sh does not wait 90 s by default"; fi
# The constant SQL of every session that counts analyses, in a run of its own whose count never settles, so that it holds the class's
# session, the re-reads and the row read (the unit session's `?` parameters are not looked at).
open_run "ZzAATest=0:3" "" 2
class_session=$(grep -l 'DebugRunTestCase' "$open_dir"/log/session-*.cos | head -n 1)
calls=$(grep -o '%ExecDirect(' "$class_session" | wc -l | tr -d ' ')
literals=$(grep -o '%ExecDirect(,"[^"]*")' "$class_session" | wc -l | tr -d ' ')
open_calls=0 open_literals=0 row_sessions=0
for f in "$open_dir"/log/session-*.cos; do
  grep -q 'IsCompleted' "$f" || continue
  open_calls=$((open_calls + $(grep -o '%ExecDirect(' "$f" | wc -l)))
  open_literals=$((open_literals + $(grep -o '%ExecDirect(,"[^"]*")' "$f" | wc -l)))
  if grep -q 'RES open-row' "$f"; then row_sessions=$((row_sessions + 1)); fi
done
if [ -n "$class_session" ] && grep -qF '"SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0"' "$class_session" \
  && [ "$calls" -ge 2 ] && [ "$calls" = "$literals" ] && [ "$row_sessions" = 1 ] && [ "$open_calls" -ge 4 ] && [ "$open_calls" = "$open_literals" ]; then
  pass "the class's session, the re-reads and the row read count with constant SQL that holds %IsCompleted = 0"
else
  fail "the count of uncompleted analyses is not constant SQL over %IsCompleted = 0 ($calls calls and $literals literals in the class's session, $open_calls and $open_literals in $row_sessions row reads and the rest)"
fi
if [ -n "$class_session" ] && awk '/DebugRunTestCase/ { run = NR } /RES open-before/ { before = NR } /RES open-after/ { after = NR } END { exit !(before && before < run && run < after) }' "$class_session"; then
  pass "the count before is written ahead of DebugRunTestCase and the count after follows it"
else
  fail "the per-class session does not count before and after DebugRunTestCase"
fi
dir3=$tmp/tier3run
mkdir -p "$dir3/ci" "$dir3/src/OcuDocket/Test/Tier3" "$dir3/log"
mkdir -p "$dir3/ci/tier3"
cp "$tmp/sessions-w/ci/tier.sh" "$tmp/sessions-w/ci/stack.sh" "$dir3/ci/"
cp "$root/ci/tier3/recorded-fresh.sh" "$dir3/ci/tier3/"
printf 'Class OcuDocket.Test.Tier3.ZzCCTest Extends %%UnitTest.TestCase\n{\n\nMethod TestOne()\n{\n}\n\n}\n' > "$dir3/src/OcuDocket/Test/Tier3/ZzCCTest.cls"
(cd "$dir3" && FAKE_OPEN="ZzCCTest=0:1" TMPDIR="$tmp" bash ci/tier.sh 3 > "$tmp/tier3run.out" 2>&1)
if [ "$(grep -l 'DebugRunTestCase' "$dir3"/log/session-*.cos | wc -l | tr -d ' ')" = 1 ] && ! grep -q 'IsCompleted\|open-before\|open-after' "$dir3"/log/session-*.cos && ! grep -q 'uncompleted' "$tmp/tier3run.out"; then
  pass "a tier 3 run counts no uncompleted analysis in any session"
else
  fail "a tier 3 run holds a count: $(grep -l 'IsCompleted' "$dir3"/log/session-*.cos | tr '\n' ' ')"
fi

# DW-484: before the first tier 3 class, ci/tier.sh calls recorded_fresh (ci/tier3/recorded-fresh.sh) once: a recorded storm warning that
# an earlier test left withdrawn, failed or settled restores the stack and waits for the status call to answer 200 (a local server
# answers it here, and after a restore only two seconds later), a listed or unreadable one restores nothing, and a restore that fails
# fails the tier at once, before any class or verdict. Each copy holds two tier 3 classes, so a restore before each class, or after the
# first result is read, shows; tier 2 never calls it. The server is started directly (--directory), so that the pid is its own.
mkdir -p "$tmp/web/ocudocket/api/v1"
status_file=$tmp/web/ocudocket/api/v1/status status_held=$tmp/web/status-held
echo '{}' > "$status_file"
port=$(python3 -I -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
python3 -I -m http.server "$port" --bind 127.0.0.1 --directory "$tmp/web" > /dev/null 2>&1 &
echo $! > "$tmp/web.pid"
fresh_run() { # fresh_run <label> <tier> <env...>: a copy of the tier 3 tree in $tmp/fresh-<label>; sets out and rc
  local label=$1 tier=$2 d
  shift 2
  d=$tmp/fresh-$label
  mkdir -p "$d/ci/tier3" "$d/src/OcuDocket/Test/Tier3" "$d/log"
  cp "$tmp/sessions-w/src/OcuDocket/Test/"*.cls "$d/src/OcuDocket/Test/"
  cp "$tmp/sessions-w/ci/tier.sh" "$tmp/sessions-w/ci/stack.sh" "$d/ci/"
  cp "$root/ci/tier3/recorded-fresh.sh" "$d/ci/tier3/"
  cp "$dir3/src/OcuDocket/Test/Tier3/ZzCCTest.cls" "$d/src/OcuDocket/Test/Tier3/"
  sed 's/ZzCCTest/ZzDDTest/' "$dir3/src/OcuDocket/Test/Tier3/ZzCCTest.cls" > "$d/src/OcuDocket/Test/Tier3/ZzDDTest.cls"
  out=$(cd "$d" && env FAKE_URL="http://127.0.0.1:$port/ocudocket/api" TMPDIR="$tmp" "$@" bash ci/tier.sh "$tier" 2>&1)
  rc=$?
}
for state in withdrawn failed settled; do
  if [ -e "$status_file" ]; then mv "$status_file" "$status_held"; fi
  fresh_run "dead-$state" 3 FAKE_RECORDED="$state" FAKE_STATUS_HELD="$status_held" FAKE_STATUS_FILE="$status_file"
  restores=$(cat "$tmp/fresh-dead-$state/log.restore" 2> /dev/null)
  seen=$(tr '\n' ' ' < "$tmp/fresh-dead-$state/log.status" 2> /dev/null)
  if [ "$restores" = 'restored first=0 classes=0' ] && [ "$seen" = 'up up ' ] && printf '%s\n' "$out" | grep -qF "tier 3: recorded warning: $state, the stack was restored"; then
    pass "a tier 3 run that starts from a $state recorded warning restores the stack once, before the first result is read, and its two classes run once the status call answers"
  else
    fail "a $state recorded warning before the tier 3 classes: restores [$restores], status at each class [$seen]: $(printf '%s\n' "$out" | head -n 8 | tr '\n' '|')"
  fi
done
if [ -e "$status_held" ]; then mv "$status_held" "$status_file"; fi
for state in listed open ""; do
  fresh_run "live-${state:-none}" 3 FAKE_RECORDED="$state"
  if [ ! -e "$tmp/fresh-live-${state:-none}/log.restore" ] && printf '%s\n' "$out" | grep -qF ", no restore" && ! printf '%s\n' "$out" | grep -q 'was restored'; then
    pass "a tier 3 class that starts from a ${state:-missing} recorded warning restores nothing"
  else
    fail "a ${state:-missing} recorded warning before a tier 3 class: $(printf '%s\n' "$out" | head -n 8 | tr '\n' '|')"
  fi
done
fresh_run restore-fails 3 FAKE_RECORDED=failed FAKE_RESTORE_FAIL=1
if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -q '^FAIL tier 3: no class was run, the stack was not made fresh: recorded warning: failed, and the restore failed' \
  && [ "$(grep -l 'DebugRunTestCase' "$tmp"/fresh-restore-fails/log/session-*.cos 2> /dev/null | wc -l | tr -d ' ')" = 0 ] && ! printf '%s\n' "$out" | grep -q 'unit tests:'; then
  pass "a restore that fails fails tier 3 at once: no class is run and no verdict is read"
else
  fail "a failed restore before a tier 3 class: rc $rc: $(printf '%s\n' "$out" | head -n 8 | tr '\n' '|')"
fi
fresh_run tier-two 2 FAKE_RECORDED=failed
if [ ! -e "$tmp/fresh-tier-two/log.restore" ] && grep -l 'DebugRunTestCase' "$tmp"/fresh-tier-two/log/session-*.cos > /dev/null 2>&1 && ! grep -q 'RecordedState' "$tmp"/fresh-tier-two/log/session-*.cos; then
  pass "tier 2 never reads the recorded warning and never restores"
else
  fail "tier 2 reads the recorded warning or restores"
fi
kill "$(cat "$tmp/web.pid")" 2> /dev/null

# The recorded weather source is read once after the install: an empty address, a .invalid host, localhost or 127.0.0.1 passes; the
# real service, another address, or an answer that cannot be read fails the tier at once (no class runs), exit 1.
if grep -q 'WeatherSource' "$dir"/log/session-*.cos && printf '%s\n' "$out" | grep -qx 'PASS tier 2: the instance.s weather source is hermetic (https://weather-source.invalid)'; then
  pass "tier.sh reads the recorded weather source after the install and passes the pin"
else
  fail "tier.sh: no weather read or no hermetic PASS line: $(printf '%s\n' "$out" | head -n 4 | tr '\n' '|')"
fi
for wvalue in "" "http://127.0.0.1:9/zz" "HTTP://LocalHost:80" "https://x.invalid/p"; do
  rm -rf "$tmp/sessions-w/log" && mkdir "$tmp/sessions-w/log"
  out=$(cd "$tmp/sessions-w" && FAKE_WEATHER="$wvalue" TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
  rc=$?
  if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^PASS tier 2: the instance.s weather source is hermetic'; then
    pass "tier.sh: a recorded weather source of '$wvalue' passes"
  else
    fail "tier.sh: a recorded weather source of '$wvalue': rc $rc: $(printf '%s\n' "$out" | head -n 4 | tr '\n' '|')"
  fi
done
for wvalue in "https://api.weather.gov" "https://x.invalid@api.weather.gov" "ftp://x.invalid" "https://api.weather.gov\\.invalid" "http://api.weather.gov\\@localhost/" "none"; do
  rm -rf "$tmp/sessions-w/log" && mkdir "$tmp/sessions-w/log"
  out=$(cd "$tmp/sessions-w" && FAKE_WEATHER="$wvalue" TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL tier 2: the instance.s weather source' && ! grep -q 'DebugRunTestCase' "$tmp"/sessions-w/log/session-*.cos; then
    pass "tier.sh: a recorded weather source of '$wvalue' (or none readable) fails the tier with exit 1 before any class runs"
  else
    fail "tier.sh: a recorded weather source of '$wvalue': rc $rc: $(printf '%s\n' "$out" | head -n 4 | tr '\n' '|')"
  fi
done

# DW-192: the stack's install must pass on its first attempt. The same fake, whose `up` prints attempt=2, or no attempt= line.
out=$(cd "$tmp/sessions-a2" && FAKE_ATTEMPT=2 TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL tier 2: the stack's install did not pass on its first attempt (attempt=2)" \
  && printf '%s\n' "$out" | grep -qx 'install says no #1' && printf '%s\n' "$out" | grep -qx 'PASS tier 2: the stack is up.*' ; then
  pass "a stack whose install passed on its second attempt (attempt=2) fails the tier with the first attempt's lines, exit 1"
else
  fail "attempt=2 through ci/tier.sh: rc $rc: $(printf '%s\n' "$out" | head -n 6 | tr '\n' '|')"
fi
if printf '%s\n' "$out" | grep -q '^PASS unit tests: ' && printf '%s\n' "$out" | grep -qx 'FAIL tier 2: 1 check(s) failed'; then
  pass "attempt=2: the run goes on to the unit tests and ends with one failed check"
else
  fail "attempt=2: the run did not go on: $(printf '%s\n' "$out" | tail -n 4 | tr '\n' '|')"
fi
# DW-596: a script whose stack passed only on its second attempt left the first attempt's evidence in its OCD_STACK_NOTES file (a
# script, like short-today.test.sh, that sends the stack's output elsewhere and fails on attempt=2 without its evidence): the notes are printed under its "=="
# line and the run fails naming the script. A script that leaves no note costs nothing.
out=$(cd "$tmp/sessions-n" && FAKE_NOTE=1 TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
rc=$?
after=$(printf '%s\n' "$out" | sed -n '/^== ci\/tier2\/zz.test.sh$/,$p')
if [ "$rc" -eq 1 ] && printf '%s\n' "$after" | sed -n '2,5p' | tr '\n' '|' | grep -qF 'the script ran|install.sh exited 1 after 3 s|install says no #1|Container: state exited, health none|' \
  && printf '%s\n' "$after" | grep -qx "FAIL tier 2: ci/tier2/zz.test.sh: a stack's install passed only on its second attempt"; then
  pass "a script's notes are printed under its == line and fail the tier, naming the script"
else
  fail "notes through ci/tier.sh: rc $rc: $(printf '%s\n' "$after" | head -n 8 | tr '\n' '|')"
fi
# Each script has its own notes file: the script that ran after the noting one is neither blamed nor shown the note.
if printf '%s\n' "$out" | grep -qx 'PASS tier 2: ci/tier2/zzz.test.sh' && ! printf '%s\n' "$out" | grep -q 'FAIL tier 2: ci/tier2/zzz.test.sh' \
  && [ "$(printf '%s\n' "$out" | grep -c 'install says no #1')" = 1 ]; then
  pass "a script that ran after the noting one is not blamed, and the note is printed once"
else
  fail "notes isolation through ci/tier.sh: $(printf '%s\n' "$out" | tail -n 8 | tr '\n' '|')"
fi
out=$(cd "$tmp/sessions-n" && TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && ! printf '%s\n' "$out" | grep -q 'passed only on its second attempt' && printf '%s\n' "$out" | grep -qx 'PASS tier 2: ci/tier2/zz.test.sh'; then
  pass "a script that leaves no note passes and prints no note line"
else
  fail "no notes through ci/tier.sh: rc $rc: $(printf '%s\n' "$out" | tail -n 5 | tr '\n' '|')"
fi
# A script that exits non-zero fails the tier, alone and with a note beside it.
for note in "" 1; do
  out=$(cd "$tmp/sessions-n" && FAKE_EXIT=1 FAKE_NOTE="$note" TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx 'FAIL tier 2: ci/tier2/zz.test.sh exited non-zero' && ! printf '%s\n' "$out" | grep -qx 'PASS tier 2: ci/tier2/zz.test.sh' \
    && { [ -z "$note" ] || printf '%s\n' "$out" | grep -qx "FAIL tier 2: ci/tier2/zz.test.sh: a stack's install passed only on its second attempt"; }; then
    pass "a script that exits non-zero fails the tier (${note:+with a note, }rc 1)"
  else
    fail "a script that exits non-zero (note '${note}'): rc $rc: $(printf '%s\n' "$out" | tail -n 6 | tr '\n' '|')"
  fi
done
# The tier's own stack failing twice: the run prints both attempts' evidence, the first attempt's included, not only the last lines.
out=$(cd "$tmp/sessions-t2" && FAKE_ATTEMPT=twice TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL tier 2: ci/stack.sh up exited 1: The install failed twice, each time on a new volume\.$' \
  && printf '%s\n' "$out" | grep -qx 'install says no #1' && printf '%s\n' "$out" | grep -qx 'install says no #2' && printf '%s\n' "$out" | grep -qx 'log line 2'; then
  pass "the tier's own stack failing twice: both attempts' evidence is printed, the first attempt's included"
else
  fail "the tier's own stack failing twice: rc $rc: $(printf '%s\n' "$out" | head -n 14 | tr '\n' '|')"
fi
out=$(cd "$tmp/sessions-a0" && FAKE_ATTEMPT=none TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL tier 2: the stack's install did not pass on its first attempt (attempt=none)"; then
  pass "a stack whose up prints no attempt= line fails the tier"
else
  fail "no attempt= line through ci/tier.sh: rc $rc: $(printf '%s\n' "$out" | head -n 4 | tr '\n' '|')"
fi

# Story 33.10: the disk line before the first class and before each script, in that order, every call naming the tier's own stack, and
# the fake's answer printed as it is.
fresh_n() { # fresh_n <env assignments, may be none> --: runs the whole tier 2 in a fresh copy of the two-script tree (a log of its own): sets out, rc and fresh_dir
  local d
  d=$(mktemp -d "$tmp/fresh.XXXXXX")
  cp -R "$tmp/sessions-n/ci" "$tmp/sessions-n/src" "$d/"
  mkdir "$d/log"
  fresh_dir=$d
  local envs=()
  while [ "$1" != -- ]; do envs+=("$1"); shift; done
  out=$(cd "$d" && env ${envs[@]+"${envs[@]}"} TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
  rc=$?
}
fresh_n --
disk_text='docker 10% used, 50000 MB free; tmp 20% used, 9000 MB free; memory 4000 MB available; images 1GB, containers 2GB, volumes 3GB, build cache 4GB'
n_first=$(printf '%s\n' "$out" | grep -nxF "tier 2: disk before the first class: $disk_text" | head -n 1 | cut -d: -f1)
n_run=$(printf '%s\n' "$out" | grep -nxF "== ci/tier2/zz.test.sh" | head -n 1 | cut -d: -f1)
n_disk1=$(printf '%s\n' "$out" | grep -nxF "tier 2: disk before ci/tier2/zz.test.sh: $disk_text" | head -n 1 | cut -d: -f1)
n_run2=$(printf '%s\n' "$out" | grep -nxF "== ci/tier2/zzz.test.sh" | head -n 1 | cut -d: -f1)
n_disk2=$(printf '%s\n' "$out" | grep -nxF "tier 2: disk before ci/tier2/zzz.test.sh: $disk_text" | head -n 1 | cut -d: -f1)
if [ "$rc" -eq 0 ] && [ -n "$n_first" ] && [ -n "$n_disk1" ] && [ -n "$n_disk2" ] && [ "$n_first" -lt "$n_disk1" ] && [ "$n_disk1" -lt "$n_run" ] && [ "$n_run" -lt "$n_disk2" ] && [ "$n_disk2" -lt "$n_run2" ] \
  && [ "$(grep -c '^disk ' "$fresh_dir/log.calls")" = 3 ] && [ "$(grep '^disk ' "$fresh_dir/log.calls" | sort -u)" = "disk --name tier2" ]; then
  pass "a disk line comes before the first class and before each script, from the stack tier2"
else
  fail "the disk lines: rc $rc, lines $n_first $n_disk1 $n_run $n_disk2 $n_run2: $(printf '%s\n' "$out" | grep 'disk' | head -n 4 | tr '\n' '|')"
fi
# Prune: once after each script, its line printed after the script's own result.
if printf '%s\n' "$out" | grep -qx 'tier 2: after ci/tier2/zz.test.sh: prune=skipped' && printf '%s\n' "$out" | grep -qx 'tier 2: after ci/tier2/zzz.test.sh: prune=skipped' \
  && [ "$(grep -cx 'prune' "$fresh_dir/log.calls")" = 2 ]; then
  pass "prune is called once after each script and its line is printed"
else
  fail "the prune lines: $(printf '%s\n' "$out" | grep 'prune' | tr '\n' '|') calls $(grep -c prune "$fresh_dir/log.calls")"
fi
fresh_n FAKE_PRUNE=done --
if printf '%s\n' "$out" | grep -qx 'tier 2: after ci/tier2/zz.test.sh: prune=done'; then pass "the prune line is the one stack.sh printed (prune=done)"; else fail "prune=done not printed: $(printf '%s\n' "$out" | grep prune | tr '\n' '|')"; fi
# A leftover stack: the script started a and b through the fake up (recorded in OCD_STACK_STARTED); ls still lists a, not b. a is
# named and removed with down --dir, b is neither named nor removed, nothing else is removed, and the run passes.
fresh_n FAKE_LEAVE="a b" FAKE_LS="a" --
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qx 'tier 2: ci/tier2/zz.test.sh left the stack ocd-fake-a: removed' && ! printf '%s\n' "$out" | grep -q 'ocd-fake-b' \
  && [ "$(grep -c '^down ' "$fresh_dir/log.calls")" = 2 ] && grep -qx 'down --dir /left/a' "$fresh_dir/log.calls" && ! grep -q '/left/b' "$fresh_dir/log.calls" \
  && grep -qx 'down --name tier2' "$fresh_dir/log.calls" && printf '%s\n' "$out" | grep -qx 'PASS tier 2: ci/tier2/zz.test.sh' && ! printf '%s\n' "$out" | grep -q '^FAIL'; then
  pass "a stack a script left (still listed) is named and removed with down --dir, a stack that is gone is not, and the run passes"
else
  fail "a leftover stack: rc $rc: $(printf '%s\n' "$out" | grep 'left\|FAIL' | tr '\n' '|') calls $(tr '\n' '|' < "$fresh_dir/log.calls" | cut -c 1-400)"
fi
# No script leaves a stack: no leftover line and the tier's own stack is the only one taken down.
fresh_n --
if ! printf '%s\n' "$out" | grep -q 'left the stack' && [ "$(grep -c '^down ' "$fresh_dir/log.calls")" = 1 ] && ! grep -q '^ls' "$fresh_dir/log.calls"; then
  pass "a run whose scripts start no stack prints no leftover line, removes only its own stack and does not list the projects"
else
  fail "no leftover: $(printf '%s\n' "$out" | grep 'left' | tr '\n' '|') calls $(tr '\n' '|' < "$fresh_dir/log.calls" | cut -c 1-300)"
fi

# A failed unit test is named in the output: the generated session (typed into a terminal, so every block on one line) asks for the failed
# methods and their failed asserts, and a run
# whose session answers failed methods (RES unit 2 0 3 3 1, with eleven method lines and an assert line) exits 1 and prints every
# one of them after the FAIL line.
if grep -q 'RES method' "$dir"/log/session-*.cos && grep -q 'RES assert' "$dir"/log/session-*.cos && grep -q 'TestAssert WHERE TestMethod = ? AND Status = 0' "$dir"/log/session-*.cos \
  && ! grep -qE '[{][[:space:]]*$' "$dir"/log/session-*.cos; then
  pass "the unit session asks for each failed method and its failed asserts, with constant SQL, and no block spans lines"
else
  fail "the unit session does not ask for the failed methods and asserts"
fi
if grep -qF 'Write !, "RES failed ", bad.c, " ", $Extract($Translate(bad.e, $Char(13, 10), "  "), 1, 2000) }' "$dir"/log/session-*.cos; then
  pass "the unit session prints a failed class's text on one line, cut at 2,000 characters"
else
  fail "the unit session does not print a failed class's text cut at 2,000 characters on one line"
fi
if grep -qF '$Extract($Translate(badm.ed, $Char(13, 10), "  "), 1, 2000)' "$dir"/log/session-*.cos \
  && grep -qF '$Extract($Translate(asserts.Description, $Char(13, 10), "  "), 1, 2000) } }' "$dir"/log/session-*.cos; then
  pass "the unit session prints a failed method's text and a failed assert's text on one line each, cut at 2,000 characters"
else
  fail "the unit session does not print a failed method's or assert's text cut at 2,000 characters"
fi
out=$(cd "$tmp/sessions-u" && FAKE_UNITFAIL=1 FAKE_TIMING=1 TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
rc=$?
timing_failed=$(printf '%s\n' "$out" | grep -c '^RES timing ')
after=$(printf '%s\n' "$out" | sed -n '/^FAIL unit tests: /,$p')
if [ "$rc" -eq 1 ] && printf '%s\n' "$after" | grep -qx 'RES method OcuDocket.Test.ZzAATest:TestOne ERROR #5001: a method error text' \
  && printf '%s\n' "$after" | grep -qx 'RES assert OcuDocket.Test.ZzAATest:TestOne AssertEquals the totals differ: 1 and 2' \
  && [ "$(printf '%s\n' "$after" | grep -c '^RES method ')" -eq 11 ]; then
  pass "a failed unit test exits 1 and prints every failed method (11, not cut at 10) and its assertion text after the FAIL line"
else
  fail "a failed unit test through ci/tier.sh: rc $rc: $(printf '%s\n' "$out" | tail -n 6 | tr '\n' '|')"
fi
if [ "$timing_failed" -eq 2 ]; then pass "a failed unit run prints its two timing lines as well"; else fail "a failed unit run printed $timing_failed timing lines, not 2"; fi
# Story 33.1 and 33.4: the unit session asks for the logged seconds, for the teardown's uncompleted analyses and for the kept errors
# of the product's status check in constant SQL (no value in the text), and prints each row as RES timing or RES teardown by whether
# it holds _seconds=.
timed_line=$(grep -h '^Set timed = ' "$tmp"/sessions-u/log/session-*.cos | head -n 1)
timed_write=$(grep -h -A1 '^Set timed = ' "$tmp"/sessions-u/log/session-*.cos | grep -h '^While timed' | head -n 1)
if printf '%s\n' "$timed_line" | grep -qF "AND ta.Action = 'LogMessage' AND (ta.Description [ '_seconds=' OR ta.Description [ ' uncompleted analysis(es)' OR ta.Description [ 'status check answered an error') ORDER BY ta.ID\", first)" \
  && printf '%s\n' "$timed_line" | grep -q 'first)$' && [ "$(printf '%s' "$timed_line" | tr -cd '?' | wc -c | tr -d ' ')" = 1 ] && ! printf '%s\n' "$timed_line" | grep -q '" _ ' \
  && printf '%s\n' "$timed_write" | grep -qF '$Select(timed.d [ "_seconds=": "RES timing ", 1: "RES teardown ")'; then
  pass "the unit session asks for the LogMessage rows that hold _seconds=, an uncompleted analysis(es) or a status check error, with constant SQL, and prints each as a timing or a teardown line"
else
  fail "the unit session does not ask for the LogMessage rows that hold _seconds=, uncompleted analysis(es) or a status check error: $timed_line"
fi
out=$(cd "$tmp/sessions-u" && FAKE_TIMING=1 TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qx 'RES timing OcuDocket.Test.ZzAATest:TestOne executor_172_applied_seconds=1.747 executor_172_putback_seconds=2.372' \
  && printf '%s\n' "$out" | grep -qx 'RES timing OcuDocket.Test.ZzBBTest:TestTwo approve_outside_seconds=1.863'; then
  pass "a passing unit run prints both timing lines and exits 0"
else
  fail "a passing unit run with timing lines: rc $rc: $(printf '%s\n' "$out" | tail -n 6 | tr '\n' '|')"
fi

# DW-636: a teardown line is printed in the order the session answered it (the fake answers it between its two timing lines),
# before the unit tests' PASS line on a passing run and before the FAIL line on a failing one.
out=$(cd "$tmp/sessions-u" && FAKE_TEARDOWN=1 FAKE_TIMING=1 TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
rc=$?
tline='RES teardown OcuDocket.Test.ZzAATest:TestOne OcuDocket.Test.ZzAATest TestOne: ended 1 uncompleted analysis(es) of the issue zz-issue-1'
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qxF "$tline" \
  && printf '%s\n' "$out" | awk -v t="$tline" '/^RES timing / { if (!f) f = NR; l = NR } $0 == t { s = NR } /^PASS unit tests: / { p = NR } END { exit !(f && f < s && s < l && l < p) }'; then
  pass "a passing run prints the teardown line where the session answered it, between the two timing lines, and all three before the PASS line of the unit tests"
else
  fail "a passing run with a teardown line: rc $rc: $(printf '%s\n' "$out" | tail -n 8 | tr '\n' '|')"
fi
out=$(cd "$tmp/sessions-u" && FAKE_TEARDOWN=1 FAKE_UNITFAIL=1 TMPDIR="$tmp" bash ci/tier.sh 2 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qxF "$tline" \
  && printf '%s\n' "$out" | awk -v t="$tline" '$0 == t { s = NR } /^FAIL unit tests: / { f = NR } END { exit !(s && s < f) }'; then
  pass "a failing run prints the teardown line before the FAIL line of the unit tests"
else
  fail "a failing run with a teardown line: rc $rc: $(printf '%s\n' "$out" | tail -n 8 | tr '\n' '|')"
fi
# DW-636: the phrase the timing query selects is the one that the two teardowns log (ShippingRuleCase.EndRunning and
# DecisionPlanCase.EndRaised), so that a reworded teardown fails here instead of dropping its line from every tier 2 log.
said=""
for cls in Api/ShippingRuleCase Flow/DecisionPlanCase; do
  grep -qF '" uncompleted analysis(es) of the issue "' "$root/src/OcuDocket/Test/$cls.cls" || said="$said $cls"
done
grep -qF "\": the product's status check answered an error \"" "$root/src/OcuDocket/Test/Api/ShippingRuleCase.cls" || said="$said Api/ShippingRuleCase:KeptLine"
if grep -qF "OR ta.Description [ ' uncompleted analysis(es)' OR ta.Description [ 'status check answered an error')" "$root/ci/tier.sh" && [ -z "$said" ]; then
  pass "the teardown phrases that the timing query selects are the ones ShippingRuleCase and DecisionPlanCase log"
else
  fail "the teardown phrases of the timing query are not the ones the teardowns log (not in:${said:- ci/tier.sh})"
fi

# Story 33.4, DW-635: the parts of tier 2. First the lists, on a copy of the shipped tree: part 1 holds the odd sorted positions of the
# classes and of the scripts, part 2 the even ones, no line is in both, and together they are the whole list, counts included.
whole=$(bash "$root/ci/tier.sh" 2 --list --from "$base" 2>&1)
p1=$(bash "$root/ci/tier.sh" 2 --list --part 1 --from "$base" 2>&1)
p2=$(bash "$root/ci/tier.sh" 2 --list --part 2 --from "$base" 2>&1)
items() { grep -E '^(class|script) ' | sort; }
odd_even() { # odd_even <1|2> <list>: the classes, then the scripts, at the odd (1) or even (2) positions of the list's own order
  printf '%s\n' "$2" | grep '^class ' | awk -v p="$1" 'NR % 2 == p % 2'
  printf '%s\n' "$2" | grep '^script ' | awk -v p="$1" 'NR % 2 == p % 2'
}
n_of() { printf '%s\n' "$1" | sed -n "s/^tier 2 lists: \([0-9]*\) classes, \([0-9]*\) methods, \([0-9]*\) scripts\$/\\$2/p"; }
c_of() { printf '%s\n' "$1" | sed -n 's/^count=//p'; }
overlap=$({ printf '%s\n' "$p1" | items; printf '%s\n' "$p2" | items; } | sort | uniq -d | wc -l | tr -d ' ')
union_ok=0
[ "$({ printf '%s\n' "$p1" | items; printf '%s\n' "$p2" | items; } | sort)" = "$(printf '%s\n' "$whole" | items)" ] && union_ok=1
shape_ok=0
[ "$(printf '%s\n' "$p1" | grep -E '^(class|script) ')" = "$(odd_even 1 "$whole")" ] && [ "$(printf '%s\n' "$p2" | grep -E '^(class|script) ')" = "$(odd_even 2 "$whole")" ] && shape_ok=1
sums_ok=0
if [ "$(( $(n_of "$p1" 1) + $(n_of "$p2" 1) ))" = "$(n_of "$whole" 1)" ] && [ "$(( $(n_of "$p1" 2) + $(n_of "$p2" 2) ))" = "$(n_of "$whole" 2)" ] \
  && [ "$(( $(n_of "$p1" 3) + $(n_of "$p2" 3) ))" = "$(n_of "$whole" 3)" ] && [ "$(( $(c_of "$p1") + $(c_of "$p2") ))" = "$(c_of "$whole")" ] \
  && [ "$(c_of "$p1")" = "$(( $(n_of "$p1" 1) + $(n_of "$p1" 3) ))" ] && [ "$(c_of "$p2")" = "$(( $(n_of "$p2" 1) + $(n_of "$p2" 3) ))" ]; then sums_ok=1; fi
if [ "$overlap" = 0 ] && [ "$union_ok" = 1 ] && [ "$shape_ok" = 1 ] && [ "$sums_ok" = 1 ] && [ "$(n_of "$p1" 1)" -gt 0 ] && [ "$(n_of "$p2" 1)" -gt 0 ] && [ "$(n_of "$p1" 3)" -gt 0 ] && [ "$(n_of "$p2" 3)" -gt 0 ]; then
  pass "the parts of tier 2 on the shipped tree: part 1 holds the odd sorted positions and part 2 the even ones of the classes and of the scripts, with no overlap, their union is the whole list and their counts add up ($(printf '%s\n' "$p1" | grep '^tier 2 lists'); $(printf '%s\n' "$p2" | grep '^tier 2 lists'))"
else
  fail "the parts of tier 2 on the shipped tree: $overlap lines in both, union $union_ok, positions $shape_ok, sums $sums_ok: $(printf '%s\n' "$p1" | tail -n 2 | tr '\n' '|') $(printf '%s\n' "$p2" | tail -n 2 | tr '\n' '|')"
fi

# The parts run on a fake stack (two classes, two scripts, in a fresh copy of the tree): part 2 runs the second class and the second
# script only, on the stack tier2-part2, and counts its own methods.
part_run() { # part_run <env assignments, may be none> -- <ci/tier.sh arguments>: sets out, rc and part_dir, in a fresh copy of the tree
  local d
  d=$(mktemp -d "$tmp/part.XXXXXX")
  cp -R "$tmp/sessions-n/ci" "$tmp/sessions-n/src" "$d/"
  mkdir "$d/log"
  part_dir=$d
  local envs=()
  while [ "$1" != -- ]; do envs+=("$1"); shift; done
  shift
  out=$(cd "$d" && env ${envs[@]+"${envs[@]}"} TMPDIR="$tmp" bash ci/tier.sh "$@" 2>&1)
  rc=$?
}
only_stack() { # only_stack <dir> <name>: every call of the fake stack names that stack
  [ -s "$1/log.calls" ] && [ "$(grep -vxE -e "prune" -e ".*--name $2( .*)?" "$1/log.calls")" = "" ]
}
part_run FAKE_UNITLINE='1 0 1 1 0' -- 2 --part 2
ran_sessions=$(grep -l 'DebugRunTestCase' "$part_dir"/log/session-*.cos 2> /dev/null | wc -l | tr -d ' ')
if [ "$rc" -eq 0 ] && [ "$ran_sessions" = 1 ] && grep -q 'DebugRunTestCase("OcuDocket/Test", "OcuDocket.Test.ZzBBTest"' "$part_dir"/log/session-*.cos && ! grep -q 'ZzAATest"' "$part_dir"/log/session-*.cos \
  && printf '%s\n' "$out" | grep -qx 'the second script ran' && ! printf '%s\n' "$out" | grep -qx 'the script ran' \
  && printf '%s\n' "$out" | grep -qx 'tier 2 part 2 of 2: 1 of 2 classes, 1 of 2 scripts' && printf '%s\n' "$out" | grep -qx 'PASS tier 2: 1 classes, 1 methods, 1 scripts' \
  && only_stack "$part_dir" tier2-part2; then
  pass "tier 2 --part 2 runs only the second class and the second script, on the stack tier2-part2, and prints the part line and the part's counts"
else
  fail "tier 2 --part 2: rc $rc, $ran_sessions class sessions: $(printf '%s\n' "$out" | tail -n 8 | tr '\n' '|') calls: $(tr '\n' '|' < "$part_dir/log.calls" | cut -c 1-300)"
fi
# The instance's class check still compares the whole tier, and the unit session asks for the part's classes only.
if printf '%s\n' "$out" | grep -qx 'PASS tier 2: the instance holds the 2 classes that source lists' \
  && grep -l 'RES unit' "$part_dir"/log/session-*.cos | head -n 1 | xargs grep -q "parent IN ('OcuDocket.Test.ZzBBTest')"; then
  pass "a part's instance check compares the whole tier (2 classes) and its unit session asks for the part's class only"
else
  fail "a part's instance check or unit session: $(printf '%s\n' "$out" | grep 'instance holds\|differ' | tr '\n' '|')"
fi
part_run FAKE_UNITLINE='1 0 2 2 0' -- 2 --part 1
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qx 'the script ran' && ! printf '%s\n' "$out" | grep -qx 'the second script ran' \
  && printf '%s\n' "$out" | grep -qx 'tier 2 part 1 of 2: 1 of 2 classes, 1 of 2 scripts' && printf '%s\n' "$out" | grep -qx 'PASS tier 2: 1 classes, 2 methods, 1 scripts' \
  && grep -q 'DebugRunTestCase("OcuDocket/Test", "OcuDocket.Test.ZzAATest"' "$part_dir"/log/session-*.cos && ! grep -q 'ZzBBTest"' "$part_dir"/log/session-*.cos \
  && only_stack "$part_dir" tier2-part1; then
  pass "tier 2 --part 1 runs only the first class and the first script, on the stack tier2-part1"
else
  fail "tier 2 --part 1: rc $rc: $(printf '%s\n' "$out" | tail -n 8 | tr '\n' '|')"
fi
# The verdict counts the part's methods: a session that answers the whole tier's totals (2 classes, 3 methods) fails a part of 1 class.
part_run -- 2 --part 2
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL unit tests: 2 of 1 classes have a test case'; then
  pass "a part's verdict counts the part's classes and methods: the whole tier's totals fail it"
else
  fail "a part answered with the whole tier's totals: rc $rc: $(printf '%s\n' "$out" | tail -n 4 | tr '\n' '|')"
fi
# No --part is the whole tier on the stack tier2, with no part line.
part_run -- 2
if [ "$rc" -eq 0 ] && only_stack "$part_dir" tier2 && ! printf '%s\n' "$out" | grep -q 'part [12] of 2' && printf '%s\n' "$out" | grep -qx 'PASS tier 2: 2 classes, 3 methods, 2 scripts'; then
  pass "tier 2 with no --part runs the whole tier on the stack tier2 and prints no part line"
else
  fail "tier 2 with no --part: rc $rc: $(printf '%s\n' "$out" | tail -n 4 | tr '\n' '|')"
fi
# A bad part is a usage error that starts nothing (the fake stack is not called).
for args in "2 --part 0" "2 --part 3" "2 --part x" "2 --part" "2 --part 1 --part 2" "3 --part 1" "3 --list --part 2"; do
  part_run -- $args
  if [ "$rc" -eq 2 ] && [ ! -e "$part_dir/log.calls" ] && printf '%s\n' "$out" | grep -qx 'usage: ci/tier.sh 2|3 \[--from DIR\] \[--list\] \[--part 1|2\]'; then
    pass "usage error: ci/tier.sh $args exits 2 with the usage line and starts no stack"
  else
    fail "usage error: ci/tier.sh $args: rc $rc: $out"
  fi
done

# DW-192: ci/tier3/listed-install.test.sh reads attempt= from the up of its own stack. OCD_TIER_ROOT is a fake tree whose ci/stack.sh
# answers `info` with a folder that holds a docker-compose.yml, `up` as above, `session` with nothing and `ls` with nothing;
# docker is a fake that succeeds and prints nothing. The rest of the script's checks fail on the empty answers; only the attempt row is read.
ldir=$tmp/listed-root
mkdir -p "$ldir/ci" "$ldir/src" "$ldir/release" "$tmp/listed-bin"
printf 'services: {}\n' > "$ldir/docker-compose.yml"
mkdir -p "$ldir/data"
cp "$root/ci/storm-checks.sh" "$ldir/ci/storm-checks.sh"
printf '[]\n' > "$ldir/data/weather-sample-readings.json"
cat > "$ldir/ci/stack.sh" <<'FAKE'
#!/usr/bin/env bash
root=$(cd "$(dirname "$0")/.." && pwd)
case $1 in
  info) printf 'project=ocd-fake\ndir=%s\nport=1\nurl=http://127.0.0.1:1/ocudocket/api\n' "$root"; exit 0 ;;
  up)
    if [ "${FAKE_ATTEMPT:-1}" = 2 ]; then printf 'The install failed on its first attempt and passed on its second, on a new volume and port 1. First attempt:\ninstall says no #1\n' >&2; fi
    printf 'project=ocd-fake\ndir=%s\nport=1\nurl=http://127.0.0.1:1/ocudocket/api\nattempt=%s\n' "$root" "${FAKE_ATTEMPT:-1}"
    exit 0 ;;
  session) cat > /dev/null; exit 0 ;;
  *) exit 0 ;;
esac
FAKE
printf '#!/usr/bin/env bash\nexit 0\n' > "$tmp/listed-bin/docker"
chmod +x "$tmp/listed-bin/docker"
printf '#!/usr/bin/env bash\nprintf 200\n' > "$tmp/listed-bin/curl"
chmod +x "$tmp/listed-bin/curl"
listed_run() {
  out=$(cd "$tmp" && env FAKE_ATTEMPT="$1" OCD_TIER_STACK=fake OCD_TIER_ROOT="$ldir" TMPDIR="$tmp" PATH="$tmp/listed-bin:$PATH" bash "$root/ci/tier3/listed-install.test.sh" 2>&1 < /dev/null)
  rc=$?
}
# The other checks fail the same way in both runs, so the attempt check's own count is listed_fails at attempt=2 less that at attempt=1.
listed_run 1
out1=$out
n1=$(printf '%s\n' "$out1" | sed -n 's/^listed_fails=//p' | tail -n 1)
listed_run 2
n2=$(printf '%s\n' "$out" | sed -n 's/^listed_fails=//p' | tail -n 1)
if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -qx "FAIL install: the stack's install did not pass on its first attempt (attempt=2)" && printf '%s\n' "$out" | grep -qx 'install says no #1' \
  && [ -n "$n1" ] && [ -n "$n2" ] && [ "$n2" -ge 1 ] && [ "$n2" -eq $((n1 + 1)) ]; then
  pass "listed-install: an up that passed on its second attempt (attempt=2) fails with the first attempt's lines and a non-zero exit, and counts one more failure (listed_fails $n2 against $n1 at attempt=1)"
else
  fail "listed-install with attempt=2: rc $rc, listed_fails '$n2' against '$n1' at attempt=1: $(printf '%s\n' "$out" | head -n 8 | tr '\n' '|')"
fi
if printf '%s\n' "$out1" | grep -q '^PASS install: ci/stack.sh up exited 0' && ! printf '%s\n' "$out1" | grep -q 'did not pass on its first attempt'; then
  pass "listed-install: attempt=1 prints no attempt FAIL line"
else
  fail "listed-install with attempt=1: $(printf '%s\n' "$out1" | head -n 8 | tr '\n' '|')"
fi

# The consumers find the first attempt's lines by the start of the stderr line that ci/stack.sh writes on a second-attempt pass (and
# ci/tier.sh both attempts' lines by the start of the line it writes after two failures), and
# the fakes above print that line: they must all hold the same start.
key='The install failed on its first attempt'
twice_key='The install failed twice'
if grep -qF "echo \"$key and passed on its second, on a new volume and port \$port (project \$project). First attempt:\"" "$root/ci/stack.sh" \
  && grep -qF "echo \"$twice_key, each time on a new volume (project \$project).\"" "$root/ci/stack.sh" && grep -qF "/^$twice_key/" "$root/ci/tier.sh" \
  && grep -qF "/^$key/" "$root/ci/tier.sh" && grep -qF "/^$key/" "$root/ci/tier3/listed-install.test.sh" \
  && grep -qF "/^$key/" "$root/ci/tier3/settled-reset.test.sh" && grep -qF "/^$key/" "$root/ci/tier3/remove-expired-stock.test.sh"; then
  pass "ci/tier.sh, listed-install.test.sh, settled-reset.test.sh and remove-expired-stock.test.sh look for the start of the line that ci/stack.sh writes on a second-attempt pass"
else
  fail "the second-attempt line of ci/stack.sh and the start that ci/tier.sh, listed-install.test.sh, settled-reset.test.sh and remove-expired-stock.test.sh look for differ"
fi

# Story 33.10, the unstage helper of the tier 3 scripts: ci/tier3/unstage.sh holds unstage_cleanup, which the traps of approve,
# confirm, minimum-days and web-jobs call. Against a fake `session` that answers the Unstage status, an ok answer prints nothing and
# returns 0, an error prints the FAIL line with the error text and the <prefix>_cleanup_fails=1 line and returns 1, and no answer prints
# `no answer` the same way; the session is sent the Unstage call of the flow class; and each of the four scripts sources the helper and
# calls it with its label and prefix, keeping a failed script's own exit code.
unstage_run() {
  FAKE_UNSTAGE="$1" bash -c '
    session() { local lines; lines=$(cat); printf "%s\n" "$lines" > "$UNSTAGE_SENT"; [ -n "$FAKE_UNSTAGE" ] && echo "RES unstaged $FAKE_UNSTAGE"; true; }
    flow=Zz.FlowClass
    . "$1/ci/tier3/unstage.sh"
    unstage_cleanup "web jobs" web_jobs
    echo "rc=$?"' _ "$root"
}
export UNSTAGE_SENT="$tmp/unstage-sent.txt"
out_ok=$(unstage_run ok)
out_err=$(unstage_run "ERROR #5001: zz recycle failed")
out_none=$(unstage_run "")
if [ "$out_ok" = "rc=0" ]; then pass "unstage_cleanup: an ok status prints nothing and returns 0"; else fail "unstage_cleanup with ok: $out_ok"; fi
if [ "$out_err" = "$(printf '%s\n%s\n%s' 'FAIL web jobs: the cleanup did not finish quietly: ERROR #5001: zz recycle failed' 'web_jobs_cleanup_fails=1' 'rc=1')" ]; then
  pass "unstage_cleanup: an error prints the FAIL line and the cleanup_fails line and returns 1"
else
  fail "unstage_cleanup with an error: $out_err"
fi
if [ "$out_none" = "$(printf '%s\n%s\n%s' 'FAIL web jobs: the cleanup did not finish quietly: no answer' 'web_jobs_cleanup_fails=1' 'rc=1')" ]; then
  pass "unstage_cleanup: no answer fails the same way"
else
  fail "unstage_cleanup with no answer: $out_none"
fi
if grep -qF 'Set sc = ##class(Zz.FlowClass).Unstage()' "$UNSTAGE_SENT"; then pass "unstage_cleanup: the session is sent the Unstage call of the flow class"; else fail "unstage_cleanup sent: $(cat "$UNSTAGE_SENT")"; fi
unstage_users=ok
for pair in 'approve|"approve" approve' 'confirm|"confirm" confirm' 'minimum-days|"minimum days" minimum_days' 'web-jobs|"web jobs" web_jobs'; do
  script=${pair%%|*}; call=${pair#*|}
  f="$root/ci/tier3/$script.test.sh"
  if ! grep -qF '. "$root/ci/tier3/unstage.sh"' "$f" || ! grep -qF "unstage_cleanup $call || { [ \"\$rc\" = 0 ] && rc=1; }" "$f"; then unstage_users="$unstage_users $script"; fi
done
if [ "$unstage_users" = ok ]; then pass "approve, confirm, minimum-days and web-jobs source the helper and keep the script's own exit code"; else fail "the helper's callers differ in: ${unstage_users#ok }"; fi

# Usage errors.
for args in "" "4" "1 --list" "2 --bogus" "2 3" "2 --from" "2 --from $tmp/nowhere --list"; do
  out=$(bash "$root/ci/tier.sh" $args 2>&1)
  rc=$?
  if [ "$rc" -eq 2 ]; then pass "usage error: ci/tier.sh $args exits 2"; else fail "usage error: ci/tier.sh $args: rc $rc: $out"; fi
done

[ "$fails" -eq 0 ]
