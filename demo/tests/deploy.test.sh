#!/usr/bin/env bash
# The demo's deploy (Story 18.2) on a real local stack: demo/deploy.sh runs against this machine as the "host". A fake ssh runs
# each command here with HOME set to a scratch home (Docker keeps its own configuration through DOCKER_CONFIG); real rsync runs over
# it; a fake crontab keeps the host check's line in a file, so the workstation's crontab is never touched. The deploy folder is
# ocd-epic18-deploy-<random>, the "old" project (a Caddy that serves a page and an image on the test's own ports, with a marker file
# in its /data volume) is ocd-epic18-old-<random>. The release tree is assembled once from the working tree and handed over with
# --from; the host copy of the dataset is primed from the host's test cache, as demo/tests/host-check.test.sh daily does.
#
#   bash demo/tests/deploy.test.sh up         a first deploy, then a second one with the same package
#   bash demo/tests/deploy.test.sh rollback   a first deploy whose ./install.sh fails (an invalid OCUDOCKET_AS_OF in the root .env)
#   bash demo/tests/deploy.test.sh update     a first deploy, then `deploy.sh update` with a changed class (Story 18.8, DW-114)
#   bash demo/tests/deploy.test.sh update-fallback   the same with a class that does not compile
#   bash demo/tests/deploy.test.sh update-drop   `deploy.sh update` whose ssh session drops during the install (Story 18.11, DW-333)
#   bash demo/tests/deploy.test.sh update-dataset   `deploy.sh update` with a re-serialized dataset manifest (Story 18.11, DW-332)
#
# up:
#   1. the first deploy exits 0, runs ./install.sh unchanged on a volume seeded from the host copy, and passes its own exposure check
#      (against the proxy's local certificate);
#   2. only the new project's caddy publishes the test's ports, the old project's containers are exited and its volume and folder
#      are there, the instance publishes no port and sits on one internal network with no default route;
#   3. GET / through the new proxy serves the old project's page with Cache-Control: no-cache and no gate, and its image beside it, and
#      the old site folder is unchanged; /ocudocket/ is gated; the new caddy-data volume holds the old volume's marker;
#   4. the instance is healthy with the demo setting on, its fetched folder holds the 17 files, the browser spec gate.spec.mjs passes
#      (the gate, "Enter the demo", Sam's screen) against the deployed base;
#   5. demo/.env and the root .env are mode 600 and owned by the running user, the three secrets have their shapes, DEMO_GATE is on,
#      the host check ran and logged post-check with no alert active, the crontab holds one line for the folder, the label and its
#      digest are written, and no generated secret is in the output, the deploy log or the host-check log;
#   6. a second deploy with the same package runs no install: the instance's container and volume are unchanged, caddy and gateway
#      restarted, the secrets, demo/home, demo/dataset and the host-check log are as they were, and its exposure check passes.
# rollback:
#   the deploy exits 1; the iris log is saved with mode 600; the new project has no container; the durable volume this run created
#   is gone; the old project runs again and serves / on the test's port; its marker is still in its volume; deploy.log has rollback.
# update:
#   the first deploy exits 0; one class of the tree gets a new comment line; `update` exits 0, installs on a new volume (the instance
#   mounts it, the root .env names it, the earlier volume is gone), runs the new image (its id differs and the class's description holds
#   the new line), writes the new digest as the label, leaves one host-check line in the crontab, no hold file, no lock and no copy,
#   restarts caddy and gateway, passes its exposure check, and the instance is healthy. The seconds of each step, the size of /durable
#   and the free space are printed on the DEPLOY line.
# update-fallback:
#   the tree gets a class that does not compile; `update` exits 1 with one line that names the step install; the instance mounts the
#   earlier volume again and runs the earlier image (the id and the project's image tag), the new volume is gone, the folder's
#   synced files are as before, the label is the first one, one host-check line is in the crontab, no hold file, lock or copy remains,
#   the host check raised ALERT install, and the instance is healthy and serves.
# update-drop:
#   the update's runner is detached on the host: a fake ssh exits 255 on the first follow call that sees the install step, `deploy.sh`
#   exits 2 and says the session dropped, the runner finishes the update by itself, the next `deploy.sh update` reports it done and runs
#   the exposure check, and the four services run; the instance mounts the new volume, runs the new image and the label holds the new digest.
# update-dataset:
#   the release tree's dataset manifest is re-serialized (the same files, a new sha256) and the update runs with no route to the network
#   for the host's tools: `dataset changed` is logged, the new copy demo/dataset/<id>.<sha12> is made from the earlier one, the install runs
#   while both copies exist and the earlier one is as it was, only the new copy is left after the update, the instance on the new volume
#   holds the 17 files, and no alert is active.
# Each part removes only its own two projects, their volumes, networks and built image, checks that nothing of them is left, and prints
# one DEPLOY line with the seconds of each step. Needs Docker with Compose, rsync, curl, python3, git, node and web/node_modules (npm
# ci --ignore-scripts in web/) with Chromium for Playwright (the up part); takes several minutes. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
part=${1:-}
case $part in
  up | rollback | update | update-fallback | update-drop | update-dataset) ;;
  *)
    echo "usage: bash demo/tests/deploy.test.sh up|rollback|update|update-fallback|update-drop|update-dataset" >&2
    exit 2
    ;;
esac
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-deploytest.XXXXXX") || exit 1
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
. "$root/demo/tests/overlay.sh"

unset COMPOSE_FILE COMPOSE_PROJECT_NAME OCUDOCKET_WEB_PORT DEMO_VOLUME
for need in docker curl python3 git rsync; do
  command -v "$need" >/dev/null 2>&1 || { echo "FAIL $need is not available"; exit 1; }
done
if [ "$part" = up ] || [ "$part" = update ] || [ "$part" = update-fallback ]; then
  command -v node >/dev/null 2>&1 || { echo "FAIL node is not available"; exit 1; }
  [ -x "$root/web/node_modules/.bin/playwright" ] || { echo "FAIL web/node_modules is not installed: run npm ci --ignore-scripts in web/"; exit 1; }
fi

