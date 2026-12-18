#!/usr/bin/env bash
# Tier 1, hermetic (QA, Story 1.13): the judging functions of ci/install-tier/lib.sh and license.sh that the demo, license and --bi port rows depend on,
# run on fixtures with no stack and no Docker. The tier's stack runs show these rows green; this test shows each one can also go red.
# Pins:
#   - accounts_check local: the image's nine accounts with sam and ocudocket_service only, every other password changed before the
#     service account's creation, no rule, the wrong-password limit 5; each departure is named;
#   - accounts_check demo: the image's nine accounts with demo and ocudocket_service only (no sam), a password changed during the
#     install for every account but CSPSystem, _Ensemble and irisowner (ruling U-31), none for CSPSystem, demo with roles exactly
#     OcuDocket_User, enabled, no forced change and the full name Demo visitor, the limit 0 and the rule on; the control's own account
#     is ignored;
#   - lu_settle: three equal numeric readings end it; a reading that is not a number starts the count again; 30 readings with no
#     three equal fail with the holders printed;
#   - lu_rise and lu_verdict: a unit held by the account under test fails the row, a rise held by another identity passes with the
#     holder printed, a rise that no new holder explains fails, a reading that is not a number fails;
#   - lu_control_seen (DW-170): the control's sample passes when it holds an <account>@... holder that the baseline sample did not hold
#     and the units rose by at least 1, whatever else is new (_SYSTEM is named on the line, never a failure); no such holder, no rise,
#     a holder the baseline already held, a name that only begins with the account's and a reading that is not a number fail;
#   - lu_active (DW-170): the sum of the units of the holders that are not in Grace; lu_control_seen judges active units, and a new
#     <account>@ holder in Grace is not the control's unit (the Epic 27 smoke: a Grace unit expiring as the control's unit arrives);
#     lu_rise keeps each holder's type and treats a holder that was in Grace and is active again as new; lu_anon_verdict (the --screen
#     row): a new holder of type CSP or in Grace fails, named, any other new holder (the sampler's own _SYSTEM@127.0.0.1) passes named,
#     a rise no new holder explains fails; lu_control prints lu_control_released_seconds=; lu_baseline prints the larger of the settled
#     units and the baseline sample's active units, and nothing when either was not read;
#   - installer_text: a message parameter is read from Installer, Figures or AfterInstall, whichever declares it; --figure wraps it;
#     a parameter no class declares, or one of a class file the tree does not hold, prints its name and exits 1;
#   - port_published and bi_ports_ok (the --bi case's port 1972 row): a host mapping to the container port is published, whatever its
#     address (IPv4 or IPv6 alone), as a range, over udp, on a later line or after a space; an exposed 1972/tcp with no host mapping,
#     the local listing and the hosted runner's two-line listing are not, nor an empty listing, a bare number, a port below or beside
#     1972, or a 1972 that is only the host side of a mapping; bi_ports_ok also needs the web port's mapping; bi.sh's row calls it;
#   - no file of the repository (the planning files included) holds a generated password in the demo form, and neither the story's
#     files, the addendum, the planning records and the Story 1.7 spec that restate the image's accounts nor the handoff holds a word
#     the project keeps out of public text; the addendum, those records and the handoff hold none of the phrases of the reason pattern
#     either.
# The functions are cut out of ci/install-tier/lib.sh (the license-unit ones, lu_*, out of license.sh) by name, so a change there is what this file runs. Needs bash and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tier=${OCD_TIER_SCRIPT:-$root/ci/install-tier/lib.sh}
license=${OCD_LICENSE_SCRIPT:-$root/ci/install-tier/license.sh}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-tier-checks.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# cut <function name>: the text of that function in the tier script, from its first line to the first line that is only "}".
cut_function() { awk -v name="$1" '$0 == name "() {" { on = 1 } on { print } on && $0 == "}" { exit }' "$tier"; }
# cut_license <function name>: the same for a license-unit function, which is in ci/install-tier/license.sh (sourced by lib.sh).
cut_license() { awk -v name="$1" '$0 == name "() {" { on = 1 } on { print } on && $0 == "}" { exit }' "$license"; }

if [ -z "$(cut_function accounts_check)" ]; then
  fail "accounts_check is not in ci/install-tier/lib.sh"
fi
for name in lu_active lu_baseline lu_settle lu_rise lu_verdict lu_control_seen lu_anon_verdict lu_holds; do
  if [ -z "$(cut_license "$name")" ]; then
    fail "$name is not in ci/install-tier/license.sh"
  fi
done
[ "$fails" -eq 0 ] || exit 1

# The functions, with a fake pass, fail, sleep and sampler. The sampler's readings come one per call from the file $SEQ, counted in
# $tmp/n (the calls run in subshells, so the count lives in a file).
{
  cut_function accounts_check
  cut_license lu_active
  cut_license lu_baseline
  cut_license lu_settle
  cut_license lu_rise
  cut_license lu_verdict
  cut_license lu_control_seen
  cut_license lu_anon_verdict
  cut_license lu_holds
  cat <<'EOS'
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; }
sleep() { :; }
lu_read() {
  n=$(cat "$COUNT" 2>/dev/null || echo 0)
  n=$((n + 1))
  echo "$n" > "$COUNT"
  sed -n "${n}p" "$SEQ"
}
lu_holders() { echo "ocdcontrol@10.0.0.9 1"; }
EOS
} > "$tmp/functions.sh"

# ---- accounts_check ---------------------------------------------------------------------------------------------------------------
image="Admin CSPSystem IAM SuperUser UnknownUser _Ensemble _PUBLIC _SYSTEM irisowner"

# local_lines: a local install's accounts_lines output. demo_lines: a demo install's.
local_lines() {
  for a in $image; do echo "RES acct $a|-500000|-500000|%All|1|0|"; done
  echo "RES acct sam|0|0|OcuDocket_User|1|0|Sam"
  echo "RES acct ocudocket_service|0|0|OcuDocket_Api|1|0|"
  echo "RES system 5|"
}
demo_lines() {
  for a in $image; do
    case $a in
      CSPSystem | _Ensemble | irisowner) echo "RES acct $a|-500000|-500000|%All|1|0|" ;;
      *) echo "RES acct $a|40|40|%All|1|0|" ;;
    esac
  done
  echo "RES acct demo|10|10|OcuDocket_User|1|0|Demo visitor"
  echo "RES acct ocudocket_service|0|0|OcuDocket_Api|1|0|"
  echo "RES system 0|Check^OcuDocket.PasswordRule"
}

