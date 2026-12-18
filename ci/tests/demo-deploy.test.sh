#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.2): demo/deploy.sh and demo/deploy-host.sh against a fake ssh that runs the command on this machine
# in a fake host home, a fake docker that keeps its state in files, and fakes for crontab, curl, id, sleep, systemctl and the exposure
# check. rsync is the real one, run over the fake ssh through a wrapper that logs its arguments. Every fake appends one line to
# one call log, so the order of the steps is read from that log. Pins:
#   - the first deploy (AC 2 to 8, 10, 12): the steps in order (preflight, rsync, configure, home, dataset, validate, build,
#     seed, create, certificates, stop of the old project, ./install.sh, post-check, cron, label, exposure), each ssh call with
#     BatchMode=yes, no prompt, the versions printed, the old project stopped before ./install.sh and never removed, the seed on
#     <project>_durable from the host copy, the old project's /data copied byte for byte into an empty caddy-data volume and a
#     non-empty one never overwritten, the old site's files in demo/home/, one crontab line with the other lines kept, the label
#     and the digest, the excluded paths of the rsync, and no generated secret in any output or log;
#   - configure twice (AC 5): modes 600, the owner, the three secret shapes, the secrets unchanged by the second run, DEMO_GATE=off
#     left as it is, DEMO_GATE=on written when absent, the lines the host owns kept;
#   - the matrix: a name that does not resolve (no ssh call), an old Engine or Compose (the preflight only), an install that fails
#     (the iris log saved with mode 600, the new project down, only the created volume removed, the old project started again,
#     rollback logged), a seed that fails, a re-run with the same package (no install, the container untouched, the proxy and the
#     gateway restarted, host-owned files kept), a re-run with another package (refused, the host unchanged), an unclear state;
#   - the edges: the system resolver itself (localhost and address literals), a deploy host whose address does not resolve, a running
#     host with no label (refused with the label command), a dropped ssh session during ./install.sh (the output closed: the install
#     and its rollback still end), a rollback whose volume removal fails, an old project that was already stopped (never started), a
#     first deploy into a folder with files no deploy wrote (refused) or with host-owned paths only (goes on), a symbolic link in
#     the old site (not copied), a folder name with a leading _, caddy's validate output (only in demo/log/validate.log);
#   - the config: an unknown name, a DEMO_GATE* name, OCUDOCKET_PASSWORD, a DEMO_DEPLOY_DIR with a part that starts with . and a
#     DEMO_DEPLOY_OLD that ends with / or /. are refused before any ssh call, and both scripts refuse root before they write anything;
# Needs bash, git, python3, rsync and the standard tools; no Docker, no network. Prints one PASS or FAIL line per case.
# The file is one of three that share demo-deploy-lib.sh: demo-deploy.test.sh (sections 1 to 4), demo-deploy-checks.test.sh (sections 5 and 6)
# and demo-deploy-update.test.sh (the update subcommand).
set -u

. "$(cd "$(dirname "$0")" && pwd)/demo-deploy-lib.sh"

# =====================================================================================================================
# 1. The first deploy
# =====================================================================================================================

new_case first
printf '0 5 * * * /usr/local/bin/other-job\n' > "$fdir/crontab"
old_sum=$(tree_sum "$old")
deploy --from "$tree" up
check "the first deploy exits 0" test "$rc" -eq 0
if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 8; fi

order_ok=1
prev=0
for pat in 'bash -s -- preflight' '^rsync ' 'deploy-host.sh configure' 'deploy-host.sh home' 'deploy-host.sh dataset' '^dataset.py fetch' \
  'docker run .*caddy validate' 'docker compose build iris' 'docker compose run .*--after /opt/demo/seed-volume.sh' 'docker compose create' \
  'docker run .*:/from:ro' 'docker compose --project-directory .* stop' '^install.sh' '^host-check' '^crontab-write' 'deploy-host.sh label' \
  '^curl proxy-wait' 'deploy-host.sh secret DEMO_GATE_PASSWORD' '^exposure'; do
  n=$(ln_of "$pat")
  if [ -z "$n" ] || [ "$n" -le "$prev" ]; then
    order_ok=0
    echo "  out of order or missing: $pat (line ${n:-none}, after line $prev)"
  fi
  [ -n "$n" ] && prev=$n
