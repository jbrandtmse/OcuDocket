#!/usr/bin/env bash
# The host check (Story 18.4) on a real instance with the demo setting on and intervals of 1 and 2 minutes, on a throwaway stack
# that ci/stack.sh starts and removes. The test acts as cron: it runs `bash demo/host-check.sh` of the stack's folder, from another
# folder with only PATH and HOME set, at the moments below; it reads the status call itself through the proxy, with the gate cookie
# and the shared account. Until step 4 the stack's demo/.env holds DEMO_MIN_FREE_MB=1, so the free space of this machine's Docker
# disk raises no alert.
#
#   bash demo/tests/host-check.test.sh running    the stack demo184r
#   bash demo/tests/host-check.test.sh stopped    the stack demo184s
#   bash demo/tests/host-check.test.sh daily      the stack demo185d
#   bash demo/tests/host-check.test.sh fallback   the stack demo185f
#   bash demo/tests/host-check.test.sh outside    the stack demo186o
#
# running:
#   1. the first run logs not-due, with the reset number that the status call read over nc returns (DW-95), and the reset number
#      does not move;
#   2. a refused press (409), ZzFeed twice (a command with no press record), demo/check-exposure.sh, a sign-in, a refresh and a sign-out,
#      the status call and a viewer path leave the reset number and startsFreshAt (null) as they were, write no restore flag, and the
#      next run logs not-due;
#   3. an applied press through the proxy and a second about 30 s later: startsFreshAt is the earlier of the latest press plus 1
#      minute and the first plus 2; runs every 10 s log not-due while the answer's serverTime is before it, and the first run at or
#      after it logs restore and restored; the status then shows the reset number plus 1 and nothing due, and the post-check raises
#      no alert;
#   4. with DEMO_MIN_FREE_MB above the free space, two runs write one ALERT space; with 1, one CLEARED space follows;
#   5. every log line is timestamped, nothing the test or the check printed or logged holds the shared password, and every file under
#      demo/log and demo/state belongs to the running user.
# stopped:
#   1. SC_MasterTask suspended, the container stopped: the run logs start and started, the instance is healthy, nothing is due, one
#      ALERT task is written and the heartbeat is not waited for;
#   2. an applied press, the container stopped, a wait until the press is past due: in that one run the check starts the instance,
#      restores, and the status shows the reset number plus 1 and nothing due; the restore brings back the captured task, so the
#      post-check passes and CLEARED task follows.
# daily (Story 18.5): the tree copy runs `python3 -I demo/dataset.py fetch supplied <demo/dataset/supplied.<sha12>>` (from the host's test cache when it has the files) before the
#   stack starts, the stack's demo/.env gets DEMO_INSTALL_HOUR=0 and DEMO_MIN_FREE_MB=1, and the check runs in the background of this
#   script. While it runs, a page path through the proxy answers with X-OcuDocket-Proxy: install and the earlier volume exists.
#   After it: the log has install and installed, the marker and the journal are gone, the instance mounts a new volume that the
#   stack's .env names, the earlier volume is gone, the status call shows a higher reset number and nothing due, the new volume's
#   fetched/supplied/load/ holds 17 files (the instance has no route to GitHub), and the post-check raised no alert; a second run
#   logs no install.
# fallback (Story 18.5): (a) one upstream file of the host copy changed: the run raises install, stops nothing, leaves no marker, and
#   the reset number is as it was; (b) the file restored, DEMO_INSTALL_WAIT=30 and the day file removed: the run logs fell-back, the
#   earlier volume is mounted again with the same reset number, the new volume is gone, the marker is gone, and one ALERT install
#   names the reason.
# outside (Story 18.6): one host-check run, after which the signal's gatewayStartedAt is an Instant (the real docker compose logs,
#   ps -q and inspect calls, under the host check's default read limit); before each outside check the proxy serves the file the
#   last run wrote; demo/outside-check.py --insecure against the proxy exits 0 with PASS for gate, page,
#   sign-in, status, saved-copy, host-signal, host-check and host-alerts; /_demo/outside.json without the gate cookie answers 404,
#   and with it carries a Date header in the form the outside check reads;
#   with DEMO_MIN_FREE_MB above the free space and one run, ALERT space is raised and the outside check exits 1 with
#   `ALERT host-alerts 1 active`; with 1 and one run, the alert clears and the outside check exits 0. Nothing the test, the host check or
#   the outside check printed holds the gate password, the gate cookie or the shared password.
# Each part ends with the teardown (no stack, container, volume or network of its name left) and prints one HOSTCHECK line with the
# seconds it measured (the running part adds the free space and the size of /durable after the install and after the restore; daily
# gives prepare_s, install_s, durable_kb_old, durable_kb_new and free_mb; fallback gives fallback_s; outside gives the seconds of
# the host-check run and of each outside check on its own OUTSIDE line).
# The probes (a press that is applied, one that is refused, and a command with no press record) are written into a scratch copy
# of the tree and are never committed.
# Needs Docker with Compose, the instance's image, curl and python3; a part takes several minutes. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
stack=$root/ci/stack.sh
part=${1:-}
case $part in
  running) name=demo184r ;;
  stopped) name=demo184s ;;
  daily) name=demo185d ;;
  fallback) name=demo185f ;;
  outside) name=demo186o ;;
  *)
    echo "usage: bash demo/tests/host-check.test.sh running|stopped|daily|fallback|outside" >&2
    exit 2
    ;;
esac
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-hostcheck-stack.XXXXXX") || exit 1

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

for need in docker curl python3; do
  command -v "$need" >/dev/null 2>&1 || { echo "FAIL $need is not available"; exit 1; }
done

# --- the probes, written into a scratch copy of the tree ---

write_probes() {
  mkdir -p "$1/src/OcuDocket/Test/Flow" "$1/src/OcuDocket/Test/Api"
  cat > "$1/src/OcuDocket/Test/Flow/ZzApplied.cls" <<'EOF'
/// A probe written at run time: a press that is applied and changes what a reader sees.
Class OcuDocket.Test.Flow.ZzApplied Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 1
    If '##class(OcuDocket.Store.Press).%ExistsId(..PressId) Quit ##class(OcuDocket.Api.CodedError).%New("not-found").AsStatus()
    Quit $$$OK
}

}
EOF
  cat > "$1/src/OcuDocket/Test/Flow/ZzRefused.cls" <<'EOF'
