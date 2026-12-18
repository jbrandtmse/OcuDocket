#!/usr/bin/env bash
# Tier 1, hermetic: ci/release-check.sh on fixture trees. Pins that a clean tree passes (with a font and its OFL text, also when
# that text's name is upper case, and a licenses file that names other packages) and that each of these fails with one FAIL line
# naming the path or package: no web/dist/3rdpartylicenses.txt, a font with no OFL*.txt beside it, a node_modules path (at the
# top and deep in the tree), the build's web/.angular or web/src/generated left in the tree, a caniuse-lite, lightningcss or
# lru-cache path (a platform package of lightningcss included), a licenses file that names one of those three packages, and a CSV
# file under data/ (the manifest and the LICENSE beside it pass). A generated dataset's folder passes: its manifest and the CSV file
# that the manifest lists. In that folder an unlisted CSV file fails, a CSV file in a subfolder fails, and the listed file fails when the
# manifest also has a source; a CSV file directly under data/ with the listed name fails. (QA) The committed data/second folder passes as it is, and a tree whose ci/dataset.py cannot answer
# `generated` fails with one FAIL line that says so.
# (Story 30.19) The three screenshots of the README, docs/images/decision-list.png, decision-options.png and decision-log.png, must be
# in the tree and carry the PNG signature: a missing one, a file that is no PNG and an empty file each fail naming the path, and with
# no docs/images folder the three are named. The fixture writes minimal PNG files at run time.
# (Story 30.22, DW-36) The tree must carry contract/ocudocket-api.json, the bundle that the README's absolute main-branch link opens:
# a tree without it fails with "contract/ocudocket-api.json is missing", and a file that is no JSON, or that is not an OpenAPI 3.1
# document with paths, fails with "contract/ocudocket-api.json is not an OpenAPI 3.1 document". The fixture writes a minimal bundle at run time.
# (Story 30.5) The release check runs ci/public-check.sh on the tree and prints its FAIL lines as its own: a machine path, a token, a
# private key header, the stub line or the notice line of the reference source, and a file or folder named irislib or irissys each fail
# with the public check's line, "FAIL <category>: <file>:<line>", and the matched text is not printed. A ci/public-check.sh that is
# missing beside it fails with one line that says so, and one that fails (exit 1 or 2) with no FAIL line fails with one line too. The
# fixture builds each dirty string at run time from pieces.
# Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-relcheck.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

n=0
# tree <edit>: a clean tree, then the shell edit run in it; sets dir.
tree() {
  n=$((n + 1))
  dir=$tmp/tree-$n
  mkdir -p "$dir/web/dist/fonts" "$dir/web/src"
  printf '<html></html>\n' > "$dir/web/dist/index.html"
  printf '%s\n' '--------------------' 'Package: @angular/core' 'License: "MIT"' '' '--------------------' 'Package: rxjs' 'License: "Apache-2.0"' > "$dir/web/dist/3rdpartylicenses.txt"
  printf 'font\n' > "$dir/web/dist/fonts/inter.woff2"
  printf 'OFL\n' > "$dir/web/dist/fonts/OFL-Inter.txt"
  mkdir -p "$dir/docs/images"
  for image in decision-list decision-options decision-log; do
    # The PNG signature and an IHDR chunk (a 1 x 1 image), written at run time: no image file is committed for the test.
    printf '\211PNG\r\n\032\n\000\000\000\rIHDR\000\000\000\001\000\000\000\001\010\006\000\000\000\037\025\304\211' > "$dir/docs/images/$image.png"
  done
  mkdir -p "$dir/contract"
  printf '{"openapi":"3.1.0","paths":{"/v1/status":{}}}\n' > "$dir/contract/ocudocket-api.json"
  (cd "$dir" && eval "$1") >/dev/null 2>&1
}

