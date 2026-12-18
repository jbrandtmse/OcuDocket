#!/usr/bin/env bash
# Tier 1, hermetic: ci/release-tree.sh. In a temporary repository (never a commit) it pins that the assembled README.md is the
# files of docs/readme/*.md in name order, one blank line between them, and that the repository's own docs/readme/ carries the
# marked blocks install, no-bash, reset and api-status, each followed by a fenced sh block, and that a tree with contract/ gets the bundle
# contract/ocudocket-api.json (one that parses) while a tree without it gets none. It also pins, with a fake npm on the PATH, that
# a tree without web/ builds nothing, that a tree with web/package.json runs npm ci --ignore-scripts and npm run build and ends
# with no node_modules, .angular or src/generated, without an OCD_ROOT the caller exported, and that a failing npm, a build without web/dist/index.html and a tree that
# fails ci/release-check.sh each fail the release tree. The built trees hold the README's three screenshots as minimal PNG files, which
# ci/release-check.sh asks for (ci/tests/release-check.test.sh pins its refusal of a missing one). They hold the contract sources too:
# the release check refuses a tree without contract/ocudocket-api.json (Story 30.22, DW-36), so a web tree with no contract/ fails the
# release tree with the FAIL line naming the bundle, and one with contract/ carries the bundle.
# --steps "<names>" (AD-23): the release tree's release/steps is the list, one name per line with 0 first, and the repository's own
# release/steps is not touched; ci/steps.py check must pass on the tree, so an unknown name, health-view without 1 and an empty list are
# refused with one FAIL line that names the problem and no "release-tree: <out>" line, and a ci/steps.py that fails with no FAIL line has
# its output printed; with no --steps the file is the repository's.
# The release tree holds no copy of the owner's inbox (_bmad-output/implementation-artifacts/unattended-inbox-snapshot.md) and keeps the
# other records; a glob character in --steps is not expanded.
# The redaction: in <out>/_bmad-output/ and <out>/docs/handoff/ only, /Users/<name>/ and /home/<name>/ (not runner) become ~/, the
# scratch folders of macOS become <tmp>/, and a checkout path written with dashes inside one becomes /-~-; every other folder keeps its
# text, and so does a file with a NUL byte.
# The release check runs ci/public-check.sh on a web tree: a machine path in a file outside those two folders fails the release tree.
# Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-reltree.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# build <repo>: a repository with the real release-tree.sh, the release-check.sh it runs and the dataset.py that release-check.sh
# asks, and the given docs/readme files; sets treeish to its index tree.
build() {
  mkdir -p "$1/ci" "$1/docs/readme"
  cp "$root/ci/release-tree.sh" "$root/ci/release-check.sh" "$root/ci/dataset.py" "$root/ci/public-check.sh" "$root/ci/steps.py" "$root/ci/layers.py" "$1/ci/"
  git -C "$1" init -q
}

# contract_sources <repo>: the contract's sources and the tool that bundles them, as ci/release-tree.sh reads them.
contract_sources() {
  cp "$root/ci/contract.py" "$1/ci/contract.py"
  mkdir -p "$1/contract" "$1/src/OcuDocket/Api"
  cp "$root/contract/common.json" "$root/contract/codes.json" "$root/contract/status.json" "$1/contract/"
  cp "$root/src/OcuDocket/Api/ErrorWriter.cls" "$1/src/OcuDocket/Api/"
}

# Name order: 10-a, 20-b, 5-c (a plain character sort, not a numeric one).
r1=$tmp/r1
build "$r1"
printf 'A one\n' > "$r1/docs/readme/10-a.md"
printf 'B two\n\nB more\n' > "$r1/docs/readme/20-b.md"
printf 'C three' > "$r1/docs/readme/5-c.md"
git -C "$r1" add -A
tree=$(git -C "$r1" write-tree)
bash "$r1/ci/release-tree.sh" "$tmp/out1" --ref "$tree" >/dev/null
want=$(printf 'A one\n\nB two\n\nB more\n\nC three\n')
if [ "$(cat "$tmp/out1/README.md")" = "$want" ]; then pass "README.md is the readme files in name order, a blank line between them"; else fail "README.md differs: $(cat "$tmp/out1/README.md")"; fi
[ -f "$tmp/out1/ci/release-tree.sh" ] && pass "the tracked files are in the release tree" || fail "the tracked files are not in the release tree"

