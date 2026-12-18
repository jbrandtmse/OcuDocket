#!/usr/bin/env bash
# Tier 1, hermetic: ci/release-commit.sh, which builds the commit for main from a release tree. It runs in a scratch repository with a
# bare "remote"; no repository of ours changes and nothing is pushed. Pins:
#   - the commit's tree is the release tree, file for file and byte for byte (a CRLF file under a .gitattributes that converts it, and the
#     executable bit, stay as they are), the files that .gitignore ignores included
#     (web/dist/index.html and contract/ocudocket-api.json), and the repository's own index and work tree are untouched;
#   - --orphan gives a commit with no parent, --onto <rev> gives one whose only parent is <rev> (the default is --orphan);
#   - the only ref it writes is refs/release/candidate: the refs of the repository, and of the remote, are the same before and after, the
#     output names the commit and the push command, and no remote's ref moves;
#   - it refuses, with exit 1, a message that names the problem (with the FAIL lines of the check it ran) and no new candidate: a tree with
#     no web/dist/index.html, a bundle that is not byte for byte `ci/contract.py bundle` of the tree, a tree with no bundle, a steps list
#     that ci/steps.py refuses, and a tree on which ci/public-check.sh tree fails;
#   - a finding of ci/public-check.sh history is printed as the owner's decision, with its three choices, and does not refuse, also when
#     the findings are more than a pipe holds; a history check that cannot run exits 1 with no clean result and no push command;
#   - an update-ref that fails is a refusal that says so;
#   - a steps list of only 0 gets a note; the --orphan push command carries a lease;
#   - a usage error exits 2 and a revision that does not exist is refused.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-relcommit.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

u_path="/Us""ers/alice/x"

# The scratch repository: the helper and the tools it calls, the contract's sources, an ignore file that ignores the two outputs, and a
# bare repository as origin.
repo=$tmp/repo
bare=$tmp/origin.git
mkdir -p "$repo/ci" "$repo/contract" "$repo/src/OcuDocket/Api" "$repo/src/OcuDocket/Core" "$repo/release" "$repo/docs/readme"
git init -q "$repo"
git init -q --bare "$bare"
git -C "$repo" config user.email t@example.com
git -C "$repo" config user.name t
git -C "$repo" config commit.gpgsign false
cp "$root/ci/release-commit.sh" "$root/ci/public-check.sh" "$root/ci/steps.py" "$root/ci/layers.py" "$root/ci/contract.py" "$repo/ci/" 2> /dev/null
cp "$root/contract/common.json" "$root/contract/codes.json" "$root/contract/status.json" "$repo/contract/"
cp "$root/src/OcuDocket/Api/ErrorWriter.cls" "$repo/src/OcuDocket/Api/"
cp "$root/src/OcuDocket/Core/Config.cls" "$repo/src/OcuDocket/Core/"
printf '0\n' > "$repo/release/steps"
printf 'A readme.\n' > "$repo/docs/readme/10-a.md"
printf 'web/dist/\n/contract/ocudocket-api.json\n__pycache__/\n' > "$repo/.gitignore"
git -C "$repo" add -A
git -C "$repo" commit -q -m base
git -C "$repo" branch -M main
git -C "$repo" remote add origin "$bare"
git -C "$repo" push -q origin main
base=$(git -C "$repo" rev-parse HEAD)
script=$repo/ci/release-commit.sh
if [ ! -f "$script" ]; then
  fail "ci/release-commit.sh does not exist"
  exit 1
fi

# A release tree: the repository's tracked files, the steps list of the release, the screen's build and the bundle.
n=0
new_tree() {
  n=$((n + 1))
  tree=$tmp/tree-$n
  mkdir -p "$tree"
  git -C "$repo" archive "$base" | tar -x -C "$tree"
  printf '0\n1\n2a\nhealth-view\n3\nsoft-goods\nback-test\n' > "$tree/release/steps"
  mkdir -p "$tree/web/dist/assets"
  printf '<html></html>\n' > "$tree/web/dist/index.html"
  printf 'x\n' > "$tree/web/dist/assets/app.js"
  printf '* text=auto eol=lf\n' > "$tree/.gitattributes"
  printf 'a license line\r\nand another\r\n' > "$tree/web/dist/3rdpartylicenses.txt"
  printf '#!/bin/sh\n' > "$tree/ci/tool.sh"
  chmod +x "$tree/ci/tool.sh"
  python3 "$repo/ci/contract.py" bundle "$tree/contract/ocudocket-api.json" "$tree" > /dev/null
}

