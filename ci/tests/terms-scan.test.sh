#!/usr/bin/env bash
# Tier 1, hermetic: ci/terms-scan.py on temporary folders (no instance, no network, no change to any repository of ours). The terms
# here are invented (Zebra Quartz, plinth-oo, a pattern-like one); this file and the script hold no real term. Pins:
#   - a run writes a Markdown hit list to --out, one row for each line and term that match, as
#     "| <root as given> | <path under the root> | <line> | <term> | <context> |", in the order of the roots (within a folder, its own files
#     sorted, then its subfolders sorted), the line numbers and the term numbers; the match is a case-insensitive fixed string (a term with a dot or a bracket is not a pattern);
#   - a term inside a long line gives a context of at most 160 characters that still holds the term; a bar in the context is escaped;
#   - a file with a NUL byte near its start is binary and is neither scanned nor counted, and a symlink is not followed;
#   - the terms file skips blank lines and lines that start with #, and its term numbers count the terms that are left;
#   - stdout holds exactly the counts (one line for each term number, the total, the files scanned) and no term, no context line and no
#     file name; a run with no hit writes a list that says so and exits 0;
#   - a run is refused with exit 2 and a FAIL line, and writes no list, when --out is inside a scanned folder, when --out is inside a git
#     repository (also in a folder that does not exist yet), when the terms file is missing or holds no term, when a folder is missing,
#     and on a wrong call (no folder, no --out, no --terms, an unknown option); no FAIL line holds a term;
#   - no run changes a scanned folder.
# Needs bash, python3 and git.
set -u
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-termsscan.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

script=$root/ci/terms-scan.py
if [ ! -f "$script" ]; then
  fail "ci/terms-scan.py does not exist"
  exit 1
fi

# The terms are invented. t1 and t2 are the first two terms of the file; t3 has characters that a pattern would read.
t1="Zebra Quartz"
t2="plinth-oo"
t3="dot.dot[x"
terms=$tmp/terms.txt
printf '# invented terms for the test\n\n%s\n   \n%s\n# another comment\n%s\n' "$t1" "$t2" "$t3" > "$terms"

# The scanned folders: a holds the hits, b one hit and a file with no hit; the out folder is outside both.
a=$tmp/a
b=$tmp/b
outdir=$tmp/out
mkdir -p "$a/docs" "$a/sub/deeper" "$b" "$outdir" "$tmp/elsewhere"
printf 'one\ntwo\nThe zebra QUARTZ stands.\nfour\n' > "$a/docs/a.md"
printf 'nothing here\nat all\n' > "$a/b.txt"
long=$(python3 -c 'print("x" * 150 + " Plinth-OO " + "y" * 150)')
printf 'short line with a plinth-oo and a bar | here\n%s\n' "$long" > "$a/sub/c.md"
printf 'a line with both Zebra Quartz and plinth-oo\ndotXdot[x is no hit, dot.dot[x is\n' > "$a/sub/deeper/d.md"
printf 'binary Zebra Quartz\000 tail\n' > "$a/bin.dat"
printf 'Zebra Quartz outside\n' > "$tmp/elsewhere/target.txt"
ln -s "$tmp/elsewhere/target.txt" "$a/link.txt"
printf 'a zebra quartz in the second folder\n' > "$b/e.md"
printf 'clean\n' > "$b/f.md"

out=$outdir/hits.md
run() {
  stdout=$(python3 -I "$script" "$@" 2> "$tmp/stderr")
  rc=$?
  stderr=$(cat "$tmp/stderr")
}
before=$(cd "$tmp" && find a b -type f -o -type l | sort | tr '\n' ' ')

# 1. The run.
run --terms "$terms" --out "$out" "$a" "$b"
want=$(printf 'term 1: 3\nterm 2: 3\nterm 3: 1\ntotal: 7\nfiles scanned: 6')
if [ "$rc" -eq 0 ] && [ "$stdout" = "$want" ] && [ -z "$stderr" ]; then pass "stdout holds exactly the counts"; else fail "stdout: rc $rc: $stdout / $stderr"; fi
leak=0
for s in "Zebra" "zebra" "plinth" "dot.dot" "stands" "second folder" "a.md" "e.md" "$a" "$b"; do
  case $stdout$stderr in *"$s"*) leak=1 ;; esac
done
if [ "$leak" -eq 0 ]; then pass "stdout names no term, no context line and no file"; else fail "stdout leaks: $stdout"; fi
if [ -f "$out" ]; then pass "the list is written to --out"; else fail "no list at --out"; fi

row() { grep -cxF -- "$1" "$out"; }
if [ "$(row "| $a | docs/a.md | 3 | $t1 | The zebra QUARTZ stands. |")" -eq 1 ]; then pass "a case-insensitive hit is a row with its path, line, term and context"; else fail "row of docs/a.md: $(cat "$out")"; fi
if [ "$(row "| $a | sub/c.md | 1 | $t2 | short line with a plinth-oo and a bar \\| here |")" -eq 1 ]; then pass "a bar in the context is escaped"; else fail "row of sub/c.md line 1"; fi
if [ "$(row "| $a | sub/deeper/d.md | 1 | $t1 | a line with both Zebra Quartz and plinth-oo |")" -eq 1 ] \
  && [ "$(row "| $a | sub/deeper/d.md | 1 | $t2 | a line with both Zebra Quartz and plinth-oo |")" -eq 1 ]; then pass "a line with two terms is two rows"; else fail "rows of sub/deeper/d.md line 1"; fi