rnd=$(secret 6 | tr 'A-Z' 'a-z')
depname=ocd-epic18-deploy-$rnd
oldname=ocd-epic18-old-$rnd
real_home=$HOME
docker_config=${DOCKER_CONFIG:-$real_home/.docker}
home=$tmp/home
dep=$home/$depname
oldp=$tmp/old/$oldname
tree=$tmp/tree
fake=$tmp/fake
conf=$tmp/deploy.conf
mkdir -p "$home" "$dep" "$oldp/site" "$fake"

mode_of() { stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"; }
owner_of() { stat -c %U "$1" 2>/dev/null || stat -f %Su "$1"; }
env_val() { sed -n "s/^$2=//p" "$1" | tail -n 1; }
tree_sum() { (cd "$1" && find . -type f | LC_ALL=C sort | while IFS= read -r f; do printf '%s %s\n' "$(shasum -a 256 "$f" | cut -d' ' -f1)" "$f"; done | shasum -a 256 | cut -d' ' -f1); }
net_gone() { [ -z "$(docker network ls -q --filter "label=com.docker.compose.project=$1")" ]; }
# superset_secrets: the host's three Superset secrets (64 hexadecimal characters each; they are in the root .env only).
superset_secrets() { for n in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do env_val "$dep/.env" "$n"; done; }
# four_running: iris, superset, caddy and gateway run, and Superset publishes no port and sits on the one internal network (Story 18.10).
four_running() {
  local up sid nets
  up=$(cd "$dep" && docker compose ps --format '{{.Service}} {{.State}}' </dev/null | sort | tr '\n' ' ')
  sid=$(cd "$dep" && docker compose ps -q superset </dev/null)
  nets=$(docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$sid" 2>/dev/null)
  [ "$up" = "caddy running gateway running iris running superset running " ] && [ -n "$sid" ] && [ -z "$(docker port "$sid" 2>/dev/null)" ] \
    && [ "$(printf '%s' "$nets" | wc -w | tr -d ' ')" = 1 ] && [ "$(docker network inspect -f '{{.Internal}}' $nets)" = true ]
}

cleanup() {
  local p net v
  if [ -f "$dep/docker-compose.yml" ] && [ -f "$dep/demo/.env" ]; then (cd "$dep" && DOCKER_CONFIG=$docker_config docker compose down -v --rmi local >/dev/null 2>&1 </dev/null); fi
  if [ -f "$oldp/compose.yml" ]; then (cd "$oldp" && docker compose down -v >/dev/null 2>&1 </dev/null); fi
  for p in "$depname" "$oldname"; do
    for net in $(docker network ls -q --filter "label=com.docker.compose.project=$p"); do docker network rm "$net" >/dev/null 2>&1; done
    for v in $(docker volume ls -q --filter "label=com.docker.compose.project=$p"); do docker volume rm "$v" >/dev/null 2>&1; done
  done
  if [ -n "${tmp:-}" ] && [ -d "$tmp" ]; then rm -rf -- "$tmp"; fi
}
trap cleanup EXIT

# --- the fakes: ssh runs here, crontab keeps its file in the scratch folder ---

# OCD_SSH_LOG: each remote command is appended to that file. OCD_DEP, with OCD_SNAP and OCD_DROP: the first follow call that sees the
# install step writes the listing and the file sums of demo/dataset/ to OCD_SNAP, and the first one that sees it exits 255 (the session
# drops). OCD_OFFLINE: the update's runner starts with a proxy that refuses every connection, so that no fetch can succeed.
cat > "$fake/ssh" <<'EOS'
#!/bin/sh
while [ $# -gt 0 ]; do
  case $1 in
    -o | -i | -l | -p) shift 2 ;;
    -*) shift ;;
    *) break ;;
  esac
done
shift
if [ -n "${OCD_SSH_LOG:-}" ]; then printf '%s\n' "$*" >> "$OCD_SSH_LOG"; fi
case "$*" in
  *update-follow*)
    if [ -n "${OCD_DEP:-}" ] && grep -qx 'step=install' "$OCD_DEP/demo/state/update.run" 2>/dev/null; then
      if [ -n "${OCD_SNAP:-}" ] && [ ! -e "$OCD_SNAP" ]; then
        (cd "$OCD_DEP/demo/dataset" && ls > "$OCD_SNAP.ls" && find . -type f | LC_ALL=C sort | while IFS= read -r f; do printf '%s %s\n' "$(shasum -a 256 "$f" | cut -d' ' -f1)" "$f"; done > "$OCD_SNAP")
      fi
      if [ -n "${OCD_DROP:-}" ] && [ ! -e "$OCD_DROP" ]; then : > "$OCD_DROP"; exit 255; fi
    fi
    ;;
  *update-start*)
    if [ -n "${OCD_OFFLINE:-}" ]; then export https_proxy=http://127.0.0.1:1 HTTPS_PROXY=http://127.0.0.1:1; fi
    ;;
esac
cd "$FAKE_HOME" || exit 1
HOME=$FAKE_HOME exec /bin/sh -c "$*"
EOS
cat > "$fake/crontab" <<'EOS'
#!/bin/sh
if [ "$1" = -l ]; then
  [ -f "$FAKE_CRON" ] || { echo "no crontab for tester" >&2; exit 1; }
  cat "$FAKE_CRON"
  exit 0
fi
cp "$1" "$FAKE_CRON"
EOS
cat > "$fake/resolve" <<'EOS'
#!/bin/sh
echo 127.0.0.1
EOS
chmod +x "$fake/ssh" "$fake/crontab" "$fake/resolve"

http_port=$(free_port)
https_port=$(free_port)
if [ -z "$http_port" ] || [ -z "$https_port" ] || [ "$http_port" = "$https_port" ]; then
  echo "FAIL no free port"
  exit 1
fi
base=https://localhost:$https_port

# --- the release tree, once ---

t0=$SECONDS
idx=$tmp/index
src_tree=$(cd "$root" && GIT_INDEX_FILE=$idx sh -c 'git read-tree HEAD && git add -A && git write-tree') || src_tree=""
if [ -z "$src_tree" ] || ! bash "$root/ci/release-tree.sh" "$tree" --ref "$src_tree" >"$tmp/tree.out" 2>&1; then
  echo "FAIL the release tree could not be assembled from the working tree: $(tail -n 3 "$tmp/tree.out" 2>/dev/null)"
  exit 1