done
check "the steps run in order: preflight, rsync, configure, home, dataset, validate, build, seed, create, certificates, stop old, install, post-check, cron, label, the proxy's answer, exposure" test "$order_ok" = 1
check "AC 2: every ssh call is given BatchMode=yes, and rsync's ssh is too" test "$(grep -c '^ssh ' "$calls")" -gt 10 -a "$(grep '^ssh ' "$calls" | grep -vc 'BatchMode=yes')" = 0 -a "$(grep '^rsync ' "$calls" | grep -c 'BatchMode=yes')" = 1
check "AC 2: no call asks for a password or runs as root or with sudo" not_in "$calls" sudo
check "AC 3: the Engine and Compose versions are printed" bash -c 'printf "%s\n" "$1" | grep -qx "engine=29.10.1" && printf "%s\n" "$1" | grep -qx "compose=5.8.1"' _ "$out"
check "AC 4: the old project is stopped before ./install.sh starts the new caddy" grep -qx 'install.sh old=exited' "$calls"
check "AC 4: the old project is never removed (no down, no rm, no volume removal)" bash -c '! grep -E "project-directory .* (down|rm)|volume-removed|docker rm|docker stop|docker kill" "$1"' _ "$calls"
check "AC 4: its folder and its volume still exist" test -f "$old/site/index.html" -a -f "$fdir/vol/oldproj_caddy-data/caddy/certs/demo.crt"
check "AC 4: the old project's containers stay (stopped), not removed" grep -qx 'exited' "$fdir/oldstate"
seed_line=$(grep 'docker compose run' "$calls" | head -n 1)
manifest12=$(sum_of "$tree/data/supplied/manifest.json" | cut -c1-12)
check "AC 8: the seed runs on ocudocket_durable from the host copy named by the manifest's digest, read-only mounts, the seed script as --after" bash -c '
  l=$1
  case $l in *"@DEMO_VOLUME=ocudocket_durable"*) ;; *) exit 1;; esac
  case $l in *"--name ocudocket_durable_seed"*) ;; *) exit 1;; esac
  case $l in *"-e DEMO_DATASET_ID=supplied"*) ;; *) exit 1;; esac
  case $l in *"/demo/dataset/supplied.$2/upstream:/opt/demo/upstream:ro"*) ;; *) exit 1;; esac
  case $l in *"/demo/seed-volume.sh:/opt/demo/seed-volume.sh:ro"*) ;; *) exit 1;; esac
  case $l in *"--after /opt/demo/seed-volume.sh"*) ;; *) exit 1;; esac' _ "$seed_line" "$manifest12"
check "AC 8: ./install.sh runs once, from the deploy folder, after the seed and the create" test "$(grep -c '^install.sh' "$calls")" = 1
check "AC 8: the deploy writes the volume name nowhere in the root .env" bash -c '! grep -q "^DEMO_VOLUME=" "$1/.env"' _ "$dep"
check "AC 6: the old site's top-level files are in demo/home/, as 644, and the old folder is unchanged" bash -c '
  [ "$(cat "$1/demo/home/index.html")" = "<html>Coming soon</html>" ] && cmp -s "$2/site/logo.png" "$1/demo/home/logo.png" && [ ! -e "$1/demo/home/sub" ] && [ "$3" = "$4" ]' _ "$dep" "$old" "$old_sum" "$(tree_sum "$old")"
check "AC 6: the home files are mode 644" test "$(mode_of "$dep/demo/home/index.html")" = 644 -a "$(mode_of "$dep/demo/home/logo.png")" = 644
check "AC 7: the new caddy-data volume holds a byte-identical copy of the old /data" cmp -s "$fdir/vol/oldproj_caddy-data/caddy/certs/demo.crt" "$fdir/vol/ocudocket_caddy-data/caddy/certs/demo.crt"
check "AC 7: the copy ran after the create and before the old project's stop" bash -c '[ "$(grep -n "docker compose create" "$1" | head -n 1 | cut -d: -f1)" -lt "$(grep -n ":/from:ro" "$1" | head -n 1 | cut -d: -f1)" ] && [ "$(grep -n ":/from:ro" "$1" | head -n 1 | cut -d: -f1)" -lt "$(grep -n "project-directory .* stop" "$1" | head -n 1 | cut -d: -f1)" ]' _ "$calls"
check "AC 10: the host check ran once and logged post-check, and no alert is active" bash -c '[ "$(grep -c "^host-check" "$1")" = 1 ] && grep -q " post-check " "$2/demo/log/host-check.log" && [ ! -s "$2/demo/state/alerts.active" ]' _ "$calls" "$dep"
check "AC 10: the crontab keeps the other line and holds exactly one host-check line for the folder" bash -c '
  [ "$(grep -c "other-job" "$1")" = 1 ] && [ "$(grep -c "demo/host-check.sh" "$1")" = 1 ] && grep -qF "cd \"\$HOME/OcuDocket\" && bash demo/host-check.sh" "$1"' _ "$fdir/crontab"
check "AC 10: the exposure check ran against the base with the gate password in its environment and no --insecure" grep -qE '^exposure args=https://demo.test/ pw_set=yes pw_len=24$' "$calls"
check "AC 12: the label is <Version>-pre.local, written with the UTC time and the 64-hex digest" bash -c '
  f=$1/demo/state/deploy.label
  [ "$(sed -n 1p "$f")" = "label=0.3.0-pre.local" ] && sed -n 2p "$f" | grep -qE "^time=[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8}Z$" && sed -n 3p "$f" | grep -qE "^digest=[0-9a-f]{64}$"' _ "$dep"
check "AC 12: the label and the digest are printed and logged" bash -c 'printf "%s\n" "$1" | grep -q "label 0.3.0-pre.local, package digest [0-9a-f]\{64\}" && grep -q " label 0.3.0-pre.local " "$2/demo/log/deploy.log"' _ "$out" "$dep"
check "the rsync excludes the host-owned paths" bash -c '
  l=$(grep "^rsync " "$1" | head -n 1)
  for p in /.env "/.env.*" /demo/.env /demo/home/ /demo/state/ /demo/log/ /demo/dataset/; do case $l in *"--exclude=$p"*) ;; *) echo "missing $p"; exit 1;; esac; done
  case $l in *" -a --delete "*) ;; *) exit 1;; esac' _ "$calls"
check "the steps print their seconds: resolve, preflight, tree, sync, configure, home, dataset, validate, build, seed, certs, install, postcheck, cron, exposure" bash -c '
  for s in resolve preflight tree sync configure home dataset validate build seed certs install postcheck cron exposure; do printf "%s\n" "$1" | grep -qE "(deploy: )?step $s [0-9]+ s" || { echo "no step $s"; exit 1; }; done' _ "$out"
