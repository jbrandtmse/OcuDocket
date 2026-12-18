#!/usr/bin/env bash
# Tier 1: ci/dataset.py against the repository's data/ and against a temporary copy for each mutant. The dataset's files come from
# the host cache (`python3 -I ci/dataset.py fetch`, run first: a cached file whose bytes match is reused, and the first run fills
# the cache from github.com). Pins that the committed manifest and the fetched files pass (the manifest, the 17 files, the fixed
# bill of materials, 30,938 rows), that the check prints SKIP and still passes when there is no cache, that a source with no commit
# is a FAIL line and not a traceback when no --files is given, and that each change below
# makes the check fail with its own message: a row count off by one, YES in IsAlternate, a header with a space, a bill of materials
# file name in uppercase, a missing file, the supplied dataset's LICENSE missing, an extra unlisted CSV file, a CSV file in the dataset
# folder, a sha256 one character off, a bad path, a missing sha256, and a dataset folder with no manifest; and (QA) the manifest
# checks: a lost key or an added one, an empty source field, an unknown loader, a row count that is text, an impossible or
# misformatted date, another snapshot date for the supplied dataset, the main files out of name order, a table or a file listed
# twice. It also pins that `fetch` reuses the cached files whose bytes match and fetches again only the one that differs, and that
# a sha256 that no upstream file has makes `fetch` FAIL naming the file. The generated dataset (data/second) passes every check with
# and without the host cache and --files, `fetch` prints one PASS line for it and requests nothing, `generated` prints exactly its 17
# listed files, and each change to a copy of it makes the check fail with a FAIL line that names the fault: a row count off by one, an
# unlisted CSV file, a listed file missing, a source key added (it is no longer generated, and `generated` lists nothing for it), a
# seed with a leading zero, another generator tool, YES in IsAlternate, a file name with a folder part, an empty name, an impossible
# snapshot date, a file listed twice, a table listed twice, a table that is no SC_Data table, a negative row count and a line break in a
# file name (the manifest's own faults share the manifest keys line); a .DS_Store beside its files does not fail it. `fetch` on a copy whose generator block is refused prints one FAIL line for it and requests nothing, and
# `fetch --to` with no sourced dataset, or with two, fails before any request. Needs bash, python3 and, on every run, internet access
# to github.com: those two fetch checks each request one file.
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

fetched=$(python3 -I "$root/ci/dataset.py" fetch 2>&1)
if [ $? -ne 0 ]; then
  echo "FAIL the dataset fetch: $(echo "$fetched" | grep '^FAIL')"
  exit 1
fi
cache=$(echo "$fetched" | sed -n 's/^PASS supplied: .* in \(.*\) ([0-9]* fetched, [0-9]* reused)$/\1/p')
if [ -z "$cache" ] || [ ! -d "$cache/load" ]; then
  echo "FAIL the dataset fetch printed no cache folder: $fetched"
  exit 1
fi
if [ "$(echo "$fetched" | grep -c '^PASS second: .*nothing is fetched')" -eq 1 ] && [ "$(echo "$fetched" | grep -c '^PASS ')" -eq 2 ]; then
  pass "the fetch prints one PASS line for the generated dataset and fetches nothing for it"
else
  fail "the fetch of the generated dataset: $fetched"
fi
pass "the fetch matches every file of the manifest"

