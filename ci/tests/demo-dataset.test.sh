#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.5): demo/dataset.py against a fixture dataset in a scratch tree (its own demo/, data/ and a link to
# python/), with no Docker and no network: https_proxy and HTTPS_PROXY point at a closed local port, and every run goes through a
# guard that records each attempt to open a socket in a file. Pins:
#   - check: PASS when every manifest entry's file under demo/dataset/<id>/upstream/ exists and has its sha256; FAIL (exit 1) for a
#     missing file and for a changed byte, each naming the file, with no socket attempted; an unsafe path in the manifest is a FAIL;
#   - fetch: every file present and matching is reused (0 fetched, no socket attempted), a changed file is requested again, and the
#     copy ends with folders at mode 755 and files at mode 644;
#   - the folder (a second argument): inside demo/dataset, relative or absolute, it is used; a folder outside it, demo/dataset itself and a
#     link that leads out are refused with one FAIL line, no socket, and nothing outside is touched;
#   - the id: it defaults to `supplied`, and a name that is not a plain name is refused with one FAIL line (exit 1) and nothing is
#     created; a usage error exits 2;
#   - demo/seed-volume.sh, run with folders and a stand-in for process 1 of its own: it copies into fetched/<id>/upstream/ of an
#     initialized folder and stops that process; a name that is not plain, an uninitialized folder or a missing source exits 1 with
#     nothing written and the process left alone.
# Needs bash and python3. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-dataset.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

if ! command -v python3 >/dev/null 2>&1; then
  echo "SKIP python3 is missing"
  exit 0
fi

mode_of() { if stat -c %a "$1" >/dev/null 2>&1; then stat -c %a "$1"; else stat -f %Lp "$1"; fi; }

# The fixture tree: this script's demo/dataset.py, a link to the repository's python/, and data/<id>/manifest.json for the
# datasets `supplied` and `second`, whose upstream bytes are made here. attempts is the guard's record.
tree=$tmp/tree
mkdir -p "$tree/demo" "$tree/data"
cp "$root/demo/dataset.py" "$tree/demo/dataset.py"
ln -s "$root/python" "$tree/python"
attempts=$tmp/attempts
guard=$tmp/guard.py
cat > "$guard" <<'PYEOF'
import runpy, socket, sys

record = sys.argv[1]

def refuse(*args, **kwargs):
    with open(record, "a") as handle:
        handle.write("socket\n")
    raise OSError("no network in this test")

socket.socket.connect = refuse
socket.socket.connect_ex = refuse
socket.create_connection = refuse
socket.getaddrinfo = refuse
script = sys.argv[2]
sys.argv = [script] + sys.argv[3:]
runpy.run_path(script, run_name="__main__")
PYEOF

python3 -I - "$tree" <<'PYEOF'
import hashlib, json, os, sys

tree = sys.argv[1]
commit = "0123456789abcdef0123456789abcdef01234567"
files = {
    "dataset/a.csv": b"Id,Name\n1,alpha\n2,beta\n",
    "dataset/b.csv": b"Id,Qty\n1,10\n",
    "dataset/BOM.csv": b"Parent Item Id,Item Id,Unit of Measure,Is Alternate\nP1,C1,EA,NO\nP1,C2,EA,YES\n",
}
for name in ("supplied", "second"):
    entries = []
    for path, data in files.items():
        file = os.path.basename(path).lower()
        entries.append({
            "file": file, "table": "SC_Data.Thing" if not file.startswith("bom") else "SC_Data.BOM", "rows": 2,
            "loader": "LoadBOM" if file.startswith("bom") else "LoadData", "path": path, "sha256": hashlib.sha256(data).hexdigest(),
        })
    manifest = {
        "name": name, "snapshotDate": "2026-12-11", "horizon": 7,
        "source": {"repository": "https://github.com/example-owner/example-repo", "commit": commit, "license": "MIT", "changes": "none"},
        "files": entries,
    }
    os.makedirs(os.path.join(tree, "data", name))
    with open(os.path.join(tree, "data", name, "manifest.json"), "w") as handle:
        json.dump(manifest, handle)
