#!/usr/bin/env bash
# Tier 1, hermetic: ci/public-check.sh on fixture trees and on a scratch repository (no instance, no network, no change to any repository
# of ours). Every dirty string is built at run time from pieces, so this file holds none of them. Pins:
#   - a clean tree prints one PASS line for each of the six categories (machine-path, private-key, token, reference-stub,
#     reference-header, reference-path) and exits 0;
#   - one dirty file per category fails with exactly one "FAIL <category>: <file>:<line>" line, exit 1, and no output holds the matched
#     text: the three machine-path forms (/Users/<name>, /home/<name>, the scratch folders of macOS), a private key header (PEM, and an
#     armored PGP key), a token (ghp_, github_pat_, AKIA...), the stub line, the reference notice line and an irislib/ or irissys/ path;
#   - what is no hit: /home/runner/, a folder named home inside a path, a tilde path, a line that only quotes the words of the stub or the
#     notice, and a binary file;
#   - a listed fixture literal passes in its folder (ci/tests/, and the workbook's test under python/tests/) and fails anywhere else;
#   - history mode finds a blob that only an older commit holds and names its path and the first commit, finds a path that only an older
#     commit holds, prints a blob that two revisions reach once, ignores a revision it was not given, and a clean history passes;
#   - a commit message with a machine path or a token is named by commit and line;
#   - a history whose objects git cannot list (cat-file fails) exits 2 and prints no PASS line;
#   - a usage error exits 2, and no run changes the scratch repository's refs or HEAD.
# Git runs with no system or global configuration, as on a fresh runner, so the first branch's name is not assumed.
set -u
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-pubcheck.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

script=$root/ci/public-check.sh
if [ ! -f "$script" ]; then
  fail "ci/public-check.sh does not exist"
  exit 1
fi

# The dirty strings, from pieces.
u_path="/Us""ers/alice/work/x"
h_path="/ho""me/alice/x"
s_path="/priv""ate/tmp/x"
v_path="/priv""ate/var/x"
f_path="/var/""folders/zz/x"
key_line="-----BEGIN RSA PRIVATE"" KEY-----"
pgp_line="-----BEGIN PGP PRIVATE"" KEY BLOCK-----"
ghp="ghp_$(printf '%036d' 7)"
pat="github_""pat_$(printf '%030d' 7)"
aws="AKI""A0123456789ABCDEF"
asia="ASI""A0123456789ABCDEF"
ant="sk-""ant-api03-$(printf '%030d' 7)"
slack="xo""xb-1234567890-abcdefghij"
stub="// DEPLOYED WITH""OUT SOURCE (note added by the export): the bodies are empty"
notice="Confidential property of Inter""Systems Corporation. */"
categories="machine-path private-key token reference-stub reference-header reference-path"

n=0
# fixture <files...>: a tree of the files given as "path<TAB>line" pairs is made by the caller; this gives a fresh folder and sets dir.
fresh() {
  n=$((n + 1))
  dir=$tmp/tree-$n
  mkdir -p "$dir/docs" "$dir/ci/tests"
  printf 'A clean line.\nAnother clean line.\n' > "$dir/docs/clean.md"
}

# expect_fail <name> <category> <file:line>: the tree in dir fails with exactly that one FAIL line, naming no secret.
expect_fail() {
  out=$(bash "$script" tree "$dir" 2>&1)
  rc=$?
  want="FAIL $2: $3"
  nfail=$(printf '%s\n' "$out" | grep -c '^FAIL')
  leaked=0
  for s in "$u_path" "$h_path" "$s_path" "$v_path" "$f_path" "$key_line" "$pgp_line" "$ghp" "$pat" "$aws" "$asia" "$ant" "$slack" "$stub" "$notice"; do
    case $out in *"$s"*) leaked=1 ;; esac
  done
  if [ "$rc" -eq 1 ] && [ "$nfail" -eq 1 ] && printf '%s\n' "$out" | grep -qxF "$want" && [ "$leaked" -eq 0 ]; then pass "$1: $want"; else fail "$1: rc $rc, leaked $leaked, wanted exactly '$want': $out"; fi
}
expect_clean() {
  out=$(bash "$script" tree "$dir" 2>&1)
  rc=$?
  if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | grep -c '^PASS')" -eq 6 ] && ! printf '%s\n' "$out" | grep -q '^FAIL'; then pass "$1"; else fail "$1: rc $rc: $out"; fi
}