refs() { git -C "$repo" for-each-ref | grep -v 'refs/release/candidate$'; }
candidate() { git -C "$repo" rev-parse --verify --quiet refs/release/candidate || echo none; }

new_tree
refs_before=$(refs)
remote_before=$(git --git-dir="$bare" for-each-ref)
status_before=$(git -C "$repo" status --porcelain)
out=$(TMPDIR=$tmp bash "$script" "$tree" --orphan 2>&1)
rc=$?
sha=$(candidate)
if [ "$rc" -eq 0 ] && printf '%s' "$sha" | grep -Eq '^[0-9a-f]{40}$'; then pass "--orphan: a commit, and refs/release/candidate names it"; else fail "--orphan: rc $rc, candidate $sha: $out"; fi
if printf '%s\n' "$out" | grep -qF "$sha" && printf '%s\n' "$out" | grep -q 'git push .*refs/release/candidate:refs/heads/main'; then pass "the output names the commit and the push command"; else fail "the output: $out"; fi
if [ "$(git -C "$repo" rev-list --parents -n 1 "$sha" | wc -w | tr -d ' ')" -eq 1 ]; then pass "--orphan: the commit has no parent"; else fail "--orphan: the commit has a parent"; fi
if git -C "$repo" check-ignore -q web/dist/index.html && git -C "$repo" check-ignore -q contract/ocudocket-api.json; then pass "(setup) the repository's .gitignore ignores web/dist/ and the bundle"; else fail "(setup) the two outputs are not ignored in the scratch repository"; fi
git -C "$repo" ls-tree -r --name-only "$sha" | LC_ALL=C sort > "$tmp/in-commit.txt"
(cd "$tree" && find . -type f | sed 's|^\./||' | LC_ALL=C sort) > "$tmp/in-tree.txt"
if cmp -s "$tmp/in-commit.txt" "$tmp/in-tree.txt"; then pass "the commit holds exactly the files of the tree"; else fail "the file lists differ: $(diff "$tmp/in-commit.txt" "$tmp/in-tree.txt" | head -5 | tr '\n' ' ')"; fi
if grep -qx 'web/dist/index.html' "$tmp/in-commit.txt" && grep -qx 'contract/ocudocket-api.json' "$tmp/in-commit.txt"; then pass "the commit holds web/dist/index.html and contract/ocudocket-api.json although both are ignored"; else fail "the commit lacks an ignored output"; fi
same=1
while IFS= read -r file; do
  git -C "$repo" show "$sha:$file" | cmp -s - "$tree/$file" || same=0
done < "$tmp/in-tree.txt"
if git -C "$repo" show "$sha:web/dist/3rdpartylicenses.txt" | cmp -s - "$tree/web/dist/3rdpartylicenses.txt" && git -C "$repo" ls-tree "$sha" ci/tool.sh | grep -q '^100755 '; then pass "a file with CRLF stays as it is under a .gitattributes that converts it, and an executable file stays executable"; else fail "the CRLF file or the mode changed"; fi
if [ "$same" -eq 1 ]; then pass "every file of the commit equals the tree's file, byte for byte"; else fail "a file of the commit differs from the tree's"; fi
if [ "$refs_before" = "$(refs)" ] && [ "$remote_before" = "$(git --git-dir="$bare" for-each-ref)" ] && [ "$status_before" = "$(git -C "$repo" status --porcelain)" ]; then pass "no ref of the repository or of the remote moved, and the work tree and index are as they were"; else fail "a ref, the remote or the work tree changed: refs [$refs_before] [$(refs)] status [$status_before] [$(git -C "$repo" status --porcelain)]"; fi
if [ "$(git -C "$repo" for-each-ref refs/release | wc -l | tr -d ' ')" -eq 1 ]; then pass "refs/release/candidate is the only ref written"; else fail "more refs under refs/release"; fi