# the upstream bytes, kept apart from the tree: the copy is made per case
store = os.path.join(tree, "..", "store")
for path, data in files.items():
    target = os.path.join(store, path)
    os.makedirs(os.path.dirname(target), exist_ok=True)
    with open(target, "wb") as handle:
        handle.write(data)
PYEOF

# a_copy <id>: a fresh host copy of the fixture dataset (upstream/ only), with the modes a deploy user's umask would give.
a_copy() {
  mkdir -p "$tree/demo/dataset/$1/upstream"
  cp -R "$tmp/store/dataset" "$tree/demo/dataset/$1/upstream/dataset"
}
reset_tree() {
  rm -rf "$tree/demo/dataset"
  : > "$attempts"
}

# run <args>: dataset.py under -I with the guard, from another folder, with a closed proxy; sets out, rc and sockets.
run() {
  out=$(cd "$tmp" && env -i PATH=/usr/bin:/bin HOME="$tmp" https_proxy=http://127.0.0.1:1 HTTPS_PROXY=http://127.0.0.1:1 python3 -I "$guard" "$attempts" "$tree/demo/dataset.py" "$@" 2>&1 </dev/null)
  rc=$?
  sockets=$(grep -c socket "$attempts" 2>/dev/null)
}
one_line() { [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ]; }
verdict() { if [ "$2" -eq 0 ]; then pass "$1"; else fail "$1 (rc $rc; sockets $sockets; $(printf '%s' "$out" | tr '\n' '|' | cut -c1-300))"; fi; }

reset_tree
a_copy supplied
run check
verdict "check: every file present with its sha256: one PASS line, exit 0, no socket" "$([ "$rc" -eq 0 ] && one_line && printf '%s\n' "$out" | grep -q '^PASS supplied: 3 files match their sha256' && [ "$sockets" = 0 ] && echo 0 || echo 1)"

a_copy second
run check second
verdict "check second: the id names its own manifest and its own copy" "$([ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^PASS second: 3 files' && echo 0 || echo 1)"

mv "$tree/demo/dataset/supplied/upstream/dataset/b.csv" "$tmp/b.csv.away"
run check
verdict "check: a missing file is one FAIL line naming it, exit 1, no socket" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL supplied: b.csv (dataset/b.csv) is missing' && [ "$sockets" = 0 ] && echo 0 || echo 1)"
mv "$tmp/b.csv.away" "$tree/demo/dataset/supplied/upstream/dataset/b.csv"

printf 'Id,Name\n1,alphA\n2,beta\n' > "$tree/demo/dataset/supplied/upstream/dataset/a.csv"
run check
verdict "check: a changed byte is one FAIL line naming the file, exit 1, no socket" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL supplied: a.csv (dataset/a.csv) does not match its sha256' && [ "$sockets" = 0 ] && echo 0 || echo 1)"

reset_tree
a_copy supplied
python3 -I - "$tree/data/supplied/manifest.json" <<'PYEOF'
import json, sys
path = sys.argv[1]
manifest = json.load(open(path))
manifest["files"][1]["path"] = "dataset/../../outside.csv"
json.dump(manifest, open(path, "w"))
PYEOF
# the file that path reaches, outside upstream/, holds the expected bytes: only the path rule can refuse it
cp "$tree/demo/dataset/supplied/upstream/dataset/b.csv" "$tree/demo/dataset/supplied/outside.csv"
run check
verdict "check: a manifest path with a .. segment is refused by the path rule (exit 1), and nothing outside the copy is read" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL supplied: .*is not a plain relative path' && [ "$sockets" = 0 ] && echo 0 || echo 1)"
python3 -I - "$tree/data/supplied/manifest.json" <<'PYEOF'
import json, sys
path = sys.argv[1]
manifest = json.load(open(path))
manifest["files"][1]["path"] = "dataset/b.csv"
json.dump(manifest, open(path, "w"))
PYEOF

# fetch: every file present and matching is reused
reset_tree
a_copy supplied
run fetch
verdict "fetch: every file present and matching is reused: 0 fetched, 3 reused, exit 0, no socket" "$([ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^PASS supplied: 3 files match their sha256 in .* (0 fetched, 3 reused)$' && [ "$sockets" = 0 ] && echo 0 || echo 1)"
verdict "fetch: load/ holds the files the loader reads, and the bill of materials has the fixed header and 1 and 0 for YES and NO" "$([ -f "$tree/demo/dataset/supplied/load/a.csv" ] && [ "$(sed -n 1p "$tree/demo/dataset/supplied/load/bom.csv")" = 'ParentItemId,ItemId,UnitOfMeasure,IsAlternate' ] && sed -n 3p "$tree/demo/dataset/supplied/load/bom.csv" | grep -q ',1$' && echo 0 || echo 1)"

# the copy's folder: a second argument names it (relative to the tree, or absolute); with none, the copy is demo/dataset/<id>
reset_tree
mkdir -p "$tree/demo/dataset/supplied.0123456789ab/upstream"
cp -R "$tmp/store/dataset" "$tree/demo/dataset/supplied.0123456789ab/upstream/dataset"
run check supplied demo/dataset/supplied.0123456789ab
verdict "check with a folder relative to the tree: one PASS line naming that folder, exit 0, no socket" "$([ "$rc" -eq 0 ] && one_line && printf '%s\n' "$out" | grep -q '^PASS supplied: 3 files match their sha256 in .*/demo/dataset/supplied.0123456789ab/upstream$' && [ "$sockets" = 0 ] && echo 0 || echo 1)"
run check supplied "$tree/demo/dataset/supplied.0123456789ab"
verdict "check with an absolute folder: one PASS line, exit 0" "$([ "$rc" -eq 0 ] && one_line && printf '%s\n' "$out" | grep -q '^PASS supplied: 3 files' && echo 0 || echo 1)"
run check supplied
verdict "check with no folder looks at demo/dataset/<id> alone, which is not there: one FAIL line, exit 1" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL supplied: ' && echo 0 || echo 1)"
mv "$tree/demo/dataset/supplied.0123456789ab/upstream/dataset/b.csv" "$tmp/b.csv.away2"
run fetch supplied demo/dataset/supplied.0123456789ab
verdict "fetch into a folder with a file missing: it is requested (a socket was tried), the run is one FAIL line, and nothing is made at demo/dataset/<id>" "$([ "$rc" -eq 1 ] && one_line && [ "$sockets" -ge 1 ] && [ ! -e "$tree/demo/dataset/supplied" ] && echo 0 || echo 1)"
mv "$tmp/b.csv.away2" "$tree/demo/dataset/supplied.0123456789ab/upstream/dataset/b.csv"
run fetch supplied demo/dataset/supplied.0123456789ab
verdict "fetch into a folder: every file present and matching is reused, the copy is in that folder and not at demo/dataset/<id>" "$([ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '(0 fetched, 3 reused)$' && [ -f "$tree/demo/dataset/supplied.0123456789ab/load/a.csv" ] && [ ! -e "$tree/demo/dataset/supplied" ] && echo 0 || echo 1)"

# the folder must be inside demo/dataset: a folder outside it, the dataset folder itself and a link that leads out are refused with one FAIL
# line, no socket, and nothing is created or changed outside
reset_tree
a_copy supplied
mkdir -p "$tmp/elsewhere/upstream" "$tmp/outside"
chmod 700 "$tmp/elsewhere" "$tmp/elsewhere/upstream"
ln -s "$tmp/elsewhere" "$tree/demo/dataset/leads-out"
for folder in "$tmp/elsewhere" ../elsewhere demo demo/dataset demo/dataset/.. demo/dataset/leads-out demo/dataset/leads-out/upstream "$tree" "$tmp/outside"; do
  for cmd in check fetch; do
    run "$cmd" supplied "$folder"
    verdict "$cmd with the folder '${folder#"$tmp"/}': one FAIL line saying it is not inside demo/dataset, exit 1, no socket" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q "^FAIL the copy's folder is not inside demo/dataset/\$" && [ "$sockets" = 0 ] && echo 0 || echo 1)"
  done