/// A probe written at run time: a press that is refused with not-open.
Class OcuDocket.Test.Flow.ZzRefused Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 1
    Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
}

}
EOF
  cat > "$1/src/OcuDocket/Test/Flow/ZzFeed.cls" <<'EOF'
/// A probe written at run time: a command with no press record, as a feed or a reconcile is.
Class OcuDocket.Test.Flow.ZzFeed Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 1
    Quit $$$OK
}

}
EOF
  cat > "$1/src/OcuDocket/Test/Api/ZzPress.cls" <<'EOF'
/// A probe written at run time: an area whose POST routes press a command through the press helper.
Class OcuDocket.Test.Api.ZzPress Extends OcuDocket.Api.Area
{

Parameter Prefix = "zz-press";

Parameter Step = "0";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/applied" Method="POST" Call="Applied"/>
  <Route Url="/refused" Method="POST" Call="Refused"/>
</Routes>
}

ClassMethod Applied() As %Status
{
    Quit ..Press("OcuDocket.Test.Flow.ZzApplied")
}

ClassMethod Refused() As %Status
{
    Quit ..Press("OcuDocket.Test.Flow.ZzRefused")
}

ClassMethod Press(class As %String) As %Status
{
    Set command = $ClassMethod(class, "%New")
    Set sc = ##class(OcuDocket.Flow.Press).Run(command, {"uid":"zz-1","amountShown":"5"}, "Zz stated effect", .press)
    If $$$ISERR(sc) Throw ##class(OcuDocket.Api.CodedError).%New(##class(OcuDocket.Api.CodedError).CodeOf(sc))
    Set data = {}
    Do data.%Set("outcome", press.Outcome, "string")
    Quit ..Reply(data)
}

}
EOF
}

# --- reading the instance and the proxy ---

json() { python3 -I -c 'import json,sys; j=json.loads(sys.argv[1]); print(j.get(sys.argv[2], ""))' "$1" "$2" 2>/dev/null; }

# session <namespace>: the RES lines of the lines on stdin, run in an IRIS session in the stack's container.
session() {
  (cd "$dir" && docker compose exec -T iris iris session IRIS -U "$1" 2>/dev/null) | LC_ALL=C tr -d '\r' | sed -n 's/^RES //p'
}

# proxy_login: signs in as the shared account through the proxy; sets tok.
proxy_login() {
  local signin user pw login
  tok=""
  signin=$(curl -sk -m 20 -H "Cookie: $cookie_hdr" "$base/ocudocket/sign-in.json")
  user=$(json "$signin" name)
  pw=$(json "$signin" password)
  shared_pw=$pw
  login=$(curl -sk -m 20 -X POST -H "Cookie: $cookie_hdr" -H "Origin: $base" -H 'Content-Type: application/json' -d "{\"user\":\"$user\",\"password\":\"$pw\"}" "$base/ocudocket/api/login")
  tok=$(json "$login" access_token)
  refresh_tok=$(json "$login" refresh_token)
  pw=""
  login=""
}
proxy_logout() {
  curl -sk -m 20 -o /dev/null -X POST -H "Cookie: $cookie_hdr" -H "Origin: $base" -H "Authorization: Bearer $tok" "$base/ocudocket/api/logout"
  tok=""
}

# proxy_status: sets ps_reset, ps_fresh (null when nothing is due) and ps_server from the status call through the proxy.
proxy_status() {
  local raw
  proxy_login
  raw=$(curl -sk -m 20 -H "Cookie: $cookie_hdr" -H "Authorization: Bearer $tok" "$base/ocudocket/api/v1/status")
  proxy_logout
  set -- $(printf '%s' "$raw" | python3 -I -c 'import json,sys; d=json.load(sys.stdin)["data"]; print(d["resetNumber"], d["startsFreshAt"] or "null", d["serverTime"])' 2>/dev/null)
  ps_reset=${1:-?}
  ps_fresh=${2:-?}
  ps_server=${3:-?}
}

# press <applied|refused>: POSTs the probe route through the proxy as the shared account; the code is in pcode.
press() {
  proxy_login
  pcode=$(curl -sk -m 60 -o /dev/null -w '%{http_code}' -X POST -H "Cookie: $cookie_hdr" -H "Origin: $base" -H "Authorization: Bearer $tok" "$base/ocudocket/api/v1/zz-press/$1")
  proxy_logout
}

# --- the host check, run as cron runs it ---

hc_log() { cat "$dir/demo/log/host-check.log" 2>/dev/null; }
hc_alerts() { cat "$dir/demo/log/alerts.log" 2>/dev/null; }
hc_n() { hc_log | grep -c " $1 "; }
hc_run() {
  local t=$SECONDS
  hc_before=$(hc_log | wc -l | tr -d ' ')
  (cd / && env -i PATH="$PATH" HOME="$HOME" bash "$dir/demo/host-check.sh") >"$tmp/hc.out" 2>&1 </dev/null
  hc_rc=$?
  hc_secs=$((SECONDS - t))
  cat "$tmp/hc.out" >> "$tmp/hc.all"
  hc_new=$(hc_log | tail -n +$((hc_before + 1)))
}
new_has() { printf '%s\n' "$hc_new" | grep -q " $1 "; }
beat_secs() { printf '%s\n' "$hc_new" | sed -n 's/.* post-check heartbeat moved after \([0-9]*\) s.*/\1/p' | head -n 1; }
field_of() { printf '%s\n' "$1" | sed -n "s/.* $2=\([^ ]*\).*/\1/p" | head -n 1; }
# set_min <MB>: the one DEMO_MIN_FREE_MB line of the stack's demo/.env.
set_min() { set_env DEMO_MIN_FREE_MB "$1"; }
# set_env <name> <value>: the one line NAME=value of the stack's demo/.env.
set_env() { { grep -v "^$1=" "$dir/demo/.env"; printf '%s=%s\n' "$1" "$2"; } > "$tmp/demo.env"; cp "$tmp/demo.env" "$dir/demo/.env"; chmod 600 "$dir/demo/.env"; }

# --- the stack ---

