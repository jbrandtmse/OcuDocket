#!/usr/bin/env bash
# Sourced by the tier-1 files of Story 18.2's deploy (demo-deploy.test.sh, demo-deploy-checks.test.sh and
# demo-deploy-update.test.sh): the scratch folder and its cleanup, pass, fail and check, the fakes (ssh, rsync wrapper, docker, crontab,
# curl, id, sleep, systemctl and the exposure check), the helpers, make_tree, new_case, deploy and host_step. It runs nothing by itself.
# The sourcing file ends with `[ "$fails" -eq 0 ]`.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-deploydemo.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
tmp=$(cd "$tmp" && pwd) || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
check() { # check <description> <command...>
  local d=$1
  shift
  if "$@"; then pass "$d"; else fail "$d"; fi
}

real_rsync=$(command -v rsync || true)
if [ -z "$real_rsync" ] || ! command -v python3 >/dev/null 2>&1 || ! command -v git >/dev/null 2>&1; then
  echo "SKIP rsync, python3 and git are needed"
  exit 0
fi
me=$(/usr/bin/id -un)

# --- the fakes ---

fake=$tmp/fake
mkdir -p "$fake"
cat > "$fake/ssh" <<'EOS'
#!/bin/sh
printf 'ssh %s\n' "$*" >> "$CALLS"
while [ $# -gt 0 ]; do
  case $1 in
    -o | -i | -l | -p) shift 2 ;;
    -*) shift ;;
    *) break ;;
  esac
done
shift
cd "$FAKE_HOME" || exit 1
HOME=$FAKE_HOME exec /bin/sh -c "$*"
EOS
{
  echo '#!/bin/sh'
  echo 'printf "rsync %s\n" "$*" >> "$CALLS"'
  echo "exec $real_rsync \"\$@\""
} > "$fake/rsync"
cat > "$fake/id" <<'EOS'
#!/bin/sh
case $1 in
  -u) echo "${FAKE_UID:-1000}" ;;
  -nG) echo "deploy docker" ;;
  *) exec /usr/bin/id "$@" ;;
esac
EOS
cat > "$fake/sleep" <<'EOS'
#!/bin/sh
printf 'sleep %s\n' "$*" >> "$CALLS"
EOS
cat > "$fake/systemctl" <<'EOS'
#!/bin/sh
echo enabled
EOS
cat > "$fake/crontab" <<'EOS'
#!/bin/sh
if [ "$1" = -l ]; then
  [ ! -f "$FAKE_DIR/crontab-read-fails" ] || { echo "crontab: cannot open the spool" >&2; exit 1; }
  [ -f "$FAKE_DIR/crontab" ] || { echo "no crontab for tester" >&2; exit 1; }
  cat "$FAKE_DIR/crontab"
  exit 0
fi
printf 'crontab-write\n' >> "$CALLS"
cp "$1" "$FAKE_DIR/crontab"
EOS
cat > "$fake/resolve" <<'EOS'
#!/bin/sh
awk -v n="$1" '$1 == n { print $2 }' "$FAKE_DIR/dns"
EOS
cat > "$fake/exposure" <<'EOS'
#!/bin/sh
printf 'exposure args=%s pw_set=%s pw_len=%s\n' "$*" "$([ -n "${DEMO_GATE_PASSWORD:-}" ] && echo yes || echo no)" "${#DEMO_GATE_PASSWORD}" >> "$CALLS"
exit "$(cat "$FAKE_DIR/exposure-rc" 2>/dev/null || echo 0)"
EOS
cat > "$fake/curl" <<'EOS'
#!/bin/sh
# One observation is two calls: the page, then the status call. $FAKE_DIR/curl-seq has one "<page code> <page header> <status code>
# <status header>" line per observation; the last line repeats. A header of - means none.
cfg=$(cat)
all_args="$*"
[ ! -f "$FAKE_DIR/curl-delay" ] || /bin/sleep "$(cat "$FAKE_DIR/curl-delay")"
if [ ! -f "$FAKE_DIR/curl-seq" ]; then
  printf 'curl proxy-wait args=%s\n' "$all_args" >> "$CALLS"
  printf 'HTTP/2 200\r\n\r\nCODE=200'
  exit 0
fi
case $cfg in
  *'ocudocket_gate='*) given=yes ;;
  *) given=no ;;
