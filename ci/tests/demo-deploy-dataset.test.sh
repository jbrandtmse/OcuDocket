#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.11, DW-332): the host copy of the dataset in `bash demo/deploy.sh --config <file> update`, against the fakes of
# demo-deploy-lib.sh (a fake ssh into a fake host home, a fake docker, a fake host-check.sh that logs the dataset folders it finds, and a
# fake demo/dataset.py that logs each call and writes <folder>/upstream/f.csv). The copy is demo/dataset/<id>.<sha12>, where sha12 is the
# first 12 hexadecimal characters of the SHA-256 of the tree's data/<id>/manifest.json. Pins:
#   - the first deploy fetches into the copy its manifest names, and the update steps in the runner's log have a `dataset` step between
#     build and install;
#   - an update whose manifest bytes are the same logs `dataset same <sha12>`, fetches nothing, checks the copy once and keeps the one copy; a host that has only
#     the earlier folder demo/dataset/<id>/ gets its first per-digest copy from it, with no fetch, and the earlier folder goes at update-end;
#   - an update whose manifest bytes changed (the same files, re-serialized), or whose OCUDOCKET_DATASET names another id, logs
#     `dataset changed <old12> <new12>`, seeds the new copy from the earlier one, fetches and checks into it, and the install runs while
#     both copies exist; at update-end only the new copy of that id is left (for changed bytes; another id's copies are not removed);
#   - the copy of an unchanged manifest is checked every time: a copy that fails its check is fetched into and checked again, and the
#     update fails only when that fetch or check fails; update-end removes the other copies only when the current copy is there and the
#     manifest, hence its digest, is not missing;
#   - a fetch or a check that fails ends the update with one line naming the step dataset, the earlier package serves, the earlier copy is
#     byte-identical and the restored tree's manifest still names it, so the earlier package's daily install passes its own check.
# Needs bash, git, python3, rsync and the standard tools; no Docker, no network. Prints one PASS or FAIL line per case.
set -u
. "$(cd "$(dirname "$0")" && pwd)/demo-deploy-lib.sh"

sha12_of() { shasum -a 256 "$1" | cut -c1-12; }
run_log() { cat "$dep/demo/log/update-run.log" 2>/dev/null; }
copies() { ls "$dep/demo/dataset" 2>/dev/null | tr '\n' ' '; }

# running_case <name>: a first deploy that succeeded, then a changed class in the tree. Sets old12 and old_copy.
running_case() {
  new_case "$1"
  printf '0 5 * * * /usr/local/bin/other-job\n' > "$fdir/crontab"
  touch -t 202001010000 "$tree/src/a.cls"
  deploy --from "$tree" up
  if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 8; fi
  echo 'DEMO_VOLUME=ocudocket_durable_20261203040000' >> "$dep/.env"
  echo 'two' > "$tree/src/a.cls"
  old12=$(sha12_of "$tree/data/supplied/manifest.json")
  old_copy=$dep/demo/dataset/supplied.$old12
  : > "$fdir/dataset-fetches"
  n_before=$(wc -l < "$calls" | tr -d ' ')
  folder_before=$(synced_sum "$dep")
}

# =====================================================================================================================
# 1. The first deploy
# =====================================================================================================================

running_case first
check "the first deploy's dataset step fetches and checks into demo/dataset/<id>.<sha12>, and no other folder is made" bash -c '
  [ -f "$1/upstream/f.csv" ] && [ "$(ls "$2/demo/dataset" | tr "\n" " ")" = "supplied.$3 " ] && grep -q "^dataset.py fetch supplied demo/dataset/supplied.$3$" "$4" && grep -q "^dataset.py check supplied demo/dataset/supplied.$3$" "$4"' \
  _ "$old_copy" "$dep" "$old12" "$calls"

# =====================================================================================================================
# 2. The same manifest
# =====================================================================================================================

deploy --from "$tree" update
after_calls
check "the update with the same manifest exits 0" test "$rc" -eq 0
if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 12; fi
check "the same manifest: the update logs dataset same <sha12>, and the step runs between build and install" bash -c '
  order=$(sed -n "s/^step \([a-z]*\) [0-9]* s$/\1/p" "$1/demo/log/update-run.log" | tr "\n" " ")
  grep -q " dataset same $2$" "$1/demo/log/deploy.log" && [ "$order" = "begin sync configure validate tag build dataset install label end " ]' _ "$dep" "$old12"
check "the same manifest: nothing is fetched, the copy is checked once, and the one copy is the one the install saw" bash -c '
  ! grep -q "^dataset.py fetch" "$1" && [ "$(grep -c "^dataset.py check" "$1")" = 1 ] && [ ! -s "$2/dataset-fetches" ] && grep "^install-now " "$1" | grep -q "datasets=supplied.$3,\$" && [ "$(ls "$4/demo/dataset" | tr "\n" " ")" = "supplied.$3 " ]' _ "$c/calls-update" "$fdir" "$old12" "$dep"

