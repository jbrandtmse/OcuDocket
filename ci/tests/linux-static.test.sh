#!/usr/bin/env bash
# Tier 1, no daemon: ci/linux-static.sh and ci/linux-static.Dockerfile, the static job of .github/workflows/ci.yml in a pinned Linux
# container. Pins:
#   - usage: a bad option, a missing value, an unknown step, a glob outside ci/tests/, a repeat count that is not a positive integer,
#     a spec with no repeat count (and the reverse), a spec beside a step or a glob, a spec outside web/src/ and a CPU count that is
#     not a number exit 2 before anything runs; `--gallery` (a Playwright component spec, run in the gallery build) exits 2 with no
#     --repeat, with a path outside web/components/ or below it, and beside --step, --tests or --spec (each case with a stub docker
#     first on PATH and TMPDIR in the test's folder, so that a call that is not refused records a docker call and exits 0, red);
#   - a valid `--gallery <spec> --repeat 2 --cpus 2` on the host (stub docker) runs one container with --cpus 2 whose command ends in
#     `--inside - - - 2 <spec>`;
#   - the gallery mode inside the container (run_gallery, with the setup helpers, node, npx and mktemp stubbed into a temporary
#     folder): the setup steps, one gallery build and one Playwright call for each run, in that order and each with its exact
#     arguments; `runs=2 passed=2` with exit 0 when both pass; `runs=2 passed=1` with exit 1, the failing run named and Playwright's
#     failing test and error lines printed without colors when the first or the last fails; exit 1 with the build's error and no
#     Playwright call when the build fails;
#   - the full run inside the container (its code run here on the host, each step stubbed, the tier1 step on one passing test in a
#     temporary folder) prints a line for each step and exits 1 when a step fails, also when the tier1 step after it passes, and 0
#     when every step passes;
#   - every image reference is pinned: the Dockerfile's base is Ubuntu 24.04 by @sha256: digest, and the script runs only the image
#     it tags from the hash of the Dockerfile (no other image name, no :latest);
#   - the Node version of the Dockerfile equals the `node-version` of ci.yml's setup-node step, its download is checked against a
#     SHA-256 of 64 hex digits before it is unpacked, and the two sums are 64 hex digits;
#   - the script's list of the static job's `run:` lines equals ci.yml's, line for line (parsed with ruby);
#   - each LINE_* index of the script names the command its step runs (static-checks, npm ci, playwright install, the MCP tests, the
#     YAML parse), so a reordered list of the same lines goes red (DW-414);
#   - the container gets no host Docker socket, runs with --rm under a unique name, mounts the tree read-only, and the host side
#     removes the container on any exit;
#   - the Chromium cache (need_chromium, with the playwright line stubbed so that it records a call and can fail, on temporary
#     folders): no marker, or a marker that holds another lock sum, or no Chromium folder under a marker that equals it, runs the
#     install and writes the lock's sum as the marker; an equal marker runs no install; an install that fails leaves no marker and
#     the step exits 1; and step_web_install (the npm line stubbed too) writes the marker after its install and leaves none, exit 1,
#     when the install fails after an equal marker;
#   - the copy of the tree: the host's list (make_file_list, made in a temporary git repository holding a tracked file, an untracked
#     file, .env, node_modules/x, a tracked file that was deleted and an untracked nested repository) and copy_tree on it leave exactly
#     the tracked and the new files that are not ignored in /work (the list itself holds no deleted file, and nothing of the nested
#     repository is copied), and a folder that is no repository gives no list (FAIL setup);
# then one mutant for each pin group on a temporary copy goes red (the line-index pin has four, the full run one), and so do eight
# behavior mutants: two of the gallery mode (the build leaves out its configuration, the exit ignores a failed run), three of the
# Chromium cache (the old `ls | grep chromium` check, a marker that is not cleared before the install,
# a web-install that runs the playwright line around the marker) and three of the copy (a list made without --exclude-standard, a list
# holding a deleted tracked file, a copy that recurses into a listed folder). Needs bash, ruby, git and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-linux-static.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

script="$root/ci/linux-static.sh"

# --- usage ---------------------------------------------------------------------------------------------------------------------
# A stub docker that records its arguments and exits 0, first on PATH for every run of the script on the host.
mkdir -p "$tmp/bin"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s/docker.calls"\n' "$tmp" > "$tmp/bin/docker"
chmod +x "$tmp/bin/docker"
on_host() { PATH="$tmp/bin:$PATH" TMPDIR="$tmp" bash "$script" "$@" 2>&1 < /dev/null; }

