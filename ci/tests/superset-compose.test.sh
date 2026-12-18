#!/usr/bin/env bash
# Tier 1, no daemon (QA, Story 8.5): Docker Compose's own resolved model of docker-compose.yml (docker compose config), not a grep
# of the file. For a copy of the compose file in a temporary folder with a controlled .env, it pins that:
#   - with no .env and no profile, only the iris service exists, its port is 127.0.0.1:52773, and Compose prints no warning (the
#     three ${NAME:-} defaults of the superset service make the file parse without .env);
#   - with the profile bi (from the shell, and from COMPOSE_PROFILES in .env, alone and in a list), the superset service exists
#     beside iris, binds container port 8088 on 127.0.0.1 only at the default port 8088, publishes no port 1972 and exposes none,
#     has no depends_on, no host network and no privilege, has its own volume superset_home for /app/superset_home, and receives
#     the three secrets under their own names, empty when .env has none;
#   - OCUDOCKET_BI_PORT in .env moves Superset's published port, and the three secrets of .env arrive in the superset service's
#     environment under SUPERSET_SECRET_KEY, SUPERSET_ADMIN_PASSWORD and OCUDOCKET_BI_PASSWORD (compared in the checker; only
#     the names of a difference are printed, never a value);
#   - an empty COMPOSE_PROFILES line in .env starts only iris.
# Needs bash, python3 and the docker compose plugin (it never contacts the daemon); with no plugin it prints one SKIP line and
# passes. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-supersetcompose.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

if ! docker compose version >/dev/null 2>&1 </dev/null; then
  echo "SKIP superset-compose: the docker compose plugin is not available here, so Compose's resolved model was not read"
  exit 0
fi

# The checker: reads the JSON of docker compose config and one expectation; prints OK, or the names of what differs.
cat > "$tmp/check.py" <<'PY'
import json, sys

model = json.load(open(sys.argv[1]))
mode = sys.argv[2]
services = model.get("services", {})
bad = []


def ports_of(name):
    return [(p.get("host_ip"), int(p["target"]), str(p.get("published", ""))) for p in services[name].get("ports", [])]


if mode == "plain":
    if sorted(services) != ["iris"]:
        bad.append("services=" + ",".join(sorted(services)))
elif mode.startswith("bi"):
    if sorted(services) != ["iris", "superset"]:
        bad.append("services=" + ",".join(sorted(services)))
    else:
        s = services["superset"]
        want_port = mode.split(":", 1)[1] if ":" in mode else "8088"
        if ports_of("superset") != [("127.0.0.1", 8088, want_port)]:
            bad.append("superset-ports=%r" % (ports_of("superset"),))
        for name, svc in services.items():
            for p in svc.get("ports", []):
                if int(p["target"]) == 1972 or str(p.get("published")) == "1972":
                    bad.append("port-1972-in-" + name)
            if svc.get("expose"):
                bad.append("expose-in-" + name)
        if "depends_on" in s:
            bad.append("depends_on")
        if s.get("network_mode") in ("host",) or s.get("privileged"):
            bad.append("host-or-privileged")
        vols = [(v.get("type"), v.get("source"), v.get("target")) for v in s.get("volumes", [])]
        if vols != [("volume", "superset_home", "/app/superset_home")]:
            bad.append("superset-volumes=%r" % (vols,))
        iris_vols = [(v.get("type"), v.get("source"), v.get("target")) for v in services["iris"].get("volumes", [])]
        if iris_vols != [("volume", "durable", "/durable")]:
            bad.append("iris-volumes=%r" % (iris_vols,))
        env = s.get("environment", {})
        names = ["SUPERSET_SECRET_KEY", "SUPERSET_ADMIN_PASSWORD", "OCUDOCKET_BI_PASSWORD"]
        missing = [n for n in names if n not in env]
        if missing:
            bad.append("missing-env=" + ",".join(missing))
        if len([k for k in env if k not in names]) > 0:
            bad.append("extra-env=" + ",".join(sorted(k for k in env if k not in names)))
        if len(sys.argv) > 3:
            wanted = json.load(open(sys.argv[3]))
            different = [n for n in names if env.get(n) != wanted.get(n, "")]
            if different:
                bad.append("env-differs=" + ",".join(different))
        if "build" not in s or "image" in s:
            bad.append("build-or-image")
print("OK" if not bad else " ".join(bad))
PY

# cfg <folder> [profiles]: docker compose config as JSON into $tmp/model.json, the warnings into $tmp/err; sets rc.
cfg() {
  local profile_env=()
  [ -n "${2+x}" ] && profile_env=(COMPOSE_PROFILES="$2")
  (cd "$1" && env -i PATH="$PATH" HOME="${HOME:-/}" ${DOCKER_CONFIG:+DOCKER_CONFIG="$DOCKER_CONFIG"} "${profile_env[@]+"${profile_env[@]}"}" \
    docker compose -p qa --project-directory "$1" config --format json > "$tmp/model.json" 2> "$tmp/err" < /dev/null)
  rc=$?
}
# new_folder <name>: a folder with the repository's compose file, and the build directories the file names.
new_folder() {
  folder=$tmp/$1
  mkdir -p "$folder/superset"
  cp "$root/docker-compose.yml" "$folder/docker-compose.yml"
  : > "$folder/Dockerfile"
  : > "$folder/superset/Dockerfile"
}
# verdict <mode> [wanted env json]: runs the checker on the last model; sets result.
verdict() {
  result=$(python3 -I "$tmp/check.py" "$tmp/model.json" "$@" 2>&1)
}

