# --changes  runs only the change item's tier, on a copy of the tree (<tree>-changes) into which it writes probes at run time (a head
#         object OcuZzHead that carries the head of a candidate list; two install-time commands, ZzWrite of order 1, which writes
#         an open candidate through the data API, and ZzList of order 2, which lists it; four press commands, ZzApplied, ZzRefused,
#         ZzFailed and ZzAction; and a test area zz-press whose routes press them through the press helper and answer from the press
#         record; nothing of them is committed), and a stack that ci/stack.sh starts from the copy and the tier always removes. It
#         checks the install (the STEP lines of the step after the install in the container's log: the change item started, the
#         four install-time commands sent in order (OcuDocket.Flow.Recompute, ZzWrite, OcuDocket.Flow.Reconcile, ZzList), every candidate listed, and the KPI
#         reader started; one job of OcuDocket Changes and two of OcuDocket Kpi Reader after the capture's restart; the 14 items of
#         the production, seven of them OcuDocket's, OcuDocket Kpi Gate and OcuDocket Kpi Reader by name among them; the step recorded passed for this install; the roles OcuDocket_App with %DB_SC:RW,
#         OcuDocket_Screen with %DB_SC:R and OcuDocket_User unchanged; /ocudocket/ served under OcuDocket_Screen), the presses over
#         HTTP as sam (applied: 200 from the record with Who Sam and the channel, the state version's change part plus 1; the
#         channel values screen, mcp, bogus and none; an account made with no full name shows its name; a refused press answers 409
#         not-open, is recorded refused and is not counted; a failed press answers 500 internal with no failure text, is recorded
#         failed and counted; an applied action sets the action flag, a refused one leaves it), startsFreshAt (null with nothing
#         counted, the earlier of the latest press plus 5 minutes and the first plus 30, a cap of 1 minute, null with the demo
#         setting off), that the API's process can read neither the service credential nor the security tables, WaitListed (a confirmed
#         candidate not listed, an open candidate not listed, a failed candidate: the plain stop messages), and a restore (one job,
#         the counted times, the action flag and the press rows gone, startsFreshAt null with the demo setting on again, a press
#         applies). It prints changes_seconds= and press_seconds=.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname="changes$$"
  ctree="$tree-changes"
  changes_cleanup() {
    bash "$stack" down --name "$sname" >/dev/null 2>&1
    [ -z "$ctree" ] || rm -rf "$ctree"
  }
  trap 'changes_cleanup; cleanup' EXIT
  user=sam
  pw=ocudocket

  # The probes: written into the copy at run time, never committed. A head object, two install-time commands (one writes an open
  # candidate, the next lists it), four press commands and a test area whose routes press them.
  down_tree "$ctree"
  rm -rf "$ctree"
  cp -R "$tree" "$ctree" && rm -f "$ctree/.env"
  mkdir -p "$ctree/src/OcuDocket/Test/Ops" "$ctree/src/OcuDocket/Test/Flow" "$ctree/src/OcuDocket/Test/Api"
  write_press_probes "$ctree"
  cat > "$ctree/src/OcuDocket/Test/Ops/ZzHead.cls" <<'EOF'
/// A probe of the changes tier, written at run time: a custom object that carries the head of a candidate list.
Class OcuDocket.Test.Ops.ZzHead Extends OcuDocket.Ops.CustomObjectDeclaration
{

Parameter Step = "0";

Parameter ObjectName = "OcuZzHead";

Parameter Description = "Probe head object of the changes tier";

Parameter CarriesHead = 1;

XData Attributes [ MimeType = application/json ]
{
[
  {"name": "kind", "dataType": "String", "maxLength": 32, "required": 0, "description": "The kind"},
  {"name": "subject", "dataType": "String", "maxLength": 64, "required": 0, "description": "The subject"},
  {"name": "state", "dataType": "String", "maxLength": 16, "required": 0, "description": "The state"},
  {"name": "issueUid", "dataType": "String", "maxLength": 64, "required": 0, "description": "The issue"},
  {"name": "listedAt", "dataType": "String", "maxLength": 32, "required": 0, "description": "When it was listed"}
]
}

}
EOF
  cat > "$ctree/src/OcuDocket/Test/Flow/ZzWrite.cls" <<'EOF'