out=$(python3 -I "$root/ci/dataset.py" check "$root/data" --files "$cache/load" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^\(FAIL\|SKIP\)' && echo "$out" | grep -qF 'add up to 30938 (30938)' && echo "$out" | grep -q '^PASS second: every rows value equals'; then
  pass "the repository's data/ and the fetched files pass every check"
else
  fail "the repository's data/: rc $rc: $(echo "$out" | grep '^\(FAIL\|SKIP\)')"
fi

out=$(python3 -I "$root/ci/dataset.py" check "$root/data" --files "$tmp/no-such-folder" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^FAIL supplied: the folder --files names does not exist'; then
  pass "a --files folder that does not exist is a FAIL"
else
  fail "a missing --files folder: rc $rc: $out"
fi

out=$(OCD_DATASET_CACHE="$tmp/no-cache" python3 -I "$root/ci/dataset.py" check "$root/data" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^SKIP supplied: the fetched files are not checked' && ! echo "$out" | grep -q '^FAIL' && ! echo "$out" | grep -q '^SKIP second'; then
  pass "with no cache the file checks are skipped, said so, and the manifest checks pass"
else
  fail "no cache: rc $rc: $out"
fi

mkdir -p "$tmp/no-commit"
cp -R "$root/data/supplied" "$tmp/no-commit/supplied"
python3 -I -c "import json, sys; p = sys.argv[1]; m = json.load(open(p)); del m['source']['commit']; json.dump(m, open(p, 'w'), indent=2)" "$tmp/no-commit/supplied/manifest.json"
out=$(OCD_DATASET_CACHE="$tmp/no-cache" python3 -I "$root/ci/dataset.py" check "$tmp/no-commit" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^FAIL supplied: the manifest keys are' && ! echo "$out" | grep -q 'Traceback'; then
  pass "a source with no commit and no --files is a FAIL line, not a traceback"
else
  fail "a source with no commit and no --files: rc $rc: $out"
fi

out=$(python3 -I "$root/ci/dataset.py" check "$root/data" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^\(FAIL\|SKIP\)'; then
  pass "check with the host cache and no --files passes every check"
else
  fail "check with the host cache: rc $rc: $(echo "$out" | grep '^\(FAIL\|SKIP\)')"
fi

listed=$(python3 -I "$root/ci/dataset.py" generated "$root/data" 2>&1)
rc=$?
wanted=$(ls "$root/data/second" | grep -vx 'manifest.json' | sed 's#^#second/#' | LC_ALL=C sort)
if [ "$rc" -eq 0 ] && [ "$listed" = "$wanted" ] && [ "$(echo "$listed" | wc -l | tr -d ' ')" -eq 17 ]; then
  pass "generated prints exactly the 17 second/<file> lines"
else
  fail "generated: rc $rc: $listed"
fi

n=0
# mj '<python statements on m>': rewrites the manifest.json of the current folder (the dict is m).
mj() { python3 -I -c "import json; m = json.load(open('manifest.json')); $1; json.dump(m, open('manifest.json', 'w'), indent=2)"; }
# edit <file> <old> <new>: replaces the first occurrence of the text in the file, byte for byte (the \r and \n escapes are read).
edit() { python3 -I -c "import sys; p = sys.argv[1]; b = open(p, 'rb').read(); o, n = (sys.argv[i].encode().decode('unicode_escape').encode() for i in (2, 3)); assert o in b; open(p, 'wb').write(b.replace(o, n, 1))" "$@"; }
# mutant <name> <expected FAIL text> <command run in the copy's supplied/ folder; the fetched files are in ../../load/>: the check must
# exit 1 and print a FAIL line with the text.
mutant() {
  local name=$1 expect=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/mutant-$n
  mkdir -p "$dir/data"
  cp -R "$root/data/supplied" "$dir/data/supplied"
  cp -R "$cache/load" "$dir/load"
  (cd "$dir/data/supplied" && eval "$@") >/dev/null 2>&1
  out=$(python3 -I "$root/ci/dataset.py" check "$dir/data" --files "$dir/load" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && echo "$out" | grep '^FAIL' | grep -qF "$expect"; then
    pass "$name: FAIL '$expect'"
  else
    fail "$name: rc $rc, wanted a FAIL line with '$expect': $(echo "$out" | grep '^FAIL')"
  fi
  rm -rf "$dir"
}

mutant "a row count off by one" "carriers.csv has 3 rows, the manifest says 4" "sed 's/\"rows\": 3,/\"rows\": 4,/' manifest.json > m.tmp && mv m.tmp manifest.json"
mutant "YES in IsAlternate" "IsAlternate holds only 0 or 1" "edit ../../load/bom.csv ',0,\\r\\nBOM-0001' ',YES,\\r\\nBOM-0001'"
mutant "a header with a space" "the bill of materials header has no space" "edit ../../load/bom.csv UnitOfMeasure 'Unit of Measure'"
mutant "the bill of materials file name in uppercase" "is lowercase" "mv ../../load/bom.csv ../../load/BOM.tmp && mv ../../load/BOM.tmp ../../load/BOM.csv && sed 's/\"bom.csv\"/\"BOM.csv\"/' manifest.json > m.tmp && mv m.tmp manifest.json"
mutant "a listed file missing" "every listed file exists (missing: suppliers.csv)" "rm ../../load/suppliers.csv"
mutant "the supplied dataset without its LICENSE" "the supplied dataset's folder holds the upstream LICENSE" "rm LICENSE"
mutant "an extra unlisted CSV file" "no unlisted CSV file is present (extra: extra.csv)" "printf 'a,b\n1,2\n' > ../../load/extra.csv"
mutant "a CSV file in the dataset folder" "no CSV file is in the dataset folder (found: carriers.csv)" "cp ../../load/carriers.csv carriers.csv"
mutant "a main file whose bytes differ from the manifest's sha256" "carriers.csv does not match its sha256" "edit ../../load/carriers.csv UPS UPX"
mutant "a sha256 one character off" "carriers.csv does not match its sha256" "mj \"m['files'][0]['sha256'] = m['files'][0]['sha256'][:-1] + ('0' if m['files'][0]['sha256'][-1] != '0' else '1')\""
mutant "a bill of materials that is not the fixed pinned file" "has the SHA-256 of the fixed pinned file" "edit ../../load/bom.csv PROD001 PRODXXX"
mutant "a path with a dot-dot segment" "well formed" "mj \"m['files'][0]['path'] = 'dataset/../carriers.csv'\""
mutant "a commit that is not 40 hex characters" "well formed" "mj \"m['source']['commit'] = 'main'\""
mutant "a sha256 in capitals" "well formed" "mj \"m['files'][0]['sha256'] = m['files'][0]['sha256'].upper()\""
mutant "a missing sha256" "the manifest keys are" "mj \"del m['files'][0]['sha256']\""
mutant "a missing path" "the manifest keys are" "mj \"del m['files'][0]['path']\""
mutant "the supplied rows no longer add up" "rows add up to 30938" "sed 's/\"rows\": 39,/\"rows\": 38,/' manifest.json > m.tmp && mv m.tmp manifest.json"
mutant "a dataset folder with no manifest" "the dataset folder second has a manifest.json" "mkdir ../second && cp LICENSE ../second/LICENSE"
mutant "the bill of materials not last" "exactly one LoadBOM entry, and it comes last" "python3 -I -c \"
import json
m = json.load(open('manifest.json'))
m['files'].insert(0, m['files'].pop())
json.dump(m, open('manifest.json', 'w'), indent=2)
\""
# (QA) The manifest checks: each change below leaves every file and row count as they were and must still fail.
mutant "a manifest key lost" "the manifest keys are" "mj \"del m['horizon']\""
mutant "an unknown manifest key added" "the manifest keys are" "mj \"m['extra'] = 1\""
mutant "an empty source field" "the manifest keys are" "mj \"m['source']['commit'] = ''\""
mutant "an unknown loader" "the manifest keys are" "mj \"m['files'][0]['loader'] = 'LoadAll'\""
mutant "a row count written as text" "the manifest keys are" "mj \"m['files'][0]['rows'] = '3'\""
mutant "an impossible snapshot date" "snapshotDate and horizon are dates written YYYY-MM-DD" "mj \"m['snapshotDate'] = '2026-02-30'\""
mutant "a horizon in another format" "snapshotDate and horizon are dates written YYYY-MM-DD" "mj \"m['horizon'] = '01/31/2027'\""
mutant "another snapshot date for the supplied dataset" "snapshot date is 2026-12-11" "mj \"m['snapshotDate'] = '2026-12-12'\""
mutant "the main files out of name order" "the LoadData files are in name order" "mj \"m['files'][0], m['files'][1] = m['files'][1], m['files'][0]\""
mutant "a table listed twice" "no table is listed twice" "mj \"m['files'][1]['table'] = m['files'][0]['table']\""
mutant "a file listed twice" "no file is listed twice" "mj \"m['files'][1]['file'] = m['files'][0]['file']\""

# gmutant <name> <expected FAIL text> <command run in the copy's second/ folder>: the check must exit 1 and print a FAIL line with the
# text. A generated dataset has no fetched files, so no --files folder is given.
gmutant() {
  local name=$1 expect=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/gmutant-$n
  mkdir -p "$dir/data"
  cp -R "$root/data/second" "$dir/data/second"
  (cd "$dir/data/second" && eval "$@") >/dev/null 2>&1
  out=$(python3 -I "$root/ci/dataset.py" check "$dir/data" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && ! echo "$out" | grep -q '^SKIP' && echo "$out" | grep '^FAIL' | grep -qF "$expect"; then
    pass "$name: FAIL '$expect'"
  else
    fail "$name: rc $rc, wanted a FAIL line with '$expect': $(echo "$out" | grep '^\(FAIL\|SKIP\)')"
  fi
}

gmutant "the generated dataset with a row count off by one" "second: every rows value equals the parsed data rows (carriers.csv has 3 rows, the manifest says 4)" "sed 's/\"rows\": 3,/\"rows\": 4,/' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with an unlisted CSV file" "second: the folder holds nothing but manifest.json and the listed files (extra: extra.csv)" "printf 'a,b\n1,2\n' > extra.csv"
gmutant "the generated dataset with a listed file missing" "second: every listed file exists (missing: carriers.csv)" "rm carriers.csv"
gmutant "the generated dataset with a source key added" "second: the manifest keys are" "sed 's/\"generator\": {/\"source\": {}, \"generator\": {/' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with a seed that has a leading zero" "second: the manifest keys are" "sed 's/\"seed\": \"1\"/\"seed\": \"01\"/' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with another generator tool" "second: the manifest keys are" "sed 's/ocudocket_tools.generator/other.generator/' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with YES in IsAlternate" "second: IsAlternate holds only 0 or 1" "edit bom.csv ',0,\nBOM-0001' ',YES,\nBOM-0001'"
gmutant "the generated dataset with a file name that has a folder part" "second: the manifest keys are" "sed 's#\"file\": \"carriers.csv\"#\"file\": \"sub/carriers.csv\"#' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with an empty name" "second: the name is a non-empty string" "sed 's/\"name\": \"Generated dataset, seed 1\"/\"name\": \"\"/' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with an impossible snapshot date" "second: snapshotDate and horizon are dates written YYYY-MM-DD" "sed 's/\"2026-12-11\"/\"2026-02-30\"/' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with a file listed twice" "second: no file is listed twice" "sed 's/\"file\": \"customers.csv\"/\"file\": \"carriers.csv\"/' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with a table listed twice" "second: no table is listed twice" "sed 's/\"SC_Data.Customer\"/\"SC_Data.Carrier\"/' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with a line break in a file name" "second: the manifest keys are" "sed 's#\"file\": \"carriers.csv\"#\"file\": \"car\\\\nriers.csv\"#' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with a table that is not an SC_Data table" "second: the manifest keys are" "sed 's/\"SC_Data.Carrier\"/\"not a table\"/' manifest.json > m.tmp && mv m.tmp manifest.json"
gmutant "the generated dataset with a negative row count" "second: the manifest keys are" "sed 's/\"rows\": 3,/\"rows\": -1,/' manifest.json > m.tmp && mv m.tmp manifest.json"
# A dot entry beside the files (.DS_Store) is not an unlisted file: the check passes.
n=$((n + 1))
mkdir -p "$tmp/gdot/data"
cp -R "$root/data/second" "$tmp/gdot/data/second"
: > "$tmp/gdot/data/second/.DS_Store"
out=$(python3 -I "$root/ci/dataset.py" check "$tmp/gdot/data" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL'; then pass "the generated dataset with a .DS_Store beside its files passes"; else fail "the generated dataset with a .DS_Store: rc $rc: $(echo "$out" | grep '^FAIL')"; fi
# A manifest that has a source is not generated: generated lists nothing for it.
n=$((n + 1))
mkdir -p "$tmp/gsource"
cp -R "$root/data/second" "$tmp/gsource/second"
sed 's/"generator": {/"source": {}, "generator": {/' "$tmp/gsource/second/manifest.json" > "$tmp/gsource/m.tmp" && mv "$tmp/gsource/m.tmp" "$tmp/gsource/second/manifest.json"
out=$(python3 -I "$root/ci/dataset.py" generated "$tmp/gsource" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then pass "generated lists nothing for a manifest that has a source"; else fail "generated with a source: rc $rc: $out"; fi
# fetch reads a generator block as check does: that copy is one FAIL line that names it, and nothing is fetched for it.
out=$(python3 -I "$root/ci/dataset.py" fetch "$tmp/gsource" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && [ "$out" = "FAIL second: the manifest has a generator block but is not a generated dataset's (ci/dataset.py check names the fault)" ]; then pass "fetch of a refused generator block is one FAIL line"; else fail "fetch of a refused generator block: rc $rc: $out"; fi
# fetch --to takes exactly one sourced dataset: none (a generated one only) or two fail before any request.
mkdir -p "$tmp/gonly" "$tmp/two/a" "$tmp/two/b"
cp -R "$root/data/second" "$tmp/gonly/second"
cp "$root/data/supplied/manifest.json" "$tmp/two/a/" && cp "$root/data/supplied/manifest.json" "$tmp/two/b/"
for case in "gonly:holds no sourced dataset folder" "two:holds more than one sourced dataset folder"; do
  out=$(python3 -I "$root/ci/dataset.py" fetch "$tmp/${case%%:*}" --to "$tmp/to-${case%%:*}" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && echo "$out" | grep -qF "${case#*:} (--to takes one)" && [ ! -e "$tmp/to-${case%%:*}" ]; then pass "fetch --to on ${case%%:*}: FAIL '${case#*:}'"; else fail "fetch --to on ${case%%:*}: rc $rc: $out"; fi
done

# fetch: only a cached file whose bytes differ is requested again (one request to github.com), and its FAIL line names the file.
copy=$tmp/cache-copy
mkdir -p "$copy"
cp -R "$cache/upstream" "$copy/upstream"
printf 'tampered' > "$copy/upstream/dataset/salesOrders.csv"
out=$(python3 -I "$root/ci/dataset.py" fetch "$root/data" --to "$copy" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^PASS supplied: 17 files match their sha256 .* (1 fetched, 16 reused)$' && cmp -s "$copy/upstream/dataset/salesOrders.csv" "$cache/upstream/dataset/salesOrders.csv"; then
  pass "fetch: a tampered cached file is fetched again, the other 16 are reused"
else
  fail "fetch with a tampered cache file: rc $rc: $out"
fi
mkdir -p "$tmp/badsha/supplied" "$tmp/badsha-cache"
cp "$root/data/supplied/LICENSE" "$tmp/badsha/supplied/LICENSE"
python3 -I -c "
import json
m = json.load(open('$root/data/supplied/manifest.json'))
m['files'][0]['sha256'] = '0' * 64
json.dump(m, open('$tmp/badsha/supplied/manifest.json', 'w'), indent=2)
"
out=$(python3 -I "$root/ci/dataset.py" fetch "$tmp/badsha" --to "$tmp/badsha-cache" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep '^FAIL' | grep -qF 'carriers.csv (dataset/carriers.csv) does not match its sha256, fetched from https://github.com/' && [ ! -e "$tmp/badsha-cache/load" ]; then
  pass "fetch: a file that does not match its sha256 is named in the FAIL line and nothing is loaded"
else
  fail "fetch with a wrong sha256: rc $rc: $out"
fi

[ "$fails" -eq 0 ]
