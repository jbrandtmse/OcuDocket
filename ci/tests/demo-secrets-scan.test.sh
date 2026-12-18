#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.9, U-46): demo/secrets-scan.py on scratch files and a scratch git repository. No Docker, no network. Pins:
#   - a secret as it is, percent-encoded (capital and small hex, + for a space, every character) and inside a binary file is found in a file
#     and in a folder, recursively: `FAIL secrets <path> <NAME>`, then failed=<n>, exit 1; a clean search prints
#     `PASS secrets <files> files <n> secrets`, failed=0, exit 0;
#   - the secrets are the values of the names that hold PASSWORD, COOKIE or SECRET, at least 8 characters long: a short value, and a
#     value of another name, are ignored; quotes, `export`, comments and blank lines in the env text are read as an env file is;
#   - the env text comes from --env-file (repeatable) or from standard input with --env-stdin, or both; the env file itself is not
#     searched; no secret is on a command line in these cases that pass it on stdin;
#   - --tracked searches every file `git ls-files` lists in the repository above demo/ and no untracked file;
#   - a value is printed nowhere (standard output and standard error of every case), only the file and the name;
#   - usage: no secret, a short secret only, an unknown flag, a missing env file or path, nothing to search, --env-file with no file;
#   - the script is ASCII, starts with a python3 shebang and imports only the standard library.
# Needs bash, python3 (3.9 or later) and git. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

for need in python3 git; do
  if ! command -v "$need" >/dev/null 2>&1; then
    echo "SKIP $need is missing"
    exit 0
  fi
done

tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-secrets-scan.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
scan=$root/demo/secrets-scan.py
all=$tmp/all.out
: > "$all"

# The secrets of the cases: a plain one, one with characters that percent-encoding changes, and one with a space.
PLAIN=Kq7Zm2Xc9Vb4Nd8Rt3Lw6Hs
SPECIAL='p@ss/w+rd=Zx9Qv'
SPACED='two words 12345'
OTHER=Yt5Uw1Ei8Op3Ak6Sd
SHORT=Ab1Cd2E

env_text() {
  printf '%s\n' '# the demo env'
  printf '%s\n' ''
  printf 'DEMO_SITE=demo.example.test\n'
  printf 'DEMO_GATE_PASSWORD=%s\n' "$PLAIN"
  printf 'export DEMO_GATE_COOKIE="%s"\n' "$OTHER"
  printf "SUPERSET_SECRET_KEY='%s'\n" "$SPECIAL"
  printf 'OCUDOCKET_PASSWORD=%s\n' "$SHORT"
  printf 'DEMO_NOTE=%s\n' "Nothing-secret-here-123"
}

# run <args...>: runs the scan with standard input from $tmp/stdin (empty when absent); sets rc and out; keeps every output.
run() {
  out=$(python3 -I "$scan" "$@" 2>"$tmp/err" < "${STDIN:-/dev/null}")
  rc=$?
  { printf '%s\n' "$out"; cat "$tmp/err"; } >> "$all"
}

env_text > "$tmp/demo.env"
chmod 600 "$tmp/demo.env"
mkdir -p "$tmp/logs/deep"

# --- a clean search ---

printf 'nothing here\n' > "$tmp/clean.txt"
run --env-file "$tmp/demo.env" "$tmp/clean.txt"
if [ "$rc" -eq 0 ] && [ "$out" = "$(printf 'PASS secrets 1 files 3 secrets\nfailed=0')" ]; then pass "a clean file: PASS secrets 1 files 3 secrets, failed=0, exit 0 (the short value and the other names are not secrets)"; else fail "clean: rc $rc: $out"; fi

# --- found as it is, percent-encoded, in a folder ---