/// A probe of the changes tier, written at run time: the first install-time command. It writes one open candidate through the
/// data API, from the change item's job, and is safe to repeat.
Class OcuDocket.Test.Flow.ZzWrite Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Parameter InstallOrder = 1;

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Set path = ##class(OcuDocket.Product.DataApi).PathOf("OcuZzHead")
    Set sc = ##class(OcuDocket.Product.DataApi).Get(path, "zz-head-1", .record)
    If $$$ISOK(sc) Quit $$$OK
    If ##class(OcuDocket.Api.CodedError).CodeOf(sc) '= "not-found" Quit sc
    Set record = {}
    Do record.%Set("uid", "zz-head-1", "string")
    Do record.%Set("kind", "zz-kind", "string")
    Do record.%Set("subject", "zz-subject", "string")
    Do record.%Set("state", "open", "string")
    Quit ##class(OcuDocket.Product.DataApi).Create(path, record, .reply)
}

}
EOF
  cat > "$ctree/src/OcuDocket/Test/Flow/ZzList.cls" <<'EOF'
/// A probe of the changes tier, written at run time: the second install-time command. It lists the open candidate that the first
/// wrote.
Class OcuDocket.Test.Flow.ZzList Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Parameter InstallOrder = 2;

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Set changes = {}
    Do changes.%Set("listedAt", "2026-12-02T00:00:00Z", "string")
    Quit ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf("OcuZzHead"), "zz-head-1", changes)
}

}
EOF
  cat > "$ctree/src/OcuDocket/Test/Flow/ZzRefused.cls" <<'EOF'
/// A probe of the changes tier, written at run time: a press that is refused with not-open.
Class OcuDocket.Test.Flow.ZzRefused Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 1
    Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
}

}
EOF
  cat > "$ctree/src/OcuDocket/Test/Flow/ZzFailed.cls" <<'EOF'
/// A probe of the changes tier, written at run time: a press that fails with a text that must never reach a caller.
Class OcuDocket.Test.Flow.ZzFailed Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 1
    Quit $$$ERROR($$$GeneralError, "ZZ-SECRET-FAILURE-TEXT")
}

}
EOF
  cat > "$ctree/src/OcuDocket/Test/Flow/ZzAction.cls" <<'EOF'
/// A probe of the changes tier, written at run time: a press of an action; with Refuse it is refused with not-open.
Class OcuDocket.Test.Flow.ZzAction Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Parameter Action = 1;