usage_case() { # usage_case <label> <args...>: the script exits 2 and prints a usage text
  local label=$1 out rc
  shift
  out=$(on_host "$@")
  rc=$?
  if [ "$rc" -eq 2 ] && printf '%s' "$out" | grep -q 'ci/linux-static.sh --step'; then
    pass "usage: $label exits 2 with the usage text"
  else
    fail "usage: $label exited $rc: $(printf '%s' "$out" | head -n 2 | tr '\n' ' ')"
  fi
}
usage_case "an unknown option" --bogus
usage_case "--step with no value" --step
usage_case "an unknown step" --step nope
usage_case "--tests outside ci/tests/" --tests 'web/*.sh'
usage_case "--tests with a step other than tier1" --step mcp --tests 'ci/tests/a*.test.sh'
usage_case "--spec with no --repeat" --spec web/src/app/shell/changed-figures.spec.ts
usage_case "--repeat with no --spec" --repeat 3
usage_case "--repeat 0" --spec web/src/app/shell/changed-figures.spec.ts --repeat 0
usage_case "--repeat that is not a number" --spec web/src/app/shell/changed-figures.spec.ts --repeat many
usage_case "--spec beside --step" --spec web/src/app/shell/changed-figures.spec.ts --repeat 2 --step yaml
usage_case "--spec that is not a web spec" --spec ci/tests/x.test.sh --repeat 2
usage_case "--spec that is a Playwright spec, outside web/src/" --spec web/components/feed-health.spec.ts --repeat 2
usage_case "--cpus that is not a number" --cpus lots --step yaml
usage_case "--gallery with no --repeat" --gallery web/components/guide-part1.spec.ts
usage_case "--gallery with --repeat 0" --gallery web/components/guide-part1.spec.ts --repeat 0
usage_case "--gallery beside --step" --gallery web/components/guide-part1.spec.ts --repeat 2 --step yaml
usage_case "--gallery beside --tests" --gallery web/components/guide-part1.spec.ts --repeat 2 --tests 'ci/tests/a*.test.sh'
usage_case "--gallery beside --spec" --gallery web/components/guide-part1.spec.ts --repeat 2 --spec web/src/app/shell/changed-figures.spec.ts
usage_case "--gallery outside web/components/" --gallery web/src/app/shell/changed-figures.spec.ts --repeat 2
usage_case "--gallery below web/components/" --gallery web/components/sub/x.spec.ts --repeat 2
usage_case "--gallery that is not a spec" --gallery web/components/stub.ts --repeat 2
: > "$tmp/docker.calls"
out=$(on_host --gallery web/components/guide-part1.spec.ts --repeat 2 --cpus 2)
rc=$?
case "$rc $(grep '^run ' "$tmp/docker.calls")" in
  "0 run "*" --cpus 2 "*" bash /src/ci/linux-static.sh --inside - - - 2 web/components/guide-part1.spec.ts") pass "usage: a valid --gallery runs one container with --cpus 2 and --inside - - - 2 <spec>" ;;
  *) fail "usage: a valid --gallery exited $rc with docker calls: $(tr '\n' ' ' < "$tmp/docker.calls") $(printf '%s' "$out" | head -n 2 | tr '\n' ' ')" ;;
esac