printf 'the password was %s here\n' "$PLAIN" > "$tmp/logs/a.log"
run --env-file "$tmp/demo.env" "$tmp/logs/a.log"
if [ "$rc" -eq 1 ] && [ "$out" = "$(printf 'FAIL secrets %s/logs/a.log DEMO_GATE_PASSWORD\nfailed=1' "$tmp")" ]; then pass "a secret as it is: FAIL secrets <path> <NAME>, failed=1, exit 1"; else fail "as is: rc $rc: $out"; fi
printf 'x\n' > "$tmp/logs/a.log"
printf 'q=p%%40ss%%2Fw%%2Brd%%3DZx9Qv&z\n' > "$tmp/logs/deep/b.log"
run --env-file "$tmp/demo.env" "$tmp/logs"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL secrets $tmp/logs/deep/b.log SUPERSET_SECRET_KEY" && printf '%s\n' "$out" | grep -qx 'failed=1'; then pass "a percent-encoded secret in a file of a nested folder is found"; else fail "percent-encoded: rc $rc: $out"; fi
printf 'q=p%%40ss%%2fw%%2brd%%3dZx9Qv\n' > "$tmp/logs/deep/b.log"
run --env-file "$tmp/demo.env" "$tmp/logs"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'SUPERSET_SECRET_KEY'; then pass "a percent-encoded secret in small hex letters is found"; else fail "small hex: rc $rc: $out"; fi
printf 'q=p%%40ss/w%%2Brd%%3DZx9Qv\n' > "$tmp/logs/deep/b.log"
run --env-file "$tmp/demo.env" "$tmp/logs"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'SUPERSET_SECRET_KEY'; then pass "a percent-encoded secret with its slash kept is found"; else fail "slash kept: rc $rc: $out"; fi
printf 'q=two+words+12345\n' > "$tmp/logs/deep/b.log"
printf 'DEMO_GATE_PASSWORD=%s\n' "$SPACED" > "$tmp/spaced.env"
run --env-file "$tmp/spaced.env" "$tmp/logs"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'DEMO_GATE_PASSWORD'; then pass "a secret with a space is found as a +"; else fail "plus: rc $rc: $out"; fi
printf 'x\n' > "$tmp/logs/deep/b.log"
printf 'head\000\001%s\000tail\n' "$OTHER" > "$tmp/logs/blob.bin"
run --env-file "$tmp/demo.env" "$tmp/logs"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL secrets $tmp/logs/blob.bin DEMO_GATE_COOKIE"; then pass "a secret inside a binary file is found (an export line with double quotes names the cookie)"; else fail "binary: rc $rc: $out"; fi
printf 'x\n' > "$tmp/logs/blob.bin"
printf 'a %s b %s\n' "$PLAIN" "$OTHER" > "$tmp/logs/two.log"
run --env-file "$tmp/demo.env" "$tmp/logs"
if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | grep -c '^FAIL secrets')" = 2 ] && printf '%s\n' "$out" | grep -qx 'failed=2'; then pass "two secrets in one file give one line each, failed=2"; else fail "two: rc $rc: $out"; fi
printf 'x\n' > "$tmp/logs/two.log"
run --env-file "$tmp/demo.env" "$tmp/logs"
if [ "$rc" -eq 0 ] && [ "$out" = "$(printf 'PASS secrets 4 files 3 secrets\nfailed=0')" ]; then pass "a folder of four clean files: PASS secrets 4 files 3 secrets"; else fail "folder clean: rc $rc: $out"; fi

# --- the short value, the other names, the quotes ---

printf 'the short one %s and the site demo.example.test and Nothing-secret-here-123\n' "$SHORT" > "$tmp/short.txt"
run --env-file "$tmp/demo.env" "$tmp/short.txt"
if [ "$rc" -eq 0 ]; then pass "a value under 8 characters and the values of other names are not searched for"; else fail "short: rc $rc: $out"; fi
printf 'OCUDOCKET_PASSWORD=%s\nDEMO_SITE=demo.example.test\n' "$SHORT" > "$tmp/short.env"
run --env-file "$tmp/short.env" "$tmp/short.txt"
if [ "$rc" -eq 2 ] && [ -z "$out" ]; then pass "only a short secret is fewer than one secret: exit 2, nothing on standard output"; else fail "short only: rc $rc: $out"; fi
printf 'x\nDEMO_X_SECRET=12345678\n' > "$tmp/exact.env"
printf '12345678\n' > "$tmp/eight.txt"
run --env-file "$tmp/exact.env" "$tmp/eight.txt"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'DEMO_X_SECRET'; then pass "a value of exactly 8 characters is a secret, a name holding SECRET counts"; else fail "eight: rc $rc: $out"; fi
printf 'Demo_gate_Password=%s\n' "$PLAIN" > "$tmp/case.env"
printf '%s\n' "$PLAIN" > "$tmp/plain.txt"
run --env-file "$tmp/case.env" "$tmp/plain.txt"
if [ "$rc" -eq 1 ]; then pass "a name is matched by its letters in any case"; else fail "case: rc $rc: $out"; fi

