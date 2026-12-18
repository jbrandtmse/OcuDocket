#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.10, DW-319 and the secrets): the host steps configure, install, update, update-tag, update-build,
# update-end and update-abort of demo/deploy-host.sh and the config of demo/deploy.sh, against the fakes of demo-deploy-lib.sh. Pins:
#   - configure sets the root .env's COMPOSE_PROFILES to bi when the line is absent, empty or something else, once, and keeps every other
#     line;
#   - configure generates SUPERSET_SECRET_KEY, SUPERSET_ADMIN_PASSWORD and OCUDOCKET_BI_PASSWORD into the root .env, each 64 hexadecimal
#     characters, once: a second run keeps them, a value that is there stays, a missing one is made beside it; both .env files stay at mode
#     600 and owned by the deploy user; no value is in the step's output, in demo/log/deploy.log or in demo/.env;
#   - the first deploy runs ./install.sh and then docker compose up -d caddy gateway, which a failure or a hangup during it rolls back;
#   - update runs docker compose up -d caddy gateway superset and restarts the proxy and the gateway;
#   - update-tag tags the instance's image and, when Superset has a container, its image (<project>-superset-before-update), each read
#     from its own container, and writes
#     the marker of each; update-build builds iris and superset; update-end brings up caddy, gateway and superset, restarts the proxy and
#     the gateway and removes both tags; update-abort tags both earlier images back (and only the ones this update tagged);
#   - demo/deploy.sh refuses a config line that names SUPERSET_SECRET_KEY, SUPERSET_ADMIN_PASSWORD, OCUDOCKET_BI_PASSWORD or any
#     SUPERSET_ name before any call, and names the name and never the value.
# Needs bash, git, python3, rsync and the standard tools; no Docker, no network. Prints one PASS or FAIL line per case.
set -u
. "$(cd "$(dirname "$0")" && pwd)/demo-deploy-lib.sh"

hex64() { printf '%s' "$1" | grep -qE '^[0-9a-f]{64}$'; }
S1=SUPERSET_SECRET_KEY
S2=SUPERSET_ADMIN_PASSWORD
S3=OCUDOCKET_BI_PASSWORD
count_lines() { grep -c "^$2=" "$1" 2>/dev/null; }

# host_case <name>: a fresh fake host with the tree copied into the deploy folder, as the host holds it after the sync.
host_case() {
  new_case "$1"
  mkdir -p "$dep"
  cp -R "$tree/." "$dep/"
}

# --- configure: the profile line ---

for state in absent empty other; do
  host_case "profile-$state"
  mkdir -p "$dep/demo"
  case $state in
    absent) printf 'OCUDOCKET_DEMO=1\n' > "$dep/.env" ;;
    empty) printf 'COMPOSE_PROFILES=\nOCUDOCKET_DEMO=1\n' > "$dep/.env" ;;
    other) printf 'OCUDOCKET_DEMO=1\nCOMPOSE_PROFILES=other,thing\nOCUDOCKET_WEB_PORT=52999\n' > "$dep/.env" ;;
  esac
  chmod 600 "$dep/.env"
  host_step configure < /dev/null
  check "DW-319: with the profile line $state, configure sets COMPOSE_PROFILES=bi, once" bash -c '[ "$1" = 0 ] && [ "$(grep -c "^COMPOSE_PROFILES=" "$2")" = 1 ] && [ "$(sed -n "s/^COMPOSE_PROFILES=//p" "$2")" = bi ]' _ "$hrc" "$dep/.env"
  check "DW-319: with the profile line $state, every other line of the root .env is as it was" bash -c 'grep -q "^OCUDOCKET_DEMO=1$" "$1" && { [ "$2" != other ] || grep -q "^OCUDOCKET_WEB_PORT=52999$" "$1"; }' _ "$dep/.env" "$state"
done

# --- configure: the secrets ---

host_case secrets
host_step configure < /dev/null
a=$(env_val "$dep/.env" $S1)
b=$(env_val "$dep/.env" $S2)
c3=$(env_val "$dep/.env" $S3)
check "the three Superset secrets are in the root .env, each 64 hexadecimal characters, each once" bash -c '
  for n in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do [ "$(grep -c "^$n=" "$1")" = 1 ] || exit 1; done' _ "$dep/.env"
check "the three values are 64 lower-case hexadecimal characters and differ from each other" bash -c '
  for v in "$1" "$2" "$3"; do printf "%s" "$v" | grep -qE "^[0-9a-f]{64}$" || exit 1; done; [ "$1" != "$2" ] && [ "$2" != "$3" ] && [ "$1" != "$3" ]' _ "$a" "$b" "$c3"