check "the deploy log has one timestamped line per action and is mode 600" bash -c '
  f=$1/demo/log/deploy.log
  [ "$(stat -c %a "$f" 2>/dev/null || stat -f %Lp "$f")" = 600 ] && ! grep -vqE "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8}Z [a-z-]+ " "$f" && for a in configure home dataset validate build seed create certs stop-old install postcheck cron label sync exposure; do grep -q " $a " "$f" || { echo "no $a"; exit 1; }; done' _ "$dep"

# the secrets and the modes (AC 5, first run)
gpw=$(env_val "$dep/demo/.env" DEMO_GATE_PASSWORD)
gck=$(env_val "$dep/demo/.env" DEMO_GATE_COOKIE)
rpw=$(env_val "$dep/.env" OCUDOCKET_PASSWORD)
check "AC 5: the secrets have the stated shapes (24, 40 and 24 letters and digits)" bash -c '
  printf "%s" "$1" | grep -qE "^[A-Za-z0-9]{24}$" && printf "%s" "$2" | grep -qE "^[A-Za-z0-9]{40}$" && printf "%s" "$3" | grep -qE "^[A-Za-z0-9]{24}$"' _ "$gpw" "$gck" "$rpw"
check "AC 5: demo/.env, the root .env and the deploy log are mode 600 and owned by the running user" bash -c '
  for f in "$1/demo/.env" "$1/.env" "$1/demo/log/deploy.log"; do [ "$(stat -c %a "$f" 2>/dev/null || stat -f %Lp "$f")" = 600 ] && [ "$(stat -c %U "$f" 2>/dev/null || stat -f %Su "$f")" = "$2" ] || exit 1; done' _ "$dep" "$me"
check "AC 5: DEMO_GATE=on is written when demo/.env has no such line" test "$(env_val "$dep/demo/.env" DEMO_GATE)" = on
check "the root .env gets COMPOSE_FILE, OCUDOCKET_DEMO=1 and the defaults 0.0.0.0, 80, 443 and supplied" bash -c '
  f=$1/.env
  grep -qx "COMPOSE_FILE=docker-compose.yml:demo/compose.yml" "$f" && grep -qx "OCUDOCKET_DEMO=1" "$f" && grep -qx "DEMO_BIND=0.0.0.0" "$f" && grep -qx "DEMO_HTTP_PORT=80" "$f" && grep -qx "DEMO_HTTPS_PORT=443" "$f" && grep -qx "OCUDOCKET_DATASET=supplied" "$f"' _ "$dep"
check "demo/.env gets the config's values and not the minutes" bash -c '
  f=$1/demo/.env
  grep -qx "DEMO_SITE=demo.test" "$f" && grep -qx "DEMO_ALIASES=alias.test www.alias.test" "$f" && grep -qx "DEMO_WEATHER_UPSTREAM=https://weather.test" "$f" && grep -qx "DEMO_WEATHER_PATH=/v1/forecast" "$f" && grep -qx "DEMO_INSTALL_HOUR=4" "$f" && ! grep -q "^DEMO_INSTALL_MINUTES" "$f"' _ "$dep"
leaks=""
for f in "$c/out.txt" "$dep/demo/log/deploy.log" "$dep/demo/log/host-check.log" "$calls" "$dep/demo/log/install-seed.log" "$dep/demo/log/install-build.log"; do
  [ "$f" = "$c/out.txt" ] && printf '%s\n' "$out" > "$f"
  [ -f "$f" ] || continue
  for s in "$gpw" "$gck" "$rpw"; do grep -qF -- "$s" "$f" && leaks="$leaks ${f##*/}"; done
done
check "AC 5: no generated secret is in the output, the deploy log, the host-check log or the call log" test -z "$leaks"
state_after_first=$(cat "$fdir/containers")

# =====================================================================================================================
# 2. The re-run with the same package (AC 11, AC 5's second configure)
# =====================================================================================================================

# its own first deploy, so this section needs nothing from section 1
new_case rerun
printf '0 5 * * * /usr/local/bin/other-job\n' > "$fdir/crontab"
deploy --from "$tree" up
check "the first deploy before the re-run exits 0" test "$rc" -eq 0
gpw=$(env_val "$dep/demo/.env" DEMO_GATE_PASSWORD)
gck=$(env_val "$dep/demo/.env" DEMO_GATE_COOKIE)
rpw=$(env_val "$dep/.env" OCUDOCKET_PASSWORD)
state_after_first=$(cat "$fdir/containers")
echo 'DEMO_VOLUME=ocudocket_durable_20261203040000' >> "$dep/.env"
sed 's/^DEMO_GATE=on$/DEMO_GATE=off/' "$dep/demo/.env" > "$c/gate-off.env" && cat "$c/gate-off.env" > "$dep/demo/.env"
echo 'host-owned' > "$dep/demo/state/daily-install.day"
echo 'host-log' >> "$dep/demo/log/host-check.log"
before_home=$(tree_sum "$dep/demo/home")
before_dataset=$(tree_sum "$dep/demo/dataset")
before_state=$(sum_of "$dep/demo/state/daily-install.day")
before_hc=$(sum_of "$dep/demo/log/host-check.log")
n_before=$(wc -l < "$calls" | tr -d ' ')
deploy --from "$tree" up
check "the re-run with the same package exits 0" test "$rc" -eq 0
if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 8; fi
tail -n +$((n_before + 1)) "$calls" > "$c/calls2"
check "AC 11: no build, seed, create, install, stop or removal runs" bash -c '! grep -E "^install.sh|compose build|compose run|compose create|:/from:ro|docker stop|docker kill|docker rm|down|volume-removed|project-directory" "$1"' _ "$c/calls2"
check "AC 11: caddy and gateway are brought up, then both are restarted, in that order" bash -c '
  a=$(grep -n "docker compose up -d caddy gateway" "$1" | head -n 1 | cut -d: -f1); b=$(grep -n "docker compose restart caddy gateway" "$1" | head -n 1 | cut -d: -f1)
  [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ]' _ "$c/calls2"