# --- one name with two values, and a file that cannot be read ---

printf 'DEMO_GATE_PASSWORD=%s\n' "$OTHER" > "$tmp/dup-a.env"
printf 'DEMO_GATE_PASSWORD=%s\n' "$PLAIN" > "$tmp/dup-b.env"
printf 'leak %s here\n' "$OTHER" > "$tmp/dup.txt"
run --env-file "$tmp/dup-a.env" --env-file "$tmp/dup-b.env" "$tmp/dup.txt"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL secrets $tmp/dup.txt DEMO_GATE_PASSWORD"; then pass "one name with two values in two env files: the first value is searched too"; else fail "same name: rc $rc: $out"; fi
printf 'leak %s and %s here\n' "$OTHER" "$PLAIN" > "$tmp/dup2.txt"
run --env-file "$tmp/dup-a.env" --env-file "$tmp/dup-b.env" "$tmp/dup2.txt"
if [ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | grep -c "^FAIL secrets $tmp/dup2.txt DEMO_GATE_PASSWORD$")" = 1 ] && printf '%s\n' "$out" | grep -qx 'failed=1'; then pass "a file that holds both values of one name is one FAIL line for that name"; else fail "both values in one file: rc $rc: $out"; fi
mkdir -p "$tmp/real-dir" && printf 'x\n' > "$tmp/real-dir/f.txt" && ln -s "$tmp/real-dir" "$tmp/link-dir"
run --env-file "$tmp/demo.env" "$tmp/link-dir"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL secrets $tmp/link-dir unreadable"; then pass "a named path that is a link to a folder is a FAIL line (unreadable), never a PASS that skips it"; else fail "link to a folder: rc $rc: $out"; fi
if [ "$(id -u)" = 0 ]; then
  echo "SKIP an unreadable file (running as root)"
else
  printf 'x\n' > "$tmp/locked.txt"
  chmod 000 "$tmp/locked.txt"
  run --env-file "$tmp/demo.env" "$tmp/locked.txt"
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL secrets $tmp/locked.txt unreadable" && printf '%s\n' "$out" | grep -qx 'failed=1'; then pass "a file that cannot be read is a FAIL line (unreadable), never a PASS that counts it"; else fail "unreadable: rc $rc: $out"; fi
  chmod 600 "$tmp/locked.txt"
  mkdir -p "$tmp/sealed/inner" && printf 'x\n' > "$tmp/sealed/inner/f.txt" && printf 'x\n' > "$tmp/sealed/open.txt"
  chmod 000 "$tmp/sealed/inner"
  run --env-file "$tmp/demo.env" "$tmp/sealed"
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL secrets $tmp/sealed/inner unreadable" && printf '%s\n' "$out" | grep -qx 'failed=1'; then pass "a folder that cannot be listed is a FAIL line (unreadable), never a PASS that skips it"; else fail "unlistable folder: rc $rc: $out"; fi
  chmod 700 "$tmp/sealed/inner"
fi

# a file over 256 MiB is a FAIL line (too-large), read nowhere; a sparse file takes no room on disk (QA)
dd if=/dev/null of="$tmp/big.bin" bs=1048576 seek=257 2>/dev/null
mkdir "$tmp/bigdir" && mv "$tmp/big.bin" "$tmp/bigdir/big.bin"
run --env-file "$tmp/demo.env" "$tmp/bigdir"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL secrets $tmp/bigdir/big.bin too-large" && printf '%s\n' "$out" | grep -qx 'failed=1'; then pass "a file over 256 MiB is a FAIL line (too-large), never a PASS that counts it"; else fail "too-large: rc $rc: $out"; fi

# --- the env text on standard input, and both ---