fi
tree_s=$((SECONDS - t0))

# The host copy of the dataset: primed from the host's test cache; the dataset step then fetches what is missing.
commit=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["source"]["commit"])' "$tree/data/supplied/manifest.json")
cache=${OCD_DATASET_CACHE:-${XDG_CACHE_HOME:-$real_home/.cache}/ocudocket/dataset}/$commit/upstream
manifest12=$(shasum -a 256 "$tree/data/supplied/manifest.json" | cut -c1-12)
if [ -d "$cache" ]; then
  mkdir -p "$dep/demo/dataset/supplied.$manifest12"
  cp -R "$cache" "$dep/demo/dataset/supplied.$manifest12/upstream"
fi

# --- the old project: a Caddy with a page, an image and a marker in its /data volume ---

printf '<html><body>Coming soon %s</body></html>\n' "$rnd" > "$oldp/site/index.html"
printf 'png-like-bytes-%s' "$rnd" > "$oldp/site/logo.png"
cat > "$oldp/Caddyfile" <<'EOS'
{
	admin off
	auto_https off
}
:80 {
	root * /srv/site
	header Cache-Control no-cache
	file_server
}
EOS
cat > "$oldp/compose.yml" <<'EOS'
services:
  caddy:
    image: caddy:2.11.9
    restart: unless-stopped
    ports:
      - "127.0.0.1:${OLD_HTTP}:80"
      - "127.0.0.1:${OLD_HTTPS}:443"
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - ./site:/srv/site:ro
      - caddy-data:/data
volumes:
  caddy-data:
EOS
printf 'OLD_HTTP=%s\nOLD_HTTPS=%s\n' "$http_port" "$https_port" > "$oldp/.env"
marker=marker-$rnd
if (cd "$oldp" && docker compose up -d >"$tmp/old-up.log" 2>&1 </dev/null) && (cd "$oldp" && docker compose exec -T caddy sh -c "echo $marker > /data/marker.txt" </dev/null); then
  pass "the old project ($oldname) serves on the test's ports, with a marker in its /data volume"
else
  fail "the old project did not start: $(tail -n 3 "$tmp/old-up.log")"
  exit 1
fi
old_sum=$(tree_sum "$oldp/site")
old_volume=$(docker volume ls -q --filter "label=com.docker.compose.project=$oldname" | grep caddy-data)

# --- the deploy config ---

cat > "$conf" <<EOT
DEMO_DEPLOY_HOST=deploy@localhost
DEMO_DEPLOY_DIR=$depname
DEMO_DEPLOY_OLD=$oldp
DEMO_DEPLOY_BASE=$base/
DEMO_DEPLOY_INSECURE=1
DEMO_SITE=localhost
DEMO_ALIASES=www.localhost
DEMO_WEATHER_UPSTREAM=http://weather-stub:8080
DEMO_WEATHER_PATH=/zz-forecast
DEMO_BIND=127.0.0.1
DEMO_HTTP_PORT=$http_port
DEMO_HTTPS_PORT=$https_port
OCUDOCKET_WEATHER_SOURCE=http://gateway:8090/zz-forecast
EOT
# the stand-in weather source is part of the test's overlay; the deploy keeps a COMPOSE_FILE that already names the overlay
printf 'COMPOSE_FILE=docker-compose.yml:demo/compose.yml:demo/tests/stub-weather.yml\n' > "$dep/.env"
if [ "$part" = rollback ]; then printf 'OCUDOCKET_AS_OF=not-a-date\n' >> "$dep/.env"; fi

# run_deploy <output file> [subcommand]: the deploy, from this working tree's script, against the fake host (up when none is given).
deploy_env=""
run_deploy() {
  # shellcheck disable=SC2086
  env $deploy_env PATH="$fake:$PATH" FAKE_HOME="$home" FAKE_CRON="$tmp/crontab" DOCKER_CONFIG="$docker_config" TMPDIR="$tmp" \
    DEMO_DEPLOY_TEST_RESOLVER="$fake/resolve" \
    bash "$root/demo/deploy.sh" --config "$conf" --from "$tree" "${2:-up}" > "$1" 2>&1 < /dev/null
}
step_secs() { sed -n "s/^\(deploy: \)\{0,1\}step $2 \([0-9]*\) s$/\2/p" "$1" | head -n 1; }
summary() {
  local f=$1 s line="" n
  for n in resolve preflight tree stage begin sync configure home dataset validate tag build seed certs install postcheck cron update label end proxy exposure; do
    s=$(step_secs "$f" "$n")
    [ -n "$s" ] && line="$line $n=$s"
  done
  printf '%s' "$line"
}
depproj=$depname

# =====================================================================================================================
# the first deploy
# =====================================================================================================================

