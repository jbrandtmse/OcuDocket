#!/usr/bin/env bash
# Tier 1, no daemon (Story 18.9): the files and facts of the demo route, the outside job's figures, the many presses, the secrets scan
# and the executor timing, read as text. Pins:
#   - the new files exist, parse (bash -n, ast, node --check) and have the modes and shebangs of their kind, and no file of the story
#     goes over 1000 lines;
#   - demo/outside-check.py: `superset` is still the last of the 13 checks, the three new ones come after `weather`, READING_AGE_LIMIT is
#     3,600 s, the figure reads and the sign-out come in that order, and the workflow's header comment names the new checks;
#   - the specs (DW-527): route.spec.mjs and race.spec.mjs keep their guide test and hold no .skip(, .fixme(, .fail( or .only( and no
#     OCD_DEMO_GUIDE, so the guide's test runs on every run; demo/tests/route.test.sh's spec_green wants two passed and no skipped,
#     failed or flaky test, and its route and presses parts both call it; the specs need the variables the stack test gives them;
#     demo/tests/route.test.sh has its four parts and their stack names, each part ending in the teardown;
#   - the deploy: `up` and `update` always send DEMO_WEATHER_SERVICE, OCUDOCKET_WEATHER_SOURCE and OCUDOCKET_STEPS, deploy-host.sh
#     writes them even when empty, and the example files name no value and document nws, the steps 1,2a and the bare gateway address;
#   - no file of the story holds the weather service's real host name, and no new file names a host that is not in a short list of
#     local and test names; no new file holds "blocked", "weak", "vulnerab", "exploit" or "attack";
#   - the addendum: the section for Story 18.9 after the Story 18.10 section, the rows E-250 to E-256 once each, in order, with their facts,
#     and the two new lines of section 3;
#   - the restore intervals (Story 30.4): no tracked file of the demo's deploy and install path (demo/ outside demo/tests/, Dockerfile,
#     docker/, docker-compose.yml, install.sh, reset.sh, .env.example, ci/release-tree.sh) names OCUDOCKET_FRESH_AFTER or
#     OCUDOCKET_FRESH_CAP, the two names src/OcuDocket/Core/Config.cls reads, so the code's defaults carry to a demo install; and a
#     deploy config that names one is refused ("not a name the deploy takes") before any ssh call. No case pins a minute value.
# Needs bash, python3 and node. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

iv=$(mktemp -d "${TMPDIR:-/tmp}/ocd-route-files.XXXXXX") || exit 1
trap 'rm -rf "$iv"' EXIT

addendum=_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md
oc=demo/outside-check.py
wf=.github/workflows/demo-check.yml

# --- the files ---

scripts="demo/press-rows.sh demo/executor-timing.sh demo/tests/route.test.sh ci/tests/demo-outside-lib.sh ci/tests/demo-outside-figures.test.sh ci/tests/demo-presses.test.sh ci/tests/demo-secrets-scan.test.sh ci/tests/demo-route-files.test.sh"
pythons="demo/expected-count.py demo/presses.py demo/secrets-scan.py"
modules="demo/tests/browser/route.spec.mjs demo/tests/browser/race.spec.mjs"
bad=""
for f in $scripts; do
  [ -f "$f" ] || { bad="$bad $f(missing)"; continue; }
  bash -n "$f" 2>/dev/null || bad="$bad $f(parse)"
done
for f in $pythons; do
  [ -f "$f" ] || { bad="$bad $f(missing)"; continue; }
  python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$f" 2>/dev/null || bad="$bad $f(parse)"
done
for f in $modules; do
  [ -f "$f" ] || { bad="$bad $f(missing)"; continue; }
  if command -v node >/dev/null 2>&1; then node --check "$f" 2>/dev/null || bad="$bad $f(parse)"; fi
done
if [ -z "$bad" ]; then pass "the files of Story 18.9 exist and parse"; else fail "a file of Story 18.9 is missing or does not parse:$bad"; fi
for f in demo/press-rows.sh demo/executor-timing.sh demo/tests/route.test.sh ci/tests/demo-outside-figures.test.sh ci/tests/demo-presses.test.sh ci/tests/demo-secrets-scan.test.sh ci/tests/demo-route-files.test.sh; do
  if [ -x "$f" ] && head -n 1 "$f" | grep -qx '#!/usr/bin/env bash'; then pass "$f is executable and starts with its shebang"; else fail "$f is not executable or has no bash shebang"; fi