# --- the pins, as a function of a tree, so that the mutants run the same checks ---------------------------------------------------
# pins <tree>: prints one label for each pin group that does not hold in the tree's ci/linux-static.sh, ci/linux-static.Dockerfile and
# .github/workflows/ci.yml.
pins() {
  local t=$1 dockerfile script yml node_docker node_yml pair name want idx line
  dockerfile=$t/ci/linux-static.Dockerfile
  script=$t/ci/linux-static.sh
  yml=$t/.github/workflows/ci.yml
  # (a) every image reference is pinned
  if ! grep -E '^FROM ' "$dockerfile" | grep -qE '^FROM ubuntu:24\.04@sha256:[0-9a-f]{64}$' || [ "$(grep -cE '^FROM ' "$dockerfile")" -ne 1 ]; then echo "image-pin"; fi
  if grep -nE 'ubuntu|node:|:latest|docker pull' "$script" | grep -qv '^[0-9]*:#'; then echo "image-pin"; fi
  if ! grep -qE '^tag="ocd-linux-static:\$\(sha "\$root/ci/linux-static.Dockerfile"' "$script"; then echo "image-pin"; fi
  # (b) the Node version and the checked download
  node_docker=$(sed -n 's/^ARG NODE_VERSION=//p' "$dockerfile")
  node_yml=$(ruby -ryaml -e 'steps = YAML.load_file(ARGV[0])["jobs"]["static"]["steps"]; puts steps.map { |s| s["uses"].to_s.start_with?("actions/setup-node@") ? s["with"]["node-version"].to_s : nil }.compact.first' "$yml")
  if [ -z "$node_docker" ] || [ "$node_docker" != "$node_yml" ]; then echo "node-version"; fi
  if ! grep -qE '^ARG NODE_SHA256_X64=[0-9a-f]{64}$' "$dockerfile" || ! grep -qE '^ARG NODE_SHA256_ARM64=[0-9a-f]{64}$' "$dockerfile"; then echo "node-checksum"; fi
  if ! grep -q 'sha256sum -c -' "$dockerfile" || ! grep -q 'node-v${NODE_VERSION}-linux-' "$dockerfile"; then echo "node-checksum"; fi
  # (c) the static job's run lines
  ruby -ryaml -e 'steps = YAML.load_file(ARGV[0])["jobs"]["static"]["steps"]; steps.each { |s| s["run"].to_s.each_line { |l| puts l.strip unless l.strip.empty? } }' "$yml" > "$tmp/yml-lines.txt"
  bash "$script" --run-lines > "$tmp/script-lines.txt" 2> /dev/null
  if ! cmp -s "$tmp/yml-lines.txt" "$tmp/script-lines.txt"; then echo "run-lines"; fi
  # (c2) each LINE_* index of the script names the intended command of the run lines it lists (DW-414)
  for pair in 'LINE_STATIC_CHECKS|^bash ci/static-checks\.sh$' 'LINE_NPM_CI|^npm ci --ignore-scripts --no-audit --no-fund$' 'LINE_PLAYWRIGHT|^npx playwright install --with-deps chromium$' 'LINE_MCP|^bash ci/mcp-tests\.sh$' 'LINE_YAML|^ruby -ryaml -e '; do
    name=${pair%%|*}
    want=${pair#*|}
    idx=$(sed -n "s/^$name=\([0-9][0-9]*\)\$/\1/p" "$script")
    line=
    if [ -n "$idx" ] && [ "$(grep -c "^$name=" "$script")" -eq 1 ]; then line=$(sed -n "$((idx + 1))p" "$tmp/script-lines.txt"); fi
    if ! printf '%s\n' "$line" | grep -qE -e "$want"; then echo "line-index"; fi
  done
  # (d) no host Docker socket
  if grep -qE 'docker\.sock|DOCKER_HOST|--privileged' "$script"; then echo "no-socket"; fi
  # (e) --rm, a unique name, the tree read-only, removal on any exit
  if ! grep -q 'args=(--rm --name "$name" -v "$root:/src:ro"' "$script" || ! grep -qE '^name="ocd-linux-static-\$\$-\$RANDOM"' "$script" || ! grep -qE "^trap 'removed' EXIT" "$script" || ! grep -q 'docker rm -f "$name"' "$script"; then echo "container-lifecycle"; fi
}

base=$(pins "$root")
if [ -z "$base" ]; then
  pass "pins: the image is pinned, Node equals ci.yml's and its download is checked, the run lines equal ci.yml's, no socket is passed, the container is --rm, named and removed on exit"
else
  fail "pins: $(printf '%s' "$base" | sort -u | tr '\n' ' ')hold no longer"
fi
lines=$(bash "$script" --run-lines | wc -l | tr -d ' ')
if [ "$lines" -ge 8 ]; then pass "run lines: the script lists $lines lines of the static job"; else fail "run lines: the script lists $lines lines"; fi

# --- the full run's exit code ----------------------------------------------------------------------------------------------------
# full_run <script> <static-checks code> <out>: runs the part of <script> that runs inside the container, as the full run (no --step),
# with copy_tree, the modules, Chromium and every step but tier1 stubbed (static-checks answers <code>, the others 0) and /work a
# temporary folder whose ci/tests/ holds one passing test and one failing demo-* test (and a copy of ci/tier1-files.sh, which lists only the first for the static job); writes the output to <out> and prints the exit code.
full_run() {
  local src=$1 code=$2 out=$3 work
  work=$(mktemp -d "$tmp/work.XXXXXX") || return 1
  mkdir -p "$work/ci/tests"
  printf 'exit 0\n' > "$work/ci/tests/ok.test.sh"
  printf 'exit 1\n' > "$work/ci/tests/demo-bad.test.sh"
  cp "$root/ci/tier1-files.sh" "$work/ci/tier1-files.sh"
  {
    sed -n '1,/^if \[ "\${1:-}" = --inside ]; then$/p' "$src" | sed '$d' | sed "s#/work#$work#g"
    printf 'copy_tree() { :; }\nneed_modules() { :; }\nneed_chromium() { :; }\nstep_static_checks() { return %s; }\n' "$code"
    printf 'step_web_install() { :; }\nstep_mcp() { :; }\nstep_yaml() { :; }\ninside - - - -\n'
  } > "$work/run.sh"
  bash "$work/run.sh" > "$out" 2>&1
  echo $?
}
green=$(full_run "$script" 0 "$tmp/full-green.txt")
red=$(full_run "$script" 1 "$tmp/full-red.txt")
if [ "$green" = 0 ] && [ "$red" = 1 ] && grep -qE '^FAIL static-checks \([0-9.]+ min\)$' "$tmp/full-red.txt" && grep -qE '^PASS tier1 \([0-9.]+ min\)$' "$tmp/full-red.txt" && grep -q '^total ' "$tmp/full-red.txt"; then
  pass "full run: a line for each step, exit 0 when every step passes and 1 when static-checks fails before a passing tier1 step"
else
  fail "full run: exit $green with every step passing and $red with static-checks failing (want 0 and 1): $(tr '\n' ' ' < "$tmp/full-red.txt")"
fi

# --- the gallery mode ----------------------------------------------------------------------------------------------------------------
# gallery_run <script> <failing> <out>: runs run_gallery of <script> for two runs of web/components/x.spec.ts with /work a temporary
# folder; copy_tree is a no-op, and need_modules, need_chromium, node and npx record their calls in order; mktemp writes in that folder.
# <failing> is the number of the Playwright call that fails (0 for none; it prints a failing test and its error, as Playwright's list
# reporter does) or `build` for a failing build (it prints an error). Writes the output to <out>; prints "rc=<n> calls=<a|b|...|>".
gallery_run() {
  local src=$1 failing=$2 out=$3 work
  work=$(mktemp -d "$tmp/gw.XXXXXX") || return 1
  mkdir -p "$work/web/components"
  : > "$work/web/components/x.spec.ts"
  : > "$work/calls"
  {
    sed -n '1,/^if \[ "\${1:-}" = --inside ]; then$/p' "$src" | sed '$d' | sed "s#/work#$work#g"
    sed -e "s#@WORK@#$work#g" -e "s#@FAILING@#$failing#g" << 'STUBS'
copy_tree() { :; }
need_modules() { echo need_modules >> "@WORK@/calls"; }
need_chromium() { echo need_chromium >> "@WORK@/calls"; }
node() { echo "node $*" >> "@WORK@/calls"; }
mktemp() { command mktemp "@WORK@/log.XXXXXX"; }
npx() {
  echo "$*" >> "@WORK@/calls"
  case "$1" in
    ng) [ "@FAILING@" != build ] || { echo 'src/x.ts: error TS2304: the build broke'; return 1; } ;;
    playwright) [ "$(grep -c '^playwright ' "@WORK@/calls")" != "@FAILING@" ] || { printf '  1) [chromium] > components/x.spec.ts:3:1 > x\n\n    Error: expect(received).toBe(expected)\n\n  1 failed\n'; return 1; } ;;
  esac
}
inside - - - 2 web/components/x.spec.ts
STUBS
  } > "$work/run.sh"
  bash "$work/run.sh" > "$out" 2>&1
  echo "rc=$? calls=$(tr '\n' '|' < "$work/calls")"
}

