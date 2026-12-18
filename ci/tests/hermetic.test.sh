#!/usr/bin/env bash
# Tier 1, hermetic: ci/hermetic.py check (no test or CI path reaches the real weather service) against the repository and against a
# temporary copy for each mutant. Pins that the repository passes the four rules, and that each change below makes the check fail
# naming the file (and its line): (a) the pin removed from ci/stack.sh (its write_env line, and its pin value), from
# ci/install-tier/lib.sh and from ci/bare-compose.yml; (b) the real service, or another address, as the weather source in a lane
# (--env), in a python/tests file, in a compose file and in a workflow; (c) the real service's host name in a class, a test script
# and a Python file outside the allowed files; (d) a workflow line that runs docker compose up, run, start or create (also with options), docker run, start or create, or
# install.sh, a workflow job with services: or container:, a step that uses docker://, and an action file under .github/ that runs docker run. It also pins what the check allows: an empty value, a .invalid host, 127.0.0.1 and localhost, a placeholder value, the
# host name in a document, a comment and a step name in a workflow, and docker compose commands that start nothing.
# A setup command that fails is a FAIL. Needs bash, git, tar and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-hermetic.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- .gitignore .github ci src python docker docs .env.example THIRD-PARTY-NOTICES.md docker-compose.yml 'data/weather-sample*.json' | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"
(cd "$base" && git init -q && git add -A)

# run_check <tree>: sets out and rc.
run_check() {
  out=$(cd "$1" && python3 -I ci/hermetic.py check 2>&1)
  rc=$?
}

run_check "$base"
if [ "$rc" -eq 0 ] && [ "$(echo "$out" | grep -c '^PASS')" = 4 ] && ! echo "$out" | grep -q '^FAIL'; then pass "the repository passes the four rules"; else fail "the repository: rc $rc: $out"; fi

n=0
# mutant <name> <rule label> <text the failure must name> <command run in the copy>
mutant() {
  local name=$1 label=$2 where=$3 dir
  shift 3
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >/dev/null 2>&1; then
    fail "$name: the setup command failed"
    rm -rf "$dir"
    return
  fi
  (cd "$dir" && git add -A)
  run_check "$dir"
  if [ "$rc" -eq 1 ] && echo "$out" | grep '^FAIL' | grep -F "$label" | grep -qF "$where"; then pass "$name: FAIL '$label' naming $where"; else fail "$name: rc $rc, wanted a FAIL line with '$label' and '$where': $out"; fi
  rm -rf "$dir"
}
# allowed <name> <command run in the copy>: the check must still pass.
allowed() {
  local name=$1 dir
  shift
  n=$((n + 1))
  dir=$tmp/allowed-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >/dev/null 2>&1; then
    fail "$name: the setup command failed"
    rm -rf "$dir"
    return
  fi
  (cd "$dir" && git add -A)
  run_check "$dir"
  if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL'; then pass "$name: passes"; else fail "$name: rc $rc: $(echo "$out" | grep '^FAIL')"; fi
  rm -rf "$dir"
}

real='https://api.weather''.gov'

# (a) The pins.
mutant "ci/stack.sh without the line that writes the pin" "(a)" "ci/stack.sh" "grep -v 'OCUDOCKET_WEATHER_SOURCE=%s' ci/stack.sh > ci/stack.sh.new && mv ci/stack.sh.new ci/stack.sh"
mutant "ci/stack.sh without the pin's value" "(a)" "ci/stack.sh" "grep -v '^weather_pin=' ci/stack.sh > ci/stack.sh.new && mv ci/stack.sh.new ci/stack.sh"
mutant "ci/install-tier/lib.sh without the pin" "(a)" "ci/install-tier/lib.sh" "grep -v \"printf 'OCUDOCKET_WEATHER_SOURCE=\" ci/install-tier/lib.sh > ci/install-tier/lib.sh.new && mv ci/install-tier/lib.sh.new ci/install-tier/lib.sh"
mutant "ci/bare-compose.yml without the pin" "(a)" "ci/bare-compose.yml" "grep -v 'OCUDOCKET_WEATHER_SOURCE' ci/bare-compose.yml > ci/bare-compose.yml.new && mv ci/bare-compose.yml.new ci/bare-compose.yml"
mutant "ci/bare-compose.yml with a pin that is not the hermetic value" "(a)" "ci/bare-compose.yml" "sed 's#weather-source.invalid#weather-source.example#' ci/bare-compose.yml > ci/bare-compose.yml.new && mv ci/bare-compose.yml.new ci/bare-compose.yml"