# expect_pass <name> <edit>; expect_fail <name> <expected text> <edit>
expect_pass() {
  tree "$2"
  if out=$(bash "$root/ci/release-check.sh" "$dir" 2>&1); then pass "$1"; else fail "$1: $out"; fi
}
expect_fail() {
  tree "$3"
  out=$(bash "$root/ci/release-check.sh" "$dir" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL' | grep -qF -- "$2" && [ "$(printf '%s\n' "$out" | grep -c '^FAIL')" -eq 1 ]; then pass "$1: FAIL '$2'"; else fail "$1: rc $rc, wanted exactly one FAIL with '$2': $out"; fi
}

expect_pass "a clean tree" "true"
expect_fail "a missing screenshot" "docs/images/decision-log.png is missing" "rm docs/images/decision-log.png"
expect_fail "a missing screenshot, the first of the three" "docs/images/decision-list.png is missing" "rm docs/images/decision-list.png"
expect_fail "a screenshot that is not a PNG" "docs/images/decision-options.png is not a PNG" "printf 'not a png' > docs/images/decision-options.png"
expect_fail "an empty screenshot" "docs/images/decision-list.png is not a PNG" ": > docs/images/decision-list.png"
expect_fail "no contract bundle" "contract/ocudocket-api.json is missing" "rm contract/ocudocket-api.json"
expect_fail "a contract bundle that is not JSON" "contract/ocudocket-api.json is not an OpenAPI 3.1 document" "printf 'not json' > contract/ocudocket-api.json"
expect_fail "a contract bundle that is OpenAPI 3.0" "contract/ocudocket-api.json is not an OpenAPI 3.1 document" "printf '{\"openapi\":\"3.0.0\",\"paths\":{\"/v1/status\":{}}}' > contract/ocudocket-api.json"
expect_fail "a contract bundle with no paths" "contract/ocudocket-api.json is not an OpenAPI 3.1 document" "printf '{\"openapi\":\"3.1.0\",\"paths\":{}}' > contract/ocudocket-api.json"
expect_pass "a clean tree with the dataset's manifest and LICENSE under data/" "mkdir -p data/supplied && echo '{}' > data/supplied/manifest.json && echo MIT > data/supplied/LICENSE"
expect_fail "a CSV file under data/" "data/supplied/carriers.csv is a CSV file under data/" "mkdir -p data/supplied && printf 'a\\n' > data/supplied/carriers.csv"
expect_fail "a CSV file with an upper-case extension under data/" "data/supplied/BOM.CSV is a CSV file under data/" "mkdir -p data/supplied && printf 'a\\n' > data/supplied/BOM.CSV"
# A generated dataset's manifest, as ci/dataset.py reads it: it lists a.csv.
gen='{"name":"Generated dataset, seed 1","snapshotDate":"2026-12-11","horizon":"2027-01-31","generator":{"tool":"ocudocket_tools.generator","seed":"1"},"files":[{"file":"a.csv","table":"SC_Data.Carrier","rows":1,"loader":"LoadData"}]}'
src='{"name":"Generated dataset, seed 1","snapshotDate":"2026-12-11","horizon":"2027-01-31","source":{},"generator":{"tool":"ocudocket_tools.generator","seed":"1"},"files":[{"file":"a.csv","table":"SC_Data.Carrier","rows":1,"loader":"LoadData"}]}'
expect_pass "a generated dataset's folder with its manifest and the CSV file that it lists" "mkdir -p data/second && echo '$gen' > data/second/manifest.json && printf 'a\\n1\\n' > data/second/a.csv"
expect_fail "a CSV file that the generated dataset's manifest does not list" "data/second/b.csv is a CSV file under data/" "mkdir -p data/second && echo '$gen' > data/second/manifest.json && printf 'a\\n1\\n' > data/second/a.csv && printf 'a\\n1\\n' > data/second/b.csv"
expect_fail "the listed CSV file of a manifest that also has a source" "data/second/a.csv is a CSV file under data/" "mkdir -p data/second && echo '$src' > data/second/manifest.json && printf 'a\\n1\\n' > data/second/a.csv"
expect_fail "a CSV file in a subfolder of the generated dataset's folder" "data/second/sub/a.csv is a CSV file under data/" "mkdir -p data/second/sub && echo '$gen' > data/second/manifest.json && printf 'a\\n1\\n' > data/second/sub/a.csv"
expect_fail "a CSV file directly under data/ with the name a generated dataset lists" "data/a.csv is a CSV file under data/" "mkdir -p data/second && echo '$gen' > data/second/manifest.json && printf 'a\\n1\\n' > data/second/a.csv && printf 'a\\n1\\n' > data/a.csv"
expect_pass "the committed data/second folder, its manifest and 17 CSV files" "mkdir -p data && cp -R '$root/data/second' data/second"
expect_pass "a clean tree with a package whose name only starts like a build-only one" "mkdir -p web/src/lru-cache-notes"
expect_fail "no 3rdpartylicenses.txt" "web/dist/3rdpartylicenses.txt is missing" "rm web/dist/3rdpartylicenses.txt"
expect_fail "a font with no OFL text" "web/dist/fonts/inter.woff2 has no OFL*.txt beside it" "rm web/dist/fonts/OFL-Inter.txt"
expect_fail "a font whose OFL text is in another folder" "web/dist/fonts/inter.woff2 has no OFL*.txt beside it" "mv web/dist/fonts/OFL-Inter.txt web/dist/OFL-Inter.txt"
expect_fail "a font with an upper-case extension and no OFL text" "web/dist/big/BIG.WOFF2 has no OFL*.txt beside it" "mkdir -p web/dist/big && printf font > web/dist/big/BIG.WOFF2"
expect_fail "a node_modules folder" "web/node_modules is a node_modules path" "mkdir web/node_modules"
expect_fail "a node_modules folder deep in the tree" "docs/a/node_modules is a node_modules path" "mkdir -p docs/a/node_modules"
expect_fail "the build's .angular folder left" "web/.angular is left by the screen's build" "mkdir -p web/.angular/cache"
expect_fail "the generated sources left" "web/src/generated is left by the screen's build" "mkdir -p web/src/generated && echo x > web/src/generated/api.ts"
expect_pass "a font whose OFL text has an upper-case extension" "mv web/dist/fonts/OFL-Inter.txt web/dist/fonts/OFL.TXT"
expect_fail "a caniuse-lite folder" "web/dist/caniuse-lite is a file or folder of a build-only package" "mkdir web/dist/caniuse-lite"
expect_fail "a lightningcss platform folder" "lightningcss-darwin-arm64 is a file or folder of a build-only package" "mkdir web/src/lightningcss-darwin-arm64"
expect_fail "a lru-cache file" "web/dist/lru-cache is a file or folder of a build-only package" "echo x > web/dist/lru-cache"
expect_fail "a licenses file that names caniuse-lite" "names a build-only package: Package: caniuse-lite" "printf '%s\n' 'Package: caniuse-lite' >> web/dist/3rdpartylicenses.txt"
expect_fail "a licenses file that names lightningcss-linux-x64-gnu" "names a build-only package: Package: lightningcss-linux-x64-gnu" "printf '%s\n' 'Package: lightningcss-linux-x64-gnu' >> web/dist/3rdpartylicenses.txt"
expect_fail "a licenses file that names lru-cache" "names a build-only package: Package: lru-cache" "printf '%s\n' 'Package: lru-cache' >> web/dist/3rdpartylicenses.txt"

# (QA) release-check.sh asks the ci/dataset.py beside it: with no such file it must not pass the data/ guard silently.
n=$((n + 1))
mkdir -p "$tmp/no-dataset-py/ci"
cp "$root/ci/release-check.sh" "$tmp/no-dataset-py/ci/release-check.sh"
tree "mkdir -p data/second && printf 'a\\n1\\n' > data/second/a.csv"
out=$(bash "$tmp/no-dataset-py/ci/release-check.sh" "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL' | grep -qF 'ci/dataset.py generated failed on' && ! printf '%s\n' "$out" | grep -q 'release-check: ok'; then
  pass "a ci/dataset.py that cannot answer is a FAIL line, and a CSV file under data/ does not pass"
else
  fail "no ci/dataset.py beside release-check.sh: rc $rc: $out"
fi

# (Story 30.5) The public check, run by the release check.
u_path="/Us""ers/alice/x"
expect_fail "a machine path in a file" "machine-path: docs/note.md:2" "printf 'a\\nsee %s\\n' '$u_path' > docs/note.md"
expect_fail "a machine path in the screen's build" "machine-path: web/dist/main.js:1" "printf 'var p=\"%s\";\\n' '$u_path' > web/dist/main.js"
expect_fail "a token" "token: docs/a.env:1" "printf 'x=ghp_%s\\n' \"\$(printf '%036d' 3)\" > docs/a.env"
expect_fail "a private key header" "private-key: docs/k.pem:1" "printf '%s\\n' '-----BEGIN OPENSSH PRIVATE'' KEY-----' > docs/k.pem"
expect_fail "the stub line of the reference source" "reference-stub: docs/A.cls:1" "printf '%s\\n' '// DEPLOYED WITH''OUT SOURCE (note added by the export)' > docs/A.cls"
expect_fail "the notice line of the reference source" "reference-header: docs/B.cls:2" "printf '%s\\n%s\\n' '/*' 'Confidential property of Inter''Systems Corporation. */' > docs/B.cls"
expect_fail "a folder named irislib" "reference-path: irislib" "mkdir irislib && echo x > irislib/x.cls"
expect_pass "a clean tree with /home/runner/ and a tilde path" "printf 'a /home/runner/work and ~/git\\n' > docs/note.md"
tree "printf 'x %s\\n' '$u_path' > docs/note.md"
out=$(bash "$root/ci/release-check.sh" "$dir" 2>&1)
case $out in *"$u_path"*) fail "the release check prints the matched path" ;; *) pass "the release check does not print the matched path" ;; esac
n=$((n + 1))
mkdir -p "$tmp/no-public-check/ci"
cp "$root/ci/release-check.sh" "$root/ci/dataset.py" "$tmp/no-public-check/ci/"
tree "true"
out=$(bash "$tmp/no-public-check/ci/release-check.sh" "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'FAIL ci/public-check.sh failed on' && ! printf '%s\n' "$out" | grep -q 'release-check: ok'; then pass "no ci/public-check.sh beside the release check is a FAIL line"; else fail "no ci/public-check.sh: rc $rc: $out"; fi
for code in 1 2; do
  mkdir -p "$tmp/broken-public-check-$code/ci"
  cp "$root/ci/release-check.sh" "$root/ci/dataset.py" "$tmp/broken-public-check-$code/ci/"
  printf 'echo "Traceback: it broke"\nexit %s\n' "$code" > "$tmp/broken-public-check-$code/ci/public-check.sh"
  out=$(bash "$tmp/broken-public-check-$code/ci/release-check.sh" "$dir" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | grep -c '^FAIL ci/public-check.sh failed on')" -eq 1 ] && ! printf '%s\n' "$out" | grep -qF 'it is missing' && ! printf '%s\n' "$out" | grep -q 'release-check: ok'; then pass "a ci/public-check.sh that exits $code with no FAIL line is one FAIL line"; else fail "a ci/public-check.sh that exits $code with no FAIL line: rc $rc: $out"; fi
done

# Every missing screenshot gets its own line.
tree "rm -r docs/images"
out=$(bash "$root/ci/release-check.sh" "$dir" 2>&1)
if [ "$(printf '%s\n' "$out" | grep -c '^FAIL docs/images/decision-.*png is missing')" -eq 3 ] && [ "$(printf '%s\n' "$out" | grep -c '^FAIL')" -eq 3 ]; then pass "no docs/images folder prints one FAIL line for each of the three screenshots"; else fail "no docs/images folder: $out"; fi

# Every finding gets its own line.
tree "mkdir web/node_modules web/dist/caniuse-lite; rm web/dist/3rdpartylicenses.txt"
out=$(bash "$root/ci/release-check.sh" "$dir" 2>&1)
if [ "$(printf '%s\n' "$out" | grep -c '^FAIL')" -eq 3 ]; then pass "three findings print three FAIL lines"; else fail "three findings: $out"; fi
if bash "$root/ci/release-check.sh" >/dev/null 2>&1; then fail "no argument is accepted"; else pass "no argument is refused"; fi

[ "$fails" -eq 0 ]
