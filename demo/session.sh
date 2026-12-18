# Sourced by demo/accounts-check.sh and demo/units.sh, which run from the folder that holds their demo/ folder. It drops the caller's
# Compose variables (the folder's .env names the Compose project) and defines session. It runs nothing and writes no file.
unset OCUDOCKET_WEB_PORT COMPOSE_FILE COMPOSE_PROJECT_NAME DEMO_VOLUME

# session <namespace> <text>: the RES lines the text prints in an IRIS session of that namespace in the iris container, through
# docker compose exec -T iris iris session IRIS -U <namespace>.
session() {
  printf '%s\n' "$2" | docker compose exec -T iris iris session IRIS -U "$1" 2>/dev/null | tr -d '\r' | sed -n 's/^RES //p'
}
