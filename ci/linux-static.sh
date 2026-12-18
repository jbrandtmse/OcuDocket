#!/usr/bin/env bash
# Runs the steps of the `static` job of .github/workflows/ci.yml inside a pinned Linux container, so that a test that is red only on
# GitHub's runner can be seen red here before a hosted run is spent. The container is built from ci/linux-static.Dockerfile (Ubuntu
# 24.04 pinned by digest, Node at exactly the `node-version` of ci.yml with its download checked against its SHA-256, Ruby, Python 3,
# git, the Docker CLI with the compose plugin and no daemon, and the shared libraries of Chromium). The repository is mounted read-only.
# The host makes the list of the files to copy with `git ls-files --cached --others --exclude-standard -z` (the tracked files and the
# new files that are not ignored, skipping a path that no longer exists) in a file under TMPDIR, which it mounts read-only and
# removes on any exit; the container copies exactly that list, so no ignored file (.env, node_modules, dist*, generated files) is
# copied. Tests that call git get a repository made inside the container from that copy. No Docker socket is passed in. The container
# runs with --rm under a unique name and is removed on any exit. The one thing kept between calls is a cache folder on the host
# (under TMPDIR, default /tmp): npm's cache, the Chromium download and the web/node_modules of the last `npm ci`, so that one step
# can run alone in a later call. The web/node_modules and the Chromium download are reused only when the sum of
# web/package-lock.json equals the one written after the complete install that made them (web-node_modules.lock and pw.lock); an
# install that fails leaves no marker.
#
#   ci/linux-static.sh                         every step, in the job's order
#   ci/linux-static.sh --step <name>           one step: static-checks, web-install, tier1, mcp or yaml
#   ci/linux-static.sh --step tier1 --tests <glob>
#                                              only the tier 1 shell tests that the glob matches, for example 'ci/tests/[a-m]*.test.sh',
#                                              so that each call fits ten minutes (without --step, the glob narrows the tier1 step);
#                                              with no glob the tier1 step runs the files of `ci/tier1-files.sh static`; the demo files
#                                              are the `demo-tier1` job's, run here with --step tier1 --tests 'ci/tests/demo-*.test.sh'
#                                              (the image has no rsync, so the demo-deploy files print SKIP and pass there unchecked)
#   ci/linux-static.sh --spec <web/src spec> --repeat <N> [--cpus <n>]
#                                              runs `ng test --watch=false --include <spec>` N times with the container limited to n CPUs
#                                              (docker --cpus, for example 0.5) and prints `runs=N passed=P`; exit 1 unless every run passed
#   ci/linux-static.sh --gallery <web/components/NAME.spec.ts> --repeat <N> [--cpus <n>]
#                                              builds the gallery once (`ng build --configuration gallery`), runs the Playwright component
#                                              spec N times with `playwright.gallery.config.ts` in Chromium, prints `run i: PASS|FAIL
#                                              (<s> s)` for each run and `runs=N passed=P`; exit 1 unless every run passed
#   ci/linux-static.sh --run-lines             prints the `run:` lines of the job as this script holds them, and runs nothing
#
# Each step prints `PASS <step> (<m> min)` or `FAIL <step> (<m> min)`, then the total minutes; the exit code is 1 on any FAIL. A bad
# option or a missing value exits 2. TMPDIR is honored.
set -u