STDIN=$tmp/demo.env run --env-stdin "$tmp/logs/a.log"
if [ "$rc" -eq 0 ] && [ "$out" = "$(printf 'PASS secrets 1 files 3 secrets\nfailed=0')" ]; then pass "--env-stdin reads the env text from standard input"; else fail "stdin: rc $rc: $out"; fi
printf '%s\n' "$PLAIN" > "$tmp/logs/a.log"
STDIN=$tmp/demo.env run --env-stdin "$tmp/logs/a.log"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'DEMO_GATE_PASSWORD'; then pass "--env-stdin: a secret from standard input is found"; else fail "stdin hit: rc $rc: $out"; fi
printf 'x\n' > "$tmp/logs/a.log"
printf 'DEMO_OTHER_PASSWORD=ZzZz1234AbCd\n' > "$tmp/second.env"
printf 'v=ZzZz1234AbCd\n' > "$tmp/logs/c.log"
STDIN=$tmp/demo.env run --env-stdin --env-file "$tmp/second.env" "$tmp/logs"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL secrets $tmp/logs/c.log DEMO_OTHER_PASSWORD" && printf '%s\n' "$out" | grep -q 'failed=1'; then pass "--env-stdin and --env-file together give both sets of secrets"; else fail "both: rc $rc: $out"; fi
printf 'x\n' > "$tmp/logs/c.log"
run --env-file "$tmp/demo.env" --env-file "$tmp/second.env" "$tmp/logs"
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qx 'PASS secrets 5 files 4 secrets'; then pass "--env-file is repeatable: 4 secrets from two files"; else fail "two env files: rc $rc: $out"; fi
cp "$tmp/demo.env" "$tmp/logs/own.env"
run --env-file "$tmp/logs/own.env" "$tmp/logs"
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qx 'PASS secrets 5 files 3 secrets'; then pass "the env file named with --env-file is not searched, though it sits in the folder"; else fail "own env: rc $rc: $out"; fi
cp "$tmp/demo.env" "$tmp/logs/other.env"
run --env-file "$tmp/demo.env" "$tmp/logs"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q "other.env"; then pass "another file that holds the env text is searched and found"; else fail "other env: rc $rc: $out"; fi
mv "$tmp/logs/other.env" "$tmp/other.env.keep"
mv "$tmp/logs/own.env" "$tmp/own.env.keep"

# --- a link to a folder is not followed ---

mkdir -p "$tmp/outside"
printf '%s\n' "$PLAIN" > "$tmp/outside/leak.txt"
ln -s "$tmp/outside" "$tmp/logs/link"
run --env-file "$tmp/demo.env" "$tmp/logs"
if [ "$rc" -eq 0 ]; then pass "a link to a folder is not followed"; else fail "link: rc $rc: $out"; fi
mv "$tmp/logs/link" "$tmp/link.keep"

# --- --tracked, on a scratch repository ---

