#!/usr/bin/env bash
# The online demo's deploy, run on a workstation as its own user (never root, never sudo). It drives demo/deploy-host.sh on the host
# over ssh and holds no host logic of its own:
#
#   bash demo/deploy.sh --config <file> [--ref <commit> | --from <folder>] check|up|update|minutes|watch [<seconds>]
#
#   check    read-only: prints what the host offers (Engine and Compose versions, groups, umask, free space of the home folder,
#            the crontab's host-check lines, whether Docker starts at boot, the restart policy of every running container, the old
#            project's containers, and the host's state)
#   up       the deploy. In order: every name in DEMO_SITE and DEMO_ALIASES must resolve to an address of the host (else it stops
#            before any ssh call); the read-only preflight (Engine 26.0 or later, Compose 5 or later, the state: first, running or
#            unclear); the release tree (ci/release-tree.sh of --ref, of the working tree when neither option is given, or the
#            folder --from names, assembled already); the label and the package digest; rsync of the tree to the host; configure;
#            on a first deploy home, dataset, validate, install (build, seed, certificates, the old project stopped, ./install.sh,
#            and a rollback on a failure), postcheck, cron and label; on a re-run with the same package digest validate, update
#            (the proxy and the gateway are restarted), cron and label; then, once the proxy answers (up to 30 tries, a second apart), the exposure
#            check from outside. A re-run with
#            another package digest, and an unclear state, stop with one line and change nothing; the line for another package
#            names the update subcommand. A running host with no recorded label (an earlier deploy that ended before its label
#            step) stops the same way, with the command that writes the label on the host.
#   update   puts new code on a running demo, on a new volume (DW-114). It needs a running host and a package digest that differs
#            from the recorded one; otherwise it prints one line and exits 1, changing nothing (the same digest points to up). It
#            resolves, preflights and builds the tree like up, then: the package's deploy-host.sh is put at
#            $HOME/<dir>.update/<12 characters of its sha256>/deploy-host.sh, outside the deploy folder and kept after the update
#            (a copy that cannot be put there ends the update with one line, changing nothing); the release tree is copied to
#            <that folder>/tree/ and the configuration to a mode 600 file beside it, never into the deploy folder; and one host call,
#            update-start, launches the runner (deploy-host.sh update-run), detached from the session, with its output appended to
#            demo/log/update-run.log in the deploy folder. The runner does, in order: begin (update-begin: the host check's cron line goes off, it
#            waits at most DEMO_UPDATE_WAIT seconds (1200 when absent, set in the environment) for a host check that runs to end and
#            holds the host check's lock for the whole update, and a copy of the folder's synced files is kept), sync (the staged
#            tree into the deploy folder), configure and validate as up does, tag (the current instance image), build (docker compose
#            build iris), dataset (the host copy of the dataset: the manifest's sha256 is the same, or a new copy
#            demo/dataset/<id>.<12 characters of the sha256 of data/<id>/manifest.json> is made from the earlier one and fetched and
#            checked), install (bash demo/host-check.sh --install-now, the daily install's steps at once, which seeds a new volume,
#            starts it, waits until it is ready, writes DEMO_VOLUME, removes the earlier volume and runs the post-check), label and
#            end (the proxy and the gateway are restarted, cron is turned on, the earlier dataset copies go). This script follows the
#            runner with short update-follow calls every DEMO_UPDATE_POLL seconds (a whole number, 1 or more; 5 otherwise) and prints
#            its lines, each step with its seconds; when the runner is done it waits for the proxy and runs the exposure check, and the exit is 0. On a
#            fall-back, or any failure after the sync, the runner tags the earlier image back, puts the folder's synced files back
#            from the copy, leaves the label unchanged, turns cron on, and the exit is 1 with one line naming the step: the host
#            runs one package. When the session to the host drops the runner goes on by itself: this script says so and exits 2.
#            The next update run reads demo/state/update.run first: a runner that is alive is followed to its end; a result that was
#            not reported yet is reported (after done, the proxy wait and the exposure check run; a result of another package, by its
#            digest, is reported as that package's and exits 1, and this package is not installed); a runner that died prints
#            `unfinished <step>`, is closed by the host's state (the new package keeps serving with its label written, or the
#            earlier package is put back) and exits 1.
#   minutes  sets DEMO_INSTALL_MINUTES on the host from the latest installed line of its host-check log
#   watch    polls <base>/ocudocket/ and <base>/ocudocket/api/v1/status once a second with the gate cookie, for at most <seconds>
#            (default 300), and prints "<s> <page code>/<proxy header or -> <status code>/<proxy header or ->" per probe, <s> being the
#            seconds since the start (a slow probe makes it jump). An answer is
#            working when the page answers 200 and the status call 200 or 401, neither with an X-OcuDocket-Proxy header. It ends
#            at the first working answer that follows a not-working one with "working after <s> s" (exit 0), at the end of the
#            time with "not working after <s> s" when the last answer is not working, and with "no outage seen in <s> s" (exit 1)
#            when every answer was working
#
# --config <file> holds NAME=value lines (blank lines and lines that start with # are skipped) and is read line by line, never
# sourced; keep it outside the repository. demo/deploy.conf.example lists the names. The names that stay on the workstation are
# DEMO_DEPLOY_HOST (user@address), DEMO_DEPLOY_SSH_KEY, DEMO_DEPLOY_DIR (the folder under the host's home, OcuDocket), DEMO_DEPLOY_OLD,
# DEMO_DEPLOY_BASE and DEMO_DEPLOY_INSECURE. The others go to the host on standard input. A name that is not listed, a DEMO_GATE*
# name, OCUDOCKET_PASSWORD, a SUPERSET_* name and OCUDOCKET_BI_PASSWORD are refused, so the config can never open the gate or hold a
# secret. The host generates Superset's secrets into its root .env, once, and nothing here sends or prints them. OCUDOCKET_DATASET=second
# is refused: the demo fetches its dataset from the source its manifest names, and the second dataset's manifest names none.
#
# The label is v<module.xml Version> when --ref is exactly the tag v<Version>, else <Version>-pre.<12 characters of the commit>
# (<Version>-pre.local with --from). The package digest is the SHA-256 over the tree's Dockerfile, module.xml, docker/, src/, data/,
# expected/, release/, python/ and web/ without web/dist. Both are printed and written to demo/state/deploy.label on the host.
# The tree is copied with rsync -a --delete, excluding the host-owned /.env, /.env.*, /demo/.env, /demo/home/, /demo/state/,
# /demo/log/ and /demo/dataset/ (an excluded path is never deleted). Every ssh call is given BatchMode=yes, so none waits for a
# prompt. A secret (the gate password for the exposure check, the gate cookie for watch) is read over ssh into a variable and is
# handed to the child process through its environment or standard input; it is never printed or logged.
#
# Two overrides exist for the tests only: DEMO_DEPLOY_TEST_RESOLVER, a command that prints the addresses of the name it is given
# (the default asks the system resolver through python3), and DEMO_DEPLOY_TEST_EXPOSURE, the command that runs in place of
# bash demo/check-exposure.sh (it gets the same arguments and the same DEMO_GATE_PASSWORD).
# Needs bash 3.2 or later, git, ssh, rsync, curl and python3; a tree that is assembled needs what ci/release-tree.sh needs. It exits
# 0 when the step succeeded, 1 when it failed or refused, 2 on a usage error or, for update, when the session dropped and the update
# goes on at the host.
if [ -z "${BASH_VERSION:-}" ]; then
  echo "deploy.sh needs bash. Run it as bash demo/deploy.sh." >&2
  exit 1
