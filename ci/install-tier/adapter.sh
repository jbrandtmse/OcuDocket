# --adapter  runs only the product adapter's tier, on a copy of the tree (<tree>-adapter) into which it writes probe declarations
#         at run time (a custom object OcuZzSeed with one attribute, and a seed of it from a file of three records; nothing of
#         them is committed), and a stack that ci/stack.sh starts from the copy and the tier always removes. It checks the install
#         (SC_Data.OcuSetting holds one record, minimum-days, 21; the service account holds exactly SC_SC_API_CRUD and
#         SC_SC_API_Analytics and the credential exists; IRIS BI is on for /csp/sc; OcuDocket_User holds %Ens_Portal:U; the data
#         model's write answers 403 for the service account), the seed (OcuZzSeed holds the file's three uids), the dashboards (an
#         account that holds only OcuDocket_User signs in to the portal's page, opens the user portal home and the dashboard viewer,
#         is refused 403 by the Analyzer, the Architect, the production configuration, the credentials page, the users page and
#         the roles page, and signs out, after which the page asks for a sign-in again), a repeat (the recorded dataset set to a
#         decoy, zz-recorded, and minimum-days set to 14, and Installer.Install() run again: it returns 1 and the recorded dataset is
#         the configured one, supplied (R-1); still 14 in one record, the same seed, the third role gone again; the service
#         credential signed in before the repeat, and the repeat kept it: the service account's password change time is the same
#         and a read through the data API with the credential answers), a repeat after the account's password was made another (the
#         stored credential is refused, so the repeat rotates: the change time moves and the read answers), a refused repeat (a session whose
#         process has OCUDOCKET_DATASET=zz-refused, so the gate refuses, inside TSTART: Install() fails with the gate's message, the record
#         already says zz-refused inside the transaction, and after TROLLBACK it says supplied again with the earlier install still
#         recorded as ended, minimum-days 14, the same seed, the roles, and the service credential still reading through the data API;
#         E-90, DW-76), a partial seed (zz-seed-1 given another label and zz-seed-3 deleted through the data API: Install() stops with the
#         seed's message, which names OcuZzSeed, its 2 records and the file's 3, carries no remains sentence, and creates nothing, so the
#         seed is zz-seed-1 and zz-seed-2; with the label put back, Install() returns 1, creates zz-seed-3 only and the seed is the
#         three records again; Story 2.9), a first install refused (the record that an install ended removed, and a restore after each case; QA, DW-123:
#         after the declarations began with OcuDocket's account, the stop ends with the remains sentence naming ocudocket_service and the
#         custom objects and the clean-up removes the account; after they began with another's account of that name, and at a gate with
#         OcuDocket's account present, the stop carries no remains sentence; the tree copy also holds the figure probe zz-figures, so that
#         a first install of an instance that holds data passes the figures gate), a restore (21 and the seed are back) and a reload (the seed is still three rows). It prints
#         adapter_seconds= and reload_seconds=.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname="adapter$$"
  atree="$tree-adapter"
  adapter_cleanup() {
    bash "$stack" down --name "$sname" >/dev/null 2>&1
    [ -z "$atree" ] || rm -rf "$atree"
  }
  trap 'adapter_cleanup; cleanup' EXIT
  user=sam
  pw=ocudocket

  # The probes: written into the copy at run time, never committed. A custom object with one attribute, and a seed of three
  # records of that object.
  down_tree "$atree"
  rm -rf "$atree"
  cp -R "$tree" "$atree" && rm -f "$atree/.env"
  mkdir -p "$atree/src/OcuDocket/Test/Ops" "$atree/data/zz-seed"
  cat > "$atree/src/OcuDocket/Test/Ops/ZzObject.cls" <<'EOF'
/// A probe of the adapter tier, written at run time: a custom object with one attribute.
Class OcuDocket.Test.Ops.ZzObject Extends OcuDocket.Ops.CustomObjectDeclaration
{

Parameter Step = "0";

Parameter ObjectName = "OcuZzSeed";

Parameter Description = "Probe object of the adapter tier";

XData Attributes [ MimeType = application/json ]
{
[
  {"name": "zzLabel", "dataType": "String", "maxLength": 32, "required": 0, "description": "A label"}
]
}

}
EOF
  cat > "$atree/src/OcuDocket/Test/Ops/ZzSeed.cls" <<'EOF'
/// A probe of the adapter tier, written at run time: a seed of three records of the probe object.
Class OcuDocket.Test.Ops.ZzSeed Extends OcuDocket.Ops.SeedDeclaration
{

Parameter Step = "0";

Parameter ObjectName = "OcuZzSeed";

Parameter File = "zz-seed/records.json";

}
EOF
  cat > "$atree/data/zz-seed/records.json" <<'EOF'