t1=$SECONDS
run_deploy "$tmp/deploy1.out"
rc1=$?
deploy_s=$((SECONDS - t1))
if [ "$part" = rollback ]; then
  check "the deploy whose ./install.sh fails exits 1" test "$rc1" -eq 1
  check "the install's own message names the invalid OCUDOCKET_AS_OF" grep -q 'OCUDOCKET_AS_OF must be a date' "$tmp/deploy1.out"
  check "the iris log is saved with mode 600 and is not empty" bash -c '[ "$(stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1")" = 600 ] && [ -s "$1" ]' _ "$dep/demo/log/install-iris.log"
  check "AC 7: the old volume's marker was copied into the new caddy-data volume before the new caddy started (the install failed after it)" test "$(docker run --rm -v "${depproj}_caddy-data:/d:ro" caddy:2.11.9 cat /d/marker.txt </dev/null)" = "$marker"
  check "deploy.log says rollback" grep -q ' rollback ' "$dep/demo/log/deploy.log"
  check "the new project has no container left" test -z "$(docker ps -a -q --filter "label=com.docker.compose.project=$depproj")"
  check "the durable volume this run created is removed" test -z "$(docker volume ls -q --filter "name=${depproj}_durable")"
  check "the old project runs again" test "$(docker inspect -f '{{.State.Status}}' "$(cd "$oldp" && docker compose ps --all -q caddy </dev/null)")" = running
  tries=0
  hdr=""
  while [ "$tries" -lt 20 ]; do
    hdr=$(curl -s -m 20 -D - -o "$tmp/old-root.body" "http://127.0.0.1:$http_port/" | tr -d '\r')
    case $(printf '%s\n' "$hdr" | head -n 1) in *' 200'*) break ;; esac
    tries=$((tries + 1))
    sleep 1
  done
  check "the old project serves / on the test's port again" bash -c 'printf "%s\n" "$1" | head -n 1 | grep -q " 200" && printf "%s\n" "$1" | grep -qi "^cache-control: no-cache" && cmp -s "$2" "$3"' _ "$hdr" "$tmp/old-root.body" "$oldp/site/index.html"
  check "the old project's marker is still in its volume" test "$(docker run --rm -v "$old_volume:/d:ro" caddy:2.11.9 cat /d/marker.txt </dev/null)" = "$marker"
  check "the old site folder is unchanged" test "$(tree_sum "$oldp/site")" = "$old_sum"
  check "the host reads as first again" bash -c 'cd "$1" && env PATH="$2:$PATH" HOME="$3" DOCKER_CONFIG="$4" bash demo/deploy-host.sh state | grep -qx "state=first"' _ "$dep" "$fake" "$home" "$docker_config"
  gpw=$(env_val "$dep/demo/.env" DEMO_GATE_PASSWORD)
  rpw=$(env_val "$dep/.env" OCUDOCKET_PASSWORD)
  leaks=""
  for f in "$tmp/deploy1.out" "$dep/demo/log/deploy.log" "$dep/demo/log/install-iris.log"; do
    for s in "$gpw" "$rpw"; do [ -n "$s" ] && grep -qF -- "$s" "$f" && leaks="$leaks ${f##*/}"; done
  done
  check "no generated secret is in the output, deploy.log or the saved iris log" test -z "$leaks"
  echo "DEPLOY part=rollback tree=${tree_s}s deploy=${deploy_s}s steps:$(summary "$tmp/deploy1.out")"