fi
set -u
export LC_ALL=C
if [ "$(id -u)" = 0 ]; then
  echo "The deploy must run as your own user, never as root. Nothing was done." >&2
  exit 1
fi

usage() {
  echo "usage: bash demo/deploy.sh --config <file> [--ref <commit> | --from <folder>] check|up|update|minutes|watch [<seconds>]" >&2
  exit 2
}
die() {
  printf 'deploy: %s\n' "$1" >&2
  exit 1
}
say() { printf 'deploy: %s\n' "$1"; }

case $0 in
  */*) here=${0%/*} ;;
  *) here=. ;;
esac
here=$(CDPATH='' cd -- "$here" && pwd) || exit 1
repo=$(CDPATH='' cd -- "$here/.." && pwd) || exit 1

config=""
ref=""
from=""
cmd=""
watch_secs=""
while [ $# -gt 0 ]; do
  case $1 in
    --config)
      [ $# -ge 2 ] && [ -n "$2" ] || usage
      config=$2
      shift 2
      ;;
    --ref)
      [ $# -ge 2 ] && [ -n "$2" ] || usage
      ref=$2
      shift 2
      ;;
    --from)
      [ $# -ge 2 ] && [ -n "$2" ] || usage
      from=$2
      shift 2
      ;;
    check | up | update | minutes | watch)
      [ -z "$cmd" ] || usage
      cmd=$1
      shift
      if [ "$cmd" = watch ] && [ $# -gt 0 ]; then
        case $1 in
          '' | *[!0-9]*) usage ;;
        esac
        watch_secs=$((10#$1))
        shift
      fi
      ;;
    *) usage ;;
  esac
done
[ -n "$config" ] && [ -n "$cmd" ] || usage
[ -z "$ref" ] || [ -z "$from" ] || usage
if [ "$cmd" != up ] && [ "$cmd" != update ] && { [ -n "$ref" ] || [ -n "$from" ]; }; then usage; fi
[ -f "$config" ] || die "the config file $config does not exist."

# --- the config ---

local_names="DEMO_DEPLOY_HOST DEMO_DEPLOY_SSH_KEY DEMO_DEPLOY_DIR DEMO_DEPLOY_OLD DEMO_DEPLOY_BASE DEMO_DEPLOY_INSECURE"
sent_names="DEMO_SITE DEMO_ALIASES DEMO_WEATHER_UPSTREAM DEMO_WEATHER_PATH DEMO_WEATHER_SERVICE DEMO_INSTALL_HOUR DEMO_MIN_FREE_MB DEMO_BIND DEMO_HTTP_PORT DEMO_HTTPS_PORT OCUDOCKET_DATASET OCUDOCKET_WEATHER_SOURCE OCUDOCKET_STEPS"
# These three are sent on every `up` and `update`, empty when the config has no line, so that a line the config dropped does not leave
# the host's earlier value in place.
always_names="DEMO_WEATHER_SERVICE OCUDOCKET_WEATHER_SOURCE OCUDOCKET_STEPS"
# The steps OCUDOCKET_STEPS may name (AD-23).
step_names="0 1 2a health-view second-dataset 3 soft-goods back-test"
# The gateway's address, which is the instance's weather source under the nws rule.
gateway_address="http://gateway:8090"

lineno=0
while IFS= read -r line || [ -n "$line" ]; do
  lineno=$((lineno + 1))
  line=${line%$'\r'}
  case $line in
    '' | '#'*) continue ;;
  esac
  name=${line%%=*}
  [ "$name" != "$line" ] || die "line $lineno of the config has no =."
  value=${line#*=}
  case $name in
    *[!A-Z_]* | '') die "line $lineno of the config does not start with a name." ;;
    DEMO_GATE* | OCUDOCKET_PASSWORD | SUPERSET_* | OCUDOCKET_BI_PASSWORD) die "line $lineno of the config names $name: the config never opens the gate or holds a secret." ;;
  esac
  known=0
  for n in $local_names $sent_names; do
    if [ "$n" = "$name" ]; then known=1; fi
  done
  [ "$known" = 1 ] || die "line $lineno of the config names $name, which is not a name the deploy takes."
  case $value in
    *[!\ -~]* | *\$* | *\`* | *\"* | *\'* | *\\* | *\#*) die "the value of $name holds a character that is not allowed." ;;
  esac
  printf -v "cfg_$name" '%s' "$value"
  printf -v "set_$name" '%s' 1
done < "$config"

cfg() { local v="cfg_$1"; printf '%s' "${!v-}"; }
is_set() { local v="set_$1"; [ "${!v-}" = 1 ]; }
# is_sent <name>: whether the deploy sends the name: a line of the config, or one of the three it always sends.
is_sent() {
  local n
  is_set "$1" && return 0
  for n in $always_names; do
    if [ "$n" = "$1" ]; then return 0; fi
  done
  return 1
}

host=$(cfg DEMO_DEPLOY_HOST)
key=$(cfg DEMO_DEPLOY_SSH_KEY)
dir=$(cfg DEMO_DEPLOY_DIR)
old=$(cfg DEMO_DEPLOY_OLD)
base=$(cfg DEMO_DEPLOY_BASE)
insecure=$(cfg DEMO_DEPLOY_INSECURE)
site=$(cfg DEMO_SITE)
aliases=$(cfg DEMO_ALIASES)
if [ -z "$dir" ]; then dir=OcuDocket; fi
if [ -z "$base" ] && [ -n "$site" ]; then base=https://$site/; fi

case $host in
  '' | -* | *[!A-Za-z0-9._@:-]*) die "DEMO_DEPLOY_HOST must be set, as user@address." ;;
esac
case $key in
  '') ;;
  -* | *[!A-Za-z0-9._/~-]*) die "DEMO_DEPLOY_SSH_KEY holds a character that is not allowed." ;;
esac
case $dir in
  -* | .* | */.* | /* | */ | *..* | *[!A-Za-z0-9._/-]*) die "DEMO_DEPLOY_DIR must be a plain folder name under the host's home." ;;
