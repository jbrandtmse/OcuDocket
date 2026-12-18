#!/usr/bin/env bash
# Tier 1, hermetic: the one-reader and one-mark-class rules of AD-4, from the source files. Pins that, in the tracked and untracked
# files of src/, python/, ci/tier2/, mcp/ and web/src/,
#   (a) only src/OcuDocket/Product/Kpis.cls names the product's KPI value or KPI definition path (kpi/values, kpi/definitions);
#   (b) no file calls the KPI listing (GetKpiListing, kpi/listing, or a GET of the definitions collection itself), and every GET
#       that Kpis.cls sends names one KPI in its path (kpi/values/" _ or kpi/definitions/" _ on the same line), so a GET of a
#       path held in a variable is refused too;
#   (c) only src/OcuDocket/Api/Marks.cls, python/ocudocket/marks.py and python/tests/test_marks.py work a mark (name mark_rows; the
#       comparison same, which the install's reference figures share, is not a mark), and no other class under
#       src/OcuDocket/Api/ sets a "mark" to matches, changed or differs;
#   (d) the real HTTP test ci/tier2/kpis.test.sh exists, calls GET /v1/kpis as sam (-u sam:...) and checks that the jobs of the
#       reader item OcuDocket Kpi Reader run as _Ensemble (the regression test of the one reader, U-54);
#   (e) the read path (KpiReader.cls, KpiGate.cls and Kpis.cls) names neither Subclasses nor a class of OcuDocket.Ops. other than
#       the two production items it sends through (KpiGateItem and KpiReaderItem), so it names no KPI declaration and the Ocu prefix
#       stays the constant Kpis.NamePattern.
# Then one mutant per rule, on a temporary copy, goes red with the named pin. Needs bash, git and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-kpi-one.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cat > "$tmp/pins.py" <<'PY'
import os
import re
import sys

folder = sys.argv[1]
READER = "src/OcuDocket/Product/Kpis.cls"
MARKERS = {"src/OcuDocket/Api/Marks.cls", "python/ocudocket/marks.py", "python/tests/test_marks.py"}
PATH = re.compile(r"kpi/(?:values|definitions)")
LISTING = re.compile(r"GetKpiListing|kpi/listing|Send\(\s*\"GET\"\s*,[^,\n]*kpi/definitions\"")
MARK = re.compile(r"mark_rows")
GET_SEND = re.compile(r'Send\(\s*"GET"')
ONE_KPI = re.compile(r'kpi/(?:values|definitions)/"\s*_')
MARK_LITERAL = re.compile(r'"mark"[^\n]*"(?:matches|changed|differs)"')
READ_PATH = {"src/OcuDocket/Product/KpiReader.cls", "src/OcuDocket/Product/KpiGate.cls", "src/OcuDocket/Product/Kpis.cls"}
SUBCLASSES = re.compile(r"Subclasses")
OPS_CLASS = re.compile(r"OcuDocket\.Ops\.(?!(?:KpiGateItem|KpiReaderItem)\b)")
API = "src/OcuDocket/Api/"
MARK_CLASS = "src/OcuDocket/Api/Marks.cls"
problems = []
for top in ("src", "python", os.path.join("ci", "tier2"), "mcp", os.path.join("web", "src")):
    for folder_path, dirs, names in os.walk(os.path.join(folder, top)):
        dirs[:] = [d for d in dirs if d != "__pycache__"]
        for name in sorted(names):
            path = os.path.join(folder_path, name)
            relative = os.path.relpath(path, folder).replace(os.sep, "/")
            with open(path, encoding="utf-8", errors="replace") as handle:
                text = handle.read()
            if relative != READER and PATH.search(text):
                problems.append("FAIL only Kpis.cls names a KPI product path: %s" % relative)
            if LISTING.search(text):
                problems.append("FAIL no file calls a KPI listing: %s" % relative)
            if relative not in MARKERS and MARK.search(text):
                problems.append("FAIL only Api/Marks.cls and marks.py work a mark: %s" % relative)
            elif relative.startswith(API) and relative != MARK_CLASS and MARK_LITERAL.search(text):
                problems.append("FAIL only Api/Marks.cls and marks.py work a mark: %s" % relative)
            if relative in READ_PATH and SUBCLASSES.search(text):
                problems.append("FAIL the read path names no Subclasses: %s" % relative)
            if relative in READ_PATH and OPS_CLASS.search(text):
                problems.append("FAIL the read path names no declaration of OcuDocket.Ops: %s" % relative)
            if relative == READER:
                for line in text.split("\n"):
                    if GET_SEND.search(line) and not ONE_KPI.search(line):
                        problems.append("FAIL every GET of Kpis.cls names one KPI: %s" % line.strip())
HTTP_TEST = "ci/tier2/kpis.test.sh"
if not os.path.isfile(os.path.join(folder, HTTP_TEST)):
    problems.append("FAIL the real HTTP test of GET /v1/kpis exists: %s" % HTTP_TEST)
else:
    with open(os.path.join(folder, HTTP_TEST), encoding="utf-8", errors="replace") as handle:
        http_text = handle.read()
    if not re.search(r'-u sam:\S+ "\$url/v1/kpis"', http_text):
        problems.append("FAIL the real HTTP test calls GET /v1/kpis as sam: %s" % HTTP_TEST)
    if not re.search(r'"\$owner" = "2\|_Ensemble,_Ensemble,"', http_text) or "OcuDocket Kpi Reader" not in http_text:
        problems.append("FAIL the real HTTP test checks the reader's jobs run as _Ensemble: %s" % HTTP_TEST)