done
for f in $pythons; do
  if [ -x "$f" ] && head -n 1 "$f" | grep -qx '#!/usr/bin/env python3'; then pass "$f is executable and starts with its shebang"; else fail "$f is not executable or has no python3 shebang"; fi
done
for f in $scripts $pythons $modules demo/outside-check.py demo/release-test.py ci/tests/demo-outside-check.test.sh ci/tests/demo-release-test.test.sh ci/tests/demo-deploy-update.test.sh; do
  if [ "$(wc -l < "$f" | tr -d ' ')" -le 1000 ]; then pass "$f has 1000 lines or fewer"; else fail "$f has more than 1000 lines"; fi
done
for f in $scripts $pythons $modules; do
  if ! LC_ALL=C grep -q '[^[:print:][:space:]]' "$f"; then pass "$f is ASCII"; else fail "$f holds a character that is not ASCII"; fi
done
words_hit=$(for f in $scripts $pythons $modules; do grep -niE 'blocked|weak|vulnerab|exploit|attack' "$f" | sed "s|^|$f:|"; done | grep -v 'ci/tests/demo-route-files.test.sh:' | head -n 3)
if [ -z "$words_hit" ]; then pass "no new file holds blocked, weak, vulnerab, exploit or attack"; else fail "a new file holds a word the project keeps out of public text: $words_hit"; fi
needle="api.""weather.""gov"
real_hit=$(grep -rIl -e "$needle" demo ci/tests/demo-*.sh 2>/dev/null | head -n 3)
if [ -z "$real_hit" ]; then pass "no file of demo/ or ci/tests/demo-* holds the weather service's real host name"; else fail "the real host name is in: $real_hit"; fi
hosts=$(for f in $scripts $pythons $modules demo/tests/overlay.sh demo/tests/stub/weather.Caddyfile demo/tests/stub-weather.yml; do grep -ohE 'https?://[A-Za-z0-9.-]+' "$f"; done | sed -E 's#https?://##' | sort -u | grep -vxE 'gateway|gateway\.invalid|localhost|www\.localhost|127\.0\.0\.1|weather-stub|demo\.ocudocket\.com|elsewhere\.test|weather\.test|demo\.test|host\.example' | tr '\n' ' ')
if [ -z "$hosts" ]; then pass "no file of the story names a host outside the local and test names"; else fail "a host name: $hosts"; fi

# --- demo/outside-check.py ---

checks=$(sed -n '/^CHECKS = (/p' "$oc" | tr -d '()' | sed 's/^CHECKS = //' | tr -d '" ' | tr ',' ' ')
if [ "$checks" = "gate page sign-in status saved-copy host-signal host-check host-alerts weather task-checks decisions reading superset " ] || [ "$checks" = "gate page sign-in status saved-copy host-signal host-check host-alerts weather task-checks decisions reading superset" ]; then pass "demo/outside-check.py has 13 checks, the three new ones after weather, and superset is the last"; else fail "the checks are: $checks"; fi
if grep -qx 'READING_AGE_LIMIT = 3600' "$oc" && grep -q 'age > READING_AGE_LIMIT' "$oc"; then pass "the reading's limit is 3,600 s, and only an age over it alerts"; else fail "READING_AGE_LIMIT"; fi
if grep -q 'def check_task_checks' "$oc" && grep -q 'def check_decisions' "$oc" && grep -q 'def check_reading' "$oc" && grep -q 'expected-count.py' "$oc"; then pass "the three checks and the expected-count reader are in demo/outside-check.py"; else fail "a figure check or the reader is missing"; fi
reads=$(grep -nE '^ +(humidity = )?(check_task_checks|check_decisions)\(client|^ +client\.once\("POST", "/ocudocket/api/logout"' "$oc" | cut -d: -f1 | tr '\n' ' ')
set -- $reads
if [ "$#" = 3 ] && [ "$1" -lt "$2" ] && [ "$2" -lt "$3" ]; then pass "the figure reads come before the one sign-out"; else fail "the order of the reads and the sign-out: $reads"; fi
if grep -q 'task-checks' "$wf" && grep -q 'decisions' "$wf" && grep -q 'reading' "$wf"; then pass "the workflow's header comment names task-checks, decisions and reading"; else fail "the workflow's header does not name the new checks"; fi
if ! grep -vE '^[[:space:]]*#' "$wf" | grep -qE 'task-checks|decisions|reading'; then pass "the workflow's code is unchanged: the new names are in its comment only"; else fail "the new names are in the workflow's code"; fi

