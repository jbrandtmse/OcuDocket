#!/usr/bin/env bash
# Tier 1, hermetic, no Docker: the files of the Superset service (Story 8.5). Pins that:
#   - the compose service superset has the profile bi, builds from superset/, restarts unless stopped, binds its port on 127.0.0.1
#     only, takes its three secrets from the environment with empty defaults (so the file parses and starts without .env), has its
#     own volume for /app/superset_home, a health check, no depends_on, no image: and no published port 1972; the iris service
#     keeps its build, its env_file and its one volume;
#   - superset/Dockerfile starts from the pinned digest of apache/superset:6.1.0, runs the Python package installer exactly twice,
#     each time with --no-deps (sqlalchemy-iris at ==0.18.1, and the local engine-spec package), and runs as the user superset;
#     its eleven instructions are pinned line for line (the eleventh copies the report's bundle, Story 8.6), and no other file of
#     superset/ calls uv or pip or names a package index;
#   - the engine-spec package: version 0.1.0, no dependencies, the entry point iris in superset.db_engine_specs, the spec's
#     engine, limit method, alias setting and its five time grains, and a week that does not ask IRIS for the day of the week;
#   - superset_config.py reads SUPERSET_SECRET_KEY from the environment, refuses to be imported with one plain line and exit 1 when
#     it is empty or shorter than 32 characters (run here with a stand-in for sqlglot), and maps iris to Dialects.TERADATA;
#   - the start script runs db upgrade, the admin step, init, the connection step and the report step in that order, and then
#     run-server.sh, and prints nothing of the environment; the connection is the fixed UUID of sco-data.uuid, with allow_dml off
#     and no file upload; the report step imports the bundle with overwrite on, as admin, and sets Public to a fixed list;
#   - no 64-hex literal stands under superset/ (the FROM digest apart), in the compose file, install.sh or .env.example;
#   - THIRD-PARTY-NOTICES.md names Apache Superset 6.1.0 (Apache-2.0) and sqlalchemy-iris 0.18.1 (MIT).
# Needs bash and python3. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-supersetfiles.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

compose=$root/docker-compose.yml
docker_file=$root/superset/Dockerfile
spec=$root/superset/ocudocket_superset/__init__.py
pyproject=$root/superset/ocudocket_superset/pyproject.toml
config=$root/superset/superset_config.py
start=$root/superset/start.sh
database=$root/superset/database.py

# block <file> <start regex> <end regex>: the lines from the first match of the start up to, not including, the next match of the end.
block() { awk -v s="$2" -v e="$3" '$0 ~ s && !on { on = 1; print; next } on && $0 ~ e { exit } on { print }' "$1"; }

# --- the compose service ---

svc=$(block "$compose" '^  superset:$' '^(  [a-z]|[a-z])')
iris=$(block "$compose" '^  iris:$' '^(  [a-z]|[a-z])')
bad=""
printf '%s\n' "$svc" | grep -qxF '    profiles: ["bi"]' || bad="$bad profile"
printf '%s\n' "$svc" | grep -qxF '    build: superset' || bad="$bad build"
printf '%s\n' "$svc" | grep -qxF '    restart: unless-stopped' || bad="$bad restart"
printf '%s\n' "$svc" | grep -qxF '      - "127.0.0.1:${OCUDOCKET_BI_PORT:-8088}:8088"' || bad="$bad bind"
for name in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do
  printf '%s\n' "$svc" | grep -qxF "      $name: \${$name:-}" || bad="$bad default($name)"