# gallery_failure_shown <out>: the output holds the failing test's line and its error line.
gallery_failure_shown() {
  grep -q '^  1) \[chromium\] > components/x.spec.ts:3:1 > x$' "$1" && grep -q '^    Error: expect(received).toBe(expected)$' "$1"
}

# gallery_check <script>: prints one label for each gallery case that does not come out as wanted.
gallery_check() {
  local src=$1 got setup pw
  setup='need_modules|need_chromium|node tools/generate.mjs|ng build --configuration gallery|'
  pw='playwright test --config playwright.gallery.config.ts components/x.spec.ts|'
  got=$(gallery_run "$src" 0 "$tmp/gallery-green.txt")
  [ "$got" = "rc=0 calls=$setup$pw$pw" ] || echo "gallery: two passing runs gave $got"
  grep -q '^runs=2 passed=2$' "$tmp/gallery-green.txt" || echo "gallery: two passing runs did not print runs=2 passed=2"
  got=$(gallery_run "$src" 1 "$tmp/gallery-red.txt")
  [ "$got" = "rc=1 calls=$setup$pw$pw" ] || echo "gallery: a failing first run gave $got"
  grep -q '^runs=2 passed=1$' "$tmp/gallery-red.txt" || echo "gallery: a failing first run did not print runs=2 passed=1"
  grep -q '^run 1: FAIL ' "$tmp/gallery-red.txt" && grep -q '^run 2: PASS ' "$tmp/gallery-red.txt" || echo "gallery: the failing first run is not named"
  gallery_failure_shown "$tmp/gallery-red.txt" || echo "gallery: a failing first run does not show the failing test and its error"
  got=$(gallery_run "$src" 2 "$tmp/gallery-red2.txt")
  [ "$got" = "rc=1 calls=$setup$pw$pw" ] || echo "gallery: a failing last run gave $got"
  grep -q '^runs=2 passed=1$' "$tmp/gallery-red2.txt" || echo "gallery: a failing last run did not print runs=2 passed=1"
  grep -q '^run 1: PASS ' "$tmp/gallery-red2.txt" && grep -q '^run 2: FAIL ' "$tmp/gallery-red2.txt" || echo "gallery: the failing last run is not named"
  gallery_failure_shown "$tmp/gallery-red2.txt" || echo "gallery: a failing last run does not show the failing test and its error"
  got=$(gallery_run "$src" build "$tmp/gallery-build.txt")
  [ "$got" = "rc=1 calls=$setup" ] || echo "gallery: a failing build gave $got"
  grep -q '^FAIL setup: the gallery build failed$' "$tmp/gallery-build.txt" || echo "gallery: a failing build is not named"
  grep -q 'error TS2304: the build broke' "$tmp/gallery-build.txt" || echo "gallery: a failing build does not show its error"
}
gl=$(gallery_check "$script")
if [ -z "$gl" ]; then pass "gallery: the setup steps, one build and one Playwright call for each run, in order; runs=2 passed=2 and exit 0 when both pass; runs=2 passed=1, exit 1, the run named and its failing test and error shown when the first or the last fails; the build's error and no Playwright call when the build fails"; else fail "$(printf '%s' "$gl" | tr '\n' ' ')"; fi