# --- the specs and the stack test ---

skip_re='\.(skip|fixme|fail|only)[[:space:]]*\(|OCD_DEMO_GUIDE'
for f in demo/tests/browser/route.spec.mjs demo/tests/browser/race.spec.mjs; do
  case $f in
    *route.spec.mjs) guide_test="test('the guide marks stop-buying as the next step'" ;;
    *) guide_test="guide names the next open item', async" ;;
  esac
  if ! grep -qE "$skip_re" "$f" && grep -qF "$guide_test" "$f"; then pass "$f keeps its guide test and holds no .skip(, .fixme(, .fail(, .only( or OCD_DEMO_GUIDE: its guide test runs on every run"; else fail "$f: its guide test is gone, or a skip or OCD_DEMO_GUIDE is back: $(grep -nE "$skip_re" "$f" | head -n 2 | tr '\n' ' ')"; fi
  if grep -q 'OCD_DEMO_PROXY_URL' "$f" && grep -q 'DEMO_GATE_PASSWORD' "$f" && grep -q 'OCD_DEMO_ROOT' "$f"; then pass "$f reads the proxy's address, the gate password and the repository"; else fail "$f: its variables"; fi
done
if grep -q 'OCD_DEMO_TIMELINE' demo/tests/browser/route.spec.mjs && grep -q 'setTimeout(600_000)' demo/tests/browser/route.spec.mjs; then pass "route.spec.mjs writes its timeline and has a 600 s timeout"; else fail "route.spec.mjs timeline or timeout"; fi
st=demo/tests/route.test.sh
ok=1
for pair in route:demo189r presses:demo189p nws:demo189w timing:demo189t; do
  if ! grep -qE "^  ${pair%%:*}\) name=${pair##*:} ;;" "$st"; then ok=0; fi
done
if [ "$ok" = 1 ]; then pass "$st has its four parts and their stack names"; else fail "$st: the parts and the stack names"; fi
spec_green_line=$(grep -E '^spec_green\(\)' "$st")
eval "$spec_green_line"
printf '  2 passed (11.2s)\n' > "$iv/sg-ok.txt"
printf '  1 skipped\n  2 passed (9s)\n' > "$iv/sg-skipped.txt"
printf '  1 failed\n  2 passed (9s)\n' > "$iv/sg-failed.txt"
printf '  1 flaky\n  2 passed (9s)\n' > "$iv/sg-flaky.txt"
printf '  1 passed (9s)\n' > "$iv/sg-one.txt"
sg_calls=$(grep -cE 'spec_green "\$tmp/(route|race)\.out"' "$st")
if [ -n "$spec_green_line" ] && [ "$sg_calls" = 2 ] && spec_green "$iv/sg-ok.txt" && ! spec_green "$iv/sg-skipped.txt" && ! spec_green "$iv/sg-failed.txt" && ! spec_green "$iv/sg-flaky.txt" && ! spec_green "$iv/sg-one.txt"; then pass "$st: spec_green accepts two passed and refuses a skipped, a failed or a flaky test and a single pass, and the route and presses parts both call it"; else fail "$st: spec_green does not accept exactly two passed with none skipped, failed or flaky, or a part does not call it (calls=$sg_calls): $spec_green_line"; fi
if [ "$(grep -c '^overlay_teardown$' "$st")" = 1 ]; then pass "$st ends each part in the teardown"; else fail "$st: the teardown"; fi
if grep -q 'OCUDOCKET_STEPS=1,2a' "$st" && grep -q 'OCUDOCKET_FRESH_AFTER=1' "$st" && grep -q 'overlay_weather=nws' "$st" && grep -q 'host-check.sh' "$st" && grep -q 'sleep 10' "$st"; then pass "the route stack runs steps 1 and 2a with the restore at 1 minute and the host check every 10 s; the nws part switches the rule on"; else fail "$st: the stack's settings"; fi
if grep -q 'overlay_weather' demo/tests/overlay.sh && grep -q ':8081' demo/tests/stub/weather.Caddyfile && grep -q 'geo+json' demo/tests/stub/weather.Caddyfile && grep -q ':8080' demo/tests/stub/weather.Caddyfile; then pass "the stand-in keeps its :8080 site and gains the :8081 site, and overlay.sh has overlay_weather"; else fail "the stand-in or overlay.sh"; fi