esac
case $old in
  '') ;;
  /*) case $old in *..* | */ | */. | *[!A-Za-z0-9._/-]*) die "DEMO_DEPLOY_OLD must be an absolute folder that ends with its name." ;; esac ;;
  *) die "DEMO_DEPLOY_OLD must be an absolute folder." ;;
esac
case $insecure in
  '' | 0 | 1) ;;
  *) die "DEMO_DEPLOY_INSECURE is 1 or empty." ;;
esac
case $base in
  '' | http://* | https://*) ;;
  *) die "DEMO_DEPLOY_BASE must start with https:// or http://." ;;
esac
case $base in *' '*) die "DEMO_DEPLOY_BASE holds a space." ;; esac

if [ "$cmd" = up ] || [ "$cmd" = update ]; then
  for n in DEMO_SITE DEMO_ALIASES DEMO_WEATHER_UPSTREAM; do
    [ -n "$(cfg "$n")" ] || die "$n must be set in the config."
  done
  [ -n "$(cfg DEMO_WEATHER_SERVICE)" ] || [ -n "$(cfg DEMO_WEATHER_PATH)" ] || die "DEMO_WEATHER_PATH must be set in the config when DEMO_WEATHER_SERVICE is empty."
  case $(cfg DEMO_WEATHER_SERVICE) in '' | nws) ;; *) die "DEMO_WEATHER_SERVICE is nws, or empty." ;; esac
  steps_list=$(cfg OCUDOCKET_STEPS)
  if [ -n "$steps_list" ]; then
    case $steps_list in ,* | *, | *,,* | *[!a-z0-9,-]*) die "OCUDOCKET_STEPS is step names separated by commas: $step_names." ;; esac
    for n in ${steps_list//,/ }; do
      known=0
      for step in $step_names; do
        if [ "$step" = "$n" ]; then known=1; fi
      done
      [ "$known" = 1 ] || die "OCUDOCKET_STEPS is step names separated by commas: $step_names."
    done
  fi
  case $site in *[!A-Za-z0-9.-]*) die "DEMO_SITE is a host name." ;; esac
  case $aliases in *[!A-Za-z0-9.\ -]*) die "DEMO_ALIASES holds names separated by spaces." ;; esac
  case $(cfg DEMO_WEATHER_UPSTREAM) in http://* | https://*) ;; *) die "DEMO_WEATHER_UPSTREAM must start with http:// or https://." ;; esac
  case $(cfg DEMO_WEATHER_PATH) in '' | /*) ;; *) die "DEMO_WEATHER_PATH must start with /." ;; esac
  case $(cfg DEMO_INSTALL_HOUR) in '' | [0-9] | [01][0-9] | 2[0-3]) ;; *) die "DEMO_INSTALL_HOUR is a UTC hour from 0 to 23, or empty." ;; esac
  case $(cfg DEMO_MIN_FREE_MB) in *[!0-9]*) die "DEMO_MIN_FREE_MB is a whole number of megabytes." ;; esac
  for n in DEMO_HTTP_PORT DEMO_HTTPS_PORT; do
    case $(cfg "$n") in *[!0-9]*) die "$n is a port number." ;; esac
  done
  case $(cfg DEMO_BIND) in *[!0-9A-Fa-f.:]*) die "DEMO_BIND is an address." ;; esac
  case $(cfg OCUDOCKET_DATASET) in '' | [!A-Za-z0-9]* | *[!A-Za-z0-9_-]*) if [ -n "$(cfg OCUDOCKET_DATASET)" ]; then die "OCUDOCKET_DATASET is a plain name."; fi ;; esac
  if [ "$(cfg OCUDOCKET_DATASET)" = second ]; then die "OCUDOCKET_DATASET is second, which the demo does not take: the demo fetches its dataset from the source its manifest names, and the second dataset's manifest names none."; fi
  case $(cfg OCUDOCKET_WEATHER_SOURCE) in '' | http://* | https://*) ;; *) die "OCUDOCKET_WEATHER_SOURCE must start with http:// or https://." ;; esac
  if [ "$(cfg DEMO_WEATHER_SERVICE)" = nws ]; then
    case $(cfg OCUDOCKET_WEATHER_SOURCE) in '' | "$gateway_address") ;; *) die "OCUDOCKET_WEATHER_SOURCE is empty, or the gateway's address with no path, when DEMO_WEATHER_SERVICE is nws." ;; esac
  fi
fi
if [ "$cmd" = watch ] && [ -z "$base" ]; then die "watch needs DEMO_DEPLOY_BASE or DEMO_SITE in the config."; fi

ssh_base="ssh -o BatchMode=yes -o ConnectTimeout=20 -o ServerAliveInterval=30"
if [ -n "$key" ]; then ssh_base="$ssh_base -i $key"; fi

# rssh <command>: one command on the host, in the host's shell.
rssh() { $ssh_base "$host" "$1"; }
# rhost <step and arguments>: one deploy-host step, from the deploy folder.
rhost() { rssh "cd \"\$HOME/$dir\" && bash demo/deploy-host.sh $*"; }
# rscript <step and arguments>: one read-only step, from this copy of deploy-host.sh on standard input (the folder may not exist).
rscript() { $ssh_base "$host" "DEMO_DEPLOY_ROOT=\"\$HOME/$dir\" bash -s -- $*" < "$here/deploy-host.sh"; }
# rstage: puts the package's deploy-host.sh on the host as $HOME/<dir>.update/<its sha256, 12 characters>/deploy-host.sh (mode 600, replaced as
# one file), outside the deploy folder; a name made from the content keeps one update from replacing the copy another one runs.
# rupdate <step and arguments>: one deploy-host step of an update, run from that copy with the deploy folder as its root.
stage=""
rstage() {
  stage=$dir.update/$($sha < "$tree/demo/deploy-host.sh" | cut -c1-12) || return 1
  $ssh_base "$host" "umask 077 && mkdir -p -- \"\$HOME/$stage\" && cat > \"\$HOME/$stage/deploy-host.sh.new\" && mv -f -- \"\$HOME/$stage/deploy-host.sh.new\" \"\$HOME/$stage/deploy-host.sh\"" < "$tree/demo/deploy-host.sh"
}
rupdate() { rssh "cd \"\$HOME/$dir\" && DEMO_DEPLOY_ROOT=\"\$HOME/$dir\" bash \"\$HOME/$stage/deploy-host.sh\" $*"; }
# rlog <action> <text>: one line in the host's demo/log/deploy.log.
rlog() { rhost log "$1" "$2" >/dev/null 2>&1; }

steps=""
# timed <name> <started>: one line with the seconds of a step.
timed() {
  local s=$((SECONDS - $2))
  say "step $1 $s s"
  steps="$steps $1:$s"
}

# --- check ---

if [ "$cmd" = check ]; then
  rscript check "$old" || die "the host check failed."
  exit 0
fi

# --- minutes ---

if [ "$cmd" = minutes ]; then
  rhost minutes || die "the minutes step failed."
  exit 0
fi

# --- watch ---

if [ "$cmd" = watch ]; then
  limit=${watch_secs:-300}
  cookie=$(rhost secret DEMO_GATE_COOKIE) || die "the gate cookie could not be read."
  [ -n "$cookie" ] || die "the host holds no gate cookie."
  kflag=""
  if [ "$insecure" = 1 ]; then kflag="-k"; fi
  wbase=${base%/}
  pcode=""
  phdr=""
  # probe <path>: sets pcode and phdr (the X-OcuDocket-Proxy value, or -).
  probe() {
    local out
    out=$(printf 'header = "Cookie: ocudocket_gate=%s"\n' "$cookie" | curl -sS -K - $kflag -m 5 -o /dev/null -D - -w 'CODE=%{http_code}' "$wbase$1" 2>/dev/null)
    pcode=$(printf '%s\n' "$out" | sed -n 's/^CODE=//p' | tail -n 1)
    if [ -z "$pcode" ]; then pcode=000; fi
    phdr=$(printf '%s\n' "$out" | tr -d '\r' | awk -F': *' 'tolower($1) == "x-ocudocket-proxy" { print $2; exit }')
    if [ -z "$phdr" ]; then phdr=-; fi
  }
  s=0
  broke=0
  working=0
  started=$SECONDS
  while [ "$s" -le "$limit" ]; do
    probe /ocudocket/
    c1=$pcode
    h1=$phdr
    probe /ocudocket/api/v1/status
    c2=$pcode
    h2=$phdr
    working=0
    if [ "$c1" = 200 ] && [ "$h1" = - ] && { [ "$c2" = 200 ] || [ "$c2" = 401 ]; } && [ "$h2" = - ]; then working=1; fi
    printf '%s %s/%s %s/%s\n' "$s" "$c1" "$h1" "$c2" "$h2"
    if [ "$working" = 1 ] && [ "$broke" = 1 ]; then
      echo "working after $s s"
      exit 0
    fi
    if [ "$working" = 0 ]; then broke=1; fi
    s=$((s + 1))
    elapsed=$((SECONDS - started))
    if [ "$elapsed" -gt "$s" ]; then s=$elapsed; fi
    if [ "$s" -le "$limit" ]; then sleep 1; fi
  done
  if [ "$broke" = 0 ]; then
    echo "no outage seen in $limit s"
  else
    echo "not working after $limit s"
  fi
  exit 1
fi

# --- up ---

resolver=${DEMO_DEPLOY_TEST_RESOLVER:-}
# addresses_of <name>: the addresses of a name, one a line.
addresses_of() {
  if [ -n "$resolver" ]; then
    $resolver "$1"
  else
    python3 -I -c 'import socket, sys
seen = set()
try:
    for r in socket.getaddrinfo(sys.argv[1], None, type=socket.SOCK_STREAM):
        seen.add(r[4][0])
except Exception:
    pass
for a in sorted(seen):
    print(a)' "$1"
  fi
}

t=$SECONDS
host_addr=${host##*@}
host_addrs=$(addresses_of "$host_addr")
[ -n "$host_addrs" ] || die "the address in DEMO_DEPLOY_HOST does not resolve. Nothing was changed."
for name in $site $aliases; do
  found=0
  mine=$(addresses_of "$name")
  for a in $mine; do
    for b in $host_addrs; do
      if [ "$a" = "$b" ]; then found=1; fi
    done
  done
  [ "$found" = 1 ] || die "the name $name does not resolve to an address of the deploy host. Nothing was changed."
done
timed resolve "$t"

t=$SECONDS
pre=$(rscript preflight "$old")
pre_rc=$?
if [ "$pre_rc" -ne 0 ]; then
  refused=$(printf '%s\n' "$pre" | grep '^refused:' | head -n 1)
  [ -z "$refused" ] || die "$refused"
  [ -z "$pre" ] || printf '%s\n' "$pre"
  die "the preflight failed. Nothing was changed."
fi
printf '%s\n' "$pre" | grep -E '^(engine|compose)='
host_state=$(printf '%s\n' "$pre" | sed -n 's/^state=//p' | head -n 1)
host_label=$(printf '%s\n' "$pre" | sed -n 's/^label=//p' | head -n 1)
host_digest=$(printf '%s\n' "$pre" | sed -n 's/^digest=//p' | head -n 1)
case $host_state in
  first | running) ;;
  *) die "the host's state is unclear. Nothing was changed." ;;
esac
say "the host's state is $host_state${host_label:+, deployed $host_label}"
timed preflight "$t"

# The release tree.
tmpbase=${TMPDIR:-/tmp}
tmpbase=${tmpbase%/}
built=""
cleanup() {
  case $built in
    "$tmpbase"/ocd-deploy.*) if [ -d "$built" ]; then rm -rf -- "$built"; fi ;;
  esac
}
trap cleanup EXIT
t=$SECONDS
if [ -n "$from" ]; then
  tree=$from
  [ -f "$tree/docker-compose.yml" ] && [ -f "$tree/module.xml" ] || die "the folder $from holds no assembled tree."
else
  built=$(mktemp -d "$tmpbase/ocd-deploy.XXXXXX") || die "a scratch folder could not be made."
  tree=$built
  if [ -n "$ref" ]; then
    bash "$repo/ci/release-tree.sh" "$tree" --ref "$ref" >/dev/null || die "the release tree could not be assembled from $ref."
  else
    idx=$(mktemp -u "$tmpbase/ocd-deploy-index.XXXXXX")
    wt=$(cd "$repo" && GIT_INDEX_FILE=$idx sh -c 'git read-tree HEAD && git add -A && git write-tree') || wt=""
    if [ -n "$idx" ]; then rm -f -- "$idx"; fi
    [ -n "$wt" ] || die "the working tree could not be read."
    bash "$repo/ci/release-tree.sh" "$tree" --ref "$wt" >/dev/null || die "the release tree could not be assembled from the working tree."
  fi
fi
timed tree "$t"

[ -f "$tree/demo/deploy-host.sh" ] && [ -f "$tree/demo/compose.yml" ] && [ -f "$tree/demo/host-check.sh" ] || die "the tree holds no demo deploy files."
version=$(sed -n 's/.*<Version>\([^<]*\)<\/Version>.*/\1/p' "$tree/module.xml" | head -n 1)
case $version in
  '' | *[!A-Za-z0-9.+-]*) die "module.xml holds no usable Version." ;;