unset DEMO_VOLUME
overlay_prepare
tree=$tmp/tree
idx=$tmp/index
src_tree=$(cd "$root" && GIT_INDEX_FILE=$idx sh -c 'git read-tree HEAD && git add -A && git write-tree') || src_tree=""
if [ -z "$src_tree" ] || ! bash "$root/ci/release-tree.sh" "$tree" --ref "$src_tree" >/dev/null 2>&1; then
  echo "FAIL the release tree could not be assembled from the working tree"
  exit 1
fi
case $part in running | stopped) write_probes "$tree" ;; esac
if [ "$part" = daily ] || [ "$part" = fallback ]; then
  # The host copy of the dataset: the host's test cache primes it when it has the files, and demo/dataset.py fetch makes it complete.
  commit=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["source"]["commit"])' "$tree/data/supplied/manifest.json")
  cache=${OCD_DATASET_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/ocudocket/dataset}/$commit/upstream
  # the host copy is demo/dataset/<id>.<first 12 characters of the manifest's sha256>/
  sha12=$(python3 -I -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest()[:12])' "$tree/data/supplied/manifest.json")
  host_copy=demo/dataset/supplied.$sha12
  if [ -d "$cache" ]; then
    mkdir -p "$tree/$host_copy"
    cp -R "$cache" "$tree/$host_copy/upstream"
  fi
  if fetch_out=$(python3 -I "$tree/demo/dataset.py" fetch supplied "$tree/$host_copy" 2>&1) && python3 -I "$tree/demo/dataset.py" check supplied "$tree/$host_copy" >/dev/null 2>&1; then
    pass "the host copy of the dataset is fetched and matches the manifest: ${fetch_out##*(}"
  else
    fail "demo/dataset.py fetch: $fetch_out"
    exit 1
  fi
fi
overlay_up --from "$tree" --env OCUDOCKET_DEMO=1 --env OCUDOCKET_FRESH_AFTER=1 --env OCUDOCKET_FRESH_CAP=2 --env OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast || exit 1
overlay_configure || exit 1
overlay_start || exit 1
if wait_proxy 60; then pass "the proxy answers"; else fail "the proxy does not answer ($proxy_code)"; exit 1; fi
open_gate
if [ -n "$cookie_hdr" ]; then pass "the gate password opens the gate"; else fail "no gate cookie"; exit 1; fi
set_min 1
if [ "$part" = daily ] || [ "$part" = fallback ]; then set_env DEMO_INSTALL_HOUR 0; fi
: > "$tmp/hc.all"

proxy_status
if [ "$ps_reset" != "?" ] && [ "$ps_fresh" = null ]; then pass "the status call through the proxy answers: reset number $ps_reset, nothing due"; else fail "the status call answered: $ps_reset $ps_fresh $ps_server"; exit 1; fi
base_reset=$ps_reset
# durable_kb: the size of the instance's /durable folder, in KB.
durable_kb() { (cd "$dir" && docker compose exec -T iris du -sk /durable </dev/null 2>/dev/null) | awk 'NR == 1 { print $1 }'; }
du_install=$(durable_kb)
# flag_state: "present" or "absent", the restore flag in the instance's durable folder (reset.sh is its only writer).
flag_state() { (cd "$dir" && docker compose exec -T iris sh -c 'if [ -e /durable/ocudocket/flag ]; then echo present; else echo absent; fi' </dev/null 2>/dev/null) | head -n 1; }