elif [ "$part" = update ] || [ "$part" = update-fallback ] || [ "$part" = update-drop ] || [ "$part" = update-dataset ]; then
  check "the first deploy exits 0" test "$rc1" -eq 0
  if [ "$rc1" -ne 0 ]; then
    grep -v -i password "$tmp/deploy1.out" | grep -v '^FAIL\|^PASS' | tail -n 25
    (cd "$dep" && docker compose ps --all 2>&1 | tail -n 8; docker compose logs --no-color --tail 12 caddy 2>&1 | cut -c1-300) </dev/null
    exit 1
  fi
  hc=$dep/demo/log/host-check.log
  iris_id=$(cd "$dep" && docker compose ps -q iris </dev/null)
  gate_password=$(env_val "$dep/demo/.env" DEMO_GATE_PASSWORD)
  gate_cookie=$(env_val "$dep/demo/.env" DEMO_GATE_COOKIE)
  rpw=$(env_val "$dep/.env" OCUDOCKET_PASSWORD)
  mounted() { docker inspect -f '{{range .Mounts}}{{if eq .Destination "/durable"}}{{.Name}}{{end}}{{end}}' "$(cd "$dep" && docker compose ps --all -q iris </dev/null)" 2>/dev/null; }
  image_of() { docker inspect -f '{{.Image}}' "$(cd "$dep" && docker compose ps --all -q iris </dev/null)" 2>/dev/null; }
  tag_image() { docker image inspect -f '{{.Id}}' "${depname}-iris" 2>/dev/null; }
  synced_sum() {
    (cd "$dep" && find . -type f ! -path './.env' ! -path './.env.*' ! -path './demo/.env' ! -path './demo/home/*' ! -path './demo/state/*' \
      ! -path './demo/log/*' ! -path './demo/dataset/*' | LC_ALL=C sort | while IFS= read -r f; do printf '%s %s\n' "$(shasum -a 256 "$f" | cut -d' ' -f1)" "$f"; done | shasum -a 256 | cut -d' ' -f1)
  }
  volume_before=$(mounted)
  image_before=$(image_of)
  label_before=$(sed -n 's/^digest=//p' "$dep/demo/state/deploy.label")
  folder_before=$(synced_sum)
  check "before the update: the instance mounts a volume, runs an image and the label holds a digest" test -n "$volume_before" -a -n "$image_before" -a -n "$label_before"
  # the class that changes: a new description line (update), or a class that does not compile (update-fallback)
  marker_text="Update test marker $rnd."
  old_copy=$dep/demo/dataset/supplied.$manifest12
  if [ "$part" = update-dataset ]; then
    # the same files, another serialization: the manifest's bytes (and so its sha256) change and nothing else does
    python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); open(p,"w").write(json.dumps(d, separators=(",",":"), sort_keys=True)+"\n")' "$tree/data/supplied/manifest.json"
    new12=$(shasum -a 256 "$tree/data/supplied/manifest.json" | cut -c1-12)
    check "update-dataset: the re-serialized manifest has other bytes than the first one" test "$new12" != "$manifest12"
    old_sums=$(cd "$old_copy" && find . -type f | LC_ALL=C sort | while IFS= read -r f; do printf '%s %s\n' "$(shasum -a 256 "$f" | cut -d' ' -f1)" "./supplied.$manifest12/${f#./}"; done)
  elif [ "$part" != update-fallback ]; then
    { printf '/// %s\n' "$marker_text"; cat "$tree/src/OcuDocket/Ops/Figures.cls"; } > "$tmp/Figures.cls"
    cat "$tmp/Figures.cls" > "$tree/src/OcuDocket/Ops/Figures.cls"
  else
    printf 'Class OcuDocket.Ops.ZzBroken Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%Status\n{\n  Set x = = 1\n}\n\n}\n' > "$tree/src/OcuDocket/Ops/ZzBroken.cls"
  fi
  t3=$SECONDS
  case $part in
    update-drop)
      # the first run's session drops at the first follow call that sees the install; the runner goes on by itself
      deploy_env="OCD_SSH_LOG=$tmp/ssh.log OCD_DEP=$dep OCD_DROP=$tmp/dropped"
      run_deploy "$tmp/update.out" update
      rc_drop=$?
      deploy_env=""
      runner_pid=$(sed -n 's/^pid=//p' "$dep/demo/state/update.run" | head -n 1)
      check "update-drop: the dropped session exits 2 with one line that says the update continues on the host" bash -c '[ "$1" = 2 ] && [ "$(grep -c "^deploy: the session dropped; the update continues on the host" "$2")" = 1 ]' _ "$rc_drop" "$tmp/update.out"
      check "update-drop: the runner is alive after deploy.sh has gone, as deploy-host.sh update-run" bash -c 'kill -0 "$1" 2>/dev/null && ps -p "$1" -o args= | grep -q "deploy-host.sh update-run" && [ "$(sed -n "s/^result=//p" "$2/demo/state/update.run")" = running ]' _ "$runner_pid" "$dep"
      waited=0
      while [ "$waited" -lt 1500 ]; do
        case $(sed -n 's/^result=//p' "$dep/demo/state/update.run" | head -n 1) in done | fell-back | failed) break ;; esac
        sleep 5
        waited=$((waited + 5))
      done
      check "update-drop: the runner ends the update by itself with result done" test "$(sed -n 's/^result=//p' "$dep/demo/state/update.run" | head -n 1)" = done
      deploy_env="OCD_SSH_LOG=$tmp/ssh.log"
      run_deploy "$tmp/update2.out" update
      rc3=$?
      deploy_env=""
      check "update-drop: the next run reports the finished update and runs the exposure check, and starts no second update" bash -c '[ "$1" = 0 ] && grep -q "^deploy: step exposure " "$2" && grep -q "step end [0-9]* s" "$2" && [ "$(grep -c "update-start" "$3")" = 1 ]' _ "$rc3" "$tmp/update2.out" "$tmp/ssh.log"
      cat "$tmp/update2.out" >> "$tmp/update.out"
      ;;
    update-dataset)
      deploy_env="OCD_SSH_LOG=$tmp/ssh.log OCD_DEP=$dep OCD_SNAP=$tmp/ds-snap OCD_OFFLINE=1"
      run_deploy "$tmp/update.out" update
      rc3=$?
      deploy_env=""
      ;;
    *)
      run_deploy "$tmp/update.out" update
      rc3=$?
      ;;
  esac
  update_s=$((SECONDS - t3))
  if [ "$part" != update-fallback ]; then
    check "update: exit 0" test "$rc3" -eq 0
    if [ "$rc3" -ne 0 ]; then grep -v -i password "$tmp/update.out" | tail -n 25; fi
    volume_after=$(mounted)
    check "update: the instance mounts a new volume, which the root .env names, and the earlier volume is gone" bash -c '[ -n "$1" ] && [ "$1" != "$2" ] && grep -qx "DEMO_VOLUME=$1" "$3/.env" && ! docker volume inspect "$2" >/dev/null 2>&1' _ "$volume_after" "$volume_before" "$dep"
    check "update: the instance runs a new image, and the project's image tag names it" test "$(image_of)" != "$image_before" -a "$(image_of)" = "$(tag_image)"
    if [ "$part" != update-dataset ]; then
      desc=$(printf '%s\n' 'Write !,"RES ",##class(%Dictionary.ClassDefinition).%OpenId("OcuDocket.Ops.Figures").Description' 'Halt' | (cd "$dep" && docker compose exec -T iris iris session IRIS -U SC 2>/dev/null) | tr -d '\r' | sed -n 's/^RES //p')
      check "update: the new code serves: the class's description holds the new line" bash -c 'printf "%s" "$1" | grep -qF "$2"' _ "$desc" "$marker_text"
    fi
    check "update: the label's digest is the new package's, and the host-check log has installed" bash -c '[ -n "$2" ] && [ "$1" != "$2" ] && grep -q " installed volume=" "$3"' _ "$(sed -n 's/^digest=//p' "$dep/demo/state/deploy.label")" "$label_before" "$hc"
    check "update: the instance is healthy and no alert is active" bash -c '[ "$(cd "$1" && docker compose ps --all --format "{{.State}} {{.Health}}" iris </dev/null)" = "running healthy" ] && [ ! -s "$1/demo/state/alerts.active" ]' _ "$dep"
    check "update: the exposure check passed (the update ran it)" grep -q '^deploy: step exposure ' "$tmp/update.out"
    check "update: the four services run (iris, superset, caddy, gateway), and Superset publishes no port" four_running
    if [ "$part" = update-dataset ]; then
      files_now=$(cd "$dep" && docker compose exec -T iris sh -c 'ls /durable/iris/mgr/ocudocket/fetched/supplied/load 2>/dev/null | wc -l' </dev/null | tr -d ' \r')
      check "update-dataset: dataset changed is logged with the earlier and the new digest, once" bash -c '[ "$(grep -c " dataset changed $2 $3\$" "$1/demo/log/deploy.log")" = 1 ]' _ "$dep" "$manifest12" "$new12"
      check "update-dataset: the install ran while both copies existed, and the earlier copy was as it was (same file sums)" bash -c '
        [ "$(LC_ALL=C sort "$1.ls" | tr "\n" " ")" = "$(printf "%s\n" "supplied.$2" "supplied.$3" | LC_ALL=C sort | tr "\n" " ")" ] && [ "$(grep "/supplied.$2/" "$1" | LC_ALL=C sort)" = "$(printf "%s\n" "$4" | LC_ALL=C sort)" ]' _ "$tmp/ds-snap" "$manifest12" "$new12" "$old_sums"
      check "update-dataset: only the new copy is left after the update, and it holds the upstream files" bash -c '[ "$(ls "$1/demo/dataset" | tr "\n" " ")" = "supplied.$2 " ] && [ -d "$1/demo/dataset/supplied.$2/upstream" ]' _ "$dep" "$new12"
      check "update-dataset: no fetch was needed with no route to the network, the instance on the new volume holds the 17 files, and no alert is active" bash -c '[ "$1" = 17 ] && [ ! -s "$2/demo/state/alerts.active" ]' _ "$files_now" "$dep"
    fi
  else
    check "update-fallback: exit 1" test "$rc3" -eq 1
    check "update-fallback: one line names the step install" bash -c '[ "$(grep -c "^deploy: the update failed at step install[.]" "$1")" = 1 ]' _ "$tmp/update.out"
    check "update-fallback: the instance mounts the earlier volume and runs the earlier image, which the project's tag names again" test "$(mounted)" = "$volume_before" -a "$(image_of)" = "$image_before" -a "$(tag_image)" = "$image_before"
    check "update-fallback: the new volume is gone and the root .env names no volume" bash -c '[ "$(docker volume ls -q | grep -c "^$1_durable_")" = 0 ] && ! grep -q "^DEMO_VOLUME=" "$2/.env"' _ "$depname" "$dep"
    check "update-fallback: the folder's synced files are as before, and the broken class is not on the host" test "$(synced_sum)" = "$folder_before" -a ! -e "$dep/src/OcuDocket/Ops/ZzBroken.cls"
    check "update-fallback: the label is the first one" test "$(sed -n 's/^digest=//p' "$dep/demo/state/deploy.label")" = "$label_before"
    check "update-fallback: the four services run (iris, superset, caddy, gateway), and Superset publishes no port" four_running
    check "update-fallback: the host check raised ALERT install" grep -q ' ALERT install ' "$dep/demo/log/alerts.log"
    check "update-fallback: the instance is healthy and serves the status call" bash -c '[ "$(cd "$1" && docker compose ps --all --format "{{.State}} {{.Health}}" iris </dev/null)" = "running healthy" ] && [ "$(curl -sk -m 20 -o /dev/null -w "%{http_code}" -H "Cookie: ocudocket_gate=$3" "$2/ocudocket/api/v1/status")" = 401 ]' _ "$dep" "$base" "$gate_cookie"
  fi
  check "$part: one host-check line is in the crontab, and no hold file, lock or copy is left" bash -c '[ "$(grep -c "demo/host-check.sh" "$1")" = 1 ] && [ ! -e "$2/demo/state/update.hold" ] && [ ! -e "$2/demo/state/update-copy" ] && [ ! -e "$2/demo/state/update-copy.done" ] && [ ! -e "$2/demo/state/host-check.lock" ] && ! ps -ax -o args= | grep -q "[d]eploy-host.sh update-hold"' _ "$tmp/crontab" "$dep"
  leaks=""
  for f in "$tmp/update.out" "$dep/demo/log/deploy.log" "$dep/demo/log/update-run.log" "$hc"; do
    [ -f "$f" ] || continue
    for sec in "$gate_password" "$gate_cookie" "$rpw" $(superset_secrets); do [ -n "$sec" ] && grep -qF -- "$sec" "$f" && leaks="$leaks ${f##*/}"; done
  done
  check "$part: no generated secret is in the update's output, deploy.log or the host-check log" test -z "$leaks"
  durable_kb=$(cd "$dep" && docker compose exec -T iris du -sk /durable </dev/null 2>/dev/null | awk '{ print $1 }')
  free_mb=$(cd "$dep" && docker compose exec -T iris df -Pk /durable </dev/null 2>/dev/null | awk 'NR == 2 { print int($4 / 1024) }')
  echo "DEPLOY part=$part tree=${tree_s}s first=${deploy_s}s update=${update_s}s durable_kb=${durable_kb:-?} free_mb=${free_mb:-?} steps:$(summary "$tmp/update.out")"