check "AC 11: the iris container is untouched" test "$(cat "$fdir/containers")" = "$state_after_first"
check "AC 11: the validate step runs again, and the exposure check and the label are repeated" bash -c 'grep -q "caddy validate" "$1" && grep -q "^exposure" "$1" && grep -q "deploy-host.sh label" "$1"' _ "$c/calls2"
check "AC 11 and AC 5: the secrets are unchanged by the second configure" test "$(env_val "$dep/demo/.env" DEMO_GATE_PASSWORD)" = "$gpw" -a "$(env_val "$dep/demo/.env" DEMO_GATE_COOKIE)" = "$gck" -a "$(env_val "$dep/.env" OCUDOCKET_PASSWORD)" = "$rpw"
check "AC 5: an existing DEMO_GATE=off is left as it is" test "$(env_val "$dep/demo/.env" DEMO_GATE)" = off
check "AC 11: DEMO_VOLUME of the root .env, demo/home/*, demo/dataset/, demo/state/* and demo/log/host-check.log are unchanged" bash -c '
  grep -qx "DEMO_VOLUME=ocudocket_durable_20261203040000" "$1/.env" || exit 1
  [ -n "$2" ] && [ "$2" = "$3" ] && [ -n "$4" ] && [ "$4" = "$5" ] && [ -n "$6" ] && [ "$6" = "$7" ] && [ -n "$8" ] && [ "$8" = "$9" ]' _ "$dep" \
  "$before_home" "$(tree_sum "$dep/demo/home")" "$before_dataset" "$(tree_sum "$dep/demo/dataset")" \
  "$before_state" "$(sum_of "$dep/demo/state/daily-install.day")" "$before_hc" "$(sum_of "$dep/demo/log/host-check.log")"
check "AC 10: a second deploy adds no crontab line" bash -c '[ "$(grep -c "demo/host-check.sh" "$1")" = 1 ] && [ "$(grep -c "other-job" "$1")" = 1 ]' _ "$fdir/crontab"
check "AC 11: the exposure check runs again with the gate password (the password stays 24 characters)" grep -qE '^exposure args=https://demo.test/ pw_set=yes pw_len=24$' "$c/calls2"
leaks=""
printf '%s\n' "$out" > "$c/out2.txt"
for f in "$c/out2.txt" "$dep/demo/log/deploy.log" "$c/calls2"; do
  for s in "$gpw" "$gck" "$rpw"; do grep -qF -- "$s" "$f" && leaks="$leaks ${f##*/}"; done
done
check "AC 5: no generated secret is in the second run's output or logs" test -z "$leaks"

# a different package: refused, and the host is as it was
echo 'two' > "$tree/src/a.cls"
host_before=$(tree_sum "$dep")
n_before=$(wc -l < "$calls" | tr -d ' ')
deploy --from "$tree" up
check "AC 11: another package digest on a running demo exits 1 with one line that names the update subcommand" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -qi "with the update subcommand" && [ "$(printf "%s\n" "$2" | grep -c "^deploy: the host runs")" = 1 ]' _ "$rc" "$out"
tail -n +$((n_before + 1)) "$calls" > "$c/calls3"
check "AC 11: the refusal changes nothing: no rsync, no configure, no docker call but reads, the host folder identical" bash -c '! grep -E "^rsync |deploy-host.sh configure|compose (up|restart|build|run|create)|deploy-host.sh label" "$1"' _ "$c/calls3"
check "AC 11: the host's files are byte-identical after the refusal" test "$(tree_sum "$dep")" = "$host_before"

# =====================================================================================================================
# 3. Refusals before any change
# =====================================================================================================================

new_case dns
grep -v '^www.alias.test' "$fdir/dns" > "$c/dns.new" && cat "$c/dns.new" > "$fdir/dns"
deploy --from "$tree" up
check "a name that does not resolve: one line naming the name, exit 1" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "www.alias.test does not resolve" && [ "$(printf "%s\n" "$2" | wc -l | tr -d " ")" = 1 ]' _ "$rc" "$out"
check "AC 2: and no ssh, rsync or docker call was made" test ! -s "$calls"
new_case dns2
sed 's/^alias.test .*/alias.test 192.0.2.99/' "$fdir/dns" > "$c/dns.new" && cat "$c/dns.new" > "$fdir/dns"
deploy --from "$tree" up
check "AC 2: a name that resolves to another address is refused too, with no call" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "alias.test does not resolve"' _ "$rc" "$out"
check "AC 2: no call for that either" test ! -s "$calls"
new_case dns3
grep -v '^host.test ' "$fdir/dns" > "$c/dns.new" && cat "$c/dns.new" > "$fdir/dns"
deploy --from "$tree" up
check "AC 2: a deploy host whose address does not resolve gets its own line, exit 1, with no call" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "the address in DEMO_DEPLOY_HOST does not resolve" && [ "$(printf "%s\n" "$2" | wc -l | tr -d " ")" = 1 ] && [ ! -s "$3" ]' _ "$rc" "$out" "$calls"