# check <mode> <file>: runs accounts_check; prints "rc=<n> <reason>".
check() {
  out=$(bash -c '. "$1"; accounts_check "$2" "$3"' _ "$tmp/functions.sh" "$1" "$2" 2>&1)
  echo "rc=$? $out"
}

# expect <label> <mode> <fixture-file> <rc> <text the reason holds, or empty>
expect() {
  got=$(check "$2" "$3")
  case $got in
    "rc=$4"*)
      if [ -z "$5" ] || printf '%s' "$got" | grep -qF -- "$5"; then pass "accounts_check $1"; else fail "accounts_check $1: the reason is '$got', not one holding '$5'"; fi
      ;;
    *) fail "accounts_check $1: read '$got', wanted rc=$4" ;;
  esac
}

local_lines > "$tmp/l-good.txt"
expect "local: a clean local install holds" local "$tmp/l-good.txt" 0 ""
sed 's/^RES acct Admin|-500000/RES acct Admin|100/' "$tmp/l-good.txt" > "$tmp/l-changed.txt"
expect "local: a password changed after the service account's creation is named" local "$tmp/l-changed.txt" 1 "Admin has a password changed at or after the service account's creation"
sed 's/^RES system 5|/RES system 0|/' "$tmp/l-good.txt" > "$tmp/l-limit.txt"
expect "local: a wrong-password limit that is not 5 is named" local "$tmp/l-limit.txt" 1 "wrong-password limit"
sed 's/^RES system 5|/RES system 5|Check^OcuDocket.PasswordRule/' "$tmp/l-good.txt" > "$tmp/l-rule.txt"
expect "local: a password rule that is on is named" local "$tmp/l-rule.txt" 1 "wrong-password limit"
{ cat "$tmp/l-good.txt"; echo "RES acct demo|10|10|OcuDocket_User|1|0|Demo visitor"; } > "$tmp/l-demo.txt"
expect "local: an account demo is named" local "$tmp/l-demo.txt" 1 "the accounts are"
grep -v '^RES acct sam' "$tmp/l-good.txt" > "$tmp/l-nosam.txt"
expect "local: a missing account sam is named" local "$tmp/l-nosam.txt" 1 "the accounts are"
grep -v '^RES system' "$tmp/l-good.txt" > "$tmp/l-nosys.txt"
expect "local: security settings that were not read are named" local "$tmp/l-nosys.txt" 1 "were not read"
{ cat "$tmp/l-good.txt"; echo "RES acct ocdcontrol|10|10|OcuDocket_User|1|0|Control"; } > "$tmp/l-control.txt"
expect "local: the license control's account is ignored" local "$tmp/l-control.txt" 0 ""

demo_lines > "$tmp/d-good.txt"
expect "demo: a clean demo install holds" demo "$tmp/d-good.txt" 0 ""
{ cat "$tmp/d-good.txt"; echo "RES acct ocdcontrol|10|10|OcuDocket_User|1|0|Control"; } > "$tmp/d-control.txt"
expect "demo: the license control's account is ignored" demo "$tmp/d-control.txt" 0 ""
sed 's/^RES acct Admin|40|40/RES acct Admin|-500000|-500000/' "$tmp/d-good.txt" > "$tmp/d-admin.txt"
expect "demo: an account whose password was not changed is named" demo "$tmp/d-admin.txt" 1 "Admin has no password changed during this install"
sed 's/^RES acct IAM|40|40/RES acct IAM|?|?/' "$tmp/d-good.txt" > "$tmp/d-unknown.txt"
expect "demo: a password change time that was not read is named" demo "$tmp/d-unknown.txt" 1 "IAM has no password changed during this install"
sed 's/^RES acct CSPSystem|-500000|-500000/RES acct CSPSystem|40|40/' "$tmp/d-good.txt" > "$tmp/d-gateway.txt"
expect "demo: a password change of the web gateway's account is named" demo "$tmp/d-gateway.txt" 1 "CSPSystem has a password changed during this install"
{ grep -v '^RES acct _Ensemble' "$tmp/d-good.txt"; echo "RES acct _Ensemble|-9|-9|%All|1|0|"; } > "$tmp/d-ens.txt"
expect "demo: _Ensemble and irisowner keep the platform's stored password (ruling U-31)" demo "$tmp/d-ens.txt" 0 ""
{ cat "$tmp/d-good.txt"; echo "RES acct sam|0|0|OcuDocket_User|1|0|Sam"; } > "$tmp/d-sam.txt"
expect "demo: an account sam is named" demo "$tmp/d-sam.txt" 1 "an account sam exists"
sed 's/^RES system 0|/RES system 5|/' "$tmp/d-good.txt" > "$tmp/d-limit.txt"
expect "demo: a wrong-password limit that is not 0 is named" demo "$tmp/d-limit.txt" 1 "wrong-password limit and the rule read"
sed 's/^RES system 0|Check^OcuDocket.PasswordRule/RES system 0|/' "$tmp/d-good.txt" > "$tmp/d-rule.txt"
expect "demo: a password rule that is off is named" demo "$tmp/d-rule.txt" 1 "wrong-password limit and the rule read"
sed 's/^RES acct demo|10|10|OcuDocket_User/RES acct demo|10|10|OcuDocket_User,%Developer/' "$tmp/d-good.txt" > "$tmp/d-roles.txt"
expect "demo: a role besides OcuDocket_User on demo is named" demo "$tmp/d-roles.txt" 1 "demo reads"
sed 's/^RES acct demo|10|10|OcuDocket_User|1|0/RES acct demo|10|10|OcuDocket_User|0|0/' "$tmp/d-good.txt" > "$tmp/d-disabled.txt"
expect "demo: a disabled demo is named" demo "$tmp/d-disabled.txt" 1 "demo reads"
sed 's/^RES acct demo|10|10|OcuDocket_User|1|0/RES acct demo|10|10|OcuDocket_User|1|1/' "$tmp/d-good.txt" > "$tmp/d-force.txt"
expect "demo: a forced password change on demo is named" demo "$tmp/d-force.txt" 1 "demo reads"
sed 's/|Demo visitor$/|demo/' "$tmp/d-good.txt" > "$tmp/d-full.txt"
expect "demo: a full name other than Demo visitor is named" demo "$tmp/d-full.txt" 1 "demo reads"
grep -v '^RES acct IAM' "$tmp/d-good.txt" > "$tmp/d-missing.txt"
expect "demo: a missing account of the image is named" demo "$tmp/d-missing.txt" 1 "the accounts are"
grep -v '^RES acct demo' "$tmp/d-good.txt" > "$tmp/d-nodemo.txt"
expect "demo: a missing account demo is named" demo "$tmp/d-nodemo.txt" 1 "the accounts are"