# --- the Chromium cache and the copy of the tree ---------------------------------------------------------------------------------
sum256() { if command -v sha256sum > /dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }

# inside_part <script> <work> <cache> <src> <list>: the part of the script that runs inside the container, with its folders and
# the file list moved into temporary ones.
inside_part() {
  sed -n '1,/^if \[ "\${1:-}" = --inside ]; then$/p' "$1" | sed '$d' | sed "s#/work#$2#g; s#/cache#$3#g; s#-C /src#-C $4#; s#/ocd-files\.lst#$5#g"
}

# chromium_case <script> <marker: none|same|other> <Chromium folder: yes|no> <install: ok|fail> [<function>]: prints "rc=<n> calls=<n>
# marker=<sum|none>" after the function (need_chromium unless another is given) ran against temporary /work and /cache folders, with the
# playwright line standing in for the install and the npm line making node_modules.
chromium_case() {
  local src=$1 marker=$2 folder=$3 install=$4 fn=${5:-need_chromium} work cache
  work=$(mktemp -d "$tmp/cw.XXXXXX") || return 1
  cache=$(mktemp -d "$tmp/cc.XXXXXX") || return 1
  mkdir -p "$work/web"
  printf 'lock-a\n' > "$work/web/package-lock.json"
  [ "$folder" = no ] || mkdir -p "$cache/pw/chromium-1"
  case $marker in
    same) sum256 "$work/web/package-lock.json" > "$cache/pw.lock" ;;
    other) printf 'another-sum\n' > "$cache/pw.lock" ;;
  esac
  : > "$cache/calls"
  {
    inside_part "$src" "$work" "$cache" /nowhere /nowhere
    printf 'sha256sum() { if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$@"; else command sha256sum "$@"; fi; }\n'
    printf 'npx() { echo run >> "%s/calls"; [ "%s" = ok ]; }\n' "$cache" "$install"
    printf 'npm() { mkdir -p node_modules; }\n'
    printf '%s\nres=$?\n' "$fn"
    printf 'echo "rc=$res calls=$(grep -c run "%s/calls" || true) marker=$(cat "%s/pw.lock" 2>/dev/null || echo none)"\n' "$cache" "$cache"
  } > "$work/run.sh"
  bash "$work/run.sh" 2> /dev/null
}