if [ "$part" = running ]; then
  # 1. nothing due
  hc_run
  proxy_status
  if [ "$hc_rc" -eq 0 ] && [ "$(printf '%s\n' "$hc_new" | wc -l | tr -d ' ')" = 1 ] && new_has not-due && [ "$ps_reset" = "$base_reset" ] && [ "$ps_fresh" = null ]; then
    pass "nothing pressed: the run logs not-due, and the reset number is $base_reset still"
  else
    fail "the first run: rc $hc_rc: $hc_new"
  fi
  t_nothing_due=$hc_secs
  # the run read the status over busybox nc inside the proxy's container (the token on stdin only): its not-due line holds the values
  if printf '%s\n' "$hc_new" | grep -q "not-due resetNumber=$base_reset startsFreshAt=null serverTime=[0-9T:Z-]*\$"; then
    pass "the host check read the status call over nc: its not-due line holds resetNumber=$base_reset"
  else
    fail "the not-due line does not hold the status read over nc: $hc_new"
  fi

  # 2. traffic that never counts
  press refused
  if [ "$pcode" = 409 ]; then pass "a refused press answers 409"; else fail "a refused press answered $pcode"; fi
  for n in 1 2; do
    session SC <<'COS' | grep -q '^feed 1$' || fail "a ZzFeed command was not sent"
Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Test.Flow.ZzFeed).%New(), .outcome)
Write !, "RES feed ", +sc
Halt
COS
  done
  proxy_login
  rcode=$(curl -sk -m 20 -o "$tmp/refresh.json" -w '%{http_code}' -X POST -H "Cookie: $cookie_hdr" -H "Origin: $base" -H 'Content-Type: application/json' -d "{\"grant_type\":\"refresh_token\",\"refresh_token\":\"$refresh_tok\"}" "$base/ocudocket/api/refresh")
  tok=$(json "$(cat "$tmp/refresh.json")" access_token)
  : > "$tmp/refresh.json"
  vcode=$(curl -sk -m 30 -o /dev/null -w '%{http_code}' -H "Cookie: $cookie_hdr" "$base/csp/sc/_DeepSee.UserPortal.Home.zen")
  ocode=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' -X POST -H "Cookie: $cookie_hdr" -H "Origin: $base" -H "Authorization: Bearer $tok" "$base/ocudocket/api/logout")
  tok=""
  if [ "$rcode" = 200 ]; then pass "a refresh through the proxy answers 200"; else fail "a refresh answered $rcode"; fi
  if [ "$ocode" = 200 ]; then pass "a sign-out with the refreshed token through the proxy answers 200"; else fail "the sign-out answered $ocode"; fi
  if DEMO_GATE_PASSWORD="$gate_password" bash "$root/demo/check-exposure.sh" --insecure "$base" >"$tmp/exposure.out" 2>&1; then pass "check-exposure.sh passes against the proxy"; else fail "check-exposure.sh failed: $(grep '^FAIL' "$tmp/exposure.out" | head -n 3 | tr '\n' ' ')"; fi
  proxy_status
  hc_run
  if [ "$(flag_state)" = absent ]; then pass "no page or call of that traffic wrote the restore flag"; else fail "the restore flag is $(flag_state) after traffic that never counts"; fi
  if [ "$vcode" = 200 ] && [ "$ps_reset" = "$base_reset" ] && [ "$ps_fresh" = null ] && [ "$hc_rc" -eq 0 ] && new_has not-due && ! new_has restore; then
    pass "a refused press, ZzFeed twice, the exposure check, a sign-in, a refresh, a sign-out, the status call and a viewer path ($vcode) leave the reset number and startsFreshAt as they were, and the run logs not-due"
  else
    fail "after the traffic that never counts: viewer path $vcode; $ps_reset $ps_fresh; $hc_new"
  fi

  # 3. applied presses, then the runs every 10 s
  press applied
  first_code=$pcode
  sleep 30
  press applied
  if [ "$first_code" = 200 ] && [ "$pcode" = 200 ]; then pass "two applied presses about 30 s apart answer 200"; else fail "the applied presses answered $first_code and $pcode"; exit 1; fi
  proxy_status
  due_at=$ps_fresh
  times=$(session SC <<'COS'
Write !, "RES first ", ##class(OcuDocket.Store.State).FirstPressAt()
Write !, "RES latest ", ##class(OcuDocket.Store.State).LatestPressAt()
Halt
COS
)
  first_at=$(printf '%s\n' "$times" | sed -n 's/^first //p')
  latest_at=$(printf '%s\n' "$times" | sed -n 's/^latest //p')
  want=$(python3 -I - "$first_at" "$latest_at" <<'PY'
import datetime, sys
def plus(v, m):
    return (datetime.datetime.strptime(v, "%Y-%m-%dT%H:%M:%SZ") + datetime.timedelta(minutes=m)).strftime("%Y-%m-%dT%H:%M:%SZ")
print(min(plus(sys.argv[2], 1), plus(sys.argv[1], 2)))
PY
)
  if [ -n "$want" ] && [ "$due_at" = "$want" ]; then pass "startsFreshAt is the earlier of the latest press plus 1 minute and the first plus 2 ($due_at)"; else fail "startsFreshAt is $due_at, wanted $want (first $first_at, latest $latest_at)"; fi

  restored=0
  early_restore=0
  runs=0
  while [ "$runs" -lt 30 ]; do
    hc_run
    runs=$((runs + 1))
    served=$(field_of "$hc_new" serverTime)
    if new_has restore; then
      if [ -n "$served" ] && ! [ "$served" \< "$due_at" ]; then restored=1; else early_restore=1; fi
      break
    fi
    if ! new_has not-due || ! [ "$served" \< "$due_at" ]; then
      fail "a run before the due instant did not log not-due, or was past it: $hc_new"
      break
    fi
    sleep 10
  done
  if [ "$restored" = 1 ] && [ "$early_restore" = 0 ] && new_has restored; then
    pass "$((runs - 1)) runs before the due instant logged not-due, and the first run at or after it restored"
  else
    fail "the restore: restored=$restored early=$early_restore after $runs runs: $hc_new"
  fi
  t_restore=$hc_secs
  du_restore=$(durable_kb)
  proxy_status
  if [ "$ps_reset" = "$((base_reset + 1))" ] && [ "$ps_fresh" = null ]; then pass "the status call shows reset number $ps_reset and nothing due"; else fail "after the restore the status call shows $ps_reset $ps_fresh"; fi
  if ! hc_alerts | grep -q ' ALERT ' && ! printf '%s\n' "$hc_new" | grep -q ' alert '; then pass "the post-check after the restore raises no alert"; else fail "an alert after the restore: $(hc_alerts)"; fi
  t_beat=$(beat_secs)
  if [ -n "$t_beat" ]; then pass "the heartbeat moved $t_beat s after the restore"; else fail "no heartbeat line: $hc_new"; fi

  # 4. free space
  free_mb=$(cd "$dir" && docker compose exec -T iris df -Pk /durable </dev/null | awk 'NR == 2 { print int($4 / 1024) }')
  case $free_mb in '' | *[!0-9]*) fail "the free space could not be read"; free_mb=0 ;; esac
  set_min $((free_mb + 100000))
  hc_run
  hc_run
  if [ "$(hc_alerts | grep -c ' ALERT space ')" = 1 ] && [ "$(hc_log | grep -c ' alert space ')" = 1 ]; then pass "free space below the threshold: one ALERT space over two runs ($free_mb MB free)"; else fail "space alert lines: $(hc_alerts | tr '\n' '|')"; fi
  set_min 1
  hc_run
  hc_run
  if [ "$(hc_alerts | grep -c ' CLEARED space')" = 1 ] && [ "$(hc_alerts | grep -c ' ALERT ')" = 1 ]; then pass "with the threshold at 1 MB: one CLEARED space"; else fail "space lines: $(hc_alerts | tr '\n' '|')"; fi

  # 5. the logs
  if ! hc_log | grep -vqE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z [a-z-]+ ' && ! hc_alerts | grep -vqE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z (ALERT|CLEARED) '; then pass "every line of both logs is timestamped"; else fail "an unstamped log line"; fi
  if [ -n "$shared_pw" ] && ! grep -qF "$shared_pw" "$dir/demo/log/host-check.log" "$dir/demo/log/alerts.log" "$tmp/hc.all"; then pass "the shared password is in neither log and not in the check's output"; else fail "the shared password appears in a log or in the output"; fi
  other=$(find "$dir/demo/log" "$dir/demo/state" ! -user "$(id -un)" 2>/dev/null | head -n 1)
  if [ -z "$other" ]; then pass "every file under demo/log and demo/state belongs to the running user"; else fail "a file belongs to another user: $other"; fi
  echo "HOSTCHECK part=running not_due_run=${t_nothing_due}s restore_run=${t_restore}s heartbeat=${t_beat:-?}s free_mb=$free_mb durable_kb_after_install=${du_install:-?} durable_kb_after_restore=${du_restore:-?}"
fi

if [ "$part" = stopped ]; then
  # 1. a suspended task, a stopped container, nothing due
  session %SYS <<'COS' | grep -q '^saved 1$' || fail "SC_MasterTask could not be suspended"
