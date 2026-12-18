# The checks of the recorded storm warning on an installed instance (Story 7.2), shared by ci/install-tier/offline.sh and
# ci/tier3/listed-install.test.sh, which source this file. It is never run alone. The caller defines
#   pass <text>, fail <text>   as its own report helpers, and
#   session                    the lines on stdin in an SC session of the stack, then Halt; it prints the RES lines with no carriage return.
#
# storm_record: sets these variables:
#   storm_uid, storm_state, storm_issue_uid, storm_listed_at, storm_start, storm_hours, storm_highest, storm_source, storm_data_time
#                                                                the one record of the kind storm-warning and the source recorded-sample
#   storm_records                                                how many such records the instance holds
#   storm_sample_rows, storm_sample_first                        the sample's rows in the readings and the earliest recordCreatedTime
#   storm_seconds                                                from storm_sample_first to storm_listed_at
storm_record() {
  local out
  out=$(session << 'LINES'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, state, issueUid, listedAt, start, hours, highest, source, dataTime FROM SC_Data.OcuHumidPeriod WHERE kind = 'storm-warning' AND source = 'recorded-sample'") Set n=0
While r.%Next() { Set n=n+1 Write !,"RES record ",r.%Get("uid"),"|",r.%Get("state"),"|",r.%Get("issueUid"),"|",r.%Get("listedAt"),"|",r.%Get("start"),"|",r.%Get("hours"),"|",r.%Get("highest"),"|",r.%Get("source"),"|",r.%Get("dataTime") }
Write !,"RES records ",n
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n, MIN(recordCreatedTime) AS t FROM SC_Data.OcuHumidityReading WHERE source = 'recorded-sample'") Do r.%Next() Write !,"RES sample ",+r.%Get("n"),"|",r.%Get("t")
LINES
)
  local row rest
  storm_records=$(printf '%s\n' "$out" | sed -n 's/^RES records //p')
  row=$(printf '%s\n' "$out" | sed -n 's/^RES record //p' | head -n 1)
  storm_uid=${row%%|*}
  rest=${row#*|}
  storm_state=${rest%%|*}
  rest=${rest#*|}
  storm_issue_uid=${rest%%|*}
  rest=${rest#*|}
  storm_listed_at=${rest%%|*}
  rest=${rest#*|}
  storm_start=${rest%%|*}
  rest=${rest#*|}
  storm_hours=${rest%%|*}
  rest=${rest#*|}
  storm_highest=${rest%%|*}
  rest=${rest#*|}
  storm_source=${rest%%|*}
  storm_data_time=${rest#*|}
  row=$(printf '%s\n' "$out" | sed -n 's/^RES sample //p')
  storm_sample_rows=${row%%|*}
  storm_sample_first=${row#*|}
  storm_seconds=""
  if [ -n "$storm_listed_at" ] && [ -n "$storm_sample_first" ]; then
    storm_seconds=$(session << LINES | sed -n 's/^RES seconds //p'
Set a=\$ZDateTimeH(\$Replace(\$Replace("$storm_listed_at","T"," "),"Z",""),3),b=\$ZDateTimeH(\$Piece("$storm_sample_first",".",1),3) Write !,"RES seconds ",(\$Piece(a,",",1)-\$Piece(b,",",1))*86400+\$Piece(a,",",2)-\$Piece(b,",",2)
LINES
)
  fi
}

# storm_issue_checks <label>: the record's issue in the product (by the record's uid in impactedObjectId, read by storm_record):
# exactly one issue, trigger OcuStormWarning, uid = the record's issueUid, not closed, a description that holds "humidity" and is
# 128 characters or fewer; exactly one analysis of it, completed, of the process OcuDocket Analysis, with no workflow, whose text
# names the record's source by its display name (the source id with its hyphens as spaces and a capital: "Recorded sample") and gives
# its instants in UTC, and holds neither the source id nor an ISO 8601 instant (DW-316).
storm_issue_checks() {
  local out count row i_uid i_rest i_trigger i_status i_len i_humid analysis_count analysis analysis_text source_name
  out=$(session << LINES
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, triggerObjectId, status, LENGTH(description) AS len, description FROM SC_Data.Issue WHERE impactedObjectId = '$storm_uid'") Set n=0
While r.%Next() { Set n=n+1 Write !,"RES issue ",r.%Get("uid"),"|",r.%Get("triggerObjectId"),"|",r.%Get("status"),"|",r.%Get("len"),"|",\$Find(r.%Get("description"),"humidity")>0 }
Write !,"RES issues ",n
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT status, processName, workflowId, rootCauseAnalysis FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE impactedObjectId = '$storm_uid')") Set n=0
While r.%Next() { Set n=n+1 Write !,"RES analysis ",r.%Get("status"),"|",r.%Get("processName"),"|",r.%Get("workflowId") Write !,"RES analysistext ",r.%Get("rootCauseAnalysis") }
Write !,"RES analyses ",n
LINES
)
  count=$(printf '%s\n' "$out" | sed -n 's/^RES issues //p')
  row=$(printf '%s\n' "$out" | sed -n 's/^RES issue //p')
  i_uid=${row%%|*}
  i_rest=${row#*|}
  i_trigger=${i_rest%%|*}
  i_rest=${i_rest#*|}
  i_status=${i_rest%%|*}
  i_rest=${i_rest#*|}
  i_len=${i_rest%%|*}
  i_humid=${i_rest#*|}
  if [ "$count" = 1 ] && [ "$i_trigger" = OcuStormWarning ] && [ "$i_uid" = "$storm_issue_uid" ] && [ "$i_status" != closed ] && [ "$i_humid" = 1 ] && [ -n "$i_len" ] && [ "$i_len" -ge 1 ] && [ "$i_len" -le 128 ]; then
    pass "$1: the storm warning has exactly one issue, trigger OcuStormWarning, uid = the record's issueUid, status $i_status, a description of $i_len characters that holds humidity"
  else
    fail "$1: the storm warning has $count issue(s): uid '$i_uid' (want '$storm_issue_uid'), trigger '$i_trigger', status '$i_status', description length '$i_len', holds humidity '$i_humid'"
  fi
  analysis_count=$(printf '%s\n' "$out" | sed -n 's/^RES analyses //p')
  analysis=$(printf '%s\n' "$out" | sed -n 's/^RES analysis //p')
  if [ "$analysis_count" = 1 ] && [ "$analysis" = 'completed|OcuDocket Analysis|' ]; then
    pass "$1: the storm warning's issue has exactly one analysis, completed, of the process OcuDocket Analysis, with no workflow"
  else
    fail "$1: the storm warning's issue has $analysis_count analysis(es): '$analysis'"
  fi
  analysis_text=$(printf '%s\n' "$out" | sed -n 's/^RES analysistext //p')
  source_name=$(printf '%s' "$storm_source" | tr '-' ' ' | awk '{ print toupper(substr($0, 1, 1)) substr($0, 2) }')
  if [ -n "$storm_source" ] && printf '%s\n' "$analysis_text" | grep -qF -- "$source_name" && printf '%s\n' "$analysis_text" | grep -qF -- 'UTC' \
     && ! printf '%s\n' "$analysis_text" | grep -qF -- "$storm_source" && ! printf '%s\n' "$analysis_text" | grep -Eq '[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}'; then
    pass "$1: the analysis text names the source as $source_name, gives its instants in UTC, and holds no source id and no ISO 8601 instant"
  else
    fail "$1: the analysis text does not name the source as '$source_name' with UTC instants, or holds the source id '$storm_source' or an ISO 8601 instant: '$analysis_text'"
  fi
}

# storm_listed_checks <label> <capture>: the record is the only one of its kind and source, open, with an issueUid and a listedAt
# that is at or before the capture instant (a capture that is empty fails) and at most 120 seconds after the sample's earliest row
# was created.
# It prints storm_listed_seconds=.
storm_listed_checks() {
  echo "storm_listed_seconds=$storm_seconds"
  if [ "$storm_records" = 1 ] && [ "$storm_state" = open ] && [ -n "$storm_issue_uid" ] && [ -n "$storm_listed_at" ]; then
    pass "$1: the recorded storm warning $storm_uid is open, holds the issue $storm_issue_uid and is listed at $storm_listed_at"
  else
    fail "$1: $storm_records recorded storm warning(s): state '$storm_state', issue '$storm_issue_uid', listedAt '$storm_listed_at'"
  fi
  case $storm_seconds in
    '' | *[!0-9]*) fail "$1: the seconds from the sample's load to the listing could not be read ('$storm_seconds')" ;;
    *)
      if [ "$storm_seconds" -le 120 ]; then
        pass "$1: listed $storm_seconds s after the sample's rows were created (at most 120)"
      else
        fail "$1: listed $storm_seconds s after the sample's rows were created (over 120)"
      fi
      ;;
  esac
  if [ -z "${2:-}" ]; then
    fail "$1: the capture instant could not be read, so listedAt cannot be compared with it"
  else
    # Both instants are ISO 8601 UTC with a Z: the first 19 characters compare as text.
    local la ca
    la=$(printf '%.19s' "$storm_listed_at")
    ca=$(printf '%.19s' "$2")
    if [ -n "$storm_listed_at" ] && { [ "$la" \< "$ca" ] || [ "$la" = "$ca" ]; }; then
      pass "$1: listedAt $storm_listed_at is at or before the capture $2"
    else
      fail "$1: listedAt '$storm_listed_at' is not at or before the capture '$2'"
    fi
  fi
}