# (b) A literal weather source that is not hermetic.
mutant "a lane starts a stack at the real service" "(b)" "ci/install-tier/zz.sh:1" "printf 'bash \"\$stack\" up --env OCUDOCKET_WEATHER_SOURCE=$real\n' > ci/install-tier/zz.sh"
mutant "a lane starts a stack at another host" "(b)" "ci/install-tier/zz.sh:2" "printf 'echo one\nbash \"\$stack\" up --env OCUDOCKET_WEATHER_SOURCE=https://example.com/x\n' > ci/install-tier/zz.sh"
mutant "a python test file sets the weather source" "(b)" "python/tests/zz_test.py:1" "printf 'ENV = \"OCUDOCKET_WEATHER_SOURCE=https://example.com\"\n' > python/tests/zz_test.py"
mutant "a host name that only ends in .invalid in its path" "(b)" "ci/zz.sh:1" "printf 'OCUDOCKET_WEATHER_SOURCE=https://example.com/x.invalid\n' > ci/zz.sh"
mutant "a host with a .invalid user part" "(b)" "ci/zz.sh:1" "printf 'OCUDOCKET_WEATHER_SOURCE=https://x.invalid@example.com/\n' > ci/zz.sh"
mutant "a Python test sets the weather source through a quoted key" "(b)" "python/tests/zz_test.py:1" "printf 'env[\"OCUDOCKET_WEATHER_SOURCE\"] = \"https://example.com\"\n' > python/tests/zz_test.py"
mutant "a JSON-style entry sets the weather source" "(b)" "ci/zz.json:1" "printf '{\"OCUDOCKET_WEATHER_SOURCE\": \"https://example.com\"}\n' > ci/zz.json"
mutant "a web file sets the weather source" "(b)" "web/zz.ts:1" "mkdir -p web && printf 'OCUDOCKET_WEATHER_SOURCE=https://example.com\n' > web/zz.ts"
mutant "a docker file sets the weather source" "(b)" "docker/zz.env:1" "mkdir -p docker && printf 'OCUDOCKET_WEATHER_SOURCE=https://example.com\n' > docker/zz.env"
mutant "a compose file sets the weather source" "(b)" "compose.override.yml:4" "printf 'services:\n  iris:\n    environment:\n      OCUDOCKET_WEATHER_SOURCE: https://example.com\n' > compose.override.yml"
mutant "a workflow sets the weather source" "(b)" ".github/workflows/zz.yml:3" "printf 'jobs:\n  x:\n    env: {OCUDOCKET_WEATHER_SOURCE: \"https://example.com\"}\n' > .github/workflows/zz.yml"
mutant "a test class sets the weather source in a string" "(b)" "src/OcuDocket/Test/Zz.cls:1" "printf '// OCUDOCKET_WEATHER_SOURCE=http://example.com/x\n' > src/OcuDocket/Test/Zz.cls"

# (c) The real service's host name outside the allowed files.
mutant "an Api class names the real service" "(c)" "src/OcuDocket/Api/Zz.cls:1" "printf '// $real\n' > src/OcuDocket/Api/Zz.cls"
mutant "a tier 2 script names the real service" "(c)" "ci/tier2/zz.test.sh:2" "mkdir -p ci/tier2 && printf 'echo one\ncurl $real/x\n' > ci/tier2/zz.test.sh"
mutant "a Python test names the real service" "(c)" "python/tests/zz_test.py:1" "printf 'URL = \"$real\"\n' > python/tests/zz_test.py"
mutant "a workflow names the real service" "(c)" ".github/workflows/zz.yml:1" "printf 'x: $real\n' > .github/workflows/zz.yml"

