# The helpers of every install-tier case. Each case file in this folder sources this file first; it is never run alone. It needs
# what ci/install-tier.sh sets before it runs a case file: the command line's values (tree, down and the case flags), stack,
# dataset_py, contract_py, scratch, copy, custom, fails and projects, and the file OCD_STACK_NOTES (see cleanup).
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# down_tree <dir>: removes that folder's compose project, its volume and its built image (never the folder).
down_tree() {
  if [ -f "$1/docker-compose.yml" ]; then
    bash "$stack" down --dir "$1" >/dev/null 2>&1
  fi
}

cleanup() {
  if [ "$down" -eq 1 ] && [ "$nobash" -eq 0 ]; then down_tree "$tree"; fi
  if [ -n "$copy" ]; then
    down_tree "$copy"
    rm -rf "$copy"
  fi
  if [ -n "$custom" ]; then
    down_tree "$custom"
    rm -rf "$custom"
  fi
  # DW-596: a stack of the case that passed only on its second install attempt left the first attempt's evidence in the notes file.
  if [ -n "${OCD_STACK_NOTES:-}" ] && [ -s "$OCD_STACK_NOTES" ]; then
    fail "install: a stack's install passed only on its second attempt"
    cat "$OCD_STACK_NOTES"
    rm -rf "$scratch"
    exit 1
  fi
  rm -rf "$scratch"
}
trap cleanup EXIT

# The license-unit helpers (lu_*, portal_*) are in license.sh, which only this file sources.
. "$(dirname "${BASH_SOURCE[0]}")/license.sh"

# block <readme> <name> [language]: the content of the fenced block (sh unless another language is named) that follows the
# marker <!-- ci-run: name -->.
block() {
  awk -v want="$2" -v lang="${3:-sh}" '
    state == 0 && $0 == "<!-- ci-run: " want " -->" { state = 1; next }
    state == 1 && $0 ~ /^[ \t]*$/ { next }
    state == 1 && $0 == "```" lang { state = 2; next }
    state == 1 { exit 1 }
    state == 2 && $0 == "```" { found = 1; exit 0 }
    state == 2 { print }
    END { if (!found) exit 1 }
  ' "$1"
}

# run_block <dir> <name>: runs the README's block in that folder with bash, word for word.
run_block() {
  local text
  text=$(block "$1/README.md" "$2") || { echo "install-tier: no ci-run block named $2 in $1/README.md" >&2; return 1; }
  [ -n "$text" ] || { echo "install-tier: the ci-run block $2 is empty" >&2; return 1; }
  (cd "$1" && bash -e -c "$text")
}

# env_value <dir> <name>: the value of NAME=value in <dir>/.env, empty when absent.
env_value() {
  sed -n "s/^$2=//p" "$1/.env" 2>/dev/null | tail -n 1 | tr -d '\r"'"'"
}