esac
if [ -n "$from" ]; then
  label=$version-pre.local
else
  commit=$(git -C "$repo" rev-parse --verify "${ref:-HEAD}^{commit}" 2>/dev/null | cut -c1-12)
  [ -n "$commit" ] || die "the ref ${ref:-HEAD} names no commit."
  label=$version-pre.$commit
  if [ -n "$ref" ] && [ "$ref" = "v$version" ] && git -C "$repo" rev-parse -q --verify "refs/tags/$ref" >/dev/null 2>&1; then
    label=v$version
  fi
fi

if command -v sha256sum >/dev/null 2>&1; then sha="sha256sum"; else sha="shasum -a 256"; fi
# package_digest <tree>: the SHA-256 over the files that make the image, as one hash of sorted "<sha256>  <path>" lines.
package_digest() {
  (
    cd "$1" || exit 1
    paths=""
    for p in Dockerfile module.xml docker src data expected release python web; do
      if [ -e "$p" ]; then paths="$paths $p"; fi
    done
    find $paths -type f ! -path 'web/dist/*' -print0 | LC_ALL=C sort -z | xargs -0 $sha | $sha | cut -d' ' -f1
  )
}
digest=$(package_digest "$tree")
case $digest in
  '' | *[!0-9a-f]*) die "the package digest could not be computed." ;;