# ---- lu_settle ----------------------------------------------------------------------------------------------------------------------
# settle <readings, one per line in $1>: prints "rc=<n> out=<stdout> err=<stderr> reads=<how many readings were taken>".
settle() {
  printf '%s\n' "$1" > "$tmp/seq"
  : > "$tmp/count"
  out=$(SEQ="$tmp/seq" COUNT="$tmp/count" bash -c '. "$1"; lu_settle "$2"' _ "$tmp/functions.sh" /nowhere 2> "$tmp/err")
  echo "rc=$? out=$out reads=$(cat "$tmp/count") err=$(tr '\n' ' ' < "$tmp/err")"
}

got=$(settle $'2\n2\n2\n9\n9\n9')
case $got in
  "rc=0 out=2 reads=3 "*) pass "lu_settle: three equal readings end it at once and print the value" ;;
  *) fail "lu_settle: three equal readings read '$got'" ;;
esac
got=$(settle $'3\n2\n2\n2\n2')
case $got in
  "rc=0 out=2 reads=4 "*) pass "lu_settle: a change restarts the count (3, 2, 2, 2 settles at the fourth reading)" ;;
  *) fail "lu_settle: a change then three equal readings read '$got'" ;;
esac
got=$(settle $'1\n1\nx\n1\n1\n1\n1')
case $got in
  "rc=0 out=1 reads=6 "*) pass "lu_settle: a reading that is not a number starts the count again (1, 1, x, 1, 1, 1 settles at the sixth)" ;;
  *) fail "lu_settle: a reading that is not a number read '$got'" ;;
esac
alternating=$(for i in $(seq 1 20); do echo 1; echo 2; done)
got=$(settle "$alternating")
case $got in
  "rc=1 out= reads=30 err=license units did not settle in 60 s; last reading '2'; holders: ocdcontrol@10.0.0.9 1;"*) pass "lu_settle: readings that never settle fail after 30 readings, with the last reading and the holders printed" ;;
  *) fail "lu_settle: readings that never settle read '$got'" ;;
esac

# ---- lu_rise and lu_verdict -----------------------------------------------------------------------------------------------------------
printf 'RES lu 2\nRES holder sam@10.0.0.1 1\nRES holder ocdcontrol@10.0.0.9 1\n' > "$tmp/base.txt"
printf 'RES lu 3\nRES holder sam@10.0.0.1 1\nRES holder ocdcontrol@10.0.0.9 1\nRES holder other@10.0.0.5 1\n' > "$tmp/now-other.txt"
printf 'RES lu 3\nRES holder sam@10.0.0.1 2\nRES holder ocdcontrol@10.0.0.9 1\n' > "$tmp/now-sam.txt"
: > "$tmp/rise.txt"
bash -c '. "$1"; lu_rise /nowhere "$2" "$3" "$4"' _ "$tmp/functions.sh" "$tmp/base.txt" "$tmp/now-other.txt" "$tmp/rise.txt"
if [ "$(cat "$tmp/rise.txt")" = "other@10.0.0.5 1" ]; then pass "lu_rise: only the holder the baseline did not hold is kept"; else fail "lu_rise: kept '$(tr '\n' ';' < "$tmp/rise.txt")'"; fi
: > "$tmp/rise-sam.txt"
bash -c '. "$1"; lu_rise /nowhere "$2" "$3" "$4"' _ "$tmp/functions.sh" "$tmp/base.txt" "$tmp/now-sam.txt" "$tmp/rise-sam.txt"
if [ "$(cat "$tmp/rise-sam.txt")" = "sam@10.0.0.1 2" ]; then pass "lu_rise: an account's units rising from 1 to 2 is a new row of the list"; else fail "lu_rise: kept '$(tr '\n' ';' < "$tmp/rise-sam.txt")'"; fi

# verdict <before> <peak> <rise file>: the row's verdict for the account sam.
verdict() { bash -c '. "$1"; lu_verdict "units" sam "$2" "$3" "$4" "20 sign-ins"' _ "$tmp/functions.sh" "$1" "$2" "$3"; }
: > "$tmp/rise-none.txt"
printf 'sam@10.0.0.1 2\n' > "$tmp/rise-account.txt"
printf 'other@10.0.0.5 1\n' > "$tmp/rise-foreign.txt"
printf 'samantha@10.0.0.5 1\n' > "$tmp/rise-prefix.txt"
got=$(verdict 2 2 "$tmp/rise-none.txt")
case $got in "PASS units: 20 sign-ins, never above 2 (peak 2)") pass "lu_verdict: no rise passes" ;; *) fail "lu_verdict: no rise read '$got'" ;; esac
got=$(verdict 2 3 "$tmp/rise-account.txt")
case $got in "FAIL units: a unit is held by sam@..."*) pass "lu_verdict: a unit held by the account under test fails the row" ;; *) fail "lu_verdict: a unit held by the account read '$got'" ;; esac
got=$(verdict 2 3 "$tmp/rise-none.txt")
case $got in "FAIL units: the units rose above 2 (peak 3) after 20 sign-ins, and no new holder was seen") pass "lu_verdict: a rise that no new holder explains fails the row" ;; *) fail "lu_verdict: an unexplained rise read '$got'" ;; esac
got=$(verdict 2 3 "$tmp/rise-foreign.txt")
case $got in "PASS units: 20 sign-ins; the peak 3 is above 2, held by another identity, not sam (other@10.0.0.5 1;)") pass "lu_verdict: a rise held by another identity passes with the holder printed" ;; *) fail "lu_verdict: a foreign rise read '$got'" ;; esac
got=$(verdict 2 3 "$tmp/rise-prefix.txt")
case $got in "PASS units:"*) pass "lu_verdict: a holder whose name only begins with the account's name is another identity" ;; *) fail "lu_verdict: a name that begins with the account's read '$got'" ;; esac
got=$(verdict "" "" "$tmp/rise-none.txt")
case $got in "FAIL units: the units were not read"*) pass "lu_verdict: a baseline that was not read fails the row" ;; *) fail "lu_verdict: no baseline read '$got'" ;; esac
got=$(verdict 2 x "$tmp/rise-none.txt")
case $got in "FAIL units: the units were not read"*) pass "lu_verdict: a peak that is not a number fails the row" ;; *) fail "lu_verdict: a peak that is not a number read '$got'" ;; esac