# the host has only the earlier folder demo/dataset/<id>/ (the layout before this story)
running_case legacy
mv "$old_copy" "$dep/demo/dataset/supplied"
legacy_mode=$(mode_of "$dep/demo/dataset/supplied/upstream/f.csv")
deploy --from "$tree" update
after_calls
check "a host with only the earlier folder: the update exits 0 and logs dataset same <sha12>" bash -c '[ "$1" = 0 ] && grep -q " dataset same $2$" "$3/demo/log/deploy.log"' _ "$rc" "$old12" "$dep"
check "the first per-digest copy is made from the earlier folder with no fetch, checked once, the install sees both, and the earlier folder is gone at update-end" bash -c '
  [ ! -s "$1/dataset-fetches" ] && ! grep -q "^dataset.py fetch" "$2" && grep -q "^dataset.py check supplied demo/dataset/supplied.$3$" "$2" \
  && grep "^install-now " "$2" | grep -q "datasets=supplied,supplied.$3,\$" && [ "$(ls "$4/demo/dataset" | tr "\n" " ")" = "supplied.$3 " ] && [ "$(cat "$4/demo/dataset/supplied.$3/upstream/f.csv")" = a ]' \
  _ "$fdir" "$c/calls-update" "$old12" "$dep"
check "the copy made from the earlier folder keeps the folder's file modes" test "$(mode_of "$dep/demo/dataset/supplied.$old12/upstream/f.csv")" = "$legacy_mode"

# =====================================================================================================================
# 3. A changed manifest
# =====================================================================================================================

running_case changed
printf '{ "files": [] }\n' > "$tree/data/supplied/manifest.json"
new12=$(sha12_of "$tree/data/supplied/manifest.json")
echo marker > "$old_copy/upstream/seeded.txt"
old_sum=$(tree_sum "$old_copy")
deploy --from "$tree" update
after_calls
check "a manifest whose bytes changed: the update exits 0" test "$rc" -eq 0
if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 12; fi
check "the change is logged as dataset changed <old12> <new12>, once" bash -c '[ "$(grep -c " dataset changed $1 $2\$" "$3/demo/log/deploy.log")" = 1 ] && [ "$1" != "$2" ]' _ "$old12" "$new12" "$dep"
check "the new copy is seeded from the earlier one, fetched and checked into its own folder" bash -c '
  [ "$(cat "$1/demo/dataset/supplied.$3/upstream/seeded.txt")" = marker ] && grep -q "^dataset.py fetch supplied demo/dataset/supplied.$3$" "$2" && grep -q "^dataset.py check supplied demo/dataset/supplied.$3$" "$2" \
  && [ "$(cat "$4/dataset-fetches")" = "demo/dataset/supplied.$3" ]' _ "$dep" "$c/calls-update" "$new12" "$fdir"
check "the install ran while both copies existed, and only the new copy is left after update-end" bash -c '
  grep "^install-now " "$1" | grep -q "datasets=supplied.$2,supplied.$3,\$" && [ "$(ls "$4/demo/dataset" | tr "\n" " ")" = "supplied.$3 " ]' _ "$c/calls-update" "$old12" "$new12" "$dep"
check "the label is written and cron is on" bash -c '[ -n "$1" ] && [ "$2" = 1 ]' _ "$(label_of)" "$(cron_lines)"

# the earlier copy is untouched while the install runs: the fake install records nothing, so the update stops before update-end
running_case changedkeep
printf '{ "files": [] }\n' > "$tree/data/supplied/manifest.json"
echo marker > "$old_copy/upstream/seeded.txt"
old_sum=$(tree_sum "$old_copy")
echo 1 > "$fdir/install-now-rc"
deploy --from "$tree" update
check "an install that fell back keeps the earlier copy byte for byte, and the new copy is there for a later try" bash -c '[ "$1" = 1 ] && [ "$2" = "$3" ] && [ -f "$4/upstream/f.csv" ]' _ "$rc" "$(tree_sum "$old_copy")" "$old_sum" \
  "$dep/demo/dataset/supplied.$(sha12_of "$tree/data/supplied/manifest.json")"

# another dataset id
running_case otherid
mkdir -p "$tree/data/other"
printf '{ "files": [ "other" ] }\n' > "$tree/data/other/manifest.json"
other12=$(sha12_of "$tree/data/other/manifest.json")
echo 'OCUDOCKET_DATASET=other' >> "$conf"
deploy --from "$tree" update
after_calls
check "OCUDOCKET_DATASET naming another id: dataset changed, the new id's copy is fetched and the install saw both" bash -c '
  [ "$1" = 0 ] && grep -q " dataset changed $2 $3\$" "$4/demo/log/deploy.log" && grep -q "^dataset.py fetch other demo/dataset/other.$3$" "$5" && grep "^install-now " "$5" | grep -q "datasets=other.$3,supplied.$2,\$"' \
  _ "$rc" "$old12" "$other12" "$dep" "$c/calls-update"

# =====================================================================================================================
# 4. A failed fetch or check: the update falls back and the earlier copy stays usable
# =====================================================================================================================

