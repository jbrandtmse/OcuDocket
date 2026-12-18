# Sourced by demo/tests/stack.test.sh and demo/tests/host-check.test.sh: the demo overlay on a throwaway stack of ci/stack.sh, and its
# teardown. The caller sets root (the repository), stack (ci/stack.sh), name (the stack's name), tmp (a scratch folder) and the
# functions pass and fail, and sets fails to 0. These functions set dir, project, http_port, https_port, gate_password, gate_cookie,
# base and cookie_hdr, which the caller reads.
#
#   overlay_prepare            clears COMPOSE_* variables and removes a stack of the same name left by an earlier run
#   overlay_up <ci/stack.sh up arguments>  starts the stack and sets dir and project (PASS or FAIL; returns 1 on a failure). ci/stack.sh
#                              takes only a local weather source (localhost, 127.0.0.1 or a .invalid host), and the install records the
#                              source. An argument pair --env OCUDOCKET_WEATHER_SOURCE=<address> whose host is `gateway` is passed with
#                              the host `gateway.invalid`, which demo/tests/stub-weather.yml gives the gateway as a network alias on the
#                              network inside: the instance reaches the gateway by it
#   overlay_configure          picks two free ports, makes the gate secrets, appends the overlay lines to the stack's .env and writes
#                              demo/.env (mode 600), with the stand-in weather source. With overlay_weather=nws (set by the caller before
#                              overlay_configure) the gateway runs the National Weather Service rule against the stand-in's second site
#                              (weather-stub:8081, which answers the feed's three paths from demo/tests/stub/nws/ of the stack's folder);
#                              the caller passes overlay_gateway, the gateway's bare address, as the instance's source to overlay_up
#   wait_healthy <seconds>     succeeds once the stack's iris service is running and healthy
#   overlay_start              docker compose up -d with the overlay, then wait_healthy 420 (PASS or FAIL)
#   wait_proxy <seconds>       succeeds once the proxy serves its gate page; the last answer's code is in proxy_code
#   open_gate                  sets cookie_hdr from the gate password
#   overlay_cleanup            silent teardown (the caller's EXIT trap): compose down, ci/stack.sh down, the project's networks
#   overlay_teardown           the same, then PASS or FAIL for what is left of the project and of the stack's listing

secret() { LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c "$1"; }
stack_field() { printf '%s\n' "$1" | sed -n "s/^$2=//p" | head -n 1; }
port_taken() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }
free_port() {
  local p i=0
  while [ "$i" -lt 200 ]; do
    p=$((25000 + RANDOM % 1000))
    if ! port_taken "$p"; then
      printf '%s' "$p"
      return 0
    fi
    i=$((i + 1))
  done
  return 1
}

dir=""
project=""
overlay_weather=""
overlay_gateway="http://gateway:8090"

overlay_prepare() {
  unset COMPOSE_FILE COMPOSE_PROJECT_NAME OCUDOCKET_WEB_PORT
  # A stack of an earlier run is removed first: this name is this test's own.
  bash "$stack" down --name "$name" >/dev/null 2>&1 </dev/null
}

overlay_up() {
  local t0=$SECONDS up_out up_rc a
  local args=()
  # ci/stack.sh refuses a weather source that is not local: the gateway's address goes in under its alias.
  for a in "$@"; do
    case $a in
      OCUDOCKET_WEATHER_SOURCE=*)
        a=$(printf '%s' "$a" | sed 's#^\(OCUDOCKET_WEATHER_SOURCE=https\{0,1\}://\)gateway\([:/]\)#\1gateway.invalid\2#')
        ;;
    esac
    args+=("$a")
  done
  up_out=$(bash "$stack" up --name "$name" ${args[@]+"${args[@]}"} 2>&1)
  up_rc=$?
  dir=$(stack_field "$up_out" dir)
  project=$(stack_field "$up_out" project)
  if [ "$up_rc" -eq 0 ] && [ -d "$dir" ] && [ -n "$project" ]; then
    pass "stack $name is up with the demo setting on ($((SECONDS - t0)) s)"
  else
    fail "ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | grep -vi password | tail -n 6)"
    return 1
  fi
}