# No .env, no profile: only iris, on 127.0.0.1:52773, and no warning.
new_folder plain
cfg "$folder"
verdict plain
iris_port=$(python3 -I -c 'import json,sys; p=json.load(open(sys.argv[1]))["services"]["iris"]["ports"]; print(p[0]["host_ip"], p[0]["target"], p[0]["published"])' "$tmp/model.json" 2>&1)
if [ "$rc" = 0 ] && [ "$result" = OK ] && [ "$iris_port" = "127.0.0.1 52773 52773" ] && [ ! -s "$tmp/err" ]; then
  pass "compose, no .env and no profile: only iris, bound to 127.0.0.1:52773, and Compose prints no warning"
else
  fail "compose, no .env and no profile: rc $rc, $result, iris port '$iris_port', warnings $(wc -c < "$tmp/err" | tr -d ' ') bytes"
fi

# The profile from the shell, no .env: Superset beside iris, at the default port, the secrets empty, and still no warning.
new_folder shellbi
cfg "$folder" bi
verdict bi
if [ "$rc" = 0 ] && [ "$result" = OK ] && [ ! -s "$tmp/err" ]; then
  pass "compose, profile bi and no .env: superset beside iris on 127.0.0.1:8088 only, no port 1972, no depends_on, its own volume, empty secrets, no warning"
else
  fail "compose, profile bi and no .env: rc $rc, $result, warnings $(wc -c < "$tmp/err" | tr -d ' ') bytes"
fi
if python3 -I -c 'import json,sys; e=json.load(open(sys.argv[1]))["services"]["superset"]["environment"]; sys.exit(0 if all(e[k]=="" for k in e) else 1)' "$tmp/model.json" 2>/dev/null; then
  pass "compose, profile bi and no .env: the three secrets are empty strings, not a default value"
else
  fail "compose, profile bi and no .env: a secret has a default value"
fi

# The profile and the port and secrets from .env: Superset moves to the pinned port, and each secret arrives under its own name.
new_folder envbi
printf 'COMPOSE_PROFILES=bi\nOCUDOCKET_BI_PORT=8123\nSUPERSET_SECRET_KEY=%s\nSUPERSET_ADMIN_PASSWORD=%s\nOCUDOCKET_BI_PASSWORD=%s\n' \
  qa-key-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa qa-admin-bbbbbbbb qa-bi-cccccccc > "$folder/.env"
printf '{"SUPERSET_SECRET_KEY": "qa-key-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", "SUPERSET_ADMIN_PASSWORD": "qa-admin-bbbbbbbb", "OCUDOCKET_BI_PASSWORD": "qa-bi-cccccccc"}\n' > "$tmp/wanted.json"
cfg "$folder"
verdict bi:8123 "$tmp/wanted.json"
if [ "$rc" = 0 ] && [ "$result" = OK ] && [ ! -s "$tmp/err" ]; then
  pass "compose, COMPOSE_PROFILES=bi in .env: Superset on the pinned port 8123 (127.0.0.1 only), each of the three secrets under its own name"
else
  fail "compose, COMPOSE_PROFILES=bi in .env: rc $rc, $result"
fi

# A profile list that holds bi starts Superset; an empty profile line starts only iris.
new_folder listbi
printf 'COMPOSE_PROFILES=zz,bi\n' > "$folder/.env"
cfg "$folder"
verdict bi
if [ "$rc" = 0 ] && [ "$result" = OK ]; then pass "compose, COMPOSE_PROFILES=zz,bi: Superset is in the model"; else fail "compose, COMPOSE_PROFILES=zz,bi: rc $rc, $result"; fi
new_folder emptyprofile
printf 'COMPOSE_PROFILES=\nOCUDOCKET_BI_PORT=8123\nSUPERSET_SECRET_KEY=x\n' > "$folder/.env"
cfg "$folder"
verdict plain
if [ "$rc" = 0 ] && [ "$result" = OK ]; then pass "compose, an empty COMPOSE_PROFILES line (a plain stack): only iris, whatever else .env holds"; else fail "compose, an empty COMPOSE_PROFILES line: rc $rc, $result"; fi

# The base service stays as AD-17 has it: one build, one volume, the web port on 127.0.0.1.
new_folder irisbind
printf 'OCUDOCKET_WEB_PORT=24123\n' > "$folder/.env"
cfg "$folder"
iris_port=$(python3 -I -c 'import json,sys; p=json.load(open(sys.argv[1]))["services"]["iris"]["ports"]; print(len(p), p[0]["host_ip"], p[0]["target"], p[0]["published"])' "$tmp/model.json" 2>&1)
if [ "$rc" = 0 ] && [ "$iris_port" = "1 127.0.0.1 52773 24123" ]; then pass "compose: OCUDOCKET_WEB_PORT moves the one iris port, still on 127.0.0.1"; else fail "compose: iris port '$iris_port'"; fi

[ "$fails" -eq 0 ]