usage() {
  sed -n '/^#   ci\/linux-static.sh /,/^# Each step/p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

# The run: lines of the static job, as .github/workflows/ci.yml holds them (ci/tests/linux-static.test.sh compares the two).
STATIC_RUN_LINES=(
  'bash ci/static-checks.sh'
  'npm ci --ignore-scripts --no-audit --no-fund'
  'npx playwright install --with-deps chromium'
  'status=0'
  'files=$(bash ci/tier1-files.sh static) && [ -n "$files" ] || exit 1'
  'for test in $files; do'
  'echo "== $test"'
  'bash "$test" || status=1'
  'done'
  'exit "$status"'
  'bash ci/mcp-tests.sh'
  "ruby -ryaml -e 'YAML.load_file(\".github/workflows/ci.yml\"); YAML.load_file(\"docker-compose.yml\")'"
)
LINE_STATIC_CHECKS=0
LINE_NPM_CI=1
LINE_PLAYWRIGHT=2
LINE_MCP=10
LINE_YAML=11
STEPS="static-checks web-install tier1 mcp yaml"

minutes() { awk -v s="$1" 'BEGIN { printf "%.1f", s / 60 }'; }

# ---------------------------------------------------------------------------------------------------------------------------------
# Inside the container
# ---------------------------------------------------------------------------------------------------------------------------------
fails=0
report() { # report <PASS|FAIL> <name> <seconds>
  printf '%s %s (%s min)\n' "$1" "$2" "$(minutes "$3")"
  [ "$1" = PASS ] || fails=$((fails + 1))
}

# The files to copy, as the host wrote them (make_file_list), NUL-separated, relative to /src; a listed folder (an untracked nested
# repository) is made empty, its contents are not copied.
copy_tree() {
  mkdir -p /work
  tar -C /src --no-recursion --null -T /ocd-files.lst -cf - | tar -C /work --no-same-owner -xf -
  (
    cd /work || exit 1
    git init -q . && git add -A >/dev/null 2>&1 && git -c user.name=ci -c user.email=ci@example.invalid commit -qm tree >/dev/null 2>&1
  ) || { echo "FAIL setup: the copy of the tree could not be made into a repository"; exit 1; }
}

lock_sum() { sha256sum /work/web/package-lock.json | cut -d' ' -f1; }

save_modules() {
  rm -f /cache/web-node_modules.lock && tar -C /work/web -cf /cache/web-node_modules.tar node_modules && lock_sum > /cache/web-node_modules.lock
}

# web/node_modules: the one of the last `npm ci` when its lock file is this one, else a new `npm ci`.
need_modules() {
  [ -d /work/web/node_modules ] && return 0
  if [ -f /cache/web-node_modules.tar ] && [ "$(cat /cache/web-node_modules.lock 2>/dev/null)" = "$(lock_sum)" ]; then
    tar -C /work/web -xf /cache/web-node_modules.tar && return 0
  fi
  (cd /work/web && eval "${STATIC_RUN_LINES[$LINE_NPM_CI]}") || return 1
  save_modules
}

# Chromium: the download of the last complete install when its marker holds this lock file's sum, else a new install. The marker is
# cleared before the install and written only after it exits 0.
install_chromium() {
  rm -f /cache/pw.lock
  (cd /work/web && eval "${STATIC_RUN_LINES[$LINE_PLAYWRIGHT]}") || return 1
  lock_sum > /cache/pw.lock
}

need_chromium() {
  if [ "$(cat /cache/pw.lock 2>/dev/null)" = "$(lock_sum)" ] && ls /cache/pw 2>/dev/null | grep -q '^chromium'; then return 0; fi
  install_chromium
}

step_static_checks() {
  (cd /work && eval "${STATIC_RUN_LINES[$LINE_STATIC_CHECKS]}")
}

step_web_install() {
  (cd /work/web && eval "${STATIC_RUN_LINES[$LINE_NPM_CI]}") || return 1
  save_modules || return 1
  install_chromium
}

step_tier1() { # step_tier1 <glob>: one line for each test; the step's own line, which run_step prints, is the one that counts
  local glob=$1 status=0 test t0 count=0 before=$fails
  need_modules || return 1
  need_chromium || return 1
  cd /work || return 1
  shopt -s nullglob
  # shellcheck disable=SC2086
  for test in $glob; do
    count=$((count + 1))
    echo "== $test"
    t0=$SECONDS
    if bash "$test"; then report PASS "$test" $((SECONDS - t0)); else report FAIL "$test" $((SECONDS - t0)); status=1; fi
  done
  fails=$before
  [ "$count" -gt 0 ] || { echo "no test matches $glob"; return 1; }
  return "$status"
}

step_mcp() {
  (cd /work && eval "${STATIC_RUN_LINES[$LINE_MCP]}")
}

step_yaml() {
  (cd /work && eval "${STATIC_RUN_LINES[$LINE_YAML]}")
}

run_step() { # run_step <name> [glob]
  local name=$1 t0=$SECONDS rc=0
  case $name in
    static-checks) step_static_checks || rc=$? ;;
    web-install) step_web_install || rc=$? ;;
    tier1) step_tier1 "$2" || rc=$? ;;
    mcp) step_mcp || rc=$? ;;
    yaml) step_yaml || rc=$? ;;
  esac
  if [ "$rc" -eq 0 ]; then report PASS "$name" $((SECONDS - t0)); else report FAIL "$name" $((SECONDS - t0)); fi
}

