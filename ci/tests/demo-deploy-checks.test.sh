#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.2): demo/deploy.sh and demo/deploy-host.sh against a fake ssh that runs the command on this machine
# in a fake host home, a fake docker that keeps its state in files, and fakes for crontab, curl, id, sleep, systemctl and the exposure
# check. rsync is the real one, run over the fake ssh through a wrapper that logs its arguments. Every fake appends one line to
# one call log, so the order of the steps is read from that log. Pins:
#   - the label (AC 12): v<Version> for the tag, <Version>-pre.<12 characters> for another ref and the working tree,
#     <Version>-pre.local for --from, and a digest that ignores web/dist and follows src/;
#   - minutes and watch (AC 13): 58 s gives 2, 121 s gives 3, 6000 s gives 99, the latest installed line with seconds= counts, no
#     such line changes nothing; watch prints its per-second states and its three endings against fake curl answers, and the gate
#     cookie reaches curl on standard input.
#   - the fake ssh reads the call as rsync 3.2 on Linux makes it (ssh -l <user> <host> <command>, with -p, -o and -i), as well as the
#     user@host form of macOS's openrsync, and logs the call as given.
# Needs bash, git, python3, rsync and the standard tools; no Docker, no network. Prints one PASS or FAIL line per case.
# The file is one of three that share demo-deploy-lib.sh: demo-deploy.test.sh (sections 1 to 4), demo-deploy-checks.test.sh (sections 5 and 6)
# and demo-deploy-update.test.sh (the update subcommand).
set -u

. "$(cd "$(dirname "$0")" && pwd)/demo-deploy-lib.sh"

# =====================================================================================================================
# 5. The label and the digest (AC 12)
# =====================================================================================================================