done
verdict "a refused folder is left as it was: the folder a link leads to and its upstream keep mode 700 and hold nothing new" "$([ "$(mode_of "$tmp/elsewhere")" = 700 ] && [ "$(mode_of "$tmp/elsewhere/upstream")" = 700 ] && [ "$(ls "$tmp/elsewhere")" = upstream ] && [ -z "$(ls "$tmp/elsewhere/upstream")" ] && echo 0 || echo 1)"
run check supplied demo/dataset/supplied
verdict "a folder inside demo/dataset is accepted: check demo/dataset/supplied passes" "$([ "$rc" -eq 0 ] && echo 0 || echo 1)"

# the modes: made restrictive first, then fetch opens them
reset_tree
a_copy supplied
find "$tree/demo/dataset" -type d -exec chmod 700 {} +
find "$tree/demo/dataset" -type f -exec chmod 600 {} +
run fetch
bad_mode=$(find "$tree/demo/dataset" -type d | while IFS= read -r d; do [ "$(mode_of "$d")" = 755 ] || echo "$d"; done; find "$tree/demo/dataset" -type f | while IFS= read -r f; do [ "$(mode_of "$f")" = 644 ] || echo "$f"; done)
verdict "fetch: every folder of the copy has mode 755 and every file mode 644, demo/dataset and the id's folder included" "$([ "$rc" -eq 0 ] && [ -z "$bad_mode" ] && [ "$(mode_of "$tree/demo/dataset")" = 755 ] && [ "$(mode_of "$tree/demo/dataset/supplied")" = 755 ] && [ "$(mode_of "$tree/demo/dataset/supplied/upstream/dataset/a.csv")" = 644 ] && echo 0 || echo 1)"