[
  {"uid": "zz-seed-1", "zzLabel": "one"},
  {"uid": "zz-seed-2", "zzLabel": "two"},
  {"uid": "zz-seed-3", "zzLabel": "three"}
]
EOF

  # A figure probe (the test-only plug-in zz-figures and its expected file): a first install of an instance that holds data stops at the
  # figures gate when no figure is there to compare with, and the first-install cases below must reach the declarations.
  write_figures_probe "$atree" match

  # adapter_lines: runs the lines on stdin in an IRIS session in SC, then Halt, and prints the RES lines.
  adapter_lines() { session_lines "$sdir" SC; }
  # state_lines: what the install leaves: the settings, the seed, the account's roles, the credential, IRIS BI and the portal role.
  state_lines() {
    adapter_lines <<'EOF'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) n FROM SC_Data.OcuSetting") Do r.%Next() Write !,"RES settings ",r.n
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT settingValue v FROM SC_Data.OcuSetting WHERE uid = 'minimum-days'") Do r.%Next() Write !,"RES minimum-days ",r.v
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT uid FROM SC_Data.OcuZzSeed ORDER BY uid") Set n=0,l="" While r.%Next() { Set n=n+1,l=l_$Select(l="":"",1:",")_r.uid } Write !,"RES seed ",n,"|",l
Write !,"RES roles ",##class(OcuDocket.Ops.ServiceAccount).RolesHeld()
Write !,"RES credential ",##class(Ens.Config.Credentials).%ExistsId("OcuDocket Service")
Zn "%SYS"
Do ##class(Security.Applications).Get("/csp/sc",.p) Write !,"RES bi ",p("DeepSeeEnabled")
Do ##class(Security.Roles).Get("OcuDocket_User",.q) Write !,"RES portal ",q("Resources")
EOF
  }
  # roles_check <label> <state lines>: the service account holds exactly the data API's and the analytics API's roles, so never the
  # third role and never %All.
  roles_check() {
    local held
    held=$(printf '%s\n' "$2" | sed -n 's/^RES roles //p')
    case ",$held," in
      *,SC_SC_API_Datamodel_Admin,*) fail "$1: the service account still holds SC_SC_API_Datamodel_Admin" ;;
      *)
        if [ "$held" = SC_SC_API_Analytics,SC_SC_API_CRUD ]; then
          pass "$1: the service account holds exactly SC_SC_API_CRUD and SC_SC_API_Analytics"
        else
          fail "$1: the service account holds '$held'"
        fi
        ;;
    esac
  }
  # bi_page <jar> <path>: the HTTP status of a portal page, with the cookies of that jar.
  bi_page() { portal_page "$1" "$sbase" "$2"; }

  adapter_t0=$SECONDS
  t0=$SECONDS
  up_out=$(bash "$stack" up --name "$sname" --from "$atree" 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$surl" ]; then
    pass "adapter stack: up from the tree copy with the probes ($((SECONDS - t0)) s)"
  else
    fail "adapter stack: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    exit 1
  fi
  sbase="http://127.0.0.1:$sport"
  seed_uids="zz-seed-1,zz-seed-2,zz-seed-3"

  # Install: the setting, the account, IRIS BI, the portal role, the credential.
  state=$(state_lines)
  if printf '%s\n' "$state" | grep -qx 'RES settings 1' && printf '%s\n' "$state" | grep -qx 'RES minimum-days 21'; then
    pass "install: SC_Data.OcuSetting holds one record, minimum-days, with the value 21"
  else
    fail "install: the settings are: $(printf '%s\n' "$state" | grep -E 'RES (settings|minimum-days)' | tr '\n' ' ')"
  fi
  roles_check "install" "$state"
  if printf '%s\n' "$state" | grep -qx 'RES credential 1'; then pass "install: the credential OcuDocket Service exists"; else fail "install: the credential OcuDocket Service does not exist"; fi
  if printf '%s\n' "$state" | grep -qx 'RES bi 1'; then pass "install: IRIS BI is on for /csp/sc"; else fail "install: IRIS BI is not on for /csp/sc"; fi
  if printf '%s\n' "$state" | grep -qx 'RES portal %Ens_Portal:U,OcuDocket_Api:U'; then pass "install: OcuDocket_User holds %Ens_Portal:U and OcuDocket_Api:U"; else fail "install: OcuDocket_User holds $(printf '%s\n' "$state" | sed -n 's/^RES portal //p')"; fi

  # Third role gone: the data model's write is refused for the service account after the install.
  denied=$(adapter_lines <<'EOF'
Set sc=##class(OcuDocket.Product.Client).Send("POST","scmodel/v1/objects",{"objectName":"OcuZzDenied"},.r,.code)
Write !,"RES denied ",code,"|",##class(OcuDocket.Api.CodedError).CodeOf(sc)
EOF
)
  if [ "$denied" = "RES denied 403|internal" ]; then pass "install: the data model's write answers 403 for the service account, and the client says internal"; else fail "install: the data model's write answered '$denied'"; fi

  # Seed: three records, with the file's uids.
  if printf '%s\n' "$state" | grep -qxF "RES seed 3|$seed_uids"; then
    pass "seed: SC_Data.OcuZzSeed holds the file's 3 records, with its uids"
  else
    fail "seed: the object holds $(printf '%s\n' "$state" | sed -n 's/^RES seed //p')"
  fi

  # Dashboards: an account with only OcuDocket_User opens the user portal and the dashboard viewer, and no other portal page.
  jar="$scratch/jar-sam"
  portal_sign_in "$jar" "$sbase" "$user" "$pw"
  home=$(bi_page "$jar" /csp/sc/_DeepSee.UserPortal.Home.zen)
  viewer=$(bi_page "$jar" "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen")
  if [ -z "$portal_token" ] || portal_asks "$jar" "$sbase"; then home="not signed in"; fi
  if [ "$home" = 200 ] && [ "$viewer" = 200 ]; then pass "dashboards: $user opens the user portal home and the dashboard viewer (200)"; else fail "dashboards: the user portal home answers $home and the dashboard viewer $viewer"; fi
  denied_pages=""
  for page in "/csp/sc/_DeepSee.UI.Analyzer.zen?CUBE=SupplyShipmentCube.cube" /csp/sc/_DeepSee.UI.Architect.zen /csp/sc/EnsPortal.ProductionConfig.zen \
    /csp/sc/EnsPortal.Credentials.zen /csp/sys/sec/_CSP.UI.Portal.Users.zen /csp/sys/sec/_CSP.UI.Portal.Roles.zen; do
    code=$(bi_page "$jar" "$page")
    [ "$code" = 403 ] || denied_pages="$denied_pages $page=$code"
  done
  if [ -z "$denied_pages" ]; then pass "dashboards: the Analyzer, the Architect, the production configuration, the credentials page, the users page and the roles page answer 403"; else fail "dashboards: not refused:$denied_pages"; fi
  out_code=$(portal_page "$jar" "$sbase" "/csp/sc/_DeepSee.UserPortal.Home.zen?IRISLogout=end")
  if [ "$out_code" = 200 ] && portal_asks "$jar" "$sbase"; then pass "dashboards: $user signs out (200), and the next page asks for a sign-in"; else fail "dashboards: the sign-out answered $out_code, and the next page does not ask for a sign-in"; fi

  # Repeat: a changed setting stays, nothing is created, and the third role is gone again.
  # The recorded dataset is a decoy (no such folder): the gate must read the configured dataset, so the installer records the
  # configuration before the gate (R-1), and the record is the configured dataset afterwards.
  # The service account's stored credential signs in, so the repeat keeps it: the time its password was changed is the same before
  # and after (no password is printed), and a read through the data API with the credential answers after the repeat.
  repeat=$(adapter_lines <<'EOF'
Set sc=##class(OcuDocket.Product.DataApi).Update("ocusettings","minimum-days",{"settingValue":"14"})
Write !,"RES update ",$SYSTEM.Status.IsOK(sc)
Write !,"RES svcworks ",##class(OcuDocket.Ops.ServiceAccount).Works()
Zn "%SYS"
Do ##class(Security.Users).Exists("ocudocket_service",.u)
Set pcBefore=u.PasswordChangedDateTime
Zn "SC"
Set ^OcuDocket.Config("dataset")="zz-recorded"
Set sc=##class(OcuDocket.Ops.Installer).Install()
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
Write !,"RES recorded ",$Get(^OcuDocket.Config("dataset"))
Zn "%SYS"
Do ##class(Security.Users).Exists("ocudocket_service",.u)
Set pcAfter=u.PasswordChangedDateTime
Zn "SC"
Write !,"RES svckept ",(pcBefore=pcAfter)
Set sc=##class(OcuDocket.Product.DataApi).Get("ocusettings","minimum-days",.record)
Write !,"RES svcread ",$SYSTEM.Status.IsOK(sc)
EOF
)
  if printf '%s\n' "$repeat" | grep -qx 'RES update 1' && printf '%s\n' "$repeat" | grep -qx 'RES install 1|'; then
    pass "repeat: the setting was changed to 14, the recorded dataset was set to zz-recorded, and the installer ran again with no error"
  else
    fail "repeat: $repeat"
  fi
  if printf '%s\n' "$repeat" | grep -qx 'RES svcworks 1' && printf '%s\n' "$repeat" | grep -qx 'RES svckept 1' && printf '%s\n' "$repeat" | grep -qx 'RES svcread 1'; then
    pass "repeat: the service credential signed in before the repeat, the repeat kept it (the account's password change time is the same), and a read through the data API with it answers"
  else
    fail "repeat: the service credential: $(printf '%s\n' "$repeat" | grep -E '^RES svc' | tr '\n' ' ')"
  fi
  if printf '%s\n' "$repeat" | grep -qx 'RES recorded supplied'; then
    pass "repeat: the installer gated and recorded the configured dataset (supplied), not the recorded zz-recorded"
  else
    fail "repeat: the recorded dataset afterwards is: $(printf '%s\n' "$repeat" | sed -n 's/^RES recorded //p')"
  fi
  state=$(state_lines)
  if printf '%s\n' "$state" | grep -qx 'RES settings 1' && printf '%s\n' "$state" | grep -qx 'RES minimum-days 14' && printf '%s\n' "$state" | grep -qxF "RES seed 3|$seed_uids"; then
    pass "repeat: minimum-days is still 14 in one record, and the seed is the same 3 records"
  else
    fail "repeat: the state is: $(printf '%s\n' "$state" | grep -E 'RES (settings|minimum-days|seed)' | tr '\n' ' ')"
  fi
  roles_check "repeat" "$state"

  # Repeat with a refused credential: the account's password is made another, generated in the session and never printed (the
  # stored credential is then refused), and the next repeat gives the account a new password and credential: the change time moves
  # and the data API read answers again.
  refused=$(adapter_lines <<'EOF'
Set other=##class(OcuDocket.Ops.ServiceAccount).NewPassword()
Zn "%SYS"
Kill p Set p("Password")=other Write !,"RES setpw ",$SYSTEM.Status.IsOK(##class(Security.Users).Modify("ocudocket_service",.p)) Kill p,other
Do ##class(Security.Users).Exists("ocudocket_service",.u)
Set pcBefore=u.PasswordChangedDateTime
Zn "SC"
Write !,"RES svcworks ",##class(OcuDocket.Ops.ServiceAccount).Works()
Set sc=##class(OcuDocket.Ops.Installer).Install()
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
Zn "%SYS"
Do ##class(Security.Users).Exists("ocudocket_service",.u)
Set pcAfter=u.PasswordChangedDateTime
Zn "SC"
Write !,"RES svcrotated ",$Select(pcBefore=pcAfter:0,1:1)
Set sc=##class(OcuDocket.Product.DataApi).Get("ocusettings","minimum-days",.record)
Write !,"RES svcread ",$SYSTEM.Status.IsOK(sc)
EOF
)
  if printf '%s\n' "$refused" | grep -qx 'RES setpw 1' && printf '%s\n' "$refused" | grep -qx 'RES svcworks 0' && printf '%s\n' "$refused" | grep -qx 'RES install 1|' \
    && printf '%s\n' "$refused" | grep -qx 'RES svcrotated 1' && printf '%s\n' "$refused" | grep -qx 'RES svcread 1'; then
    pass "repeat: a refused service credential is rotated: the account's password change time moves, and a read through the data API with the new credential answers"
  else
    fail "repeat: the refused service credential: $(printf '%s\n' "$refused" | tr '\n' ' ' | cut -c1-300)"
  fi
  state=$(state_lines)
  roles_check "repeat after a refused credential" "$state"

  # Refused repeat (QA, DW-76): the configured dataset is a decoy (OCUDOCKET_DATASET=zz-refused, set for this session's process
  # only), so the gate refuses after Config.Record() moved the recorded dataset, inside the caller's transaction (TSTART here, as
  # IPM's load runs the installer). The call fails with a message and, inside the transaction, the record already says zz-refused
  # (the record comes before the gate); after the rollback the record is the earlier one, supplied (E-90), the earlier install is
  # still recorded as ended, minimum-days is still 14, and the service credential still reads through the data API.
  cat > "$scratch/refusal.in" <<'EOF'
Write !,"RES before ",$Get(^OcuDocket.Config("dataset"))
Write !,"RES env ",$SYSTEM.Util.GetEnviron("OCUDOCKET_DATASET")
TStart
Set sc=##class(OcuDocket.Ops.Installer).Install()
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
Write !,"RES inside ",$Get(^OcuDocket.Config("dataset")),"|",$TLevel
TRollback
Write !,"RES after ",$Get(^OcuDocket.Config("dataset")),"|",$TLevel
Write !,"RES ended ",$Length(##class(OcuDocket.Core.Config).InstallEnded())>0
Set sc=##class(OcuDocket.Product.DataApi).Get("ocusettings","minimum-days",.record)
Write !,"RES svcread ",$SYSTEM.Status.IsOK(sc)
Halt
EOF
  refusal=$(cd "$sdir" && docker compose exec -T -e OCUDOCKET_DATASET=zz-refused iris iris session IRIS -U SC <"$scratch/refusal.in" 2>&1 | tr -d '\r' | grep '^RES ')
  if printf '%s\n' "$refusal" | grep -qx 'RES before supplied' && printf '%s\n' "$refusal" | grep -qx 'RES env zz-refused'; then
    pass "refused repeat: the session's configured dataset is the decoy zz-refused, and the recorded one is supplied before the call"
  else
    fail "refused repeat: before the call: $(printf '%s\n' "$refusal" | grep -E '^RES (before|env)' | tr '\n' ' ')"
  fi
  if printf '%s\n' "$refusal" | grep '^RES install 0|' | grep -qF 'the dataset zz-refused has no readable manifest.json in its folder.'; then
    pass "refused repeat: the gate refuses the decoy and Install() returns the gate's message (the dataset zz-refused has no readable manifest.json)"
  else
    fail "refused repeat: the call answered: $(printf '%s\n' "$refusal" | grep '^RES install' | cut -c1-200)"
  fi
  if printf '%s\n' "$refusal" | grep -qx 'RES inside zz-refused|1'; then
    pass "refused repeat: inside the transaction the record already says zz-refused (the record comes before the gate)"
  else
    fail "refused repeat: inside the transaction: $(printf '%s\n' "$refusal" | sed -n 's/^RES inside //p')"
  fi
  if printf '%s\n' "$refusal" | grep -qx 'RES after supplied|0' && printf '%s\n' "$refusal" | grep -qx 'RES ended 1'; then
    pass "refused repeat: the rollback takes the new record back (supplied again, no transaction open), and the earlier install is still recorded as ended"
  else
    fail "refused repeat: after the rollback: $(printf '%s\n' "$refusal" | grep -E '^RES (after|ended)' | tr '\n' ' ')"
  fi
  if printf '%s\n' "$refusal" | grep -qx 'RES svcread 1'; then
    pass "refused repeat: a read through the data API with the stored service credential still answers"
  else
    fail "refused repeat: the data API read after the refusal: $(printf '%s\n' "$refusal" | grep '^RES svcread' | tr '\n' ' ')"
  fi
  state=$(state_lines)
  if printf '%s\n' "$state" | grep -qx 'RES settings 1' && printf '%s\n' "$state" | grep -qx 'RES minimum-days 14' && printf '%s\n' "$state" | grep -qxF "RES seed 3|$seed_uids"; then
    pass "refused repeat: minimum-days is still 14 in one record and the seed is the same 3 records"
  else
    fail "refused repeat: the state is: $(printf '%s\n' "$state" | grep -E 'RES (settings|minimum-days|seed)' | tr '\n' ' ')"
  fi
  roles_check "refused repeat" "$state"

  # The start of the remains sentence as Installer.RemainsMessage says it, up to its first comma: the rows below that expect no
  # sentence look for it, so they follow a reword and fail when the parameter cannot be read.
  remains_start=$(installer_text RemainsMessage) || remains_start=""
  remains_start=${remains_start%%,*}
  if [ -n "$remains_start" ]; then
    pass "the remains sentence's start is read from Installer.RemainsMessage: $remains_start"
  else
    fail "Installer.RemainsMessage cannot be read, so the rows that expect no remains sentence would prove nothing"
  fi

  # A seed that stopped partway (Story 2.9): zz-seed-1 holds another label than the file's and zz-seed-3 is gone, so the object holds
  # two of the file's three records and one of them is not the file's. Install() stops with the seed's message, creates nothing and,
  # as an earlier install has ended, adds no remains sentence. With the label put back the next Install() creates zz-seed-3 only
  # and returns 1 (DW-27, R-17).
  partial=$(adapter_lines <<'EOF'
Set path=##class(OcuDocket.Product.DataApi).PathOf("OcuZzSeed")
Write !,"RES changed ",$SYSTEM.Status.IsOK(##class(OcuDocket.Product.DataApi).Update(path,"zz-seed-1",{"zzLabel":"changed"}))
Write !,"RES deleted ",$SYSTEM.Status.IsOK(##class(OcuDocket.Product.DataApi).Delete(path,"zz-seed-3"))
Set sc=##class(OcuDocket.Ops.Installer).Install()
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
EOF
)
  state=$(state_lines)
  if printf '%s\n' "$partial" | grep -qx 'RES changed 1' && printf '%s\n' "$partial" | grep -qx 'RES deleted 1'; then
    pass "partial seed: zz-seed-1 is given another label and zz-seed-3 is deleted through the data API"
  else
    fail "partial seed: the set-up answered: $(printf '%s\n' "$partial" | grep -E '^RES (changed|deleted)' | tr '\n' ' ')"
  fi
  if printf '%s\n' "$partial" | grep '^RES install 0|' | grep -qF 'OcuZzSeed holds 2 records, and zz-seed/records.json holds 3.' \
    && printf '%s\n' "$partial" | grep '^RES install 0|' | grep -qF "with the file's values."; then
    pass "partial seed: a record that is not the file's stops the install with the seed's message, which names OcuZzSeed, its 2 records and the file's 3"
  else
    fail "partial seed: the call answered: $(printf '%s\n' "$partial" | grep '^RES install' | cut -c1-400)"
  fi
  if [ -z "$remains_start" ] || printf '%s\n' "$partial" | grep '^RES install' | grep -qF "$remains_start"; then
    fail "partial seed: the refused repeat carries the remains sentence"
  else
    pass "partial seed: the refused repeat carries no remains sentence"
  fi
  if printf '%s\n' "$state" | grep -qxF 'RES seed 2|zz-seed-1,zz-seed-2'; then
    pass "partial seed: the stop created nothing: the seed holds zz-seed-1 and zz-seed-2"
  else
    fail "partial seed: the seed is: $(printf '%s\n' "$state" | grep '^RES seed')"
  fi
  completed=$(adapter_lines <<'EOF'
Set path=##class(OcuDocket.Product.DataApi).PathOf("OcuZzSeed")
Write !,"RES put ",$SYSTEM.Status.IsOK(##class(OcuDocket.Product.DataApi).Update(path,"zz-seed-1",{"zzLabel":"one"}))
Set sc=##class(OcuDocket.Ops.Installer).Install()
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
Set sc=##class(OcuDocket.Product.DataApi).Get(path,"zz-seed-3",.record)
Write !,"RES third ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):record.zzLabel,1:"")
EOF
)
  state=$(state_lines)
  if printf '%s\n' "$completed" | grep -qx 'RES put 1' && printf '%s\n' "$completed" | grep -qx 'RES install 1|' && printf '%s\n' "$completed" | grep -qx 'RES third 1|three'; then
    pass "partial seed: with the label put back, Install() returns 1 and creates zz-seed-3 with the file's label"
  else
    fail "partial seed: the completing call answered: $(printf '%s\n' "$completed" | grep '^RES' | cut -c1-300 | tr '\n' ' ')"
  fi
  if printf '%s\n' "$state" | grep -qxF "RES seed 3|$seed_uids" && printf '%s\n' "$state" | grep -qx 'RES settings 1' && printf '%s\n' "$state" | grep -qx 'RES minimum-days 14'; then
    pass "partial seed: the object holds exactly the file's three records, and minimum-days is still 14 in one record"
  else
    fail "partial seed: the state is: $(printf '%s\n' "$state" | grep -E 'RES (settings|minimum-days|seed)' | tr '\n' ' ')"
  fi

  # A first install refused (QA, DW-123): the remains sentence appears only when the run reached the declaration step and the service
  # account is OcuDocket's. Each case makes this stack's instance look like one on which no install has ended (the record that the
  # installer ended is removed), runs Install(), and puts the stack back with a restore (a refused first install removes the account and
  # the copies). Remains words: the sentence as RemainsMessage says it, with the account and the custom objects of this tree's
  # declarations: OcuSetting and the probe's OcuZzSeed, in class-name order.
  remains_words=$(installer_text RemainsMessage account=ocudocket_service "objects=the custom objects OcuSetting and OcuZzSeed with their records")
  first_restore() {
    bash "$stack" restore --name "$sname" >/dev/null 2>&1
    local rc=$?
    if [ "$rc" -eq 0 ] && wait_status "$surl" "$user" "$pw" 60; then
      pass "first install $1: the stack is restored"
    else
      fail "first install $1: ci/stack.sh restore ended with $rc, or the status call does not answer"
    fi
  }

  # Declared, and the account is OcuDocket's: a seed that stopped partway (one record changed, one gone) refuses the declaration step
  # of a first install; the stop is followed by the remains sentence, and the clean-up then removes the account.
  first_ours=$(adapter_lines <<'EOF'
Kill ^OcuDocket.Config("installEnded")
Write !,"RES ended ",$Length(##class(OcuDocket.Core.Config).InstallEnded())>0
Write !,"RES ours ",##class(OcuDocket.Ops.ServiceAccount).IsOurs()
Set path=##class(OcuDocket.Product.DataApi).PathOf("OcuZzSeed")
Write !,"RES changed ",$SYSTEM.Status.IsOK(##class(OcuDocket.Product.DataApi).Update(path,"zz-seed-1",{"zzLabel":"changed"}))
Write !,"RES deleted ",$SYSTEM.Status.IsOK(##class(OcuDocket.Product.DataApi).Delete(path,"zz-seed-3"))
Set sc=##class(OcuDocket.Ops.Installer).Install()
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
Write !,"RES after ",##class(OcuDocket.Ops.ServiceAccount).IsOurs()
EOF
)
  if printf '%s\n' "$first_ours" | grep -qx 'RES ended 0' && printf '%s\n' "$first_ours" | grep -qx 'RES ours 1' \
    && printf '%s\n' "$first_ours" | grep -qx 'RES changed 1' && printf '%s\n' "$first_ours" | grep -qx 'RES deleted 1'; then
    pass "first install refused after the declarations: no install has ended, the account is OcuDocket's, and the seed is partial"
  else
    fail "first install refused after the declarations: the set-up answered: $(printf '%s\n' "$first_ours" | grep -E '^RES (ended|ours|changed|deleted)' | tr '\n' ' ')"
  fi
  if printf '%s\n' "$first_ours" | grep '^RES install 0|' | grep -qF 'OcuZzSeed holds 2 records, and zz-seed/records.json holds 3.'; then
    pass "first install refused after the declarations: Install() stops with the seed's message"
  else
    fail "first install refused after the declarations: the call answered: $(printf '%s\n' "$first_ours" | grep '^RES install' | cut -c1-400)"
  fi
  if printf '%s\n' "$first_ours" | grep '^RES install 0|' | grep -qF "$remains_words"; then
    pass "first install refused after the declarations, with OcuDocket's account: the stop ends with the remains sentence naming ocudocket_service and the custom objects"
  else
    fail "first install refused after the declarations: no remains sentence: $(printf '%s\n' "$first_ours" | grep '^RES install' | cut -c1-600)"
  fi
  if printf '%s\n' "$first_ours" | grep -qx 'RES after 0'; then
    pass "first install refused after the declarations: the clean-up removed the account the sentence names"
  else
    fail "first install refused after the declarations: the account is still OcuDocket's after the clean-up"
  fi
  first_restore "refused after the declarations"

  # Declared, and the account of the name is another's (it holds a role OcuDocket does not own): the declarations stop on the conflict,
  # and the message carries no remains sentence, because the account is not OcuDocket's and the run wrote none of it.
  first_foreign=$(adapter_lines <<'EOF'
Kill ^OcuDocket.Config("installEnded")
Write !,"RES ended ",$Length(##class(OcuDocket.Core.Config).InstallEnded())>0
Do ##class(OcuDocket.Ops.ServiceAccount).DeleteAccount()
Set other=##class(OcuDocket.Ops.ServiceAccount).NewPassword()
Zn "%SYS"
Write !,"RES made ",$SYSTEM.Status.IsOK(##class(Security.Users).Create("ocudocket_service","%DB_USER",other,"Another account")) Kill other
Zn "SC"
Write !,"RES ours ",##class(OcuDocket.Ops.ServiceAccount).IsOurs(),"|",##class(OcuDocket.Ops.ServiceAccount).RolesHeld()
Set sc=##class(OcuDocket.Ops.Installer).Install()
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
Write !,"RES kept ",##class(OcuDocket.Ops.ServiceAccount).RolesHeld()
Do ##class(OcuDocket.Ops.ServiceAccount).DeleteAccount()
EOF
)
  if printf '%s\n' "$first_foreign" | grep -qx 'RES ended 0' && printf '%s\n' "$first_foreign" | grep -qx 'RES made 1' && printf '%s\n' "$first_foreign" | grep -qx 'RES ours 0|%DB_USER'; then
    pass "first install with another's account: no install has ended, and an account of the service account's name exists, holds %DB_USER and is not OcuDocket's"
  else
    fail "first install with another's account: the set-up answered: $(printf '%s\n' "$first_foreign" | grep -E '^RES (ended|made|ours)' | tr '\n' ' ')"
  fi
  if printf '%s\n' "$first_foreign" | grep '^RES install 0|' | grep -qF 'The account ocudocket_service already exists and is not an OcuDocket account.'; then
    pass "first install with another's account: the declarations stop on the conflict"
  else
    fail "first install with another's account: the call answered: $(printf '%s\n' "$first_foreign" | grep '^RES install' | cut -c1-400)"
  fi
  if [ -z "$remains_start" ] || printf '%s\n' "$first_foreign" | grep '^RES install' | grep -qF "$remains_start"; then
    fail "first install with another's account: the stop carries the remains sentence"
  else
    pass "first install with another's account: the stop carries no remains sentence"
  fi
  if printf '%s\n' "$first_foreign" | grep -qx 'RES kept %DB_USER'; then
    pass "first install with another's account: the refusal left the other account as it was"
  else
    fail "first install with another's account: the account afterwards holds $(printf '%s\n' "$first_foreign" | sed -n 's/^RES kept //p')"
  fi
  first_restore "refused on another's account"

  # Refused at a gate with OcuDocket's account present (the configured dataset is the decoy zz-refused, set for this session's process
  # only): the run never reached the declarations, so the stop carries no remains sentence although the account is OcuDocket's.
  cat > "$scratch/first-gate.in" <<'EOF'
Kill ^OcuDocket.Config("installEnded")
Write !,"RES ended ",$Length(##class(OcuDocket.Core.Config).InstallEnded())>0
Write !,"RES ours ",##class(OcuDocket.Ops.ServiceAccount).IsOurs()
Set sc=##class(OcuDocket.Ops.Installer).Install()
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
Halt
EOF
  first_gate=$(cd "$sdir" && docker compose exec -T -e OCUDOCKET_DATASET=zz-refused iris iris session IRIS -U SC <"$scratch/first-gate.in" 2>&1 | tr -d '\r' | grep '^RES ')
  if printf '%s\n' "$first_gate" | grep -qx 'RES ended 0' && printf '%s\n' "$first_gate" | grep -qx 'RES ours 1' && printf '%s\n' "$first_gate" | grep '^RES install 0|' | grep -qF 'the dataset zz-refused has no readable manifest.json in its folder.'; then
    pass "first install refused at a gate: no install has ended, the account is OcuDocket's and the gate refuses the decoy dataset"
  else
    fail "first install refused at a gate: $(printf '%s\n' "$first_gate" | cut -c1-300 | tr '\n' ' ')"
  fi
  if [ -z "$remains_start" ] || printf '%s\n' "$first_gate" | grep '^RES install' | grep -qF "$remains_start"; then
    fail "first install refused at a gate: the stop carries the remains sentence"
  else
    pass "first install refused at a gate: the stop carries no remains sentence, though the account is OcuDocket's"
  fi
  first_restore "refused at a gate"

  # Restore: the saved copy has the setting at 21 and the seed.
  bash "$stack" restore --name "$sname" >/dev/null 2>&1
  restore_rc=$?
  if [ "$restore_rc" -eq 0 ] && wait_status "$surl" "$user" "$pw" 60; then
    state=$(state_lines)
    if printf '%s\n' "$state" | grep -qx 'RES minimum-days 21' && printf '%s\n' "$state" | grep -qx 'RES settings 1' && printf '%s\n' "$state" | grep -qxF "RES seed 3|$seed_uids"; then
      pass "restore: minimum-days is back to 21 and the seed holds its 3 records"
    else
      fail "restore: the state is: $(printf '%s\n' "$state" | grep -E 'RES (settings|minimum-days|seed)' | tr '\n' ' ')"
    fi
  else
    fail "restore: ci/stack.sh restore ended with $restore_rc, or the status call does not answer"
  fi

  # Reload: the whole installer runs again over the captured instance, and the seed is still 3 rows.
  t0=$SECONDS
  reload_out=$(bash "$stack" reload --name "$sname" --from "$atree" 2>&1)
  reload_rc=$?
  reload_seconds=$((SECONDS - t0))
  if [ "$reload_rc" -eq 0 ] && wait_status "$surl" "$user" "$pw" 60; then
    state=$(state_lines)
    if printf '%s\n' "$state" | grep -qxF "RES seed 3|$seed_uids" && printf '%s\n' "$state" | grep -qx 'RES minimum-days 21' && printf '%s\n' "$state" | grep -qx 'RES settings 1' \
      && [ "$(printf '%s\n' "$state" | sed -n 's/^RES roles //p')" = SC_SC_API_Analytics,SC_SC_API_CRUD ]; then
      pass "reload: the seed is still 3 rows, minimum-days is 21 in one record, and the account holds its two roles ($reload_seconds s)"
    else
      fail "reload: the state is: $(printf '%s\n' "$state" | grep -E 'RES (settings|minimum-days|seed|roles)' | tr '\n' ' ')"
    fi
  else
    fail "reload: ci/stack.sh reload ended with $reload_rc: $(printf '%s\n' "$reload_out" | tail -n 6)"
  fi

  adapter_seconds=$((SECONDS - adapter_t0))
  bash "$stack" down --name "$sname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$sname" 'index($1, n)' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "down: the adapter stack is removed"; else fail "down: the adapter stack is still there ($left projects)"; fi
  echo "adapter_seconds=$adapter_seconds"
  echo "reload_seconds=$reload_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo "### Adapter tier"
      echo ""
      echo "- adapter_seconds=$adapter_seconds"
      echo "- reload_seconds=$reload_seconds"
    } >> "$GITHUB_STEP_SUMMARY"
  fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