done
printf '%s\n' "$svc" | grep -qxF '      - superset_home:/app/superset_home' || bad="$bad volume"
printf '%s\n' "$svc" | grep -q '^    healthcheck:$' || bad="$bad healthcheck"
printf '%s\n' "$svc" | grep -q '/health' || bad="$bad health-path"
printf '%s\n' "$svc" | grep -qE 'depends_on|^    image:|1972' && bad="$bad forbidden-key"
[ "$(printf '%s\n' "$svc" | grep -c '^      - "')" = 1 ] || bad="$bad one-port"
grep -qxF '  superset_home:' "$compose" || bad="$bad volume-declared"
if [ -z "$bad" ] && [ -n "$svc" ]; then
  pass "compose: superset has the profile bi, build: superset, the 127.0.0.1 bind, \${NAME:-} defaults, its own volume and a health check, and no depends_on, image or port 1972"
else
  fail "compose: the superset service lacks:$bad"
fi
iris_bad=""
printf '%s\n' "$iris" | grep -qxF '    build: .' || iris_bad="$iris_bad build"
printf '%s\n' "$iris" | grep -qxF '      - "127.0.0.1:${OCUDOCKET_WEB_PORT:-52773}:52773"' || iris_bad="$iris_bad bind"
printf '%s\n' "$iris" | grep -qxF '      - durable:/durable' || iris_bad="$iris_bad volume"
printf '%s\n' "$iris" | grep -q 'path: .env' || iris_bad="$iris_bad env_file"
printf '%s\n' "$iris" | grep -q 'profiles' && iris_bad="$iris_bad profiles"
if [ -z "$iris_bad" ]; then pass "compose: the iris service keeps its build, bind, volume and env_file and has no profile"; else fail "compose: the iris service lost:$iris_bad"; fi

# --- the Dockerfile ---

pipword="pip"" install"
digest=sha256:16b50bbef6648912a79e3293d418fefa743ce555d36c5af6b85d859119ed7f88
installs=$(grep -c "uv $pipword" "$docker_file")
nodeps=$(grep "uv $pipword" "$docker_file" | grep -c -e ' --no-deps ')
others=$(grep -v '^[[:space:]]*#' "$docker_file" | grep -c -e "$pipword" -e 'pip3' -e 'requirements' -e 'wheel')
if [ "$(grep -c '^FROM ' "$docker_file")" = 1 ] && grep -qxF "FROM apache/superset:6.1.0@$digest" "$docker_file"; then pass "Dockerfile: one FROM, the pinned digest of apache/superset:6.1.0"; else fail "Dockerfile: the FROM line is not the pinned digest"; fi
if [ "$installs" = 2 ] && [ "$nodeps" = 2 ] && [ "$others" = 2 ] \
  && grep -q "uv $pipword .* --no-deps sqlalchemy-iris==0.18.1\$" "$docker_file" \
  && grep -q "uv $pipword .* --no-deps --no-build-isolation /tmp/ocudocket_superset\$" "$docker_file"; then
  pass "Dockerfile: exactly two installs, each with --no-deps: sqlalchemy-iris==0.18.1 and the local engine-spec package"
else
  fail "Dockerfile: installs $installs, with --no-deps $nodeps, other installer words $others (wanted 2, 2, 2)"
fi
last_user=$(grep '^USER ' "$docker_file" | tail -n 1)
if [ "$last_user" = "USER superset" ] && grep -qxF 'ENTRYPOINT ["/app/ocudocket/start.sh"]' "$docker_file"; then pass "Dockerfile: runs as the user superset, entry script start.sh"; else fail "Dockerfile: last user '$last_user', or no entry script"; fi
# Its instructions, line for line (comments and blank lines apart), so that no other installer, index or download can join them,
# and no other file of superset/ calls uv or pip (a run-time install).
uvline="RUN uv $pipword --python /app/.venv/bin/python --no-cache --no-deps"
want_lines=$(printf '%s\n' "FROM apache/superset:6.1.0@$digest" 'USER root' 'COPY ocudocket_superset /tmp/ocudocket_superset' \
  "$uvline sqlalchemy-iris==0.18.1" "$uvline --no-build-isolation /tmp/ocudocket_superset" \
  'COPY superset_config.py /app/pythonpath/superset_config.py' 'COPY start.sh database.py sco-data.uuid /app/ocudocket/' \
  'COPY report /app/ocudocket/report' 'RUN chmod 755 /app/ocudocket/start.sh' 'USER superset' 'ENTRYPOINT ["/app/ocudocket/start.sh"]')
have_lines=$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$docker_file")
if [ "$have_lines" = "$want_lines" ]; then pass "Dockerfile: its eleven instructions are the pinned ones, line for line"; else fail "Dockerfile: its instructions differ from the pinned eleven: $(diff <(printf '%s\n' "$want_lines") <(printf '%s\n' "$have_lines") | grep '^[<>]' | head -n 3)"; fi
uv_elsewhere=$(grep -rnE '\buv\b|\bpip3?\b|INDEX_URL|easy_install' "$root/superset" | grep -v "^$docker_file:[0-9]*:RUN uv $pipword " | cut -d: -f1,2)
if [ -z "$uv_elsewhere" ]; then pass "superset/: no file but the Dockerfile's two install lines calls uv or pip, or names a package index"; else fail "superset/: uv, pip or an index stands at: $uv_elsewhere"; fi

# --- the engine-spec package ---

bad=""
grep -qxF 'version = "0.1.0"' "$pyproject" || bad="$bad version"
grep -qxF 'dependencies = []' "$pyproject" || bad="$bad dependencies"
grep -qxF '[project.entry-points."superset.db_engine_specs"]' "$pyproject" || bad="$bad group"
grep -qxF 'iris = "ocudocket_superset:IRISEngineSpec"' "$pyproject" || bad="$bad entry-point"
grep -qxF '    engine = "iris"' "$spec" || bad="$bad engine"
grep -qxF '    engine_name = "InterSystems IRIS"' "$spec" || bad="$bad engine_name"
grep -qxF '    limit_method = LimitMethod.FORCE_LIMIT' "$spec" || bad="$bad limit_method"
grep -qxF '    allows_alias_in_orderby = True' "$spec" || bad="$bad alias"
for grain in None '"P1D"' '"P1W"' '"P1M"' '"P1Y"'; do
  grep -q "^        $grain: " "$spec" || bad="$bad grain($grain)"
done
[ "$(grep -c '^        [^ ]*: "' "$spec")" = 5 ] || bad="$bad five-grains"
week=$(grep '^        "P1W":' "$spec")
case $week in *"'1900-01-01'"*) ;; *) bad="$bad week-origin" ;; esac
case $week in *"'dw'"* | *DATEFIRST* | *WEEKDAY* | *DAYOFWEEK*) bad="$bad week-asks-the-instance" ;; esac
if [ -z "$bad" ]; then pass "engine spec: version 0.1.0, no dependencies, the entry point iris, the engine, forced limit, alias in ORDER BY, five grains, and a week from 1900-01-01"; else fail "engine spec lacks:$bad"; fi
if grep -q 'IRISCompiler.order_by_clause' "$spec" && grep -q '_use_top' "$spec"; then pass "engine spec: it keeps the ORDER BY next to TOP"; else fail "engine spec: it does not keep the ORDER BY next to TOP"; fi