check "both .env files are mode 600, owned by the deploy user, and demo/.env holds no Superset name" bash -c '
  [ "$(stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1")" = 600 ] && [ "$(stat -c %a "$2" 2>/dev/null || stat -f %Lp "$2")" = 600 ] && [ -O "$1" ] && [ -O "$2" ] && ! grep -qE "SUPERSET|BI_PASSWORD" "$2"' _ "$dep/.env" "$dep/demo/.env"
check "no secret value is in the step's output or in demo/log/deploy.log" bash -c '! printf "%s\n" "$1" | grep -qF -e "$2" -e "$3" -e "$4" && ! grep -qF -e "$2" -e "$3" -e "$4" "$5"' _ "$hout" "$a" "$b" "$c3" "$dep/demo/log/deploy.log"
host_step configure < /dev/null
check "a second configure keeps all three values, and the profile line" test "$(env_val "$dep/.env" $S1)" = "$a" -a "$(env_val "$dep/.env" $S2)" = "$b" -a "$(env_val "$dep/.env" $S3)" = "$c3" -a "$(count_lines "$dep/.env" COMPOSE_PROFILES)" = 1
mine=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
sed '/^SUPERSET_ADMIN_PASSWORD=/d' "$dep/.env" > "$dep/.env.new" && mv "$dep/.env.new" "$dep/.env"
sed "s/^SUPERSET_SECRET_KEY=.*/SUPERSET_SECRET_KEY=$mine/" "$dep/.env" > "$dep/.env.new" && mv "$dep/.env.new" "$dep/.env"
chmod 600 "$dep/.env"
host_step configure < /dev/null
check "a value that is there stays, and a missing one is made beside it" test "$(env_val "$dep/.env" $S1)" = "$mine" -a "$(env_val "$dep/.env" $S3)" = "$c3" -a "$(env_val "$dep/.env" $S2 | grep -cE '^[0-9a-f]{64}$')" = 1 -a "$(env_val "$dep/.env" $S2)" != "$b"

# --- the first deploy and update steps ---