run_spec() { # run_spec <repo-relative spec> <times>
  local spec=$1 times=$2 passed=0 i t0 log
  need_modules || { echo "FAIL setup: npm ci failed"; return 1; }
  [ -f "/work/$spec" ] || { echo "FAIL setup: $spec is not in the tree"; return 1; }
  (cd /work/web && node tools/generate.mjs >/dev/null) || { echo "FAIL setup: the generators failed"; return 1; }
  log=$(mktemp)
  for i in $(seq 1 "$times"); do
    t0=$SECONDS
    if (cd /work/web && npx ng test --watch=false --include "${spec#web/}") > "$log" 2>&1; then
      passed=$((passed + 1))
      echo "run $i: PASS ($((SECONDS - t0)) s; $(sed 's/\x1b\[[0-9;]*m//g' "$log" | sed -n 's/^ *Duration *//p' | tail -n 1 | sed 's/ (.*//') in vitest)"
    else
      echo "run $i: FAIL ($((SECONDS - t0)) s)"
      grep -E "$(printf '\xc3\x97')|FAIL|Error|timed out" "$log" | head -n 6
    fi
  done
  echo "runs=$times passed=$passed"
  [ "$passed" -eq "$times" ]
}

run_gallery() { # run_gallery <repo-relative Playwright spec> <times>: the gallery is built once; each run is one Playwright call
  local spec=$1 times=$2 passed=0 i t0 log
  [ -f "/work/$spec" ] || { echo "FAIL setup: $spec is not in the tree"; return 1; }
  need_modules || { echo "FAIL setup: npm ci failed"; return 1; }
  need_chromium || { echo "FAIL setup: the Chromium install failed"; return 1; }
  (cd /work/web && node tools/generate.mjs >/dev/null) || { echo "FAIL setup: the generators failed"; return 1; }
  log=$(mktemp)
  (cd /work/web && npx ng build --configuration gallery) > "$log" 2>&1 || {
    echo "FAIL setup: the gallery build failed"
    tail -n 15 "$log"
    return 1
  }
  for i in $(seq 1 "$times"); do
    t0=$SECONDS
    if (cd /work/web && npx playwright test --config playwright.gallery.config.ts "${spec#web/}") > "$log" 2>&1; then
      passed=$((passed + 1))
      echo "run $i: PASS ($((SECONDS - t0)) s)"
    else
      echo "run $i: FAIL ($((SECONDS - t0)) s)"
      sed 's/\x1b\[[0-9;]*m//g' "$log" > "$log.txt"
      grep -E '^ *[0-9]+\) \[chromium\]|^ +[A-Za-z]*Error: |^ *[0-9]+ failed' "$log.txt" | head -n 20 | grep . || tail -n 15 "$log.txt"
    fi
  done
  echo "runs=$times passed=$passed"
  [ "$passed" -eq "$times" ]
}

inside() { # inside <step|-> <glob|-> <spec|-> <times|-> [<gallery spec|->]
  local step=$1 glob=$2 spec=$3 times=$4 gallery=${5:--} t0=$SECONDS rc=0 name
  export PLAYWRIGHT_BROWSERS_PATH=/cache/pw NPM_CONFIG_CACHE=/cache/npm HOME=${HOME:-/home/runner}
  copy_tree
  [ "$glob" != - ] || glob=$(cd /work && bash ci/tier1-files.sh static)
  if [ "$spec" != - ]; then
    run_spec "$spec" "$times" || rc=1
    echo "total $(minutes $((SECONDS - t0))) min"
    exit "$rc"
  fi
  if [ "$gallery" != - ]; then
    run_gallery "$gallery" "$times" || rc=1
    echo "total $(minutes $((SECONDS - t0))) min"
    exit "$rc"
  fi
  if [ "$step" != - ]; then
    run_step "$step" "$glob"
  else
    for name in $STEPS; do run_step "$name" "$glob"; done
  fi
  echo "total $(minutes $((SECONDS - t0))) min"
  [ "$fails" -eq 0 ]
}

if [ "${1:-}" = --inside ]; then
  shift
  inside "$@"
  exit $?
fi