esac
n=$(cat "$FAKE_DIR/curl-n" 2>/dev/null || echo 0)
n=$((n + 1))
echo "$n" > "$FAKE_DIR/curl-n"
obs=$(((n + 1) / 2))
total=$(wc -l < "$FAKE_DIR/curl-seq" | tr -d ' ')
[ "$obs" -gt "$total" ] && obs=$total
line=$(sed -n "${obs}p" "$FAKE_DIR/curl-seq")
set -- $line
if [ $((n % 2)) -eq 1 ]; then code=$1; hdr=$2; kind=page; else code=$3; hdr=$4; kind=status; fi
printf 'curl %s cookie_on_stdin=%s args=%s\n' "$kind" "$given" "$all_args" >> "$CALLS"
printf 'HTTP/2 %s\r\n' "$code"
[ "$hdr" != - ] && printf 'X-OcuDocket-Proxy: %s\r\n' "$hdr"
printf '\r\n'
printf 'CODE=%s' "$code"
EOS
cat > "$fake/docker" <<'EOS'
#!/bin/sh
printf 'docker %s%s\n' "$*" "${DEMO_VOLUME:+ @DEMO_VOLUME=$DEMO_VOLUME}" >> "$CALLS"
D=$FAKE_DIR
proj=$(basename "$PWD" | tr 'A-Z' 'a-z' | sed 's/^[_-]*//')
addvol() {
  grep -qx -- "$1" "$D/volumes" 2>/dev/null || echo "$1" >> "$D/volumes"
  mkdir -p "$D/vol/$1"
}
case $1 in
  version) cat "$D/engine" ;;
  ps)
    p=""
    s=""
    all=0
    for a in "$@"; do
      case $a in
        label=com.docker.compose.project=*) p=${a#label=com.docker.compose.project=} ;;
        label=com.docker.compose.service=*) s=${a#label=com.docker.compose.service=} ;;
        -a) all=1 ;;
      esac
    done
    if [ "$all" = 1 ]; then awk -v p="$p" -v s="$s" '$2 == p && $3 == s { print $1 }' "$D/containers" 2>/dev/null; else awk '{ print $1 }' "$D/running" 2>/dev/null; fi
    ;;
  inspect)
    case $* in
      *RestartPolicy*) awk -v id="$4" '$1 == id { print $2, $3 }' "$D/running" ;;
      *Mounts*) cat "$D/oldvol" 2>/dev/null ;;
      *'{{.Image}}'*) cat "$D/image-$4" 2>/dev/null || cat "$D/image" 2>/dev/null || echo sha256:0123456789abcdef ;;
    esac
    ;;
  tag)
    [ -f "$D/tag-fails" ] && exit 1
    printf '%s %s\n' "$2" "$3" >> "$D/tags"
    ;;
  image)
    case $2 in
      inspect) grep -q " $3\$" "$D/tags" 2>/dev/null || exit 1 ;;
      rm) grep -v " $3\$" "$D/tags" > "$D/tags.new" 2>/dev/null; mv "$D/tags.new" "$D/tags" 2>/dev/null ;;
    esac
    ;;
  volume)
    case $2 in
      ls)
        f=""
        for a in "$@"; do case $a in name=*) f=${a#name=} ;; esac; done
        grep -F -- "$f" "$D/volumes" 2>/dev/null
        ;;
      rm)
        [ -f "$D/volume-rm-fails" ] && exit 1
        grep -vx -- "$3" "$D/volumes" > "$D/volumes.new"
        mv "$D/volumes.new" "$D/volumes"
        printf 'volume-removed %s\n' "$3" >> "$CALLS"
        ;;
    esac
    ;;
  run)
    case $* in
      *'caddy validate'*)
        [ -f demo/.env ] || exit 1
        [ -f "$D/validate-fails" ] && { echo "invalid config"; exit 1; }
        echo valid
        ;;
      *':/from:ro'*)
        [ -f "$D/certs-fails" ] && exit 1
        from=$(printf '%s' "$*" | sed -n 's/.*-v \([^: ]*\):\/from:ro.*/\1/p')
        to=$(printf '%s' "$*" | sed -n 's/.*-v \([^: ]*\):\/to .*/\1/p')
        mkdir -p "$D/vol/$to"
        for last; do :; done
        sh -c "$(printf '%s' "$last" | sed -e 's#/from#@F@#g' -e 's#/to#@T@#g' -e "s#@F@#$D/vol/$from#g" -e "s#@T@#$D/vol/$to#g")"
        ;;
    esac
    ;;
  compose)
    shift
    old=0
    if [ "$1" = --project-directory ]; then
      old=1
      shift 2
    fi
    cmd=$1
    if [ "$old" = 1 ]; then
      case $cmd in
        ps)
          case $* in
            *'--format'*) echo "old=oldproj-caddy-1 $(cat "$D/oldstate")" ;;
            *) echo oldc1 ;;
          esac
          ;;
        stop)
          [ -f "$D/old-stop-fails" ] && exit 1
          echo exited > "$D/oldstate"
          ;;
        start)
          echo running > "$D/oldstate"
          ;;
      esac
      exit 0
    fi
    case $cmd in
      version) cat "$D/compose" ;;
      build)
        [ -f "$D/build-fails" ] && exit 1
        ;;
      run)
        [ -n "${DEMO_VOLUME:-}" ] || exit 1
        addvol "$DEMO_VOLUME"
        [ -f "$D/seed-fails" ] && exit 1
        ;;
      create)
        [ -f "$D/create-fails" ] && exit 1
        addvol "${proj}_caddy-data"
        addvol "${proj}_caddy-config"
        printf 'cidi %s iris created\n' "$proj" >> "$D/containers"
        ;;
      up | restart)
        [ -f "$D/$cmd-fails" ] && exit 1
        # up-hup: the caller is sent a hangup while its up runs, as a dropped ssh session does
        # The hangup is posted before this process ends, and a short wait follows it, so that the caller has the signal pending
        # before it sees the exit; the marker says it was sent.
        if [ "$cmd" = up ] && [ -f "$D/up-hup" ]; then
          : > "$D/up-hup-sent"
          kill -HUP "$PPID"
          /bin/sleep 0.3
        fi
        ;;
      down)
        awk -v p="$proj" '$2 != p' "$D/containers" > "$D/containers.new"
        mv "$D/containers.new" "$D/containers"
        ;;
      logs) cat "$D/iris-log" ;;
    esac
    ;;