# the system resolver itself (an empty DEMO_DEPLOY_TEST_RESOLVER): localhost and an address literal need no network
test_resolver=""
new_case sysres
sed -e 's/^DEMO_DEPLOY_HOST=.*/DEMO_DEPLOY_HOST=deploy@127.0.0.1/' -e 's/^DEMO_SITE=.*/DEMO_SITE=localhost/' -e 's/^DEMO_ALIASES=.*/DEMO_ALIASES=localhost/' "$conf" > "$c/conf.new" && cat "$c/conf.new" > "$conf"
deploy --from "$tree" up
check "AC 2: with the system resolver, a name that resolves to the deploy host's address passes, and the deploy goes on" bash -c '[ "$1" = 0 ] && ! printf "%s\n" "$2" | grep -q "does not resolve" && grep -q "^exposure args=https://localhost/ " "$3"' _ "$rc" "$out" "$calls"
new_case sysres2
sed -e 's/^DEMO_DEPLOY_HOST=.*/DEMO_DEPLOY_HOST=deploy@127.0.0.2/' -e 's/^DEMO_SITE=.*/DEMO_SITE=localhost/' -e 's/^DEMO_ALIASES=.*/DEMO_ALIASES=localhost/' "$conf" > "$c/conf.new" && cat "$c/conf.new" > "$conf"
deploy --from "$tree" up
check "AC 2: with the system resolver, a name that resolves elsewhere is refused with no call" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "the name localhost does not resolve to an address of the deploy host" && [ ! -s "$3" ]' _ "$rc" "$out" "$calls"
unset test_resolver

new_case oldengine
echo 24.0.7 > "$fdir/engine"
deploy --from "$tree" up
check "AC 3: an Engine below 26 gives one line with the version, exit 1" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "refused: Docker Engine 24.0.7 is below 26.0" && ! printf "%s\n" "$2" | grep -q "^rsync" && [ "$(printf "%s\n" "$2" | grep -vc "^deploy: step ")" = 1 ]' _ "$rc" "$out"
check "AC 3: the preflight was the only ssh call, and Docker was only asked its versions and its state" bash -c '[ "$(grep -c "^ssh " "$1")" = 1 ] && ! grep -qE "^rsync|compose (up|build|run|create|restart|down)|volume-removed|docker run" "$1"' _ "$calls"
check "AC 3: the deploy folder was not made" test ! -e "$dep"
new_case oldcompose
echo 4.29.0 > "$fdir/compose"
deploy --from "$tree" up
check "AC 3: a Compose below 5 gives one line with the version, exit 1" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "refused: Docker Compose 4.29.0 is below 5"' _ "$rc" "$out"
check "AC 3: a Compose below 5 changes nothing" bash -c '[ "$(grep -c "^ssh " "$1")" = 1 ] && ! grep -qE "^rsync" "$1"' _ "$calls"

new_case unclear
echo ocudocket_durable_20261201000000 > "$fdir/volumes"
deploy --from "$tree" up
check "an unclear host state (a durable volume and no instance) gives one line, exit 1" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "state is unclear" && [ "$(printf "%s\n" "$2" | grep -vc "^deploy: step ")" = 1 ]' _ "$rc" "$out"
check "an unclear host state changes nothing: no rsync, no deploy folder" bash -c '! grep -q "^rsync" "$1" && [ ! -e "$2" ]' _ "$calls" "$dep"

new_case nolabel
printf 'cid9 ocudocket iris running\n' > "$fdir/containers"
deploy --from "$tree" up
check "a running host with no recorded label is refused with the command that writes the label, and nothing is changed" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "no recorded label" && printf "%s\n" "$2" | grep -qE "bash demo/deploy-host.sh label 0\.3\.0-pre\.local [0-9a-f]{64} and run up again" && ! grep -q "^rsync" "$3" && [ ! -e "$4" ]' _ "$rc" "$out" "$calls" "$dep"

new_case root
deploy_root_out=$(cd / && env PATH="$fake:$PATH" FAKE_UID=0 FAKE_DIR="$fdir" FAKE_HOME="$home" CALLS="$calls" bash "$root/demo/deploy.sh" --config "$conf" check 2>&1 </dev/null)
deploy_root_rc=$?
check "deploy.sh run as root prints one line, exits 1 and calls nothing" bash -c '[ "$1" = 1 ] && [ "$(printf "%s\n" "$2" | wc -l | tr -d " ")" = 1 ] && [ ! -s "$3" ]' _ "$deploy_root_rc" "$deploy_root_out" "$calls"
mkdir -p "$dep"
make_tree "$dep" 0.3.0
host_root_out=$(cd "$dep" && env PATH="$fake:$PATH" FAKE_UID=0 FAKE_DIR="$fdir" HOME="$home" CALLS="$calls" bash demo/deploy-host.sh configure 2>&1 </dev/null)
host_root_rc=$?
check "deploy-host.sh run as root prints one line, exits 1 and writes nothing" bash -c '[ "$1" = 1 ] && [ "$(printf "%s\n" "$2" | wc -l | tr -d " ")" = 1 ] && [ ! -e "$3/.env" ] && [ ! -e "$3/demo/.env" ] && [ ! -e "$3/demo/log/deploy.log" ]' _ "$host_root_rc" "$host_root_out" "$dep"