# a changed file is requested again
reset_tree
a_copy supplied
printf 'changed\n' > "$tree/demo/dataset/supplied/upstream/dataset/a.csv"
run fetch
verdict "fetch: a changed file is requested again (a socket was tried), and with no route the run is one FAIL line, exit 1" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL supplied: a.csv (dataset/a.csv) could not be fetched from https://github.com/example-owner/example-repo/raw/' && [ "$sockets" -ge 1 ] && echo 0 || echo 1)"

# the id
reset_tree
for bad in '../x' 'a b' '.hidden' '-x' 'a/b' 'x;y'; do
  run check "$bad"
  verdict "check with the name '$bad': one FAIL line, exit 1, no socket" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL ' && [ "$sockets" = 0 ] && echo 0 || echo 1)"
  run fetch "$bad"
  verdict "fetch with the name '$bad': one FAIL line, exit 1, no socket, nothing created" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL ' && [ "$sockets" = 0 ] && [ ! -e "$tree/demo/dataset" ] && echo 0 || echo 1)"
done
run check ''
verdict "an empty name is refused: one FAIL line, exit 1" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL ' && echo 0 || echo 1)"
run check nosuch
verdict "a plain name with no dataset folder: one FAIL line, exit 1" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL nosuch:' && echo 0 || echo 1)"
run
verdict "no command is a usage error: exit 2" "$([ "$rc" -eq 2 ] && echo 0 || echo 1)"
run bogus
verdict "an unknown command is a usage error: exit 2" "$([ "$rc" -eq 2 ] && echo 0 || echo 1)"
run check supplied demo/dataset/x extra
verdict "a fourth argument is a usage error: exit 2" "$([ "$rc" -eq 2 ] && echo 0 || echo 1)"

# the instance's fetcher cannot be imported: still one FAIL line, not a traceback
mv "$tree/python" "$tmp/python.away"
run check
verdict "check with no python/ to import the fetcher from: one FAIL line, exit 1" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL supplied:' && echo 0 || echo 1)"
run fetch
verdict "fetch with no python/ to import the fetcher from: one FAIL line, exit 1, no socket" "$([ "$rc" -eq 1 ] && one_line && printf '%s\n' "$out" | grep -q '^FAIL supplied:' && [ "$sockets" = 0 ] && echo 0 || echo 1)"
mv "$tmp/python.away" "$tree/python"

