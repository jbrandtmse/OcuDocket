#!/usr/bin/env bash
# Tier 1, no daemon (Story 18.10): Docker Compose's own resolved model (docker compose config) of docker-compose.yml alone and with the
# demo overlay (demo/compose.yml), for a copy of both in a temporary folder with a .env that holds three dummy secrets. It pins that:
#   - DW-185: the instance's service gets neither SUPERSET_SECRET_KEY nor SUPERSET_ADMIN_PASSWORD (both are empty in its environment,
#     which overrides the env_file) and does get OCUDOCKET_BI_PASSWORD, which the BI role's install reads; Superset's service gets all
#     three, each equal to the .env's value (compared in the checker; only the names of a difference are printed, never a value);
#   - a local install (no overlay): Superset's only published port is 8088 on 127.0.0.1, and so is the instance's on its own port (U-89);
#   - the demo overlay: Superset publishes no port, is on the network inside alone and that network is internal, with no outside or
#     egress network; the instance is on inside alone and publishes no port; Superset keeps the profile bi, its build, its healthcheck
#     and its volume;
#   - without the profile bi the overlay's model holds no Superset service, and with no .env at all the files still resolve (AD-17);
#   - the secrets of the .env never reach standard output of this test.
# Needs bash, python3 and the docker compose plugin (it never contacts the daemon); with no plugin it prints one SKIP line and passes.
# Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-demosuperset.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

if ! docker compose version >/dev/null 2>&1 </dev/null; then
  echo "SKIP demo-superset: the docker compose plugin is not available here, so Compose's resolved model was not read"
  exit 0
fi

cat > "$tmp/check.py" <<'PY'
import json, sys

model = json.load(open(sys.argv[1]))
mode = sys.argv[2]
services = model.get("services", {})
networks = model.get("networks", {})
iris = services.get("iris", {})
ss = services.get("superset")
env = lambda s: s.get("environment", {})
problems = []
wanted = json.load(open(sys.argv[3])) if len(sys.argv) > 3 else {}


def ports(service):
    return [(p.get("host_ip"), p.get("target"), p.get("published")) for p in service.get("ports", []) or []]


if mode == "secrets":
    for name in ("SUPERSET_SECRET_KEY", "SUPERSET_ADMIN_PASSWORD"):
        if env(iris).get(name) != "":
            problems.append("iris %s is not empty" % name)
    if env(iris).get("OCUDOCKET_BI_PASSWORD") != wanted.get("OCUDOCKET_BI_PASSWORD"):
        problems.append("iris OCUDOCKET_BI_PASSWORD is not the .env's")
    if ss is None:
        problems.append("no superset service")
    else:
        for name in ("SUPERSET_SECRET_KEY", "SUPERSET_ADMIN_PASSWORD", "OCUDOCKET_BI_PASSWORD"):
            if env(ss).get(name) != wanted.get(name):
                problems.append("superset %s is not the .env's" % name)
elif mode == "local":
    if ss is None:
        problems.append("no superset service")
    else:
        if ports(ss) != [("127.0.0.1", 8088, "8088")]:
            problems.append("superset ports %s" % ports(ss))
    if [p[0] for p in ports(iris)] != ["127.0.0.1"]:
        problems.append("iris ports %s" % ports(iris))
elif mode == "demo":
    if ss is None:
        problems.append("no superset service")
    else:
        if ports(ss):
            problems.append("superset publishes %s" % ports(ss))
        if sorted(ss.get("networks", {})) != ["inside"]:
            problems.append("superset networks %s" % sorted(ss.get("networks", {})))
        if ss.get("profiles") != ["bi"]:
            problems.append("superset profiles %s" % ss.get("profiles"))
        if not ss.get("build") or not ss.get("healthcheck") or "superset_home" not in json.dumps(ss.get("volumes")):
            problems.append("superset lost its build, healthcheck or volume")
    if ports(iris):
        problems.append("iris publishes %s" % ports(iris))
    if sorted(iris.get("networks", {})) != ["inside"]:
        problems.append("iris networks %s" % sorted(iris.get("networks", {})))
    if networks.get("inside", {}).get("internal") is not True:
        problems.append("inside is not internal")
    for name in ("outside", "egress"):
        users = sorted(n for n, s in services.items() if name in (s.get("networks") or {}))
        if "superset" in users:
            problems.append("superset is on %s" % name)
elif mode == "noprofile":
    if "superset" in services:
        problems.append("a superset service without the profile")
    if "iris" not in services:
        problems.append("no iris service")
print("OK" if not problems else "; ".join(problems))
PY