# ---- lu_control_seen (DW-170) ----------------------------------------------------------------------------------------------------------
# seen <baseline text> <sample text> <account> <before> <units read>: prints "rc=<n> others=<the other new holders>".
seen() {
  printf '%b' "$1" > "$tmp/cs-base.txt"
  printf '%b' "$2" > "$tmp/cs-now.txt"
  out=$(bash -c '. "$1"; lu_control_seen "$2" "$3" "$4" "$5" "$6"' _ "$tmp/functions.sh" "$tmp/cs-base.txt" "$tmp/cs-now.txt" "$3" "$4" "$5")
  echo "rc=$? others=$out"
}
base_text='RES lu 1\nRES holder 00 1\n'
got=$(seen "$base_text" 'RES lu 3\nRES holder 00 1\nRES holder ocdcontrol@10.0.0.9 1\nRES holder _SYSTEM 1\n' ocdcontrol 1 3)
if [ "$got" = "rc=0 others=_SYSTEM 1;" ]; then pass "lu_control_seen: the control's holder with another new holder (_SYSTEM) passes, and the other holder is named"; else fail "lu_control_seen with _SYSTEM read '$got'"; fi
got=$(seen "$base_text" 'RES lu 2\nRES holder 00 1\nRES holder ocdcontrol@10.0.0.9 1\n' ocdcontrol 1 2)
if [ "$got" = "rc=0 others=" ]; then pass "lu_control_seen: the control's holder alone, the units one above the baseline, passes with nothing else named"; else fail "lu_control_seen alone read '$got'"; fi
got=$(seen "$base_text" 'RES lu 2\nRES holder 00 1\nRES holder _SYSTEM 1\n' ocdcontrol 1 2)
if [ "$got" = "rc=1 others=_SYSTEM 1;" ]; then pass "lu_control_seen: a rise held by no ocdcontrol@ holder fails, and names the holder it was"; else fail "lu_control_seen with no control holder read '$got'"; fi
got=$(seen "$base_text" 'RES lu 1\nRES holder 00 1\nRES holder ocdcontrol@10.0.0.9 1\n' ocdcontrol 1 1)
if [ "$got" = "rc=1 others=" ]; then pass "lu_control_seen: the control's holder with no rise of the units fails"; else fail "lu_control_seen with no rise read '$got'"; fi
got=$(seen 'RES lu 2\nRES holder 00 1\nRES holder ocdcontrol@10.0.0.9 1\n' 'RES lu 3\nRES holder 00 1\nRES holder ocdcontrol@10.0.0.9 1\nRES holder _SYSTEM 1\n' ocdcontrol 2 3)
if [ "$got" = "rc=1 others=_SYSTEM 1;" ]; then pass "lu_control_seen: an ocdcontrol@ holder that the baseline already held is not the control's new unit"; else fail "lu_control_seen with an old control holder read '$got'"; fi
got=$(seen "$base_text" 'RES lu 2\nRES holder 00 1\nRES holder ocdcontrolx@10.0.0.9 1\n' ocdcontrol 1 2)
if [ "$got" = "rc=1 others=ocdcontrolx@10.0.0.9 1;" ]; then pass "lu_control_seen: a holder whose name only begins with the account's is another identity"; else fail "lu_control_seen with a prefix name read '$got'"; fi
got=$(seen "$base_text" 'RES lu 3\nRES holder 00 1\nRES holder ocdcontrol@10.0.0.9 1\n' ocdcontrol 1 x)
if [ "$(echo "$got" | cut -c1-4)" = "rc=1" ]; then pass "lu_control_seen: a reading that is not a number fails"; else fail "lu_control_seen with a bad reading read '$got'"; fi
got=$(seen 'RES lu 2\nRES holder 00 1\nRES holder ocdcontrol@10.0.0.9 1\n' 'RES lu 3\nRES holder 00 1\nRES holder ocdcontrol@10.0.0.9 2\n' ocdcontrol 2 3)
if [ "$got" = "rc=1 others=" ]; then pass "lu_control_seen: a holder the baseline already had is not new when only its units changed"; else fail "lu_control_seen with a changed old holder read '$got'"; fi
got=$(seen "$base_text" 'RES lu 2\nRES holder 00 1\nRES holder ocdcontrol@10.0.0.9 0\nRES holder _SYSTEM 1\n' ocdcontrol 1 2)
if [ "$got" = "rc=1 others=_SYSTEM 1;" ]; then pass "lu_control_seen: a new control holder with no unit fails when another holder made the rise"; else fail "lu_control_seen with a control holder of 0 units read '$got'"; fi
got=$(seen '' 'RES lu 2\nRES holder 00 1\nRES holder ocdcontrol@10.0.0.9 1\n' ocdcontrol 1 2)
if [ "$got" = "rc=1 others=no baseline sample;" ]; then pass "lu_control_seen: an empty baseline sample fails and says so"; else fail "lu_control_seen with an empty baseline read '$got'"; fi
control_text=$(cut_license lu_control)
if printf '%s\n' "$control_text" | grep -qF 'lu_control_seen "$scratch/lu-control-base.txt"' && printf '%s\n' "$control_text" | grep -qF 'lu_sample_into "$d" "$scratch/lu-control-base.txt"' \
  && [ "$(printf '%s\n' "$control_text" | grep -c 'lu_details')" -ge 3 ] && ! printf '%s\n' "$control_text" | grep -qF '"$((before + 1))"'; then
  pass "lu_control takes a baseline sample after the settle, judges by lu_control_seen, and puts lu_details on its pass and fail lines"
else
  fail "lu_control does not use lu_control_seen with a baseline sample and lu_details"
fi