Set t = ##class(%SYS.Task).OpenId("SC_MasterTask")
Set t.Suspended = 1
Write !, "RES saved ", +t.%Save()
Halt
COS
  (cd "$dir" && docker compose stop iris >/dev/null 2>&1 </dev/null)
  hc_run
  if wait_healthy 5 && [ "$hc_rc" -eq 0 ] && new_has start && new_has started && new_has not-due && ! new_has restore; then pass "stopped container, nothing due: the run starts it, and it is healthy"; else fail "the start run: rc $hc_rc: $hc_new"; fi
  if [ "$(hc_alerts | grep -c ' ALERT task ')" = 1 ] && [ "$(hc_alerts | grep -c ' ALERT ')" = 1 ] && ! printf '%s\n' "$hc_new" | grep -q 'heartbeat moved' && printf '%s\n' "$hc_new" | grep -q 'heartbeat wait is skipped'; then pass "the suspended task raises one ALERT task and the heartbeat is not waited for"; else fail "alerts: $(hc_alerts | tr '\n' '|'); $hc_new"; fi
  t_start=$hc_secs
  proxy_status
  if [ "$ps_fresh" = null ]; then pass "after the start nothing is due"; else fail "after the start $ps_fresh is due"; fi
  base_reset=$ps_reset

  # 2. a press, a stopped container, past due
  press applied
  if [ "$pcode" = 200 ]; then pass "an applied press answers 200"; else fail "the applied press answered $pcode"; fi
  proxy_status
  due_at=$ps_fresh
  (cd "$dir" && docker compose stop iris >/dev/null 2>&1 </dev/null)
  sleep 70
  hc_run
  proxy_status
  if [ "$hc_rc" -eq 0 ] && new_has start && new_has started && new_has restore && new_has restored && [ "$ps_reset" = "$((base_reset + 1))" ] && [ "$ps_fresh" = null ]; then
    pass "a press past due and the container stopped: one run starts it and restores, reset number $ps_reset, nothing due (it was due at $due_at)"
  else
    fail "the start and restore run: rc $hc_rc: $hc_new / $ps_reset $ps_fresh"
  fi
  t_both=$hc_secs
  if [ "$(hc_alerts | grep -c ' CLEARED task')" = 1 ] && [ "$(hc_alerts | grep -c ' ALERT ')" = 1 ]; then pass "the restore brings back the captured task: the post-check passes and CLEARED task follows"; else fail "alerts: $(hc_alerts | tr '\n' '|'); $hc_new"; fi
  t_beat=$(beat_secs)
  if [ -n "$t_beat" ]; then pass "the heartbeat moved $t_beat s after the restore"; else fail "no heartbeat line: $hc_new"; fi
  if [ -n "$shared_pw" ] && ! grep -qF "$shared_pw" "$dir/demo/log/host-check.log" "$dir/demo/log/alerts.log" "$tmp/hc.all"; then pass "the shared password is in neither log and not in the check's output"; else fail "the shared password appears in a log or in the output"; fi
  other=$(find "$dir/demo/log" "$dir/demo/state" ! -user "$(id -un)" 2>/dev/null | head -n 1)
  if [ -z "$other" ]; then pass "every file under demo/log and demo/state belongs to the running user"; else fail "a file belongs to another user: $other"; fi
  echo "HOSTCHECK part=stopped start_run=${t_start}s start_and_restore_run=${t_both}s heartbeat=${t_beat:-?}s"
fi


# --- the daily install (Story 18.5) ---

# mounted_volume: the volume mounted at /durable in the stack's iris container.
mounted_volume() {
  local cid
  cid=$(cd "$dir" && docker compose ps --all -q iris </dev/null 2>/dev/null | head -n 1)
  docker inspect --format '{{range .Mounts}}{{if eq .Destination "/durable"}}{{.Name}}{{end}}{{end}}' "$cid" 2>/dev/null
}
volume_exists() { docker volume inspect "$1" >/dev/null 2>&1; }
env_volume() { sed -n 's/^DEMO_VOLUME=//p' "$dir/.env" | tail -n 1; }
# page_header: the X-OcuDocket-Proxy value of a page path through the proxy ("" when none).
page_header() { curl -sk -m 10 -D - -o /dev/null -H "Cookie: $cookie_hdr" "$base/ocudocket/" 2>/dev/null | tr -d '\r' | sed -n 's/^[Xx]-[Oo]cu[Dd]ocket-[Pp]roxy: //p' | head -n 1; }
# hc_bg_start / hc_bg_wait: the check, as cron runs it, in the background of this script.
hc_bg_start() {
  hc_before=$(hc_log | wc -l | tr -d ' ')
  hc_t0=$SECONDS
  # shellcheck disable=SC2086
  (cd / && env -i PATH="$PATH" HOME="$HOME" "$@" bash "$dir/demo/host-check.sh" ${hc_args:-}) >"$tmp/hc.out" 2>&1 </dev/null &
  hc_pid=$!
}
hc_bg_wait() {
  wait "$hc_pid"
  hc_rc=$?
  hc_secs=$((SECONDS - hc_t0))
  cat "$tmp/hc.out" >> "$tmp/hc.all"
  hc_new=$(hc_log | tail -n +$((hc_before + 1)))
}
log_field() { printf '%s\n' "$hc_new" | sed -n "s/.* $1 .*$2=\([0-9]*\).*/\1/p" | head -n 1; }
no_secret() {
  if [ -n "${shared_pw:-}" ] && ! grep -qF "$shared_pw" "$dir/demo/log/host-check.log" "$dir/demo/log/alerts.log" "$tmp/hc.all" 2>/dev/null; then pass "the shared password is in neither log and not in the check's output"; else fail "the shared password appears in a log or in the output, or was not read"; fi
  if ! grep -qF "$gate_password" "$dir/demo/log/host-check.log" "$dir/demo/log/alerts.log" "$tmp/hc.all" 2>/dev/null; then pass "the gate password is in neither log and not in the check's output"; else fail "the gate password appears in a log or in the output"; fi
  other=$(find "$dir/demo/log" "$dir/demo/state" ! -user "$(id -un)" 2>/dev/null | head -n 1)
  if [ -z "$other" ]; then pass "every file under demo/log and demo/state belongs to the running user"; else fail "a file belongs to another user: $other"; fi
}