esac
exit 0
EOS
for f in ssh rsync id sleep systemctl crontab resolve exposure curl docker; do chmod +x "$fake/$f"; done

# --- helpers ---

mode_of() { stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"; }
owner_of() { stat -c %U "$1" 2>/dev/null || stat -f %Su "$1"; }
sum_of() { shasum -a 256 "$1" 2>/dev/null | cut -d' ' -f1; }
first_line() { grep -n -m 1 -- "$2" "$1" | cut -d: -f1; }
ln_of() { first_line "$calls" "$1"; }
env_val() { sed -n "s/^$2=//p" "$1" | tail -n 1; }
tree_sum() { (cd "$1" && find . -type f | LC_ALL=C sort | while IFS= read -r f; do printf '%s %s\n' "$(shasum -a 256 "$f" | cut -d' ' -f1)" "$f"; done | shasum -a 256 | cut -d' ' -f1); }

# make_tree <dir> <version>: a stand-in release tree with the real deploy scripts and the stand-ins for what they run.
make_tree() {
  local t=$1 v=$2
  mkdir -p "$t/demo/caddy" "$t/demo/gateway" "$t/src" "$t/docker" "$t/web/dist" "$t/data/supplied" "$t/expected" "$t/release" "$t/python"
  cp "$root/demo/deploy-host.sh" "$root/demo/host-check.cron" "$root/demo/seed-volume.sh" "$root/demo/compose.yml" "$t/demo/"
  cp "$root/demo/caddy/Caddyfile" "$root/demo/caddy/broker-states.caddy" "$t/demo/caddy/"
  cp "$root/demo/gateway/Caddyfile" "$t/demo/gateway/"
  printf '<Module><Version>%s</Version></Module>\n' "$v" > "$t/module.xml"
  echo 'FROM scratch' > "$t/Dockerfile"
  echo 'services: {}' > "$t/docker-compose.yml"
  echo 'one' > "$t/src/a.cls"
  echo 'dist' > "$t/web/dist/index.html"
  echo 'x' > "$t/data/d.json"
  echo '{"files":[]}' > "$t/data/supplied/manifest.json"
  echo 'x' > "$t/expected/e.json"
  echo '0' > "$t/release/steps"
  echo 'x' > "$t/python/p.py"
  echo 'x' > "$t/docker/h.sh"
  cat > "$t/install.sh" <<'EOS'
#!/bin/sh
printf 'install.sh old=%s\n' "$(cat "$FAKE_DIR/oldstate" 2>/dev/null)" >> "$CALLS"
[ ! -f "$FAKE_DIR/install-term" ] || kill -TERM "$PPID"
rc=$(cat "$FAKE_DIR/install-rc" 2>/dev/null || echo 0)
if [ "$rc" = 0 ]; then
  printf 'cid1 %s iris running\n' "$(basename "$PWD" | tr 'A-Z' 'a-z')" >> "$FAKE_DIR/containers"
  echo "OcuDocket is ready."
else
  echo "the install failed"
fi
exit "$rc"
EOS
  cat > "$t/demo/host-check.sh" <<'EOS'
#!/bin/sh
printf 'host-check %s\n' "$*" >> "$CALLS"
mkdir -p demo/log demo/state
if [ "$1" = --install-now ]; then
  printf 'install-now lock=%s hold=%s crontab_lines=%s datasets=%s\n' "$(sed -n 1p demo/state/host-check.lock 2>/dev/null)" "$(sed -n 1p demo/state/update.hold 2>/dev/null)" \
    "$(grep -c 'host-check.sh' "$FAKE_DIR/crontab" 2>/dev/null)" "$(ls demo/dataset 2>/dev/null | tr '\n' ,)" >> "$CALLS"
  rc=$(cat "$FAKE_DIR/install-now-rc" 2>/dev/null || echo 0)
  # install-now-switches: the install wrote the new volume to the root .env (it switched) before it ended
  [ -f "$FAKE_DIR/install-now-switches" ] && echo 'DEMO_VOLUME=ocudocket_durable_20261206000000' >> .env
  # install-now-sleep: the install takes that many seconds after it switched; install-now-hold: it then waits while that file exists (at
  # most 60 s), so that a test decides when it ends; either way its process id is in the fake's state folder
  if [ -f "$FAKE_DIR/install-now-sleep" ] || [ -f "$FAKE_DIR/install-now-hold" ]; then
    echo "$$" > "$FAKE_DIR/install-now-pid"
    /bin/sleep "$(cat "$FAKE_DIR/install-now-sleep" 2>/dev/null || echo 0)"
    n=0
    while [ -f "$FAKE_DIR/install-now-hold" ] && [ "$n" -lt 600 ]; do
      /bin/sleep 0.1
      n=$((n + 1))
    done
  fi
  if [ "$rc" = 0 ]; then
    echo "2026-12-03T00:00:00Z installed volume=new earlier=old" >> demo/log/host-check.log
    echo "2026-12-03T00:00:00Z installed volume=new earlier=old"
  else
    echo "2026-12-03T00:00:00Z fell-back volume=old step=install" >> demo/log/host-check.log
    echo "2026-12-03T00:00:00Z fell-back volume=old step=install"
  fi
  exit "$rc"
fi
[ -f "$FAKE_DIR/hc-nopost" ] || echo "2026-12-03T00:00:00Z post-check heartbeat moved" >> demo/log/host-check.log
[ -f "$FAKE_DIR/alerts" ] && cp "$FAKE_DIR/alerts" demo/state/alerts.active
exit 0
EOS
  # The stand-in of demo/dataset.py: fetch <id> [<dir>] writes <dir>/upstream/f.csv (dataset-fetch-fails in the fake's state folder makes it
  # fail, and dataset-fetches counts the calls), check <id> [<dir>] passes when that file is there (dataset-check-fails makes it fail).
  cat > "$t/demo/dataset.py" <<'EOS'
import os, sys
open(os.environ["CALLS"], "a").write("dataset.py %s\n" % " ".join(sys.argv[1:]))
cmd, name = sys.argv[1], sys.argv[2]
where = sys.argv[3] if len(sys.argv) > 3 else "demo/dataset/%s" % name
state = os.environ.get("FAKE_DIR", "")
if cmd == "fetch":
    if os.path.exists(os.path.join(state, "dataset-fetch-fails")):
        print("FAIL %s: x.csv could not be fetched" % name)
        sys.exit(1)
    open(os.path.join(state, "dataset-fetches"), "a").write("%s\n" % where)
    os.makedirs(os.path.join(where, "upstream"), exist_ok=True)
    open(os.path.join(where, "upstream", "f.csv"), "w").write("a\n")
elif os.path.exists(os.path.join(state, "dataset-check-fails")) or not os.path.isfile(os.path.join(where, "upstream", "f.csv")):
    print("FAIL %s: f.csv does not match its sha256" % name)
    sys.exit(1)
print("PASS %s: 17 files match their sha256" % name)
EOS
  chmod +x "$t/install.sh" "$t/demo/host-check.sh" "$t/demo/deploy-host.sh"
}

# new_case <name>: a fresh fake host, an old project, a config and the state of the fake docker. Sets c, home, dep, calls, conf,
# fdir, old, tree.
ncase=0
new_case() {
  ncase=$((ncase + 1))
  c=$tmp/case-$ncase-$1
  mkdir -p "$c/home" "$c/state" "$c/oldproj/oldproj/site/sub"
  home=$c/home
  dep=$home/OcuDocket
  calls=$c/calls
  : > "$calls"
  conf=$c/deploy.conf
  fdir=$c/state
  old=$c/oldproj/oldproj
  tree=$c/tree
  make_tree "$tree" 0.3.0
  echo '<html>Coming soon</html>' > "$old/site/index.html"
  printf 'png-bytes-1' > "$old/site/logo.png"
  echo hidden > "$old/site/sub/inner.txt"
  echo 29.10.1 > "$fdir/engine"
  echo 5.8.1 > "$fdir/compose"
  : > "$fdir/volumes"
  : > "$fdir/containers"
  printf 'cidold1 /oldproj-caddy-1 unless-stopped\ncidold2 /other-1 no\n' > "$fdir/running"
  echo oldproj_caddy-data > "$fdir/oldvol"
  echo running > "$fdir/oldstate"
  mkdir -p "$fdir/vol/oldproj_caddy-data/caddy/certs"
  echo 'certificate bytes' > "$fdir/vol/oldproj_caddy-data/caddy/certs/demo.crt"
  echo oldproj_caddy-data >> "$fdir/volumes"
  echo 'iris log: the installer said no' > "$fdir/iris-log"
  printf 'host.test 192.0.2.7\ndemo.test 192.0.2.7\nalias.test 192.0.2.7\nwww.alias.test 192.0.2.7\n' > "$fdir/dns"
  cat > "$conf" <<EOT
# the deploy config of a test
DEMO_DEPLOY_HOST=deploy@host.test
DEMO_DEPLOY_OLD=$old
DEMO_SITE=demo.test
DEMO_ALIASES=alias.test www.alias.test
DEMO_WEATHER_UPSTREAM=https://weather.test
DEMO_WEATHER_PATH=/v1/forecast
DEMO_INSTALL_HOUR=4
EOT
}

# deploy <args...>: runs demo/deploy.sh --config $conf <args>; the output is in $out and the status in $rc. The fake resolver
# answers unless test_resolver is set and empty, which leaves the system resolver. deploy.sh starts with SIGHUP, SIGPIPE and SIGXFSZ at
# their defaults whatever the caller's dispositions (a caller under nohup ignores SIGHUP, and a shell cannot trap a signal that was
# ignored when it started); the launcher sets them and then runs deploy.sh in its own place.
hup_default='import os, signal, sys
for s in (signal.SIGHUP, signal.SIGPIPE, signal.SIGXFSZ):
    signal.signal(s, signal.SIG_DFL)
os.execvp(sys.argv[1], sys.argv[1:])'
deploy() {
  out=$(cd / && env PATH="$fake:$PATH" FAKE_DIR="$fdir" FAKE_HOME="$home" CALLS="$calls" TMPDIR="$tmp" DEMO_UPDATE_POLL=1 \
    DEMO_DEPLOY_TEST_RESOLVER="${test_resolver-$fake/resolve}" DEMO_DEPLOY_TEST_EXPOSURE="$fake/exposure" \
    python3 -I -c "$hup_default" bash "$root/demo/deploy.sh" --config "$conf" "$@" 2>&1 </dev/null)
  rc=$?
}
# host_step <step...>: runs deploy-host.sh in the fake host folder, as the deploy user.
host_step() {
  hout=$(cd "$dep" && env PATH="$fake:$PATH" FAKE_DIR="$fdir" HOME="$home" CALLS="$calls" bash demo/deploy-host.sh "$@" 2>&1 </dev/null)
  hrc=$?
}
# synced_sum <folder>: one hash of the files that the tree's copy owns (everything but the host-owned .env files, demo/home, demo/state,
# demo/log and demo/dataset).
synced_sum() {
  (cd "$1" && find . -type f ! -path './.env' ! -path './.env.*' ! -path './demo/.env' ! -path './demo/home/*' ! -path './demo/state/*' \
    ! -path './demo/log/*' ! -path './demo/dataset/*' | LC_ALL=C sort | while IFS= read -r f; do printf '%s %s\n' "$(shasum -a 256 "$f" | cut -d' ' -f1)" "$f"; done | shasum -a 256 | cut -d' ' -f1)
}
cron_lines() { grep -c 'demo/host-check.sh' "$fdir/crontab" 2>/dev/null; }
label_of() { sed -n 's/^label=//p' "$dep/demo/state/deploy.label"; }
digest_of() { sed -n 's/^digest=//p' "$dep/demo/state/deploy.label"; }
after_calls() { tail -n +$((n_before + 1)) "$calls" > "$c/calls-update"; }
not_in() { # not_in <file> <text>: the text does not occur in the file
  ! grep -qF -- "$2" "$1"
}

