#!/usr/bin/env bash
# The Superset container's start, safe to repeat: the metadata is brought up to date, the account admin is made or its password
# set from SUPERSET_ADMIN_PASSWORD, Superset's roles are initialized, the database "SCO data" is made or updated, the report
# (the bundle in report/) is imported onto it and the anonymous role Public is set to what the report needs, and then the
# image's own server starts. Nothing here writes a secret to standard output or standard error.
set -eu
superset db upgrade
python /app/ocudocket/database.py admin
superset init
python /app/ocudocket/database.py connection
python /app/ocudocket/database.py report
if [ $# -gt 0 ]; then exec "$@"; fi
exec /usr/bin/run-server.sh