# A non-empty output folder is refused.
if bash "$r1/ci/release-tree.sh" "$tmp/out1" --ref "$tree" >/dev/null 2>&1; then fail "a non-empty output folder is accepted"; else pass "a non-empty output folder is refused"; fi

# The repository's own readme files.
r2=$tmp/r2
build "$r2"
cp "$root"/docs/readme/*.md "$r2/docs/readme/"
git -C "$r2" add -A
tree=$(git -C "$r2" write-tree)
if bash "$r2/ci/release-tree.sh" "$tmp/out2" --ref "$tree" >/dev/null 2>&1; then pass "a tree with no contract/ is assembled"; else fail "a tree with no contract/ is not assembled"; fi
for name in install no-bash reset api-status; do
  if awk -v want="$name" '
    state == 0 && $0 == "<!-- ci-run: " want " -->" { state = 1; next }
    state == 1 && $0 ~ /^[ \t]*$/ { next }
    state == 1 && $0 == "```sh" { ok = 1 }
    state == 1 { exit }
    END { exit ok ? 0 : 1 }
  ' "$tmp/out2/README.md"; then pass "README.md has the ci-run block $name"; else fail "README.md lacks the ci-run block $name"; fi
done
first=$(grep -n '^## Install' "$tmp/out2/README.md" | head -n 1 | cut -d: -f1)
second=$(grep -n '^## Reset' "$tmp/out2/README.md" | head -n 1 | cut -d: -f1)
if [ -n "$first" ] && [ -n "$second" ] && [ "$first" -lt "$second" ]; then pass "the install section comes before the reset section"; else fail "the order of the install and reset sections is wrong"; fi

# The repository's own contract: the release tree carries the bundle, and the README holds the api-status block.
r3=$tmp/r3
build "$r3"
contract_sources "$r3"
cp "$root"/docs/readme/*.md "$r3/docs/readme/"
git -C "$r3" add -A
tree=$(git -C "$r3" write-tree)
if bash "$r3/ci/release-tree.sh" "$tmp/out3" --ref "$tree" >/dev/null 2>&1; then pass "a tree with contract/ is assembled"; else fail "a tree with contract/ is not assembled"; fi
if python3 -c 'import json, sys; d = json.load(open(sys.argv[1])); sys.exit(0 if "/v1/status" in d["paths"] else 1)' "$tmp/out3/contract/ocudocket-api.json" 2>/dev/null; then pass "the release tree carries contract/ocudocket-api.json, and it parses"; else fail "the release tree has no parsable contract/ocudocket-api.json"; fi
if grep -qxF '<!-- ci-run: api-status -->' "$tmp/out3/README.md" && grep -qF 'curl -s -u sam:ocudocket' "$tmp/out3/README.md"; then pass "README.md holds the api-status block"; else fail "README.md lacks the api-status block"; fi
[ ! -e "$tmp/out2/contract/ocudocket-api.json" ] && pass "a tree with no contract/ gets no bundle" || fail "a tree with no contract/ got a bundle"

# A contract that fails its check fails the release tree.
echo '{' > "$r3/contract/status.json"
git -C "$r3" add -A
tree=$(git -C "$r3" write-tree)
if bash "$r3/ci/release-tree.sh" "$tmp/out4" --ref "$tree" >/dev/null 2>&1; then fail "a broken contract still assembles a tree"; else pass "a broken contract fails the release tree"; fi

# The screen's build, with a fake npm that logs its calls: `ci` makes node_modules, `run build` makes web/dist and the folders that
# are not shipped. FAKE_NPM_FAIL names the call that fails; FAKE_NPM_DIST is the files the build leaves in web/dist.
fake=$tmp/fake
mkdir -p "$fake"
cat > "$fake/npm" <<'SH'
#!/usr/bin/env bash
echo "$PWD npm $* (OCD_ROOT ${OCD_ROOT-unset})" >> "$FAKE_NPM_LOG"
[ "${FAKE_NPM_FAIL:-}" = "$1" ] && exit 1
case $1 in
  ci) mkdir -p node_modules/pkg && echo x > node_modules/pkg/index.js ;;
  run)
    mkdir -p dist .angular src/generated
    for f in ${FAKE_NPM_DIST:-index.html 3rdpartylicenses.txt}; do echo x > "dist/$f"; done
    echo x > src/generated/api.ts
    ;;
esac
SH
chmod +x "$fake/npm"
export FAKE_NPM_LOG=$tmp/npm.log

# A tree without web/ builds nothing.
: > "$FAKE_NPM_LOG"
if PATH="$fake:$PATH" bash "$r2/ci/release-tree.sh" "$tmp/out5" --ref "$(git -C "$r2" write-tree)" >/dev/null 2>&1 && [ ! -s "$FAKE_NPM_LOG" ]; then pass "a tree without web/ builds nothing"; else fail "a tree without web/ ran npm: $(cat "$FAKE_NPM_LOG")"; fi

# A tree with web/package.json (r5 holds the contract sources, r10 holds none).
web_repo() {
  build "$1"
  cp "$root"/docs/readme/*.md "$1/docs/readme/"
  # The three screenshots, as minimal PNG files made here (ci/release-check.sh refuses a tree without them).
  mkdir -p "$1/docs/images"
  for image in decision-list decision-options decision-log; do
    printf '\211PNG\r\n\032\n\000\000\000\rIHDR\000\000\000\001\000\000\000\001\010\006\000\000\000\037\025\304\211' > "$1/docs/images/$image.png"
  done
  mkdir -p "$1/web/src"
  echo '{}' > "$1/web/package.json"
  echo x > "$1/web/src/index.html"
}
r5=$tmp/r5
web_repo "$r5"
contract_sources "$r5"
git -C "$r5" add -A
tree5=$(git -C "$r5" write-tree)
: > "$FAKE_NPM_LOG"
if OCD_ROOT=$tmp/elsewhere PATH="$fake:$PATH" bash "$r5/ci/release-tree.sh" "$tmp/out6" --ref "$tree5" >/dev/null 2>&1; then pass "a tree with web/package.json is built"; else fail "a tree with web/package.json is not built"; fi
if grep -qF "/out6/web npm ci --ignore-scripts" "$FAKE_NPM_LOG" && grep -qF "/out6/web npm run build" "$FAKE_NPM_LOG"; then pass "the build runs npm ci --ignore-scripts, then npm run build, in the tree's web/"; else fail "npm calls: $(cat "$FAKE_NPM_LOG")"; fi
if grep -F "/out6/web npm run build" "$FAKE_NPM_LOG" | grep -qF "(OCD_ROOT unset)"; then pass "the build reads the tree's own root, not an OCD_ROOT the caller exported"; else fail "the build saw the caller's OCD_ROOT: $(cat "$FAKE_NPM_LOG")"; fi
if [ ! -e "$tmp/out6/web/node_modules" ] && [ ! -e "$tmp/out6/web/.angular" ] && [ ! -e "$tmp/out6/web/src/generated" ]; then pass "node_modules, .angular and src/generated are gone from the tree"; else fail "the tree still holds node_modules, .angular or src/generated"; fi
if [ -f "$tmp/out6/web/dist/index.html" ] && [ -f "$tmp/out6/web/dist/3rdpartylicenses.txt" ]; then pass "the tree holds web/dist/index.html and 3rdpartylicenses.txt"; else fail "the tree lacks web/dist/index.html or 3rdpartylicenses.txt"; fi

if python3 -c 'import json, sys; d = json.load(open(sys.argv[1])); sys.exit(0 if d["openapi"].startswith("3.1") and d["paths"] else 1)' "$tmp/out6/contract/ocudocket-api.json" 2>/dev/null; then pass "the built tree carries contract/ocudocket-api.json, an OpenAPI 3.1 document with paths"; else fail "the built tree has no OpenAPI 3.1 contract/ocudocket-api.json"; fi

for call in ci run; do
  if FAKE_NPM_FAIL=$call PATH="$fake:$PATH" bash "$r5/ci/release-tree.sh" "$tmp/out7-$call" --ref "$tree5" >/dev/null 2>&1; then fail "a failing npm $call still assembles a tree"; else pass "a failing npm $call fails the release tree"; fi
done
if FAKE_NPM_DIST=3rdpartylicenses.txt PATH="$fake:$PATH" bash "$r5/ci/release-tree.sh" "$tmp/out8" --ref "$tree5" >/dev/null 2>&1; then fail "a build with no web/dist/index.html still assembles a tree"; else pass "a build with no web/dist/index.html fails the release tree"; fi
if out=$(FAKE_NPM_DIST=index.html PATH="$fake:$PATH" bash "$r5/ci/release-tree.sh" "$tmp/out9" --ref "$tree5" 2>&1); then
  fail "a tree without 3rdpartylicenses.txt still assembles"
elif printf '%s\n' "$out" | grep '^FAIL' | grep -qF 'web/dist/3rdpartylicenses.txt is missing'; then
  pass "a tree that fails ci/release-check.sh fails the release tree"
else
  fail "a tree without 3rdpartylicenses.txt failed for another reason: $out"
fi

# A web tree with no contract/ has no bundle, and the release check refuses it.
r10=$tmp/r10
web_repo "$r10"
git -C "$r10" add -A
tree10=$(git -C "$r10" write-tree)
if out=$(PATH="$fake:$PATH" bash "$r10/ci/release-tree.sh" "$tmp/out10" --ref "$tree10" 2>&1); then
  fail "a web tree with no contract/ still assembles: $out"
elif [ "$(printf '%s\n' "$out" | grep -c '^FAIL')" -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL' | grep -qF 'contract/ocudocket-api.json is missing'; then
  pass "a web tree with no contract/ fails the release tree with one FAIL line, naming contract/ocudocket-api.json"
else
  fail "a web tree with no contract/ failed for another reason: $out"
fi

# --steps. A repository with the step switch's own files: release/steps is 0, and Config.cls lists the eight step names.
rs=$tmp/rs
build "$rs"
printf 'A one\n' > "$rs/docs/readme/10-a.md"
mkdir -p "$rs/release" "$rs/src/OcuDocket/Core"
printf '0\n' > "$rs/release/steps"
cp "$root/src/OcuDocket/Core/Config.cls" "$rs/src/OcuDocket/Core/Config.cls"
git -C "$rs" add -A
trees=$(git -C "$rs" write-tree)
steps_list="0 1 2a health-view 3 soft-goods back-test"

if bash "$rs/ci/release-tree.sh" "$tmp/s1" --ref "$trees" >/dev/null 2>&1 && [ "$(cat "$tmp/s1/release/steps")" = "0" ]; then pass "no --steps: release/steps is the repository's 0"; else fail "no --steps: release/steps is not 0"; fi
if bash "$rs/ci/release-tree.sh" "$tmp/s2" --ref "$trees" --steps "$steps_list" >/dev/null 2>&1; then pass "--steps with the release list is accepted"; else fail "--steps with the release list is refused"; fi
if [ "$(cat "$tmp/s2/release/steps")" = "$(printf '0\n1\n2a\nhealth-view\n3\nsoft-goods\nback-test')" ]; then pass "--steps writes one name per line, 0 first"; else fail "--steps wrote: $(tr '\n' ' ' < "$tmp/s2/release/steps")"; fi
if python3 -I "$root/ci/steps.py" check "$tmp/s2" >/dev/null 2>&1; then pass "ci/steps.py check passes on the release tree with the list"; else fail "ci/steps.py check fails on the release tree with the list"; fi
if [ "$(git -C "$rs" show "$trees:release/steps")" = "0" ] && [ "$(cat "$rs/release/steps")" = "0" ]; then pass "the repository's own release/steps is still 0"; else fail "the repository's release/steps changed"; fi
if bash "$rs/ci/release-tree.sh" "$tmp/s3" --ref "$trees" --steps "1 2a" >/dev/null 2>&1 && [ "$(cat "$tmp/s3/release/steps")" = "$(printf '0\n1\n2a')" ]; then pass "--steps without 0 gets 0 first"; else fail "--steps '1 2a': $(tr '\n' ' ' < "$tmp/s3/release/steps" 2>&1)"; fi
if bash "$rs/ci/release-tree.sh" "$tmp/s3b" --ref "$trees" --steps "1 0 1 2a" >/dev/null 2>&1 && [ "$(cat "$tmp/s3b/release/steps")" = "$(printf '0\n1\n2a')" ]; then pass "--steps with 0 inside and a name twice: 0 first, each name once"; else fail "--steps '1 0 1 2a': $(tr '\n' ' ' < "$tmp/s3b/release/steps" 2>&1)"; fi
# No --steps on a tree whose release/steps holds the release list (main's commit, which a demo deploy assembles from): the list is kept.
GIT_INDEX_FILE=$tmp/rs-index git -C "$rs" read-tree "$trees"
listed_blob=$(printf '0\n1\n2a\nhealth-view\n3\nsoft-goods\nback-test\n' | git -C "$rs" hash-object -w --stdin)
GIT_INDEX_FILE=$tmp/rs-index git -C "$rs" update-index --add --cacheinfo "100644,$listed_blob,release/steps"
treel=$(GIT_INDEX_FILE=$tmp/rs-index git -C "$rs" write-tree)
if bash "$rs/ci/release-tree.sh" "$tmp/s4" --ref "$treel" >/dev/null 2>&1 && [ "$(cat "$tmp/s4/release/steps")" = "$(printf '0\n1\n2a\nhealth-view\n3\nsoft-goods\nback-test')" ]; then pass "no --steps on a tree with the release list: the list is kept"; else fail "no --steps on a tree with the release list: $(tr '\n' ' ' < "$tmp/s4/release/steps" 2>&1)"; fi
n=0
steps_refused() { # <name> <steps> <text>
  local out
  n=$((n + 1))
  if out=$(bash "$rs/ci/release-tree.sh" "$tmp/sr-$n" --ref "$trees" --steps "$2" 2>&1); then
    fail "$1: still assembles"
  elif printf '%s\n' "$out" | grep -qF -- "$3" && ! printf '%s\n' "$out" | grep -q '^release-tree: /'; then
    pass "$1: refused, naming '$3'"
  else
    fail "$1: wanted '$3' and no assembled tree: $out"
  fi
}
steps_refused "an unknown step name" "0 1 nope" "nope"
steps_refused "health-view without step 1" "0 2a health-view" "health-view"
steps_refused "an empty list" "" "names no step"
# A glob character in the list is a name that ci/steps.py refuses, whatever files the folder it runs in holds.
mkdir -p "$tmp/glob-cwd"
: > "$tmp/glob-cwd/back-test"
if out=$(cd "$tmp/glob-cwd" && bash "$rs/ci/release-tree.sh" "$tmp/s-glob" --ref "$trees" --steps "0 *" 2>&1); then fail "a glob in --steps is expanded and accepted: $out"; elif printf '%s\n' "$out" | grep -qF -- '*'; then pass "a glob character in --steps is a refused name, not the files of the folder"; else fail "a glob in --steps: $out"; fi
if bash "$rs/ci/release-tree.sh" "$tmp/s-none" --ref "$trees" --steps >/dev/null 2>&1; then fail "--steps with no value is accepted"; else pass "--steps with no value is refused"; fi
# A ci/steps.py that fails with no FAIL line: its output is printed, not swallowed.
rsc=$tmp/rsc
build "$rsc"
printf 'A one\n' > "$rsc/docs/readme/10-a.md"
printf 'import sys\nprint("steps-check-broke")\nsys.exit(1)\n' > "$rsc/ci/steps.py"
git -C "$rsc" add -A
treesc=$(git -C "$rsc" write-tree)
if out=$(bash "$rsc/ci/release-tree.sh" "$tmp/s-crash" --ref "$treesc" --steps "0 1" 2>&1); then fail "a failing ci/steps.py still assembles"; elif printf '%s\n' "$out" | grep -qF 'steps-check-broke'; then pass "a ci/steps.py that fails with no FAIL line has its output printed"; else fail "a failing ci/steps.py: nothing said: $out"; fi

# The redaction.
rr=$tmp/rr
build "$rr"
printf 'A one\n' > "$rr/docs/readme/10-a.md"
mkdir -p "$rr/_bmad-output/notes" "$rr/docs/handoff" "$rr/docs/other" "$rr/ci/tests"
u="/Us""ers"; h="/ho""me"; pt="/priv""ate/tmp"; pv="/priv""ate/var"; vf="/var/""folders"; du="-Us""ers"
printf 'a %s/alice/git/x\nb `%s/bob/y.md`\nc %s/runner/z\nd %s/claude-501/s/f.log\ne %s/folders/ab/T/q\nf %s/ab/cd/g\ng %s/alice\nh %s/<name>/z\ni %s/claude-501/%s-alice-git-x/f\n' "$u" "$h" "$h" "$pt" "$pv" "$vf" "$u" "$u" "$pt" "$du" > "$rr/_bmad-output/notes/n.md"
printf 'path: %s/alice/doc.md\n' "$u" > "$rr/docs/handoff/h.md"
printf 'path: %s/alice/doc.md\n' "$u" > "$rr/docs/other/o.md"
printf 'See %s/someone/x.\n' "$u" > "$rr/ci/tests/fixture.sh"
printf 'PNG\0%s/alice/b\n' "$u" > "$rr/_bmad-output/notes/b.bin"
mkdir -p "$rr/_bmad-output/implementation-artifacts"
printf 'inbox\n' > "$rr/_bmad-output/implementation-artifacts/unattended-inbox-snapshot.md"
printf 'spec\n' > "$rr/_bmad-output/implementation-artifacts/spec-a.md"
git -C "$rr" add -A
treer=$(git -C "$rr" write-tree)
bash "$rr/ci/release-tree.sh" "$tmp/r-out" --ref "$treer" >/dev/null 2>&1
want=$(printf 'a ~/git/x\nb `~/y.md`\nc %s/runner/z\nd <tmp>/claude-501/s/f.log\ne <tmp>/folders/ab/T/q\nf <tmp>/ab/cd/g\ng ~\nh %s/<name>/z\ni <tmp>/claude-501/-~-git-x/f\n' "$h" "$u")
if [ "$(cat "$tmp/r-out/_bmad-output/notes/n.md")" = "$want" ]; then pass "the redaction rewrites the listed forms under _bmad-output/ (the dashed checkout path too), and leaves runner and a <name> placeholder"; else fail "_bmad-output/notes/n.md: $(cat "$tmp/r-out/_bmad-output/notes/n.md")"; fi
if [ "$(cat "$tmp/r-out/docs/handoff/h.md")" = "path: ~/doc.md" ]; then pass "the redaction rewrites docs/handoff/"; else fail "docs/handoff/h.md: $(cat "$tmp/r-out/docs/handoff/h.md")"; fi
if cmp -s "$rr/docs/other/o.md" "$tmp/r-out/docs/other/o.md" && cmp -s "$rr/ci/tests/fixture.sh" "$tmp/r-out/ci/tests/fixture.sh"; then pass "the redaction leaves docs/other/ and the fixtures of ci/tests/ alone"; else fail "the redaction touched another folder"; fi
if cmp -s "$rr/_bmad-output/notes/b.bin" "$tmp/r-out/_bmad-output/notes/b.bin"; then pass "the redaction leaves a file with a NUL byte alone"; else fail "the redaction changed a binary file"; fi
if [ ! -e "$tmp/r-out/_bmad-output/implementation-artifacts/unattended-inbox-snapshot.md" ] && [ -f "$tmp/r-out/_bmad-output/implementation-artifacts/spec-a.md" ]; then pass "the release tree drops the copy of the owner's inbox and keeps the other records"; else fail "the inbox copy is in the release tree, or another record is gone"; fi
if grep -qF "$u" "$rr/_bmad-output/notes/n.md"; then pass "the repository's own files are not redacted"; else fail "the repository's file was redacted"; fi

# The public check inside the release check: a machine path outside the two folders fails a web tree.
rw=$tmp/rw
web_repo "$rw"
contract_sources "$rw"
printf 'See %s/alice/x.\n' "$u" > "$rw/docs/note.md"
git -C "$rw" add -A
treew=$(git -C "$rw" write-tree)
if out=$(PATH="$fake:$PATH" bash "$rw/ci/release-tree.sh" "$tmp/out-w" --ref "$treew" 2>&1); then
  fail "a web tree with a machine path still assembles"
elif printf '%s\n' "$out" | grep -qxF 'FAIL machine-path: docs/note.md:1'; then
  pass "a web tree with a machine path fails the release tree with the public check's FAIL line"
else
  fail "a web tree with a machine path failed for another reason: $out"
fi
mkdir -p "$rw/_bmad-output"
printf 'See %s/alice/x.\n' "$u" > "$rw/_bmad-output/note.md"
printf 'A one\n' > "$rw/docs/note.md"
git -C "$rw" add -A
treew=$(git -C "$rw" write-tree)
if PATH="$fake:$PATH" bash "$rw/ci/release-tree.sh" "$tmp/out-w2" --ref "$treew" >/dev/null 2>&1; then pass "a machine path under _bmad-output/ is redacted, and the public check passes the web tree"; else fail "a redacted web tree fails the release tree"; fi

[ "$fails" -eq 0 ]
