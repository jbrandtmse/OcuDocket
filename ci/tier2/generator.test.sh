#!/usr/bin/env bash
# Tier 2: the dataset generator's host command on the tier's stack (OCD_TIER_STACK and OCD_TIER_ROOT from ci/tier.sh; OCD_TIER_URL
# is not used). It writes only into the container's /tmp (the folders named below, whose own files a rerun rewrites), so
# nothing is put back.
#   (a) the one host command, run verbatim with bash -c in the stack's folder (the dir= line of ci/stack.sh info), prints the
#       header line that names the folder /tmp/ocudocket-generated/<seed>-<date>/, then 17 lines "<file>: <rows> rows" whose
#       files and rows equal the manifest of the folder, copied out of the container (blank lines and CRs are not counted);
#   (b) that folder, copied with docker compose cp, is byte-identical (diff -r) to the folder the host generator writes for the
#       same inputs, run with the Python 3.12 that python-unit.test.sh picks, in python/;
#   (c) OcuDocket.Ops.Generator.Run("7","2026-02-30") in an SC session prints exactly one line "The generator could not run:
#       <text>", the text plain (no "ERROR #" prefix) and naming 2026-02-30, no IRIS error and no header line, and no folder
#       /tmp/ocudocket-generated/7-2026-02-30 is made;
#   (d) Run("7","2026-12-11","/tmp/ocudocket-generator-custom/") prints the header naming that folder;
#   (e) Run("7"), the date left out, prints one could-not-run line about the snapshot date and no IRIS error;
#   (f) Run("7","2026-12-11","ocudocket-generator-relative") after the session's current directory is set to /tmp/ prints the
#       header naming /tmp/ocudocket-generator-relative/.
# It prints generator_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-generator.XXXXXX") || exit 1
trap 'rm -rf "$scratch"' EXIT

seed=7
snapshot=2026-12-11
command="docker compose exec -T iris iris session IRIS -U SC '##class(OcuDocket.Ops.Generator).Run(\"$seed\",\"$snapshot\")'"

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
finish() {
  echo "generator_fails=$fails"
  [ "$fails" -eq 0 ]
  exit $?
}

# compose <args>: docker compose in the stack's folder, without the variables of the caller's own project.
compose() { (cd "$folder" && env -u COMPOSE_FILE -u COMPOSE_PROJECT_NAME -u COMPOSE_PROFILES docker compose "$@"); }

py=""
for candidate in python3.12 python3; do
  if command -v "$candidate" > /dev/null 2>&1 && [ "$("$candidate" -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2> /dev/null)" = 3.12 ]; then
    py=$candidate
    break
  fi
done
if [ -z "$py" ]; then
  echo "FAIL generator: no Python 3.12 found (python3.12 or python3 must be version 3.12)"
  echo "generator_fails=1"
  exit 1
fi

folder=$(bash "$stack" info --name "$stack_name" | sed -n 's/^dir=//p')
if [ -z "$folder" ] || [ ! -d "$folder" ]; then
  echo "FAIL generator: the folder of the stack $stack_name could not be read"
  echo "generator_fails=1"
  exit 1
fi

# (a) the host command, verbatim, in the stack's folder.
got=$(cd "$folder" && env -u COMPOSE_FILE -u COMPOSE_PROJECT_NAME -u COMPOSE_PROFILES bash -c "$command" < /dev/null 2>&1 | tr -d '\r' | grep -v '^[[:space:]]*$')
header=$(printf '%s\n' "$got" | head -n 1)
made=/tmp/ocudocket-generated/$seed-$snapshot/
expected_header="The generated dataset for seed $seed and snapshot date $snapshot is in $made"
if [ "$header" != "$expected_header" ]; then
  fail "(a) the first line was not '$expected_header': ${header:-none}"
  finish
fi

# The instance's folder, copied out.
if ! compose cp "iris:$made" "$scratch/instance" > "$scratch/cp.log" 2>&1; then
  fail "(b) docker compose cp iris:$made failed: $(tr '\n' ' ' < "$scratch/cp.log")"
  finish
fi

listed=$("$py" -I - "$scratch/instance/manifest.json" << 'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    for entry in json.load(handle)["files"]:
        print("%s: %d rows" % (entry["file"], entry["rows"]))
PY
)
wanted=$(printf '%s\n%s\n' "$expected_header" "$listed")
if [ "$(printf '%s\n' "$listed" | grep -c .)" = 17 ] && [ "$got" = "$wanted" ]; then
  pass "(a) the host command prints the header and the 17 files with the rows of the copied manifest"
