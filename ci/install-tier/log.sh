# --log  runs only the decision log tier, on a stack that ci/stack.sh starts from the tree and the tier always removes: the decision log
#         screen, Approve's progress line and the printed decision list, in Chromium, against the real API. The step list is written as
#         "0 1 2a" (the log area is step 2a's), then one session stages the stack as the tier 3 Approve script does
#         (OcuDocket.Test.Tier3.Flow.ApproveFlowTest.Stage with 3 decisions and the followers: the test decisions zz-test-decision and the
#         test jobs zz-test-job, listed, their plug-ins planted, and an empty log); log_stage_seconds= is printed. A trap runs Unstage and
#         takes the stack down, also on a failure. Then web/browser/decision-log.spec.ts runs on the stack (OCD_SCREEN_STACK names it): the
#         empty log; Approve of the option half with the progress line watched on every frame from the press to the answer, which must
#         come within 65 s (approve_press_ms= and approve_frames= are printed); the notice's link into the log; Confirm of the test job; the
#         minimum days changed from 14 (what the stage holds them at) to 7 on the Settings screen, the newest entry of the log with no link to a decision; the log's
#         three entries text for text as GET /v1/log serves them, in light and dark; the minimum days put back to 14 through the API
#         (also when the file stops early); the "Decision log" entry first under "Other
#         views" with the guide on and off; the home view printed (computed styles and the text of each page of the PDF, in light and
#         dark); the settled decision opened read-only from its log entry as GET /v1/decisions/<uid> serves it (light and dark), with its
#         way back to the log where it was left by the back link and by Back, each of the two settling a decision of its own on the screen
#         with the answer dropped on the way back, so that the read-only view shows no carried press; and, last, a decision of its own
#         settled through the API, then a real reset of the stack (its own reset.sh, whose folder is passed as OCD_SCREEN_RESET_DIR) after
#         which the read-only address reloaded opens the home view with banner 3, the step list is put back as found, and the stack is
#         staged again (restage_seconds= is printed, not gated). It passes only on exit code 0, the spec file named in the output, no
#         skipped test, and both measurements printed. Then web/browser/pack-list.spec.ts runs on the same stack (Story 22.3): the step
#         list is written as "0 1 2a 3", OcuDocket.Test.Flow.PackListEntryTest.Sample() writes an entry whose record holds a pack list
#         through the executor, and `#/log` at 1024 x 768, in light and dark, opens that entry's list from "See the pack list" with its two
#         groups and every line's seven cells in served order as GET /v1/log serves them, then the plan line; the spec also prints that open
#         list (Story 23.3), in light and dark, and reads the PDF: on every page the as-of text, the dataset and the page number, the head
#         row on every page that holds a line, each line whole on one page, and no control, link or other entry; the open list also
#         stacks with its labels at windows of 1280 and 1440 px (no head row, the served heading before each value, nothing wider than
#         its box); the sample and the step list are put back. It has its own PASS or FAIL line: exit code 0, the file named in the
#         output and no skipped test. Then web/browser/no-outcome.spec.ts runs on the same stack (Story 30.14, DW-757): two slow
#         reconciles are queued ahead of an Approve of zz-test-decision__zz-t02, which is answered 503 no-outcome; the screen shows
#         the warning notice that says the outcome is not known yet with Approve offered again, then the approved line once the queued
#         command has run, and the failure notice never shows. It has its own PASS or FAIL line: exit code 0, the file named in the
#         output, no skipped test, and no_outcome_seconds= and late_apply_seconds= printed. Then the decision
#         log's stack is unstaged and taken down, its projects are counted and its folder looked for (DW-732: PASS `the decision log stack is
#         removed` when no project and no folder is left, else FAIL naming the count and no second stack is started), and a second stack from the same tree is started with the steps "1 2a 3" (Story 26.3), on which
#         web/browser/full-plan.spec.ts runs with the stack's own reset.sh as OCD_SCREEN_RESET_DIR: the five decisions in the order worked from
#         expected/, the strip, Sam's Monday journey with the guide off and the real short today pack list, a reset after the journey, the
#         guide's order and a press of an option that is gone. It has its own PASS or FAIL line: exit code 0, the file named in the output, no
#         skipped test and full_plan_seconds= printed. The trap takes down whichever stack is up. The tier prints log_seconds=.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname="log$$"
  user=sam
  pw=ocudocket
  flow=OcuDocket.Test.Tier3.Flow.ApproveFlowTest
  staged=0
  session() { { cat; echo Halt; } | bash "$stack" session --name "$sname" SC | LC_ALL=C tr -d '\r' | LC_ALL=C grep '^RES '; }
  log_cleanup() {
    if [ "$staged" = 1 ]; then
      session > /dev/null <<LINES
Do ##class($flow).Unstage()
Write !,"RES unstaged"
LINES
    fi
    bash "$stack" down --name "$sname" >/dev/null 2>&1
  }
  trap 'log_cleanup; cleanup' EXIT
  [ -f "$tree/web/dist/index.html" ] || { echo "install-tier: $tree has no web/dist/index.html: build the tree with ci/release-tree.sh" >&2; exit 2; }

  log_t0=$SECONDS
  t0=$SECONDS
  up_out=$(bash "$stack" up --name "$sname" --from "$tree" 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ]; then
    pass "log stack: up from the tree ($((SECONDS - t0)) s)"
  else
    fail "log stack: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    exit 1
  fi
  sbase="http://127.0.0.1:$sport"

  # Step 2a on, then the stage: the test plug-ins planted, the test decisions and jobs listed, the log empty.
  staged=1
  t0=$SECONDS
  result=$(session <<LINES | sed -n 's/^RES staged //p'
Set ^OcuDocket.Config("steps") = "0 1 2a"
Set sc = ##class($flow).Stage(3, 1)
Write !,"RES staged ",\$Select(sc: "ok", 1: \$System.Status.GetErrorText(sc))
LINES
)
  echo "log_stage_seconds=$((SECONDS - t0))"
  if [ "$result" != ok ]; then
    fail "log stage: the stack was not staged: $result"
    exit 1
  fi
  if wait_status "$sbase/ocudocket/api" "$user" "$pw" 120; then
    pass "log stage: step 2a is on, and 3 decisions with their followers and the test job are listed"
  else
    fail "log stage: the stack was staged, but GET /v1/status did not answer 200 within 120 s"
    exit 1
  fi

  # The screens, on the production build the stack serves.
  checkout_web="$(cd "$(dirname "$0")/.." && pwd)/web"
  if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="$sbase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" OCD_SCREEN_RESET_DIR="$sdir" node_modules/.bin/playwright test browser/decision-log.spec.ts) > "$scratch/playwright-log.raw" 2>&1; then
      spec_rc=0
    else
      spec_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/playwright-log.raw" > "$scratch/playwright-log.out"
    grep -h 'approve_press_ms=\|approve_frames=\|restage_seconds=' "$scratch/playwright-log.out"
    if [ "$spec_rc" -eq 0 ] && grep -q 'decision-log\.spec\.ts' "$scratch/playwright-log.out" && ! grep -qi 'skipped' "$scratch/playwright-log.out" \
      && grep -q '^approve_press_ms=[0-9]' "$scratch/playwright-log.out" && grep -q '^approve_frames=[0-9]' "$scratch/playwright-log.out"; then
      pass "screen: decision-log.spec.ts ran and passed on the stack: Approve's progress line was on screen on every frame to the answer, the minimum-days change made on the Settings screen is the newest log entry with no link to a decision, the log holds its three entries as the API serves them in light and dark, the minimum days are put back to 14, the home view prints as the decision list, the settled decision opens read-only from its entry with no carried press and with the way back to the log (each of the two settles its own decision), and the address of one settled through the API, reloaded after a reset, opens the home view with banner 3 and the stack is staged again"
    else
      fail "screen: decision-log.spec.ts did not run, was skipped, failed or printed no measurement"
      tail -n 40 "$scratch/playwright-log.out"
    fi
    # The pack list, on the same stack after the decision log spec has staged it again: a pack list written through the executor, opened
    # from the log at 1024 x 768 in light and dark and read against what GET /v1/log served.
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="$sbase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/pack-list.spec.ts) > "$scratch/playwright-pack-list.raw" 2>&1; then
      pack_rc=0
    else
      pack_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/playwright-pack-list.raw" > "$scratch/playwright-pack-list.out"
    if [ "$pack_rc" -eq 0 ] && grep -q 'pack-list\.spec\.ts' "$scratch/playwright-pack-list.out" && ! grep -qi 'skipped' "$scratch/playwright-pack-list.out"; then
      pass "screen: pack-list.spec.ts ran and passed on the stack: the entry written through the executor opens its pack list from the log in light and dark, with its two groups and every line's seven cells as GET /v1/log served them, then the plan line, the open list stacks with its labels at 1280 and 1440 px, and it prints as a table with its head row on every page that holds a line, with no control, link or other entry"
    else
      fail "screen: pack-list.spec.ts did not run, was skipped or failed"
      tail -n 40 "$scratch/playwright-pack-list.out"
    fi
    # A press answered 503 no-outcome (Story 30.14, DW-757), on the same stack: the decision log spec has staged it again, so zz-t02 is open.
    # Two slow reconciles are queued ahead of an Approve; the page shows "not known yet", then the approved line, and never the failure notice.
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="$sbase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/no-outcome.spec.ts) > "$scratch/playwright-no-outcome.raw" 2>&1; then
      outcome_rc=0
    else
      outcome_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/playwright-no-outcome.raw" > "$scratch/playwright-no-outcome.out"
    grep -h 'no_outcome_seconds=\|late_apply_seconds=' "$scratch/playwright-no-outcome.out"
    if [ "$outcome_rc" -eq 0 ] && grep -q 'no-outcome\.spec\.ts' "$scratch/playwright-no-outcome.out" && ! grep -qi 'skipped' "$scratch/playwright-no-outcome.out" \
      && grep -q '^no_outcome_seconds=[0-9]' "$scratch/playwright-no-outcome.out" && grep -q '^late_apply_seconds=[0-9]' "$scratch/playwright-no-outcome.out"; then
      pass "screen: no-outcome.spec.ts ran and passed on the stack: an Approve queued behind two slow reconciles was answered 503 no-outcome, the screen showed the warning notice that says the outcome is not known yet with Approve offered again, then the approved line with the notice gone, and the failure notice never showed"
    else
      fail "screen: no-outcome.spec.ts did not run, was skipped, failed or printed no measurement"
      tail -n 40 "$scratch/playwright-no-outcome.out"
    fi
    # Step 3 as a whole (Story 26.3), on a stack of its own: the decision log's stack is staged with test decisions, so it is unstaged and
    # taken down first (one stack at a time), then a stack from the same tree with steps 1, 2a and 3 holds the full plan. The trap takes
    # down whichever stack is up.
    log_cleanup
    staged=0
    log_name=$sname
    left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$log_name" 'index($1, n)' | wc -l | tr -d ' ')
    if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then
      pass "the decision log stack is removed"
      sname="full$$"
      full_t0=$SECONDS
      full_up=$(bash "$stack" up --name "$sname" --from "$tree" --env 'OCUDOCKET_STEPS=1 2a 3' 2>&1)
      full_rc=$?
      fdir=$(stack_field "$full_up" dir)
      fport=$(stack_field "$full_up" port)
      if [ "$full_rc" -eq 0 ] && [ -d "$fdir" ] && [ -n "$fport" ]; then
        pass "full plan stack: up from the tree with steps 1, 2a and 3 ($((SECONDS - full_t0)) s)"
        if (cd "$checkout_web" && OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="http://127.0.0.1:$fport/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" OCD_SCREEN_RESET_DIR="$fdir" node_modules/.bin/playwright test browser/full-plan.spec.ts) > "$scratch/playwright-full-plan.raw" 2>&1; then
          full_spec_rc=0
        else
          full_spec_rc=1
        fi
        sed "s/$pw/(password)/g" "$scratch/playwright-full-plan.raw" > "$scratch/playwright-full-plan.out"
        grep -h 'full_plan_seconds=' "$scratch/playwright-full-plan.out"
        if [ "$full_spec_rc" -eq 0 ] && grep -q 'full-plan\.spec\.ts' "$scratch/playwright-full-plan.out" && ! grep -qi 'skipped' "$scratch/playwright-full-plan.out" \
          && grep -q '^full_plan_seconds=[0-9]' "$scratch/playwright-full-plan.out"; then
          pass "screen: full-plan.spec.ts ran and passed on a stack with steps 1, 2a and 3: the five decisions in the worked order with their groups and money, the strip, Sam's Monday journey with the guide off and the real short today pack list, a reset after the whole journey, the guide's order, and a press of an option the item no longer offers"
        else
          fail "screen: full-plan.spec.ts did not run, was skipped, failed or printed no measurement"
          tail -n 40 "$scratch/playwright-full-plan.out"
        fi
      else
        fail "full plan stack: ci/stack.sh up exited $full_rc: $(printf '%s\n' "$full_up" | tail -n 8)"
      fi
    else
      fail "the decision log stack is still there ($left projects)"
    fi
  else
    fail "screen: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium"
  fi

  log_seconds=$((SECONDS - log_t0))
  echo "log_seconds=$log_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo "### Decision log tier"
      echo ""
      echo "- log_seconds=$log_seconds"
    } >> "$GITHUB_STEP_SUMMARY"
  fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