# --- superset_config.py, run with a stand-in for sqlglot ---

stub=$tmp/stub
mkdir -p "$stub"
cp "$config" "$stub/superset_config.py"
printf 'class Dialects:\n    TERADATA = "teradata"\n' > "$stub/sqlglot.py"
# probe <key>: runs the import with SUPERSET_SECRET_KEY set to the key; sets out and rc.
probe() {
  out=$(cd "$stub" && SUPERSET_SECRET_KEY=$1 python3 -c 'import superset_config as c; print(len(c.SECRET_KEY), c.SQLGLOT_DIALECTS_EXTENSIONS)' 2>&1)
  rc=$?
}
key32=$(python3 -c 'import secrets; print(secrets.token_hex(16))')
out=$(cd "$stub" && env -u SUPERSET_SECRET_KEY python3 -c 'import superset_config' 2>&1)
rc=$?
if [ "$rc" = 1 ] && [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ] && printf '%s\n' "$out" | grep -q 'SUPERSET_SECRET_KEY is empty or shorter than 32'; then pass "config: with no key it refuses with one plain line and exit 1"; else fail "config: no key: rc $rc: $out"; fi
probe ""
if [ "$rc" = 1 ] && [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ]; then pass "config: an empty key is refused"; else fail "config: empty key: rc $rc: $out"; fi
probe "${key32%?}"
if [ "$rc" = 1 ] && [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ] && ! printf '%s\n' "$out" | grep -qF "${key32%?}"; then pass "config: a key of 31 characters is refused, and the refusal does not print it"; else fail "config: 31 characters: rc $rc"; fi
probe "$key32"
if [ "$rc" = 0 ] && [ "$out" = "32 {'iris': 'teradata'}" ]; then pass "config: a key of 32 characters is taken (length 32), and iris is mapped to Dialects.TERADATA"; else fail "config: 32 characters: rc $rc: $(printf '%s\n' "$out" | sed "s/$key32/(key)/")"; fi
if grep -q 'os.environ.get("SUPERSET_SECRET_KEY"' "$config" && grep -qxF 'SQLGLOT_DIALECTS_EXTENSIONS = {"iris": Dialects.TERADATA}' "$config" && ! grep -q 'SECRET_KEY = ["'"'"']' "$config"; then
  pass "config: the key is read from the environment, the Teradata mapping is written out, and no key literal stands in the file"