repo=$tmp/repo
mkdir -p "$repo/demo" "$repo/docs"
cp "$scan" "$repo/demo/secrets-scan.py"
printf 'clean\n' > "$repo/docs/a.md"
printf 'token=%s\n' "$PLAIN" > "$repo/docs/leak.md"
printf 'token=%s\n' "$OTHER" > "$repo/docs/untracked.md"
(cd "$repo" && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null git init -q . && git add demo/secrets-scan.py docs/a.md docs/leak.md) >/dev/null 2>&1
out=$(python3 -I "$repo/demo/secrets-scan.py" --env-file "$tmp/demo.env" --tracked 2>"$tmp/err")
rc=$?
{ printf '%s\n' "$out"; cat "$tmp/err"; } >> "$all"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx "FAIL secrets $repo/docs/leak.md DEMO_GATE_PASSWORD" && ! printf '%s\n' "$out" | grep -q 'untracked.md' && printf '%s\n' "$out" | grep -qx 'failed=1'; then pass "--tracked searches the tracked files of the repository above demo/ and not an untracked file"; else fail "tracked: rc $rc: $out"; fi
(cd "$repo" && git rm -q --cached docs/leak.md) >/dev/null 2>&1
out=$(python3 -I "$repo/demo/secrets-scan.py" --env-file "$tmp/demo.env" --tracked 2>"$tmp/err")
rc=$?
{ printf '%s\n' "$out"; cat "$tmp/err"; } >> "$all"
if [ "$rc" -eq 0 ] && [ "$out" = "$(printf 'PASS secrets 2 files 3 secrets\nfailed=0')" ]; then pass "--tracked after the leaking file is no longer tracked: PASS secrets 2 files"; else fail "tracked clean: rc $rc: $out"; fi
out=$(python3 -I "$repo/demo/secrets-scan.py" --env-file "$tmp/demo.env" --tracked "$repo/docs/untracked.md" 2>"$tmp/err")
rc=$?
{ printf '%s\n' "$out"; cat "$tmp/err"; } >> "$all"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'untracked.md DEMO_GATE_COOKIE'; then pass "--tracked adds to the paths given"; else fail "tracked and path: rc $rc: $out"; fi
mkdir -p "$tmp/notrepo/demo"
cp "$scan" "$tmp/notrepo/demo/secrets-scan.py"
out=$(GIT_CEILING_DIRECTORIES="$tmp" python3 -I "$tmp/notrepo/demo/secrets-scan.py" --env-file "$tmp/demo.env" --tracked 2>"$tmp/err")
rc=$?
{ printf '%s\n' "$out"; cat "$tmp/err"; } >> "$all"
if [ "$rc" -eq 2 ] && [ -z "$out" ]; then pass "--tracked outside a git repository exits 2"; else fail "not a repo: rc $rc: $out"; fi

# --- usage ---

run
if [ "$rc" -eq 2 ] && [ -z "$out" ]; then pass "usage: no arguments exit 2"; else fail "no args: rc $rc"; fi
run --env-file "$tmp/demo.env"
if [ "$rc" -eq 2 ] && [ -z "$out" ]; then pass "usage: secrets and nothing to search exit 2"; else fail "nothing to search: rc $rc"; fi
run --bogus --env-file "$tmp/demo.env" "$tmp/clean.txt"
if [ "$rc" -eq 2 ]; then pass "usage: an unknown flag exits 2"; else fail "bogus: rc $rc"; fi
run --env-file "$tmp/missing.env" "$tmp/clean.txt"
if [ "$rc" -eq 2 ]; then pass "usage: a missing env file exits 2"; else fail "missing env: rc $rc"; fi
run --env-file "$tmp/demo.env" "$tmp/missing.txt"
if [ "$rc" -eq 2 ]; then pass "usage: a missing path exits 2"; else fail "missing path: rc $rc"; fi
run --env-file
if [ "$rc" -eq 2 ]; then pass "usage: --env-file with no file exits 2"; else fail "env-file with no file: rc $rc"; fi
STDIN=$tmp/clean.txt run --env-stdin "$tmp/clean.txt"
if [ "$rc" -eq 2 ]; then pass "usage: --env-stdin with no secret on standard input exits 2"; else fail "stdin without secrets: rc $rc"; fi

# --- every output ---

leaks=0
for secret in "$PLAIN" "$SPECIAL" "$SPACED" "$OTHER" "ZzZz1234AbCd" "12345678"; do
  if grep -qF -e "$secret" "$all"; then leaks=$((leaks + 1)); fi
done
if [ "$leaks" -eq 0 ] && [ -s "$all" ]; then pass "no output of any case (standard output and standard error) holds a secret's value"; else fail "$leaks secrets appear in an output"; fi
if [ "$(head -n 1 "$scan")" = '#!/usr/bin/env python3' ] && ! LC_ALL=C grep -q '[^[:print:][:space:]]' "$scan" && [ -x "$scan" ]; then pass "demo/secrets-scan.py is executable, starts with a python3 shebang and is ASCII"; else fail "mode, shebang or ASCII of demo/secrets-scan.py"; fi
imports=$(grep -E '^(import|from) ' "$scan" | sed -E 's/^(import|from) ([a-z]+).*/\2/' | sort -u | tr '\n' ' ')
if [ "$imports" = 'os re subprocess sys urllib ' ]; then pass "demo/secrets-scan.py imports only os, re, subprocess, sys and urllib"; else fail "imports: $imports"; fi

[ "$fails" -eq 0 ]