mkdir -p "$tmp/f/demo" "$tmp/f/superset"
cp "$root/docker-compose.yml" "$tmp/f/"
cp "$root/demo/compose.yml" "$tmp/f/demo/"
: > "$tmp/f/demo/.env"
KEY=qa-key-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
ADM=qa-admin-bbbbbbbb
BIP=qa-bi-cccccccc
printf 'COMPOSE_PROFILES=bi\nSUPERSET_SECRET_KEY=%s\nSUPERSET_ADMIN_PASSWORD=%s\nOCUDOCKET_BI_PASSWORD=%s\n' "$KEY" "$ADM" "$BIP" > "$tmp/f/.env"
printf '{"SUPERSET_SECRET_KEY": "%s", "SUPERSET_ADMIN_PASSWORD": "%s", "OCUDOCKET_BI_PASSWORD": "%s"}\n' "$KEY" "$ADM" "$BIP" > "$tmp/wanted.json"

model() { # <name> [COMPOSE_FILE]
  (cd "$tmp/f" && env -i PATH="$PATH" HOME="${HOME:-/}" ${2:+COMPOSE_FILE="$2"} docker compose config --format json > "$tmp/$1.json" 2> "$tmp/$1.err" </dev/null)
}
verdict() { python3 -I "$tmp/check.py" "$tmp/$1.json" "$2" "$tmp/wanted.json" 2>&1; }

if model local; then
  got=$(verdict local secrets)
  if [ "$got" = OK ]; then pass "DW-185: the instance's environment holds empty Superset names and the BI password, Superset's holds all three, with a local .env"; else fail "DW-185 local: $got"; fi
  got=$(verdict local local)
  if [ "$got" = OK ]; then pass "U-89: locally, Superset's only port is 8088 on 127.0.0.1, and the instance's is on 127.0.0.1 too"; else fail "local binds: $got"; fi
else
  fail "docker compose config failed for docker-compose.yml: $(head -n 3 "$tmp/local.err" | tr '\n' ' ')"
fi

if model demo docker-compose.yml:demo/compose.yml; then
  got=$(verdict demo secrets)
  if [ "$got" = OK ]; then pass "DW-185: the demo overlay keeps the same split of the three secrets"; else fail "DW-185 overlay: $got"; fi
  got=$(verdict demo demo)
  if [ "$got" = OK ]; then pass "AC 7: on the demo overlay Superset publishes no port and sits on the internal network inside alone, with its build, profile, healthcheck and volume"; else fail "demo overlay: $got"; fi
else
  fail "docker compose config failed for the overlay: $(head -n 3 "$tmp/demo.err" | tr '\n' ' ')"
fi

printf 'COMPOSE_PROFILES=\n' > "$tmp/f/.env"
if model off docker-compose.yml:demo/compose.yml; then
  got=$(verdict off noprofile)
  if [ "$got" = OK ]; then pass "an empty COMPOSE_PROFILES line starts no Superset on the overlay (its model holds only the instance, the proxy and the gateway)"; else fail "no profile: $got"; fi
else
  fail "docker compose config failed with no profile: $(head -n 3 "$tmp/off.err" | tr '\n' ' ')"
fi

rm -f "$tmp/f/.env"
if model none docker-compose.yml:demo/compose.yml && python3 -I -c 'import json,sys; m=json.load(open(sys.argv[1])); sys.exit(0 if "iris" in m["services"] else 1)' "$tmp/none.json"; then pass "with no .env the files still resolve (the compose file starts without .env)"; else fail "no .env: $(head -n 3 "$tmp/none.err" | tr '\n' ' ')"; fi

# the source of the two files
iris_block=$(awk '/^  iris:/ { on = 1; next } /^  [a-z]/ { on = 0 } on' "$root/docker-compose.yml")
if printf '%s\n' "$iris_block" | grep -qx '    environment:' && printf '%s\n' "$iris_block" | grep -qx '      SUPERSET_SECRET_KEY: ""' && printf '%s\n' "$iris_block" | grep -qx '      SUPERSET_ADMIN_PASSWORD: ""' \
  && ! printf '%s\n' "$iris_block" | grep -q 'OCUDOCKET_BI_PASSWORD'; then
  pass "docker-compose.yml: the instance's service sets both Superset names to empty under environment and names no BI password there"
else
  fail "docker-compose.yml: the instance's service does not set both Superset names to empty under environment"
fi
if ! grep -rqF -e "$KEY" -e "$ADM" -e "$BIP" "$root/docker-compose.yml" "$root/demo/compose.yml"; then pass "no file of the two holds a value of the .env"; else fail "a value of the .env is in a compose file"; fi

[ "$fails" -eq 0 ]