esac
say "label $label, package digest $digest"

if [ "$host_state" = running ]; then
  if [ -z "$host_digest" ]; then
    die "the host runs the demo with no recorded label: an earlier deploy ended before its label step. When demo/log/deploy.log on the host shows that it installed this package, write the label from the deploy folder with bash demo/deploy-host.sh label $label $digest and run up again. Nothing was changed."
  fi
  if [ "$cmd" = up ] && [ "$host_digest" != "$digest" ]; then
    die "the host runs ${host_label:-a package that is not recorded}, and this package differs from it. Put the new code on it with the update subcommand (a new volume). Nothing was changed."
  fi
fi

# --- update ---

if [ "$cmd" = update ]; then
  [ "$host_state" = running ] || die "the host's state is $host_state, not running: a code update needs a running demo; use up for a first deploy. Nothing was changed."
  wait_secs=${DEMO_UPDATE_WAIT:-1200}
  case $wait_secs in '' | *[!0-9]*) die "DEMO_UPDATE_WAIT is a whole number of seconds." ;; esac
  poll=${DEMO_UPDATE_POLL:-5}
  case $poll in '' | *[!0-9]* | 0*) poll=5 ;; esac
  sha12=$($sha < "$tree/demo/deploy-host.sh" | cut -c1-12)
  finished_done=0
  # f_<name>: the last follow line of the host (result, step, sha, alive, switched, lines, and the label and digest of the package that
  # update installs).
  f_result=""
  f_step=""
  f_sha=""
  f_alive=0
  f_switched=0
  f_lines=0
  f_label=""
  f_digest=""
  # field <name> <line>: the value of name=value in a line of space-separated pairs.
  field() { printf '%s\n' "$2" | tr ' ' '\n' | sed -n "s/^$1=//p" | head -n 1; }
  # follow_update <lines>: prints the host runner's new log lines every <poll> seconds until it has a final result (returns 0) or
  # its process is gone with no result (returns 1). A dropped ssh session ends the deploy with exit 2: the runner goes on.
  follow_update() {
    local off=${1:-0} fout frc last body
    while :; do
      fout=$(rupdate update-follow "$off" </dev/null)
      frc=$?
      if [ "$frc" -eq 255 ]; then
        say "the session dropped; the update continues on the host (demo/log/update-run.log in the deploy folder). Run update again to follow it."
        exit 2
      fi
      [ "$frc" -eq 0 ] || die "the update's progress could not be read from the host (exit $frc). The update goes on at the host: run update again to follow it."
      last=$(printf '%s\n' "$fout" | tail -n 1)
      case $last in
        follow\ *) ;;
        *) die "the host's answer to the follow call is not the expected one." ;;
      esac
      body=$(printf '%s\n' "$fout" | sed '$d')
      if [ -n "$body" ]; then printf '%s\n' "$body"; fi
      f_lines=$(field lines "$last")
      f_result=$(field result "$last")
      f_step=$(field step "$last")
      f_sha=$(field sha "$last")
      f_alive=$(field alive "$last")
      f_switched=$(field switched "$last")
      f_label=$(field label "$last")
      f_digest=$(field digest "$last")
      off=$f_lines
      case $f_result in
        done | fell-back | failed) return 0 ;;
        running)
          if [ "$f_alive" != 1 ]; then return 1; fi
          /bin/sleep "$poll"
          ;;
        *) die "the host holds no update to follow." ;;
      esac
    done
  }
  # close_unfinished <step>: the runner of an update is gone with no result: the host closes it by the state it shows, and this exits 1.
  close_unfinished() {
    local uout urc=0
    say "unfinished $1"
    uout=$(rupdate update-close </dev/null) || urc=$?
    if [ -n "$uout" ]; then printf '%s\n' "$uout"; fi
    case $urc in
      0) die "the update was unfinished at step $1. The host runs the earlier package: its image, volume and files are as before, the label is unchanged and cron is on." ;;
      3) die "the update was unfinished at step $1, but the host had installed the new package: it serves on its new volume, its label is written and cron is on." ;;
      *) die "the update was unfinished at step $1, and the host could not close it: run DEMO_DEPLOY_ROOT=\$HOME/$dir bash \$HOME/$stage/deploy-host.sh update-close on the host; its demo/log/deploy.log in the deploy folder says what was put back." ;;
    esac
  }
  # report_update: the final result of the host's runner: done goes on (finished_done), every other result is one line and exit 1. A
  # result of another package (its digest is not this package's) is reported as that package's, and this package is not installed.
  report_update() {
    if [ "$f_sha" != "$sha12" ] || [ "$f_digest" != "$digest" ]; then
      [ "$f_result" = done ] || die "an update of another package (${f_label:-unknown}) ended $f_result at step $f_step. Run update again for this package."
      die "an update of another package (${f_label:-unknown}) finished on the host. Run update again for this package."
    fi
    case $f_result in
      done) finished_done=1 ;;
      fell-back) die "the update failed at step $f_step. The host runs the earlier package: its image, volume and files are as before, the label is unchanged and cron is on." ;;
      *)
        case $f_step in
          begin) die "the update did not start: nothing was changed (the lines above say why)." ;;
          label) die "the label could not be written: the new package serves, and the label is the earlier one." ;;
          end) die "the proxy and the gateway could not be restarted, or cron could not be turned on, after the update." ;;
        esac
        if [ "$f_switched" = 1 ]; then
          die "the update failed at step $f_step, but the host had installed the new package: it serves on its new volume, cron is on and the label is the earlier one. Write it in the deploy folder on the host with bash demo/deploy-host.sh label $label $digest."
        fi
        die "the update failed at step $f_step, and the host's abort did not finish: run DEMO_DEPLOY_ROOT=\$HOME/$dir bash \$HOME/$stage/deploy-host.sh update-abort $f_step on the host; its demo/log/deploy.log in the deploy folder says what was put back."
        ;;
    esac
  }

  # An update the host already runs, or one that ended and was not reported yet, is followed or reported before anything else.
  prior=$(rscript update-status 2>/dev/null) || die "the host's update state could not be read. Nothing was changed."
  p_result=$(printf '%s\n' "$prior" | sed -n 's/^result=//p' | head -n 1)
  p_step=$(printf '%s\n' "$prior" | sed -n 's/^step=//p' | head -n 1)
  p_alive=$(printf '%s\n' "$prior" | sed -n 's/^alive=//p' | head -n 1)
  p_reported=$(printf '%s\n' "$prior" | sed -n 's/^reported=//p' | head -n 1)
  if [ "$p_result" = running ] || { [ -n "$p_result" ] && [ "$p_reported" != 1 ]; }; then
    rstage || die "this copy of deploy-host.sh could not be put on the host. Nothing in the deploy folder was changed."
    if [ "$p_result" = running ] && [ "$p_alive" != 1 ]; then close_unfinished "$p_step"; fi
    if [ "$p_result" = running ]; then say "an update is under way on the host (step $p_step): following it"; fi
    follow_update 0 || close_unfinished "$f_step"
    report_update
  fi

  if [ "$finished_done" != 1 ]; then
    [ "$host_digest" != "$digest" ] || die "the host already runs this package (${host_label:-recorded}): there is no code to update; use up to bring the proxy and the gateway up again. Nothing was changed."
    # The host's own demo/deploy-host.sh may predate the update steps: every host step of the update runs this copy of the package,
    # staged beside the deploy folder (outside it, so the running demo is not changed). The release tree and the configuration are put
    # beside it, never into the live tree: a session that drops before the runner starts leaves the deploy folder as it was.
    t=$SECONDS
    rstage || die "this copy of deploy-host.sh could not be put on the host. Nothing in the deploy folder was changed."
    rsync -a --delete -e "$ssh_base" "$tree/" "$host:$stage/tree/" || die "the release tree could not be put on the host. Nothing in the deploy folder was changed."
    {
      for n in $sent_names; do
        if is_sent "$n"; then printf '%s=%s\n' "$n" "$(cfg "$n")"; fi
      done
    } | $ssh_base "$host" "umask 077 && cat > \"\$HOME/$stage/configure.env.new\" && chmod 600 \"\$HOME/$stage/configure.env.new\" && mv -f -- \"\$HOME/$stage/configure.env.new\" \"\$HOME/$stage/configure.env\"" \
      || die "the configuration could not be put on the host. Nothing in the deploy folder was changed."
    timed stage "$t"
    src=0
    runner=$(rupdate update-start "$sha12" "$wait_secs" "$label" "$digest" </dev/null) || src=$?
    if [ "$src" -eq 255 ]; then
      say "the session dropped while the update was starting on the host. Run update again: it follows the update when the host started it, and starts it otherwise."
      exit 2
    fi
    [ "$src" -eq 0 ] || die "the update could not be started on the host. Nothing in the deploy folder was changed."
    runner=$(printf '%s\n' "$runner" | tail -n 1)
    say "the update runs on the host (process $runner), logging to demo/log/update-run.log"
    follow_update 0 || close_unfinished "$f_step"
    report_update
  fi
  say "label $label"