if [ "$part" = daily ]; then
  old_vol=$(mounted_volume)
  if [ -n "$old_vol" ] && volume_exists "$old_vol"; then pass "the instance mounts a volume before the install: $old_vol"; else fail "no volume is mounted before the install"; exit 1; fi
  if [ -z "$(env_volume)" ]; then pass "the stack's .env names no DEMO_VOLUME before the install"; else fail "the stack's .env names a volume before the install"; fi
  if [ -d "$dir/$host_copy/upstream" ]; then pass "the stack's folder holds the host copy of the dataset"; else fail "the host copy is not in the stack's folder"; fi
  free_mb=$(cd "$dir" && docker compose exec -T iris df -Pk /durable </dev/null | awk 'NR == 2 { print int($4 / 1024) }')
  du_old=$(durable_kb)
  proxy_status
  before_reset=$ps_reset
  if [ "$before_reset" != "?" ] && [ "$ps_fresh" = null ]; then pass "before the install: reset number $before_reset, nothing due"; else fail "the status call before the install: $ps_reset $ps_fresh"; exit 1; fi

  hc_bg_start
  seen_install=0
  old_kept=1
  tries=0
  while kill -0 "$hc_pid" 2>/dev/null && [ "$tries" -lt 1500 ]; do
    if [ "$(page_header)" = install ]; then seen_install=$((seen_install + 1)); fi
    # in this order: the marker, then the volume, then the .env, which names the new volume before the earlier one may go (step 7)
    if [ -e "$dir/demo/state/daily-install" ] && ! volume_exists "$old_vol" && [ -z "$(env_volume)" ]; then old_kept=0; fi
    tries=$((tries + 1))
    sleep 1
  done
  hc_bg_wait
  if [ "$hc_rc" -eq 0 ] && printf '%s\n' "$hc_new" | grep -q ' install daily install' && printf '%s\n' "$hc_new" | grep -q ' installed volume='; then pass "the run logs install and installed ($hc_secs s)"; else fail "the daily install run: rc $hc_rc: $hc_new"; fi
  if [ "$seen_install" -ge 3 ]; then pass "while the install ran, a page path through the proxy answered with X-OcuDocket-Proxy: install ($seen_install looks)"; else fail "the proxy served the long form only $seen_install times during the install"; fi
  if [ "$old_kept" = 1 ]; then pass "the earlier volume existed at every look while the install ran and the stack's .env named no new volume"; else fail "the earlier volume disappeared during the install, before the stack's .env named the new one"; fi
  new_vol=$(mounted_volume)
  if [ ! -e "$dir/demo/state/daily-install" ] && [ ! -e "$dir/demo/state/daily-install.run" ] && [ ! -e "$dir/demo/state/post-check.pending" ]; then pass "the marker, the journal and the pending post-check are gone"; else fail "a daily-install file is left in demo/state"; fi
  if [ -n "$new_vol" ] && [ "$new_vol" != "$old_vol" ] && [ "$(env_volume)" = "$new_vol" ]; then pass "the instance mounts $new_vol, which the stack's .env names"; else fail "the instance mounts '$new_vol', the .env names '$(env_volume)', the earlier was $old_vol"; fi
  if ! volume_exists "$old_vol"; then pass "the earlier volume is gone"; else fail "the earlier volume $old_vol still exists"; fi
  resolved=$(cd "$dir" && unset DEMO_VOLUME && docker compose -p "$project" config </dev/null 2>/dev/null | awk '/^volumes:/ { v = 1; next } v && /^[^ ]/ { v = 0 } v && $1 == "name:" { print $2 }')
  if [ -n "$new_vol" ] && printf '%s\n' "$resolved" | grep -qxF "$new_vol"; then pass "Compose with no DEMO_VOLUME in its environment resolves the durable volume to $new_vol from the stack's .env"; else fail "Compose resolves the volume names to '$(printf '%s' "$resolved" | tr '\n' ' ')', not '$new_vol'"; fi
  proxy_status
  if [ "$ps_reset" != "?" ] && [ "$ps_reset" -gt "$before_reset" ] && [ "$ps_fresh" = null ]; then pass "the status call shows reset number $ps_reset (was $before_reset) and nothing due"; else fail "after the install the status call shows $ps_reset $ps_fresh (was $before_reset)"; fi
  loaded=$(cd "$dir" && docker compose exec -T iris sh -c 'ls /durable/iris/mgr/ocudocket/fetched/supplied/load | wc -l' </dev/null 2>/dev/null | tr -d ' \r')
  if [ "$loaded" = 17 ]; then pass "fetched/supplied/load/ holds 17 files, installed with no route to GitHub"; else fail "fetched/supplied/load/ holds '$loaded' files"; fi
  if ! hc_alerts | grep -q ' ALERT ' && ! printf '%s\n' "$hc_new" | grep -q ' alert '; then pass "the post-check after the switch raises no alert"; else fail "an alert after the install: $(hc_alerts | tr '\n' '|')"; fi
  if printf '%s\n' "$hc_new" | grep -q 'post-check heartbeat moved'; then pass "the heartbeat moved after the switch"; else fail "no heartbeat line: $hc_new"; fi
  hc_run
  if [ "$hc_rc" -eq 0 ] && ! printf '%s\n' "$hc_new" | grep -qE ' (install|installed|fell-back) ' && new_has not-due; then pass "a second run that day logs no install"; else fail "the second run: $hc_new"; fi
  no_secret
  prepare_s=$(printf '%s\n' "$(hc_log)" | sed -n 's/.* install prepared in \([0-9]*\) s.*/\1/p' | head -n 1)
  install_s=$(printf '%s\n' "$(hc_log)" | sed -n 's/.* installed volume=.* seconds=\([0-9]*\)$/\1/p' | head -n 1)

  # --install-now (Story 18.8): the same install again, the same day, with the hour and the day file ignored and the earlier image
  # recorded in the journal
  second_vol=$new_vol
  before_reset=$ps_reset
  hc_args=--install-now
  hc_bg_start
  hc_bg_wait
  hc_args=""
  third_vol=$(mounted_volume)
  proxy_status
  if [ "$hc_rc" -eq 0 ] && printf '%s\n' "$hc_new" | grep -q ' installed volume=' && ! printf '%s\n' "$hc_new" | grep -q ' fell-back '; then pass "--install-now installs again on the same day, with no hour and no day file asked ($hc_secs s)"; else fail "--install-now: rc $hc_rc: $hc_new"; fi
  if [ -n "$third_vol" ] && [ "$third_vol" != "$second_vol" ] && [ "$(env_volume)" = "$third_vol" ] && ! volume_exists "$second_vol"; then pass "--install-now: the instance mounts the newer volume $third_vol, the stack's .env names it and the one before is gone"; else fail "--install-now volumes: mounted '$third_vol', .env '$(env_volume)', before '$second_vol'"; fi
  if [ "$ps_reset" != "?" ] && [ "$ps_reset" -gt "$before_reset" ] && [ "$ps_fresh" = null ]; then pass "--install-now: the status call shows reset number $ps_reset (was $before_reset) and nothing due"; else fail "--install-now status: $ps_reset $ps_fresh"; fi
  if [ ! -e "$dir/demo/state/daily-install" ] && [ ! -e "$dir/demo/state/daily-install.run" ] && ! hc_alerts | grep -q ' ALERT '; then pass "--install-now: the marker and the journal are gone and no alert is active"; else fail "--install-now left a file or an alert: $(hc_alerts | tr '\n' '|')"; fi
  no_secret
  echo "HOSTCHECK part=daily-install-now install_now_s=$hc_secs"
  du_new=$(durable_kb)
  echo "HOSTCHECK part=daily prepare_s=${prepare_s:-?} install_s=${install_s:-?} durable_kb_old=${du_old:-?} durable_kb_new=${du_new:-?} free_mb=${free_mb:-?}"