# ---- active units, and the rows that attribute them (DW-170) -----------------------------------------------------------------------------
# The total of the license units ("RES lu") holds a signed-out session's unit in Grace for about 300 s. The rows judge the active units
# (lu_active: the holders whose type is not Grace) and attribute every rise to a new holder. Fixtures: the Epic 27 smoke (a Grace unit
# of the baseline expired just as the control's unit arrived, so the total stayed at 2) and hosted run 48521378663's screen row (the
# total went 2, 2, 3 with a Grace unit and a transient _SYSTEM@127.0.0.1).
active() { printf '%b' "$1" > "$tmp/act.txt"; bash -c '. "$1"; lu_active "$2"' _ "$tmp/functions.sh" "$tmp/act.txt"; }
[ "$(active 'RES lu 2\nRES holder 00 1 User\nRES holder sam@10.0.0.1 1 Grace\n')" = 1 ] && pass "lu_active: a unit in Grace is not counted" || fail "lu_active with a Grace holder read '$(active 'RES lu 2\nRES holder 00 1 User\nRES holder sam@10.0.0.1 1 Grace\n')'"
[ "$(active 'RES lu 3\nRES holder 00 1 User\nRES holder a@10.0.0.1 2 CSP\n')" = 3 ] && pass "lu_active: User and CSP holders are summed by their units" || fail "lu_active with User and CSP read '$(active 'RES lu 3\nRES holder 00 1 User\nRES holder a@10.0.0.1 2 CSP\n')'"
[ "$(active 'RES lu 0\n')" = 0 ] && pass "lu_active: a sample with a total of 0 and no holder lines holds 0 active units" || fail "lu_active with a total of 0 read '$(active 'RES lu 0\n')'"
[ -z "$(active 'RES lu 1\n')" ] && pass "lu_active: a total above 0 with no holder rows (the user list did not answer) is not a reading" || fail "lu_active with a total and no holder rows read '$(active 'RES lu 1\n')'"
[ -z "$(active 'RES holder 00 1 User\n')" ] && pass "lu_active: a sample with no total prints nothing" || fail "lu_active with no total read '$(active 'RES holder 00 1 User\n')'"

# The control: the baseline's units and the sample's units are the active ones, as lu_sample_into prints them.
control_row() {
  printf '%b' "$1" > "$tmp/cr-base.txt"
  printf '%b' "$2" > "$tmp/cr-now.txt"
  before=$(bash -c '. "$1"; lu_active "$2"' _ "$tmp/functions.sh" "$tmp/cr-base.txt")
  read_units=$(bash -c '. "$1"; lu_active "$2"' _ "$tmp/functions.sh" "$tmp/cr-now.txt")
  out=$(bash -c '. "$1"; lu_control_seen "$2" "$3" ocdcontrol "$4" "$5"' _ "$tmp/functions.sh" "$tmp/cr-base.txt" "$tmp/cr-now.txt" "$before" "$read_units")
  echo "rc=$? others=$out before=$before read=$read_units"
}
got=$(control_row 'RES lu 2\nRES holder 00 1 User\nRES holder sam@10.0.0.1 1 Grace\n' 'RES lu 2\nRES holder 00 1 User\nRES holder ocdcontrol@10.9.1 1 CSP\n')
if [ "$got" = "rc=0 others= before=1 read=2" ]; then pass "lu_control_seen, Epic 27 smoke: a Grace unit that expired as the control's arrived (total 2 both times) shows the control, active 1 to 2"; else fail "Epic 27 smoke read '$got'"; fi
got=$(control_row 'RES lu 2\nRES holder 00 1 User\nRES holder sam@10.0.0.1 1 Grace\n' 'RES lu 3\nRES holder 00 1 User\nRES holder sam@10.0.0.1 1 Grace\nRES holder ocdcontrol@10.9.1 1 CSP\n')
if [ "$got" = "rc=0 others= before=1 read=2" ]; then pass "lu_control_seen: a baseline Grace unit that stays does not change the verdict"; else fail "a staying Grace unit read '$got'"; fi
got=$(control_row 'RES lu 1\nRES holder 00 1 User\n' 'RES lu 2\nRES holder 00 1 User\nRES holder ocdcontrol@10.9.1 1 Grace\n')
if [ "$got" = "rc=1 others= before=1 read=1" ]; then pass "lu_control_seen: a new control holder that is only in Grace is not the control's active unit"; else fail "a new Grace control holder read '$got'"; fi
got=$(control_row 'RES lu 2\nRES holder 00 1 User\nRES holder ocdcontrol@172.18.0.1 1 Grace\n' 'RES lu 3\nRES holder 00 1 User\nRES holder ocdcontrol@172.18.0.1 1 Grace\nRES holder _SYSTEM@127.0.0.1 1 User\n')
if [ "$got" = "rc=1 others=_SYSTEM@127.0.0.1 1; before=1 read=2" ]; then pass "lu_control_seen, hosted step 14: a transient _SYSTEM@127.0.0.1 without the control's holder is named and fails"; else fail "hosted step 14 as a control read '$got'"; fi

# lu_baseline: the units a row is judged against are the larger of the settled units and the baseline sample's active units (the sampler's
# own _SYSTEM@127.0.0.1 session shows in some samples only).
baseline_of() { printf '%b' "$2" > "$tmp/bl-sample.txt"; FUNCTIONS="$tmp/functions.sh" SAMPLE="$tmp/bl-sample.txt" bash -c '. "$FUNCTIONS"; lu_sample_into() { cp "$SAMPLE" "$2"; lu_active "$2"; }; lu_baseline /nowhere "$1" "$2"' _ "$1" "$tmp/bl-out.txt"; }
got=$(baseline_of 1 'RES lu 2\nRES holder 00 1 User\nRES holder _SYSTEM@127.0.0.1 1 User\n')
[ "$got" = 2 ] && pass "lu_baseline: a baseline sample that holds the sampler's own session raises the units the row is judged against (settled 1, sample 2)" || fail "lu_baseline settled 1, sample 2 read '$got'"
got=$(baseline_of 3 'RES lu 2\nRES holder 00 1 User\nRES holder _SYSTEM@127.0.0.1 1 User\n')
[ "$got" = 3 ] && pass "lu_baseline: settled units above the sample's stay" || fail "lu_baseline settled 3, sample 2 read '$got'"
got=$(baseline_of abc 'RES lu 1\nRES holder 00 1 User\n')
[ -z "$got" ] && pass "lu_baseline: settled units that are not a number stay empty (the guard, not the comparison, refuses them)" || fail "lu_baseline with settled 'abc' read '$got'"
got=$(baseline_of '' 'RES lu 1\nRES holder 00 1 User\n')
[ -z "$got" ] && pass "lu_baseline: units that did not settle stay empty, so the row fails as not read" || fail "lu_baseline with no settled units read '$got'"
got=$(baseline_of 1 'RES lu 2\n')
[ -z "$got" ] && pass "lu_baseline: a baseline sample with a total and no holder rows is not read, so the row fails as not read" || fail "lu_baseline with settled 1 and a holderless sample read '$got'"
got=$(baseline_of 1 '')
[ -z "$got" ] && pass "lu_baseline: an empty baseline sample is not read, so the row fails as not read" || fail "lu_baseline with settled 1 and an empty sample read '$got'"