if not os.path.isfile(os.path.join(folder, READER)):
    problems.append("FAIL the one KPI reader exists: %s" % READER)
print("\n".join(problems))
sys.exit(1 if problems else 0)
PY

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- src python ci/tier2 mcp web/src | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"

out=$(python3 -I "$tmp/pins.py" "$base" 2>&1)
if [ $? -eq 0 ]; then pass "the one KPI reader and the one mark class hold in the repository"; else fail "the repository: $out"; fi

# One mutant: mutant_copy makes the copy of the base in $tmp/mutant, the caller changes it, and mutant_red <name> <pin text> runs the
# pins on it (they must go red with the pin text) and removes it.
mutant_copy() {
  mkdir -p "$tmp/mutant"
  cp -R "$base/." "$tmp/mutant/"
}
mutant_red() {
  local result
  result=$(python3 -I "$tmp/pins.py" "$tmp/mutant" 2>&1)
  if [ $? -ne 0 ] && printf '%s\n' "$result" | grep -qF "$2"; then pass "mutant: $1"; else fail "mutant: $1 did not go red with: $2"; fi
  rm -rf "$tmp/mutant"
}

# mutant <name> <pin text> <relative file> <line to append>: the pin must go red.
mutant() {
  mutant_copy
  printf '%s\n' "$4" >> "$tmp/mutant/$3"
  mutant_red "$1" "$2"
}

# mutant_replace <name> <pin text> <relative file> <old text> <new text>: the copy's file with the text replaced; the pin must go red.
mutant_replace() {
  mutant_copy
  python3 -I - "$tmp/mutant/$3" "$4" "$5" <<'PYR'
import sys
path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
assert old in text, "the text to replace is not in the file"
open(path, "w", encoding="utf-8").write(text.replace(old, new))
PYR
  mutant_red "$1" "$2"
}

# mutant_rename <name> <pin text> <relative file>: the copy with the file moved away; the pin must go red.
mutant_rename() {
  mutant_copy
  mv "$tmp/mutant/$3" "$tmp/mutant/$3.moved"
  mutant_red "$1" "$2"
}

mutant "a second file reads a KPI value path" "only Kpis.cls names a KPI product path: src/OcuDocket/Api/Kpi.cls" src/OcuDocket/Api/Kpi.cls '// ..#Root _ "kpi/values/x"'
mutant "the reader lists the definitions" "no file calls a KPI listing: src/OcuDocket/Product/Kpis.cls" src/OcuDocket/Product/Kpis.cls '// Send("GET", ..#Root _ "kpi/definitions", "", .all)'
mutant "the product listing is called" "no file calls a KPI listing: src/OcuDocket/Api/Kpi.cls" src/OcuDocket/Api/Kpi.cls '// GetKpiListing'
mutant "another area works a mark" "only Api/Marks.cls and marks.py work a mark: src/OcuDocket/Api/Lots.cls" src/OcuDocket/Api/Lots.cls '// mark_rows'
mutant "another area sets its own mark" "only Api/Marks.cls and marks.py work a mark: src/OcuDocket/Api/Lots.cls" src/OcuDocket/Api/Lots.cls '// Do out.%Set("mark", $Select(now = expected: "matches", 1: "differs"))'
mutant "the reader GETs a path held in a variable" "every GET of Kpis.cls names one KPI" src/OcuDocket/Product/Kpis.cls '// Set sc = ##class(OcuDocket.Product.Client).Send("GET", path, "", .all)'
mutant "the gate lists the loaded declarations" "the read path names no Subclasses: src/OcuDocket/Product/KpiGate.cls" src/OcuDocket/Product/KpiGate.cls '// ##class(OcuDocket.Core.Subclasses).ByPrefix("x")'
mutant "the reader names a declaration" "the read path names no declaration of OcuDocket.Ops: src/OcuDocket/Product/KpiReader.cls" src/OcuDocket/Product/KpiReader.cls '// OcuDocket.Ops.ExpiredStockKpi'
mutant "an MCP tool reads a KPI value" "only Kpis.cls names a KPI product path: mcp/zz.py" mcp/zz.py '# GET /api/SC/scbi/v1/kpi/values/OcuZz'
mutant_replace "the real HTTP test no longer calls /v1/kpis as sam" "the real HTTP test calls GET /v1/kpis as sam" ci/tier2/kpis.test.sh '-u sam:ocudocket "$url/v1/kpis"' '"$url/v1/kpis"'
mutant_replace "the real HTTP test no longer checks the reader's jobs" "the real HTTP test checks the reader's jobs run as _Ensemble" ci/tier2/kpis.test.sh '_Ensemble,_Ensemble' 'zz,zz'
mutant_rename "the real HTTP test is gone" "the real HTTP test of GET /v1/kpis exists" ci/tier2/kpis.test.sh

if [ "$fails" -eq 0 ]; then echo "kpi_one_reader_fails=0"; exit 0; fi
echo "kpi_one_reader_fails=$fails"
exit 1