# the config
for bad in 'DEMO_GATE=off' 'DEMO_GATE_PASSWORD=abc' 'OCUDOCKET_PASSWORD=abc' 'SOMETHING_ELSE=1' 'DEMO_SITE=a$b' 'DEMO_DEPLOY_DIR=.ssh' 'DEMO_DEPLOY_DIR=a/.b' 'DEMO_DEPLOY_OLD=/srv/old/' 'DEMO_DEPLOY_OLD=/srv/old/.'; do
  new_case cfg
  printf '%s\n' "$bad" >> "$conf"
  deploy --from "$tree" up
  check "the config line '${bad%%=*}...' is refused before any call" bash -c '[ "$1" = 1 ] && [ ! -s "$2" ]' _ "$rc" "$calls"
done
new_case cfg2
printf 'DEMO_GATE=off\n' >> "$conf"
deploy --from "$tree" up
check "a refused config line is named by its name, never its value" bash -c 'printf "%s\n" "$1" | grep -q "DEMO_GATE" && ! printf "%s\n" "$1" | grep -q "=off"' _ "$out"
new_case hostcfg
mkdir -p "$dep"
cp -R "$tree/." "$dep/"
host_step configure < /dev/null
printf 'DEMO_SITE=x\nUNKNOWN_NAME=1\n' | (cd "$dep" && env PATH="$fake:$PATH" FAKE_DIR="$fdir" HOME="$home" CALLS="$calls" bash demo/deploy-host.sh configure) >/dev/null 2>&1
cfg_rc=$?
check "the host's configure refuses a name it does not write, and writes none of the other names" bash -c '[ "$1" -ne 0 ] && ! grep -q "^DEMO_SITE=x" "$2/demo/.env"' _ "$cfg_rc" "$dep"

# =====================================================================================================================
# 4. A failed install rolls back (AC 9)
# =====================================================================================================================

new_case rollback
echo 1 > "$fdir/install-rc"
old_sum=$(tree_sum "$old")
deploy --from "$tree" up
check "AC 9: a failing ./install.sh makes the deploy exit 1" test "$rc" -eq 1
n=0
order_ok=1
prev=0
for pat in 'project-directory .* stop' '^install.sh' 'docker compose logs' 'docker compose down' '^volume-removed ocudocket_durable$' 'project-directory .* start'; do
  n=$(ln_of "$pat")
  if [ -z "$n" ] || [ "$n" -le "$prev" ]; then order_ok=0; echo "  out of order or missing: $pat"; fi
  [ -n "$n" ] && prev=$n
done
check "AC 9: stop old, install, save the iris log, down, remove the created volume, start old: in that order" test "$order_ok" = 1
check "AC 9: the iris log is saved with mode 600 and holds the log" bash -c '[ "$(stat -c %a "$1/demo/log/install-iris.log" 2>/dev/null || stat -f %Lp "$1/demo/log/install-iris.log")" = 600 ] && grep -q "the installer said no" "$1/demo/log/install-iris.log"' _ "$dep"
check "AC 9: only the durable volume this run created is removed (the old project's volume and caddy-data stay)" bash -c '[ "$(grep -c "^volume-removed" "$1")" = 1 ] && grep -qx "oldproj_caddy-data" "$2/volumes" && ! grep -qx "ocudocket_durable" "$2/volumes"' _ "$calls" "$fdir"
check "AC 9: the old project runs again and its folder is unchanged" test "$(cat "$fdir/oldstate")" = running -a "$(tree_sum "$old")" = "$old_sum"
check "AC 9: rollback is logged, and the new project's containers are gone" bash -c 'grep -q " rollback " "$1/demo/log/deploy.log" && [ ! -s "$2/containers" ]' _ "$dep" "$fdir"
check "AC 9: no label, no cron line and no exposure check after a rollback" bash -c '! grep -qE "crontab-write|^exposure|deploy-host.sh label" "$1"' _ "$calls"
check "AC 9: a deploy after the rollback finds the host first again" bash -c 'cd "$1" && env PATH="$2:$PATH" FAKE_DIR="$3" HOME="$4" CALLS="$5" bash demo/deploy-host.sh state | grep -qx "state=first"' _ "$dep" "$fake" "$fdir" "$home" "$calls"