# ---------------------------------------------------------------------------------------------------------------------------------
# On the host
# ---------------------------------------------------------------------------------------------------------------------------------
# make_file_list <repository> <file>: writes the NUL-separated paths of the tracked files and the new files that are not ignored,
# leaving out a path that no longer exists. Fails when the list cannot be made.
make_file_list() {
  git -C "$1" ls-files --cached --others --exclude-standard -z | while IFS= read -r -d '' path; do
    if [ -e "$1/$path" ] || [ -L "$1/$path" ]; then printf '%s\0' "$path"; fi
  done > "$2"
  [ "${PIPESTATUS[0]}" -eq 0 ]
}

step=- glob=- spec=- gallery=- times=- cpus=
while [ $# -gt 0 ]; do
  case $1 in
    --run-lines) printf '%s\n' "${STATIC_RUN_LINES[@]}"; exit 0 ;;
    --step) [ $# -ge 2 ] || usage; step=$2; shift 2 ;;
    --tests) [ $# -ge 2 ] || usage; glob=$2; shift 2 ;;
    --spec) [ $# -ge 2 ] || usage; spec=$2; shift 2 ;;
    --gallery) [ $# -ge 2 ] || usage; gallery=$2; shift 2 ;;
    --repeat) [ $# -ge 2 ] || usage; times=$2; shift 2 ;;
    --cpus) [ $# -ge 2 ] || usage; cpus=$2; shift 2 ;;
    *) usage ;;
  esac
done
if [ "$step" != - ]; then
  case " $STEPS " in *" $step "*) ;; *) usage ;; esac
fi
if [ "$glob" != - ]; then
  case $glob in ci/tests/*.test.sh) ;; *) usage ;; esac
  [ "$step" = - ] || [ "$step" = tier1 ] || usage
fi
if [ "$spec" != - ] || [ "$gallery" != - ] || [ "$times" != - ]; then
  [ "$spec" != - ] || [ "$gallery" != - ] || usage
  [ "$spec" = - ] || [ "$gallery" = - ] || usage
  [ "$times" != - ] || usage
  [ "$step" = - ] && [ "$glob" = - ] || usage
  case $times in '' | *[!0-9]* | 0*) usage ;; esac
  if [ "$spec" != - ]; then
    case $spec in web/src/*.spec.ts) ;; *) usage ;; esac
  else
    case $gallery in web/components/*/*) usage ;; web/components/*.spec.ts) ;; *) usage ;; esac
  fi
fi
if [ -n "$cpus" ]; then
  case $cpus in '' | *[!0-9.]* | *.*.* | .) usage ;; esac
fi

root=$(cd "$(dirname "$0")/.." && pwd)
command -v docker >/dev/null 2>&1 || { echo "FAIL linux-static: docker is not on the PATH" >&2; exit 1; }
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
tag="ocd-linux-static:$(sha "$root/ci/linux-static.Dockerfile" | cut -c1-12)"
cache="${TMPDIR:-/tmp}/ocd-linux-static-cache-$(id -u)"
mkdir -p -m 0700 "$cache" && [ -O "$cache" ] || { echo "FAIL linux-static: $cache cannot be made" >&2; exit 1; }
name="ocd-linux-static-$$-$RANDOM"
filelist=
removed() {
  docker rm -f "$name" >/dev/null 2>&1
  [ -z "$filelist" ] || rm -f "$filelist"
}
trap 'removed' EXIT
trap 'removed; exit 130' INT TERM

if ! docker image inspect "$tag" >/dev/null 2>&1; then
  echo "building $tag"
  docker build -q -f "$root/ci/linux-static.Dockerfile" -t "$tag" "$root/ci" >/dev/null || { echo "FAIL linux-static: the image did not build" >&2; exit 1; }
fi

filelist=$(mktemp "${TMPDIR:-/tmp}/ocd-linux-static-files.XXXXXX") && chmod 0644 "$filelist" || { echo "FAIL setup: the list of files to copy cannot be made" >&2; exit 1; }
make_file_list "$root" "$filelist" || { echo "FAIL setup: the list of files to copy cannot be made (git ls-files failed)" >&2; exit 1; }
args=(--rm --name "$name" -v "$root:/src:ro" -v "$cache:/cache")
args+=(-v "$filelist:/ocd-files.lst:ro")
[ -z "$cpus" ] || args+=(--cpus "$cpus")
t0=$SECONDS
docker run "${args[@]}" "$tag" bash /src/ci/linux-static.sh --inside "$step" "$glob" "$spec" "$times" "$gallery"
rc=$?
echo "linux-static: $(minutes $((SECONDS - t0))) min in all, exit $rc"
exit "$rc"
