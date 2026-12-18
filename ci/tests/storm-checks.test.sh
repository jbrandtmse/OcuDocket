#!/usr/bin/env bash
# Tier 1, hermetic (QA, Story 7.2): the checks of ci/storm-checks.sh, which the install tier (ci/install-tier/offline.sh) and tier 3
# (ci/tier3/listed-install.test.sh) run on a real instance, against a fake `session` that answers with canned RES lines. A real
# instance takes minutes and listed 38 to 43 s after the load, so only this test shows that the 120 s bound, the capture order and
# the issue and analysis checks can fail. It starts no Docker, makes no folder and calls no network.
# Pins (acceptance criterion 2 and the matrix row "Step 1 install (offline)"):
#   - a record that is open, with an issueUid and a listedAt 120 s after the sample's first row and at or before the capture, passes
#     every listed check and prints storm_listed_seconds=120;
#   - 121 s after the first row fails the bound; a listedAt after the capture fails; an empty capture fails; a record that is not
#     open, or a second record, fails; seconds that cannot be read fail;
#   - the issue checks pass for one open issue of OcuStormWarning with the record's issueUid, a description that holds humidity of
#     128 characters or fewer and one completed analysis with no workflow, and each of these fails when it changes: a closed issue,
#     another trigger, another uid, a description without humidity or of 129 characters, two issues, a second analysis, an
#     analysis that is not completed, or one that has a workflow;
#   - the analysis text passes when it names the source as its display name ("Recorded sample"), gives its instants in UTC and holds no
#     source id and no ISO 8601 instant, and fails for a text that holds the raw id, an ISO 8601 instant, no UTC or another source's
#     name (DW-316).
# Needs bash only.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# The fake session. It reads the lines on stdin (the caller's here-document) and answers by what they ask for. The FAKE_ variables
# switch the answer.
session() {
  local lines
  lines=$(cat)
  case $lines in
    *ZDateTimeH*) echo "RES seconds ${FAKE_SECONDS-38}" ;;
    *"FROM SC_Data.OcuHumidPeriod WHERE kind"*)
      echo "RES records ${FAKE_RECORDS-1}"
      [ "${FAKE_RECORDS-1}" = 0 ] || echo "RES record storm-warning__recorded-sample_1|${FAKE_STATE-open}|${FAKE_ISSUE_UID-issue-1}|${FAKE_LISTED_AT-2026-12-05T10:00:38Z}|2026-12-11T09:00:00Z|12|100|recorded-sample|2026-12-11T05:30:00Z"
      echo "RES sample 80|2026-12-05 10:00:00.000"
      ;;
    *"FROM SC_Data.Issue WHERE impactedObjectId"*)
      echo "RES issues ${FAKE_ISSUES-1}"
      [ "${FAKE_ISSUES-1}" = 0 ] || echo "RES issue ${FAKE_I_UID-issue-1}|${FAKE_I_TRIGGER-OcuStormWarning}|${FAKE_I_STATUS-open}|${FAKE_I_LEN-58}|${FAKE_I_HUMID-1}"
      echo "RES analyses ${FAKE_ANALYSES-1}"
      [ "${FAKE_ANALYSES-1}" = 0 ] || echo "RES analysis ${FAKE_ANALYSIS-completed|OcuDocket Analysis|}"
      [ "${FAKE_ANALYSES-1}" = 0 ] || echo "RES analysistext ${FAKE_TEXT-High humidity is forecast from Friday, December 11, 2026, 9:00 AM UTC, for 12 hours, up to 100 percent. The data is from Recorded sample, of Friday, December 11, 2026, 5:30 AM UTC. The forecast is for outdoor air.}"
      ;;
  esac
}
. "$root/ci/storm-checks.sh"

# run_listed <capture>: the output of storm_record and storm_listed_checks for the FAKE_ variables in the environment.
run_listed() {
  storm_record
  storm_listed_checks "case" "$1"
}
run_issue() {
  storm_record
  storm_issue_checks "case"
}

# expect <name> <PASS|FAIL> <output> <text>: the output holds a line that starts with the word and holds the text. A PASS case also
# holds no FAIL line.
expect() {
  local name=$1 word=$2 out=$3 text=$4
  if printf '%s\n' "$out" | grep "^$word " | grep -qF -- "$text"; then
    pass "$name"
  else
    fail "$name: no $word line with '$text' in:"
    printf '%s\n' "$out"
  fi
}
no_fail() {
  if printf '%s\n' "$2" | grep -q '^FAIL '; then
    fail "$1: a FAIL line where none is wanted:"
    printf '%s\n' "$2"
  else
    pass "$1"
  fi
}

capture=2026-12-05T10:01:00Z