fresh
out=$(bash "$script" tree "$dir" 2>&1)
rc=$?
ok=1
for c in $categories; do printf '%s\n' "$out" | grep -qxF "PASS $c" || ok=0; done
if [ "$rc" -eq 0 ] && [ "$ok" -eq 1 ] && [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" -eq 6 ]; then pass "a clean tree: one PASS line for each of the six categories"; else fail "a clean tree: rc $rc: $out"; fi

fresh; printf 'one\ntwo %s here\n' "$u_path" > "$dir/docs/a.md"
expect_fail "a /Users path" machine-path docs/a.md:2
fresh; printf 'one\n\nsee `%s`\n' "$h_path" > "$dir/docs/a.md"
expect_fail "a /home path" machine-path docs/a.md:3
fresh; printf 'cd %s\n' "$s_path" > "$dir/docs/a.sh"
expect_fail "a scratch path of macOS (tmp)" machine-path docs/a.sh:1
fresh; printf 'cd "%s"\n' "$v_path" > "$dir/docs/a.sh"
expect_fail "a scratch path of macOS (var)" machine-path docs/a.sh:1
fresh; printf 'x=%s\n' "$f_path" > "$dir/docs/a.sh"
expect_fail "a folders path of macOS" machine-path docs/a.sh:1
fresh; printf 'a\nb\nc\n%s\n' "$key_line" > "$dir/docs/key.pem"
expect_fail "a private key header" private-key docs/key.pem:4
fresh; printf 'a\n%s\n' "$pgp_line" > "$dir/docs/key.asc"
expect_fail "an armored PGP private key header" private-key docs/key.asc:2
fresh; printf 'token=%s\n' "$ghp" > "$dir/docs/a.env"
expect_fail "a ghp_ token" token docs/a.env:1
fresh; printf 'token=%s\n' "$pat" > "$dir/docs/a.env"
expect_fail "a github_pat_ token" token docs/a.env:1
fresh; printf 'id=%s\n' "$aws" > "$dir/docs/a.env"
expect_fail "an AKIA key id" token docs/a.env:1
fresh; printf 'id=%s\n' "$asia" > "$dir/docs/a.env"
expect_fail "an ASIA key id" token docs/a.env:1
fresh; printf 'key=%s\n' "$ant" > "$dir/docs/a.env"
expect_fail "an Anthropic API key form" token docs/a.env:1
fresh; printf 'token=%s\n' "$slack" > "$dir/docs/a.env"
expect_fail "a Slack token" token docs/a.env:1
fresh; printf 'x\n%s\nclass A {}\n' "$stub" > "$dir/docs/A.cls"
expect_fail "the stub line of an exported class" reference-stub docs/A.cls:2
fresh; printf '/* A header line.\n   Another header line.\n   %s\n' "$notice" > "$dir/docs/B.cls"
expect_fail "the notice line of a reference file" reference-header docs/B.cls:3
fresh; mkdir -p "$dir/irislib" && printf 'x\n' > "$dir/irislib/x.cls"
expect_fail "a file under irislib/" reference-path irislib
fresh; mkdir -p "$dir/deep/irissys" && printf 'x\n' > "$dir/deep/irissys/y.cls"
expect_fail "a folder named irissys, deep in the tree" reference-path deep/irissys

# Not a hit.
fresh; printf 'runner at /home/runner/work and %s\n' '~/git/x and <tmp>/y' > "$dir/docs/a.md"
expect_clean "/home/runner/, a tilde path and a <tmp> path"
fresh; printf 'x=$work/demo/home/sub/inner.txt\n' > "$dir/docs/a.sh"
expect_clean "a folder named home inside a path"
fresh; printf 'The export starts a stub with the line "DEPLOYED WITHOUT SOURCE", and the file says confidential property.\n' > "$dir/docs/a.md"
expect_clean "words that only quote the stub or the notice"
fresh; printf 'PNG\0%s\n' "$u_path" > "$dir/docs/a.png"
expect_clean "a binary file"

# The listed fixture literal.
fresh; printf 'mutant "See %s/x."\n' "/Us""ers/someone" > "$dir/ci/tests/m.test.sh"
expect_clean "the listed fixture literal in ci/tests/"
fresh; printf 'See %s/x.\n' "/Us""ers/someone" > "$dir/docs/a.md"
expect_fail "the listed fixture literal outside ci/tests/" machine-path docs/a.md:1
fresh; printf 'See %s/x.\n' "/Us""ers/someone-else" > "$dir/ci/tests/m.test.sh"
expect_fail "another name in ci/tests/" machine-path ci/tests/m.test.sh:1

fresh; mkdir -p "$dir/python/tests"; printf 'for path in ("%s/x", "%s/x"):\n' "/Us""ers" "/ho""me" > "$dir/python/tests/test_tableau_workbook.py"
expect_clean "the two made-up paths of the workbook's test"
fresh; mkdir -p "$dir/python/tests"; printf 'for path in ("%s/x"):\n' "/Us""ers" > "$dir/python/tests/test_other.py"
expect_fail "the workbook test's made-up path in another test file" machine-path python/tests/test_other.py:1

# Several hits: one FAIL line each, a category that has none still passes.
fresh; printf '%s\n%s\n' "$u_path" "$h_path" > "$dir/docs/a.md"; printf '%s\n' "$ghp" > "$dir/docs/b.md"
out=$(bash "$script" tree "$dir" 2>&1)
if [ "$(printf '%s\n' "$out" | grep -c '^FAIL')" -eq 3 ] && printf '%s\n' "$out" | grep -qxF 'PASS private-key' && ! printf '%s\n' "$out" | grep -qxF 'PASS machine-path'; then pass "three hits print three FAIL lines, and the categories without a hit print PASS"; else fail "three hits: $out"; fi

# History mode, on a scratch repository.
repo=$tmp/repo
git init -q "$repo"
git -C "$repo" config user.email t@example.com
git -C "$repo" config user.name t
git -C "$repo" config commit.gpgsign false
printf 'clean\n' > "$repo/a.md"
git -C "$repo" add -A && git -C "$repo" commit -q -m one
first_clean=$(git -C "$repo" rev-parse HEAD)
mkdir -p "$repo/docs" "$repo/irislib"
printf 'x\nsee %s\n' "$u_path" > "$repo/docs/old.md"
printf 'x\n' > "$repo/irislib/y.cls"
git -C "$repo" add -A && git -C "$repo" commit -q -m two
second=$(git -C "$repo" rev-parse --short HEAD)
second_full=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" rm -q docs/old.md irislib/y.cls
printf 'still clean\n' > "$repo/b.md"
git -C "$repo" add -A && git -C "$repo" commit -q -m three
# The refs, where HEAD points and the commit it names, whatever the first branch is called.
snapshot() { git -C "$repo" for-each-ref | grep -v 'refs/heads/side$'; git -C "$repo" symbolic-ref HEAD; git -C "$repo" rev-parse HEAD; }
refs_before=$(snapshot)

out=$(bash "$script" history "$repo" HEAD 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL machine-path: docs/old.md:2 ' | grep -qF "first commit $second" && printf '%s\n' "$out" | grep '^FAIL reference-path: irislib ' | grep -qF "first commit $second" && [ "$(printf '%s\n' "$out" | grep -c '^FAIL')" -eq 2 ]; then
  pass "history: a blob and a path that only an older commit holds are named with the first commit"
else
  fail "history, an older commit: rc $rc: $out"
fi
case $out in *"$u_path"*) fail "history: the output holds the matched path" ;; *) pass "history: the output holds no matched text" ;; esac
out=$(bash "$script" history "$repo" "$first_clean" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | grep -c '^PASS')" -eq 6 ]; then pass "history: a revision before the dirty commit is clean, the later commits are not scanned"; else fail "history, a clean revision: rc $rc: $out"; fi
# side is the commit that holds the dirty blob, so both revisions reach it.
git -C "$repo" branch -q side "$second_full"
out=$(bash "$script" history "$repo" side HEAD 2>&1)
if [ "$(printf '%s\n' "$out" | grep -c '^FAIL machine-path')" -eq 1 ]; then pass "history: a blob that two revisions reach is one FAIL line"; else fail "history, two revisions: $out"; fi
if [ "$refs_before" = "$(snapshot)" ]; then pass "history: the repository's refs and HEAD are unchanged"; else fail "history: the refs or HEAD changed: [$refs_before] [$(snapshot)]"; fi
if bash "$script" history "$repo" no-such-rev >/dev/null 2>&1; then fail "history: a revision that does not exist is accepted"; else pass "history: a revision that does not exist is refused"; fi
bash "$script" history "$tmp/not-a-repo" HEAD >/dev/null 2>&1
rc=$?
[ "$rc" -eq 2 ] && pass "history: a folder that is no repository exits 2" || fail "history, no repository: rc $rc"
# A history whose objects cannot be listed is not a clean history: a git that fails cat-file makes the run exit 2 with no PASS line.
shim=$tmp/shim
mkdir -p "$shim"
printf '#!/bin/sh\nfor a in "$@"; do\n  [ "$a" = cat-file ] && exit 128\ndone\nexec %s "$@"\n' "$(command -v git)" > "$shim/git"
chmod +x "$shim/git"
out=$(PATH="$shim:$PATH" bash "$script" history "$repo" HEAD 2>&1)
rc=$?
if [ "$rc" -eq 2 ] && ! printf '%s\n' "$out" | grep -q '^PASS' && printf '%s\n' "$out" | grep -qF 'cat-file failed'; then pass "history: a cat-file that fails exits 2 with no PASS line"; else fail "history, cat-file fails: rc $rc: $out"; fi