else
  fail "(a) the host command printed:
$got
and the copied manifest calls for:
$wanted"
fi

# (b) the same inputs on the host.
if (cd "$root/python" && PYTHONDONTWRITEBYTECODE=1 "$py" -I -B -c 'import sys; sys.path.insert(0, "."); from ocudocket_tools import generator; generator.main(sys.argv[1:])' "$seed" "$snapshot" "$scratch/host") > "$scratch/host.log" 2>&1; then
  if diff -r "$scratch/host" "$scratch/instance" > "$scratch/diff.log" 2>&1; then
    pass "(b) the folder copied from the instance is byte-identical to the host run"
  else
    fail "(b) the instance's folder differs from the host run: $(head -n 3 "$scratch/diff.log" | tr '\n' ' ')"
  fi
else
  fail "(b) the host run failed: $(tail -n 3 "$scratch/host.log" | tr '\n' ' ')"
fi

# (c) the failure path: one line of plain text that names the date, nothing thrown, no header and no folder.
session=$({ echo "Do ##class(OcuDocket.Ops.Generator).Run(\"$seed\",\"2026-02-30\")"; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r')
failure=$(printf '%s\n' "$session" | grep -o 'The generator could not run: .*')
text=${failure#The generator could not run: }
if [ "$(printf '%s\n' "$failure" | grep -c .)" = 1 ] && [ -n "$text" ] && [ "${text#ERROR #}" = "$text" ] && [ "${text#*2026-02-30}" != "$text" ]; then
  pass "(c) a date that is not a date prints one could-not-run line of plain text naming it"
else
  fail "(c) the failure line was: ${failure:-none}"
fi
thrown=$(printf '%s\n' "$session" | grep -E '<[A-Z][A-Z ]*>|The generated dataset' | head -n 1)
if [ -z "$thrown" ]; then
  pass "(c) the refused run prints no IRIS error and no header line"
else
  fail "(c) the refused run also printed: $thrown"
fi
if compose exec -T iris test ! -e "/tmp/ocudocket-generated/$seed-2026-02-30" < /dev/null; then
  pass "(c) the refused run makes no folder"
else
  fail "(c) the folder /tmp/ocudocket-generated/$seed-2026-02-30 exists after the refused run"
fi

# (d) a folder given as the third argument is the folder written.
custom=/tmp/ocudocket-generator-custom/
shown=$({ echo "Do ##class(OcuDocket.Ops.Generator).Run(\"$seed\",\"$snapshot\",\"$custom\")"; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep -o 'The generated dataset for seed .*')
if [ "$shown" = "The generated dataset for seed $seed and snapshot date $snapshot is in $custom" ]; then
  pass "(d) a folder given to Run is the folder written"
else
  fail "(d) the header for a given folder was: ${shown:-none}"
fi

# (e) the date left out: one could-not-run line about the snapshot date, nothing thrown.
session=$({ echo "Do ##class(OcuDocket.Ops.Generator).Run(\"$seed\")"; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r')
failure=$(printf '%s\n' "$session" | grep -o 'The generator could not run: .*snapshot date.*')
if [ "$(printf '%s\n' "$failure" | grep -c .)" = 1 ] && ! printf '%s\n' "$session" | grep -q -E '<[A-Z][A-Z ]*>'; then
  pass "(e) a run with the seed alone prints one could-not-run line and throws nothing"
else
  fail "(e) the run with the seed alone printed: $(printf '%s\n' "$session" | grep -E 'could not run|<[A-Z]' | tr '\n' ' ')"
fi

# (f) a relative folder is taken from the session's current directory, and the header names the whole path.
relative=ocudocket-generator-relative
shown=$({ echo 'Do ##class(%SYSTEM.Process).CurrentDirectory("/tmp/")'; echo "Do ##class(OcuDocket.Ops.Generator).Run(\"$seed\",\"$snapshot\",\"$relative\")"; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep -o 'The generated dataset for seed .*')
if [ "$shown" = "The generated dataset for seed $seed and snapshot date $snapshot is in /tmp/$relative/" ]; then
  pass "(f) a relative folder given to Run is named in full"
else
  fail "(f) the header for a relative folder was: ${shown:-none}"
fi

finish