fi

failed=0
if [ "$cmd" = up ]; then
  # The sync.
  t=$SECONDS
  rssh "mkdir -p -- \"\$HOME/$dir\"" || die "the deploy folder could not be made on the host."
  rsync -a --delete -e "$ssh_base" \
    --exclude=/.env '--exclude=/.env.*' --exclude=/demo/.env --exclude=/demo/home/ --exclude=/demo/state/ --exclude=/demo/log/ --exclude=/demo/dataset/ \
    "$tree/" "$host:$dir/" || die "rsync failed."
  timed sync "$t"
  rlog sync "the tree for $label was copied"

  t=$SECONDS
  {
    for n in $sent_names; do
      if is_sent "$n"; then printf '%s=%s\n' "$n" "$(cfg "$n")"; fi
    done
  } | rhost configure || die "configure failed."
  timed configure "$t"

  if [ "$host_state" = first ]; then
    if [ -n "$old" ]; then
      t=$SECONDS
      rhost home "$old" || die "the home step failed."
      timed home "$t"
    fi
    t=$SECONDS
    rhost dataset || die "the dataset step failed."
    timed dataset "$t"
    t=$SECONDS
    rhost validate || die "the Caddyfiles are not valid."
    timed validate "$t"
    t=$SECONDS
    rhost install "$old" || die "the install step failed; demo/log/deploy.log on the host says whether it rolled back."
    timed install "$t"
    t=$SECONDS
    if ! rhost postcheck; then
      say "the post-check raised an alert or did not run"
      failed=1
    fi
    timed postcheck "$t"
  else
    t=$SECONDS
    rhost validate || die "the Caddyfiles are not valid."
    timed validate "$t"
    t=$SECONDS
    rhost update || die "the update failed."
    timed update "$t"
  fi
  t=$SECONDS
  if ! rhost cron; then
    say "the crontab step failed"
    failed=1
  fi
  timed cron "$t"
  rhost label "$label" "$digest" || die "the label could not be written."
  say "label $label"