# port_taken <port>: succeeds when something listens on that port on this machine.
port_taken() {
  (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null
}

# tree_env <dir> [--no-port]: gives a README-install tree its own compose project and, unless --no-port is given, its own web port,
# in <dir>/.env, before the tree's first compose call. The project is readme-<folder slug>-<cksum of the folder's absolute path>
# (lowercase [a-z0-9-]): two folders of one name in two worktrees get two projects, the same folder keeps its project from run to
# run, and the name never starts with ocd-, so ci/stack.sh's cap and ls leave it alone. The port is the first one that nothing
# listens on from a random start in 25000-25999 (OCD_TIER_PORT_START, an offset, replaces the random start in a test). It also pins
# the weather source to https://weather-source.invalid (RFC 6761: never resolves), so that no README-install tree of a test reaches
# the real service; a line that names OCUDOCKET_WEATHER_SOURCE already is kept. A line the
# file already holds is kept and not added again, as is every other line. It prints one line naming the project and the port, and
# exits 2 with a plain line when no port in the range is free.
tree_env() {
  local dir=$1 portopt=${2:-} abs slug sum name port start i p env
  env="$dir/.env"
  abs=$(cd "$dir" 2>/dev/null && pwd -P) || { echo "install-tier: no such folder: $dir" >&2; exit 2; }
  if [ -s "$env" ] && [ -n "$(tail -c 1 "$env")" ]; then printf '\n' >> "$env"; fi
  if ! grep -q '^COMPOSE_PROJECT_NAME=' "$env" 2>/dev/null; then
    slug=$(printf '%s' "${abs##*/}" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9-' '-')
    sum=$(printf '%s' "$abs" | cksum | awk '{ print $1 }')
    printf 'COMPOSE_PROJECT_NAME=readme-%s-%s\n' "$slug" "$sum" >> "$env"
  fi
  name=$(env_value "$dir" COMPOSE_PROJECT_NAME)
  if [ "$portopt" = --no-port ]; then
    port=default
  else
    port=$(env_value "$dir" OCUDOCKET_WEB_PORT)
    if [ -z "$port" ]; then
      start=$(( ${OCD_TIER_PORT_START:-$RANDOM} % 1000 ))
      i=0
      while [ "$i" -lt 1000 ]; do
        p=$((25000 + (start + i) % 1000))
        if ! port_taken "$p"; then port=$p; break; fi
        i=$((i + 1))
      done
      [ -n "$port" ] || { echo "install-tier: no host port from 25000 to 25999 is free." >&2; exit 2; }
      printf 'OCUDOCKET_WEB_PORT=%s\n' "$port" >> "$env"
    fi
  fi
  if ! grep -q '^OCUDOCKET_WEATHER_SOURCE=' "$env" 2>/dev/null; then
    printf 'OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid\n' >> "$env"
  fi
  echo "tree ${abs##*/}: compose project $name, port $port"
}

# port_published <listing> <container port>: succeeds when a host mapping of the listing ('docker compose ps' Ports column, for
# example '1972/tcp, 127.0.0.1:24301->52773/tcp', one line per container) reaches that container port. An exposed port with no host
# mapping is not published. Entries are split at commas, spaces and line ends.
port_published() {
  local entry target
  while IFS= read -r entry; do
    case $entry in *'->'*) ;; *) continue ;; esac
    target=${entry#*->}
    target=${target%%/*}
    if [ "$2" -ge "${target%-*}" ] 2>/dev/null && [ "$2" -le "${target#*-}" ] 2>/dev/null; then return 0; fi
  done < <(printf '%s\n' "$1" | tr ', ' '\n\n')
  return 1
}

# bi_ports_ok <listing> <web port>: the Ports column of the instance's stack holds the web port's mapping to 52773 and no host mapping to 1972.
bi_ports_ok() {
  printf '%s\n' "$1" | grep -q ":$2->52773" && ! port_published "$1" 1972
}

# http <out-body-file> <curl args...>: prints the status code.
http() {
  local body=$1 out
  shift
  out=$(curl -sS -m 20 -o "$body" -w '%{http_code}' "$@" 2>/dev/null)
  printf '%s' "${out:-000}"
}

# json <file> <python expression over j>: prints the value of the expression, or "?" when the file is not JSON or the expression fails.
json() {
  python3 - "$1" "$2" <<'PY' 2>/dev/null || echo "?"
import json, sys
try:
    j = json.load(open(sys.argv[1]))
    v = eval(sys.argv[2], {"j": j})
    print("null" if v is None else v)
except Exception:
    print("?")
PY
}

# token <base> <user> <password> <body-file>: the access token, empty when the sign-in is refused.
token() {
  local code
  code=$(http "$4" -X POST -H 'Content-Type: application/json' -d "{\"user\":\"$2\",\"password\":\"$3\"}" "$1/login")
  if [ "$code" = 200 ]; then json "$4" 'j["access_token"]'; fi
}

# wait_status <base> <user> <password> <seconds>: succeeds once the status call answers 200 with Basic within that time.
wait_status() {
  local t0=$SECONDS code
  while :; do
    code=$(http "$scratch/ws.json" -u "$2:$3" "$1/v1/status")
    if [ "$code" = 200 ]; then return 0; fi
    if [ $((SECONDS - t0)) -ge "$4" ]; then return 1; fi
    sleep 1
  done
}

# iris_script <dir> <namespace>: runs the lines on stdin in an IRIS session in that namespace inside that tree's container; prints the RES lines.
iris_script() {
  bash "$stack" session --dir "$1" "$2" | grep '^RES '
}

# session_lines <dir> <namespace>: runs the lines on stdin in an IRIS session of that stack folder in that namespace, then Halt, and
# prints the RES lines with no carriage return.
session_lines() { { cat; echo Halt; } | iris_script "$1" "$2" | tr -d '\r'; }

# weather_probe <dir>: one session of that stack folder in SC prints, on one line, "<$Data of the recorded weather source>|<the
# recorded source>|<Config.WeatherSource()>|<feed events>|<feed events whose outcome is not good>" (the last two are "error" when the table
# cannot be read, so a probe that fails is never read as no feed event).
weather_probe() {
  session_lines "$1" SC <<'EOS' | sed -n 's/^RES weather //p' | head -n 1
Set n="error",bad="error"
Try { Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n, SUM(CASE WHEN outcome <> 'good' THEN 1 ELSE 0 END) AS bad FROM SC_Data.OcuFeedEvent") If r.%SQLCODE'<0,r.%Next() { Set n=+r.n,bad=+r.bad } } Catch { }
Write !,"RES weather ",$Data(^OcuDocket.Config("weatherSource")),"|",$Get(^OcuDocket.Config("weatherSource")),"|",##class(OcuDocket.Core.Config).WeatherSource(),"|",n,"|",bad
EOS
}

# accounts_lines <dir> [<reference>]: what the instance of that stack folder holds about its accounts, in %SYS: one line for each
# account, "RES acct <name>|<password changed minus the service account's creation>|<password changed minus the reference, or,
# with none given, minus the service account's password change>|<roles>|<enabled>|<change password>|<full name>"
# (the times and the reference as day*100000+seconds, UTC), and "RES system <wrong-password limit>|<password rule>". A repeat
# install keeps the service account's password, so a check of a repeat gives the instance's time before it as the reference.
accounts_lines() {
  { printf 'Set ref="%s"\n' "${2:-}"; cat <<'EOF'
Set rs=##class(%ResultSet).%New("Security.Users:List") Do rs.Execute("*")
Set n=0 While rs.Next() { Set n=n+1,names(n)=rs.Get("Name") } Do rs.Close() Kill rs
Set svcPc="",svcCr=""
If ##class(Security.Users).Exists("ocudocket_service",.u) { Set svcPc=$Piece(u.PasswordChangedDateTime,",")*100000+$Piece(u.PasswordChangedDateTime,",",2),svcCr=$Piece(u.CreateDateTime,",")*100000+$Piece(u.CreateDateTime,",",2) }
If ref'="" Set svcPc=ref
For i=1:1:n { Set name=names(i) Kill u,p Do ##class(Security.Users).Exists(name,.u) Do ##class(Security.Users).Get(name,.p) Set pc=$Piece(u.PasswordChangedDateTime,",")*100000+$Piece(u.PasswordChangedDateTime,",",2) Write !,"RES acct ",name,"|",$Select(svcCr="":"?",1:pc-svcCr),"|",$Select(svcPc="":"?",1:pc-svcPc),"|",$Get(p("Roles")),"|",$Get(p("Enabled")),"|",$Get(p("ChangePassword")),"|",$Get(p("FullName")) }
Do ##class(Security.System).Get(,.s) Write !,"RES system ",s("InvalidLoginLimit"),"|",s("PasswordValidationRoutine")
Halt
EOF
  } | iris_script "$1" %SYS | tr -d '\r'
}

# accounts_check <local|demo> <accounts_lines output file>: succeeds when the accounts and settings are what the install leaves, else prints
# what differs. local: the image's nine accounts, sam and ocudocket_service only (and ocudocket_bi, which an install with Superset
# adds and one without it leaves out), every account but those with a password changed before the service account was made, no
# password rule, the wrong-password limit 5. demo: the image's nine accounts,
# demo and ocudocket_service only (no sam), every account apart from CSPSystem, demo, ocudocket_service, _Ensemble and irisowner with a
# password changed after the reference of accounts_lines (the service account's password change, or the time given), CSPSystem with
# none (the web gateway's account keeps its own), _Ensemble and irisowner not judged (the platform keeps their stored password,
# ruling U-31), demo with the full name Demo visitor and exactly the role OcuDocket_User, no forced password change and enabled, the
# wrong-password limit 0 and the rule on.
accounts_check() {
  python3 -I - "$1" "$2" <<'PY'
import sys
mode, path = sys.argv[1:3]
image = ["Admin", "CSPSystem", "IAM", "SuperUser", "UnknownUser", "_Ensemble", "_PUBLIC", "_SYSTEM", "irisowner"]
rows, system = {}, None
for line in open(path, errors="replace"):
    line = line.rstrip("\n")
    if line.startswith("RES acct "):
        fields = line[9:].split("|")
        rows[fields[0]] = fields[1:]
    elif line.startswith("RES system "):
        system = line[11:].split("|")
bad = []
def number(text):
    try:
        return float(text)
    except ValueError:
        return None
extra = ["sam", "ocudocket_service"] if mode == "local" else ["demo", "ocudocket_service"]
rows.pop("ocdcontrol", None)
optional = ["ocudocket_bi"] if mode == "local" else []
if set(rows) - set(optional) != set(image + extra):
    bad.append("the accounts are %s, not %s" % (sorted(rows), sorted(image + extra)))
if system is None:
    bad.append("the security settings were not read")
elif mode == "local":
    if system != ["5", ""]:
        bad.append("the wrong-password limit and the rule read %s, not 5 and none" % system)
    for name, fields in rows.items():
        if name in ("sam", "ocudocket_service") + tuple(optional):
            continue
        value = number(fields[0])
        if value is None or value >= 0:
            bad.append("%s has a password changed at or after the service account's creation" % name)
else:
    if system != ["0", "Check^OcuDocket.PasswordRule"]:
        bad.append("the wrong-password limit and the rule read %s, not 0 and the rule" % system)
    gateway = rows.get("CSPSystem")
    if gateway is not None:
        value = number(gateway[1])
        if value is None or value > 0:
            bad.append("CSPSystem has a password changed during this install")
    for name, fields in rows.items():
        if name in ("CSPSystem", "demo", "ocudocket_service", "_Ensemble", "irisowner"):
            continue
        value = number(fields[1])
        if value is None or value <= 0:
            bad.append("%s has no password changed during this install" % name)
    demo = rows.get("demo")
    if demo is not None and demo[2:6] != ["OcuDocket_User", "1", "0", "Demo visitor"]:
        bad.append("demo reads roles/enabled/forced change/full name %s" % demo[2:6])
    if "sam" in rows:
        bad.append("an account sam exists")
print("; ".join(bad))
sys.exit(1 if bad else 0)
PY
}

# write_press_probes <tree>: writes into that copy of the tree, at run time and never committed, the test-only press command ZzApplied
# and the test area zz-press whose POST routes press a command through the press helper and answer from the press record, and whose
# GET routes say what the API's process can reach. The --changes and --demo runs both call it.
write_press_probes() {
  mkdir -p "$1/src/OcuDocket/Test/Flow" "$1/src/OcuDocket/Test/Api"
  cat > "$1/src/OcuDocket/Test/Flow/ZzApplied.cls" <<'EOF'
/// A probe of the changes tier, written at run time: a press that is applied and changes what a reader sees. It is refused when
/// its press record cannot be opened by its PressId.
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
  cat > "$1/src/OcuDocket/Test/Api/ZzPress.cls" <<'EOF'
/// A probe of the changes tier, written at run time: an area whose POST routes press a command through the press helper and
/// answer from the press record, and whose GET routes say what the API's process can reach: the service credential and the
/// security tables.
Class OcuDocket.Test.Api.ZzPress Extends OcuDocket.Api.Area
{

Parameter Prefix = "zz-press";

Parameter Step = "0";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/applied" Method="POST" Call="Applied"/>
  <Route Url="/refused" Method="POST" Call="Refused"/>
  <Route Url="/failed" Method="POST" Call="Failed"/>
  <Route Url="/action" Method="POST" Call="Action"/>
  <Route Url="/action-refused" Method="POST" Call="ActionRefused"/>
  <Route Url="/credential" Method="GET" Call="Credential"/>
  <Route Url="/security" Method="GET" Call="Security"/>
</Routes>
}

ClassMethod Applied() As %Status
{
    Quit ..Press("OcuDocket.Test.Flow.ZzApplied", 0)
}

ClassMethod Refused() As %Status
{
    Quit ..Press("OcuDocket.Test.Flow.ZzRefused", 0)
}

ClassMethod Failed() As %Status
{
    Quit ..Press("OcuDocket.Test.Flow.ZzFailed", 0)
}

ClassMethod Action() As %Status
{
    Quit ..Press("OcuDocket.Test.Flow.ZzAction", 0)
}

ClassMethod ActionRefused() As %Status
{
    Quit ..Press("OcuDocket.Test.Flow.ZzAction", 1)
}

/// Presses the command and answers from the press record.
ClassMethod Press(class As %String, refuse As %Boolean) As %Status
{
    Set command = $ClassMethod(class, "%New")
    If refuse Set command.Refuse = 1
    Set sc = ##class(OcuDocket.Flow.Press).Run(command, {"uid":"zz-1","amountShown":"5"}, "Zz stated effect", .press)
    If $$$ISERR(sc) Throw ##class(OcuDocket.Api.CodedError).%New(##class(OcuDocket.Api.CodedError).CodeOf(sc))
    Set data = {}
    Do data.%Set("who", press.Who, "string")
    Do data.%Set("channel", press.Channel, "string")
    Do data.%Set("command", press.Command, "string")
    Do data.%Set("restsOn", press.RestsOn, "string")
    Do data.%Set("statedEffect", press.StatedEffect, "string")
    Do data.%Set("outcome", press.Outcome, "string")
    Quit ..Reply(data)
}

/// Whether the service credential can be read from the API's process. It never says what the credential holds.
ClassMethod Credential() As %Status
{
    Set sc = ##class(OcuDocket.Product.Client).Credentials(.user, .password)
    Quit ..Reply({"ok":($$$ISOK(sc))})
}

/// Whether the API's process can read the security tables.
ClassMethod Security() As %Status
{
    Set original = $Namespace, ok = 0
    Try {
        Set $Namespace = "%SYS"
        Set ok = ##class(Security.Users).Exists("sam")
    } Catch {
        Set ok = 0
    }
    Set $Namespace = original
    Quit ..Reply({"ok":(+ok)})
}

}
EOF
}


# stack_field <ci/stack.sh output> <name>: the value of the output's first <name>= line.
stack_field() { printf '%s\n' "$1" | sed -n "s/^$2=//p" | head -n 1; }

# The bare stack of the IPM path (ci/stack.sh up --bare): the --ipm cases and the rehearsal start it, copy into it, type the README's
# objectscript blocks into it and remove it. They use tree, stack, scratch, case_name and the globals sname, sproject, sdir, sport and surl.
# bare_cp <dir> <host folder> <container folder>: copies the host folder's files into that folder of the bare stack's container
# (made readable first: the folder keeps its mode, and the instance's user must read it).
bare_cp() {
  chmod -R a+rX "$2"
  (cd "$1" && COMPOSE_FILE=ci/bare-compose.yml COMPOSE_PROJECT_NAME=$(basename "$1") COMPOSE_ENV_FILES="$1/.env" docker compose cp "$2/." "iris:$3" </dev/null >/dev/null 2>&1)
}

# ipm_up <case>: starts the case's bare stack; sets sname, sproject, sdir, sport and surl, or fails the case.
ipm_up() {
  local out rc
  sname=ipm-$1
  out=$(bash "$stack" up --bare --name "$sname" --from "$tree" 2>&1)
  rc=$?
  sproject=$(stack_field "$out" project)
  sdir=$(stack_field "$out" dir)
  sport=$(stack_field "$out" port)
  surl=$(stack_field "$out" url)
  if [ "$rc" -eq 0 ] && [ -n "$sproject" ] && [ -d "$sdir" ] && [ -f "$sdir/.bare" ] && [ "$surl" = "http://127.0.0.1:$sport/ocudocket/api" ]; then
    pass "$1: bare stack $sproject is up on port $sport"
    return 0
  fi
  fail "$1: ci/stack.sh up --bare exited $rc: $(printf '%s\n' "$out" | tail -n 5)"
  bash "$stack" down --name "$sname" >/dev/null 2>&1
  sname=""
  return 1
}

# ipm_down <case>: removes the case's stack and checks that nothing of it is left.
ipm_down() {
  local left
  bash "$stack" down --name "$sname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v p="$sproject" '$1 == p' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "$1: the stack is removed"; else fail "$1: the stack $sproject is still there ($left projects)"; fi
  sname=""
}

# run_os_block <name> <namespace> <out-file>: the README's objectscript block of that name, typed into an IRIS session of the
# bare stack in that namespace, then Halt. The session's output is the file.
run_os_block() {
  local text
  text=$(block "$tree/README.md" "$1" objectscript) || { echo "install-tier: no objectscript ci-run block named $1 in the README" >&2; return 1; }
  [ -n "$text" ] || return 1
  printf '%s\nHalt\n' "$text" | bash "$stack" session --dir "$sdir" "$2" | tr -d '\r' > "$3"
}

# outcome_line: one line, RES outcome <the step after the install's outcome for the install that ended last>|<IsReady()>.
outcome_line() {
  printf 'Write !,"RES outcome ",##class(OcuDocket.Core.Config).AfterInstallOutcome(),"|",##class(OcuDocket.Core.SavedCopy).IsReady()\nHalt\n' | bash "$stack" session --dir "$sdir" SC | tr -d '\r' | grep '^RES outcome '
}

# ipm_blocks <out-file>: both README blocks, the package manager first; the second block's output is the file.
ipm_blocks() {
  run_os_block ipm-manager %SYS "$scratch/ipm-manager.out" || return 1
  grep -q 'Activate SUCCESS' "$scratch/ipm-manager.out" || { fail "$case_name: the package manager did not load: $(tail -n 5 "$scratch/ipm-manager.out")"; return 1; }
  run_os_block ipm-package SC "$1"
}

# host_cache_load: fills the host cache with the tree's dataset (ci/dataset.py fetch: a cached file whose bytes match is reused,
# the others are fetched from the pinned commit) and prints the cache's load/ folder, the files the product's loader reads. Test
# fixtures come from it; an install on a stack never does (it fetches for real).
host_cache_load() {
  local out folder
  out=$(python3 -I "$dataset_py" fetch "$tree/data" 2>&1) || { echo "install-tier: the dataset fetch failed: $(printf '%s\n' "$out" | grep '^FAIL' | head -n 2)" >&2; return 1; }
  folder=$(printf '%s\n' "$out" | sed -n 's/^PASS supplied: .* in \(.*\) ([0-9]* fetched, [0-9]* reused)$/\1/p' | head -n 1)/load
  [ -f "$folder/bom.csv" ] || { echo "install-tier: the host cache has no load/ folder: $out" >&2; return 1; }
  printf '%s\n' "$folder"
}

# in_tree <dir> <command...>: runs the command inside that tree's container (as the instance's user).
in_tree() {
  local d=$1
  shift
  (cd "$d" && docker compose exec -T iris "$@" </dev/null 2>/dev/null)
}

# in_tree_root <dir> <command...>: the same, as root. Only the tier's own throwaway stacks, to plant an obstacle.
in_tree_root() {
  local d=$1
  shift
  (cd "$d" && docker compose exec -T -u root iris "$@" </dev/null 2>/dev/null)
}

# wait_healthy <dir> <seconds> [not]: succeeds once the iris service of that tree is running and healthy within that time; with
# not, once it is running and not healthy.
wait_healthy() {
  local t=$SECONDS line
  while :; do
    line=$(cd "$1" && docker compose ps --all --format '{{.State}} {{.Health}}' iris 2>/dev/null </dev/null)
    case ${3:-}:$line in
      ":running healthy") return 0 ;;
      "not:running healthy") ;;
      not:running*) return 0 ;;
    esac
    if [ $((SECONDS - t)) -ge "$2" ]; then return 1; fi
    sleep 1
  done
}

# plus1 <number>: the number plus 1, or "no-number" when it is not a whole number: json never prints that, so a failed earlier
# read fails the check that uses it, and never the whole run.
plus1() {
  case ${1:-} in
    '' | *[!0-9]*) printf 'no-number' ;;
    *) printf '%s' "$(($1 + 1))" ;;
  esac
}

# seconds_since <ISO 8601 UTC>: whole seconds from that instant to now, "?" when it cannot be read.
seconds_since() {
  python3 - "$1" <<'PY' 2>/dev/null || echo "?"
import calendar, sys, time
print(int(time.time() - calendar.timegm(time.strptime(sys.argv[1], "%Y-%m-%dT%H:%M:%SZ"))))
PY
}

# screen_type <file name>: the Content-Type ScreenFiles answers for that name; screen_cache <file name>: its Cache-Control.
screen_type() {
  local ext
  case $1 in *.*) ext=$(printf '%s' "${1##*.}" | tr 'A-Z' 'a-z') ;; *) ext="" ;; esac
  case $ext in
    html) echo 'text/html; charset=utf-8' ;;
    js | mjs) echo 'text/javascript; charset=utf-8' ;;
    css) echo 'text/css; charset=utf-8' ;;
    json | map) echo 'application/json' ;;
    txt) echo 'text/plain; charset=utf-8' ;;
    svg) echo 'image/svg+xml' ;;
    png) echo 'image/png' ;;
    jpg | jpeg) echo 'image/jpeg' ;;
    ico) echo 'image/x-icon' ;;
    woff2) echo 'font/woff2' ;;
    woff) echo 'font/woff' ;;
    ttf) echo 'font/ttf' ;;
    otf) echo 'font/otf' ;;
    *) echo 'application/octet-stream' ;;
  esac
}
screen_cache() {
  if printf '%s' "$1" | grep -Eq -- '-[A-Z0-9]{8}\.[A-Za-z0-9]+$'; then echo 'public, max-age=31536000, immutable'; else echo 'no-cache'; fi
}

# screen_get <url> <body-file> <header-file> [curl args...]: the status of the request; the header names in the header file as sent.
screen_get() {
  local url=$1 body=$2 headers=$3
  shift 3
  : > "$body"
  : > "$headers"
  http "$body" -D "$headers" "$@" "$url"
}

# screen_header <header-file> <name>: the value of the last header of that name (case does not matter), without the line end.
screen_header() {
  awk -v want="$(printf '%s' "$2" | tr 'A-Z' 'a-z')" 'BEGIN { FS = ": " } { line = $0; sub(/\r$/, "", line); name = tolower(substr(line, 1, index(line, ":") - 1)); if (name == want) { value = substr(line, index(line, ":") + 2) } } END { print value }' "$1"
}

# The content security policy every answer of the screen carries (DW-32), and the check of the three security headers.
SCREEN_CSP="default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self'; font-src 'self'; connect-src 'self'; base-uri 'self'; form-action 'none'; frame-ancestors 'none'"

# screen_security_ok <header-file>: succeeds when the answer carries the policy, X-Frame-Options: DENY and Referrer-Policy: no-referrer.
screen_security_ok() {
  [ "$(screen_header "$1" content-security-policy)" = "$SCREEN_CSP" ] && [ "$(screen_header "$1" x-frame-options)" = DENY ] && [ "$(screen_header "$1" referrer-policy)" = no-referrer ]
}

# screen_missing_check <label> <url> [curl options]: the url answers 404 with an empty body, no-store, nosniff and the three security headers.
screen_missing_check() {
  local label=$1 url=$2 code
  shift 2
  code=$(screen_get "$url" "$scratch/sm.body" "$scratch/sm.head" "$@")
  if [ "$code" = 404 ] && [ ! -s "$scratch/sm.body" ] && [ "$(screen_header "$scratch/sm.head" cache-control)" = no-store ] \
    && [ "$(screen_header "$scratch/sm.head" x-content-type-options)" = nosniff ] && screen_security_ok "$scratch/sm.head"; then
    pass "$label: 404, an empty body, no-store, nosniff, the three security headers"
  else
    fail "$label: status $code, $(wc -c < "$scratch/sm.body" | tr -d ' ') body bytes, cache '$(screen_header "$scratch/sm.head" cache-control)', nosniff '$(screen_header "$scratch/sm.head" x-content-type-options)', security headers $(screen_security_ok "$scratch/sm.head" && echo ok || echo WRONG)"
  fi
}

# screen_file_check <label> <url> <expected file> <name>: the url answers 200 with exactly the file's bytes, its type, its cache header and nosniff.
screen_file_check() {
  local label=$1 url=$2 file=$3 name=$4 code ctype cache sniff
  code=$(screen_get "$url" "$scratch/sf.body" "$scratch/sf.head")
  ctype=$(screen_header "$scratch/sf.head" content-type)
  cache=$(screen_header "$scratch/sf.head" cache-control)
  sniff=$(screen_header "$scratch/sf.head" x-content-type-options)
  if [ "$code" = 200 ] && cmp -s "$scratch/sf.body" "$file" && [ "$ctype" = "$(screen_type "$name")" ] && [ "$cache" = "$(screen_cache "$name")" ] && [ "$sniff" = nosniff ] && screen_security_ok "$scratch/sf.head"; then
    pass "$label: 200, the file's bytes, $ctype, $cache, nosniff, the three security headers"
  else
    fail "$label: security headers $(screen_security_ok "$scratch/sf.head" && echo ok || echo WRONG), status $code, bytes $(cmp -s "$scratch/sf.body" "$file" && echo equal || echo DIFFER), type '$ctype' (want '$(screen_type "$name")'), cache '$cache' (want '$(screen_cache "$name")'), nosniff '$sniff'"
  fi
}

# signin_json_check <label> <url>: the url answers 200 with exactly {"demo":false}, as application/json, no-cache, with the three
# security headers. A FAIL line gives the body's size, not the body (on the online demo the file holds an account).
signin_json_check() {
  local label=$1 url=$2 code ctype cache form
  code=$(screen_get "$url" "$scratch/sj.body" "$scratch/sj.head")
  ctype=$(screen_header "$scratch/sj.head" content-type)
  cache=$(screen_header "$scratch/sj.head" cache-control)
  if [ "$(cat "$scratch/sj.body")" = '{"demo":false}' ]; then form=1; else form=0; fi
  if [ "$code" = 200 ] && [ "$form" -eq 1 ] && [ "$ctype" = 'application/json' ] && [ "$cache" = no-cache ] && screen_security_ok "$scratch/sj.head"; then
    pass "$label: 200, {\"demo\":false}, application/json, no-cache, the three security headers"
  else
    fail "$label: status $code, body of $(wc -c < "$scratch/sj.body" | tr -d ' ') bytes ($([ "$form" -eq 1 ] && echo 'the local form' || echo 'not the local form')), type '$ctype', cache '$cache', security headers $(screen_security_ok "$scratch/sj.head" && echo ok || echo WRONG)"
  fi
}

# screen_index_check <label> <screen url> <tree>: the url answers the tree's web/dist/index.html byte for byte.
screen_index_check() {
  local code
  code=$(screen_get "$2" "$scratch/si.body" "$scratch/si.head")
  if [ "$code" = 200 ] && cmp -s "$scratch/si.body" "$3/web/dist/index.html"; then
    pass "$1: $2 answers the tree's index.html, byte for byte"
  else
    fail "$1: $2 answers $code, bytes $(cmp -s "$scratch/si.body" "$3/web/dist/index.html" && echo equal || echo DIFFER)"
  fi
}

# ---------------------------------------------------------------------------------------------------------------------
# The dataset: the tree's manifest decides what every check expects.
user=sam
pw=ocudocket

# manifest_rows <tree>: one line table|file|rows per manifest entry, in manifest order.
manifest_rows() {
  python3 -I - "$1/data/supplied/manifest.json" <<'PY'
import json, sys
for entry in json.load(open(sys.argv[1]))["files"]:
    print("%s|%s|%d" % (entry["table"], entry["file"], entry["rows"]))
PY
}

# table_state <dir>: one line "RES state <table> <count> <MAX(%ID)>" per manifest table, from the instance of that stack folder.
table_state() {
  {
    manifest_rows "$tree" | while IFS='|' read -r t f n; do
      printf 'Set r=##class(%%SQL.Statement).%%ExecDirect(,"SELECT COUNT(*) n, MAX(%%ID) m FROM %s") Do r.%%Next() Write !,"RES state %s ",r.n," ",r.m\n' "$t" "$t"
    done
    echo Halt
  } | bash "$stack" session --dir "$1" SC | tr -d '\r' | grep '^RES state '
}

# state_check <mode>: reads table_state lines on stdin and succeeds when they are the state the mode names:
#   full        every table at the manifest's count
#   main-only   every main table at its count, the bill of materials empty
#   short       the first main table one row short of its count, the other main tables at theirs, the bill of materials empty
#   empty       every table empty
state_check() {
  python3 -I -c '
import json, sys
entries = json.load(open(sys.argv[1] + "/data/supplied/manifest.json"))["files"]
mode = sys.argv[2]
state = {}
for line in sys.stdin:
    parts = line.split()
    if len(parts) >= 4 and parts[1] == "state":
        state[parts[2]] = int(parts[3])
main = [e for e in entries if e["loader"] == "LoadData"]
bom = [e for e in entries if e["loader"] == "LoadBOM"]
if len(state) != len(entries):
    sys.exit(1)
if mode == "full":
    ok = all(state[e["table"]] == e["rows"] for e in entries)
elif mode == "main-only":
    ok = all(state[e["table"]] == e["rows"] for e in main) and all(state[e["table"]] == 0 for e in bom)
elif mode == "short":
    ok = state[main[0]["table"]] == main[0]["rows"] - 1 and all(state[e["table"]] == e["rows"] for e in main[1:]) and all(state[e["table"]] == 0 for e in bom)
elif mode == "empty":
    ok = all(state[e["table"]] == 0 for e in entries)
else:
    ok = False
sys.exit(0 if ok else 1)
' "$tree" "$1"
}

# checks_ok <mode> <count> <file>: succeeds when the file holds exactly <count> dataset check lines and they are the first <count>
# manifest entries in order, each naming the entry's table, file and rows. mode prefixed: the lines start with CHECK SC_Data. (the
# terminal's); mode plain: the lines start with the table (install.sh's, without the prefix). The lines of the reference figures
# (CHECK <owner>/<name> ...) are not counted.
checks_ok() {
  python3 -I - "$tree/data/supplied/manifest.json" "$1" "$2" "$3" <<'PY'
import json, re, sys
manifest, mode, count, path = sys.argv[1:5]
entries = json.load(open(manifest))["files"]
pattern = re.compile(r"^CHECK SC_Data\." if mode == "prefixed" else r"^SC_Data\.")
lines = [line.rstrip("\r\n") for line in open(path, errors="replace") if pattern.match(line)]
ok = len(lines) == int(count) and all(e["table"] in l and e["file"] in l and str(e["rows"]) in l for e, l in zip(entries, lines))
sys.exit(0 if ok else 1)
PY
}

# final_check <label> <url> <dir>: the end of a run that installed the package. A token sign-in as the account, the status call
# (200, `status` among the features), and the 17 tables at the tree's manifest counts, read from the instance of <dir>.
final_check() {
  local label=$1 url=$2 d=$3 tok code
  tok=$(token "$url" "$user" "$pw" "$scratch/fc-login.json")
  if [ -n "$tok" ] && [ "$tok" != "?" ]; then pass "$label: $user signs in with the platform's token"; else fail "$label: the token sign-in of $user was refused"; fi
  code=$(http "$scratch/fc-status.json" -H "Authorization: Bearer $tok" "$url/v1/status")
  if [ "$code" = 200 ] && [ "$(json "$scratch/fc-status.json" "'status' in j['data']['features']")" = True ]; then
    pass "$label: the status call answers 200 with status among the features"
  else
    fail "$label: the status call answers $code: $(head -c 200 "$scratch/fc-status.json")"
  fi
  if table_state "$d" | state_check full; then
    pass "$label: the 17 tables hold the manifest's counts"
  else
    fail "$label: the tables do not hold the manifest's counts: $(table_state "$d" | awk '{printf "%s=%s ", $3, $4}')"
  fi
}

# remains <out-file> [dir]: what of OcuDocket is on the instance of that stack folder (default: the bare stack's, sdir); each line
# is RES <what> <0|1|count>.
remains() {
  cat > "$scratch/remains.cos" <<'EOF'
Write !,"RES module ",$IsObject(##class(%IPM.Storage.Module).NameOpen("ocudocket"))
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM %Dictionary.ClassDefinition WHERE Name %STARTSWITH 'OcuDocket.'") Do r.%Next() Set n=r.n
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM %Dictionary.CompiledClass WHERE Name %STARTSWITH 'OcuDocket.'") Do r.%Next() Write !,"RES classes ",n+r.n
Write !,"RES config ",$Data(^OcuDocket.Config)
Write !,"RES folder ",##class(%File).DirectoryExists($SYSTEM.Util.ManagerDirectory()_"ocudocket")
Write !,"RES python ",##class(%File).DirectoryExists($SYSTEM.Util.ManagerDirectory()_"python/ocudocket")+##class(%File).DirectoryExists($SYSTEM.Util.ManagerDirectory()_"python/ocudocket_io")+##class(%File).DirectoryExists($SYSTEM.Util.ManagerDirectory()_"python/ocudocket_tools")
Write !,"RES credential ",##class(Ens.Config.Credentials).%ExistsId("OcuDocket Service")
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM %Dictionary.ClassDefinition WHERE Name %STARTSWITH 'SC.Data.Ocu'") Do r.%Next() Set n=r.n
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM %Dictionary.CompiledClass WHERE Name %STARTSWITH 'SC.Data.Ocu'") Do r.%Next() Write !,"RES custom ",n+r.n
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM Ens_Config.Item WHERE Name %STARTSWITH 'OcuDocket '") Do r.%Next() Write !,"RES items ",r.n
Set j=##class(%ResultSet).%New("Ens.Util.Statistics:EnumerateJobStatus") Do j.Execute("OcuDocket Changes") Set n=0 While j.Next() { Set n=n+1 } Write !,"RES jobs ",n
Set j=##class(%ResultSet).%New("Ens.Util.Statistics:EnumerateJobStatus") Do j.Execute("OcuDocket Kpi Reader") Set n=0 While j.Next() { Set n=n+1 } Write !,"RES kpijobs ",n
Zn "%SYS"
Write !,"RES service ",##class(Security.Users).Exists("ocudocket_service")
Write !,"RES application ",##class(Security.Applications).Exists("/ocudocket/api")+##class(Security.Applications).Exists("/ocudocket")
Write !,"RES account ",##class(Security.Users).Exists("sam")
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM Security.Roles WHERE Name %STARTSWITH 'OcuDocket_'") Do r.%Next() Write !,"RES roles ",r.n
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM Security.Resources WHERE Name %STARTSWITH 'OcuDocket_'") Do r.%Next() Write !,"RES resources ",r.n
Halt
EOF
  bash "$stack" session --dir "${2:-${sdir:-}}" SC < "$scratch/remains.cos" | tr -d '\r' | grep '^RES ' > "$1"
}

# step1_state <out-file> [dir]: what of step 1 is on the instance of that stack folder (default: the bare stack's, sdir), in one
# session. Each line is RES object <name> ok|missing|error-<code>|<Mismatch text> (the product's definition read through
# DataModel.Definition and compared with the declaration by StepOneShapesTest.Mismatch, both of which ship in the package) for
# OcuHumidityReading, OcuHumidPeriod and OcuFeedEvent, then RES definition <name> <the definition's JSON> for each object that
# is there, RES setting <key> <value or none> for minimum-days, humidity-threshold, shortest-humid-period and storm-look-ahead
# (SQL), RES settings <count of records> and RES step1classes <how many of SC.Data.OcuHumidityReading, OcuHumidPeriod and
# OcuFeedEvent are compiled>.
step1_state() {
  cat > "$scratch/step1-state.cos" <<'EOF'
For n="OcuHumidityReading","OcuHumidPeriod","OcuFeedEvent" { Set sc=##class(OcuDocket.Product.DataModel).Definition(n,.d) If '$SYSTEM.Status.IsOK(sc) { Write !,"RES object ",n," ",$Select(##class(OcuDocket.Api.CodedError).CodeOf(sc)="not-found":"missing",1:"error-"_##class(OcuDocket.Api.CodedError).CodeOf(sc)) } Else { Set m=##class(OcuDocket.Test.Ops.StepOneShapesTest).Mismatch("OcuDocket.Ops."_n_"Object",d) Write !,"RES object ",n," ",$Select(m="":"ok",1:m) Write !,"RES definition ",n," ",d.%ToJSON() } }
For k="minimum-days","humidity-threshold","shortest-humid-period","storm-look-ahead" { Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT settingValue v FROM SC_Data.OcuSetting WHERE uid = ?",k) Set v="none" If r.%Next() { Set v=r.v } Write !,"RES setting ",k," ",v }
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM SC_Data.OcuSetting") Do r.%Next() Write !,"RES settings ",r.n
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM %Dictionary.CompiledClass WHERE Name IN ('SC.Data.OcuHumidityReading','SC.Data.OcuHumidPeriod','SC.Data.OcuFeedEvent')") Do r.%Next() Write !,"RES step1classes ",r.n
Halt
EOF
  bash "$stack" session --dir "${2:-${sdir:-}}" SC < "$scratch/step1-state.cos" | tr -d '\r' | grep '^RES ' > "$1"
}

# nothing_remains <label> [allowed [dir]]: succeeds when no module, class, global, folder, Python package, credential, custom object,
# configuration item named OcuDocket *, OcuDocket Changes job, OcuDocket Kpi Reader job, service account, application (/ocudocket/api or /ocudocket), account,
# role or resource of OcuDocket is on the instance. allowed names the RES values (service=1, custom=2, ...; separated by spaces, each a name with the exact count or a bare name for any count) that may
# be left (the recorded limit U-10 of a refusal after the declarations ran); it then prints <label>_residue= with the allowed values
# that are left, and anything else left is a FAIL.
nothing_remains() {
  local label=$1 allowed=${2:-} extra residue key
  remains "$scratch/remains.out" "${3:-${sdir:-}}"
  extra=$(awk -v allowed=" $allowed " '$1 == "RES" && $3 != 0 && index(allowed, " " $2 "=" $3 " ") == 0 && index(allowed, " " $2 " ") == 0' "$scratch/remains.out" | tr '\n' ' ')
  residue=$(awk -v allowed=" $allowed " '$1 == "RES" && $3 != 0 && (index(allowed, " " $2 "=" $3 " ") > 0 || index(allowed, " " $2 " ") > 0) { printf "%s%s=%s", sep, $2, $3; sep = "," }' "$scratch/remains.out")
  if [ "$(wc -l < "$scratch/remains.out" | tr -d ' ')" = 15 ] && [ -z "$extra" ]; then
    if [ -z "$allowed" ]; then
      pass "$label: nothing of OcuDocket remains (module, classes, global, copied folder, Python packages, credential, custom objects, configuration items, change jobs, KPI reader jobs, service account, applications, account, roles, resources)"
    else
      key=$(printf '%s' "$label" | tr -c 'A-Za-z0-9\n' '_')
      pass "$label: nothing of OcuDocket remains but what the recorded limit allows ($allowed): ${residue:-none}"
      echo "${key}_residue=${residue:-none}"
    fi
  else
    fail "$label: OcuDocket left something behind: $(tr '\n' ' ' < "$scratch/remains.out")"
  fi
}

# write_figures_probe <tree copy> <match|differs>: writes the test-only plug-in zz-figures (step 0) into a copy of the tree, with its
# expected file for the dataset and as-of date of the copy's manifest: carrier-rows (the manifest's rows of SC_Data.Carrier),
# minimum-days ("21", or "22" for differs, which the install does not work out) and as-of (the snapshot date), in that order. It also
# writes the files that must stay unread: a plug-in at the step back-test with a wrong-valued file, a wrong-valued file for an
# owner that is no plug-in, and a wrong-valued file of zz-figures for another as-of date. Nothing of it is committed.
write_figures_probe() {
  local dir=$1 mode=$2 snap rows minimum other
  read -r snap rows <<EOF
$(probe_values "$dir")
EOF
  minimum=21
  [ "$mode" = differs ] && minimum=22
  other=2026-12-14
  [ "$snap" = "$other" ] && other=2026-12-15
  mkdir -p "$dir/python/ocudocket/kinds" "$dir/expected/supplied/$snap" "$dir/expected/supplied/$other"
  cat > "$dir/python/ocudocket/kinds/zz_figures.py" <<'EOF'
"""A test-only plug-in of the install tier, written at run time: it works out three figures."""
STEP = "0"
KIND = "zz-figures"


def detect(tables, context, readings):
    return []


def figures(tables, context):
    return {
        "carrier-rows": len(tables["SC_Data.Carrier"]),
        "minimum-days": context["settings"]["minimum-days"],
        "as-of": context["asOf"],
    }
EOF
  cat > "$dir/python/ocudocket/kinds/zz_later.py" <<'EOF'
"""A test-only plug-in of the install tier, written at run time, at a step that is off: its expected file must stay unread."""
STEP = "back-test"
KIND = "zz-later"


def detect(tables, context, readings):
    return []


def figures(tables, context):
    return {"carrier-rows": 0}
EOF
  printf '{"figures": {"carrier-rows": %s, "minimum-days": "%s", "as-of": "%s"}}\n' "$rows" "$minimum" "$snap" > "$dir/expected/supplied/$snap/zz-figures.json"
  printf '{"figures": {"carrier-rows": 1}}\n' > "$dir/expected/supplied/$snap/zz-later.json"
  printf '{"figures": {"carrier-rows": 1}}\n' > "$dir/expected/supplied/$snap/zz-nobody.json"
  printf '{"figures": {"carrier-rows": 1, "minimum-days": "99", "as-of": "x"}}\n' > "$dir/expected/supplied/$other/zz-figures.json"
}

# write_stop_probe <tree copy>: writes the test-only install-time command ZzStop (order 1) whose Run does not end applied.
write_stop_probe() {
  mkdir -p "$1/src/OcuDocket/Test/Flow"
  cat > "$1/src/OcuDocket/Test/Flow/ZzStop.cls" <<'EOF'
/// A probe of the stops tier, written at run time: an install-time command that does not end applied.
Class OcuDocket.Test.Flow.ZzStop Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Parameter InstallOrder = 1;

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Quit $$$ERROR($$$GeneralError, "The probe command ZzStop never ends applied.")
}

}
EOF
}

# installer_text [--figure] <Installer parameter> [name=value ...]: the text of a message parameter of the tree's Installer, Figures or
# AfterInstall class (whichever declares it) with its slots filled (it is read from the class source, so a change of the wording is
# followed). With --figure the parameter is a detail and the text is the figure stop: FigureMessage with that detail in it. A parameter
# that none of the classes has (a class file the tree does not hold counts as none) prints a line that no install output holds, and
# exits 1, so a check that greps for the text fails instead of matching an empty pattern.
installer_text() {
  python3 -I - "$tree/src/OcuDocket/Ops" "$@" <<'PY'
import os, re, sys
paths = ["%s/%s.cls" % (sys.argv[1], name) for name in ("Installer", "Figures", "AfterInstall")]
text = "".join(open(path, encoding="utf-8").read() for path in paths if os.path.isfile(path))
args = sys.argv[2:]
wrap = args[0] == "--figure"
if wrap:
    args = args[1:]


def parameter(name):
    found = re.search(r'^Parameter %s = "(.*)";$' % name, text, re.M)
    if found is None:
        print("installer_text: the Installer class has no parameter %s" % name)
        sys.exit(1)
    return found.group(1)


message = parameter(args[0])
for pair in args[1:]:
    name, _, value = pair.partition("=")
    message = message.replace("{%s}" % name, value)
print(parameter("FigureMessage").replace("{detail}", message) if wrap else message)
PY
}

# figure_lines <dataset> <snapshot> <rows> [prefix]: the three figure lines of a matching probe, in file order, as the terminal shows
# them (prefix CHECK ) or as install.sh shows them (no prefix).
figure_lines() {
  local file="expected/$1/$2/zz-figures.json" prefix=${4-CHECK }
  printf '%szz-figures/carrier-rows is %s, as %s says\n%szz-figures/minimum-days is 21, as %s says\n%szz-figures/as-of is %s, as %s says\n' "$prefix" "$3" "$file" "$prefix" "$file" "$prefix" "$2" "$file"
}

# probe_values <tree copy>: prints "<snapshot> <carrier rows>" of the copy's manifest.
probe_values() {
  python3 -I -c 'import json, sys; m = json.load(open(sys.argv[1])); print(m["snapshotDate"], [e["rows"] for e in m["files"] if e["table"] == "SC_Data.Carrier"][0])' "$1/data/supplied/manifest.json"
}