# --onto, and the default.
new_tree
out=$(TMPDIR=$tmp bash "$script" "$tree" --onto main 2>&1)
rc=$?
sha=$(candidate)
if [ "$rc" -eq 0 ] && [ "$(git -C "$repo" rev-list --parents -n 1 "$sha" | cut -d' ' -f2-)" = "$base" ]; then pass "--onto main: the commit's only parent is main"; else fail "--onto main: rc $rc: $out"; fi
if [ "$(git -C "$repo" rev-parse "$sha^{tree}")" != "$(git -C "$repo" rev-parse "$base^{tree}")" ] && git -C "$repo" show "$sha:release/steps" | grep -qx 'back-test'; then pass "--onto main: the commit's tree is the release tree, not main's"; else fail "--onto main: the tree is wrong"; fi
new_tree
TMPDIR=$tmp bash "$script" "$tree" > /dev/null 2>&1
if [ "$(git -C "$repo" rev-list --parents -n 1 "$(candidate)" | wc -w | tr -d ' ')" -eq 1 ]; then pass "no option: the default is --orphan"; else fail "no option: the commit has a parent"; fi

# Refusals leave the candidate as it was.
refused() { # <name> <text>: the tree in tree is refused, with the text, and the candidate does not change
  local before after
  before=$(candidate)
  out=$(TMPDIR=$tmp bash "$script" "$tree" --orphan 2>&1)
  rc=$?
  after=$(candidate)
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF -- "$2" && [ "$before" = "$after" ]; then pass "$1: refused, '$2'"; else fail "$1: rc $rc, candidate $before -> $after, wanted '$2': $out"; fi
}
new_tree
printf ' ' >> "$tree/contract/ocudocket-api.json"
refused "a bundle that is not the contract's bundle (one added byte)" "bundle"
new_tree
python3 -I -c 'import json, sys; p = sys.argv[1]; d = json.load(open(p)); d["info"]["title"] = "Another title"; json.dump(d, open(p, "w"), indent=2, sort_keys=True); open(p, "a").write("\n")' "$tree/contract/ocudocket-api.json"
refused "a bundle of another content" "bundle"
new_tree
mv "$tree/contract/ocudocket-api.json" "$tmp/moved-bundle.json"
refused "a tree with no bundle" "bundle"
new_tree
mv "$tree/web/dist/index.html" "$tmp/moved-index.html"
refused "a tree with no web/dist/index.html" "web/dist/index.html"
new_tree
printf '0\nnope\n' > "$tree/release/steps"
refused "a steps list that ci/steps.py refuses" "nope"
new_tree
printf '0\nhealth-view\n' > "$tree/release/steps"
refused "health-view without step 1" "health-view"
new_tree
printf 'See %s.\n' "$u_path" > "$tree/docs/note.md"
refused "a machine path in the tree" "FAIL machine-path: docs/note.md:1"
if printf '%s\n' "$out" | grep -qF "$u_path"; then fail "the refusal prints the matched path"; else pass "the refusal does not print the matched path"; fi
out=$(TMPDIR=$tmp bash "$script" "$tmp/no-such-tree" --orphan 2>&1)
[ $? -eq 2 ] && pass "a tree that is no folder exits 2" || fail "no folder: $out"

