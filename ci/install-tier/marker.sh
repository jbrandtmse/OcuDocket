# --marker  runs only install.sh's reading of the installer's `failed` file on a real container (DW-75), on a stack that ci/stack.sh
#         starts from the tree and the tier always removes. It checks that `started`, which before-start wrote at the container's
#         start, equals the run identity read in the container another way (the boot id and process 1's start ticks); that install.sh's
#         own container-side command (taken from its text) answers "<recorded> <current>" with that identity twice, then the text.
#         Then, with the ready marker put aside so the container is not healthy: a failed file with a time an hour ahead and an
#         earlier run's identity record (install.sh prints nothing of it, waits on, and exits 0 once a detached command in the
#         container puts the ready marker back), and a failed file written now beside the current record (install.sh prints it and
#         exits 1). It prints marker_seconds=.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname="marker$$"
  trap 'bash "$stack" down --name "$sname" >/dev/null 2>&1; cleanup' EXIT
  marker_t0=$SECONDS
  f=/durable/ocudocket/failed
  stale_text="MARKER-TIER-STALE: an earlier run failed with this line"
  fresh_text="MARKER-TIER-FRESH: this run failed with this line"

  up_out=$(bash "$stack" up --name "$sname" --from "$tree" 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && wait_healthy "$sdir" 60; then
    pass "marker stack: up from the tree, installed and healthy ($((SECONDS - marker_t0)) s)"
  else
    fail "marker stack: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    exit 1
  fi

  # plant <text> <epoch> [<record>]: the marker file with that text, its modification time set to that epoch second (inside the
  # container); with a record, `started` holds it.
  plant() {
    in_tree_root "$sdir" sh -c "printf '%s\\n' '$1' > $f && touch -d @$2 $f"
    if [ -n "${3:-}" ]; then in_tree_root "$sdir" sh -c "printf '%s\\n' '$3' > $sf"; fi
  }
  sf=/durable/ocudocket/started

  # The container's current start, from Docker: the stale case holds only while this container is not started again.
  cid=$(cd "$sdir" && docker compose ps -q iris </dev/null 2>/dev/null)
  started_at=$(docker inspect -f '{{.State.StartedAt}}' "$cid" 2>/dev/null)
  if [ -z "$cid" ] || [ -z "$started_at" ]; then fail "marker: the container's start could not be read from Docker ('$started_at')"; exit 1; fi

  # The run identity, written by before-start at this container's start, against another way of reading it: the boot id by cat
  # and process 1's start ticks by awk (install.sh and before-start cut the field).
  real_id=$(in_tree_root "$sdir" cat $sf | head -n 1 | tr -d '\r')
  oracle_boot=$(in_tree_root "$sdir" cat /proc/sys/kernel/random/boot_id | tr -d '\r\n')
  oracle_ticks=$(in_tree_root "$sdir" awk '{ s = $0; sub(/^.*\) /, "", s); split(s, a, " "); print a[20] }' /proc/1/stat | tr -d '\r\n')
  case $oracle_boot:$oracle_ticks in
    *[!0-9a-fA-F:-]* | :* | *:) fail "marker: the container's run identity could not be read ('$oracle_boot:$oracle_ticks')"; exit 1 ;;
  esac
  if [ "$real_id" = "$oracle_boot:$oracle_ticks" ]; then
    pass "marker: started, written by before-start, equals the container's boot id and process 1's start ticks ($oracle_ticks)"
  else
    fail "marker: started holds '$real_id', the container's identity is '$oracle_boot:$oracle_ticks'"
    exit 1
  fi

  # The command: install.sh's own marker command, taken from its text, run in the container over a failed file with the current
  # record. Its first line must be that identity twice, then the text.
  # The text is evaluated only when it ends with the command's own closing line, so a changed ending never runs the rest of install.sh.
  marker_text=$(sed -n "/^marker_command='/,/^cat \"\$f\"'/p" "$sdir/install.sh")
  case $marker_text in
    "marker_command='"*$'\n''cat "$f"'"'") eval "$marker_text" ;;
    *) fail "marker: install.sh holds no marker_command that ends with its cat line"; exit 1 ;;
  esac
  if [ -z "${marker_command:-}" ]; then fail "marker: install.sh holds no marker_command"; exit 1; fi
  plant "$stale_text" "$(date +%s)"
  read_out=$(cd "$sdir" && docker compose exec -T iris sh -c "$marker_command" 2>/dev/null </dev/null)
  first_line=${read_out%%$'\n'*}
  if [ "$first_line" = "$real_id $real_id" ] && [ "${read_out#*$'\n'}" = "$stale_text" ]; then
    pass "marker: the container-side read answers the recorded and the current identity (equal), then the text"
  else
    fail "marker: the read answered '$first_line' (wanted '$real_id $real_id'), text '${read_out#*$'\n'}'"
  fi
  # No record: the first word is "-".
  in_tree_root "$sdir" mv $sf $sf.keep
  read_out=$(cd "$sdir" && docker compose exec -T iris sh -c "$marker_command" 2>/dev/null </dev/null)
  first_line=${read_out%%$'\n'*}
  in_tree_root "$sdir" mv $sf.keep $sf
  if [ "$first_line" = "- $real_id" ]; then
    pass "marker: with no started file the read answers '-' for the record"
  else
    fail "marker: with no started file the read answered '$first_line' (wanted '- $real_id')"
  fi

  # Stale: the failed file has an earlier run's record (and a time an hour ahead, which is not looked at). The ready marker is put
  # aside so the container turns unhealthy (install.sh then reads the marker), and a detached command in the container puts it
  # back after 25 s, so the install ends healthy. install.sh must not print the stale text, must wait on, and must exit 0.
  plant "$stale_text" $(($(date +%s) + 3600)) "00000000-0000-4000-8000-000000000000:1"
  in_tree_root "$sdir" mv /durable/ocudocket/ready /durable/ocudocket/ready.keep
  if wait_healthy "$sdir" 120 not; then
    (cd "$sdir" && docker compose exec -d -u root iris sh -c 'sleep 25; mv /durable/ocudocket/ready.keep /durable/ocudocket/ready' </dev/null >/dev/null 2>&1)
    stale_out=$(cd "$sdir" && OCUDOCKET_INSTALL_POLL=2 OCUDOCKET_INSTALL_WAIT=240 bash ./install.sh 2>&1 </dev/null)
    stale_rc=$?
    if [ "$stale_rc" -eq 0 ] && ! printf '%s\n' "$stale_out" | grep -qF "$stale_text" \
      && printf '%s\n' "$stale_out" | grep -q '^Waiting, ' && printf '%s\n' "$stale_out" | grep -q 'OcuDocket is ready after'; then
      pass "stale marker: install.sh does not print a failed file with an earlier run's record, waits on while the container is not healthy, and exits 0"
    else
      fail "stale marker: install.sh exited $stale_rc; $(printf '%s\n' "$stale_out" | tail -n 5 | tr '\n' '|' | cut -c1-400)"
    fi
    # The case holds only if the stale file was there all along: the same container, not restarted (a start would remove the file).
    if [ "$(in_tree_root "$sdir" cat $f)" = "$stale_text" ] && [ "$(docker inspect -f '{{.State.StartedAt}}' "$cid" 2>/dev/null)" = "$started_at" ]; then
      pass "stale marker: the stale file was still there after install.sh, in the same container start"
    else
      fail "stale marker: the stale file is gone or the container was started again while install.sh ran"
    fi
  else
    fail "stale marker: the container did not turn unhealthy within 120 s of the ready marker being put aside"
    in_tree_root "$sdir" mv /durable/ocudocket/ready.keep /durable/ocudocket/ready
  fi
  if ! wait_healthy "$sdir" 60; then
    fail "stale marker: the container is not healthy again"
    exit 1
  fi

  # Fresh: the failed file is written now, inside the container, beside the current run's record (put back first). install.sh
  # prints it and exits 1 at once.
  in_tree_root "$sdir" sh -c "printf '%s\\n' '$real_id' > $sf"
  in_tree_root "$sdir" sh -c "printf '%s\\n' '$fresh_text' > $f"
  in_tree_root "$sdir" mv /durable/ocudocket/ready /durable/ocudocket/ready.keep
  if wait_healthy "$sdir" 120 not; then
    fresh_out=$(cd "$sdir" && OCUDOCKET_INSTALL_POLL=2 OCUDOCKET_INSTALL_WAIT=240 bash ./install.sh 2>&1 </dev/null)
    fresh_rc=$?
    if [ "$fresh_rc" -eq 1 ] && printf '%s\n' "$fresh_out" | grep -qF "$fresh_text" && ! printf '%s\n' "$fresh_out" | grep -qF "$stale_text"; then
      pass "fresh marker: install.sh prints a failed file of the current run, and exits 1"
    else
      fail "fresh marker: install.sh exited $fresh_rc; $(printf '%s\n' "$fresh_out" | tail -n 5 | tr '\n' '|' | cut -c1-400)"
    fi
  else
    fail "fresh marker: the container did not turn unhealthy within 120 s of the ready marker being put aside"
  fi
  in_tree_root "$sdir" rm -f /durable/ocudocket/failed
  in_tree_root "$sdir" mv /durable/ocudocket/ready.keep /durable/ocudocket/ready

  marker_seconds=$((SECONDS - marker_t0))
  bash "$stack" down --name "$sname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$sname" 'index($1, n)' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "down: the marker stack is removed"; else fail "down: the marker stack is still there ($left projects)"; fi
  echo "marker_seconds=$marker_seconds"
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