else
  check "AC 8: the first deploy exits 0" test "$rc1" -eq 0
  if [ "$rc1" -ne 0 ]; then
    grep -v -i password "$tmp/deploy1.out" | tail -n 25
    exit 1
  fi
  hc=$dep/demo/log/host-check.log
  iris_id=$(cd "$dep" && docker compose ps -q iris </dev/null)

  # AC 4
  published=$(docker ps --filter "publish=$http_port" --format '{{.Names}}' | tr '\n' ' ')
  check "AC 4: only the new project's caddy publishes the test's ports" test "$published" = "${depname}-caddy-1 "
  old_id=$(cd "$oldp" && docker compose ps --all -q caddy </dev/null)
  check "AC 4: the old project's container is exited, not removed, and its volume and folder exist" bash -c '[ "$(docker inspect -f "{{.State.Status}}" "$1")" = exited ] && docker volume inspect "$2" >/dev/null 2>&1 && [ -f "$3/site/index.html" ]' _ "$old_id" "$old_volume" "$oldp"
  check "AC 4: iris publishes no port" test -z "$(docker port "$iris_id" 2>/dev/null)"
  nets=$(docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$iris_id")
  check "AC 4: iris sits on one network, and it is internal" bash -c '[ "$(printf "%s" "$1" | wc -w | tr -d " ")" = 1 ] && [ "$(docker network inspect -f "{{.Internal}}" $1)" = true ]' _ "$nets"

  # AC 6
  hdr=$(curl -sk -m 20 -D - -o "$tmp/root.body" "$base/" | tr -d '\r')
  check "AC 6: GET / serves the old project's page, no-cache, no gate" bash -c 'printf "%s\n" "$1" | head -n 1 | grep -q " 200" && printf "%s\n" "$1" | grep -qi "^cache-control: no-cache" && ! printf "%s\n" "$1" | grep -qi "^x-ocudocket-proxy:" && cmp -s "$2" "$3"' _ "$hdr" "$tmp/root.body" "$oldp/site/index.html"
  check "AC 6: its image is served beside it, byte for byte" bash -c 'curl -sk -m 20 -o "$1" "$2/logo.png" && cmp -s "$1" "$3/site/logo.png"' _ "$tmp/logo.body" "$base" "$oldp"
  check "AC 6: the old site folder is unchanged" test "$(tree_sum "$oldp/site")" = "$old_sum"
  gate_hdr=$(curl -sk -m 20 -D - -o /dev/null "$base/ocudocket/" | tr -d '\r')
  check "AC 8: /ocudocket/ is gated" bash -c 'printf "%s\n" "$1" | grep -qi "^x-ocudocket-proxy: gate"' _ "$gate_hdr"

  # AC 7
  check "AC 7: the new caddy-data volume holds the old volume's marker" test "$(docker run --rm -v "${depproj}_caddy-data:/d:ro" caddy:2.11.9 cat /d/marker.txt </dev/null)" = "$marker"

  # AC 8
  check "AC 8: the instance is healthy" test "$(cd "$dep" && docker compose ps --all --format '{{.State}} {{.Health}}' iris </dev/null)" = "running healthy"
  check "Story 18.10: the four services run (iris, superset, caddy, gateway), Superset publishes no port and is on the one internal network" four_running
  check "Story 18.10: the root .env holds COMPOSE_PROFILES=bi and the three Superset secrets (64 hexadecimal characters each), mode 600, and demo/.env holds none" bash -c '[ "$(sed -n "s/^COMPOSE_PROFILES=//p" "$1/.env")" = bi ] && [ "$(for n in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do sed -n "s/^$n=//p" "$1/.env"; done | grep -cE "^[0-9a-f]{64}$")" = 3 ] && ! grep -qE "SUPERSET|BI_PASSWORD" "$1/demo/.env" && [ "$(stat -c %a "$1/.env" 2>/dev/null || stat -f %Lp "$1/.env")" = 600 ]' _ "$dep"
  check "AC 8: the volume was seeded by the deploy and the root .env names none" bash -c '! grep -q "^DEMO_VOLUME=" "$1/.env" && docker volume inspect "$2_durable" >/dev/null 2>&1' _ "$dep" "$depproj"
  files=$(cd "$dep" && docker compose exec -T iris sh -c 'ls /durable/iris/mgr/ocudocket/fetched/supplied/load 2>/dev/null | wc -l' </dev/null | tr -d ' \r')
  check "AC 8: the fetched folder holds the 17 files, though the instance has no route to GitHub" test "$files" = 17
  gate_password=$(env_val "$dep/demo/.env" DEMO_GATE_PASSWORD)
  gate_cookie=$(env_val "$dep/demo/.env" DEMO_GATE_COOKIE)
  rpw=$(env_val "$dep/.env" OCUDOCKET_PASSWORD)
  cookie_hdr=$(curl -sk -m 20 -D - -o /dev/null -X POST -H "X-OcuDocket-Gate: $gate_password" "$base/_demo/gate" | tr -d '\r' | sed -n 's/^[Ss]et-[Cc]ookie: \(ocudocket_gate=[^;]*\);.*/\1/p' | head -n 1)
  signin=$(curl -sk -m 20 -H "Cookie: $cookie_hdr" "$base/ocudocket/sign-in.json")
  check "AC 8: the demo setting is on (sign-in.json names the shared account)" bash -c 'printf "%s" "$1" | python3 -I -c "import json,sys; d=json.load(sys.stdin); sys.exit(0 if d.get(\"demo\") is True and d.get(\"name\") else 1)"' _ "$signin"
  browser=$tmp/browser
  mkdir -p "$browser"
  cp "$root"/demo/tests/browser/*.spec.mjs "$root/demo/tests/browser/playwright.config.mjs" "$browser/"
  ln -s "$root/web/node_modules" "$browser/node_modules"
  if (cd "$browser" && OCD_DEMO_SPEC=gate.spec.mjs OCD_DEMO_PROXY_URL="$base" DEMO_GATE_PASSWORD="$gate_password" ./node_modules/.bin/playwright test -c playwright.config.mjs >"$tmp/browser.out" 2>&1 </dev/null); then
    pass "AC 8: the browser spec passes against the deployed base: $(grep -E '^ +[0-9]+ passed' "$tmp/browser.out" | tr -s ' ')"
  else
    fail "AC 8: the browser spec failed: $(grep -vi "$gate_password" "$tmp/browser.out" | tail -n 20 | tr '\n' ' ' | cut -c1-1200)"
  fi

  # AC 5
  check "AC 5: demo/.env, the root .env and deploy.log are mode 600 and owned by the running user" bash -c '
    for f in "$1/demo/.env" "$1/.env" "$1/demo/log/deploy.log"; do [ "$(stat -c %a "$f" 2>/dev/null || stat -f %Lp "$f")" = 600 ] && [ "$(stat -c %U "$f" 2>/dev/null || stat -f %Su "$f")" = "$(id -un)" ] || exit 1; done' _ "$dep"
  check "AC 5: the three secrets have their shapes and the gate is on" bash -c '
    printf "%s" "$1" | grep -qE "^[A-Za-z0-9]{24}$" && printf "%s" "$2" | grep -qE "^[A-Za-z0-9]{40}$" && printf "%s" "$3" | grep -qE "^[A-Za-z0-9]{24}$" && grep -qx "DEMO_GATE=on" "$4/demo/.env"' _ "$gate_password" "$gate_cookie" "$rpw" "$dep"

  # AC 10
  check "AC 10: the host check ran and logged post-check, and no alert is active" bash -c 'grep -q " post-check " "$1" && [ ! -s "$2/demo/state/alerts.active" ]' _ "$hc" "$dep"
  check "AC 10: the crontab holds exactly one host-check line, for the deploy folder" bash -c '[ "$(grep -c "demo/host-check.sh" "$1")" = 1 ] && grep -qF "cd \"\$HOME/$2\" && bash demo/host-check.sh" "$1"' _ "$tmp/crontab" "$depname"
  check "AC 12: the label and its digest are written" bash -c 'sed -n 1p "$1/demo/state/deploy.label" | grep -q "^label=.*-pre.local$" && sed -n 3p "$1/demo/state/deploy.label" | grep -qE "^digest=[0-9a-f]{64}$"' _ "$dep"
  leaks=""
  for f in "$tmp/deploy1.out" "$dep/demo/log/deploy.log" "$hc"; do
    for s in "$gate_password" "$gate_cookie" "$rpw" $(superset_secrets); do [ -n "$s" ] && grep -qF -- "$s" "$f" && leaks="$leaks ${f##*/}"; done
  done
  check "AC 5: no generated secret is in the deploy output, deploy.log or the host-check log" test -z "$leaks"
  iris_started=$(docker inspect -f '{{.State.StartedAt}}' "$iris_id")
  caddy_id=$(cd "$dep" && docker compose ps -q caddy </dev/null)
  gateway_id=$(cd "$dep" && docker compose ps -q gateway </dev/null)
  caddy_started=$(docker inspect -f '{{.State.StartedAt}}' "$caddy_id")
  gateway_started=$(docker inspect -f '{{.State.StartedAt}}' "$gateway_id")
  volume_mounted=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/durable"}}{{.Name}}{{end}}{{end}}' "$iris_id")
  home_sum=$(tree_sum "$dep/demo/home")
  data_sum=$(tree_sum "$dep/demo/dataset")
  hc_sum=$(shasum -a 256 "$hc" | cut -d' ' -f1)

  # AC 11: the second deploy
  sleep 2
  t2=$SECONDS
  run_deploy "$tmp/deploy2.out"
  rc2=$?
  second_s=$((SECONDS - t2))
  check "AC 11: the second deploy (same package) exits 0, with its exposure check" test "$rc2" -eq 0
  if [ "$rc2" -ne 0 ]; then grep -v -i password "$tmp/deploy2.out" | tail -n 15; fi
  check "AC 11: no install ran: the instance's container, start time and volume are unchanged" test "$(cd "$dep" && docker compose ps -q iris </dev/null)" = "$iris_id" -a "$(docker inspect -f '{{.State.StartedAt}}' "$iris_id")" = "$iris_started" -a "$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/durable"}}{{.Name}}{{end}}{{end}}' "$iris_id")" = "$volume_mounted"
  check "AC 11: caddy and gateway were restarted" test "$(docker inspect -f '{{.State.StartedAt}}' "$caddy_id")" != "$caddy_started" -a "$(docker inspect -f '{{.State.StartedAt}}' "$gateway_id")" != "$gateway_started"
  check "AC 11: the secrets are unchanged" test "$(env_val "$dep/demo/.env" DEMO_GATE_PASSWORD)" = "$gate_password" -a "$(env_val "$dep/demo/.env" DEMO_GATE_COOKIE)" = "$gate_cookie" -a "$(env_val "$dep/.env" OCUDOCKET_PASSWORD)" = "$rpw"
  check "AC 11: demo/home, demo/dataset and the host-check log are as they were" test "$(tree_sum "$dep/demo/home")" = "$home_sum" -a "$(tree_sum "$dep/demo/dataset")" = "$data_sum" -a "$(shasum -a 256 "$hc" | cut -d' ' -f1)" = "$hc_sum"
  check "AC 10: the second deploy added no crontab line" test "$(grep -c 'demo/host-check.sh' "$tmp/crontab")" = 1
  check "AC 11: the instance is still healthy and the gate page still answers" bash -c '[ "$(cd "$1" && docker compose ps --all --format "{{.State}} {{.Health}}" iris </dev/null)" = "running healthy" ] && curl -sk -m 20 -o /dev/null -w "%{http_code}" "$2/" | grep -qx 200' _ "$dep" "$base"
  leaks=""
  for f in "$tmp/deploy2.out" "$dep/demo/log/deploy.log"; do
    for s in "$gate_password" "$gate_cookie" "$rpw" $(superset_secrets); do [ -n "$s" ] && grep -qF -- "$s" "$f" && leaks="$leaks ${f##*/}"; done
  done
  check "AC 5: no generated secret is in the second deploy's output or in deploy.log" test -z "$leaks"
  host_secs="$(grep -E '^step (build|seed|certs|install) [0-9]+ s$' "$tmp/deploy1.out" | awk '{ printf "%s=%s ", $2, $3 }')"
  echo "DEPLOY part=up tree=${tree_s}s first=${deploy_s}s second=${second_s}s steps:$(summary "$tmp/deploy1.out") host: ${host_secs}"