# A finding of the history check is the owner's decision, not a refusal.
git -C "$repo" checkout -q -b old "$base"
printf 'see %s\n' "$u_path" > "$repo/docs/old.md"
git -C "$repo" add -A
git -C "$repo" commit -q -m old
old=$(git -C "$repo" rev-parse --short HEAD)
git -C "$repo" rm -q docs/old.md
git -C "$repo" commit -q -m 'remove old'
new_tree
out=$(TMPDIR=$tmp bash "$script" "$tree" --onto old 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^FAIL machine-path: docs/old.md:1 ' && printf '%s\n' "$out" | grep -qF "first commit $old" && printf '%s\n' "$out" | grep -qF "the owner's decision (publish onto the present history, publish a history of one commit, or remove the findings first)"; then pass "a history finding is printed with the commit that holds it, as the owner's decision"; else fail "history finding: rc $rc: $out"; fi
if [ "$(git -C "$repo" rev-list --parents -n 1 "$(candidate)" | cut -d' ' -f2-)" = "$(git -C "$repo" rev-parse old)" ]; then pass "a history finding does not stop the candidate"; else fail "no candidate after a history finding"; fi
if printf '%s\n' "$out" | grep -qF "$u_path"; then fail "the history output prints the matched path"; else pass "the history output does not print the matched path"; fi

# Findings longer than a pipe's buffer are still findings: 300 dirty files give more than 64 KB of FAIL lines.
git -C "$repo" checkout -q -b big "$base"
long=$(printf 'n%.0s' $(seq 1 150))
mkdir -p "$repo/docs/many"
for i in $(seq 1 300); do printf 'see %s and ghp_%036d\n' "$u_path" "$i" > "$repo/docs/many/$long-$i.md"; done
git -C "$repo" add -A
git -C "$repo" commit -q -m many
git -C "$repo" rm -q -r docs/many
git -C "$repo" commit -q -m 'remove many'
new_tree
out=$(TMPDIR=$tmp bash "$script" "$tree" --onto big 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && [ "${#out}" -gt 65536 ] && printf '%s\n' "$out" | grep -qF "the owner's decision" && ! printf '%s\n' "$out" | grep -qF 'did not run to the end'; then pass "more than 64 KB of history findings are printed as the owner's decision"; else fail "a long history finding: rc $rc, ${#out} bytes: $(printf '%s\n' "$out" | tail -n 3)"; fi

# A history check that cannot run to the end is not a clean history: it is printed and the script exits 1 without the push command.
shim=$tmp/shim
mkdir -p "$shim"
printf '#!/bin/sh\nfor a in "$@"; do\n  [ "$a" = log ] && exit 128\ndone\nexec %s "$@"\n' "$(command -v git)" > "$shim/git"
chmod +x "$shim/git"
new_tree
out=$(PATH="$shim:$PATH" TMPDIR=$tmp bash "$script" "$tree" --orphan 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'did not run to the end' && ! printf '%s\n' "$out" | grep -qF 'history: ok' && ! printf '%s\n' "$out" | grep -qF 'git push'; then pass "a history check that fails to run exits 1, says so, and prints no clean result and no push command"; else fail "history check that cannot run: rc $rc: $out"; fi

# A tree whose steps list holds only step 0 gets a note.
new_tree
printf '0\n' > "$tree/release/steps"
out=$(TMPDIR=$tmp bash "$script" "$tree" --orphan 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qF 'lists only step 0'; then pass "a steps list of only 0 gets a note, and the candidate is built"; else fail "only-0 note: rc $rc: $out"; fi
new_tree
out=$(TMPDIR=$tmp bash "$script" "$tree" --orphan 2>&1)
if printf '%s\n' "$out" | grep -qF 'lists only step 0'; then fail "the release's list gets the only-0 note"; else pass "the release's list gets no only-0 note"; fi
if printf '%s\n' "$out" | grep -qF -- '--force-with-lease origin refs/release/candidate:refs/heads/main'; then pass "--orphan: the printed push command is a forced push with a lease"; else fail "--orphan push command: $out"; fi

# Usage.
new_tree
for args in "" "--orphan" "$tree --orphan --onto main" "$tree --onto" "$tree --bogus"; do
  # shellcheck disable=SC2086
  TMPDIR=$tmp bash "$script" $args > /dev/null 2>&1
  [ $? -eq 2 ] && pass "usage '${args#"$tree"}' exits 2" || fail "usage '$args' does not exit 2"
done
out=$(TMPDIR=$tmp bash "$script" "$tree" --onto no-such-rev 2>&1)
rc=$?
if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -qF 'no-such-rev'; then pass "a revision that does not exist is refused, by name"; else fail "no such rev: rc $rc: $out"; fi
if [ "$remote_before" = "$(git --git-dir="$bare" for-each-ref)" ]; then pass "after every run the remote's refs are the same"; else fail "the remote changed"; fi

# An update-ref that fails (here a lock that another git holds) is a refusal, and the candidate does not move. Last, so the lock stays.
if [ -d "$repo/.git/refs/release" ]; then
  new_tree
  before=$(candidate)
  : > "$repo/.git/refs/release/candidate.lock"
  out=$(TMPDIR=$tmp bash "$script" "$tree" --orphan 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'update-ref failed' && [ "$(candidate)" = "$before" ] && ! printf '%s\n' "$out" | grep -qF 'git push'; then pass "an update-ref that fails is a refusal, with no push command"; else fail "update-ref fails: rc $rc: $out"; fi
else
  pass "(the refs are not files in this git, so the update-ref lock case does not apply)"
fi

[ "$fails" -eq 0 ]