# chromium_check <script>: prints one label for each Chromium case that does not come out as wanted.
chromium_check() {
  local src=$1 sum want
  sum=$(printf 'lock-a\n' > "$tmp/lock-a" && sum256 "$tmp/lock-a")
  want() { # want <label> <wanted> <got>
    [ "$2" = "$3" ] || echo "chromium: $1 (wanted $2, got $3)"
  }
  want "no marker, a Chromium folder" "rc=0 calls=1 marker=$sum" "$(chromium_case "$src" none yes ok)"
  want "a marker of another lock file" "rc=0 calls=1 marker=$sum" "$(chromium_case "$src" other yes ok)"
  want "an equal marker" "rc=0 calls=0 marker=$sum" "$(chromium_case "$src" same yes ok)"
  want "an equal marker, no Chromium folder" "rc=0 calls=1 marker=$sum" "$(chromium_case "$src" same no ok)"
  want "a failed install after another marker" "rc=1 calls=1 marker=none" "$(chromium_case "$src" other yes fail)"
  want "a failed install with no marker" "rc=1 calls=1 marker=none" "$(chromium_case "$src" none yes fail)"
  want "web-install, a failed install after an equal marker" "rc=1 calls=1 marker=none" "$(chromium_case "$src" same yes fail step_web_install)"
  want "web-install" "rc=0 calls=1 marker=$sum" "$(chromium_case "$src" none no ok step_web_install)"
}

# copy_check <script>: prints one label for each copy case that does not come out as wanted.
copy_check() {
  local src=$1 repo work list got
  repo=$(mktemp -d "$tmp/repo.XXXXXX") || return 1
  work=$(mktemp -d "$tmp/cpw.XXXXXX") || return 1
  list="$tmp/files.lst"
  mkdir -p "$repo/sub" "$repo/node_modules"
  printf '.env\nnode_modules/\n' > "$repo/.gitignore"
  printf 'a\n' > "$repo/tracked.txt"
  printf 'b\n' > "$repo/sub/tracked two.txt"
  printf 'c\n' > "$repo/gone.txt"
  git -C "$repo" init -q && git -C "$repo" add -A && git -C "$repo" -c user.name=t -c user.email=t@example.invalid commit -qm tree || { echo "copy: the test repository could not be made"; return 0; }
  mv "$repo/gone.txt" "$tmp/gone.moved"
  printf 'd\n' > "$repo/untracked.txt"
  printf 'secret\n' > "$repo/.env"
  printf 'e\n' > "$repo/node_modules/x"
  git init -q "$repo/nested" && printf 'f\n' > "$repo/nested/inner.txt"
  (
    eval "$(sed -n '/^make_file_list() {/,/^}/p' "$src")"
    make_file_list "$repo" "$list"
  ) || { echo "copy: the list could not be made"; return 0; }
  {
    inside_part "$src" "$work" /nowhere "$repo" "$list"
    printf 'copy_tree\n'
  } > "$work.run.sh"
  bash "$work.run.sh" > /dev/null 2>&1
  if tr '\0' '\n' < "$list" | grep -qx 'gone.txt'; then echo "copy: the list holds gone.txt, a tracked file that no longer exists"; fi
  got=$(cd "$work" && find . -type f -not -path './.git/*' | LC_ALL=C sort | tr '\n' ' ')
  [ "$got" = "./.gitignore ./sub/tracked two.txt ./tracked.txt ./untracked.txt " ] || echo "copy: /work holds: $got"
  mkdir -p "$tmp/notrepo"
  if (
    eval "$(sed -n '/^make_file_list() {/,/^}/p' "$src")"
    GIT_CEILING_DIRECTORIES="$tmp" make_file_list "$tmp/notrepo" "$tmp/none.lst"
  ) 2> /dev/null; then echo "copy: a folder that is no repository gave a list"; fi
}

