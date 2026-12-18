#!/usr/bin/env bash
# Tier 1, hermetic: ci/catalogs.py against copies of src/OcuDocket/Text/ and contract/codes.json. Pins that `check` passes on
# the repository and `dump` lists the entries from source (only the fixed strings and the messages the spec quotes
# word for word, so a later catalog or a reworded working default needs no edit here), that `dump` exits 1 on a finding, and
# that each rule fails with its own message when a copy breaks it: a key that is not <prefix>.<thing>.<part> or <prefix>.option.<id>.<name>, a key outside
# its class's Prefix, a key in two catalogs, a Prefix that is not one segment, a literal non-ASCII byte, an exclamation mark,
# a clock time, each banned word, alert outside Humidity alerts, dashboard, issue, AI and error without an allow, an allow
# that names another word or is not a list, a British spelling (plain and inflected), a misspelled or missing fixed shell
# string (the humidity tile's data-time label among them), a code of the contract without its
# common.error entry, no XData Entries, Entries that do not parse, and an entry with no text. It also pins what must pass: a
# JSON escape, an allowed word, Humidity alerts, an option key of four segments and the US forms analysis, parameter and
# labeled. Needs bash and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-catalogs.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

base=$tmp/base
mkdir -p "$base/contract" "$base/src/OcuDocket"
cp -R "$root/src/OcuDocket/Text" "$base/src/OcuDocket/Text"
cp "$root/contract/codes.json" "$base/contract/"
shell=src/OcuDocket/Text/Shell.cls
common=src/OcuDocket/Text/Common.cls

# edit <file> <old> <new>: replaces the one occurrence of old in the file; fails loudly when old is not there exactly once.
edit() {
  python3 - "$1" "$2" "$3" <<'PY'
import sys
path, old, new = sys.argv[1:4]
text = open(path, "rb").read().decode("utf-8")
if text.count(old) != 1:
    sys.exit("edit: %r occurs %d times in %s" % (old, text.count(old), path))
open(path, "wb").write(text.replace(old, new).encode("utf-8"))
PY
}

# add_entry <json value>: adds the entry shell.demo.extra with that JSON value to the copy's Shell catalog.
add_entry() {
  edit "$shell" '"Demo visitor"' '"Demo visitor",
        "shell.demo.extra": '"$1"
}

