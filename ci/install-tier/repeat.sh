# --repeat  runs only the repeat install over a product row that an applied action changed, on one stack that ci/stack.sh starts from
#         the tree with step 1 on (--env OCUDOCKET_STEPS=1) and the tier always removes. The main tables are at the manifest's counts.
#         It checks, in order: that ci/stack.sh up exits 0; that a repeat install over the rows as installed (Installer.Install() in a
#         session) returns OK (the control); then it reads table_state (the count and the highest %ID of every manifest table), the
#         quantity of the lot dfed08d5-0030-47df-8786-98d6baad9e6b (320) and Config.InstallEnded(); the executor applies the plan that sets
#         that lot's quantity to 0 (the remove-expired-stock row shape; the result is done, and the quantity reads 0); then a second
#         Installer.Install() returns the figure stop, whose text is the figure message of the tree's Installer with the detail of the
#         first figure that differs (step-1-engine/stock.on-hand.lots: the install works out 118, and the engine owner's file says 119),
#         ending with the clean-instance sentence and with no remains sentence; and it changes nothing: table_state is identical, the lot
#         is still 0, InstallEnded() is the value it was, and GET /v1/status as sam still answers 200. It prints repeat_seconds= and
#         appends it to $GITHUB_STEP_SUMMARY when that is set.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  repeat_names=""
  repeat_cleanup() {
    local name
    for name in $repeat_names; do
      bash "$stack" down --name "$name" >/dev/null 2>&1
    done
  }
  trap 'repeat_cleanup; cleanup' EXIT
  repeat_lot=dfed08d5-0030-47df-8786-98d6baad9e6b
  repeat_name="rp$$"
  repeat_names=" $repeat_name"
  repeat_t0=$SECONDS

  # repeat_install <dir> <file>: Installer.Install() in a session of that stack folder; the file gets "RES status <ok or the text>".
  repeat_install() {
    session_lines "$1" SC > "$2" <<'LINES'
Set sc = ##class(OcuDocket.Ops.Installer).Install()
Write !,"RES status ",$Select(sc: "ok", 1: $SYSTEM.Status.GetOneStatusText(sc))
LINES
  }

  # repeat_lot_quantity <dir>: the lot's quantity, or "?" when the row cannot be read.
  repeat_lot_quantity() {
    session_lines "$1" SC <<LINES | sed -n 's/^RES lot //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT quantity FROM SC_Data.ProductInventory WHERE uid = ?","$repeat_lot") Write !,"RES lot ",\$Select(r.%Next(): r.%Get("quantity"), 1: "?")
LINES
  }

  # repeat_ended <dir>: Config.InstallEnded().
  repeat_ended() {
    session_lines "$1" SC <<'LINES' | sed -n 's/^RES ended //p'
Write !,"RES ended ",##class(OcuDocket.Core.Config).InstallEnded()
LINES
  }

  up_out=$(bash "$stack" up --name "$repeat_name" --from "$tree" --env OCUDOCKET_STEPS=1 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$surl" ]; then
    pass "repeat: a fresh install with step 1 on is up ($((SECONDS - repeat_t0)) s)"
  else
    fail "repeat: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi

  # The control: a repeat over the rows as installed is accepted.
  repeat_install "$sdir" "$scratch/repeat-control.out"
  if [ "$(sed -n 's/^RES status //p' "$scratch/repeat-control.out")" = ok ]; then
    pass "repeat: a repeat install over the rows as installed returns OK"
  else
    fail "repeat: a repeat install over the rows as installed returned: $(sed -n 's/^RES status //p' "$scratch/repeat-control.out")"
  fi

  table_state "$sdir" > "$scratch/repeat-state-before.out"
  if state_check full < "$scratch/repeat-state-before.out"; then pass "repeat: the main tables are at the manifest's counts"; else fail "repeat: the tables are not at the manifest's counts: $(awk '{printf "%s=%s ", $3, $4}' "$scratch/repeat-state-before.out")"; fi
  ended_before=$(repeat_ended "$sdir")
  lot_before=$(repeat_lot_quantity "$sdir")
  if [ -n "$ended_before" ] && [ "$lot_before" = 320 ]; then pass "repeat: the install ended at $ended_before and the lot holds 320"; else fail "repeat: InstallEnded() reads '$ended_before' and the lot reads '$lot_before', not 320"; fi

  # The change an applied action makes: the executor sets the lot's quantity to 0.
  session_lines "$sdir" SC > "$scratch/repeat-apply.out" <<LINES
Set plan = {"operations":[{"op":"set","object":"ProductInventory","uid":"$repeat_lot","values":{"quantity":0}}]}
Set sc = ##class(OcuDocket.Flow.Executor).Apply(plan, "2026-12-11T10:20:30Z", .result, .cause)
Write !,"RES applied ",\$Select(sc: "ok", 1: "error")," ",result
LINES
  lot_changed=$(repeat_lot_quantity "$sdir")
  if [ "$(sed -n 's/^RES applied //p' "$scratch/repeat-apply.out")" = "ok done" ] && [ "$lot_changed" = 0 ]; then
    pass "repeat: the executor applied the plan (done) and the lot holds 0"
  else
    fail "repeat: the plan did not apply: '$(sed -n 's/^RES applied //p' "$scratch/repeat-apply.out")', the lot reads '$lot_changed'"
  fi
  table_state "$sdir" > "$scratch/repeat-state-changed.out"

  # The repeat after the change stops with the plain figure message.
  repeat_install "$sdir" "$scratch/repeat-stop.out"
  want_text=$(installer_text --figure DifferDetail figure=step-1-engine/stock.on-hand.lots worked=118 file=expected/supplied/2026-12-11/step-1-engine.json expected=119)
  stop_text=$(sed -n 's/^RES status //p' "$scratch/repeat-stop.out")
  if [ "$stop_text" = "$want_text" ]; then
    pass "repeat: the repeat install stops with the figure message: $stop_text"
  else
    fail "repeat: the repeat install returned '$stop_text', not '$want_text'"
  fi
  case $stop_text in
    *"on a clean instance"*) pass "repeat: the stop ends with the clean-instance sentence" ;;
    *) fail "repeat: the stop lacks the clean-instance sentence" ;;
  esac
  # The start of the remains sentence, up to its first comma (its objects depend on the steps that are on), as adapter.sh reads it.
  remains_start=$(installer_text RemainsMessage) || remains_start=""
  remains_start=${remains_start%%,*}
  if [ -z "$remains_start" ]; then
    fail "repeat: Installer.RemainsMessage cannot be read, so the row that expects no remains sentence would prove nothing"
  else
    case $stop_text in
      *"$remains_start"*) fail "repeat: the stop of a repeat carries the remains sentence" ;;
      *) pass "repeat: the stop of a repeat carries no remains sentence ('$remains_start')" ;;
    esac
  fi

  # And it changes nothing.
  table_state "$sdir" > "$scratch/repeat-state-after.out"
  if [ -s "$scratch/repeat-state-after.out" ] && cmp -s "$scratch/repeat-state-changed.out" "$scratch/repeat-state-after.out"; then
    pass "repeat: the count and highest ID of every manifest table are as they were before the repeat"
  else
    fail "repeat: the tables changed: $(diff "$scratch/repeat-state-changed.out" "$scratch/repeat-state-after.out" | tr '\n' '|')"
  fi
  lot_after=$(repeat_lot_quantity "$sdir")
  if [ "$lot_after" = 0 ]; then pass "repeat: the lot still holds 0"; else fail "repeat: the lot reads '$lot_after', not 0"; fi
  ended_after=$(repeat_ended "$sdir")
  if [ -n "$ended_after" ] && [ "$ended_after" = "$ended_before" ]; then pass "repeat: InstallEnded() is unchanged ($ended_after)"; else fail "repeat: InstallEnded() was '$ended_before' and is '$ended_after'"; fi
  code=$(http "$scratch/repeat-status.json" -u "$user:$pw" "$surl/v1/status")
  if [ "$code" = 200 ]; then pass "repeat: GET /v1/status as $user still answers 200"; else fail "repeat: GET /v1/status answered $code"; fi

  bash "$stack" down --name "$repeat_name" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$repeat_name" 'index($1, n)' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "repeat: the stack is removed"; else fail "repeat: the stack is still there ($left projects)"; fi

  repeat_seconds=$((SECONDS - repeat_t0))
  echo "repeat_seconds=$repeat_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then printf '### Repeat tier\n\n- repeat_seconds=%s\n' "$repeat_seconds" >> "$GITHUB_STEP_SUMMARY"; fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