cr=$(chromium_check "$script")
if [ -z "$cr" ]; then pass "chromium: installs with no marker or another marker, never with an equal one, and a failed install leaves no marker"; else fail "$(printf '%s' "$cr" | tr '\n' ' ')"; fi
cp_out=$(copy_check "$script")
if [ -z "$cp_out" ]; then pass "copy: /work holds the tracked and the new unignored files only (no .env, no node_modules), and a folder that is no repository gives no list"; else fail "$(printf '%s' "$cp_out" | tr '\n' ' ')"; fi

# behavior_mutant <label> <check function> <old> <new>: the check, run on an edited copy of the script, prints something.
behavior_mutant() {
  local label=$1 check=$2 old=$3 new=$4 got
  cp "$script" "$tmp/behavior.sh"
  if ! python3 -I - "$tmp/behavior.sh" "$old" "$new" << 'PY'
import sys

path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
if old not in text:
    sys.exit(1)
open(path, "w", encoding="utf-8").write(text.replace(old, new, 1))
PY
  then
    fail "mutant $label: the edit did not apply"
    return
  fi
  got=$("$check" "$tmp/behavior.sh")
  if [ -n "$got" ]; then pass "mutant $label: goes red ($(printf '%s' "$got" | head -n 1 | cut -c1-80))"; else fail "mutant $label: the check stayed green"; fi
}
behavior_mutant "the gallery build leaves out its configuration" gallery_check "npx ng build --configuration gallery)" "npx ng build)"
behavior_mutant "the gallery mode exits 0 after a failed run" gallery_check $'  echo "runs=$times passed=$passed"\n  [ "$passed" -eq "$times" ]\n}\n\ninside() {' $'  echo "runs=$times passed=$passed"\n  true\n}\n\ninside() {'
behavior_mutant "any Chromium folder is reused (the old check)" chromium_check "  if [ \"\$(cat /cache/pw.lock 2>/dev/null)\" = \"\$(lock_sum)\" ] && ls /cache/pw" "  if ls /cache/pw"
behavior_mutant "the marker is not cleared before the install" chromium_check "  rm -f /cache/pw.lock
" ""
behavior_mutant "the list holds a tracked file that no longer exists" copy_check "    if [ -e \"\$1/\$path\" ] || [ -L \"\$1/\$path\" ]; then printf '%s\\0' \"\$path\"; fi" "    printf '%s\\0' \"\$path\""
behavior_mutant "the list is made without --exclude-standard" copy_check "ls-files --cached --others --exclude-standard -z |" "ls-files --cached --others -z |"
behavior_mutant "the copy recurses into a listed folder" copy_check "tar -C /src --no-recursion --null" "tar -C /src --null"
behavior_mutant "web-install runs the playwright line around the marker" chromium_check $'  save_modules || return 1\n  install_chromium\n' $'  save_modules || return 1\n  (cd /work/web && eval "${STATIC_RUN_LINES[$LINE_PLAYWRIGHT]}")\n'