new_case seedfail
touch "$fdir/seed-fails"
deploy --from "$tree" up
check "AC 9: a seed that fails rolls back too: the volume is removed, the old project is not stopped, and nothing is installed" bash -c '[ "$1" = 1 ] && grep -q "^volume-removed ocudocket_durable$" "$2" && ! grep -qE "^install.sh|project-directory .* stop" "$2" && [ "$(cat "$3/oldstate")" = running ]' _ "$rc" "$calls" "$fdir"
new_case certfail
touch "$fdir/certs-fails"
deploy --from "$tree" up
check "AC 9: a certificate copy that fails rolls back before the old project is stopped" bash -c '[ "$1" = 1 ] && grep -q "^volume-removed ocudocket_durable$" "$2" && ! grep -qE "^install.sh" "$2" && [ "$(cat "$3/oldstate")" = running ]' _ "$rc" "$calls" "$fdir"
new_case buildfail
touch "$fdir/build-fails"
deploy --from "$tree" up
check "a build that fails creates no volume, stops nothing and exits 1" bash -c '[ "$1" = 1 ] && ! grep -qE "compose run|volume-removed|project-directory .* stop" "$2"' _ "$rc" "$calls"
new_case rmfail
echo 1 > "$fdir/install-rc"
touch "$fdir/volume-rm-fails"
deploy --from "$tree" up
check "AC 9: a rollback whose volume removal fails logs it, still starts the old project again and exits 1" bash -c '[ "$1" = 1 ] && grep -q " rollback the volume ocudocket_durable could not be removed" "$2/demo/log/deploy.log" && [ "$(cat "$3/oldstate")" = running ] && grep -q " rollback the iris log is in demo/log/install-iris.log" "$2/demo/log/deploy.log"' _ "$rc" "$dep" "$fdir"
new_case oldstopped
echo exited > "$fdir/oldstate"
touch "$fdir/seed-fails"
deploy --from "$tree" up
check "AC 9: a rollback before the old project's stop does not start an old project that was already stopped" bash -c '[ "$1" = 1 ] && [ "$(cat "$2/oldstate")" = exited ] && ! grep -qE "project-directory .* (start|stop)" "$3"' _ "$rc" "$fdir" "$calls"
new_case redeploy
echo 1 > "$fdir/install-rc"
deploy --from "$tree" up
echo 0 > "$fdir/install-rc"
: > "$calls"
deploy --from "$tree" up
check "a first deploy after a rollback goes on in the folder the earlier deploy wrote, and exits 0" bash -c '[ "$1" = 0 ] && grep -q "^install.sh" "$2"' _ "$rc" "$calls"
new_case preexist
mkdir -p "$dep/.git"
echo 'ref: refs/heads/main' > "$dep/.git/HEAD"
deploy --from "$tree" up
check "a first deploy into a folder that holds files no deploy wrote is refused before rsync, and the files stay" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "holds files that no deploy wrote" && ! grep -q "^rsync" "$3" && [ -f "$4/.git/HEAD" ]' _ "$rc" "$out" "$calls" "$dep"
new_case preseeded
mkdir -p "$dep/demo/dataset/supplied/upstream" "$dep/demo/home"
printf 'OCUDOCKET_AS_OF=2026-12-11\n' > "$dep/.env"
printf 'a.csv\n' > "$dep/demo/dataset/supplied/upstream/a.csv"
deploy --from "$tree" up
check "a first deploy into a folder that holds only host-owned paths (the root .env, demo/dataset, demo/home) goes on and keeps them" bash -c '[ "$1" = 0 ] && grep -qx "OCUDOCKET_AS_OF=2026-12-11" "$2/.env" && [ -f "$2/demo/dataset/supplied/upstream/a.csv" ]' _ "$rc" "$dep"
new_case symlink
echo 'a host file' > "$c/hostfile"
ln -s "$c/hostfile" "$old/site/leak.txt"
deploy --from "$tree" up
check "AC 6: a symbolic link in the old site is not copied into demo/home/; the regular files are" bash -c '[ "$1" = 0 ] && [ ! -e "$2/demo/home/leak.txt" ] && [ -f "$2/demo/home/logo.png" ]' _ "$rc" "$dep"
new_case underscore
echo 'DEMO_DEPLOY_DIR=_Demo' >> "$conf"
deploy --from "$tree" up
check "a deploy folder whose name starts with _ gives the Compose project name without it, as Compose does" bash -c '[ "$1" = 0 ] && grep -q "@DEMO_VOLUME=demo_durable$" "$2" && ! grep -q "_demo_durable" "$2"' _ "$rc" "$calls"

# a dropped ssh session during ./install.sh: no signal arrives, and the next write to the closed output fails
pipe_case() { # pipe_case <name> <install rc>: runs the install step with its output closed once ./install.sh has started
  new_case "$1"
  mkdir -p "$dep"
  cp -R "$tree/." "$dep/"
  printf 'COMPOSE_FILE=docker-compose.yml:demo/compose.yml\n' > "$dep/.env"
  printf 'DEMO_GATE=on\n' > "$dep/demo/.env"
  mkdir -p "$dep/demo/dataset/supplied.$(sum_of "$tree/data/supplied/manifest.json" | cut -c1-12)/upstream"
  echo "$2" > "$fdir/install-rc"
  cat > "$dep/install.sh" <<'EOS'
#!/bin/sh
printf 'install.sh old=%s\n' "$(cat "$FAKE_DIR/oldstate")" >> "$CALLS"
i=0
while [ $i -lt 20 ]; do echo "Waiting, $i s so far"; /bin/sleep 0.1; i=$((i + 1)); done
printf 'install.sh ended\n' >> "$CALLS"
exit "$(cat "$FAKE_DIR/install-rc")"
EOS
  (cd "$dep" && env PATH="$fake:$PATH" FAKE_DIR="$fdir" HOME="$home" CALLS="$calls" bash demo/deploy-host.sh install "$old" 2>&1 </dev/null | sed -n '/ install \.\/install\.sh starts$/q')
}
pipe_case pipefail 1
check "AC 9: an install whose ssh session drops still rolls back to the end: the old project runs again, the created volume is gone" bash -c 'grep -q "^install.sh ended$" "$1" && grep -q "^volume-removed ocudocket_durable$" "$1" && [ "$(cat "$2/oldstate")" = running ] && grep -q " rollback the iris log is in demo/log/install-iris.log" "$3/demo/log/deploy.log"' _ "$calls" "$fdir" "$dep"
pipe_case pipeok 0
check "an install whose ssh session drops still runs ./install.sh to its end, and nothing is rolled back" bash -c 'grep -q "^install.sh ended$" "$1" && grep -q " install ./install.sh exited 0" "$2/demo/log/deploy.log" && ! grep -q " rollback " "$2/demo/log/deploy.log" && ! grep -q "^volume-removed" "$1"' _ "$calls" "$dep"
new_case skeleton
mkdir -p "$fdir/vol/ocudocket_caddy-data/caddy"
echo ocudocket_caddy-data > "$fdir/volumes"
deploy --from "$tree" up
check "AC 7: a new caddy-data volume that holds only the image's empty folders still gets the copy" test "$rc" -eq 0 -a "$(cat "$fdir/vol/ocudocket_caddy-data/caddy/certs/demo.crt")" = "certificate bytes"
new_case nonempty
mkdir -p "$fdir/vol/ocudocket_caddy-data"
echo 'newer certificate' > "$fdir/vol/ocudocket_caddy-data/mine.crt"
echo ocudocket_caddy-data > "$fdir/volumes"
deploy --from "$tree" up
check "AC 7: a non-empty new caddy-data volume is never overwritten" bash -c '[ "$1" = 0 ] && [ "$(cat "$2/vol/ocudocket_caddy-data/mine.crt")" = "newer certificate" ] && [ ! -e "$2/vol/ocudocket_caddy-data/caddy" ]' _ "$rc" "$fdir"