fi

# =====================================================================================================================
# teardown: only this test's two projects
# =====================================================================================================================

if [ -f "$dep/docker-compose.yml" ] && [ -f "$dep/demo/.env" ]; then (cd "$dep" && DOCKER_CONFIG=$docker_config docker compose down -v --rmi local >/dev/null 2>&1 </dev/null); fi
(cd "$oldp" && docker compose down -v >/dev/null 2>&1 </dev/null)
for p in "$depname" "$oldname"; do
  for net in $(docker network ls -q --filter "label=com.docker.compose.project=$p"); do docker network rm "$net" >/dev/null 2>&1; done
  for v in $(docker volume ls -q --filter "label=com.docker.compose.project=$p"); do docker volume rm "$v" >/dev/null 2>&1; done
done
left_c=$(docker ps -a -q --filter "name=ocd-epic18-.*-$rnd" | wc -l | tr -d ' ')
left_c2=$( { docker ps -a -q --filter "label=com.docker.compose.project=$depname"; docker ps -a -q --filter "label=com.docker.compose.project=$oldname"; } | wc -l | tr -d ' ')
left_v=$(docker volume ls -q | grep -c "ocd-epic18-.*-$rnd")
left_n=$(docker network ls -q --filter "label=com.docker.compose.project=$depname" | wc -l | tr -d ' ')
left_n2=$(docker network ls -q --filter "label=com.docker.compose.project=$oldname" | wc -l | tr -d ' ')
left_i=$(docker images -q "${depname}-iris" | wc -l | tr -d ' ')
if [ "$left_c" = 0 ] && [ "$left_c2" = 0 ] && [ "$left_v" = 0 ] && [ "$left_n" = 0 ] && [ "$left_n2" = 0 ] && [ "$left_i" = 0 ]; then
  pass "teardown: no container, volume, network or image of $depname and $oldname remains"
else
  fail "teardown left $left_c containers, $left_v volumes, $left_n+$left_n2 networks, $left_i images"
fi

[ "$fails" -eq 0 ]