# lu_rise keeps the type: a holder that changes type with the same id and units is not new, one back from Grace is.
rise_of() {
  printf '%b' "$1" > "$tmp/rs-base.txt"
  printf '%b' "$2" > "$tmp/rs-now.txt"
  : > "$tmp/rs-rise.txt"
  bash -c '. "$1"; lu_rise /nowhere "$2" "$3" "$4"' _ "$tmp/functions.sh" "$tmp/rs-base.txt" "$tmp/rs-now.txt" "$tmp/rs-rise.txt"
  tr '\n' ';' < "$tmp/rs-rise.txt"
}
[ "$(rise_of 'RES holder 00 1 User\nRES holder a@1 1 User\n' 'RES holder 00 1 User\nRES holder a@1 1 Grace\n')" = "" ] && pass "lu_rise: a holder that went from User to Grace is not new" || fail "lu_rise with User then Grace kept '$(rise_of 'RES holder 00 1 User\nRES holder a@1 1 User\n' 'RES holder 00 1 User\nRES holder a@1 1 Grace\n')'"
[ "$(rise_of 'RES holder 00 1 User\nRES holder a@1 1 Grace\n' 'RES holder 00 1 User\nRES holder a@1 1 CSP\n')" = "a@1 1 CSP;" ] && pass "lu_rise: a holder that was in Grace and is active again is new, with its type" || fail "lu_rise with Grace then CSP kept '$(rise_of 'RES holder 00 1 User\nRES holder a@1 1 Grace\n' 'RES holder 00 1 User\nRES holder a@1 1 CSP\n')'"
[ "$(rise_of 'RES holder 00 1 User\n' 'RES holder 00 1 User\nRES holder _SYSTEM@127.0.0.1 1 User\n')" = "_SYSTEM@127.0.0.1 1 User;" ] && pass "lu_rise: a new holder is kept with its id, units and type" || fail "lu_rise with a new holder kept '$(rise_of 'RES holder 00 1 User\n' 'RES holder 00 1 User\nRES holder _SYSTEM@127.0.0.1 1 User\n')'"

# lu_anon_verdict: the screen row. rise <text> <before> <peak> <after>: the verdict's line.
anon() { printf '%b' "$1" > "$tmp/an-rise.txt"; bash -c '. "$1"; lu_anon_verdict "units" "$2" "$3" "$4" "$5" "500 fetches"' _ "$tmp/functions.sh" "$2" "$3" "$4" "$tmp/an-rise.txt"; }
# Hosted run 48521378663 step 14: before 00 (1 active) and ocdcontrol in Grace; the sampler's own _SYSTEM@127.0.0.1 appeared as a User.
got=$(anon '_SYSTEM@127.0.0.1 1 User\n' 1 2 2)
case $got in "PASS units: 500 fetches; no session of theirs holds a unit"*"other holders: _SYSTEM@127.0.0.1 1 User;") pass "lu_anon_verdict, hosted step 14: the sampler's own _SYSTEM@127.0.0.1 passes the row and is named" ;; *) fail "hosted step 14 read '$got'" ;; esac
got=$(anon '' 1 1 1)
case $got in "PASS units: 500 fetches, never above 1 (peak 1, after 1)") pass "lu_anon_verdict: no rise and no new holder passes" ;; *) fail "no rise read '$got'" ;; esac
got=$(anon 'abc@10.0.0.1 1 CSP\n' 1 2 2)
case $got in "FAIL units: 500 fetches made a session that holds a unit: abc@10.0.0.1 1 CSP;"*) pass "lu_anon_verdict: a new holder of type CSP fails the row, named" ;; *) fail "a CSP holder read '$got'" ;; esac
got=$(anon 'abc@10.0.0.1 1 Grace\n' 1 1 1)
case $got in "FAIL units: 500 fetches made a session that holds a unit: abc@10.0.0.1 1 Grace;"*) pass "lu_anon_verdict: a new holder in Grace fails the row, named, with no rise of the active units" ;; *) fail "a Grace holder read '$got'" ;; esac
got=$(anon '' 1 2 2)
case $got in "FAIL units: the units rose above 1 (peak 2, after 2) during 500 fetches, and no new holder was seen") pass "lu_anon_verdict: a rise that no new holder explains fails the row" ;; *) fail "an unexplained rise read '$got'" ;; esac
got=$(anon '' 1 x 1)
case $got in "FAIL units: the units were not read"*) pass "lu_anon_verdict: a reading that is not a number fails the row" ;; *) fail "an unread peak read '$got'" ;; esac

# lu_control: after the sign-out it samples every 2 s for 20 s until its holder is in Grace or gone and prints the seconds.
if printf '%s\n' "$control_text" | grep -qF 'lu_control_released_seconds=' && printf '%s\n' "$control_text" | grep -qF 'lu_holds' && printf '%s\n' "$control_text" | grep -qF -- '-lt 20 ]' && printf '%s\n' "$control_text" | grep -qF "grep -q '^RES lu [0-9]' \"\$scratch/lu-control-out.txt\""; then
  pass "lu_control waits up to 20 s for its holder to be in Grace or gone and prints lu_control_released_seconds="
else
  fail "lu_control does not print lu_control_released_seconds= after a 20 s wait on lu_holds"
fi
# lu_holds: a holder of the account that is not in Grace holds; one in Grace, none, or a name that only begins like it does not.
holds() { printf '%b' "$1" > "$tmp/hd.txt"; bash -c '. "$1"; lu_holds "$2" ocdcontrol && echo held || echo released' _ "$tmp/functions.sh" "$tmp/hd.txt"; }
[ "$(holds 'RES holder ocdcontrol@1 1 CSP\n')" = held ] && [ "$(holds 'RES holder ocdcontrol@1 1 Grace\n')" = released ] && [ "$(holds 'RES holder 00 1 User\n')" = released ] && [ "$(holds 'RES holder ocdcontrolx@1 1 User\n')" = released ] \
  && pass "lu_holds: the control's holder holds only while it is not in Grace" || fail "lu_holds read wrongly"

# ---- the committed text -------------------------------------------------------------------------------------------------------------
# No generated password in any file of the repository, the planning files included: the demo form of sign-in.json with a password in
# it. (The pattern asks for 20 or more password characters, so this file's own text and the placeholders of the planning files do not
# match.)
if git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  files=$(git -C "$root" ls-files --cached --others --exclude-standard | grep -v -E '^web/node_modules/')
else
  files=$(cd "$root" && find . -type f -not -path './web/node_modules/*' -not -path './.git/*' | sed 's|^\./||')