for flag in dataset-fetch-fails dataset-check-fails; do
  running_case "fail-$flag"
  printf '{ "files": [] }\n' > "$tree/data/supplied/manifest.json"
  old_manifest_sum=$(sum_of "$dep/data/supplied/manifest.json")
  echo marker > "$old_copy/upstream/seeded.txt"
  old_sum=$(tree_sum "$old_copy")
  echo 1 > "$fdir/$flag"
  deploy --from "$tree" update
  after_calls
  check "$flag: exit 1 with one line that names the step dataset" bash -c '[ "$1" = 1 ] && [ "$(printf "%s\n" "$2" | grep -c "^deploy: the update failed at step dataset[.]")" = 1 ]' _ "$rc" "$out"
  check "$flag: the earlier copy is byte-identical, and the restored tree's manifest still names it" bash -c '[ "$1" = "$2" ] && [ "$3" = "$4" ] && [ "$5" = "$6" ]' _ "$(tree_sum "$old_copy")" "$old_sum" \
    "$(sum_of "$dep/data/supplied/manifest.json")" "$old_manifest_sum" "$(sha12_of "$dep/data/supplied/manifest.json")" "$old12"
  check "$flag: the earlier package's daily install check passes: the copy its manifest names has the file the check reads" test -f "$old_copy/upstream/f.csv"
  check "$flag: no install ran, the label is unchanged, the synced files are as before and cron is on" bash -c '! grep -q "install-now" "$1" && [ "$2" = "$3" ] && [ "$4" = 1 ]' _ "$c/calls-update" "$(synced_sum "$dep")" "$folder_before" "$(cron_lines)"
done

# a host copy of the same manifest that does not check and cannot be fetched into (the legacy folder is not there either): the update falls
# back at step dataset
running_case samebad
mv "$old_copy" "$c/copy-away"
echo 1 > "$fdir/dataset-fetch-fails"
deploy --from "$tree" update
check "the same manifest with no copy to use and a fetch that fails: exit 1 naming the step dataset, nothing installed" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the update failed at step dataset[.]" && ! grep -q "install-now" "$3"' _ "$rc" "$out" "$calls"

# a copy of the same manifest that has its upstream folder but fails its check (a partial copy): it is checked, fetched into and checked
# again, and the update goes on
running_case samepartial
rm -f -- "$old_copy/upstream/f.csv"
deploy --from "$tree" update
after_calls
check "the same manifest, a partial copy: exit 0, dataset same <sha12>, the check failed once, a fetch into that copy, then a check that passed, and the file is back" bash -c '
  [ "$1" = 0 ] && grep -q " dataset same $2\$" "$3/demo/log/deploy.log" && [ "$(cat "$4/dataset-fetches")" = "demo/dataset/supplied.$2" ] \
  && [ "$(grep -c "^dataset.py check supplied demo/dataset/supplied.$2\$" "$5")" = 2 ] && [ "$(cat "$6/upstream/f.csv")" = a ] && grep -q "install-now" "$5"' _ "$rc" "$old12" "$dep" "$fdir" "$c/calls-update" "$old_copy"

# the guard of dataset_cleanup: update-end removes the other copies only when the current copy is there and its digest and id are not empty
running_case guard
mkdir -p "$dep/demo/dataset/supplied.aaaaaaaaaaaa/upstream" "$dep/demo/dataset/supplied/upstream"
echo a > "$dep/demo/dataset/supplied.aaaaaaaaaaaa/upstream/f.csv"
echo a > "$dep/demo/dataset/supplied/upstream/f.csv"
mv "$old_copy" "$c/copy-away"
host_step update-end
check "update-end with the current copy absent: the earlier copy and the earlier folder stay, and nothing is logged as removed" bash -c '
  [ "$1" = 0 ] && [ -f "$2/demo/dataset/supplied.aaaaaaaaaaaa/upstream/f.csv" ] && [ -f "$2/demo/dataset/supplied/upstream/f.csv" ] && ! grep -q "other than .* are removed" "$2/demo/log/deploy.log"' _ "$hrc" "$dep"
mv "$c/copy-away" "$old_copy"
mv "$dep/data/supplied/manifest.json" "$c/manifest-away"
host_step update-end
check "update-end with no manifest (an empty digest): every copy stays" bash -c '
  [ "$1" = 0 ] && [ -d "$2/demo/dataset/supplied.aaaaaaaaaaaa/upstream" ] && [ -d "$2/demo/dataset/supplied/upstream" ] && [ -d "$3/upstream" ] && ! grep -q "other than .* are removed" "$2/demo/log/deploy.log"' _ "$hrc" "$dep" "$old_copy"
mv "$c/manifest-away" "$dep/data/supplied/manifest.json"
host_step update-end
check "update-end with the current copy there: the earlier copy and the earlier folder are removed and the current copy stays" bash -c '
  [ "$1" = 0 ] && [ ! -e "$2/demo/dataset/supplied.aaaaaaaaaaaa" ] && [ ! -e "$2/demo/dataset/supplied" ] && [ -d "$3/upstream" ] && grep -q "other than .* are removed" "$2/demo/log/deploy.log"' _ "$hrc" "$dep" "$old_copy"

echo
[ "$fails" -eq 0 ]