# A commit message is scanned too: the commit is named by its short sha and the line of the message, and nothing that matched is printed.
repo2=$tmp/repo2
git init -q "$repo2"
git -C "$repo2" config user.email t@example.com
git -C "$repo2" config user.name t
git -C "$repo2" config commit.gpgsign false
printf 'clean\n' > "$repo2/a.md"
git -C "$repo2" add -A && git -C "$repo2" commit -q -m one
printf 'more\n' >> "$repo2/a.md"
git -C "$repo2" add -A && git -C "$repo2" commit -q -m "two" -m "worked in $u_path and used $ghp"
msg=$(git -C "$repo2" rev-parse --short HEAD)
out=$(bash "$script" history "$repo2" HEAD 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qxF "FAIL machine-path: commit $msg message:3" && printf '%s\n' "$out" | grep -qxF "FAIL token: commit $msg message:3" && [ "$(printf '%s\n' "$out" | grep -c '^FAIL')" -eq 2 ]; then pass "history: a machine path and a token in a commit message are named by commit and line"; else fail "history, a commit message: rc $rc: $out"; fi
case $out in *"$u_path"* | *"$ghp"*) fail "history: the message output holds the matched text" ;; *) pass "history: the message output holds no matched text" ;; esac

# Usage.
for args in "" "tree" "history $repo" "other x" "tree a b"; do
  # shellcheck disable=SC2086
  bash "$script" $args >/dev/null 2>&1
  rc=$?
  [ "$rc" -eq 2 ] && pass "usage '$args' exits 2" || fail "usage '$args': rc $rc"
done
bash "$script" tree "$tmp/no-such-folder" >/dev/null 2>&1
rc=$?
[ "$rc" -eq 2 ] && pass "a folder that does not exist exits 2" || fail "no folder: rc $rc"

# The script and this test hold none of the dirty strings, so a tree that carries them passes its own check.
fresh; cp "$script" "$root/ci/tests/public-check.test.sh" "$dir/ci/"
expect_clean "the script and its test pass their own check"

[ "$fails" -eq 0 ]