fi
leaks=$(cd "$root" && printf '%s\n' "$files" | while IFS= read -r f; do
  [ -f "$f" ] && grep -I -l -E '"demo": ?true, ?"name": ?"[^"]*", ?"password": ?"[A-Za-z0-9+/=]{20,}"' "$f" 2>/dev/null
done)
if [ -z "$leaks" ]; then pass "committed text: no file holds the demo form of sign-in.json with a password in it"; else fail "committed text: a generated password form is in: $(echo $leaks)"; fi

# The words the project keeps out of public text (AR-106), as one pattern stored encoded, so that this file does not hold them.
# Scanned (whole words, any case): the story's source, tests and tier script, the browser specs' shared helper, module.xml, the
# whole addendum, and the planning records, the Story 1.7 spec and the handoff that restate the image's accounts. A second encoded
# pattern, the reason phrases, is scanned (any case, not whole words) in the addendum, the records, the spec and the handoff. A
# missing record is a FAIL, and a line names files only.
words=$(python3 -I -c 'import base64, sys; print(base64.b64decode(sys.argv[1]).decode())' 'KGJsb2NrZWR8YnJ1dGV8Z3Vlc3MoZWR8aW5nKT8gdGhlfGxvY2soZWQpPyBvdXR8YXR0YWNrfGV4cGxvaXR8Y3JlZGVudGlhbCBzdHVmZmluZyk=')
reasons=$(python3 -I -c 'import base64, sys; print(base64.b64decode(sys.argv[1]).decode())' 'YmxvY2soc3xlZCk/KCBbYS16XSspezAsM30gYWNjb3VudHM/fG5vdCAoaG9sZHxwcm90ZWN0KVthLXonIF17MCwzMH0gaW4gZXZlcnkgY2FzZXxvd25lciBvdXR8aG93IHdlbGwgdGhhdCBibG9ja3xhY2NvdW50IGxvY2s=')
tier_files=$(cd "$root" && ls ci/install-tier/*.sh 2>/dev/null | tr '\n' ' ')
story="src/OcuDocket/Ops/DemoSetting.cls src/OcuDocket/Ops/Installer.cls src/OcuDocket/Ops/Figures.cls src/OcuDocket/Ops/AfterInstall.cls src/OcuDocket/Ops/ServiceAccount.cls src/OcuDocket/Test/Ops/DemoSettingTest.cls src/OcuDocket/Test/Ops/InstallerTest.cls ci/install-tier.sh $tier_files web/browser/demo.spec.ts web/browser/watch.ts module.xml"
planning="_bmad-output/planning-artifacts"
addendum="$planning/architecture/architecture-OcuDocket-2026-11-29/addendum.md"
records="$planning/architecture/architecture-OcuDocket-2026-11-29/reviews/reconcile-prd.md $planning/architecture/architecture-OcuDocket-2026-11-29/reviews/review-update-second-pass.md $planning/architecture/architecture-OcuDocket-2026-11-29/reviews/review-update-verify.md $planning/architecture/architecture-OcuDocket-2026-11-29/upstream-changes.md $planning/prds/prd-OcuDocket-2026-11-28/reconcile-handoff.md $planning/prds/prd-OcuDocket-2026-11-28/update-notes-2026-11-30.md docs/handoff/ocudocket-bmad-handoff.md _bmad-output/implementation-artifacts/spec-1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta.md"
hits=""
reason_hits=""
[ -n "$words" ] || fail "committed text: the kept-out words could not be read"
[ -n "$reasons" ] || fail "committed text: the reason pattern could not be read"
for f in $story $addendum $records; do
  [ -f "$root/$f" ] || continue
  if grep -n -w -i -E "$words" "$root/$f" > "$tmp/hits.txt" 2>/dev/null; then hits="$hits $f"; fi
done
for f in $addendum $records; do
  [ -f "$root/$f" ] || continue
  if grep -n -i -E "$reasons" "$root/$f" > "$tmp/hits.txt" 2>/dev/null; then reason_hits="$reason_hits $f"; fi
done
for f in $records; do
  [ -f "$root/$f" ] || fail "committed text: the record $f was not found"
done
if [ ! -f "$root/$addendum" ] || ! grep -q -E '^\| E-119 ' "$root/$addendum"; then fail "committed text: the addendum or its row E-119 was not found"; fi
if [ -z "$hits" ]; then pass "committed text: none of the story's files, the addendum, the records or the handoff uses the words kept out of public text"; else fail "committed text: a word kept out of public text is in:$hits"; fi
if [ -z "$reason_hits" ]; then pass "committed text: none of the addendum, the records or the handoff states why the demo's settings exist"; else fail "committed text: a phrase of the reason pattern is in:$reason_hits"; fi

# ---- installer_text ---------------------------------------------------------------------------------------------------------------
# The helper reads a message parameter from the three classes of the tree's src/OcuDocket/Ops (Installer, Figures, AfterInstall), whichever
# declares it. A fixture tree holds one parameter in each class; dropping a class from the helper's list turns its row red.
if [ -z "$(cut_function installer_text)" ]; then
  fail "installer_text is not in ci/install-tier/lib.sh"
else
  mkdir -p "$tmp/it/src/OcuDocket/Ops"
  printf 'Parameter PluginMessage = "plugin {name} missing";\n' > "$tmp/it/src/OcuDocket/Ops/Installer.cls"
  printf 'Parameter FigureMessage = "figures stop: {detail}";\nParameter DifferDetail = "{figure} differs, {worked} not {expected}";\n' > "$tmp/it/src/OcuDocket/Ops/Figures.cls"
  printf 'Parameter CommandMessage = "command {class} did not end";\n' > "$tmp/it/src/OcuDocket/Ops/AfterInstall.cls"
  { cut_function installer_text; } > "$tmp/installer-text.sh"
  it() { bash -c 'tree=$1; shift; . "$1"; shift; installer_text "$@"' _ "$tmp/it" "$tmp/installer-text.sh" "$@" 2>&1; }
  got=$(it PluginMessage name=x)
  if [ "$got" = "plugin x missing" ]; then pass "installer_text: a parameter of Installer is read"; else fail "installer_text: Installer's parameter read as '$got'"; fi
  got=$(it DifferDetail figure=a worked=1 expected=2)
  if [ "$got" = "a differs, 1 not 2" ]; then pass "installer_text: a parameter of Figures is read"; else fail "installer_text: Figures' parameter read as '$got'"; fi
  got=$(it CommandMessage class=Zz)
  if [ "$got" = "command Zz did not end" ]; then pass "installer_text: a parameter of AfterInstall is read"; else fail "installer_text: AfterInstall's parameter read as '$got'"; fi
  got=$(it --figure DifferDetail figure=a worked=1 expected=2)
  if [ "$got" = "figures stop: a differs, 1 not 2" ]; then pass "installer_text: --figure wraps the detail in FigureMessage"; else fail "installer_text: --figure read as '$got'"; fi
  got=$(it NoSuchParameter)
  it_rc=$?
  if [ "$it_rc" -eq 1 ] && printf '%s' "$got" | grep -qF "has no parameter NoSuchParameter"; then pass "installer_text: a parameter no class declares is named and fails"; else fail "installer_text: a missing parameter: exit $it_rc, read as '$got'"; fi
  # A tree that holds only Installer.cls: a Figures parameter still prints the line no install output holds (never an empty line,
  # which grep -qF would match anywhere) and exits 1.
  mkdir -p "$tmp/it-old/src/OcuDocket/Ops"
  cp "$tmp/it/src/OcuDocket/Ops/Installer.cls" "$tmp/it-old/src/OcuDocket/Ops/Installer.cls"
  got=$(bash -c 'tree=$1; shift; . "$1"; shift; installer_text "$@"' _ "$tmp/it-old" "$tmp/installer-text.sh" DifferDetail figure=a 2>/dev/null)
  it_rc=$?
  if [ "$it_rc" -eq 1 ] && [ "$got" = "installer_text: the Installer class has no parameter DifferDetail" ]; then pass "installer_text: a tree without Figures.cls and AfterInstall.cls names the parameter and fails"; else fail "installer_text: a tree with only Installer.cls: exit $it_rc, stdout '$got'"; fi
fi

# ---- port_published and bi_ports_ok -----------------------------------------------------------------------------------------------
# bi.sh's row "port 1972 is not published" reads the Ports column of 'docker compose ps' through bi_ports_ok. The hosted runner's Docker
# Compose lists the exposed, unpublished ports of the image too ('1972/tcp'), so only a host mapping ('->1972') makes the row fail, and a
# listing without the web port's mapping fails it too.
if [ -z "$(cut_function port_published)" ] || [ -z "$(cut_function bi_ports_ok)" ]; then
  fail "port_published or bi_ports_ok is not in ci/install-tier/lib.sh"
else
  { cut_function port_published; cut_function bi_ports_ok; } > "$tmp/port-published.sh"
  pp() { bash -c '. "$1"; port_published "$2" "$3"' _ "$tmp/port-published.sh" "$1" "$2" >/dev/null 2>&1 && echo yes || echo no; }
  bo() { bash -c '. "$1"; bi_ports_ok "$2" 24301' _ "$tmp/port-published.sh" "$1" >/dev/null 2>&1 && echo yes || echo no; }
  nl=$'\n'
  local_list='127.0.0.1:24301->52773/tcp'
  # The hosted runner's listing in run 47571336094: the instance's line, then Superset's.
  hosted_list="1972/tcp, 2188/tcp, 53773/tcp, 54773/tcp, 127.0.0.1:24301->52773/tcp${nl}127.0.0.1:24687->8088/tcp"
  for row in "no|$local_list|1972" "no|$hosted_list|1972" "yes|$hosted_list|52773" "no||1972" "no|1972/tcp|1972" "no|1972|1972" \
    "yes|$hosted_list, 0.0.0.0:1972->1972/tcp, [::]:1972->1972/tcp|1972" "yes|$local_list, [::]:1972->1972/tcp|1972" \
    "yes|127.0.0.1:41972->1972/tcp|1972" "yes|0.0.0.0:1972-1973->1972-1973/tcp|1972" "yes|0.0.0.0:1971-1973->1971-1973/tcp|1972" \
    "no|0.0.0.0:1972->52773/tcp|1972" "no|$local_list, 0.0.0.0:19720->19720/tcp|1972" "no|$local_list, 0.0.0.0:80->80/tcp|1972" \
    "no|0.0.0.0:1970-1971->1970-1971/tcp|1972" "yes|$local_list, 0.0.0.0:1972->1972/udp|1972" "yes|$local_list 0.0.0.0:1972->1972/tcp|1972" \
    "yes|$local_list${nl}127.0.0.1:8088->8088/tcp, 0.0.0.0:1972->1972/tcp|1972" "no|$local_list${nl}127.0.0.1:8088->8088/tcp|1972"; do
    want=${row%%|*}
    rest=${row#*|}
    list=${rest%|*}
    port=${rest##*|}
    got=$(pp "$list" "$port")
    shown=${list//$nl/ | }
    if [ "$got" = "$want" ]; then pass "port_published: '$shown' with port $port gives $want"; else fail "port_published: '$shown' with port $port gives $got, wanted $want"; fi
  done
  # bi_ports_ok is the row's whole condition: the web port is listed and 1972 is not published.
  for row in "yes|$local_list" "yes|$hosted_list" "no|" "no|1972/tcp, 2188/tcp" "no|$local_list, 0.0.0.0:1972->1972/tcp" \
    "no|$hosted_list, 127.0.0.1:41972->1972/tcp" "no|$local_list, [::]:1972->1972/tcp" "no|$local_list 0.0.0.0:1972->1972/tcp" \
    "no|127.0.0.1:24302->52773/tcp"; do
    want=${row%%|*}
    list=${row#*|}
    got=$(bo "$list")
    shown=${list//$nl/ | }
    if [ "$got" = "$want" ]; then pass "bi_ports_ok: '$shown' gives $want"; else fail "bi_ports_ok: '$shown' gives $got, wanted $want"; fi
  done
  # The row of bi.sh calls it with the listing and the stack's web port, and holds no grep of its own on the listing.
  bi_row=$(grep -F 'docker compose ps --format' "$root/ci/install-tier/bi.sh" | grep -F "{{.Ports}}")
  call=$(grep -F 'port 1972 of the instance is not published' "$root/ci/install-tier/bi.sh")
  if [ -n "$bi_row" ] && [ "${call#*if bi_ports_ok \"\$ports\" \"\$sport\"; then}" != "$call" ] && [ "${call#*grep}" = "$call" ]; then pass "bi.sh: the port 1972 row calls bi_ports_ok with the listing and the web port"; else fail "bi.sh: the port 1972 row does not call bi_ports_ok \"\$ports\" \"\$sport\" alone: '$call'"; fi
fi

[ "$fails" -eq 0 ]