overlay_configure() {
  http_port=$(free_port)
  https_port=$(free_port)
  if [ -z "$http_port" ] || [ -z "$https_port" ] || [ "$http_port" = "$https_port" ]; then
    fail "no free port"
    return 1
  fi
  gate_password=$(secret 24)
  gate_cookie=$(secret 40)
  {
    printf 'COMPOSE_FILE=docker-compose.yml:demo/compose.yml:demo/tests/stub-weather.yml\n'
    printf 'DEMO_BIND=127.0.0.1\nDEMO_HTTP_PORT=%s\nDEMO_HTTPS_PORT=%s\n' "$http_port" "$https_port"
  } >> "$dir/.env"
  {
    printf 'DEMO_SITE=localhost\nDEMO_ALIASES=www.localhost\nDEMO_GATE=on\n'
    printf 'DEMO_GATE_PASSWORD=%s\nDEMO_GATE_COOKIE=%s\n' "$gate_password" "$gate_cookie"
    if [ "$overlay_weather" = nws ]; then
      printf 'DEMO_WEATHER_UPSTREAM=http://weather-stub:8081\nDEMO_WEATHER_SERVICE=nws\n'
    else
      printf 'DEMO_WEATHER_UPSTREAM=http://weather-stub:8080\nDEMO_WEATHER_PATH=/zz-forecast\n'
    fi
  } > "$dir/demo/.env"
  chmod 600 "$dir/demo/.env"
  base="https://localhost:$https_port"
}

# overlay_nws_fixtures: the three answers of the National Weather Service feed, in the stack's folder, which the stand-in's second site
# serves: the gridpoint forecast and the current observation from the repository's recorded samples, and a station list of one station.
overlay_nws_fixtures() {
  local f=$dir/demo/tests/stub/nws
  mkdir -p "$f"
  cp "$root/data/weather-sample-forecast.json" "$f/forecast.json"
  cp "$root/data/weather-sample-current.json" "$f/observation.json"
  printf '{"features":[{"properties":{"stationIdentifier":"KMDT"}}]}\n' > "$f/stations.json"
  chmod 644 "$f"/*.json
}

wait_healthy() {
  local t=$SECONDS state
  while [ $((SECONDS - t)) -lt "$1" ]; do
    state=$(cd "$dir" && docker compose ps --all --format '{{.State}} {{.Health}}' iris 2>/dev/null </dev/null)
    [ "$state" = "running healthy" ] && return 0
    sleep 3
  done
  return 1
}

overlay_start() {
  if (cd "$dir" && docker compose up -d >"$tmp/up.log" 2>&1 </dev/null) && wait_healthy 420; then
    pass "docker compose up -d with the overlay recreates the instance, and it is healthy"
  else
    fail "the overlay did not come up: $(tail -n 5 "$tmp/up.log" 2>/dev/null)"
    return 1
  fi
}

wait_proxy() {
  local waited=0 code
  proxy_code=""
  while [ "$waited" -lt "$1" ]; do
    code=$(curl -sk -m 10 -o /dev/null -w '%{http_code}' "$base/_demo/gate.html")
    proxy_code=$code
    [ "$code" = 200 ] && return 0
    sleep 1
    waited=$((waited + 1))
  done
  return 1
}

open_gate() {
  # the gate header is read from a file descriptor, so the password is on no command line
  cookie_hdr=$(curl -sk -m 20 -D - -o /dev/null -X POST -H @<(printf 'X-OcuDocket-Gate: %s\n' "$gate_password") "$base/_demo/gate" | tr -d '\r' | sed -n 's/^[Ss]et-[Cc]ookie: \(ocudocket_gate=[^;]*\);.*/\1/p' | head -n 1)
}

overlay_cleanup() {
  local net
  if [ -n "$dir" ] && [ -f "$dir/docker-compose.yml" ]; then (cd "$dir" && docker compose down -v >/dev/null 2>&1 </dev/null); fi
  bash "$stack" down --name "$name" >/dev/null 2>&1 </dev/null
  # compose down leaves the base file's default network when the overlay moved the instance off it: removed by this project's label.
  if [ -n "$project" ]; then
    for net in $(docker network ls -q --filter "label=com.docker.compose.project=$project"); do docker network rm "$net" >/dev/null 2>&1; done
  fi
}

overlay_teardown() {
  local left left_vol left_net
  overlay_cleanup
  left=$(docker ps -a -q --filter "label=com.docker.compose.project=$project" | wc -l | tr -d ' ')
  left_vol=$(docker volume ls -q --filter "label=com.docker.compose.project=$project" | wc -l | tr -d ' ')
  left_net=$(docker network ls -q --filter "label=com.docker.compose.project=$project" | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ "$left_vol" = 0 ] && [ "$left_net" = 0 ]; then pass "teardown: no container, volume or network of $project remains"; else fail "teardown left $left containers, $left_vol volumes, $left_net networks"; fi
  if bash "$stack" ls 2>/dev/null </dev/null | grep -q "$name"; then fail "ci/stack.sh ls still shows $name"; else pass "ci/stack.sh ls shows no $name"; fi
}
