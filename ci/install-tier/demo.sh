# --demo  runs only the demo setting's tier, on a copy of the tree (<tree>-demo) that holds the test-only press command and area, and a
#         stack that ci/stack.sh starts from the copy with OCUDOCKET_DEMO=1 and the tier always removes. In order: the demo install
#         (sign-in.json in its demo form with a password that signs in with the token and with HTTP Basic; no account sam; the image's
#         9 accounts, demo and ocudocket_service only; 6 of the 9 with a password changed in this install, the web gateway's
#         account's kept, and _Ensemble and irisowner exempt (ruling U-31); demo is Demo visitor with exactly OcuDocket_User;
#         the wrong-password limit 0; the rule on, refusing a password change of demo and of each of the 7 accounts whose password
#         can change and accepting an unlisted account's), a local account under the demo setting (an account of the local name with
#         the README's password, made with the rule lifted, signs in before Secure and answers 401 after it, is listed, refuses a
#         password change with the rule's text, and is deleted again), the screen still served and the production running, demo.spec.ts in Chromium (Enter the demo, a press by the visitor, task check 2's command with the shared account demo, for which the spec switches step 1 on through OCD_SCREEN_STACK and puts the step list back, the sign-in ending; failing on a skipped
#         test), the sign-in group (lu_control with an account of its own, a baseline that holds no unit of the shared account, then
#         10 token sign-ins from separate clients on one address, one client's sign-out, the other nine's calls, and a dashboard page
#         on a client's cookie, whose page unit is read apart; it prints group_from=, group_lu_peak=, group_holder=, group_refused=,
#         group_others_after_signout=, group_dashboard= and group_dashboard_holder=, and is a gate: the application must be in
#         the group from module.xml and the three facts must hold), a repeat run that fails after the lift (the rule is on again and
#         refuses as before), a repeat run that fails after sign-in.json was written, through a test-only declaration ZzFailRepeat
#         (written into the tree copy at run time; it fails only while ^OcuDocket.Test("failRepeat") is set): 5b inside a transaction
#         (TSTART, Install(), TROLLBACK in one session; the call failed with the probe's message inside the transaction, the password of
#         sign-in.json is the one it held before, it signs in, the service account's password change time is the same as before the
#         call, and a read through OcuDocket.Product.DataApi with the stored credential answers) and 5c with no transaction (a new
#         password in sign-in.json that signs in, the service account's password change time again the same, and the same read
#         answers), the
#         reload with the rule on (it prints
#         reload_seconds=; the password of sign-in.json is new, the saved copy's and 5c's answer 401, every covered account's password
#         changed after the reload began, the service account's password change time is the one before the reload and a read through
#         the data API with its credential answers, and demo.spec.ts passes in Chromium again with the new password), account inactivity (it prints
#         restore_login_back=, and inactive_signin= and inactive_enabled=, or inactive=not-measurable when the save is refused; a sign-in
#         time that was not read fails), and that the generated passwords are in no file of the tree copy or of this run (its own
#         output included) and no line of the container's log. Part 2 (a first demo install that fails after the shared account
#         exists) runs on a second stack (demofail<pid>, the demo setting on) from a copy of the tree (<tree>-demofail) that holds the
#         figures probe (match) and a test-only setting declaration that sets the password rule and then fails when
#         ^OcuDocket.Test("failAfterRule") is set. In a session it sets the flag, kills the install's end record and calls
#         Installer.Install() after reading that the accounts demo and ocudocket_service and the ocudocket/ folder of the manager directory exist:
#         the call must return the declaration's own error (it set the password rule, then failed), and, in a listing of the accounts that
#         holds _SYSTEM, no account demo, no ocudocket_service, no password rule and no ocudocket/ folder may remain. It prints
#         demo_fail_seconds=.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname="demo$$"
  dtree="$tree-demo"
  fname="demofail$$"
  ftree="$tree-demofail"
  demo_cleanup() {
    bash "$stack" down --name "$sname" >/dev/null 2>&1
    bash "$stack" down --name "$fname" >/dev/null 2>&1
    [ -z "$dtree" ] || rm -rf "$dtree"
    [ -z "$ftree" ] || rm -rf "$ftree"
  }
  trap 'demo_cleanup; cleanup' EXIT
  [ -f "$tree/web/dist/index.html" ] || { echo "install-tier: $tree has no web/dist/index.html: build the tree with ci/release-tree.sh" >&2; exit 2; }
  checkout_web="$(cd "$(dirname "$0")/.." && pwd)/web"
  shared_pw=""
  first_pw=""
  exec > >(tee -a "$scratch/demo-run.out") 2>&1

  # A copy of the tree that holds the test-only press command and area, which a stack starts from with the demo setting on.
  down_tree "$dtree"
  rm -rf "$dtree"
  cp -R "$tree" "$dtree" && rm -f "$dtree/.env"
  write_press_probes "$dtree"
  # A test-only setting declaration, written at run time and never committed: it does nothing until ^OcuDocket.Test("failRepeat") is
  # set. Then it fails, so a repeat install stops after sign-in.json was written (steps 5b and 5c).
  mkdir -p "$dtree/src/OcuDocket/Test/Ops"
  cat > "$dtree/src/OcuDocket/Test/Ops/ZzFailRepeat.cls" <<'EOF'
