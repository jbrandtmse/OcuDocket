#!/usr/bin/env bash
# Tier 1, hermetic: who calls what for the issues of the product, from the source files. Pins that, in the tracked and untracked
# files of src/ and python/ outside src/OcuDocket/Test/,
#   (a) only src/OcuDocket/Product/Issues.cls names the product's issue calls (kpiissues, runissueanalysis, closeissue);
#   (b) only src/OcuDocket/Flow/Reconcile.cls calls Issues).Raise(, Issues).Analyze(, Issues).Close(, Issues).CloseOne(,
#       Issues).EndLeft(, Issues).Reraise(, Issues).SetStatus( or BuildCubes(1);
#   (c) no file, Issues.cls included, names the data API's issues path as a literal (scdata/v1/issues, PathOf("Issue"), or the
#       quoted path "issues" as the first argument of a DataApi call, or Issues).#DataPath, the path taken from Issues.cls): Issues.cls holds the path in its Parameter DataPath only,
#       and makes exactly one data API call, the Update of SetStatus. So no issue is made or changed through the data API, and the
#       reconcile is the only code that writes an issue's status through it (AD-7, Story 32.1). This rule also reads
#       src/OcuDocket/Test/: a test writes an issue's status only by SQL (the fixture's IssueKpiFixture.SetIssueStatus, which names
#       no data API path) or through the methods of Issues.cls (U-221 c4);
#   (d) only src/OcuDocket/Flow/CandidateWriter.cls puts issueUid or listedAt into a write (a JSON key, a %Set or an assignment);
#   (e) src/OcuDocket/Product/Issues.cls holds no ORDER BY with %ID on its line, also as a tie-break: it chooses an issue by its
#       status and uid, never by its row ID (DW-175);
#   (f) only Issues.cls names the call that takes a decision (completeissueworkflow), and only src/OcuDocket/Api/Decisions*
#       calls Issues).Complete( (Story 10.5: OcuDocket.Api.DecisionsComplete is the one caller).
# Then one mutant for each rule, on a temporary copy, goes red with the named pin. Needs bash, git and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-issue-calls.XXXXXX") || exit 1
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
ISSUES = "src/OcuDocket/Product/Issues.cls"
RECONCILE = "src/OcuDocket/Flow/Reconcile.cls"
WRITER = "src/OcuDocket/Flow/CandidateWriter.cls"
TESTS = "src/OcuDocket/Test/"
CALLS = re.compile(r"kpiissues|runissueanalysis|closeissue|completeissueworkflow")
COMPLETE_CALLS = re.compile(r"Issues\)\.Complete\(")
DECISIONS = "src/OcuDocket/Api/Decisions"
RECONCILE_CALLS = re.compile(r"Issues\)\.(?:Raise|Analyze|Close|CloseOne|EndLeft|Reraise|SetStatus)\(|BuildCubes\(1\)")
DATA_PATH = re.compile(r"scdata/v1/issues|PathOf\(\s*\"Issue\"\s*\)|DataApi\)\.\w+\(\s*\"issues\"|Issues\)\.#DataPath")
DATA_CALL = re.compile(r"DataApi\)\.\w+\(")
DATA_UPDATE = re.compile(r"DataApi\)\.Update\(\.\.#DataPath, issueUid, ")
ORDER_BY_ID = re.compile(r"ORDER\s+BY[^\"\n]*%ID", re.IGNORECASE)
HEAD_WRITE = re.compile(r"\"(?:issueUid|listedAt)\"\s*:|%Set\(\s*\"(?:issueUid|listedAt)\"|\.(?:issueUid|listedAt)\s*=[^=]")
problems = []
for top in ("src", "python"):
    for folder_path, dirs, names in os.walk(os.path.join(folder, top)):
        dirs[:] = [d for d in dirs if d != "__pycache__"]
        for name in sorted(names):
            path = os.path.join(folder_path, name)
            relative = os.path.relpath(path, folder).replace(os.sep, "/")
            with open(path, encoding="utf-8", errors="replace") as handle:
                text = handle.read()
            if relative.startswith(TESTS):
                if DATA_PATH.search(text):
                    problems.append("FAIL no file names the data API's issues path: %s" % relative)
                continue
            if relative != ISSUES and CALLS.search(text):
                problems.append("FAIL only Issues.cls names a product issue call: %s" % relative)
            if not relative.startswith(DECISIONS) and COMPLETE_CALLS.search(text):
                problems.append("FAIL only the decisions area calls the call that takes a decision: %s" % relative)
            if relative != RECONCILE and RECONCILE_CALLS.search(text):
                problems.append("FAIL only Reconcile.cls raises, analyzes, closes, ends a left analysis, raises again, sets an issue's status or builds the candidate cubes: %s" % relative)
            if DATA_PATH.search(text):
                problems.append("FAIL no file names the data API's issues path: %s" % relative)
            if relative == ISSUES:
                calls = DATA_CALL.findall(text)
                if len(calls) != 1 or not DATA_UPDATE.search(text):
                    problems.append("FAIL Issues.cls makes one data API call, the Update of SetStatus: %s" % relative)
            if relative == ISSUES and ORDER_BY_ID.search(text):
                problems.append("FAIL Issues.cls orders by the row ID: %s" % relative)
            if relative != WRITER and HEAD_WRITE.search(text):
                problems.append("FAIL only CandidateWriter.cls writes issueUid or listedAt: %s" % relative)