fi

if [ "$part" = fallback ]; then
  old_vol=$(mounted_volume)
  proxy_status
  before_reset=$ps_reset
  env_before=$tmp/root.env.before
  cp "$dir/.env" "$env_before"
  started_before=$(docker inspect --format '{{.State.StartedAt}}' "$(cd "$dir" && docker compose ps --all -q iris </dev/null | head -n 1)")
  if [ -n "$old_vol" ] && volume_exists "$old_vol" && [ -n "$started_before" ] && [ "$before_reset" != "?" ]; then pass "before the fall-back parts: the instance mounts $old_vol, started at $started_before, reset number $before_reset"; else fail "before the fall-back parts: mounted '$old_vol', started '$started_before', reset number $before_reset"; exit 1; fi
  copy_file=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["files"][0]["path"])' "$dir/data/supplied/manifest.json")
  copy_path=$dir/$host_copy/upstream/$copy_file
  cp "$copy_path" "$tmp/copy.orig"
  printf 'changed\n' >> "$copy_path"
  hc_run
  alerts_a=$(hc_alerts | grep -c ' ALERT install ')
  started_after=$(docker inspect --format '{{.State.StartedAt}}' "$(cd "$dir" && docker compose ps --all -q iris </dev/null | head -n 1)")
  proxy_status
  if [ "$hc_rc" -eq 0 ] && [ "$alerts_a" = 1 ] && [ -n "$started_after" ] && [ "$started_after" = "$started_before" ] && [ ! -e "$dir/demo/state/daily-install" ] && [ ! -e "$dir/demo/state/daily-install.run" ] && [ "$ps_reset" = "$before_reset" ] && [ "$(mounted_volume)" = "$old_vol" ]; then
    pass "(a) a changed file in the host copy: one ALERT install, the instance was not stopped, no marker, the reset number is $ps_reset still"
  else
    fail "(a) rc $hc_rc; alerts $alerts_a; started $started_before / $started_after; reset $before_reset / $ps_reset; $hc_new"
  fi
  cp "$tmp/copy.orig" "$copy_path"
  chmod 644 "$copy_path"
  rm -f "$dir/demo/state/daily-install.day"
  hc_bg_start DEMO_INSTALL_WAIT=30
  hc_bg_wait
  alerts_b=$(hc_alerts | grep -c ' ALERT install ')
  proxy_status
  if [ "$hc_rc" -eq 0 ] && printf '%s\n' "$hc_new" | grep -q ' fell-back volume=' && printf '%s\n' "$hc_new" | grep -qE ' install falling back to .* at step install: not ready in [0-9]+ s'; then pass "(b) the install is not ready in 30 s: the run logs fell-back ($hc_secs s)"; else fail "(b) the run: rc $hc_rc: $hc_new"; fi
  if [ "$(mounted_volume)" = "$old_vol" ] && [ "$ps_reset" = "$before_reset" ] && [ "$ps_fresh" = null ]; then pass "(b) the earlier volume is mounted again and the reset number is $ps_reset, as before"; else fail "(b) mounted '$(mounted_volume)' (was $old_vol), reset $ps_reset (was $before_reset), due $ps_fresh"; fi
  new_left=$(docker volume ls -q --filter "label=com.docker.compose.project=$project" | grep '_durable' | grep -vxF "$old_vol" | head -n 1)
  if [ -z "$new_left" ] && volume_exists "$old_vol"; then pass "(b) the new volume is gone and the earlier one stays"; else fail "(b) a volume of the project is left: $new_left"; fi
  if [ ! -e "$dir/demo/state/daily-install" ] && [ ! -e "$dir/demo/state/daily-install.run" ] && cmp -s "$dir/.env" "$env_before" && [ -z "$(env_volume)" ]; then pass "(b) the marker and the journal are gone and the root .env is as it was"; else fail "(b) a daily-install file is left, or the .env changed"; fi
  if [ "$alerts_b" = 2 ] && hc_alerts | grep ' ALERT install ' | tail -n 1 | grep -q 'fell back at step install: not ready in' && [ "$(hc_alerts | grep -c ' ALERT ')" = 2 ]; then pass "(b) one ALERT install names the step and the reason, and no other alert follows the fall-back's post-check"; else fail "(b) alerts: $(hc_alerts | tr '\n' '|')"; fi
  if printf '%s\n' "$hc_new" | grep -q 'post-check heartbeat moved'; then pass "(b) the post-check ran after the fall-back and the heartbeat moved"; else fail "(b) no post-check after the fall-back: $hc_new"; fi
  no_secret
  fallback_s=$(printf '%s\n' "$hc_new" | sed -n 's/.* fell-back volume=.* seconds=\([0-9]*\)$/\1/p' | head -n 1)
  echo "HOSTCHECK part=fallback fallback_s=${fallback_s:-?} run_s=$hc_secs"
fi