new_case first
deploy --from "$tree" up
l_install=$(grep -n '^install.sh ' "$calls" | head -n 1 | cut -d: -f1)
l_up=$(grep -n 'docker compose up -d caddy gateway$' "$calls" | tail -n 1 | cut -d: -f1)
check "the first deploy exits 0, and ./install.sh is followed by docker compose up -d caddy gateway" bash -c '[ "$1" = 0 ] && [ -n "$2" ] && [ -n "$3" ] && [ "$3" -gt "$2" ]' _ "$rc" "$l_install" "$l_up"
check "the first deploy leaves the profile bi and the three secrets in the host's root .env only, and prints none of them" bash -c '
  [ "$(sed -n "s/^COMPOSE_PROFILES=//p" "$1/.env")" = bi ] && for n in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do v=$(sed -n "s/^$n=//p" "$1/.env"); printf "%s" "$v" | grep -qE "^[0-9a-f]{64}$" || exit 1; ! printf "%s\n" "$2" | grep -qF "$v" || exit 1; ! grep -qF "$v" "$3" || exit 1; done' _ "$dep" "$out" "$calls"
new_case firstfail
echo 1 > "$fdir/install-rc"
deploy --from "$tree" up
check "a first deploy whose ./install.sh fails does not start the proxy" bash -c '[ "$1" = 1 ] && ! grep -q "docker compose up -d caddy gateway" "$2"' _ "$rc" "$calls"
new_case firstupfail
: > "$fdir/up-fails"
deploy --from "$tree" up
check "a first deploy whose ./install.sh passes but whose docker compose up -d caddy gateway fails exits 1 and takes the new project down" bash -c '[ "$1" = 1 ] && grep -q "docker compose up -d caddy gateway" "$2" && grep -q "docker compose down" "$2"' _ "$rc" "$calls"
new_case firstuphup
: > "$fdir/up-hup"
deploy --from "$tree" up
check "the first deploy's hangup case sent the hangup during docker compose up -d caddy gateway" test -f "$fdir/up-hup-sent"
check "a hangup while the first deploy starts the proxy and the gateway rolls back: exit 1 and the new project taken down" bash -c '[ "$1" != 0 ] && grep -q "docker compose up -d caddy gateway" "$2" && grep -q "docker compose down" "$2"' _ "$rc" "$calls"
check "the rollback the hangup started is the interrupted-install one, written to the host log" grep -q 'rollback the install was interrupted' "$dep/demo/log/deploy.log"

host_case step-update
host_step update
check "update: docker compose up -d caddy gateway superset, then the proxy and the gateway restarted" bash -c '
  a=$(grep -n "docker compose up -d caddy gateway superset$" "$1" | head -n 1 | cut -d: -f1); b=$(grep -n "docker compose restart caddy gateway$" "$1" | head -n 1 | cut -d: -f1); [ -n "$a" ] && [ -n "$b" ] && [ "$b" -gt "$a" ]' _ "$calls"

host_case tag-both
printf 'cid1 ocudocket iris running\ncid2 ocudocket superset running\n' > "$fdir/containers"
printf 'sha256:img-cid1\n' > "$fdir/image-cid1"
printf 'sha256:img-cid2\n' > "$fdir/image-cid2"
host_step update-tag
check "update-tag tags the instance's image and Superset's image, each from its own container and under its own name, and writes both markers" bash -c '
  grep -qx "sha256:img-cid1 ocudocket-before-update" "$1/tags" && grep -qx "sha256:img-cid2 ocudocket-superset-before-update" "$1/tags" && [ -f "$2/demo/state/update.tagged" ] && [ -f "$2/demo/state/update.tagged-superset" ]' _ "$fdir" "$dep"
host_step update-build
check "update-build builds iris and superset" grep -q 'docker compose build iris superset$' "$calls"
host_step update-end
check "update-end brings up caddy, gateway and superset, restarts the proxy and the gateway and removes both tags and both markers" bash -c '
  grep -q "docker compose up -d caddy gateway superset$" "$1" && grep -q "docker compose restart caddy gateway$" "$1" && ! grep -q "before-update" "$2/tags" && [ ! -e "$3/demo/state/update.tagged" ] && [ ! -e "$3/demo/state/update.tagged-superset" ]' _ "$calls" "$fdir" "$dep"

host_case tag-iris-only
printf 'cid1 ocudocket iris running\n' > "$fdir/containers"
host_step update-tag
check "update-tag with no Superset container tags the instance's image alone and writes no Superset marker" bash -c '
  grep -qE " ocudocket-before-update$" "$1/tags" && ! grep -q "superset" "$1/tags" && [ -f "$2/demo/state/update.tagged" ] && [ ! -e "$2/demo/state/update.tagged-superset" ]' _ "$fdir" "$dep"
host_step update-abort build
check "update-abort with only the instance's tag tags the instance's image back and tags no Superset image" bash -c '
  grep -q "^docker tag ocudocket-before-update ocudocket-iris$" "$1" && ! grep -q "docker tag ocudocket-superset-before-update" "$1"' _ "$calls"

host_case abort-both
printf 'cid1 ocudocket iris running\ncid2 ocudocket superset running\n' > "$fdir/containers"
host_step update-tag
host_step update-abort install
check "update-abort tags both earlier images back (iris and superset) and removes the tags and markers" bash -c '
  grep -q "^docker tag ocudocket-before-update ocudocket-iris$" "$1" && grep -q "^docker tag ocudocket-superset-before-update ocudocket-superset$" "$1" && ! grep -qE " ocudocket(-superset)?-before-update$" "$2/tags" && [ ! -e "$3/demo/state/update.tagged-superset" ]' _ "$calls" "$fdir" "$dep"

# --- the config ---

for bad in "$S1=abc" "$S2=abc" "$S3=abc" 'SUPERSET_FEATURE=1'; do
  new_case cfg
  printf '%s\n' "$bad" >> "$conf"
  deploy --from "$tree" up
  check "the config line ${bad%%=*} is refused before any call as a secret, by its name and never its value" bash -c '[ "$1" = 1 ] && [ ! -s "$2" ] && printf "%s\n" "$3" | grep -q "${4%%=*}" && printf "%s\n" "$3" | grep -q "holds a secret" && ! printf "%s\n" "$3" | grep -q "abc"' _ "$rc" "$calls" "$out" "$bad"
done
check "the deploy's example config and .env example name the profile and the secrets as host-made, and hold no value" bash -c '
  grep -q "SUPERSET_" "$1/demo/deploy.conf.example" && ! grep -qE "^(SUPERSET_[A-Z_]*|OCUDOCKET_BI_PASSWORD)=" "$1/demo/deploy.conf.example" "$1/demo/.env.example"' _ "$root"

[ "$fails" -eq 0 ]