for needed in (ISSUES, RECONCILE, WRITER):
    if not os.path.isfile(os.path.join(folder, needed)):
        problems.append("FAIL the class exists: %s" % needed)
print("\n".join(problems))
sys.exit(1 if problems else 0)
PY

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- src python | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"

out=$(python3 -I "$tmp/pins.py" "$base" 2>&1)
if [ $? -eq 0 ]; then pass "the issue calls are made only where the rules say, in the repository"; else fail "the repository: $out"; fi

# mutant <name> <pin text> <relative file> <line to append>: the pin must go red.
mutant() {
  local copy="$tmp/mutant"
  mkdir -p "$copy"
  cp -R "$base/." "$copy/"
  printf '%s\n' "$4" >> "$copy/$3"
  local result
  result=$(python3 -I "$tmp/pins.py" "$copy" 2>&1)
  if [ $? -ne 0 ] && printf '%s\n' "$result" | grep -qF "$2"; then pass "mutant: $1"; else fail "mutant: $1 did not go red with: $2"; fi
  rm -rf "$copy"
}

mutant "another class calls kpiissues" "only Issues.cls names a product issue call: src/OcuDocket/Flow/Recompute.cls" src/OcuDocket/Flow/Recompute.cls '// POST scbi/v1/kpiissues'
mutant "another class starts an analysis" "only Issues.cls names a product issue call: src/OcuDocket/Api/Kpi.cls" src/OcuDocket/Api/Kpi.cls '// ..#Root _ "runissueanalysis/x"'
mutant "another class closes an issue" "only Issues.cls names a product issue call: src/OcuDocket/Product/Kpis.cls" src/OcuDocket/Product/Kpis.cls '// ..#Root _ "closeissue/x"'
mutant "another class takes a decision through the product" "only Issues.cls names a product issue call: src/OcuDocket/Flow/Recompute.cls" src/OcuDocket/Flow/Recompute.cls '// POST scbi/v1/completeissueworkflow'
mutant "the analysis calls the call that takes a decision" "only the decisions area calls the call that takes a decision: src/OcuDocket/Product/Analysis.cls" src/OcuDocket/Product/Analysis.cls '// Set sc = ##class(OcuDocket.Product.Issues).Complete(issueUid, 1)'
mutant "the recompute raises issues" "only Reconcile.cls raises, analyzes, closes, ends a left analysis, raises again, sets an issue's status or builds the candidate cubes: src/OcuDocket/Flow/Recompute.cls" src/OcuDocket/Flow/Recompute.cls '// Set sc = ##class(OcuDocket.Product.Issues).Raise(kpiName)'
mutant "the recompute starts an analysis" "only Reconcile.cls raises, analyzes, closes, ends a left analysis, raises again, sets an issue's status or builds the candidate cubes: src/OcuDocket/Flow/Recompute.cls" src/OcuDocket/Flow/Recompute.cls '// Set sc = ##class(OcuDocket.Product.Issues).Analyze(issueUid)'
mutant "the recompute builds the candidate cubes" "only Reconcile.cls raises, analyzes, closes, ends a left analysis, raises again, sets an issue's status or builds the candidate cubes: src/OcuDocket/Flow/Recompute.cls" src/OcuDocket/Flow/Recompute.cls '// Set sc = ..BuildCubes(1)'
mutant "the recompute closes an issue" "only Reconcile.cls raises, analyzes, closes, ends a left analysis, raises again, sets an issue's status or builds the candidate cubes: src/OcuDocket/Flow/Recompute.cls" src/OcuDocket/Flow/Recompute.cls '// Set sc = ##class(OcuDocket.Product.Issues).Close(issueUids)'
mutant "another class closes one issue" "only Reconcile.cls raises, analyzes, closes, ends a left analysis, raises again, sets an issue's status or builds the candidate cubes: src/OcuDocket/Flow/Recompute.cls" src/OcuDocket/Flow/Recompute.cls '// Set sc = ##class(OcuDocket.Product.Issues).CloseOne(issueUid)'
mutant "the issue is chosen by its row ID again" "Issues.cls orders by the row ID: src/OcuDocket/Product/Issues.cls" src/OcuDocket/Product/Issues.cls '// SELECT TOP 1 uid FROM SC_Data.Issue ORDER BY %ID DESC'
mutant "the row ID breaks a tie" "Issues.cls orders by the row ID: src/OcuDocket/Product/Issues.cls" src/OcuDocket/Product/Issues.cls '// SELECT TOP 1 uid FROM SC_Data.Issue ORDER BY uid, %ID'
mutant "the data API's issues path is named" "no file names the data API's issues path: src/OcuDocket/Product/DataApi.cls" src/OcuDocket/Product/DataApi.cls '// Send("POST", "scdata/v1/issues", issue)'
mutant "the issues path is worked out from the object name" "no file names the data API's issues path: src/OcuDocket/Flow/Reconcile.cls" src/OcuDocket/Flow/Reconcile.cls '// Set path = ##class(OcuDocket.Product.DataApi).PathOf("Issue")'
mutant "the recompute sets an issue's status" "only Reconcile.cls raises, analyzes, closes, ends a left analysis, raises again, sets an issue's status or builds the candidate cubes: src/OcuDocket/Flow/Recompute.cls" src/OcuDocket/Flow/Recompute.cls '// Set sc = ##class(OcuDocket.Product.Issues).SetStatus(issueUid, "open")'
mutant "another class ends a left analysis" "only Reconcile.cls raises, analyzes, closes, ends a left analysis, raises again, sets an issue's status or builds the candidate cubes: src/OcuDocket/Api/Kpi.cls" src/OcuDocket/Api/Kpi.cls '// Set sc = ##class(OcuDocket.Product.Issues).EndLeft(issueUid)'
mutant "another class raises an issue again" "only Reconcile.cls raises, analyzes, closes, ends a left analysis, raises again, sets an issue's status or builds the candidate cubes: src/OcuDocket/Flow/Approve.cls" src/OcuDocket/Flow/Approve.cls '// Set sc = ##class(OcuDocket.Product.Issues).Reraise(issueUid)'
mutant "another class writes an issue's status through the data API" "no file names the data API's issues path: src/OcuDocket/Product/Kpis.cls" src/OcuDocket/Product/Kpis.cls '// Set sc = ##class(OcuDocket.Product.DataApi).Update("issues", uid, {"status":"open"})'
mutant "another class takes the issues path from Issues.cls for a data API call" "no file names the data API's issues path: src/OcuDocket/Flow/Approve.cls" src/OcuDocket/Flow/Approve.cls '// Set sc = ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.Issues).#DataPath, uid, {"status":"open"})'
mutant "a test writes an issue's status through the data API" "no file names the data API's issues path: src/OcuDocket/Test/Flow/ReraiseTest.cls" src/OcuDocket/Test/Flow/ReraiseTest.cls '// Set sc = ##class(OcuDocket.Product.DataApi).Update("issues", issue, {"status":"open"})'
mutant "Issues.cls makes a second data API call" "Issues.cls makes one data API call, the Update of SetStatus: src/OcuDocket/Product/Issues.cls" src/OcuDocket/Product/Issues.cls '// Set sc = ##class(OcuDocket.Product.DataApi).Delete(..#DataPath, issueUid)'
mutant "the reconcile writes listedAt itself" "only CandidateWriter.cls writes issueUid or listedAt: src/OcuDocket/Flow/Reconcile.cls" src/OcuDocket/Flow/Reconcile.cls '// Do DataApi.Update(path, uid, {"listedAt":(now)})'
mutant "the analysis writes issueUid itself" "only CandidateWriter.cls writes issueUid or listedAt: src/OcuDocket/Product/Analysis.cls" src/OcuDocket/Product/Analysis.cls '// Set record.issueUid = uid'

if [ "$fails" -eq 0 ]; then echo "issue_calls_fails=0"; exit 0; fi
echo "issue_calls_fails=$fails"
exit 1