# --- the deploy ---

if grep -q '^always_names="DEMO_WEATHER_SERVICE OCUDOCKET_WEATHER_SOURCE OCUDOCKET_STEPS"$' demo/deploy.sh && grep -q 'is_sent "\$n"' demo/deploy.sh && [ "$(grep -c 'if is_sent "\$n"' demo/deploy.sh)" = 2 ]; then pass "deploy.sh sends the three names on up and on update"; else fail "deploy.sh: always_names or the two sends"; fi
if grep -q 'if \[ "\$s_wsource" = 1 \]; then env_set' demo/deploy-host.sh && grep -q 'if \[ "\$s_steps" = 1 \]; then env_set' demo/deploy-host.sh; then pass "deploy-host.sh configure writes the source and the steps even when empty"; else fail "deploy-host.sh: configure still skips empty values"; fi
for f in demo/.env.example demo/deploy.conf.example; do
  held=$(grep -vE '^[[:space:]]*(#|$)' "$f" | grep -vE '^[A-Z][A-Z0-9_]*=$' | head -n 2)
  if [ -z "$held" ]; then pass "$f names no value"; else fail "$f holds a value: $held"; fi
  if grep -q 'nws' "$f" && grep -q '1,2a' "$f" && grep -q 'http://gateway:8090' "$f"; then pass "$f documents nws, the steps 1,2a and the bare gateway address"; else fail "$f: nws, 1,2a or the gateway address is missing"; fi
done

# The restore intervals are the code's defaults on a demo install: nothing of the deploy and install path sets either name.
interval_files=$(git ls-files demo ':(exclude)demo/tests' Dockerfile docker docker-compose.yml install.sh reset.sh .env.example ci/release-tree.sh)
interval_hit=$(printf '%s\n' "$interval_files" | while IFS= read -r f; do
  [ -f "$f" ] && grep -qE 'OCUDOCKET_FRESH_(AFTER|CAP)' "$f" && printf '%s ' "$f"
done)
cfg=src/OcuDocket/Core/Config.cls
if [ -z "$interval_files" ]; then fail "no tracked file of the demo's deploy and install path was listed"
elif ! grep -qF 'Env("OCUDOCKET_FRESH_AFTER"' "$cfg" || ! grep -qF 'Env("OCUDOCKET_FRESH_CAP"' "$cfg"; then fail "$cfg no longer reads OCUDOCKET_FRESH_AFTER and OCUDOCKET_FRESH_CAP: the scan checks names the code does not read"
elif [ -z "$interval_hit" ]; then pass "no file of the demo's deploy and install path names OCUDOCKET_FRESH_AFTER or OCUDOCKET_FRESH_CAP, the names Config.cls reads"; else fail "a deploy or install file names a restore interval: $interval_hit"; fi
mkdir "$iv/bin"
printf '#!/bin/sh\necho called >> "%s/ssh.log"\nexit 1\n' "$iv" > "$iv/bin/ssh"
chmod +x "$iv/bin/ssh"
for name in OCUDOCKET_FRESH_AFTER OCUDOCKET_FRESH_CAP; do
  printf 'DEMO_DEPLOY_HOST=deploy@host.example\n%s=10\n' "$name" > "$iv/deploy.conf"
  iv_out=$(PATH="$iv/bin:$PATH" bash demo/deploy.sh --config "$iv/deploy.conf" check 2>&1)
  iv_rc=$?
  if [ "$iv_rc" -ne 0 ] && printf '%s\n' "$iv_out" | grep -qF 'not a name the deploy takes' && printf '%s\n' "$iv_out" | grep -qF "$name" && [ ! -e "$iv/ssh.log" ]; then pass "a deploy config line that names $name is refused before any ssh call"; else fail "the deploy config with $name: rc=$iv_rc ssh=$([ -e "$iv/ssh.log" ] && echo called || echo none) $iv_out"; fi