else
  fail "config: the file reads no key from the environment, lacks the mapping or holds a key literal"
fi

# --- the start script and the database step ---

order=$(grep -v '^[[:space:]]*#' "$start" | grep -n -e '^superset db upgrade$' -e '^python /app/ocudocket/database.py admin$' -e '^superset init$' -e '^python /app/ocudocket/database.py connection$' -e '^python /app/ocudocket/database.py report$' -e '^exec /usr/bin/run-server.sh$' | cut -d: -f2 | tr '\n' '|')
if [ "$order" = 'superset db upgrade|python /app/ocudocket/database.py admin|superset init|python /app/ocudocket/database.py connection|python /app/ocudocket/database.py report|exec /usr/bin/run-server.sh|' ] \
  && ! grep -qE '^[[:space:]]*(echo|printf|env|set -x|printenv)\b|set -[a-z]*x' "$start"; then
  pass "start.sh: db upgrade, admin, init, connection, report, then run-server.sh, and it prints no environment"
else
  fail "start.sh: the steps read '$order', or it prints or traces"
fi
uuid=$(tr -d '\n' < "$root/superset/sco-data.uuid")
if printf '%s' "$uuid" | grep -qE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' && grep -q 'sco-data.uuid' "$database" \
  && grep -qxF '    found.allow_dml = False' "$database" && grep -qxF '    found.allow_file_upload = False' "$database" \
  && grep -qxF 'DATABASE_NAME = "SCO data"' "$database" && grep -qF 'iris://ocudocket_bi:{password}@iris:1972/SC' "$database" \
  && ! grep -q 'print(.*password' "$database"; then
  pass "database.py: the fixed UUID of sco-data.uuid, SCO data, ocudocket_bi at iris:1972/SC, allow_dml off, no file upload, no print of a password"
else
  fail "database.py or sco-data.uuid does not hold the connection as written"
fi
if grep -qF 'ImportDashboardsCommand(report_contents(), overwrite=True).run()' "$database" && grep -qxF '    g.user = sm.find_user(username=ADMIN)' "$database" \
  && grep -qxF '    role.permissions = wanted' "$database" && grep -qxF 'PUBLIC_ROLE = "Public"' "$database"; then
  pass "database.py: the report step imports the bundle with overwrite on, as admin, and sets the permissions of Public to exactly its wanted list"
else
  fail "database.py: the report step does not import with overwrite on as admin, or does not set Public's permissions to exactly its list"
fi

# --- no secret literal ---

hex=$(grep -rnE '[0-9a-fA-F]{64}' "$root/superset" "$compose" "$root/install.sh" "$root/.env.example" 2>/dev/null | grep -v "^$docker_file:[0-9]*:FROM " | cut -d: -f1,2)
if [ -z "$hex" ]; then pass "no 64-hex literal stands under superset/, in the compose file, install.sh or .env.example (the FROM digest apart)"; else fail "a 64-hex literal stands at: $hex"; fi
if ! grep -nE '^(SUPERSET_[A-Z_]+|OCUDOCKET_BI_PASSWORD)=.' "$root/.env.example" >/dev/null 2>&1; then pass ".env.example holds no value of a secret"; else fail ".env.example holds a value of a secret"; fi

# --- the notices ---

notice_bad=""
section=$(block "$root/THIRD-PARTY-NOTICES.md" '^## Apache Superset 6\.1\.0$' '^## ')
printf '%s\n' "$section" | grep -qxF -e '- License: Apache-2.0' || notice_bad="$notice_bad superset-license"
section=$(block "$root/THIRD-PARTY-NOTICES.md" '^## sqlalchemy-iris 0\.18\.1$' '^## ')
printf '%s\n' "$section" | grep -qxF -e '- License: MIT' || notice_bad="$notice_bad sqlalchemy-iris-license"
if [ -z "$notice_bad" ]; then pass "THIRD-PARTY-NOTICES.md names Apache Superset 6.1.0 (Apache-2.0) and sqlalchemy-iris 0.18.1 (MIT)"; else fail "THIRD-PARTY-NOTICES.md lacks:$notice_bad"; fi

[ "$fails" -eq 0 ]