# --- the mutants ---------------------------------------------------------------------------------------------------------------------
copy="$tmp/copy"
mutant() { # mutant <label> <wanted pin> <file> <python replace: old> <new>: the copy goes red on the pin
  local label=$1 want=$2 file=$3 old=$4 new=$5 got
  rm -rf "$copy"
  mkdir -p "$copy/ci" "$copy/.github/workflows"
  cp "$root/ci/linux-static.sh" "$root/ci/linux-static.Dockerfile" "$copy/ci/"
  cp "$root/.github/workflows/ci.yml" "$copy/.github/workflows/"
  if ! python3 -I - "$copy/$file" "$old" "$new" << 'PY'
import sys

path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
if old not in text:
    sys.exit(1)
open(path, "w", encoding="utf-8").write(text.replace(old, new, 1))
PY
  then
    fail "mutant $label: the edit did not apply"
    return
  fi
  got=$(pins "$copy" | sort -u)
  if printf '%s\n' "$got" | grep -qx "$want"; then
    pass "mutant $label: goes red on $want"
  else
    fail "mutant $label: wanted $want, got '$(printf '%s' "$got" | tr '\n' ' ')'"
  fi
}
digest=$(sed -n 's/^FROM ubuntu:24.04@\(sha256:[0-9a-f]*\)$/\1/p' "$root/ci/linux-static.Dockerfile")
mutant "an unpinned base image" image-pin ci/linux-static.Dockerfile "@$digest" ""
mutant "a :latest image in the script" image-pin ci/linux-static.sh 'docker run "${args[@]}"' 'docker run "${args[@]}" # ubuntu:latest'
mutant "a tag not made from the Dockerfile" image-pin ci/linux-static.sh 'tag="ocd-linux-static:$(sha "$root/ci/linux-static.Dockerfile"' 'tag="ocd-linux-static:$(sha "$root/ci/other"'
mutant "another Node in the Dockerfile" node-version ci/linux-static.Dockerfile "ARG NODE_VERSION=26.13.1" "ARG NODE_VERSION=26.13.0"
mutant "another Node in ci.yml" node-version .github/workflows/ci.yml "node-version: 26.13.1" "node-version: 26.14.0"
mutant "a download that is not checked" node-checksum ci/linux-static.Dockerfile 'sha256sum -c -' 'sha256sum'
mutant "a sum that is not 64 digits" node-checksum ci/linux-static.Dockerfile "ARG NODE_SHA256_X64=5c06" "ARG NODE_SHA256_X64=5c0"
mutant "a run line of ci.yml changed" run-lines .github/workflows/ci.yml "bash ci/mcp-tests.sh" "bash ci/mcp-tests.sh --all"
mutant "a run line of the script changed" run-lines ci/linux-static.sh "'bash ci/static-checks.sh'" "'bash ci/static-checks.sh --fast'"
mutant "a step added to the job" run-lines .github/workflows/ci.yml "run: bash ci/mcp-tests.sh" "run: |
          bash ci/mcp-tests.sh
          bash ci/extra.sh"
mutant "LINE_MCP pointing at the line before it" line-index ci/linux-static.sh "LINE_MCP=10" "LINE_MCP=9"
mutant "LINE_YAML pointing at the line before it" line-index ci/linux-static.sh "LINE_YAML=11" "LINE_YAML=10"
mutant "LINE_NPM_CI and LINE_PLAYWRIGHT swapped" line-index ci/linux-static.sh "LINE_NPM_CI=1
LINE_PLAYWRIGHT=2" "LINE_NPM_CI=2
LINE_PLAYWRIGHT=1"
mutant "LINE_STATIC_CHECKS pointing at the npm line" line-index ci/linux-static.sh "LINE_STATIC_CHECKS=0" "LINE_STATIC_CHECKS=1"
mutant "the Docker socket passed in" no-socket ci/linux-static.sh 'args=(--rm' 'args=(-v /var/run/docker.sock:/var/run/docker.sock --rm'
mutant "no --rm" container-lifecycle ci/linux-static.sh 'args=(--rm --name' 'args=(--name'
mutant "a name that is not unique" container-lifecycle ci/linux-static.sh 'name="ocd-linux-static-$$-$RANDOM"' 'name="ocd-linux-static"'
mutant "the tree mounted writable" container-lifecycle ci/linux-static.sh '"$root:/src:ro"' '"$root:/src"'

# The full run's mutant: the tier1 step clears the count of the steps before it, so a FAIL before it no longer makes the exit 1.
cp "$script" "$tmp/cleared.sh"
if python3 -I - "$tmp/cleared.sh" << 'PY'
import sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
if text.count("  fails=$before\n") != 1:
    sys.exit(1)
open(path, "w", encoding="utf-8").write(text.replace("  fails=$before\n", "  fails=0\n"))
PY
then
  if [ "$(full_run "$tmp/cleared.sh" 1 "$tmp/full-cleared.txt")" = 0 ]; then pass "mutant tier1 clearing the count of the steps before it: the full run exits 0 after a FAIL, which the full-run check finds"; else fail "mutant tier1 clearing the count of the steps before it: the full run did not exit 0"; fi
else
  fail "mutant tier1 clearing the count of the steps before it: the edit did not apply"
fi

if [ "$fails" -ne 0 ]; then
  echo "FAIL linux-static: $fails check(s) failed"
  exit 1
fi
echo "PASS linux-static: every check passed"
exit 0