/// A probe of the demo tier, written at run time: a setting declaration that does nothing until ^OcuDocket.Test("failRepeat") is
/// set. Then it fails, so an install that got as far as the declarations stops after it wrote sign-in.json.
Class OcuDocket.Test.Ops.ZzFailRepeat Extends OcuDocket.Ops.SettingDeclaration
{

Parameter Step = "0";

ClassMethod Apply() As %Status
{
    If '$Get(^OcuDocket.Test("failRepeat")) Quit $$$OK
    Quit $$$ERROR($$$GeneralError, "The probe declaration ZzFailRepeat fails on a repeat install.")
}

}
EOF

  # demo_sys, demo_sc: run the lines on stdin in an IRIS session of the stack in %SYS or SC, then Halt, and print the RES lines.
  demo_sys() { session_lines "$sdir" %SYS; }
  demo_sc() { session_lines "$sdir" SC; }
  # mask_pw: the text on stdin with the shared password put out.
  mask_pw() { P="$shared_pw" python3 -I -c 'import os, sys; p = os.environ["P"]; t = sys.stdin.read(); sys.stdout.write(t.replace(p, "(password)") if p else t)'; }
  # signin_read: reads the public sign-in.json. signin_form is ok when it is exactly the demo form (one line, keys demo, name, password,
  # the name demo); shared_pw holds the password afterwards and is never printed.
  signin_read() {
    local out
    out=$(curl -s -m 20 "$sscreen/sign-in.json" | python3 -I -c '
import json, sys
raw = sys.stdin.buffer.read()
try:
    text = raw.decode("utf-8")
    j = json.loads(text)
    ok = list(j) == ["demo", "name", "password"] and j["demo"] is True and j["name"] == "demo" and isinstance(j["password"], str) and len(j["password"]) >= 20 and "\n" not in text and text.startswith("{\"demo\":true,\"name\":\"demo\",\"password\":\"")
except Exception:
    ok = False
print("ok" if ok else "bad")
if ok:
    print(j["password"])
')
    signin_form=$(printf '%s\n' "$out" | sed -n 1p)
    shared_pw=$(printf '%s\n' "$out" | sed -n 2p)
  }
  # demo_login <password>: the platform's login as the shared account; prints the status code.
  demo_login() { http "$scratch/dm-login.json" -X POST -H 'Content-Type: application/json' -d "{\"user\":\"demo\",\"password\":\"$1\"}" "$surl/login"; }
  # login_key <day,seconds text>: day*100000+seconds, "none" when the text is not a time.
  login_key() {
    python3 -I -c '
import sys
t = sys.argv[1]
try:
    if t == "0":
        print(0)
    else:
        d, s = t.split(",")
        print(int(d) * 100000 + float(s))
except Exception:
    print("none")
' "$1"
  }

  demo_t0=$SECONDS
  t0=$SECONDS
  up_out=$(bash "$stack" up --name "$sname" --from "$dtree" --env OCUDOCKET_DEMO=1 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$surl" ]; then
    pass "demo stack: up from the tree copy with the demo setting on ($((SECONDS - t0)) s)"
  else
    fail "demo stack: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | grep -v -i 'password' | tail -n 8)"
    exit 1
  fi
  sbase="http://127.0.0.1:$sport"
  sscreen="$sbase/ocudocket"

  # 1. The demo install: the shared account, sign-in.json, the other accounts, the wrong-password limit and the rule.
  signin_read
  first_pw=$shared_pw
  if [ "$signin_form" = ok ]; then
    pass "demo install: sign-in.json is {\"demo\":true,\"name\":\"demo\",\"password\":<generated>} on one line, in that key order"
  else
    fail "demo install: sign-in.json is not the demo form ($(curl -s -m 20 "$sscreen/sign-in.json" | wc -c | tr -d ' ') bytes)"
  fi
  code=$(demo_login "$shared_pw")
  tok=$(json "$scratch/dm-login.json" 'j["access_token"]')
  if [ "$code" = 200 ] && [ -n "$tok" ] && [ "$tok" != "?" ] && [ "$(http "$scratch/dm-s1.json" -H "Authorization: Bearer $tok" "$surl/v1/status")" = 200 ]; then
    pass "demo install: the password of sign-in.json signs in with the platform's token, and the token reads the status call"
  else
    fail "demo install: the password of sign-in.json does not sign in ($code)"
  fi
  if [ "$(http "$scratch/dm-s2.json" -u "demo:$shared_pw" "$surl/v1/status")" = 200 ]; then
    pass "demo install: the same password signs in with HTTP Basic"
  else
    fail "demo install: the same password is refused with HTTP Basic"
  fi
  if [ "$(http "$scratch/dm-s3.json" -u "sam:ocudocket" "$surl/v1/status")" = 401 ]; then
    pass "demo install: no account sam (its sign-in answers 401)"
  else
    fail "demo install: sam with the README's password does not answer 401"
  fi
  accounts_lines "$sdir" > "$scratch/accounts-demo.txt"
  if reason=$(accounts_check demo "$scratch/accounts-demo.txt"); then
    pass "demo install: the image's 9 accounts, demo and ocudocket_service only; 6 of the 9 have a password changed in this install, the web gateway's account keeps its own, and _Ensemble and irisowner are exempt (ruling U-31); demo is Demo visitor with exactly OcuDocket_User, no forced change, enabled; the wrong-password limit is 0 and the rule is on"
  else
    fail "demo install: $reason"
  fi
  # refusal_check <label>: the rule refuses a password change of demo and of each of the image's accounts whose password can change
  # (the web gateway's account included; _Ensemble and irisowner keep the platform's unchangeable one, whatever a change answers), and
  # accepts the change of an account that is not on its list. The service account and the control's account are not tried.
  refusal_check() {
    demo_sys > "$scratch/refuse.txt" <<'EOF'
Set pw=$SYSTEM.Encryption.Base64Encode($SYSTEM.Encryption.GenCryptRand(24))
Set rs=##class(%ResultSet).%New("Security.Users:List") Do rs.Execute("*")
Set n=0 While rs.Next() { Set n=n+1,names(n)=rs.Get("Name") } Do rs.Close() Kill rs
For i=1:1:n { Set name=names(i) Continue:(name="ocudocket_service")||(name="ocdcontrol")  Kill p Set p("Password")=pw Try { Set sc=##class(Security.Users).Modify(name,.p) } Catch e { Set sc=e.AsStatus() } Write !,"RES change ",name,"|",$Select($SYSTEM.Status.IsOK(sc):"accepted",1:"refused"),"|",($SYSTEM.Status.GetErrorText(sc)["The password of this account cannot be changed.") }
Write !,"RES throwaway create ",$SYSTEM.Status.IsOK(##class(Security.Users).Create("ocdthrow","OcuDocket_User",pw,"Throwaway","SC",,,0,1))
Kill p Set p("Password")=pw_"x" Write !,"RES throwaway change ",$SYSTEM.Status.IsOK(##class(Security.Users).Modify("ocdthrow",.p))
Write !,"RES throwaway delete ",$SYSTEM.Status.IsOK(##class(Security.Users).Delete("ocdthrow"))
EOF
    if python3 -I - "$scratch/refuse.txt" <<'PY'
import sys
want = {"Admin", "CSPSystem", "IAM", "SuperUser", "UnknownUser", "_Ensemble", "_PUBLIC", "_SYSTEM", "irisowner", "demo"}
changed, other = {}, {}
for line in open(sys.argv[1], errors="replace"):
    line = line.rstrip("\n")
    if line.startswith("RES change "):
        name, outcome, text = line[11:].split("|")
        changed[name] = (outcome, text)
    elif line.startswith("RES throwaway "):
        key, value = line[14:].rsplit(" ", 1)
        other[key] = value
unchangeable = {"_Ensemble", "irisowner"}
ok = set(changed) == want and all(v == ("refused", "1") for k, v in changed.items() if k not in unchangeable) and other == {"create": "1", "change": "1", "delete": "1"}
sys.exit(0 if ok else 1)
PY
    then
      pass "$1: a password change of demo and of each of the 7 accounts of the image whose password can change (CSPSystem included) is refused with the rule's text, and the change of an account that is not on the list is accepted"
    else
      fail "$1: the rule's refusals read: $(sed -n 's/^RES //p' "$scratch/refuse.txt" | tr '\n' ';')"
    fi
  }
  refusal_check "demo install"

  # 1b. A local account under the demo setting: an account of the local name (Config.UserName()) that a local install left, with the
  # README's password, is covered by Secure like every other account: its known password stops signing in, the rule lists it and
  # refuses a change of it. The account is made after the install with the rule lifted, and deleted at the end when the step made it.
  lacct_raw=$(demo_sc <<'EOF'
Write !,"RES local ",##class(OcuDocket.Core.Config).UserName()
Set sc=##class(OcuDocket.Ops.DemoSetting).LiftRule(.was) Write !,"RES lift ",$SYSTEM.Status.IsOK(sc)
EOF
)
  lacct=$(printf '%s\n' "$lacct_raw" | sed -n 's/^RES local //p' | head -n 1)
  if printf '%s' "$lacct" | grep -q -E '^[A-Za-z0-9_.-]+$' && printf '%s\n' "$lacct_raw" | grep -q '^RES lift 1$'; then
    lacct_made=$(printf 'Write !,"RES create ",$SYSTEM.Status.IsOK(##class(Security.Users).Create("%s","OcuDocket_User","ocudocket","Local account","SC",,,0,1))\n' "$lacct" | demo_sys | sed -n 's/^RES create //p' | head -n 1)
    lacct_before=$(http "$scratch/dm-l1.json" -u "$lacct:ocudocket" "$surl/v1/status")
    if [ "$lacct_made" = 1 ] && [ "$lacct_before" = 200 ]; then
      pass "a local account under the demo setting: before Secure, the local account's name with the README's password signs in (200)"
    else
      fail "a local account under the demo setting: the control account was not made or does not sign in (made $lacct_made, sign-in $lacct_before)"
    fi
    lacct_secure=$(printf 'Set sc=##class(OcuDocket.Ops.DemoSetting).Secure() Write !,"RES secure ",$SYSTEM.Status.IsOK(sc)\nWrite !,"RES listed ",($ListFind(##class(OcuDocket.Ops.DemoSetting).Listed(),"%s")>0)\n' "$lacct" | demo_sc | sed -n -E 's/^RES (secure|listed) /\1=/p' | tr '\n' ' ')
    lacct_after=$(http "$scratch/dm-l2.json" -u "$lacct:ocudocket" "$surl/v1/status")
    lacct_change=$(printf 'Kill p Set p("Password")="Ocd-Change-1x" Set sc=##class(Security.Users).Modify("%s",.p) Write !,"RES change ",$SYSTEM.Status.IsOK(sc),"|",($SYSTEM.Status.GetErrorText(sc)["The password of this account cannot be changed.")\n' "$lacct" | demo_sys | sed -n 's/^RES change //p' | head -n 1)
    if [ "$lacct_secure" = "secure=1 listed=1 " ] && [ "$lacct_after" = 401 ] && [ "$lacct_change" = "0|1" ]; then
      pass "a local account under the demo setting: after Secure, the local account's name is listed, its known password answers 401, and a change of its password is refused with the rule's text"
    else
      fail "a local account under the demo setting: after Secure reads '$lacct_secure', the sign-in answers $lacct_after, a password change reads '$lacct_change'"
    fi
    if [ "${lacct_secure%% *}" != "secure=1" ]; then
      demo_sc >/dev/null <<'EOF'
Set sc=##class(OcuDocket.Ops.DemoSetting).SetRule(##class(OcuDocket.Ops.DemoSetting).Listed())
EOF
    fi
    if [ "$lacct_made" = 1 ]; then
      lacct_deleted=$(printf 'Write !,"RES delete ",$SYSTEM.Status.IsOK(##class(Security.Users).Delete("%s"))\n' "$lacct" | demo_sys | sed -n 's/^RES delete //p' | head -n 1)
      if [ "$lacct_deleted" = 1 ]; then pass "a local account under the demo setting: the account is deleted again"; else fail "a local account under the demo setting: the account was not deleted ($lacct_deleted)"; fi
    fi
  else
    fail "a local account under the demo setting: the local account's name or the rule's lift could not be read ($(printf '%s\n' "$lacct_raw" | sed -n 's/^RES lift /lift /p' | head -n 1))"
    demo_sc >/dev/null <<'EOF'
Set sc=##class(OcuDocket.Ops.DemoSetting).SetRule(##class(OcuDocket.Ops.DemoSetting).Listed())
EOF
  fi

  # 2. The instance still serves the screen anonymously, is ready, and its production runs.
  code=$(screen_get "$sscreen/" "$scratch/dm-index.body" "$scratch/dm-index.head")
  if [ "$code" = 200 ] && cmp -s "$scratch/dm-index.body" "$tree/web/dist/index.html"; then
    pass "after the install: /ocudocket/ answers the tree's index.html anonymously (200)"
  else
    fail "after the install: /ocudocket/ answers $code"
  fi
  ready=$(demo_sc <<'EOF'
Write !,"RES ready ",##class(OcuDocket.Core.SavedCopy).IsReady(),"|",##class(OcuDocket.Core.Config).Demo()
Write !,"RES running ",##class(OcuDocket.Product.Production).IsRunning(),"|",##class(OcuDocket.Product.Production).IsItemRunning("OcuDocket Changes")
EOF
)
  if printf '%s\n' "$ready" | grep -qx 'RES ready 1|1' && printf '%s\n' "$ready" | grep -qx 'RES running 1|1'; then
    pass "after the install: the instance is ready with the demo setting recorded, the product's production runs and the change item has its job"
  else
    fail "after the install: $(printf '%s\n' "$ready" | tr '\n' ' ')"
  fi

  # 3. Chromium: Enter the demo, a press as the visitor, task check 2's command with the shared account demo (step 1 switched on by
  # the spec through OCD_SCREEN_STACK and the step list put back), and the sign-in ending. demo_spec <label> runs it (step 6 runs it again).
  demo_spec() {
    if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
      if (cd "$checkout_web" && OCD_SCREEN_URL="$sscreen/" OCD_SCREEN_STACK="$sname" OCD_SCREEN_DEMO=1 node_modules/.bin/playwright test browser/demo.spec.ts) > "$scratch/playwright-demo.raw" 2>&1; then demo_rc=0; else demo_rc=1; fi
      mask_pw < "$scratch/playwright-demo.raw" > "$scratch/playwright-demo.out"
      if [ "$demo_rc" -eq 0 ] && ! grep -q 'skipped' "$scratch/playwright-demo.out" && grep -qE '(^|[^0-9])4 passed' "$scratch/playwright-demo.out"; then
        pass "$1: demo.spec.ts ran in Chromium and passed: Enter the demo opens ocu-home at #/ with the line 10 minutes after a change in the header, a press records Demo visitor and the header shows a clock time, task check 2 shows the command with the shared account demo, and after a logout from outside the screen signs in again from sign-in.json"
      else
        fail "$1: demo.spec.ts failed or skipped a test"
        tail -n 40 "$scratch/playwright-demo.out"
      fi
    else
      fail "$1: web/node_modules/.bin/playwright is missing in the checkout"
    fi
  }
  demo_spec "screen"

  # 4. The sign-in group, measured with the shared account: 10 token sign-ins from separate clients, each with its own cookie jar.
  group_now=$(demo_sys <<'EOF' | sed -n 's/^RES group //p'
Do ##class(Security.Applications).Get("/ocudocket/api",.p) Write !,"RES group ",$Get(p("GroupById"))
EOF
)
  if [ "$group_now" = %ISCMgtPortal ]; then
    group_from=module
  else
    group_from=runtime
    demo_sys > "$scratch/group-set.txt" <<'EOF'
Kill q Set q("GroupById")="%ISCMgtPortal" Write !,"RES set ",$SYSTEM.Status.IsOK(##class(Security.Applications).Modify("/ocudocket/api",.q))
EOF
    grep -qx 'RES set 1' "$scratch/group-set.txt" || fail "sign-in group: the application could not be put in the group for the measurement: $(tr '\n' ' ' < "$scratch/group-set.txt")"
  fi
  # The positive control has an account of its own, so that a unit it leaves (a page unit can stay as Grace, E-122) is never taken for
  # one of demo's. A token call as demo then gives back a page unit demo still holds from this address, and the baseline must hold no
  # unit of demo (it is waited for, up to 330 s), or a sign-in's unit would stand behind it unseen.
  lu_control_account "$sdir" || fail "license control: the control's account ocdcontrol could not be made"
  lu_control "$sdir" ocdcontrol "$lu_control_pw"
  if [ "$(demo_login "$shared_pw")" = 200 ]; then
    http "$scratch/g-clear.json" -H "Authorization: Bearer $(json "$scratch/dm-login.json" 'j["access_token"]')" "$surl/v1/status" >/dev/null
  fi
  group_before=$(lu_settle "$sdir") || group_before=""
  group_before=$(lu_baseline "$sdir" "$group_before" "$scratch/g-base.txt")
  group_base_holders=$(sed -n 's/^RES holder //p' "$scratch/g-base.txt" | tr '\n' ';' | sed 's/;$//')
  group_wait=0
  while grep -q '^RES holder demo@' "$scratch/g-base.txt" && [ "$group_wait" -lt 330 ]; do
    sleep 10
    group_wait=$((group_wait + 10))
    lu_sample_into "$sdir" "$scratch/g-base.txt" >/dev/null
  done
  if [ "$group_wait" -gt 0 ]; then
    group_before=$(lu_settle "$sdir") || group_before=""
    group_before=$(lu_baseline "$sdir" "$group_before" "$scratch/g-base.txt")
  fi
  group_base_demo=0
  grep -q '^RES holder demo@' "$scratch/g-base.txt" && group_base_demo=1
  group_peak=$group_before
  group_numeric=1
  : > "$scratch/g-rise.txt"
  # group_note: one sample of the sign-ins' part, its holders and the peak.
  group_note() {
    local value
    value=$(lu_note "$sdir" "$scratch/g-base.txt" "$scratch/g-now.txt" "$scratch/g-rise.txt")
    if [ -z "$value" ]; then group_numeric=0; return 0; fi
    [ -z "$group_peak" ] || [ "$value" -le "$group_peak" ] || group_peak=$value
  }
  group_refused=0
  group_signed=0
  for i in 1 2 3 4 5 6 7 8 9 10; do
    jar="$scratch/g-jar-$i"
    : > "$jar"
    code=$(http "$scratch/g-login-$i.json" -c "$jar" -X POST -H 'Content-Type: application/json' -d "{\"user\":\"demo\",\"password\":\"$shared_pw\"}" "$surl/login")
    if [ "$code" = 200 ]; then group_signed=$((group_signed + 1)); else group_refused=$((group_refused + 1)); fi
    gtok=$(json "$scratch/g-login-$i.json" 'j["access_token"]')
    printf '%s' "$gtok" > "$scratch/g-token-$i"
  done
  # The units are read right after the 10 sign-ins, before any call that carries a token (it takes the account's unit away again).
  group_note
  for i in 1 2 3 4 5 6 7 8 9 10; do
    code=$(http "$scratch/g-status-$i.json" -b "$scratch/g-jar-$i" -H "Authorization: Bearer $(cat "$scratch/g-token-$i")" "$surl/v1/status")
    [ "$code" = 200 ] || group_refused=$((group_refused + 1))
  done
  group_note
  # Client 1 signs out, and the other nine are asked again.
  code=$(http "$scratch/g-logout.json" -b "$scratch/g-jar-1" -X POST -H "Authorization: Bearer $(cat "$scratch/g-token-1")" "$surl/logout")
  group_logout=$code
  group_others=0
  for i in 2 3 4 5 6 7 8 9 10; do
    code=$(http "$scratch/g-after-$i.json" -b "$scratch/g-jar-$i" -H "Authorization: Bearer $(cat "$scratch/g-token-$i")" "$surl/v1/status")
    [ "$code" = 200 ] && group_others=$((group_others + 1))
  done
  group_note
  # Then client 2's cookie opens the user portal's page: open when it answers 200 without asking for the account. Its page session's
  # unit (one for each account and address, E-67) is read apart from the sign-ins'.
  if portal_asks "$scratch/g-jar-2" "$sbase"; then
    group_dashboard=asks
  elif [ "$portal_asks_code" = 200 ]; then
    group_dashboard=open
  else
    group_dashboard="answered-$portal_asks_code"
  fi
  : > "$scratch/g-dash-rise.txt"
  lu_note "$sdir" "$scratch/g-base.txt" "$scratch/g-dash.txt" "$scratch/g-dash-rise.txt" >/dev/null
  group_dashboard_holder=$(grep '^demo@' "$scratch/g-dash-rise.txt" | head -n 1)
  [ -n "$group_dashboard_holder" ] || group_dashboard_holder=none
  for i in 2 3 4 5 6 7 8 9 10; do
    http "$scratch/g-out-$i.json" -b "$scratch/g-jar-$i" -X POST -H "Authorization: Bearer $(cat "$scratch/g-token-$i")" "$surl/logout" >/dev/null
  done
  if [ "$group_from" = runtime ]; then
    demo_sys > "$scratch/group-set.txt" <<'EOF'
Kill q Set q("GroupById")="" Write !,"RES set ",$SYSTEM.Status.IsOK(##class(Security.Applications).Modify("/ocudocket/api",.q))
Kill p Do ##class(Security.Applications).Get("/ocudocket/api",.p) Write !,"RES group ",$Get(p("GroupById"))
EOF
    if grep -qx 'RES set 1' "$scratch/group-set.txt" && grep -qx 'RES group ' "$scratch/group-set.txt"; then
      pass "sign-in group: the application is out of the group again after the measurement"
    else
      fail "sign-in group: the application could not be taken out of the group again: $(tr '\n' ' ' < "$scratch/group-set.txt")"
    fi
  fi
  group_holder=$(sort -u "$scratch/g-rise.txt" | tr '\n' ';' | sed 's/;$//')
  [ -n "$group_holder" ] || group_holder=none
  echo "group_from=$group_from"
  echo "group_base_holders=${group_base_holders:-none}"
  echo "group_base_wait_seconds=$group_wait"
  echo "group_lu_before=$group_before"
  echo "group_lu_peak=$group_peak"
  echo "group_holder=$group_holder"
  echo "group_refused=$group_refused"
  echo "group_logout=$group_logout"
  echo "group_others_after_signout=${group_others}of9"
  echo "group_dashboard=$group_dashboard"
  echo "group_dashboard_holder=$group_dashboard_holder"
  group_units_none=0
  if [ -n "$group_before" ] && [ "$group_numeric" -eq 1 ] && [ "$group_base_demo" -eq 0 ] && ! grep -q '^demo@' "$scratch/g-rise.txt" \
    && { [ "$group_peak" -le "$group_before" ] || [ -s "$scratch/g-rise.txt" ]; }; then group_units_none=1; fi
  echo "group_signins_took_no_unit=$group_units_none"
  group_holds=0
  if [ "$group_units_none" -eq 1 ] && [ "$group_logout" = 200 ] && [ "$group_refused" -eq 0 ] && [ "$group_others" -eq 9 ]; then group_holds=1; fi
  echo "group_three_facts_hold=$group_holds"
  if [ -z "$group_before" ] || [ "$group_numeric" -ne 1 ]; then
    fail "sign-in group: the units were not read (baseline '${group_before:-unsettled}')"
  elif [ "$group_base_demo" -eq 1 ]; then
    fail "sign-in group: the baseline still holds a unit of demo after $group_wait s ($(sed -n 's/^RES holder //p' "$scratch/g-base.txt" | tr '\n' ';')), so a sign-in's unit could not be seen"
  elif [ "$group_signed" -ne 10 ] && [ "$group_from" = module ]; then
    fail "sign-in group: only $group_signed of 10 token sign-ins answered 200"
  elif [ "$group_from" = module ] && [ "$group_holds" -ne 1 ]; then
    fail "sign-in group: the application is in the group, and the three facts do not hold (units none $group_units_none, holders that rose: $group_holder, logout $group_logout, refused $group_refused, the others $group_others of 9)"
  elif [ "$group_from" = module ]; then
    pass "sign-in group: the application is in the group from module.xml; 10 token sign-ins took no unit, no call was refused, the other 9 stayed signed in after client 1's sign-out; the dashboard $group_dashboard (its page unit: $group_dashboard_holder)"
  else
    fail "sign-in group: the application is not in the group after the install although module.xml names it (measured with the group set for the run: units before $group_before and peak $group_peak, refused $group_refused, the other 9 signed in after client 1's sign-out: $group_others, the dashboard $group_dashboard)"
  fi

  # 5. A repeat run that fails after the lift: the shared account's roles are changed, Install() stops on it, and the rule is on again.
  failed=$(demo_sc <<'EOF'
Zn "%SYS"
Kill p Set p("Roles")="OcuDocket_User,%Developer" Write !,"RES roles1 ",$SYSTEM.Status.IsOK(##class(Security.Users).Modify("demo",.p))
Zn "SC"
Set sc=##class(OcuDocket.Ops.Installer).Install()
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
Zn "%SYS"
Do ##class(Security.System).Get(,.s) Write !,"RES rule ",s("PasswordValidationRoutine")
Kill p Set p("Roles")="OcuDocket_User" Write !,"RES roles2 ",$SYSTEM.Status.IsOK(##class(Security.Users).Modify("demo",.p))
EOF
)
  if printf '%s\n' "$failed" | grep -qx 'RES roles1 1' && printf '%s\n' "$failed" | grep -qF 'RES install 0|' \
    && printf '%s\n' "$failed" | grep -qF 'The account demo already exists and is not an OcuDocket account. Remove or rename that account, and install again.' \
    && printf '%s\n' "$failed" | grep -qx 'RES rule Check^OcuDocket.PasswordRule' && printf '%s\n' "$failed" | grep -qx 'RES roles2 1'; then
    pass "failure after the lift: Install() returned the conflict message for the account demo, and the rule is on again; the roles are put back"
  else
    fail "failure after the lift: $(printf '%s\n' "$failed" | tr '\n' ' ')"
  fi
  if [ "$(demo_login "$shared_pw")" = 200 ]; then pass "failure after the lift: the password of sign-in.json still signs in"; else fail "failure after the lift: the password of sign-in.json no longer signs in"; fi
  refusal_check "failure after the lift"

  # 5b, 5c. A repeat run that fails after sign-in.json was written (the probe declaration ZzFailRepeat, which fails only while the flag
  # is set). 5b runs inside a transaction, as the package manager's load does: TSTART, Install(), TROLLBACK in one session. The rollback
  # takes the shared account's new password back, so the installer puts the old sign-in.json back, and the file and the account agree.
  # 5c runs with no transaction: the account change stands, so the new file stands. In both, the service account's password is not
  # changed (a repeat keeps a credential that signs in, so a rollback has nothing to put back for it), and a read through the data API
  # with the stored service credential still answers. The passwords are never printed.
  repeat_failed_check() {
    local label=$1 out=$2 kept=$3 same=$4
    if printf '%s\n' "$out" | grep -qF 'RES install 0|' && printf '%s\n' "$out" | grep -qF 'ZzFailRepeat fails on a repeat install'; then
      pass "$label: Install() returned the probe declaration's own error"
    else
      fail "$label: Install() did not return the probe's error: $(printf '%s\n' "$out" | tr '\n' ' ' | cut -c1-300)"
    fi
    signin_read
    if [ "$signin_form" = ok ]; then pass "$label: sign-in.json is the demo form"; else fail "$label: sign-in.json is not the demo form"; fi
    if [ "$same" = 1 ] && [ "$shared_pw" = "$kept" ]; then
      pass "$label: sign-in.json holds the password it held before the call"
    elif [ "$same" = 0 ] && [ -n "$shared_pw" ] && [ "$shared_pw" != "$kept" ]; then
      pass "$label: sign-in.json holds a new password"
    else
      fail "$label: the password of sign-in.json is $([ "$shared_pw" = "$kept" ] && echo 'unchanged' || echo 'changed'), expected $([ "$same" = 1 ] && echo 'unchanged' || echo 'changed')"
    fi
    if [ "$(demo_login "$shared_pw")" = 200 ]; then pass "$label: the password of sign-in.json signs in (token, 200)"; else fail "$label: the password of sign-in.json does not sign in"; fi
    if printf '%s\n' "$out" | grep -qx 'RES svckept 1'; then
      pass "$label: the service account's password was not changed (the repeat keeps a credential that signs in)"
    else
      fail "$label: the service account's password was changed by the failed repeat"
    fi
    if printf '%s\n' "$out" | grep -qx 'RES dataapi 1'; then
      pass "$label: a read through OcuDocket.Product.DataApi with the stored service credential answers"
    else
      fail "$label: the stored service credential is refused by the data API: $(printf '%s\n' "$out" | grep '^RES dataapi' | tr '\n' ' ')"
    fi
  }
  signin_read
  kept_pw=$shared_pw
  failrep=$(demo_sc <<'EOF'
Zn "%SYS"
Do ##class(Security.Users).Exists("ocudocket_service",.u)
Set pcBefore=u.PasswordChangedDateTime
Zn "SC"
Set ^OcuDocket.Test("failRepeat") = 1
TSTART
Set sc = ##class(OcuDocket.Ops.Installer).Install()
Write !,"RES level ",$TLevel
TROLLBACK
Kill ^OcuDocket.Test("failRepeat")
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
Zn "%SYS"
Do ##class(Security.Users).Exists("ocudocket_service",.u)
Set pcAfter=u.PasswordChangedDateTime
Zn "SC"
Write !,"RES svckept ",(pcBefore=pcAfter)
Set sc = ##class(OcuDocket.Product.DataApi).Get("ocusettings","minimum-days",.record)
Write !,"RES dataapi ",$SYSTEM.Status.IsOK(sc)
Write !,"RES dataapitext ",$Extract($SYSTEM.Status.GetOneStatusText(sc),1,200)
EOF
)
  demo_sc <<'EOF' >/dev/null
Kill ^OcuDocket.Test("failRepeat")
EOF
  if printf '%s\n' "$failrep" | grep -qx 'RES level 1'; then pass "failed repeat in a transaction (5b): the call ran inside the transaction"; else fail "failed repeat in a transaction (5b): the transaction level after the call was not 1: $(printf '%s\n' "$failrep" | grep '^RES level' | tr '\n' ' ')"; fi
  repeat_failed_check "failed repeat in a transaction (5b)" "$failrep" "$kept_pw" 1

  signin_read
  kept_pw=$shared_pw
  failrep=$(demo_sc <<'EOF'
Zn "%SYS"
Do ##class(Security.Users).Exists("ocudocket_service",.u)
Set pcBefore=u.PasswordChangedDateTime
Zn "SC"
Set ^OcuDocket.Test("failRepeat") = 1
Set sc = ##class(OcuDocket.Ops.Installer).Install()
Write !,"RES level ",$TLevel
Kill ^OcuDocket.Test("failRepeat")
Write !,"RES install ",$SYSTEM.Status.IsOK(sc),"|",$Select($SYSTEM.Status.IsOK(sc):"",1:$SYSTEM.Status.GetOneStatusText(sc))
Zn "%SYS"
Do ##class(Security.Users).Exists("ocudocket_service",.u)
Set pcAfter=u.PasswordChangedDateTime
Zn "SC"
Write !,"RES svckept ",(pcBefore=pcAfter)
Set sc = ##class(OcuDocket.Product.DataApi).Get("ocusettings","minimum-days",.record)
Write !,"RES dataapi ",$SYSTEM.Status.IsOK(sc)
Write !,"RES dataapitext ",$Extract($SYSTEM.Status.GetOneStatusText(sc),1,200)
EOF
)
  demo_sc <<'EOF' >/dev/null
Kill ^OcuDocket.Test("failRepeat")
EOF
  if printf '%s\n' "$failrep" | grep -qx 'RES level 0'; then pass "failed repeat with no transaction (5c): the call ran outside any transaction"; else fail "failed repeat with no transaction (5c): the transaction level after the call was not 0: $(printf '%s\n' "$failrep" | grep '^RES level' | tr '\n' ' ')"; fi
  repeat_failed_check "failed repeat with no transaction (5c)" "$failrep" "$kept_pw" 0

  # 6. A reload with the rule on: the installer lifts the rule, the shared password and the shipped passwords are new, the rule is on again.
  # The reload puts the saved copy back, whose shared password is the first install's (first_pw), and then installs: the password of
  # sign-in.json must differ from that one and from 5c's (old_pw), and both must answer 401. Before the reload, the instance's time
  # (UTC, as the password change times are) is the reference for "changed again", and the service account's password change time is
  # read: the reload keeps it, because the stored credential signs in.
  old_pw=$shared_pw
  before_reload=$(demo_sys <<'EOF'
Write !,"RES now ",$Piece($ZTimestamp,",")*100000+$Piece($ZTimestamp,",",2)
Do ##class(Security.Users).Exists("ocudocket_service",.u)
Write !,"RES svcpc ",u.PasswordChangedDateTime
EOF
)
  reload_ref=$(printf '%s\n' "$before_reload" | sed -n 's/^RES now //p')
  svcpc_before=$(printf '%s\n' "$before_reload" | sed -n 's/^RES svcpc //p')
  case $reload_ref in '' | *[!0-9.]*) fail "reload: the instance's time before the reload was not read ('$reload_ref')"; reload_ref=0 ;; esac
  t0=$SECONDS
  reload_out=$(bash "$stack" reload --name "$sname" --from "$dtree" 2>&1)
  reload_rc=$?
  reload_seconds=$((SECONDS - t0))
  signin_read
  if [ "$reload_rc" -eq 0 ] && [ "$signin_form" = ok ] && wait_status "$surl" demo "$shared_pw" 90; then
    if [ -n "$first_pw" ] && [ "$shared_pw" != "$old_pw" ] && [ "$shared_pw" != "$first_pw" ] && [ "$(demo_login "$old_pw")" = 401 ] \
      && [ "$(demo_login "$first_pw")" = 401 ] && [ "$(demo_login "$shared_pw")" = 200 ]; then
      pass "reload: ready again ($reload_seconds s); sign-in.json holds a new password that signs in, and the saved copy's and 5c's answer 401"
    else
      fail "reload: the password of sign-in.json did not change, or the saved copy's or 5c's still signs in, or the new one does not"
    fi
    accounts_lines "$sdir" "$reload_ref" > "$scratch/accounts-reload.txt"
    if reason=$(accounts_check demo "$scratch/accounts-reload.txt") && [ "$(grep -c '|Demo visitor$' "$scratch/accounts-reload.txt")" = 1 ]; then
      pass "reload: every covered account whose password can change had it changed after the reload began, the rule is on, the wrong-password limit is 0, and there is one Demo visitor account"
    else
      fail "reload: ${reason:-there is not exactly one Demo visitor account}"
    fi
    svc_after=$(demo_sc <<'EOF'
Zn "%SYS"
Do ##class(Security.Users).Exists("ocudocket_service",.u)
Write !,"RES svcpc ",u.PasswordChangedDateTime
Zn "SC"
Set sc = ##class(OcuDocket.Product.DataApi).Get("ocusettings","minimum-days",.record)
Write !,"RES dataapi ",$SYSTEM.Status.IsOK(sc)
EOF
)
    if [ -n "$svcpc_before" ] && printf '%s\n' "$svc_after" | grep -qxF "RES svcpc $svcpc_before" && printf '%s\n' "$svc_after" | grep -qx 'RES dataapi 1'; then
      pass "reload: the service account's password was kept (its change time is the one before the reload), and a read through the data API with the stored credential answers"
    else
      fail "reload: the service account: its change time was '$svcpc_before' before the reload; after it: $(printf '%s\n' "$svc_after" | tr '\n' ' ')"
    fi
  else
    fail "reload: ci/stack.sh reload ended with $reload_rc: $(printf '%s\n' "$reload_out" | grep -v -i 'password' | tail -n 6)"
  fi
  echo "reload_seconds=$reload_seconds"
  # A screen opened after the reload signs in with the new sign-in.json: the demo spec passes again with the new password.
  if [ "$reload_rc" -eq 0 ]; then demo_spec "reload: screen"; else fail "reload: demo.spec.ts was not run again: the reload failed"; fi

  # 7. Account inactivity (DW-28): what a restore does to the last sign-in time, and what a sign-in does after 91 inactive days.
  demo_login "$shared_pw" >/dev/null
  login_before=$(demo_sys <<'EOF' | sed -n 's/^RES login //p'
Do ##class(Security.Users).Exists("demo",.u) Write !,"RES login ",u.LoginDateTime
EOF
)
  bash "$stack" restore --name "$sname" >/dev/null 2>&1
  restore_rc=$?
  # Ready again, read without signing in as demo (a sign-in would write the time that is read).
  restored_ready=0
  for tries in $(seq 1 45); do
    if demo_sc <<'EOF' | grep -qx 'RES ready 1'
Write !,"RES ready ",##class(OcuDocket.Core.SavedCopy).IsReady()
EOF
    then restored_ready=1; break; fi
    sleep 2
  done
  login_after=$(demo_sys <<'EOF' | sed -n 's/^RES login //p'
Do ##class(Security.Users).Exists("demo",.u) Write !,"RES login ",u.LoginDateTime
EOF
)
  if [ "$restore_rc" -eq 0 ] && [ "$restored_ready" -eq 1 ] && wait_status "$surl" demo "$shared_pw" 90; then
    key_before=$(login_key "$login_before")
    key_after=$(login_key "$login_after")
    if [ "$key_before" = none ] || [ "$key_after" = none ]; then
      restore_login_back=not-measurable
    elif python3 -I -c 'import sys; sys.exit(0 if float(sys.argv[2]) < float(sys.argv[1]) else 1)' "$key_before" "$key_after"; then
      restore_login_back=yes
    else
      restore_login_back=no
    fi
    echo "restore_login_back=$restore_login_back"
    if [ "$restore_login_back" = not-measurable ]; then
      fail "inactivity: the last sign-in time was not read before and after the restore"
    else
      pass "inactivity: the restore ended 0 and the status call answers; the last sign-in time after it was read ($restore_login_back)"
    fi
    # 91 days before the time the sign-in left, set through the security object, then a token sign-in.
    new_login=$(python3 -I -c '
import sys
try:
    d, s = sys.argv[1].split(",")
    print("%d,%s" % (int(d) - 91, s))
except Exception:
    print("none")
' "$login_before")
    if [ "$new_login" = none ]; then
      echo "inactive=not-measurable"
      fail "inactivity: no sign-in time was read after the token sign-in, so 91 inactive days cannot be set"
    else
      set_login=$(demo_sys <<EOF
Set ok=##class(Security.Users).Exists("demo",.u)
Set u.LoginDateTime="$new_login"
Write !,"RES setlogin ",\$SYSTEM.Status.IsOK(u.%Save())
EOF
)
      if printf '%s\n' "$set_login" | grep -qx 'RES setlogin 1'; then
        code=$(demo_login "$shared_pw")
        enabled=$(demo_sys <<'EOF' | sed -n 's/^RES enabled //p'
Do ##class(Security.Users).Exists("demo",.u) Write !,"RES enabled ",u.Enabled
EOF
)
        echo "inactive_signin=$code"
        echo "inactive_enabled=$enabled"
        pass "inactivity: with the last sign-in 91 days back a token sign-in answered $code and the account's Enabled reads $enabled"
        # An account that has never signed in and was made 91 days ago: the account is enabled again, its sign-in time is 0 and its
        # creation time 91 days back.
        created=$(demo_sys <<'EOF' | sed -n 's/^RES created //p'
Do ##class(Security.Users).Exists("demo",.u) Write !,"RES created ",u.CreateDateTime
EOF
)
        new_created=$(python3 -I -c '
import sys
try:
    d, s = sys.argv[1].split(",")
    print("%d,%s" % (int(d) - 91, s))
except Exception:
    print("none")
' "$created")
        if [ "$new_created" != none ]; then
          demo_sys > "$scratch/created-set.txt" <<EOF
Set ok=##class(Security.Users).Exists("demo",.u)
Set u.Enabled=1,u.LoginDateTime=0,u.CreateDateTime="$new_created"
Write !,"RES setcreated ",\$SYSTEM.Status.IsOK(u.%Save())
EOF
          if grep -qx 'RES setcreated 1' "$scratch/created-set.txt"; then
            code=$(demo_login "$shared_pw")
            enabled=$(demo_sys <<'EOF' | sed -n 's/^RES enabled //p'
Do ##class(Security.Users).Exists("demo",.u) Write !,"RES enabled ",u.Enabled
EOF
)
            echo "inactive_never_signed_in_signin=$code"
            echo "inactive_never_signed_in_enabled=$enabled"
            pass "inactivity: an account never signed in and made 91 days ago: a token sign-in answered $code and Enabled reads $enabled"
          else
            echo "inactive_never_signed_in=not-measurable"
          fi
        fi
      else
        echo "inactive=not-measurable"
        pass "inactivity: the save of the last sign-in time was refused (not-measurable)"
      fi
    fi
  else
    fail "inactivity: ci/stack.sh restore ended with $restore_rc or the status call does not answer"
  fi

  # 8. No generated shared password (the first install's, 5c's, the reload's) is in a file of the tree copy, a file this run wrote,
  # or a line of the container's log.
  leaked=""
  for secret in "$first_pw" "$old_pw" "$shared_pw"; do
    [ -n "$secret" ] || continue
    grep -rlF -f <(printf '%s\n' "$secret") "$dtree" "$scratch" >/dev/null 2>&1
    case $? in 0) leaked="$leaked file" ;; 1) ;; *) leaked="$leaked file-unreadable" ;; esac
    if (cd "$sdir" && docker compose logs --no-color iris 2>&1 </dev/null) | grep -qF -f <(printf '%s\n' "$secret"); then leaked="$leaked docker-log"; fi
    if in_tree "$sdir" cat /durable/ocudocket/log | grep -qF -f <(printf '%s\n' "$secret"); then leaked="$leaked ocudocket-log"; fi
    if printf '%s\n%s\n' "$up_out" "$reload_out" | grep -qF -f <(printf '%s\n' "$secret"); then leaked="$leaked install-output"; fi
  done
  if [ -z "$leaked" ] && [ -n "$first_pw" ] && [ -n "$old_pw" ] && [ -n "$shared_pw" ]; then
    pass "passwords: the shared password of sign-in.json (the first install's, 5c's and the reload's) is in no file of the tree copy, no file this run wrote, no line of the install's output and no line of the container's log"
  else
    fail "passwords: a generated password was found in:$leaked"
  fi

  demo_seconds=$((SECONDS - demo_t0))
  bash "$stack" down --name "$sname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$sname" 'index($1, n)' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "down: the demo stack is removed"; else fail "down: the demo stack is still there ($left projects)"; fi
  echo "demo_seconds=$demo_seconds"

  # Part 2 (DW-57): a first demo install that fails after the shared account exists. A second stack (the demo setting on) starts from a
  # copy of the tree that holds the figures probe (match, so the held instance passes the figure gate) and a test-only setting
  # declaration, written at run time and never committed, that sets the password rule and then fails once ^OcuDocket.Test("failAfterRule")
  # is set. In a session of the stack: set the flag, kill the install's end record (so Install takes the path of a first install, with
  # the shared account already there), and call Installer.Install(). The call must return an error, and afterwards no account demo, no
  # ocudocket_service, no password rule and no ocudocket/ folder (so no sign-in.json) of the manager directory remain.
  fail_t0=$SECONDS
  down_tree "$ftree"
  rm -rf "$ftree"
  cp -R "$tree" "$ftree" && rm -f "$ftree/.env"
  write_figures_probe "$ftree" match
  mkdir -p "$ftree/src/OcuDocket/Test/Ops"
  cat > "$ftree/src/OcuDocket/Test/Ops/ZzFailAfterRule.cls" <<'EOF'
/// A probe of the demo tier, written at run time: a setting declaration that does nothing until ^OcuDocket.Test("failAfterRule") is
/// set. Then it sets the instance's password rule and fails, so an install that ran the demo setting stops with the rule on.
Class OcuDocket.Test.Ops.ZzFailAfterRule Extends OcuDocket.Ops.SettingDeclaration
{

Parameter Step = "0";

ClassMethod Apply() As %Status
{
    If '$Get(^OcuDocket.Test("failAfterRule")) Quit $$$OK
    Set sc = ##class(OcuDocket.Ops.DemoSetting).SetRule(##class(OcuDocket.Ops.DemoSetting).Listed())
    If $$$ISERR(sc) Quit sc
    Quit $$$ERROR($$$GeneralError, "The probe declaration ZzFailAfterRule fails after it set the password rule.")
}

}
EOF
  up_out=$(bash "$stack" up --name "$fname" --from "$ftree" --env OCUDOCKET_DEMO=1 2>&1)
  up_rc=$?
  fdir=$(stack_field "$up_out" dir)
  fport=$(stack_field "$up_out" port)
  if [ "$up_rc" -eq 0 ] && [ -d "$fdir" ] && [ -n "$fport" ]; then
    pass "demo install that fails: the second stack is up from the tree copy with the demo setting on, the figures probe and the failing declaration ($((SECONDS - fail_t0)) s)"
    signin_before=$(in_tree "$fdir" test -f /durable/iris/mgr/ocudocket/web/sign-in.json && echo yes || echo no)
    [ "$signin_before" = yes ] && pass "demo install that fails: the first install on it ended with a sign-in.json" || fail "demo install that fails: the first install left no sign-in.json"
    accounts_lines "$fdir" > "$scratch/accounts-demofail-before.txt"
    if grep -q '^RES acct demo|' "$scratch/accounts-demofail-before.txt" && grep -q '^RES acct ocudocket_service|' "$scratch/accounts-demofail-before.txt"; then
      pass "demo install that fails: before the failing call the accounts demo and ocudocket_service exist"
    else
      fail "demo install that fails: before the failing call the accounts demo and ocudocket_service are not both there: $(grep -c '^RES acct ' "$scratch/accounts-demofail-before.txt") accounts read"
    fi
    session_lines "$fdir" SC > "$scratch/demo-fail.txt" <<'EOF'
Write !,"RES folderbefore ",##class(%File).DirectoryExists($SYSTEM.Util.ManagerDirectory()_"ocudocket")
Set ^OcuDocket.Test("failAfterRule") = 1
Kill ^OcuDocket.Config("installEnded")
Set sc = ##class(OcuDocket.Ops.Installer).Install()
Kill ^OcuDocket.Test("failAfterRule")
Write !,"RES install ",$SYSTEM.Status.IsOK(sc)
Write !,"RES text ",$Extract($SYSTEM.Status.GetOneStatusText(sc),1,300)
Write !,"RES folder ",##class(%File).DirectoryExists($SYSTEM.Util.ManagerDirectory()_"ocudocket")
EOF
    accounts_lines "$fdir" > "$scratch/accounts-demofail.txt"
    if grep -qx 'RES install 0' "$scratch/demo-fail.txt" && grep -q '^RES text .*ZzFailAfterRule fails after it set the password rule' "$scratch/demo-fail.txt"; then
      pass "demo install that fails: Installer.Install() returns the declaration's own error, after it set the password rule: $(sed -n 's/^RES text //p' "$scratch/demo-fail.txt" | head -n 1 | cut -c1-160)"
    else
      fail "demo install that fails: Installer.Install() did not return the declaration's error: $(tr '\n' ' ' < "$scratch/demo-fail.txt" | cut -c1-300)"
    fi
    if grep -q '^RES acct _SYSTEM|' "$scratch/accounts-demofail.txt"; then pass "demo install that fails: the accounts are read after the call ($(grep -c '^RES acct ' "$scratch/accounts-demofail.txt"))"; else fail "demo install that fails: the accounts after the call were not read"; fi
    if grep -q '^RES acct demo|' "$scratch/accounts-demofail.txt"; then fail "demo install that fails: demo remains"; else pass "demo install that fails: no account demo remains"; fi
    if grep -q '^RES acct ocudocket_service|' "$scratch/accounts-demofail.txt"; then fail "demo install that fails: ocudocket_service remains"; else pass "demo install that fails: no ocudocket_service remains"; fi
    if grep -qx 'RES system [0-9]*|' "$scratch/accounts-demofail.txt"; then
      pass "demo install that fails: the password rule is cleared"
    else
      fail "demo install that fails: the password rule is still set: $(grep '^RES system ' "$scratch/accounts-demofail.txt")"
    fi
    if grep -qx 'RES folderbefore 1' "$scratch/demo-fail.txt" && grep -qx 'RES folder 0' "$scratch/demo-fail.txt"; then pass "demo install that fails: the ocudocket/ folder of the manager directory was there before the call and is gone after it, so no sign-in.json"; else fail "demo install that fails: the ocudocket/ folder of the manager directory: $(grep -E '^RES folder(before)? ' "$scratch/demo-fail.txt" | tr '\n' ' ')"; fi
  else
    fail "demo install that fails: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | grep -v -i 'password' | tail -n 8)"
  fi
  bash "$stack" down --name "$fname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$fname" 'index($1, n)' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$fdir" ]; then pass "down: the second demo stack is removed"; else fail "down: the second demo stack is still there ($left projects)"; fi
  demo_fail_seconds=$((SECONDS - fail_t0))
  echo "demo_fail_seconds=$demo_fail_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo "### Demo tier"
      echo ""
      echo "- demo_seconds=$demo_seconds demo_fail_seconds=$demo_fail_seconds"
      echo "- reload_seconds=$reload_seconds"
      echo "- group_from=$group_from group_lu_peak=$group_peak group_refused=$group_refused group_others_after_signout=${group_others}of9 group_dashboard=$group_dashboard"
    } >> "$GITHUB_STEP_SUMMARY"
  fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
