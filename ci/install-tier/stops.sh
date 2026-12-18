# --stops  runs only the two README installs that must fail after the package loaded or while it loaded, on a copy of the tree (<tree>-stops,
#         whose .env holds COMPOSE_PROFILES= (no Superset) and its own compose project and a port from 25000-25999, by tree_env)
#         into which it writes a test-only plug-in zz-figures with its expected file (the carriers' row count, minimum-days and the as-of
#         date, from the copy's manifest) and, for the second run, a test-only install-time command ZzStop whose Run fails, plus files that
#         must stay unread (a wrong-valued file of a plug-in whose step is off, one of an owner that is no plug-in, one for another as-of
#         date); nothing of them is committed. Each case starts a fresh volume (docker compose down -v, then a build of the copy) and runs
#         the README's `install` block word for word, on the copy with only its own probes (figures takes ZzStop out again), so the cases
#         pass in either order; the project is always removed at the end (and on failure). It prints stops_seconds=.
#           figures      the expected file says minimum-days 22 and the install works out 21: install.sh exits 1 and shows the figure stop
#                        (it names zz-figures/minimum-days, the figure the install works out and the one the file says, the file, and ends
#                        with the clean-instance sentence, and then the remains sentence of Installer.RemainsMessage, which names
#                        ocudocket_service and the custom object OcuSetting with its records) after the 17 dataset lines and the one figure line for carrier-rows, with no
#                        `ERROR #`; the log has `STEP package FAILED` and one `RESULT FAILED` line that holds the whole stop (it keeps the
#                        package manager's `ERROR #5001: ` prefix, which install.sh and `failed` drop; the cut of the line is 1000
#                        characters); `failed` holds the line; there is no
#                        flag, saved copy or ready marker; the module is not installed; every product table is empty after the rollback; and
#                        nothing of OcuDocket remains but ocudocket_service and SC.Data.OcuSetting (it prints stops_figures_residue= and fails
#                        on anything else);
#           after-install  the expected file matches and ZzStop does not end applied: the 17 dataset lines and the three figure lines show,
#                        then install.sh exits 1 with the plain failure line; the log has `STEP after-install FAILED` and the `RESULT FAILED`
#                        line with the stop message of the command and no `ERROR #`; `failed` holds `OcuDocket could not be installed: ` and
#                        that message; and there is no flag, saved copy or ready marker.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  custom="$tree-stops"
  down_tree "$custom"
  rm -rf "$custom"
  cp -R "$tree" "$custom" && printf 'COMPOSE_PROFILES=\n' > "$custom/.env"
  tree_env "$custom"
  stops_t0=$SECONDS
  read -r snap rows <<EOF
