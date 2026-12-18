# --no-bash  runs only the README's `no-bash` block, in a fresh copy of the tree whose .env holds only its compose project name and the weather
#         pin (tree_env --no-port: the case tests the default port, so no port is pinned), and checks the status call on the
#         default port with HTTP Basic, and that no superset container exists (only the iris container does) and the block left
#         that .env as tree_env wrote it (no profile line). It skips, with the reason printed, when the default port is taken. It removes its own copy's
#         project at the end.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  default_port=$(sed -n 's/.*\${OCUDOCKET_WEB_PORT:-\([0-9][0-9]*\)}.*/\1/p' "$tree/docker-compose.yml" | head -n 1)
  [ -n "$default_port" ] || { echo "install-tier: docker-compose.yml names no default port" >&2; exit 2; }
  if port_taken "$default_port"; then
    echo "SKIP no-bash: the default port $default_port is taken on this host"
    if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then echo "- no-bash: SKIPPED, the default port $default_port is taken" >> "$GITHUB_STEP_SUMMARY"; fi
    if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::warning::no-bash skipped: the default port $default_port is taken on the runner"; fi
    exit 0
  fi
  copy="$tree-nobash"
  down_tree "$copy"
  rm -rf "$copy"
  cp -R "$tree" "$copy" && rm -f "$copy/.env"
  tree_env "$copy" --no-port
  env_before=$(cat "$copy/.env")
  pw=ocudocket
  if run_block "$copy" no-bash; then pass "no-bash: the README command ran"; else fail "no-bash: the README command failed"; fi
  t0=$SECONDS
  healthy=0
  while [ $((SECONDS - t0)) -lt 600 ]; do
    line=$(cd "$copy" && docker compose ps --all --format '{{.State}} {{.Health}}' iris 2>/dev/null </dev/null)
    if [ "$line" = "running healthy" ]; then
      healthy=1
      break
    fi
    sleep 5
  done
  if [ "$healthy" -eq 1 ]; then pass "no-bash: the container is healthy"; else fail "no-bash: the container is not healthy after 600 s"; fi
  # With no profile line in .env (it holds only the compose project name and the weather pin tree_env wrote) there is no profile: only the instance's
  # container exists, and Superset's never does.
  services=$(cd "$copy" && docker compose ps --all --format '{{.Service}}' </dev/null 2>/dev/null | sort | tr '\n' ' ')
  if [ "$services" = "iris " ] && [ "$(cat "$copy/.env" 2>/dev/null)" = "$env_before" ] && ! grep -q '^COMPOSE_PROFILES=' "$copy/.env"; then
    pass "no-bash: only the iris container exists, no superset container, and docker compose up -d left .env as tree_env wrote it"
  else
    fail "no-bash: the containers are '$services' (want iris only), .env $([ "$(cat "$copy/.env" 2>/dev/null)" = "$env_before" ] && echo unchanged || echo changed)"
  fi
  base="http://127.0.0.1:$default_port/ocudocket/api"
  if wait_status "$base" sam "$pw" 30; then
    pass "no-bash: the status call answers 200 on the default port with HTTP Basic"
  else
    fail "no-bash: the status call does not answer 200 on the default port"
  fi
  if [ "$fails" -ne 0 ]; then (cd "$copy" && docker compose logs --tail 80 iris 2>&1 | grep -v -i 'password'); fi
  [ "$fails" -eq 0 ]
  exit $?