# --- the listed checks ---
out=$(FAKE_SECONDS=120 run_listed "$capture")
no_fail "120 s after the sample's first row, open and before the capture: no check fails" "$out"
expect "it prints storm_listed_seconds=120" PASS "$out" "listed 120 s after"
printf '%s\n' "$out" | grep -qx 'storm_listed_seconds=120' && pass "storm_listed_seconds= is printed" || fail "storm_listed_seconds=120 is not printed"

out=$(FAKE_SECONDS=121 run_listed "$capture")
expect "121 s fails the bound" FAIL "$out" "over 120"

out=$(FAKE_SECONDS=0 run_listed "$capture")
no_fail "0 s passes" "$out"

out=$(FAKE_SECONDS= run_listed "$capture")
expect "seconds that cannot be read fail" FAIL "$out" "could not be read"

out=$(FAKE_LISTED_AT=2026-12-05T10:01:01Z run_listed "$capture")
expect "a listedAt after the capture fails" FAIL "$out" "is not at or before the capture"

out=$(FAKE_LISTED_AT=2026-12-05T10:01:00Z run_listed "$capture")
no_fail "a listedAt at the capture instant passes" "$out"

out=$(FAKE_SECONDS=38 run_listed "")
expect "an empty capture fails" FAIL "$out" "capture instant could not be read"

out=$(FAKE_STATE=withdrawn run_listed "$capture")
expect "a withdrawn record fails" FAIL "$out" "state 'withdrawn'"

out=$(FAKE_ISSUE_UID= run_listed "$capture")
expect "a record with no issueUid fails" FAIL "$out" "issue ''"

out=$(FAKE_RECORDS=2 run_listed "$capture")
expect "a second record fails" FAIL "$out" "2 recorded storm warning(s)"

out=$(FAKE_RECORDS=0 FAKE_SECONDS= run_listed "$capture")
expect "no record fails" FAIL "$out" "0 recorded storm warning(s)"

# --- the issue checks ---
out=$(run_issue)
no_fail "one open issue and one completed analysis: no check fails" "$out"
expect "the issue check passes" PASS "$out" "exactly one issue, trigger OcuStormWarning"
expect "the analysis check passes" PASS "$out" "exactly one analysis, completed"

out=$(FAKE_I_STATUS=closed run_issue)
expect "a closed issue fails" FAIL "$out" "status 'closed'"
out=$(FAKE_I_TRIGGER=OcuOther run_issue)
expect "another trigger fails" FAIL "$out" "trigger 'OcuOther'"
out=$(FAKE_I_UID=issue-2 run_issue)
expect "another uid fails" FAIL "$out" "uid 'issue-2'"
out=$(FAKE_I_HUMID=0 run_issue)
expect "a description without humidity fails" FAIL "$out" "holds humidity '0'"
out=$(FAKE_I_LEN=129 run_issue)
expect "a description of 129 characters fails" FAIL "$out" "description length '129'"
out=$(FAKE_ISSUES=2 run_issue)
expect "two issues fail" FAIL "$out" "2 issue(s)"
out=$(FAKE_ANALYSES=2 run_issue)
expect "two analyses fail" FAIL "$out" "2 analysis(es)"
out=$(FAKE_ANALYSIS='running|OcuDocket Analysis|' run_issue)
expect "an analysis that is not completed fails" FAIL "$out" "'running|OcuDocket Analysis|'"
out=$(FAKE_ANALYSIS='completed|OcuDocket Analysis|wf-1' run_issue)
expect "an analysis with a workflow fails" FAIL "$out" "wf-1"

expect "the analysis text check passes" PASS "$(run_issue)" "the analysis text names the source as Recorded sample"
out=$(FAKE_TEXT='The data is from Recorded sample (recorded-sample), of Friday, December 11, 2026, 5:30 AM UTC.' run_issue)
expect "an analysis text with the raw source id fails" FAIL "$out" "the analysis text does not name the source"
out=$(FAKE_TEXT='The data is from Recorded sample, of 2026-12-11T05:30:00Z UTC.' run_issue)
expect "an analysis text with an ISO instant fails" FAIL "$out" "the analysis text does not name the source"
out=$(FAKE_TEXT='The data is from Recorded sample, of Friday, December 11, 2026, 5:30 AM.' run_issue)
expect "an analysis text with no UTC fails" FAIL "$out" "the analysis text does not name the source"
out=$(FAKE_TEXT='The data is from Weather source, of Friday, December 11, 2026, 5:30 AM UTC.' run_issue)
expect "an analysis text that names another source fails" FAIL "$out" "the analysis text does not name the source"

echo "storm_checks_fails=$fails"
[ "$fails" = 0 ]