# a first deploy with no old project (DW-118): DEMO_DEPLOY_OLD is empty, as at the release deploy of Epic 30
new_case noold
grep -v '^DEMO_DEPLOY_OLD=' "$conf" > "$c/conf.new" && cat "$c/conf.new" > "$conf"
old_sum=$(tree_sum "$old")
deploy --from "$tree" up
check "DW-118: a first deploy with no old project exits 0" test "$rc" -eq 0
if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 8; fi
check "DW-118: the old project is never named: no docker compose --project-directory call, and the install did not find it stopped" bash -c '! grep -q "project-directory" "$1" && grep -qx "install.sh old=running" "$1"' _ "$calls"
check "DW-118: the home step is skipped: no home call, no demo/home/index.html, no home line in the deploy log" bash -c '! grep -q "deploy-host.sh home" "$1" && [ ! -e "$2/demo/home/index.html" ] && ! grep -q " home " "$2/demo/log/deploy.log"' _ "$calls" "$dep"
check "DW-118: the certificate copy is skipped: no container mounts /from, caddy-data is empty, and the log says Caddy issues its own" bash -c '! grep -q ":/from:ro" "$1" && [ -z "$(find "$2/vol/ocudocket_caddy-data" -type f 2>/dev/null)" ] && grep -q " certs no old project; Caddy will issue its own certificates" "$3/demo/log/deploy.log"' _ "$calls" "$fdir" "$dep"
check "DW-118: the old project's stop is skipped: no stop-old line in the log, and the old state is untouched" bash -c '! grep -q " stop-old " "$1/demo/log/deploy.log" && [ "$(cat "$2/oldstate")" = running ]' _ "$dep" "$fdir"
check "DW-118: the install still runs once, after the seed and the create, and the steps after it still run" bash -c '
  [ "$(grep -c "^install.sh" "$1")" = 1 ] || exit 1
  prev=0
  for pat in "docker compose build iris" "docker compose run .*--after /opt/demo/seed-volume.sh" "docker compose create" "^install.sh" "^host-check" "^crontab-write" "deploy-host.sh label" "^exposure"; do
    n=$(grep -n -m 1 -- "$pat" "$1" | cut -d: -f1)
    [ -n "$n" ] && [ "$n" -gt "$prev" ] || { echo "out of order or missing: $pat"; exit 1; }
    prev=$n
  done' _ "$calls"
check "DW-118: the label is written and the old project folder is unchanged" bash -c '[ "$(sed -n 1p "$1/demo/state/deploy.label")" = "label=0.3.0-pre.local" ] && [ "$2" = "$3" ]' _ "$dep" "$old_sum" "$(tree_sum "$old")"

# the same with a failing install: nothing to start again, and the rollback still removes only what this run created
new_case noold2
grep -v '^DEMO_DEPLOY_OLD=' "$conf" > "$c/conf.new" && cat "$c/conf.new" > "$conf"
echo 1 > "$fdir/install-rc"
deploy --from "$tree" up
check "DW-118: with no old project a failing install rolls back, starts no old project, and exits 1" bash -c '[ "$1" = 1 ] && grep -q "^volume-removed ocudocket_durable$" "$2" && ! grep -q "project-directory" "$2" && grep -q " rollback " "$3/demo/log/deploy.log" && ! grep -q "the old project is started again" "$3/demo/log/deploy.log"' _ "$rc" "$calls" "$dep"

# the post-check
new_case postfail
printf 'heartbeat\n' > "$fdir/alerts"
deploy --from "$tree" up
check "AC 10: an active heartbeat alert fails the post-check; the deploy exits 1 but still installs cron and label" bash -c '[ "$1" = 1 ] && grep -q "^crontab-write" "$2" && grep -q "deploy-host.sh label" "$2" && grep -q " postcheck alerts active: heartbeat" "$3/demo/log/deploy.log"' _ "$rc" "$calls" "$dep"
new_case postnone
touch "$fdir/hc-nopost"
deploy --from "$tree" up
check "AC 10: a host check that logs no post-check fails the post-check after 3 runs" bash -c '[ "$1" = 1 ] && [ "$(grep -c "^host-check" "$2")" = 3 ]' _ "$rc" "$calls"

echo
[ "$fails" -eq 0 ]