Property Refuse As %Boolean;

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 1
    If ..Refuse Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
    Quit $$$OK
}

}
EOF

  # changes_lines: runs the lines on stdin in an IRIS session in SC, then Halt, and prints the RES lines.
  changes_lines() { session_lines "$sdir" SC; }
  # press_post <route> <header value or empty> <user> <password>: POSTs the route as that account; the status code is in pcode,
  # the answer in $scratch/press.json.
  press_post() {
    if [ -n "$2" ]; then
      pcode=$(curl -s -o "$scratch/press.json" -m 150 -w '%{http_code}' -X POST -u "$3:$4" -H "X-OcuDocket-Channel: $2" "$surl/v1/zz-press/$1")
    else
      pcode=$(curl -s -o "$scratch/press.json" -m 150 -w '%{http_code}' -X POST -u "$3:$4" "$surl/v1/zz-press/$1")
    fi
  }
  # change_part: the change part of the state version, from the status call.
  change_part() {
    curl -s -o "$scratch/cs.json" -m 20 -u "$user:$pw" "$surl/v1/status"
    json "$scratch/cs.json" 'j["data"]["stateVersion"].split("-")[1]'
  }
  # counts_lines: the counting press times, the action flag and the press rows, as RES lines.
  counts_lines() {
    changes_lines <<'EOF'
Write !,"RES first ",##class(OcuDocket.Store.State).FirstPressAt()
Write !,"RES latest ",##class(OcuDocket.Store.State).LatestPressAt()
Write !,"RES action ",##class(OcuDocket.Store.State).ActionApplied()
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM OcuDocket_Store.Press") Do r.%Next() Write !,"RES rows ",r.n
EOF
  }
  # last_press: the newest press record, as RES lines.
  last_press() {
    changes_lines <<'EOF'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 Who, Channel, Command, Outcome, Code, EndedAt FROM OcuDocket_Store.Press ORDER BY ID DESC") Do r.%Next()
Write !,"RES last ",r.Who,"|",r.Channel,"|",r.Command,"|",r.Outcome,"|",r.Code,"|",$Select(r.EndedAt'="":"ended",1:"open")
EOF
  }
  # jobs_count: how many jobs OcuDocket Changes has.
  jobs_count() {
    changes_lines <<'EOF' | sed -n 's/^RES jobs //p' | head -n 1
Set r=##class(%ResultSet).%New("Ens.Util.Statistics:EnumerateJobStatus")
Do r.Execute("OcuDocket Changes") Set n=0 While r.Next() { Set n=n+1 }
Write !,"RES jobs ",n
EOF
  }
  # reader_jobs_count: how many jobs OcuDocket Kpi Reader has.
  reader_jobs_count() {
    changes_lines <<'EOF' | sed -n 's/^RES readerjobs //p' | head -n 1
Set r=##class(%ResultSet).%New("Ens.Util.Statistics:EnumerateJobStatus")
Do r.Execute("OcuDocket Kpi Reader") Set n=0 While r.Next() { Set n=n+1 }
Write !,"RES readerjobs ",n
EOF
  }
  # instant_plus <iso instant> <minutes>: the instant that many minutes later, ISO 8601 UTC with Z.
  instant_plus() {
    python3 - "$1" "$2" <<'PY'
import datetime, sys
t = datetime.datetime.strptime(sys.argv[1], "%Y-%m-%dT%H:%M:%SZ") + datetime.timedelta(minutes=int(sys.argv[2]))
print(t.strftime("%Y-%m-%dT%H:%M:%SZ"))
PY
  }
  # earlier <a> <b>: the earlier of two ISO instants.
  earlier() { if [ "$1" \< "$2" ]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
  # starts_fresh: the startsFreshAt of the status call, or null.
  starts_fresh() {
    curl -s -o "$scratch/sf.json" -m 20 -u "$user:$pw" "$surl/v1/status"
    json "$scratch/sf.json" 'j["data"]["startsFreshAt"]'
  }

  changes_t0=$SECONDS
  t0=$SECONDS
  up_out=$(bash "$stack" up --name "$sname" --from "$ctree" 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$surl" ]; then
    pass "changes stack: up from the tree copy with the probes ($((SECONDS - t0)) s)"
  else
    fail "changes stack: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    exit 1
  fi

  # The install's STEP lines: the item started, the recompute, ZzWrite, the reconcile and ZzList sent in order, and the wait for the candidates passed.
  install_log=$(in_tree "$sdir" cat /durable/ocudocket/log | tr -d '\r')
  steps=$(printf '%s\n' "$install_log" | grep -oE 'STEP (changes|install-commands|listed|after-install) .*' | tr '\n' '|')
  want='STEP changes started|STEP install-commands sent OcuDocket.Flow.Recompute applied|STEP install-commands sent OcuDocket.Test.Flow.ZzWrite applied|STEP install-commands sent OcuDocket.Flow.Reconcile applied|STEP install-commands sent OcuDocket.Test.Flow.ZzList applied|STEP listed every candidate is listed|'
  if [ "$steps" = "$want" ]; then
    pass "install: the change item started, the recompute, ZzWrite, the reconcile then ZzList were sent and applied, and every candidate is listed"
  else
    fail "install: the STEP lines are: $steps"
  fi

  # The item and its one job, the fourteen items and the roles, after the capture's restart.
  state=$(changes_lines <<'EOF'
Set p=##class(Ens.Config.Production).%OpenId("SC.Core.BP.SCDefaultProduction")
Write !,"RES items ",p.Items.Count()
Set n=0 For i=1:1:p.Items.Count() { If p.Items.GetAt(i).Name["OcuDocket" Set n=n+1 }
Write !,"RES ours ",n
Write !,"RES kpinamed ",$IsObject(p.FindItemByConfigName("OcuDocket Kpi Gate")),$IsObject(p.FindItemByConfigName("OcuDocket Kpi Reader"))
Write !,"RES recorded ",$Get(^OcuDocket.Config("afterInstall")),"|",$Get(^OcuDocket.Config("afterInstall","for"))=##class(OcuDocket.Core.Config).InstallEnded()
Write !,"RES fullname ",##class(OcuDocket.Core.Config).FullName("sam")
Write !,"RES polls ",$Data(^OcuDocket.Config("afterInstall","polls"))
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM SC_Data.OcuZzHead WHERE uid = 'zz-head-1' AND listedAt = '2026-12-02T00:00:00Z'") Do r.%Next() Write !,"RES listed ",r.n
Zn "%SYS"
Do ##class(Security.Roles).Get("OcuDocket_App",.a) Write !,"RES app ",a("Resources")
Do ##class(Security.Roles).Get("OcuDocket_Screen",.s) Write !,"RES screen ",s("Resources")
Do ##class(Security.Roles).Get("OcuDocket_User",.u) Write !,"RES user ",u("Resources")
Do ##class(Security.Applications).Get("/ocudocket",.w) Write !,"RES screenapp ",w("MatchRoles")
Do ##class(Security.Applications).Get("/ocudocket/api",.v) Write !,"RES apiapp ",v("MatchRoles")
EOF
)
  jobs=""
  for tries in $(seq 1 60); do
    jobs=$(jobs_count)
    [ "$jobs" = 1 ] && break
    sleep 1
  done
  if [ "$jobs" = 1 ]; then pass "install: OcuDocket Changes has one job, after the capture's restart"; else fail "install: OcuDocket Changes has $jobs jobs"; fi
  readerjobs=""
  for tries in $(seq 1 60); do
    readerjobs=$(reader_jobs_count)
    [ "$readerjobs" = 2 ] && break
    sleep 1
  done
  if [ "$readerjobs" = 2 ]; then pass "install: OcuDocket Kpi Reader has two jobs, after the capture's restart"; else fail "install: OcuDocket Kpi Reader has '$readerjobs' jobs"; fi
  if printf '%s\n' "$install_log" | grep -q 'STEP kpi-reader started'; then
    pass "install: the step after the install started the KPI reader"
  else
    fail "install: the log holds no STEP kpi-reader started line"
  fi
  if printf '%s\n' "$state" | grep -qx 'RES items 14' && printf '%s\n' "$state" | grep -qx 'RES ours 7' && printf '%s\n' "$state" | grep -qx 'RES kpinamed 11'; then
    pass "install: the production holds 14 items, seven of them OcuDocket Changes, Gate, Kpi Gate, Kpi Reader, Analysis, Reconciler and Workflow (the two KPI items found by name)"
  else
    fail "install: the production items are (14, 7 and both KPI items by name are wanted): $(printf '%s\n' "$state" | grep -E 'RES (items|ours|kpinamed)' | tr '\n' ' ')"
  fi
  if printf '%s\n' "$state" | grep -qx 'RES recorded passed|1' && printf '%s\n' "$state" | grep -qx 'RES listed 1'; then
    pass "install: the step after the install is recorded passed for this install, and ZzWrite (run as _Ensemble) wrote the candidate that ZzList listed"
  else
    fail "install: the record and the candidate read: $(printf '%s\n' "$state" | grep -E 'RES (recorded|listed)' | tr '\n' ' ')"
  fi
  if printf '%s\n' "$state" | grep -qx 'RES fullname Sam' && printf '%s\n' "$state" | grep -qx 'RES polls 0'; then
    pass "install: the installer recorded the full name Sam for sam, and no job of the package manager's path ran on the Docker path"
  else
    fail "install: the full name record and the job's poll record read: $(printf '%s\n' "$state" | grep -E 'RES (fullname|polls)' | tr '\n' ' ')"
  fi
  if printf '%s\n' "$state" | grep -qx 'RES app %DB_SC:RW' && printf '%s\n' "$state" | grep -qx 'RES screen %DB_SC:R' && printf '%s\n' "$state" | grep -qx 'RES user %Ens_Portal:U,OcuDocket_Api:U' \
    && printf '%s\n' "$state" | grep -qx 'RES screenapp :OcuDocket_Screen' && printf '%s\n' "$state" | grep -qx 'RES apiapp :OcuDocket_App'; then
    pass "roles: OcuDocket_App holds %DB_SC:RW, OcuDocket_Screen %DB_SC:R, OcuDocket_User only %Ens_Portal:U and OcuDocket_Api:U; /ocudocket runs as OcuDocket_Screen"
  else
    fail "roles: $(printf '%s\n' "$state" | grep -E 'RES (app|screen|user|screenapp|apiapp) ' | tr '\n' ' ')"
  fi
  screen_code=$(curl -s -o /dev/null -m 20 -w '%{http_code}' "${surl%/api}/")
  if [ "$screen_code" = 200 ]; then pass "screen: /ocudocket/ answers 200 under OcuDocket_Screen"; else fail "screen: /ocudocket/ answers $screen_code"; fi

  # Nothing due: the demo setting on and nothing counted.
  changes_lines >/dev/null <<'EOF'
Set ^OcuDocket.Config("demo")=1,^OcuDocket.Config("freshAfter")=5,^OcuDocket.Config("freshCap")=30
EOF
  sf=$(starts_fresh)
  if [ "$sf" = null ]; then pass "nothing due: the demo setting on and nothing counted, startsFreshAt is null"; else fail "nothing due: startsFreshAt is $sf"; fi

  # Press applied, over HTTP, as sam, with the screen's channel.
  before=$(change_part)
  press_t0=$(python3 -c 'import time; print(time.time())')
  press_post applied screen "$user" "$pw"
  press_t1=$(python3 -c 'import time; print(time.time())')
  after=$(change_part)
  press_seconds=$(python3 -c "print(round($press_t1 - $press_t0, 2))")
  restson='{"uid":"zz-1","amountShown":"5"}'
  if [ "$pcode" = 200 ] && [ "$(json "$scratch/press.json" 'j["data"]["who"]')" = Sam ] && [ "$(json "$scratch/press.json" 'j["data"]["channel"]')" = screen ] \
    && [ "$(json "$scratch/press.json" 'j["data"]["command"]')" = OcuDocket.Test.Flow.ZzApplied ] && [ "$(json "$scratch/press.json" 'j["data"]["restsOn"]')" = "$restson" ] \
    && [ "$(json "$scratch/press.json" 'j["data"]["statedEffect"]')" = "Zz stated effect" ] && [ "$(json "$scratch/press.json" 'j["data"]["outcome"]')" = applied ]; then
    pass "press applied: 200 from the record (Who Sam, Channel screen, the command, what it rests on, the stated effect, applied), and the command saw its own record ($press_seconds s)"
  else
    fail "press applied: $pcode $(head -c 300 "$scratch/press.json")"
  fi
  if [ "$after" = "$(plus1 "$before")" ]; then pass "press applied: the change part of the state version moved by one ($before to $after)"; else fail "press applied: the change part went from $before to $after"; fi

  # Channel values.
  channels=""
  for h in mcp bogus ""; do
    press_post applied "$h" "$user" "$pw"
    channels="$channels$(json "$scratch/press.json" 'j["data"]["channel"]'),"
  done
  if [ "$channels" = "mcp,API,API," ]; then pass "channel: the header mcp gives mcp, bogus gives API, and no header gives API"; else fail "channel: the three presses read $channels"; fi

  # Who without a full name: an account the installer makes with an empty full name shows its own name.
  zzpw="Zz-$(date +%s)-$$-Ab1"
  made=$(changes_lines <<EOF
Write !,"RES made ",##class(OcuDocket.Ops.Installer).EnsureAccount("ocdzzpress","$zzpw","OcuDocket_User","","OcuDocket_User")
EOF
)
  press_post applied "" ocdzzpress "$zzpw"
  if [ "$made" = "RES made 1" ] && [ "$pcode" = 200 ] && [ "$(json "$scratch/press.json" 'j["data"]["who"]')" = ocdzzpress ]; then
    pass "who: an account made with an empty full name shows its account name"
  else
    fail "who: $made, then $pcode $(head -c 200 "$scratch/press.json")"
  fi

  # Who comes from the security tables through the gate: with the installer's record of the full name gone, it is still Sam.
  changes_lines >/dev/null <<'EOF2'
Kill ^OcuDocket.Config("fullName")
EOF2
  press_post applied "" "$user" "$pw"
  if [ "$pcode" = 200 ] && [ "$(json "$scratch/press.json" 'j["data"]["who"]')" = Sam ]; then
    pass "who: with the installer's record of the full name gone, Who is still Sam: the change item read it from the security tables"
  else
    fail "who: without the record, $pcode $(head -c 200 "$scratch/press.json")"
  fi

  # Not open: refused 409 with the code, the record refused, the change part unchanged, and not counted.
  counts_before=$(counts_lines)
  before=$(change_part)
  sleep 2
  press_post refused screen "$user" "$pw"
  after=$(change_part)
  counts_after=$(counts_lines)
  last=$(last_press)
  if [ "$pcode" = 409 ] && [ "$(json "$scratch/press.json" 'j["code"]')" = not-open ] && [ "$last" = "RES last Sam|screen|OcuDocket.Test.Flow.ZzRefused|refused|not-open|ended" ]; then
    pass "not open: 409 not-open, and the record says refused with not-open"
  else
    fail "not open: $pcode $(head -c 200 "$scratch/press.json"), the record: $last"
  fi
  if [ "$before" = "$after" ] && [ "$(printf '%s\n' "$counts_before" | grep -E '^RES (first|latest) ')" = "$(printf '%s\n' "$counts_after" | grep -E '^RES (first|latest) ')" ]; then
    pass "not open: the change part stayed at $after and the press was not counted"
  else
    fail "not open: the change part went from $before to $after; counted before: $(printf '%s\n' "$counts_before" | tr '\n' ' ') after: $(printf '%s\n' "$counts_after" | tr '\n' ' ')"
  fi

  # Failed: 500 internal with no failure text, the record failed, and counted.
  latest_before=$(printf '%s\n' "$counts_after" | sed -n 's/^RES latest //p')
  sleep 2
  press_post failed screen "$user" "$pw"
  last=$(last_press)
  counts_failed=$(counts_lines)
  latest_after=$(printf '%s\n' "$counts_failed" | sed -n 's/^RES latest //p')
  if [ "$pcode" = 500 ] && [ "$(json "$scratch/press.json" 'j["code"]')" = internal ] && ! grep -q 'ZZ-SECRET' "$scratch/press.json" && [ "$last" = "RES last Sam|screen|OcuDocket.Test.Flow.ZzFailed|failed||ended" ]; then
    pass "failed: 500 internal with no failure text, and the record says failed"
  else
    fail "failed: $pcode $(head -c 200 "$scratch/press.json"), the record: $last"
  fi
  if [ -n "$latest_after" ] && [ "$latest_after" \> "$latest_before" ]; then
    pass "failed: the press was counted (the latest press time moved from $latest_before to $latest_after)"
  else
    fail "failed: the latest press time was '$latest_before' and is '$latest_after'"
  fi

  # Action applied: a refused action leaves the flag as it was, an applied one sets it.
  press_post action-refused screen "$user" "$pw"
  refused_action=$pcode
  flag_after_refused=$(counts_lines | sed -n 's/^RES action //p')
  press_post action screen "$user" "$pw"
  flag_after_applied=$(counts_lines | sed -n 's/^RES action //p')
  if [ "$refused_action" = 409 ] && [ "$flag_after_refused" = 0 ] && [ "$pcode" = 200 ] && [ "$flag_after_applied" = 1 ]; then
    pass "action applied: a refused action leaves the flag at 0, an applied one sets it to 1"
  else
    fail "action applied: refused $refused_action flag $flag_after_refused, applied $pcode flag $flag_after_applied"
  fi

  # Starts fresh: the earlier of latest + 5 minutes and first + 30 minutes; a cap of 1 makes the cap branch win; demo 0 is null.
  counted=$(counts_lines)
  first=$(printf '%s\n' "$counted" | sed -n 's/^RES first //p')
  latest=$(printf '%s\n' "$counted" | sed -n 's/^RES latest //p')
  expect_after=$(instant_plus "$latest" 5)
  expect_cap=$(instant_plus "$first" 30)
  expect=$(earlier "$expect_after" "$expect_cap")
  sf=$(starts_fresh)
  if [ "$sf" = "$expect" ]; then pass "starts fresh: startsFreshAt is $sf, the earlier of the latest counted press plus 5 minutes and the first plus 30"; else fail "starts fresh: startsFreshAt is $sf, expected $expect (first $first, latest $latest)"; fi
  changes_lines >/dev/null <<'EOF'
Set ^OcuDocket.Config("freshCap")=1
EOF
  expect=$(instant_plus "$first" 1)
  sf=$(starts_fresh)
  if [ "$sf" = "$expect" ]; then pass "starts fresh: with a cap of 1 minute the cap branch wins ($sf)"; else fail "starts fresh: with a cap of 1 minute startsFreshAt is $sf, expected $expect"; fi
  changes_lines >/dev/null <<'EOF'
Set ^OcuDocket.Config("demo")=0
EOF
  sf=$(starts_fresh)
  if [ "$sf" = null ]; then pass "nothing due: the demo setting off with presses counted, startsFreshAt is null"; else fail "nothing due: with the demo setting off startsFreshAt is $sf"; fi

  # The credential and the security tables are out of reach of the API's process; the change item's job read the credential.
  curl -s -o "$scratch/cred.json" -m 20 -u "$user:$pw" "$surl/v1/zz-press/credential"
  curl -s -o "$scratch/sec.json" -m 20 -u "$user:$pw" "$surl/v1/zz-press/security"
  if [ "$(json "$scratch/cred.json" 'j["data"]["ok"]')" = 0 ]; then pass "credential: the API's process cannot read the service credential"; else fail "credential: $(head -c 200 "$scratch/cred.json")"; fi
  if [ "$(json "$scratch/sec.json" 'j["data"]["ok"]')" = 0 ]; then pass "security: the API's process cannot read the security tables"; else fail "security: $(head -c 200 "$scratch/sec.json")"; fi

  # Candidate failed and not listed, through WaitListed in a session.
  waited=$(changes_lines <<'EOF'
Set path=##class(OcuDocket.Product.DataApi).PathOf("OcuZzHead")
Set rec={} Do rec.%Set("uid","zz-head-confirmed","string") Do rec.%Set("state","confirmed","string")
Write !,"RES create-confirmed ",$SYSTEM.Status.IsOK(##class(OcuDocket.Product.DataApi).Create(path,rec,.reply))
Set sc=##class(OcuDocket.Ops.AfterInstall).WaitListed(5,.rep)
Write !,"RES confirmed ",$SYSTEM.Status.IsOK(sc),"|",$SYSTEM.Status.GetOneStatusText(sc)
Set chg={} Do chg.%Set("listedAt","2026-12-02T00:00:01Z","string")
Write !,"RES list-confirmed ",$SYSTEM.Status.IsOK(##class(OcuDocket.Product.DataApi).Update(path,"zz-head-confirmed",chg))
Set rec={} Do rec.%Set("uid","zz-head-open","string") Do rec.%Set("state","open","string")
Write !,"RES create-open ",$SYSTEM.Status.IsOK(##class(OcuDocket.Product.DataApi).Create(path,rec,.reply))
Set sc=##class(OcuDocket.Ops.AfterInstall).WaitListed(5,.rep)
Write !,"RES notlisted ",$SYSTEM.Status.IsOK(sc),"|",$SYSTEM.Status.GetOneStatusText(sc)
Set rec={} Do rec.%Set("uid","zz-head-failed","string") Do rec.%Set("state","failed","string")
Write !,"RES create-failed ",$SYSTEM.Status.IsOK(##class(OcuDocket.Product.DataApi).Create(path,rec,.reply))
Set sc=##class(OcuDocket.Ops.AfterInstall).WaitListed(5,.rep)
Write !,"RES failed ",$SYSTEM.Status.IsOK(sc),"|",$SYSTEM.Status.GetOneStatusText(sc)
EOF
)
  if printf '%s\n' "$waited" | grep -qx 'RES confirmed 0|OcuDocket was not installed: a candidate of OcuZzHead was not listed within 5 seconds. Start again on a new volume.' \
    && printf '%s\n' "$waited" | grep -qx 'RES list-confirmed 1'; then
    pass "not listed: a confirmed candidate with no listedAt also stops WaitListed, naming OcuZzHead and the 5 seconds"
  else
    fail "not listed, confirmed: $(printf '%s\n' "$waited" | grep -E 'RES (create-confirmed|confirmed|list-confirmed)')"
  fi
  if printf '%s\n' "$waited" | grep -qx 'RES notlisted 0|OcuDocket was not installed: a candidate of OcuZzHead was not listed within 5 seconds. Start again on a new volume.'; then
    pass "not listed: WaitListed stops naming OcuZzHead and the 5 seconds, and says to start again on a new volume"
  else
    fail "not listed: $(printf '%s\n' "$waited" | grep -E 'RES (create-open|notlisted)')"
  fi
  if printf '%s\n' "$waited" | grep -qx 'RES failed 0|OcuDocket was not installed: a candidate of OcuZzHead failed while the install waited for every candidate to be listed. Start again on a new volume.'; then
    pass "candidate failed: WaitListed stops naming OcuZzHead and the check, and says to start again on a new volume"
  else
    fail "candidate failed: $(printf '%s\n' "$waited" | grep -E 'RES (create-failed|failed)')"
  fi

  # Restore: one job, the counted times, the action flag and the press rows gone, nothing due, and a press applies again.
  bash "$stack" restore --name "$sname" >/dev/null 2>&1
  restore_rc=$?
  if [ "$restore_rc" -eq 0 ] && wait_status "$surl" "$user" "$pw" 60; then
    jobs=""
    for tries in $(seq 1 60); do
      jobs=$(jobs_count)
      [ "$jobs" = 1 ] && break
      sleep 1
    done
    if [ "$jobs" = 1 ]; then pass "restore: OcuDocket Changes has one job"; else fail "restore: OcuDocket Changes has '$jobs' jobs"; fi
    counted=$(counts_lines)
    if printf '%s\n' "$counted" | grep -qx 'RES first ' && printf '%s\n' "$counted" | grep -qx 'RES latest ' && printf '%s\n' "$counted" | grep -qx 'RES action 0' && printf '%s\n' "$counted" | grep -qx 'RES rows 0'; then
      pass "restore: the counted times, the action flag and the press rows are gone"
    else
      fail "restore: $(printf '%s\n' "$counted" | tr '\n' ' ')"
    fi
    # The restore brought back the saved copy's demo setting (off); with it on again, nothing counted is still nothing due.
    changes_lines >/dev/null <<'EOF'
Set ^OcuDocket.Config("demo")=1,^OcuDocket.Config("freshAfter")=5,^OcuDocket.Config("freshCap")=30
EOF
    sf=$(starts_fresh)
    if [ "$sf" = null ] && [ "$(change_part)" = 0 ]; then pass "restore: with the demo setting on, startsFreshAt is null and the change part is 0"; else fail "restore: startsFreshAt is $sf, the change part $(change_part)"; fi
    press_post applied "" "$user" "$pw"
    if [ "$pcode" = 200 ] && [ "$(json "$scratch/press.json" 'j["data"]["outcome"]')" = applied ]; then pass "restore: a press applies on the restored instance"; else fail "restore: a press answered $pcode $(head -c 200 "$scratch/press.json")"; fi
  else
    fail "restore: ci/stack.sh restore ended with $restore_rc, or the status call does not answer"
  fi

  changes_seconds=$((SECONDS - changes_t0))
  bash "$stack" down --name "$sname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$sname" 'index($1, n)' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "down: the changes stack is removed"; else fail "down: the changes stack is still there ($left projects)"; fi
  echo "changes_seconds=$changes_seconds"
  echo "press_seconds=$press_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo "### Changes tier"
      echo ""
      echo "- changes_seconds=$changes_seconds"
      echo "- press_seconds=$press_seconds"
    } >> "$GITHUB_STEP_SUMMARY"
  fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