if [ "$part" = outside ]; then
  : > "$tmp/oc.all"
  # wait_signal: asks the proxy up to 30 times, a second apart and at most 2 s each, until it serves the file the last host-check
  # run wrote (the same `written`).
  wait_signal() {
    local want served n=0
    want=$(json "$(cat "$dir/demo/state/outside.json" 2>/dev/null)" written)
    [ -n "$want" ] || return 1
    while [ "$n" -lt 30 ]; do
      served=$(json "$(curl -sk -m 2 -H "Cookie: $cookie_hdr" "$base/_demo/outside.json")" written)
      [ "$served" = "$want" ] && return 0
      sleep 1
      n=$((n + 1))
    done
    return 1
  }
  # oc_run: the outside check against the proxy, once the proxy serves the new signal; sets oc_rc, oc_out and oc_secs.
  oc_run() {
    local t
    if ! wait_signal; then fail "the proxy did not serve the new /_demo/outside.json after 30 tries"; fi
    t=$SECONDS
    oc_out=$(DEMO_GATE_PASSWORD="$gate_password" DEMO_OUTSIDE_PAUSE=2 python3 -I "$root/demo/outside-check.py" --insecure --no-superset "$base" 2>"$tmp/oc.err")
    oc_rc=$?
    oc_secs=$((SECONDS - t))
    printf '%s\n' "$oc_out" >> "$tmp/oc.all"
    cat "$tmp/oc.err" >> "$tmp/oc.all"
  }
  oc_verdict() { printf '%s\n' "$oc_out" | grep -E "^[A-Z]+ $1( |$)" | head -n 1; }

  hc_run
  t_hc_first=$hc_secs
  if [ "$hc_rc" -eq 0 ] && new_has not-due; then pass "one host-check run logs not-due"; else fail "the host-check run: rc $hc_rc: $hc_new"; fi
  if [ -s "$dir/demo/state/outside.json" ] && ls -l "$dir/demo/state/outside.json" | grep -q '^-rw-------'; then pass "the run wrote demo/state/outside.json, mode 600"; else fail "demo/state/outside.json after the run"; fi
  started_at=$(json "$(cat "$dir/demo/state/outside.json" 2>/dev/null)" gatewayStartedAt)
  if printf '%s' "$started_at" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$'; then pass "the real docker compose logs, ps -q and inspect calls gave the signal a gateway start time ($started_at)"; else fail "gatewayStartedAt in the signal is '$started_at', not an Instant"; fi
  oc_run
  oc_ok=1
  for c in gate page sign-in status saved-copy host-signal host-check host-alerts; do [ "$(oc_verdict $c)" = "PASS $c" ] || oc_ok=0; done
  if [ "$oc_rc" -eq 0 ] && [ "$oc_ok" = 1 ] && printf '%s\n' "$oc_out" | grep -qx 'alerts=0'; then pass "the outside check passes on a real instance through the proxy: gate, page, sign-in, status, saved-copy, host-signal, host-check, host-alerts ($oc_secs s)"; else fail "the outside check: exit $oc_rc: $(printf '%s' "$oc_out" | tr '\n' '|' | cut -c1-500)"; fi
  t_oc_ok=$oc_secs
  nocookie=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' "$base/_demo/outside.json")
  withcookie=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' -H "Cookie: $cookie_hdr" "$base/_demo/outside.json")
  if [ "$nocookie" = 404 ] && [ "$withcookie" = 200 ]; then pass "/_demo/outside.json answers 404 without the gate cookie and 200 with it"; else fail "outside.json: no cookie $nocookie, cookie $withcookie"; fi
  served_date=$(curl -sk -m 20 -D - -o /dev/null -H "Cookie: $cookie_hdr" "$base/_demo/outside.json" | tr -d '\r' | sed -n 's/^[Dd]ate: //p' | head -n 1)
  if printf '%s' "$served_date" | grep -qE '^(Mon|Tue|Wed|Thu|Fri|Sat|Sun), [0-9]{2} (Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec) [0-9]{4} [0-9]{2}:[0-9]{2}:[0-9]{2} GMT$'; then pass "the proxy's answer for /_demo/outside.json carries a Date header in the form the outside check reads"; else fail "the Date header of /_demo/outside.json is '$served_date'"; fi

  free_mb=$(cd "$dir" && docker compose exec -T iris df -Pk /durable </dev/null | awk 'NR == 2 { print int($4 / 1024) }')
  case $free_mb in '' | *[!0-9]*) fail "the free space could not be read"; free_mb=0 ;; esac
  set_min $((free_mb + 100000))
  hc_run
  oc_run
  if [ "$(hc_alerts | grep -c ' ALERT space ')" = 1 ] && [ "$oc_rc" -eq 1 ] && [ "$(oc_verdict host-alerts)" = "ALERT host-alerts 1 active" ] && printf '%s\n' "$oc_out" | grep -qx 'alerts=1'; then pass "ALERT space on the host: the outside check exits 1 with ALERT host-alerts 1 active, and names no key"; else fail "space raised: exit $oc_rc: $(printf '%s' "$oc_out" | tr '\n' '|' | cut -c1-500); $(hc_alerts | tr '\n' '|')"; fi
  set_min 1
  hc_run
  oc_run
  if [ "$(hc_alerts | grep -c ' CLEARED space')" = 1 ] && [ "$oc_rc" -eq 0 ] && [ "$(oc_verdict host-alerts)" = "PASS host-alerts" ]; then pass "with the threshold at 1 MB: CLEARED space, and the outside check passes again"; else fail "space cleared: exit $oc_rc: $(printf '%s' "$oc_out" | tr '\n' '|' | cut -c1-500); $(hc_alerts | tr '\n' '|')"; fi

  if ! grep -qF -e "$gate_password" -e "$gate_cookie" -e "${shared_pw:-zz-no-password}" "$tmp/oc.all" "$tmp/hc.all" "$dir/demo/log/host-check.log" "$dir/demo/log/alerts.log" "$dir/demo/state/outside.json"; then pass "no output of the outside check, the host check or the signal file holds the gate password, the gate cookie or the shared password"; else fail "a secret appears in an output or in the signal file"; fi
  no_secret
  echo "OUTSIDE part=outside host_check_run_s=${t_hc_first:-?} outside_check_s=${t_oc_ok:-?}"
fi

# --- teardown ---

overlay_teardown

[ "$fails" -eq 0 ]