# --- demo/seed-volume.sh, run with folders and a process of its own ---
seed_n=0
# seed_run <id> <iris/mgr present: 1|0> <source present: 1|0>: sets seed_rc, seed_dur (the durable folder) and seed_pid (a process the
# script may stop); the source holds dataset/a.csv.
seed_run() {
  seed_n=$((seed_n + 1))
  seed_dur=$tmp/seed$seed_n/durable
  local src=$tmp/seed$seed_n/source
  mkdir -p "$seed_dur"
  if [ "$2" = 1 ]; then mkdir -p "$seed_dur/iris/mgr"; fi
  if [ "$3" = 1 ]; then
    mkdir -p "$src/dataset"
    printf 'Id\n1\n' > "$src/dataset/a.csv"
  fi
  sleep 60 &
  seed_pid=$!
  DEMO_DATASET_ID=$1 DEMO_SEED_DURABLE=$seed_dur DEMO_SEED_SOURCE=$src DEMO_SEED_PID=$seed_pid sh "$root/demo/seed-volume.sh" > /dev/null 2>&1
  seed_rc=$?
  sleep 1
}
seed_alive() { kill -0 "$seed_pid" 2>/dev/null; }
seed_stop() { kill "$seed_pid" 2>/dev/null; wait "$seed_pid" 2>/dev/null; }

seed_run supplied 1 1
seed_ok=1
[ "$seed_rc" -eq 0 ] && [ "$(cat "$seed_dur/iris/mgr/ocudocket/fetched/supplied/upstream/dataset/a.csv" 2>/dev/null)" = "$(printf 'Id\n1')" ] && ! seed_alive && seed_ok=0
seed_stop
verdict "seed-volume.sh: an initialized folder gets the files under fetched/<id>/upstream/ and process 1 (here its own stand-in) is stopped, exit 0" "$seed_ok"
verdict "seed-volume.sh: it writes nothing outside iris/mgr/ocudocket/fetched" "$([ "$(cd "$seed_dur" && find . -type f | sed 's|^\./||' | grep -vc '^iris/mgr/ocudocket/fetched/supplied/upstream/')" = 0 ] && echo 0 || echo 1)"

for bad in '../x' 'a b' '' '.hidden' 'a/b' 'x;y'; do
  seed_run "$bad" 1 1
  seed_ok=1
  [ "$seed_rc" -eq 1 ] && [ ! -e "$seed_dur/iris/mgr/ocudocket" ] && seed_alive && seed_ok=0
  seed_stop
  verdict "seed-volume.sh with the name '$bad': exit 1, nothing copied, the process is not stopped" "$seed_ok"
done

seed_run supplied 0 1
seed_ok=1
[ "$seed_rc" -eq 1 ] && [ ! -e "$seed_dur/iris" ] && seed_alive && seed_ok=0
seed_stop
verdict "seed-volume.sh on a folder IRIS has not initialized: exit 1, no iris folder is made, the process is not stopped" "$seed_ok"

seed_run supplied 1 0
seed_ok=1
[ "$seed_rc" -eq 1 ] && [ ! -e "$seed_dur/iris/mgr/ocudocket" ] && seed_alive && seed_ok=0
seed_stop
verdict "seed-volume.sh with no source folder: exit 1, nothing copied, the process is not stopped" "$seed_ok"

# the stop cannot be sent: the process to stop is gone
seed_n=$((seed_n + 1))
seed_dur=$tmp/seed$seed_n/durable
mkdir -p "$seed_dur/iris/mgr" "$tmp/seed$seed_n/source/dataset"
printf 'Id\n1\n' > "$tmp/seed$seed_n/source/dataset/a.csv"
sh -c 'exit 0' &
gone=$!
wait "$gone"
DEMO_DATASET_ID=supplied DEMO_SEED_DURABLE=$seed_dur DEMO_SEED_SOURCE=$tmp/seed$seed_n/source DEMO_SEED_PID=$gone sh "$root/demo/seed-volume.sh" > /dev/null 2>&1
seed_rc=$?
verdict "seed-volume.sh when the stop cannot be sent (the process is gone): exit 1" "$([ "$seed_rc" -eq 1 ] && echo 0 || echo 1)"

[ "$fails" -eq 0 ]