$(probe_values "$custom")
EOF

  # stops_fresh: a new volume and an image built from the copy as it is now (the README's block only starts what is built).
  stops_fresh() {
    (cd "$custom" && docker compose down -v </dev/null >/dev/null 2>&1)
    (cd "$custom" && docker compose build </dev/null >/dev/null 2>&1)
  }

  # stops_state <label> <failed text>: what a refused first install leaves in the sibling folder and in the log: the `failed` line, no
  # flag, no saved copy and no ready marker.
  stops_state() {
    local label=$1 text=$2
    if [ "$(in_tree "$custom" cat /durable/ocudocket/failed | tr -d '\r')" = "$text" ]; then pass "$label: failed holds '$text'"; else fail "$label: failed holds '$(in_tree "$custom" cat /durable/ocudocket/failed | tr -d '\r')'"; fi
    if in_tree "$custom" sh -c 'test ! -e /durable/ocudocket/flag && test ! -e /durable/ocudocket/saved && test ! -e /durable/ocudocket/ready'; then
      pass "$label: there is no flag, no saved copy and no ready marker"
    else
      fail "$label: the sibling folder holds a flag, a saved copy or a ready marker: $(in_tree "$custom" ls /durable/ocudocket | tr '\n' ' ')"
    fi
  }

  # The differing figure: the package loads and the comparison after the dataset load stops the install. The copy holds only this
  # case's probes: the install-time command of after-install is taken out again when that case ran first.
  stops_figures() {
    local out rc expected remains log result
    rm -f "$custom/src/OcuDocket/Test/Flow/ZzStop.cls"
    write_figures_probe "$custom" differs
    stops_fresh
    out=$(run_block "$custom" install 2>&1)
    rc=$?
    printf '%s\n' "$out" | tr -d '\r' | grep -v '^Waiting, ' > "$scratch/stops-figures.out"
    cat "$scratch/stops-figures.out"
    expected=$(installer_text --figure DifferDetail figure=zz-figures/minimum-days worked=21 "file=expected/supplied/$snap/zz-figures.json" expected=22)
    remains=$(installer_text RemainsMessage account=ocudocket_service "objects=the custom object OcuSetting with its records")
    expected="$expected $remains"
    if [ "$rc" -eq 1 ] && grep -qF "$expected" "$scratch/stops-figures.out"; then
      pass "figures: install.sh exits 1 and shows the figure stop: zz-figures/minimum-days works out 21 and the file says 22, ending with the clean-instance sentence and then the remains sentence, which names ocudocket_service and the custom object OcuSetting with its records and says to start again on a new volume"
    else
      fail "figures: install.sh ended with $rc, and the stop is not as expected (wanted '$expected')"
    fi
    if checks_ok plain 17 "$scratch/stops-figures.out" && [ "$(grep '^zz-figures/' "$scratch/stops-figures.out")" = "$(figure_lines supplied "$snap" "$rows" '' | sed -n 1p)" ]; then
      pass "figures: install.sh shows the 17 dataset lines and one figure line, for carrier-rows"
    else
      fail "figures: the lines of the checks are not as expected: $(grep '^zz-' "$scratch/stops-figures.out" | tr '\n' '|')"
    fi
    log=$(in_tree "$custom" cat /durable/ocudocket/log | tr -d '\r')
    result=$(printf '%s\n' "$log" | grep '^RESULT FAILED ')
    if printf '%s\n' "$log" | grep -qx 'STEP package FAILED' && [ "$(printf '%s\n' "$result" | wc -l | tr -d ' ')" = 1 ] && [ -n "$result" ]; then
      pass "figures: the log has STEP package FAILED and one RESULT FAILED line"
    else
      fail "figures: the log lacks STEP package FAILED or holds no single RESULT FAILED line: $(printf '%s\n' "$log" | grep -E '^(STEP|RESULT)' | tail -n 4)"
    fi
    if printf '%s\n' "$result" | grep -qF "$expected"; then pass "figures: the RESULT FAILED line carries the whole stop, its last sentence included (the line is cut at 2000 characters)"; else fail "figures: the RESULT FAILED line does not carry the whole stop: '$result'"; fi
    if ! grep -q 'ERROR #' "$scratch/stops-figures.out"; then pass "figures: install.sh shows no ERROR # (the line of the log keeps the package manager's prefix, which the failed file and install.sh drop)"; else fail "figures: install.sh shows an ERROR # prefix"; fi
    stops_state figures "OcuDocket could not be installed: the package did not load: $expected"
    nothing_remains "stops figures" "service=1 custom=2" "$custom"
    if table_state "$custom" | state_check empty; then pass "figures: every product table is empty after the rollback"; else fail "figures: product rows survived the rollback: $(table_state "$custom" | awk '{printf "%s=%s ", $3, $4}')"; fi
  }

  # The failing step after the install (DW-49): the figures match, the package loads, and the install-time command does not end applied.
  stops_after_install() {
    local out rc message log result
    write_figures_probe "$custom" match
    write_stop_probe "$custom"
    stops_fresh
    out=$(run_block "$custom" install 2>&1)
    rc=$?
    printf '%s\n' "$out" | tr -d '\r' | grep -v '^Waiting, ' > "$scratch/stops-after.out"
    cat "$scratch/stops-after.out"
    message=$(installer_text CommandMessage class=OcuDocket.Test.Flow.ZzStop)
    if [ "$rc" -eq 1 ] && grep -qxF "OcuDocket could not be installed: $message" "$scratch/stops-after.out"; then
      pass "after-install: install.sh exits 1 and prints the plain line: OcuDocket could not be installed: $message"
    else
      fail "after-install: install.sh ended with $rc and the line is not as expected (wanted '$message')"
    fi
    if checks_ok plain 17 "$scratch/stops-after.out" && [ "$(grep '^zz-figures/' "$scratch/stops-after.out")" = "$(figure_lines supplied "$snap" "$rows" '')" ]; then
      pass "after-install: install.sh shows the 17 dataset lines and the three figure lines before the failure"
    else
      fail "after-install: the lines of the checks are not as expected: $(grep '^zz-' "$scratch/stops-after.out" | tr '\n' '|')"
    fi
    log=$(in_tree "$custom" cat /durable/ocudocket/log | tr -d '\r')
    result=$(printf '%s\n' "$log" | awk '/^STEP after-install FAILED$/ { found = 1; next } found && /^RESULT / { print; exit }')
    if [ "$result" = "RESULT FAILED $message" ]; then
      pass "after-install: the log has STEP after-install FAILED, then RESULT FAILED $message, with no ERROR #"
    else
      fail "after-install: the log's RESULT line after STEP after-install FAILED is '$result': $(printf '%s\n' "$log" | grep -E '^(STEP|RESULT)' | tail -n 4)"
    fi
    stops_state after-install "OcuDocket could not be installed: $message"
  }

  for c in $stops_cases; do
    case $c in
      figures) stops_figures ;;
      after-install) stops_after_install ;;
    esac
  done
  echo "stops_seconds=$((SECONDS - stops_t0))"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then printf '### Stops tier\n\n- stops_seconds=%s\n' "$((SECONDS - stops_t0))" >> "$GITHUB_STEP_SUMMARY"; fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