fi

# The proxy has to answer before the exposure check starts: a restart of caddy leaves it down for a moment.
t=$SECONDS
tries=0
proxy_kflag=""
if [ "$insecure" = 1 ]; then proxy_kflag="-k"; fi
while [ "$tries" -lt 30 ]; do
  probe_out=$(curl -sS $proxy_kflag -m 5 -o /dev/null -w 'CODE=%{http_code}' "${base%/}/" 2>/dev/null </dev/null)
  case ${probe_out##*CODE=} in
    000 | '') tries=$((tries + 1)); sleep 1 ;;
    *) break ;;
  esac
done
timed proxy "$t"

# The exposure check from outside.
t=$SECONDS
gate_pw=$(rhost secret DEMO_GATE_PASSWORD) || die "the gate password could not be read."
[ -n "$gate_pw" ] || die "the host holds no gate password."
insecure_flag=""
if [ "$insecure" = 1 ]; then insecure_flag="--insecure"; fi
if [ -n "${DEMO_DEPLOY_TEST_EXPOSURE:-}" ]; then
  DEMO_GATE_PASSWORD=$gate_pw $DEMO_DEPLOY_TEST_EXPOSURE $insecure_flag "$base"
else
  DEMO_GATE_PASSWORD=$gate_pw bash "$here/check-exposure.sh" $insecure_flag "$base"
fi
exp_rc=$?
gate_pw=""
timed exposure "$t"
if [ "$exp_rc" -eq 0 ]; then rlog exposure "the exposure check passed"; else rlog exposure "the exposure check failed"; failed=1; fi

say "done label=$label steps:$steps"
if [ "$failed" -ne 0 ]; then die "the deploy finished with a failed check."; fi
exit 0