# (d) A workflow that starts an instance itself.
mutant "a workflow runs docker compose up" "(d)" ".github/workflows/zz.yml:4" "printf 'jobs:\n  x:\n    steps:\n      - run: docker compose up -d\n' > .github/workflows/zz.yml"
mutant "a workflow runs docker compose with options before up" "(d)" ".github/workflows/zz.yml:4" "printf 'jobs:\n  x:\n    steps:\n      - run: docker compose -f ci/bare-compose.yml up -d\n' > .github/workflows/zz.yml"
mutant "a workflow runs docker-compose up" "(d)" ".github/workflows/zz.yml:4" "printf 'jobs:\n  x:\n    steps:\n      - run: docker-compose up\n' > .github/workflows/zz.yml"
mutant "a workflow runs docker run" "(d)" ".github/workflows/zz.yml:4" "printf 'jobs:\n  x:\n    steps:\n      - run: docker run --rm -p 52773:52773 iris\n' > .github/workflows/zz.yml"
mutant "a workflow runs docker compose run" "(d)" ".github/workflows/zz.yml:4" "printf 'jobs:\n  x:\n    steps:\n      - run: docker compose run --rm iris\n' > .github/workflows/zz.yml"
mutant "a workflow runs docker compose start" "(d)" ".github/workflows/zz.yml:4" "printf 'jobs:\n  x:\n    steps:\n      - run: docker compose start\n' > .github/workflows/zz.yml"
mutant "a workflow runs docker container run" "(d)" ".github/workflows/zz.yml:4" "printf 'jobs:\n  x:\n    steps:\n      - run: docker container run iris\n' > .github/workflows/zz.yml"
mutant "a workflow runs install.sh" "(d)" ".github/workflows/zz.yml:4" "printf 'jobs:\n  x:\n    steps:\n      - run: ./install.sh\n' > .github/workflows/zz.yml"
mutant "a workflow job has service containers" "(d)" ".github/workflows/zz.yml:3" "printf 'jobs:\n  x:\n    services:\n      iris:\n        image: iris\n' > .github/workflows/zz.yml"
mutant "a workflow job runs in a container" "(d)" ".github/workflows/zz.yml:3" "printf 'jobs:\n  x:\n    container: iris\n' > .github/workflows/zz.yml"
mutant "a workflow step uses a docker action" "(d)" ".github/workflows/zz.yml:4" "printf 'jobs:\n  x:\n    steps:\n      - uses: docker://iris\n' > .github/workflows/zz.yml"
mutant "an action under .github/ runs docker run" "(d)" ".github/actions/zz/action.yml:4" "mkdir -p .github/actions/zz && printf 'runs:\n  using: composite\n  steps:\n    - run: docker run iris\n' > .github/actions/zz/action.yml"

# What the check allows.
allowed "an empty weather source in a lane" "printf 'bash \"\$stack\" up --env OCUDOCKET_WEATHER_SOURCE=\n' > ci/install-tier/zz.sh"
allowed "a .invalid weather source in a lane" "printf 'bash \"\$stack\" up --env OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid\n' > ci/install-tier/zz.sh"
allowed "a loopback weather source in a lane" "printf 'bash \"\$stack\" up --env OCUDOCKET_WEATHER_SOURCE=http://127.0.0.1:9/zz\nOCUDOCKET_WEATHER_SOURCE=http://localhost:8080/\n' > ci/install-tier/zz.sh"
allowed "a placeholder weather source in a lane" "printf 'bash \"\$stack\" up --env \"OCUDOCKET_WEATHER_SOURCE=\$value\"\nprintf \"OCUDOCKET_WEATHER_SOURCE=%%s\" \"\$x\"\n' > ci/install-tier/zz.sh"
allowed "the weather source in a compose file, empty" "printf 'services:\n  iris:\n    environment:\n      OCUDOCKET_WEATHER_SOURCE: \"\"\n' > compose.override.yml"
allowed "the host name in a document" "printf 'The feed reads $real.\n' > docs/zz.md"
allowed "the host name in README.md (a release tree's README is assembled from docs/readme)" "printf 'The feed reads $real.\n' >> README.md"
allowed "the host name in a recorded sample" "printf '{\"source\": \"$real\"}\n' > data/weather-sample-zz.json"
allowed "a comment and a step name that name docker compose up and install.sh" "printf 'jobs:\n  x:\n    steps:\n      # docker compose up is not run here\n      - name: install.sh is run by ci/tier.sh\n        run: bash ci/tier.sh 2\n' > .github/workflows/zz.yml"
allowed "docker compose commands that start nothing" "printf 'jobs:\n  x:\n    steps:\n      - run: docker compose -f ci/bare-compose.yml config\n      - run: docker compose down\n      - run: docker compose ps\n' > .github/workflows/zz.yml"

[ "$fails" -eq 0 ]