repo=$tmp/repo
mkdir -p "$repo/ci" "$repo/demo"
make_tree "$repo" 1.2.3
cp "$root/demo/deploy.sh" "$root/demo/deploy-host.sh" "$repo/demo/"
cat > "$repo/ci/release-tree.sh" <<'EOS'
#!/bin/sh
out=$1
mkdir -p "$out"
git -C "$(dirname "$0")/.." archive "$3" | tar -x -C "$out"
EOS
(cd "$repo" && git init -q . && git config user.email t@example.invalid && git config user.name t && git add -A && git commit -q -m one && git tag v1.2.3 && echo 'two' > src/a.cls && git add -A && git commit -q -m two)
head12=$(git -C "$repo" rev-parse HEAD | cut -c1-12)
tag12=$(git -C "$repo" rev-parse v1.2.3 | cut -c1-12)
label_of() { sed -n 's/^label=//p' "$dep/demo/state/deploy.label"; }
digest_of() { sed -n 's/^digest=//p' "$dep/demo/state/deploy.label"; }
repo_deploy() { # repo_deploy <args...>: like deploy, with the scratch repository's own scripts
  out=$(cd / && env PATH="$fake:$PATH" FAKE_DIR="$fdir" FAKE_HOME="$home" CALLS="$calls" TMPDIR="$tmp" \
    DEMO_DEPLOY_TEST_RESOLVER="$fake/resolve" DEMO_DEPLOY_TEST_EXPOSURE="$fake/exposure" \
    bash "$repo/demo/deploy.sh" --config "$conf" "$@" 2>&1 </dev/null)
  rc=$?
}
new_case label1
repo_deploy --ref v1.2.3 up
check "AC 12: --ref v<Version> (the tag) gives the label v<Version>" test "$rc" -eq 0 -a "$(label_of)" = v1.2.3
digest_tag=$(digest_of)
new_case label2
repo_deploy --ref HEAD up
check "AC 12: another ref gives <Version>-pre.<12 characters of the commit>" test "$rc" -eq 0 -a "$(label_of)" = "1.2.3-pre.$head12"
digest_head=$(digest_of)
new_case label3
repo_deploy --ref "$tag12" up
check "AC 12: a commit that carries the tag but is not named by the tag is a pre-release label" test "$rc" -eq 0 -a "$(label_of)" = "1.2.3-pre.$tag12"
new_case label4
repo_deploy up
check "AC 12: no ref (the working tree) gives <Version>-pre.<12 characters of HEAD>" test "$rc" -eq 0 -a "$(label_of)" = "1.2.3-pre.$head12"
new_case label5
repo_deploy --from "$repo" up
check "AC 12: --from gives <Version>-pre.local" test "$rc" -eq 0 -a "$(label_of)" = "1.2.3-pre.local"
check "AC 12: the digest follows src/ (the tag's tree and HEAD's tree differ in src/a.cls)" test -n "$digest_tag" -a -n "$digest_head" -a "$digest_tag" != "$digest_head"
git -C "$repo" tag v9.9.9
new_case label6
repo_deploy --ref v9.9.9 up
check "AC 12: a tag that is not v<module.xml Version> gives <Version>-pre.<commit>" test "$rc" -eq 0 -a "$(label_of)" = "1.2.3-pre.$head12"
tag_commit=$(git -C "$repo" rev-parse 'v1.2.3^{commit}')
git -C "$repo" tag -d v1.2.3 >/dev/null && git -C "$repo" branch v1.2.3 "$tag_commit"
new_case label7
repo_deploy --ref v1.2.3 up
check "AC 12: a branch named v<Version>, not a tag, gives <Version>-pre.<commit>" test "$rc" -eq 0 -a "$(label_of)" = "1.2.3-pre.$tag12"
# web/dist is not in the digest; web/ sources are
d1=$tmp/dig1
d2=$tmp/dig2
make_tree "$d1" 0.3.0
make_tree "$d2" 0.3.0
echo 'another bundle' > "$d2/web/dist/index.html"
echo 'a source' > "$d1/web/a.ts"
echo 'a source' > "$d2/web/a.ts"
new_case dig1
deploy --from "$d1" up
da=$(digest_of)
new_case dig2
deploy --from "$d2" up
db=$(digest_of)
check "AC 12: the digest ignores web/dist" test -n "$da" -a "$da" = "$db"
echo 'a changed source' > "$d2/web/a.ts"
new_case dig3
deploy --from "$d2" up
dc=$(digest_of)
check "AC 12: the digest follows web/ without web/dist" test -n "$dc" -a "$dc" != "$da"
for p in Dockerfile module.xml docker/h.sh data/d.json expected/e.json release/steps python/p.py; do
  dp=$tmp/dig-${p%%/*}
  make_tree "$dp" 0.3.0
  echo 'a source' > "$dp/web/a.ts"
  echo 'one more line' >> "$dp/$p"
  new_case "dig-${p%%/*}"
  deploy --from "$dp" up
  check "AC 12: the digest follows $p" bash -c '[ -n "$1" ] && [ "$1" != "$2" ]' _ "$(digest_of)" "$da"
done

# =====================================================================================================================
# 6. check, minutes and watch (AC 13)
# =====================================================================================================================

new_case check
deploy check
check "check prints the Engine and Compose versions, the groups, the umask, the free space, the crontab, systemd, the restart policies and the old project" bash -c '
  o=$1
  for p in "^engine=29.10.1$" "^compose=5.8.1$" "^groups=deploy docker$" "^umask=" "^free=" "^cron-lines=0$" "^docker-enabled=enabled$" "^restart=/oldproj-caddy-1 unless-stopped$" "^restart=/other-1 no$" "^old=oldproj-caddy-1 running$" "^state=first$"; do printf "%s\n" "$o" | grep -q "$p" || { echo "no $p"; exit 1; }; done' _ "$out"
check "check is read-only: no rsync, no deploy folder, only reads on Docker" bash -c '[ "$1" = 0 ] && ! grep -qE "^rsync|compose (up|build|run|create|restart|down|stop|start)|volume-removed|docker run|crontab-write" "$2" && [ ! -e "$3" ]' _ "$rc" "$calls" "$dep"

minutes_case() { # minutes_case <log lines...>: a host folder with those host-check lines; runs minutes
  new_case minutes
  mkdir -p "$dep"
  cp -R "$tree/." "$dep/"
  mkdir -p "$dep/demo/log"
  printf '%s\n' "$@" > "$dep/demo/log/host-check.log"
  printf 'DEMO_SITE=demo.test\nDEMO_INSTALL_MINUTES=7\n' > "$dep/demo/.env"
  env_before=$(sum_of "$dep/demo/.env")
  deploy minutes
}
minutes_case '2026-12-03T04:00:00Z installed volume=a earlier=b resetNumber=3 seconds=58'
check "AC 13: 58 s gives 2, written into demo/.env, then docker compose up -d caddy" bash -c '[ "$1" = 0 ] && grep -qx "DEMO_INSTALL_MINUTES=2" "$2/demo/.env" && grep -qx "DEMO_SITE=demo.test" "$2/demo/.env" && grep -q "docker compose up -d caddy$" "$3"' _ "$rc" "$dep" "$calls"
minutes_case '2026-12-03T04:00:00Z installed volume=a earlier=b resetNumber=3 seconds=121'
check "AC 13: 121 s gives 3" test "$rc" -eq 0 -a "$(env_val "$dep/demo/.env" DEMO_INSTALL_MINUTES)" = 3
minutes_case '2026-12-03T04:00:00Z installed volume=a earlier=b resetNumber=3 seconds=6000'
check "AC 13: 6000 s gives 99" test "$rc" -eq 0 -a "$(env_val "$dep/demo/.env" DEMO_INSTALL_MINUTES)" = 99
minutes_case '2026-12-01T04:00:00Z installed volume=a earlier=b resetNumber=3 seconds=6000' '2026-12-02T04:00:00Z fell-back volume=c seconds=900' '2026-12-03T04:00:00Z installed volume=d earlier=e resetNumber=4 seconds=61' '2026-12-03T04:05:00Z installed volume=f'
check "AC 13: only the latest installed line with seconds= counts (61 s gives 2; a fell-back line and an installed line without seconds are not read)" test "$rc" -eq 0 -a "$(env_val "$dep/demo/.env" DEMO_INSTALL_MINUTES)" = 2
minutes_case '2026-12-03T04:00:00Z installed volume=a earlier=b resetNumber=3 seconds=60'
check "AC 13: exactly 60 s gives 2 (at least 2)" test "$rc" -eq 0 -a "$(env_val "$dep/demo/.env" DEMO_INSTALL_MINUTES)" = 2
minutes_case '2026-12-03T04:00:00Z fell-back volume=a seconds=500' '2026-12-03T04:00:00Z not-due'
check "AC 13: with no installed line with seconds= the step exits 1 and demo/.env is byte-identical" test "$rc" -eq 1 -a "$(sum_of "$dep/demo/.env")" = "$env_before" -a "$(grep -c 'docker compose up' "$calls")" = 0

watch_case() { # watch_case <seconds> <observation lines...>
  new_case watch
  mkdir -p "$dep"
  cp -R "$tree/." "$dep/"
  mkdir -p "$dep/demo/log"
  printf 'DEMO_SITE=demo.test\nDEMO_GATE_COOKIE=CookieFixture1234567890abcdefghijklm\n' > "$dep/demo/.env"
  local s=$1
  shift
  printf '%s\n' "$@" > "$fdir/curl-seq"
  if [ -n "${watch_delay:-}" ]; then echo "$watch_delay" > "$fdir/curl-delay"; fi
  deploy watch "$s"
}
watch_case 20 '503 fresh 503 fresh' '503 fresh 401 -' '200 - 401 -'
check "AC 13: watch prints the per-second states and ends with working after 2 s" bash -c '[ "$1" = 0 ] && [ "$2" = "$(printf "0 503/fresh 503/fresh\n1 503/fresh 401/-\n2 200/- 401/-\nworking after 2 s")" ]' _ "$rc" "$out"
check "AC 13: the gate cookie reaches curl on standard input, never in its arguments, the output or the call log" bash -c '
  grep -q "cookie_on_stdin=yes" "$1" && ! grep -qF "CookieFixture" "$1" && ! printf "%s\n" "$2" | grep -qF "CookieFixture" && ! grep -q "cookie_on_stdin=no" "$1"' _ "$calls" "$out"
check "AC 13: it polls /ocudocket/ and /ocudocket/api/v1/status of the base, once a second" bash -c 'grep -q "https://demo.test/ocudocket/$" "$1" && grep -q "https://demo.test/ocudocket/api/v1/status$" "$1" && [ "$(grep -c "^sleep 1$" "$1")" = 2 ]' _ "$calls"
watch_case 30 '200 - 200 -' '200 - 200 -' '502 - 502 -' '503 fresh 503 fresh' '200 - 200 -'
check "AC 13: an outage after a working start: it waits through the outage and ends at the first working answer after it" test "$rc" -eq 0 -a "$(printf '%s\n' "$out" | tail -n 1)" = "working after 4 s"
watch_case 3 '503 fresh 503 fresh'
check "AC 13: a demo that stays down ends with not working after <limit> s, exit 1" test "$rc" -eq 1 -a "$(printf '%s\n' "$out" | tail -n 1)" = "not working after 3 s" -a "$(printf '%s\n' "$out" | grep -c '^[0-9]* 503/fresh 503/fresh$')" = 4
watch_delay=1
watch_case 3 '503 fresh 503 fresh'
watch_delay=""
check "AC 13: the seconds printed and the limit are real seconds when a probe is slow: two slow probes make 2 s each" bash -c '[ "$1" = 1 ] && [ "$(printf "%s\n" "$2" | grep -c "^[0-9]* 503/fresh 503/fresh$")" = 2 ] && [ "$(printf "%s\n" "$2" | tail -n 1)" = "not working after 3 s" ]' _ "$rc" "$out"
watch_case 2 '200 - 200 -'
check "AC 13: a demo that never stopped working ends with no outage seen, exit 1" test "$rc" -eq 1 -a "$(printf '%s\n' "$out" | tail -n 1)" = "no outage seen in 2 s"
watch_case 5 '503 fresh 503 fresh' '200 install 401 -' '200 - 502 -' '200 - 403 -' '200 - 401 -'
check "AC 13: working needs the page 200 with no proxy header and the status call 200 or 401 with none" bash -c 'printf "%s\n" "$1" | tail -n 1 | grep -qx "working after 4 s"' _ "$out"
watch_case 10 '503 fresh 503 fresh' '404 - 401 -' '200 - 401 gate' '200 - 401 -'
check "AC 13: a page that is not 200, and a status call with a proxy header, are not working" bash -c '[ "$1" = 0 ] && [ "$(printf "%s\n" "$2" | tail -n 1)" = "working after 3 s" ]' _ "$rc" "$out"

# --- failures of single steps ---

new_case expofail
echo 1 > "$fdir/exposure-rc"
deploy --from "$tree" up
check "AC 10: a failed exposure check makes the deploy exit 1 and is logged on the host" bash -c '[ "$1" = 1 ] && grep -q " exposure the exposure check failed" "$2/demo/log/deploy.log"' _ "$rc" "$dep"

new_case validatefail
touch "$fdir/validate-fails"
deploy --from "$tree" up
check "an invalid Caddyfile stops the first deploy before the build, the old project's stop and the install" bash -c '[ "$1" = 1 ] && ! grep -qE "compose build|compose run|project-directory .* stop|^install.sh" "$2" && [ "$(cat "$3/oldstate")" = running ]' _ "$rc" "$calls" "$fdir"
check "caddy's own output of a failed validation goes only to demo/log/validate.log (mode 600), never to the deploy log or the output" bash -c '
  f=$1/demo/log/validate.log
  grep -q "invalid config" "$f" && [ "$(stat -c %a "$f" 2>/dev/null || stat -f %Lp "$f")" = 600 ] && ! grep -q "invalid config" "$1/demo/log/deploy.log" && ! printf "%s\n" "$2" | grep -q "invalid config" && grep -q " validate the proxy.s Caddyfile is not valid" "$1/demo/log/deploy.log"' _ "$dep" "$out"

new_case stopfail
touch "$fdir/old-stop-fails"
deploy --from "$tree" up
check "AC 9: an old project that cannot be stopped rolls back before ./install.sh: the created volume is removed, nothing is installed" bash -c '[ "$1" = 1 ] && grep -q "^volume-removed ocudocket_durable$" "$2" && ! grep -qE "^install.sh" "$2" && [ "$(cat "$3/oldstate")" = running ]' _ "$rc" "$calls" "$fdir"

new_case createfail
touch "$fdir/create-fails"
deploy --from "$tree" up
check "AC 9: a failing docker compose create rolls back before the old project is stopped" bash -c '[ "$1" = 1 ] && grep -q "^volume-removed ocudocket_durable$" "$2" && ! grep -qE "^install.sh|project-directory .* stop" "$2"' _ "$rc" "$calls"

new_case updatefail
deploy --from "$tree" up
touch "$fdir/restart-fails"
: > "$calls"
deploy --from "$tree" up
check "AC 11: a re-run whose restart fails exits 1 and installs nothing" bash -c '[ "$1" = 1 ] && ! grep -qE "^install.sh|compose build|compose run" "$2" && grep -q " update docker compose restart caddy gateway failed" "$3/demo/log/deploy.log"' _ "$rc" "$calls" "$dep"

new_case interrupt
touch "$fdir/install-term"
deploy --from "$tree" up
check "AC 9: an install that is interrupted after the old project was stopped rolls back like a failed one" bash -c '[ "$1" = 1 ] && grep -q " rollback the install was interrupted" "$2/demo/log/deploy.log" && grep -q "^volume-removed ocudocket_durable$" "$3" && [ "$(cat "$4/oldstate")" = running ] && ! grep -q "deploy-host.sh label" "$3"' _ "$rc" "$dep" "$calls" "$fdir"

new_case otherdir
echo 'DEMO_DEPLOY_DIR=Other' >> "$conf"
deploy --from "$tree" up
check "a deploy folder that is not OcuDocket gives the Compose project its name, and the cron line its path" bash -c '[ "$1" = 0 ] && grep -q "@DEMO_VOLUME=other_durable" "$2" && grep -qF "cd \"\$HOME/Other\" && bash demo/host-check.sh" "$3/crontab" && ! grep -qF "OcuDocket" "$3/crontab"' _ "$rc" "$calls" "$fdir"

new_case sameproject
mkdir -p "$c/oldproj/OcuDocket/site"
echo '<html>x</html>' > "$c/oldproj/OcuDocket/site/index.html"
echo "DEMO_DEPLOY_OLD=$c/oldproj/OcuDocket" >> "$conf"
deploy --from "$tree" up
check "an old project that has the new project's Compose name is refused before any change" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "share the Compose project name" && ! grep -q "^rsync" "$3" && [ ! -e "$4" ]' _ "$rc" "$out" "$calls" "$dep"

new_case cronread
printf '0 5 * * * /usr/local/bin/other-job\n' > "$fdir/crontab"
touch "$fdir/crontab-read-fails"
before_cron=$(cat "$fdir/crontab")
deploy --from "$tree" up
check "a crontab that cannot be read is never replaced: no write, the deploy exits 1, and the label is still written" bash -c '[ "$1" = 1 ] && ! grep -q "^crontab-write" "$2" && [ "$(cat "$3/crontab")" = "$4" ] && [ -s "$5/demo/state/deploy.label" ]' _ "$rc" "$calls" "$fdir" "$before_cron" "$dep"
check "the crontab's own error is logged, and its scratch file is not left behind" bash -c 'grep -q " cron crontab -l failed: crontab: cannot open the spool" "$1/demo/log/deploy.log" && [ ! -e "$1/demo/state/crontab.err" ]' _ "$dep"

new_case cronsub
printf '* * * * * cd "$HOME/OcuDocket-old" && bash demo/host-check.sh >/dev/null\n' > "$fdir/crontab"
deploy --from "$tree" up
check "a host-check line of another folder whose name starts with this one does not count as this folder's line" bash -c '[ "$1" = 0 ] && [ "$(grep -c "demo/host-check.sh" "$2/crontab")" = 2 ] && grep -qF "cd \"\$HOME/OcuDocket\" &&" "$2/crontab"' _ "$rc" "$fdir"

new_case notree
mv "$tree/demo/compose.yml" "$tree/demo/compose.yml.off"
deploy --from "$tree" up
check "a tree without the demo files is refused before rsync can strip the host" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "holds no demo deploy files" && ! grep -q "^rsync" "$3"' _ "$rc" "$out" "$calls"

# --- the sections of the host script that need no deploy.sh ---

new_case hosthome
mkdir -p "$dep"
cp -R "$tree/." "$dep/"
mkdir -p "$dep/demo/home"
echo 'owner page' > "$dep/demo/home/index.html"
host_step home "$old"
check "home leaves an existing demo/home/index.html and copies nothing" test "$hrc" -eq 0 -a "$(cat "$dep/demo/home/index.html")" = "owner page" -a ! -e "$dep/demo/home/logo.png"
new_case hosthome2
mkdir -p "$dep" "$c/emptyold"
cp -R "$tree/." "$dep/"
host_step home "$c/emptyold"
check "home with no old site/index.html fails and copies nothing" test "$hrc" -ne 0 -a ! -e "$dep/demo/home/index.html"
new_case hostinstall
mkdir -p "$dep"
cp -R "$tree/." "$dep/"
printf 'x\n' > "$dep/.env"
printf 'x\n' > "$dep/demo/.env"
echo ocudocket_durable > "$fdir/volumes"
host_step install "$old"
check "install refuses a host that is not in the state first, and changes nothing" test "$hrc" -ne 0 -a "$(grep -c 'compose build\|compose run' "$calls")" = 0

# --- the fake ssh reads a call as rsync 3.2 on Linux makes it: ssh -l <user> <host> <command>, which macOS's openrsync words as <user>@<host> ---

new_case sshshape
shaped=$(cd / && env PATH="$fake:$PATH" FAKE_HOME="$home" CALLS="$calls" "$fake/ssh" -l deploy -p 2222 -o StrictHostKeyChecking=no -i /nonexistent host.test echo shaped 2>&1)
check "the fake ssh skips -l and -p with their values, as it does -o and -i, and runs the command" test "$shaped" = shaped
check "the fake ssh logs the call as given" grep -qx 'ssh -l deploy -p 2222 -o StrictHostKeyChecking=no -i /nonexistent host.test echo shaped' "$calls"
shaped=$(cd / && env PATH="$fake:$PATH" FAKE_HOME="$home" CALLS="$calls" "$fake/ssh" -o StrictHostKeyChecking=no deploy@host.test echo shaped 2>&1)
check "the fake ssh runs the command of a user@host call" test "$shaped" = shaped

echo
[ "$fails" -eq 0 ]
