#!/usr/bin/env bash
# The recorded local run of the demo's Docker tests, which the release procedure names (Story 18.11). No CI workflow runs them.
#
#   bash demo/tests/all.sh                  runs every part of every demo/tests/*.test.sh in turn and checks each part's PASS count
#                                           against demo/tests/expected-totals.txt, with 0 FAIL
#   bash demo/tests/all.sh --list           prints the parts, one "<file> <part>" per line
#   bash demo/tests/all.sh <file> <part>    runs and checks one part (for example: proxy.test.sh all)
#
# The parts of a file are the words of its usage line (`usage: bash demo/tests/<file> a|b|c`); a file with no usage line (proxy.test.sh
# and stack.test.sh) is one part, `all`. expected-totals.txt holds one line per part: `<file> <part> <pass count>`. A part is checked
# only when its exit status is 0, its FAIL count is 0 and its PASS count equals the line's. Each part prints one line:
#   PASS <file> <part> <passed>   or   FAIL <file> <part> <what disagreed>
# and the run ends with `TOTAL parts=<n> passed=<n> failed=<n>` (parts: the parts run; passed: the PASS lines of the parts that agree;
# failed: the parts that do not agree); the exit status is 0 only when every part agrees. A part takes several
# minutes (the whole run takes hours), so an agent runs it part by part. Each part needs Docker with Compose, the instance's image,
# curl, python3, node and web/node_modules, as its file says.
set -u

here=$(cd "$(dirname "$0")" && pwd)
totals=$here/expected-totals.txt

# parts_of <file>: the parts of one test file, one per line.
parts_of() {
  local usage
  usage=$(sed -n 's/^ *echo "usage: bash demo\/tests\/[a-z0-9.-]* \(.*\)" >&2$/\1/p' "$here/$1" | head -n 1)
  if [ -z "$usage" ]; then
    echo all
  else
    printf '%s\n' "$usage" | tr '|' '\n'
  fi
}

# all_parts: every "<file> <part>" line, the files in name order.
all_parts() {
  local f name
  for f in "$here"/*.test.sh; do
    name=$(basename "$f")
    parts_of "$name" | while read -r p; do printf '%s %s\n' "$name" "$p"; done
  done
}

# run_part <file> <part>: runs one part, prints its one line, returns 0 when it agrees with the expected total.
run_part() {
  local file=$1 part=$2 want out rc passed failed
  want=$(awk -v f="$file" -v p="$part" '$1 == f && $2 == p { print $3 }' "$totals" | head -n 1)
  if [ -z "$want" ]; then
    echo "FAIL $file $part no line in expected-totals.txt"
    return 1
  fi
  if ! all_parts | grep -qxF "$file $part"; then
    echo "FAIL $file $part is not a part of that file"
    return 1
  fi
  out=$(mktemp "${TMPDIR:-/tmp}/ocd-all-part.XXXXXX") || return 1
  if [ "$part" = all ]; then
    bash "$here/$file" > "$out" 2>&1 </dev/null
  else
    bash "$here/$file" "$part" > "$out" 2>&1 </dev/null
  fi
  rc=$?
  passed=$(grep -c '^PASS ' "$out")
  failed=$(grep -c '^FAIL ' "$out")
  if [ "$rc" -eq 0 ] && [ "$failed" -eq 0 ] && [ "$passed" -eq "$want" ]; then
    echo "PASS $file $part $passed"
    run_passed=$((run_passed + passed))
    rm -f -- "$out"
    return 0
  fi
  echo "FAIL $file $part exit $rc, $passed PASS (expected $want), $failed FAIL"
  grep '^FAIL ' "$out" | head -n 3 | cut -c1-200
  rm -f -- "$out"
  return 1
}

if [ "${1:-}" = --list ]; then
  all_parts
  exit 0
fi

parts=0
bad=0
run_passed=0
if [ $# -eq 2 ]; then
  list=$(printf '%s %s\n' "$1" "$2")
elif [ $# -eq 0 ]; then
  list=$(all_parts)
  # a line of expected-totals.txt that names no part is an error of its own
  while read -r f p n; do
    [ -n "$f" ] || continue
    if ! printf '%s\n' "$list" | grep -qxF "$f $p"; then
      echo "FAIL $f $p is in expected-totals.txt and is not a part"
      bad=$((bad + 1))
    fi
  done < "$totals"
else
  echo "usage: bash demo/tests/all.sh [--list | <file> <part>]" >&2
  exit 2
fi

while read -r f p; do
  [ -n "$f" ] || continue
  parts=$((parts + 1))
  run_part "$f" "$p" || bad=$((bad + 1))
done <<EOF
$list
EOF

echo "TOTAL parts=$parts passed=$run_passed failed=$bad"
[ "$bad" -eq 0 ]