done

# --- the addendum ---

ids=$(grep -oE '^\| E-[0-9]+ ' "$addendum" | tr -d '| ' | tr '\n' ' ')
case $ids in *"E-249 E-250 E-251 E-252 E-253 E-254 E-255 E-256 "*) ok_ids=1 ;; *) ok_ids=0 ;; esac
if [ "$ok_ids" = 1 ]; then pass "the rows E-250 to E-256 follow E-249, once each and in order"; else fail "the rows of the addendum are: $ids"; fi
if [ "$(printf '%s\n' "$ids" | tr ' ' '\n' | grep -c '^E-25[0-6]$')" = 7 ]; then pass "each of E-250 to E-256 appears once"; else fail "a row id repeats or is missing"; fi
sec=$(grep -n '^### The demo route and its figures (Story 18.9, 20[0-9-]*)$' "$addendum" | head -n 1 | cut -d: -f1)
prev=$(grep -n '^### Superset on the demo (Story 18.10' "$addendum" | head -n 1 | cut -d: -f1)
next=$(grep -n '^## 3\. ' "$addendum" | head -n 1 | cut -d: -f1)
if [ -n "$sec" ] && [ -n "$prev" ] && [ -n "$next" ] && [ "$prev" -lt "$sec" ] && [ "$sec" -lt "$next" ]; then pass "the section for Story 18.9 follows the Story 18.10 section and ends at section 3"; else fail "the section's place: $prev $sec $next"; fi
row() { grep -E "^\| $1 " "$addendum"; }
for spec in "E-250|Story 18.9|demo189r|fresh|Demo visitor|Sam's screen|Not due|banner" \
  "E-251|Story 18.9|demo189p|common.error.not-open|one entry|wo browsers" \
  "E-252|Story 18.9|demo189p|presses.py|press-rows.sh|172|spine|ore than two presses|spread_ms" \
  "E-253|Story 18.9|DW-125|3,600 s|open_decisions|expected-count.py|task-checks|AD-21" \
  "E-254|Story 18.9|demo189w|DW-320|User-Agent|weather-source|good|gateway.invalid" \
  "E-255|Story 18.9|DW-445|demo189t|executor-timing.sh|5 s|pending the lead's smoke" \
  "E-256|Story 18.9|U-46|U-58|secrets-scan.py|gate guard|DEMO_RELEASE_DETAIL"; do
  id=${spec%%|*}
  rest=${spec#*|}
  text=$(row "$id")
  miss=""
  old_ifs=$IFS
  IFS='|'
  for needle in $rest; do
    case $text in *"$needle"*) ;; *) miss="$miss [$needle]" ;; esac
  done
  IFS=$old_ifs
  if [ -n "$text" ] && [ -z "$miss" ]; then pass "$id holds its facts"; else fail "$id lacks:$miss"; fi
done
s3=$(sed -n '/^## 3\. /,/^## 4\. /p' "$addendum")
if printf '%s\n' "$s3" | grep -q 'E-254' && printf '%s\n' "$s3" | grep -q 'E-252'; then pass "section 3 points to E-254 (the weather call from the demo host) and E-252 (more than two presses)"; else fail "section 3 does not name E-252 and E-254"; fi
if printf '%s\n' "$s3" | grep -q "pending the lead's smoke"; then pass "section 3 keeps the live figures pending"; else fail "section 3 does not say the live figures are pending"; fi
if ! grep -nE '(^|[^0-9.])(192\.168\.[0-9]+\.[0-9]+|172\.(1[6-9]|2[0-9]|3[01])\.[0-9]+\.[0-9]+)' "$addendum" >/dev/null; then pass "no private network address in the addendum"; else fail "a private address is in the addendum"; fi

[ "$fails" -eq 0 ]