out=$(python3 "$root/ci/catalogs.py" check "$base" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then pass "check passes on the repository's catalogs"; else fail "check fails on the repository's catalogs: $out"; fi

out=$(python3 "$root/ci/catalogs.py" check "$root" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then pass "check passes on the repository's whole source tree"; else fail "check fails on the repository's whole source tree: $out"; fi

dump=$(python3 "$root/ci/catalogs.py" dump "$base" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$dump" | python3 -c '
import json, sys
d = json.load(sys.stdin)
word_for_word = {
    "common.error.not-found": "OcuDocket has no such call or item.",
    "common.error.not-open": "Not applied. Something changed before your press arrived, so your press changed nothing. This screen is up to date now.",
    "common.error.internal": "OcuDocket could not load or do that.",
    "shell.header.as-of": "Data as of {date}",
    "shell.failure.try-again": "Try again",
    "shell.sign-in.enter-demo": "Enter the demo",
    "shell.demo.visitor-name": "Demo visitor",
}
sentences = ("common.error.changes-stopped",)
ok = all(d.get(key) == text for key, text in word_for_word.items())
sys.exit(0 if ok and all(isinstance(d.get(key), str) and d.get(key) for key in sentences) else 1)
'; then pass "dump lists the entries with no instance, the fixed strings word for word"; else fail "dump: rc $rc: $dump"; fi

dir=$tmp/dump-finding
cp -R "$base" "$dir"
(cd "$dir" && add_entry '"x"' && edit "$shell" '"shell.demo.extra"' '"common.error.internal"') >/dev/null 2>&1
out=$(python3 "$root/ci/catalogs.py" dump "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "is also in"; then pass "dump exits 1 and prints the finding when a catalog breaks a rule"; else fail "dump with a finding: rc $rc: $out"; fi
rm -rf "$dir"

n=0
# mutant <name> <expected finding text> <command run in the copy>: check must exit 1 and print the text.
mutant() {
  local name=$1 expect=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >"$tmp/edit.out" 2>&1; then
    fail "$name: the edit itself failed: $(cat "$tmp/edit.out")"
    return
  fi
  out=$(python3 "$root/ci/catalogs.py" check "$dir" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "$expect"; then
    pass "$name: '$expect'"
  else
    fail "$name: rc $rc, wanted a line with '$expect': $out"
  fi
  rm -rf "$dir"
}

# clean <name> <command run in the copy>: check must pass.
clean() {
  local name=$1 dir
  shift
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >"$tmp/edit.out" 2>&1; then
    fail "$name: the edit itself failed: $(cat "$tmp/edit.out")"
    return
  fi
  out=$(python3 "$root/ci/catalogs.py" check "$dir" 2>&1)
  rc=$?
  if [ "$rc" -eq 0 ]; then pass "$name: check passes"; else fail "$name: rc $rc: $out"; fi
  rm -rf "$dir"
}

mutant "a key that is not kebab-case" "is not <prefix>.<thing>.<part> in kebab-case" "edit $common '\"common.error.not-found\"' '\"common.error.Not_Found\"'"
mutant "a key with two segments" "is not <prefix>.<thing>.<part> in kebab-case" "edit $common '\"common.error.not-found\"' '\"common.not-found\"'"
mutant "a key of four segments whose second is not option" "is not <prefix>.<thing>.<part> in kebab-case" "edit $shell '\"Demo visitor\"' '\"Demo visitor\", \"shell.other.cancel.name\": \"x\"'"
mutant "an option key of five segments" "is not <prefix>.<thing>.<part> in kebab-case" "edit $shell '\"Demo visitor\"' '\"Demo visitor\", \"shell.option.cancel.name.extra\": \"x\"'"
mutant "an option key that is not kebab-case" "is not <prefix>.<thing>.<part> in kebab-case" "edit $shell '\"Demo visitor\"' '\"Demo visitor\", \"shell.option.Cancel.name\": \"x\"'"
mutant "an option key with the word option third" "is not <prefix>.<thing>.<part> in kebab-case" "edit $shell '\"Demo visitor\"' '\"Demo visitor\", \"shell.cancel.option.name\": \"x\"'"
mutant "a key outside the class's Prefix" "does not start with the class's Prefix" "edit $common '\"common.error.internal\"' '\"other.error.internal\"'"
mutant "a key in two catalogs" "the key common.error.internal is also in" "add_entry '\"x\"' && edit $shell '\"shell.demo.extra\"' '\"common.error.internal\"'"
mutant "a literal non-ASCII byte" "holds a literal non-ASCII byte" "edit $shell '\"Try again\"' \"\\\"Try again \$(printf '\\303\\251')\\\"\""
mutant "an exclamation mark" "holds an exclamation mark" "edit $shell '\"Try again\"' '\"Try again!\"'"
mutant "a clock time" "holds a clock time" "edit $shell '\"Try again\"' '\"Try again at 9:30\"'"
mutant "the word card" "the banned word card" "add_entry '\"Pay by card\"'"
mutant "the word tickets" "the banned word ticket" "add_entry '\"Two tickets\"'"
mutant "Are you sure?" "the banned word Are you sure?" "add_entry '\"Are you sure?\"'"
mutant "the word OK" "the banned word OK" "add_entry '\"It is OK\"'"
mutant "the word oops" "the banned word oops" "add_entry '\"Oops, that failed\"'"
mutant "the word successfully" "the banned word successfully" "add_entry '\"Saved successfully\"'"
mutant "the word please" "the banned word please" "add_entry '\"Please wait\"'"
mutant "the word substituted" "the banned word substitute" "add_entry '\"Substituted lots\"'"
mutant "write off" "the banned word write off" "add_entry '\"Write off the lot\"'"
mutant "write-off" "the banned word write off" "add_entry '\"A write-off\"'"
mutant "the word pickable" "the banned word pickable" "add_entry '\"Pickable lots\"'"
mutant "in transit" "the banned word in transit" "add_entry '\"Stock in transit\"'"
mutant "store orders" "the banned word store order" "add_entry '\"Two store orders\"'"
mutant "alert outside Humidity alerts" "holds alert outside Humidity alerts" "add_entry '\"A new alert\"'"
mutant "dashboard without an allow" "holds dashboard without allowing it" "add_entry '\"The dashboard\"'"
mutant "issue without an allow" "holds issue without allowing it" "add_entry '\"An issue\"'"
mutant "AI without an allow" "holds AI without allowing it" "add_entry '\"The AI rules\"'"
mutant "error without an allow" "holds error without allowing it" "add_entry '\"An error\"'"
mutant "an allow that names another word" "has an allow list that names more than" "add_entry '{\"text\": \"A plain text\", \"allow\": [\"card\"]}'"
mutant "a misspelled fixed shell string" "the fixed shell string shell.sign-in.enter-demo is not spelled exactly" "edit $shell '\"Enter the demo\"' '\"Enter the Demo\"'"
mutant "a British spelling" "holds the British spelling colour" "add_entry '\"The colour of the tile\"'"
mutant "an inflected British spelling" "holds the British spelling organised" "add_entry '\"Organised by lot\"'"
mutant "optimised" "holds the British spelling optimised" "add_entry '\"An optimised lot\"'"
mutant "customising" "holds the British spelling customising" "add_entry '\"Customising the tile\"'"
mutant "authorisation" "holds the British spelling authorisation" "add_entry '\"The authorisation of a lot\"'"
mutant "finalised" "holds the British spelling finalised" "add_entry '\"A finalised lot\"'"
mutant "recognised" "holds the British spelling recognised" "add_entry '\"A recognised lot\"'"
mutant "prioritise" "holds the British spelling prioritise" "add_entry '\"Prioritise the lots\"'"
mutant "summarised" "holds the British spelling summarised" "add_entry '\"A summarised lot\"'"
mutant "greyed" "holds the British spelling greyed" "add_entry '\"A greyed tile\"'"
mutant "the tile's data-time label reworded" "the fixed shell string humidity.tile.data-from is not spelled exactly" "edit src/OcuDocket/Text/Humidity.cls '\"humidity.tile.data-from\": \"Weather data from\"' '\"humidity.tile.data-from\": \"Weather source\"'"
mutant "a missing fixed shell string" "the fixed shell string shell.demo.visitor-name is missing" "edit $shell '\"shell.demo.visitor-name\"' '\"shell.demo.guest-name\"'"
mutant "a code of the contract without its entry" "the code not-found has no common.error.not-found entry" "edit $common '\"common.error.not-found\"' '\"common.error.not-there\"'"
mutant "two catalogs with one Prefix" "is also the Prefix of" "edit $shell 'Parameter Prefix = \"shell\"' 'Parameter Prefix = \"common\"'"
mutant "no code list to compare with" "contract/codes.json: not found" "rm contract/codes.json"
mutant "a Prefix with a dot" "the Prefix 'shell.x' is not one kebab-case segment" "edit $shell 'Parameter Prefix = \"shell\"' 'Parameter Prefix = \"shell.x\"'"
mutant "an allow that is not a list" "has an allow list that names more than" "add_entry '{\"text\": \"A plain text\", \"allow\": \"card\"}'"
mutant "no XData Entries" "has no XData Entries" "edit $shell 'XData Entries' 'XData Other'"
mutant "Entries that do not parse" "the XData Entries does not parse" "edit $shell '\"Try again\",' '\"Try again\",,'"
mutant "an entry with no text" "has no text" "add_entry '{\"allow\": [\"dashboard\"]}'"

clean "an option key of four segments" "edit $shell '\"Demo visitor\"' '\"Demo visitor\", \"shell.option.cancel.name\": \"x\"'"
clean "a JSON escape in a catalog source" "add_entry '\"Wait\\u2026\"'"
clean "dashboard with its allow" "add_entry '{\"text\": \"The dashboard\", \"allow\": [\"dashboard\"]}'"
clean "error with its allow" "add_entry '{\"text\": \"An error\", \"allow\": [\"error\"]}'"
clean "Humidity alerts" "add_entry '\"Humidity alerts\"'"
clean "the US forms of the British spellings" "add_entry '\"The analysis and analyses of a parameter, labeled and organized, in color, with behavior, optimized, customized, authorized, finalized, summarized, recognized and grayed\"'"

[ "$fails" -eq 0 ]