if [ "$(row "| $a | sub/deeper/d.md | 2 | $t3 | dotXdot[x is no hit, dot.dot[x is |")" -eq 1 ] && [ "$(grep -c 'dotXdot' "$out")" -eq 1 ]; then pass "a term is a fixed string, not a pattern (the one hit is the literal)"; else fail "row of the third term"; fi
if [ "$(row "| $b | e.md | 1 | $t1 | a zebra quartz in the second folder |")" -eq 1 ]; then pass "the second folder's hit names its own folder"; else fail "row of e.md"; fi
if [ "$(grep -c '^| ' "$out")" -eq 9 ]; then pass "a header row, the divider and seven hit rows, nothing else"; else fail "the list holds $(grep -c '^| ' "$out") table lines: $(cat "$out")"; fi
longrow=$(grep -F "| sub/c.md | 2 |" "$out")
ctx=${longrow##*"| $t2 | "}
ctx=${ctx% |}
if [ -n "$longrow" ] && [ "${#ctx}" -le 160 ] && [ "${#ctx}" -ge 100 ]; then pass "a long line is trimmed to a context of at most 160 characters"; else fail "the long context is ${#ctx} characters: $longrow"; fi
case $ctx in *[Pp]linth-[Oo][Oo]*) pass "the trimmed context still holds the term" ;; *) fail "the trimmed context lost the term: $ctx" ;; esac
if grep -q 'bin.dat' "$out"; then fail "the binary file is in the list"; else pass "a binary file is not scanned"; fi
if grep -q 'link.txt' "$out"; then fail "the symlink was followed"; else pass "a symlink is not followed"; fi
order=$(grep '^| ' "$out" | grep -v '^| Root\|^| ---' | cut -d'|' -f3-4 | tr -d ' ' | tr '\n' ';')
if [ "$order" = "docs/a.md|3;sub/c.md|1;sub/c.md|2;sub/deeper/d.md|1;sub/deeper/d.md|1;sub/deeper/d.md|2;e.md|1;" ]; then pass "rows follow the roots, sorted paths and line numbers"; else fail "row order: $order"; fi
after=$(cd "$tmp" && find a b -type f -o -type l | sort | tr '\n' ' ')
if [ "$before" = "$after" ]; then pass "no run adds or removes a file in a scanned folder"; else fail "the scanned folders changed: $after"; fi

# 2. A run with no hit.
mkdir -p "$tmp/clean"
printf 'clean one\nclean two\n' > "$tmp/clean/x.md"
run --terms "$terms" --out "$outdir/none.md" "$tmp/clean"
want=$(printf 'term 1: 0\nterm 2: 0\nterm 3: 0\ntotal: 0\nfiles scanned: 1')
if [ "$rc" -eq 0 ] && [ "$stdout" = "$want" ] && grep -qi 'no hit' "$outdir/none.md" && ! grep -q '^| ' "$outdir/none.md"; then pass "a run with no hit exits 0 and writes a list that says so"; else fail "no-hit run: rc $rc: $stdout: $(cat "$outdir/none.md")"; fi

# 3. Refusals.
refused() { # refused <name> <args...>: exit 2, a FAIL line, no term in the output.
  name=$1
  shift
  run "$@"
  leak=0
  for s in "$t1" "$t2" "$t3"; do
    case $stdout$stderr in *"$s"*) leak=1 ;; esac
  done
  if [ "$rc" -eq 2 ] && printf '%s\n' "$stdout$stderr" | grep -q '^FAIL' && [ "$leak" -eq 0 ]; then pass "$name"; else fail "$name: rc $rc, leak $leak: $stdout / $stderr"; fi
}

refused "--out inside a scanned folder is refused" --terms "$terms" --out "$a/docs/hits.md" "$a"
if [ ! -e "$a/docs/hits.md" ]; then pass "and nothing is written there"; else fail "the list was written inside a scanned folder"; fi
refused "--out in a deeper scanned folder that does not exist yet is refused" --terms "$terms" --out "$a/new/deep/hits.md" "$a"
refused "--out equal to a scanned folder's own subfolder, given as a relative path, is refused" --terms "$terms" --out "$tmp/a/../a/hits.md" "$a"

repo=$tmp/repo
mkdir -p "$repo/inner"
git -C "$repo" init -q
refused "--out inside a git repository is refused" --terms "$terms" --out "$repo/hits.md" "$a"
refused "--out in a subfolder of a git repository is refused" --terms "$terms" --out "$repo/inner/hits.md" "$a"
refused "--out in a folder that does not exist yet inside a git repository is refused" --terms "$terms" --out "$repo/new/deeper/hits.md" "$a"
if [ ! -e "$repo/hits.md" ] && [ ! -e "$repo/inner/hits.md" ] && [ ! -e "$repo/new" ]; then pass "and nothing is written in the repository"; else fail "the list was written in a repository"; fi
if [ -z "$(git -C "$repo" status --short)" ]; then pass "and the repository is untouched"; else fail "the repository changed"; fi

refused "a missing terms file is refused" --terms "$tmp/no-such-terms.txt" --out "$outdir/x.md" "$a"
printf '# only a comment\n\n   \n' > "$tmp/no-terms.txt"
refused "a terms file with no term is refused" --terms "$tmp/no-terms.txt" --out "$outdir/x.md" "$a"
refused "a missing folder is refused" --terms "$terms" --out "$outdir/x.md" "$tmp/no-such-folder"
refused "a file in place of a folder is refused" --terms "$terms" --out "$outdir/x.md" "$a/b.txt"
refused "no folder is refused" --terms "$terms" --out "$outdir/x.md"
refused "no --out is refused" --terms "$terms" "$a"
refused "no --terms is refused" --out "$outdir/x.md" "$a"
refused "an unknown option is refused" --terms "$terms" --out "$outdir/x.md" --surprise "$a"
if [ ! -e "$outdir/x.md" ]; then pass "no refusal writes a list"; else fail "a refusal wrote a list"; fi

[ "$fails" -eq 0 ]
