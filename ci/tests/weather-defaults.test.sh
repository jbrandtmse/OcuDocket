#!/usr/bin/env bash
# Tier 1, hermetic (QA, Story 7.10): the two weather-source facts that no other tier-1 test reads as the instance would.
#   - .env.example lists OCUDOCKET_WEATHER_SOURCE as a commented line whose value is the default in OcuDocket.Core.Config
#     (DefaultWeatherSource), under a one-line comment that says it is the weather source and that an empty value makes no fetch;
#     it holds no uncommented line (an install that copies the file keeps the default, it does not pin it);
#   - ci/bare-compose.yml, as docker compose parses it, gives the iris service OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid
#     in its environment (ci/hermetic.py reads the file as text, so a pin line under the wrong key passes it).
# Each check also runs against a mutated copy and must fail there. No request is made; no container is started.
# Needs bash, python3 and docker compose (the compose check is skipped, with a SKIP line, when docker compose is missing).
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-weather-defaults.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# example_ok <env example> <Config.cls>: sets why when the file does not meet the rules above.
example_ok() {
  local file=$1 config=$2 default listed line before
  why=""
  default=$(sed -n 's/^Parameter DefaultWeatherSource = "\(.*\)";$/\1/p' "$config")
  [ -n "$default" ] || { why="Config.cls has no DefaultWeatherSource parameter line"; return 1; }
  listed=$(grep -c '^#OCUDOCKET_WEATHER_SOURCE=' "$file")
  [ "$listed" = 1 ] || { why="$listed commented OCUDOCKET_WEATHER_SOURCE lines, wanted 1"; return 1; }
  grep -q '^OCUDOCKET_WEATHER_SOURCE=' "$file" && { why="an uncommented OCUDOCKET_WEATHER_SOURCE line"; return 1; }
  line=$(grep -n '^#OCUDOCKET_WEATHER_SOURCE=' "$file" | cut -d: -f1)
  [ "$(sed -n "${line}p" "$file")" = "#OCUDOCKET_WEATHER_SOURCE=$default" ] || { why="the listed value is not the default $default"; return 1; }
  [ "$line" -gt 1 ] || { why="no comment line above the entry"; return 1; }
  before=$(sed -n "$((line - 1))p" "$file")
  case $before in
    "#"*) ;;
    *) why="the line above the entry is not a comment"; return 1 ;;
  esac
  case $before in
    *"weather source"*) ;;
    *) why="the comment above the entry does not say it is the weather source"; return 1 ;;
  esac
  case $before in
    *"empty"*"no fetch"*) ;;
    *) why="the comment above the entry does not say an empty value makes no fetch"; return 1 ;;
  esac
  return 0
}

if example_ok "$root/.env.example" "$root/src/OcuDocket/Core/Config.cls"; then pass ".env.example lists OCUDOCKET_WEATHER_SOURCE with the Config default and a comment"; else fail ".env.example: $why"; fi

# mutant_example <name> <sed program for .env.example>
mutant_example() {
  local name=$1 prog=$2
  sed "$prog" "$root/.env.example" > "$tmp/env.example"
  if example_ok "$tmp/env.example" "$root/src/OcuDocket/Core/Config.cls"; then fail ".env.example mutant ($name): the check passed"; else pass ".env.example mutant ($name): fails ($why)"; fi
}
mutant_example "the entry removed" '/^#OCUDOCKET_WEATHER_SOURCE=/d'
mutant_example "the default changed to the empty value" 's|^#OCUDOCKET_WEATHER_SOURCE=.*|#OCUDOCKET_WEATHER_SOURCE=|'
mutant_example "the default changed to another host" 's|^#OCUDOCKET_WEATHER_SOURCE=.*|#OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid|'
mutant_example "the entry uncommented" 's|^#OCUDOCKET_WEATHER_SOURCE=|OCUDOCKET_WEATHER_SOURCE=|'
mutant_example "the comment removed" '/^# The live feed.s weather source/d'
mutant_example "the empty-value sentence removed" 's| An empty value (OCUDOCKET_WEATHER_SOURCE=) makes no fetch\.||'

# pin_of <compose file>: the iris service's OCUDOCKET_WEATHER_SOURCE as docker compose resolves it ("" when it holds none), or
# compose-failed when docker compose cannot read the file or it has no iris service, so a broken mutant never passes as caught.
pin_of() {
  local json
  json=$(OCUDOCKET_WEB_PORT=24999 docker compose -f "$1" config --format json 2> "$tmp/compose.err") || { echo compose-failed; return; }
  printf '%s' "$json" | python3 -I -c 'import json, sys; s = json.loads(sys.stdin.read() or "{}").get("services") or {}; print((s["iris"].get("environment") or {}).get("OCUDOCKET_WEATHER_SOURCE", "") if "iris" in s else "compose-failed")'
}

if docker compose version > /dev/null 2>&1; then
  pin=$(pin_of "$root/ci/bare-compose.yml")
  if [ "$pin" = "https://weather-source.invalid" ]; then pass "ci/bare-compose.yml: docker compose gives iris OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid"; else fail "ci/bare-compose.yml: docker compose gives '$pin' ($(head -c 200 "$tmp/compose.err"))"; fi

  # The line under another key (labels, a valid compose file): ci/hermetic.py's text rule still finds it, the environment lacks it.
  sed 's|^    environment:$|    labels:|' "$root/ci/bare-compose.yml" > "$tmp/no-env-key.yml"
  mutant=$(pin_of "$tmp/no-env-key.yml")
  if [ "$mutant" = "https://weather-source.invalid" ] || [ "$mutant" = compose-failed ]; then fail "bare compose mutant (the line under labels, not environment): compose gives '$mutant'"; else pass "bare compose mutant (the line under labels, not environment): compose gives '${mutant}', not the pin"; fi

  # The real service's address is read from Config (its default), so no literal of it stands in a test file.
  real=$(sed -n 's/^Parameter DefaultWeatherSource = "\(.*\)";$/\1/p' "$root/src/OcuDocket/Core/Config.cls")
  sed "s|^      OCUDOCKET_WEATHER_SOURCE: .*|      OCUDOCKET_WEATHER_SOURCE: $real|" "$root/ci/bare-compose.yml" > "$tmp/real.yml"
  mutant=$(pin_of "$tmp/real.yml")
  if [ "$mutant" = "https://weather-source.invalid" ] || [ "$mutant" = compose-failed ]; then fail "bare compose mutant (the real service): compose gives '$mutant'"; else pass "bare compose mutant (the real service): compose gives '${mutant}', not the pin"; fi
else
  echo "SKIP docker compose is not available: the bare compose checks did not run"
fi

[ "$fails" -eq 0 ]
