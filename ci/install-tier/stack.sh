# --stack  runs only the stack tier (with no --bi: the stack's .env holds COMPOSE_PROFILES= after the port line, and no superset container), on stacks that ci/stack.sh starts under a scratch OCD_STACK_ROOT and always removes: up from the
#         tree, the status call on the printed url (200, an envelope, `status` among the features), a second up that keeps the
#         port, a version change built and started with no flag (refused, with the installed version unchanged), reload from
#         the changed tree (a new capture, an account made after the old one gone, the new version installed, and no ready
#         marker between the reload's restore and the new capture; it prints reload_seconds=), restore (reset number plus 1; before it the
#         test hooks OcuDocket.Store.State.Moved() and StopChanges() run, and the status call shows changesStopped true and the change
#         number plus 1, then changesStopped false and the earlier change number after the restore), a start with an unknown flag, an empty flag and a restore flag
#         with no saved copy (each a plain `failed`, the flag kept, recovered by restore) and
#         down (no project, volume or folder left). The first up passes OCUDOCKET_WEATHER_SOURCE and OCUDOCKET_FRESH_AFTER with --env, and a
#         session shows Config answering that address, 10 (the default weather minutes) and 7.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname="it$$"
  changed=""
  stack_cleanup() {
    bash "$stack" down --name "$sname" >/dev/null 2>&1
    [ -z "$changed" ] || rm -rf "$changed"
  }
  trap 'stack_cleanup; cleanup' EXIT
  user=sam
  pw=ocudocket

  t0=$SECONDS
  up_out=$(bash "$stack" up --name "$sname" --from "$tree" --env OCUDOCKET_WEATHER_SOURCE=http://127.0.0.1:9/zz --env OCUDOCKET_FRESH_AFTER=7 2>&1)
  up_rc=$?
  up_seconds=$((SECONDS - t0))
  sproject=$(stack_field "$up_out" project)
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -n "$sproject" ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ "$surl" = "http://127.0.0.1:$sport/ocudocket/api" ]; then
    pass "stack up: project $sproject, port $sport, url printed ($up_seconds s)"
  else
    fail "stack up: exit $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    exit 1
  fi
  if [ "$sport" -ge 24000 ] && [ "$sport" -le 24999 ] && [ "$(head -n 1 "$sdir/.env")" = "OCUDOCKET_WEB_PORT=$sport" ] \
    && [ "$(tail -n +2 "$sdir/.env" | tr '\n' ' ')" = "COMPOSE_PROFILES= OCUDOCKET_WEATHER_SOURCE=http://127.0.0.1:9/zz OCUDOCKET_FRESH_AFTER=7 " ]; then
    pass "stack up: the port is in 24000-24999 and pinned first in .env, followed by the empty profile line (no Superset) and the two --env lines"
  else
    fail "stack up: port $sport, .env '$(cat "$sdir/.env" 2>/dev/null)'"
  fi

  # A stack without --bi has no Superset: no bi_url line, no secret in .env, and no superset container.
  bi_services=$(cd "$sdir" && docker compose ps --all --format '{{.Service}}' </dev/null 2>/dev/null | sort | tr '\n' ' ')
  if [ -z "$(stack_field "$up_out" bi_url)" ] && [ "$bi_services" = "iris " ] && ! grep -qE 'SUPERSET|OCUDOCKET_BI' "$sdir/.env"; then
    pass "stack up: with no --bi there is no bi_url line, no superset container and no secret in .env"
  else
    fail "stack up: bi_url '$(stack_field "$up_out" bi_url)', containers '$bi_services', .env holds a Superset name: $(grep -c -E 'SUPERSET|OCUDOCKET_BI' "$sdir/.env")"
  fi

  # The integration row: the status call on the printed url.
  code=$(http "$scratch/st1.json" -u "$user:$pw" "$surl/v1/status")
  if [ "$code" = 200 ] && [ "$(json "$scratch/st1.json" "'status' in j['data']['features']")" = True ] \
    && [ "$(json "$scratch/st1.json" 'sorted(j.keys())')" = "['asOf', 'asOfText', 'data', 'dataset', 'stateVersion']" ]; then
    pass "stack: the status call on url answers 200 with an envelope and status among the features"
  else
    fail "stack: the status call answers $code: $(head -c 200 "$scratch/st1.json")"
  fi
  cap1=$(json "$scratch/st1.json" 'j["data"]["capturedAt"]')
  rn1=$(json "$scratch/st1.json" 'j["data"]["resetNumber"]')

  # The configuration: the values the stack was started with are answered, the default stays.
  cat > "$scratch/cfg.cos" <<'EOF'
Write !,"RES weather ",##class(OcuDocket.Core.Config).WeatherSource()
Write !,"RES minutes ",##class(OcuDocket.Core.Config).WeatherMinutes()
Write !,"RES after ",##class(OcuDocket.Core.Config).FreshAfter()
Halt
EOF
  cfg=$(bash "$stack" session --dir "$sdir" SC < "$scratch/cfg.cos" | grep '^RES ' | tr '\n' '|')
  if [ "$cfg" = "RES weather http://127.0.0.1:9/zz|RES minutes 10|RES after 7|" ]; then
    pass "stack: Config answers the weather address, 10 weather minutes and 7 fresh-after minutes from the --env values"
  else
    fail "stack: Config answers '$cfg'"
  fi

  # A second up keeps the port and installs nothing.
  again=$(bash "$stack" up --name "$sname" --from "$tree" 2>&1)
  if [ "$(stack_field "$again" port)" = "$sport" ]; then pass "stack up: a second up on a healthy stack prints the same port"; else fail "stack up: a second up printed '$again'"; fi
  info=$(bash "$stack" info --name "$sname" 2>&1)
  if [ "$(stack_field "$info" port)" = "$sport" ] && [ "$(stack_field "$info" project)" = "$sproject" ]; then pass "stack info: prints the project, folder, port and url"; else fail "stack info: '$info'"; fi

  # An account made after the capture, to show that a reload brings the saved copy back.
  ptest="Ocd-$(date +%s)-$$"
  cat > "$scratch/sa.cos" <<EOF
Write !,"RES probe ",##class(Security.Users).Create("ocdreload","OcuDocket_User","$ptest","Probe","SC",,,0,1)
Halt
EOF
  bash "$stack" session --dir "$sdir" %SYS < "$scratch/sa.cos" | grep '^RES ' >/dev/null
  tok=$(token "$surl" ocdreload "$ptest" "$scratch/sl.json")
  if [ -n "$tok" ] && [ "$tok" != "?" ]; then pass "stack: an account made after the capture signs in"; else fail "stack: the account made after the capture cannot sign in"; fi

  # A version change built and started with no flag is refused, and the installed version stays.
  changed="$scratch/changed-tree"
  mkdir -p "$changed" && cp -R "$tree/." "$changed/" && rm -f "$changed/.env"
  old_version=$(sed -n 's/.*<Version>\([^<]*\)<\/Version>.*/\1/p' "$tree/module.xml" | head -n 1)
  new_version="${old_version%.*}.$((${old_version##*.} + 1))"
  sed "s#<Version>$old_version</Version>#<Version>$new_version</Version>#" "$tree/module.xml" > "$changed/module.xml"
  cp "$changed/module.xml" "$sdir/module.xml"
  if (cd "$sdir" && docker compose build </dev/null >/dev/null 2>&1) && (cd "$sdir" && docker compose up -d --force-recreate --no-build </dev/null >/dev/null 2>&1); then
    t0=$SECONDS
    refused=""
    while [ $((SECONDS - t0)) -lt 120 ]; do
      refused=$(in_tree "$sdir" cat /durable/ocudocket/failed | tr -d '\r')
      [ -z "$refused" ] || break
      sleep 2
    done
    refuse_seconds=$((SECONDS - t0))
    if printf '%s\n' "$refused" | grep -qF "$new_version" && printf '%s\n' "$refused" | grep -qF "$old_version" && printf '%s\n' "$refused" | grep -q 'new volume' \
      && ! in_tree "$sdir" test -f /durable/ocudocket/ready; then
      pass "version refusal: failed names both versions ($old_version in the copy, $new_version in the image) and no marker is written ($refuse_seconds s)"
    else
      fail "version refusal: failed holds '$refused'"
    fi
    cat > "$scratch/ver.cos" <<'EOF'
Zn "SC"
Write !,"RES version ",##class(%IPM.Storage.Module).NameOpen("ocudocket").VersionString
Halt
EOF
    installed=$(bash "$stack" session --dir "$sdir" SC < "$scratch/ver.cos" | grep '^RES ')
    if [ "$installed" = "RES version $old_version" ]; then pass "version refusal: the installed version is unchanged ($old_version)"; else fail "version refusal: the installed version reads '$installed'"; fi
    hc=$(cd "$sdir" && docker compose ps --all --format '{{.State}} {{.Health}}' iris </dev/null)
    if [ "$hc" != "running healthy" ]; then pass "version refusal: the container is not healthy ($hc)"; else fail "version refusal: the container is healthy"; fi
  else
    fail "version refusal: the changed image could not be built or started"
  fi

  # Reload from the changed tree: a new capture, the later account gone, the new version installed, no ready in between.
  t0=$SECONDS
  reload_out=$(bash "$stack" reload --name "$sname" --from "$changed" 2>&1)
  reload_rc=$?
  reload_seconds=$((SECONDS - t0))
  if [ "$reload_rc" -eq 0 ] && [ "$(stack_field "$reload_out" port)" = "$sport" ]; then
    pass "reload: ci/stack.sh reload succeeded in $reload_seconds s"
  else
    fail "reload: exit $reload_rc: $(printf '%s\n' "$reload_out" | tail -n 8)"
  fi
  cap2="?"
  rn2="?"
  if wait_status "$surl" "$user" "$pw" 60; then
    code=$(http "$scratch/st2.json" -u "$user:$pw" "$surl/v1/status")
    cap2=$(json "$scratch/st2.json" 'j["data"]["capturedAt"]')
    rn2=$(json "$scratch/st2.json" 'j["data"]["resetNumber"]')
    if [ "$cap2" != "?" ] && [ "$cap2" != "$cap1" ] && [ "$rn2" != "?" ] && [ "$rn2" -gt "$rn1" ]; then
      pass "reload: a new capture (capturedAt $cap1 then $cap2, resetNumber $rn1 then $rn2)"
    else
      fail "reload: capturedAt $cap1 then $cap2, resetNumber $rn1 then $rn2"
    fi
    code=$(http "$scratch/sl2.json" -X POST -H 'Content-Type: application/json' -d "{\"user\":\"ocdreload\",\"password\":\"$ptest\"}" "$surl/login")
    if [ "$code" = 401 ]; then pass "reload: the account made after the old capture is gone (401)"; else fail "reload: that account answers $code"; fi
    installed=$(bash "$stack" session --dir "$sdir" SC < "$scratch/ver.cos" | grep '^RES ')
    if [ "$installed" = "RES version $new_version" ]; then pass "reload: the installed version is the new one ($new_version)"; else fail "reload: the installed version reads '$installed'"; fi
  else
    fail "reload: the status call does not answer after the reload"
  fi
  log_text=$(in_tree "$sdir" cat /durable/ocudocket/log | tr -d '\r')
  between=$(printf '%s\n' "$log_text" | awk '/reload begins/ { inside = 1; ready = 0; next } inside && /after-start: ready/ { ready = 1 } inside && /capture done/ { print ready; inside = 0 }' | tail -n 1)
  if [ "$between" = 0 ]; then pass "reload: no ready line falls between reload begins and capture done"; else fail "reload: ready between the restore and the capture ('$between')"; fi
  if wait_healthy "$sdir" 60; then pass "reload: the container is healthy after the new capture"; else fail "reload: the container is not healthy"; fi

  # The instance state: the test hooks move the change number and stop changes, and the status call shows both.
  cn0=$(json "$scratch/st2.json" 'j["data"]["stateVersion"].split("-")[1]')
  cat > "$scratch/hook.cos" <<'EOF'
Do ##class(OcuDocket.Store.State).Moved()
Do ##class(OcuDocket.Store.State).StopChanges()
Write !,"RES hooks ",##class(OcuDocket.Store.State).ChangeNumber()," ",##class(OcuDocket.Store.State).ChangesStopped()
Halt
EOF
  bash "$stack" session --dir "$sdir" SC < "$scratch/hook.cos" | grep '^RES ' >/dev/null
  code=$(http "$scratch/st2h.json" -u "$user:$pw" "$surl/v1/status")
  if [ "$code" = 200 ] && [ "$(json "$scratch/st2h.json" 'j["data"]["changesStopped"]')" = True ] \
    && [ "$(json "$scratch/st2h.json" 'j["data"]["stateVersion"].split("-")[1]')" = "$(plus1 "$cn0")" ]; then
    pass "state: after the hooks the status call shows changesStopped true and the change number $cn0 plus 1"
  else
    fail "state: after the hooks the status call answers $code: $(head -c 300 "$scratch/st2h.json")"
  fi

  # Restore: the reset number goes up by 1, changes are no longer stopped and the change number is the capture's.
  bash "$stack" restore --name "$sname" >/dev/null 2>&1
  restore_rc=$?
  if wait_status "$surl" "$user" "$pw" 60 && [ "$restore_rc" -eq 0 ]; then
    code=$(http "$scratch/st3.json" -u "$user:$pw" "$surl/v1/status")
    if [ "$(json "$scratch/st3.json" 'j["data"]["resetNumber"]')" = "$(plus1 "$rn2")" ]; then pass "restore: ci/stack.sh restore adds 1 to the reset number"; else fail "restore: resetNumber $(json "$scratch/st3.json" 'j["data"]["resetNumber"]') (was $rn2)"; fi
    if [ "$(json "$scratch/st3.json" 'j["data"]["changesStopped"]')" = False ] && [ "$(json "$scratch/st3.json" 'j["data"]["stateVersion"].split("-")[1]')" = "$cn0" ]; then
      pass "restore: changes are not stopped and the change number is the capture's ($cn0)"
    else
      fail "restore: changesStopped $(json "$scratch/st3.json" 'j["data"]["changesStopped"]'), stateVersion $(json "$scratch/st3.json" 'j["data"]["stateVersion"]') (the change number was $cn0)"
    fi
  else
    fail "restore: ci/stack.sh restore ended with $restore_rc or the status call does not answer"
  fi

  # (QA, DW-2) A start whose flag the container cannot act on, on the real instance: an unknown verb, an empty flag, and a restore
  # with no saved copy. Each ends in a plain `failed` (the unknown verb quoted), the flag kept, no ready marker, the container
  # running; ci/stack.sh restore (reset.sh, which overwrites the flag) then recovers with the reset number plus 1, or, with the
  # saved copy still hidden, refuses with its own plain line, exit 1, and changes nothing.
  rn_now=$(json "$scratch/st3.json" 'j["data"]["resetNumber"]')
  dw2_case() { # dw2_case <label> <flag text> <failed must contain> <hide saved: 0|1>
    local label=$1 text=$2 want=$3 hide=$4 line="" t1=$SECONDS hc ok_state=0
    [ "$hide" -eq 0 ] || in_tree "$sdir" mv /durable/ocudocket/saved /durable/ocudocket/saved.hidden
    in_tree "$sdir" sh -c "printf '%s\\n' '$text' > /durable/ocudocket/flag.tmp && mv -f /durable/ocudocket/flag.tmp /durable/ocudocket/flag"
    (cd "$sdir" && docker compose restart iris </dev/null >/dev/null 2>&1)
    while [ $((SECONDS - t1)) -lt 90 ]; do
      line=$(in_tree "$sdir" cat /durable/ocudocket/failed | tr -d '\r')
      [ -z "$line" ] || break
      sleep 2
    done
    hc=$(cd "$sdir" && docker compose ps --all --format '{{.State}} {{.Health}}' iris </dev/null)
    if [ -n "$line" ] && printf '%s\n' "$line" | grep -qF "$want" && [ "$(printf '%s\n' "$line" | wc -l | tr -d ' ')" = 1 ] \
      && ! printf '%s\n' "$line" | grep -qiE 'error #|<[A-Z]+>|password' && ! in_tree "$sdir" test -f /durable/ocudocket/ready \
      && in_tree "$sdir" test -f /durable/ocudocket/flag && [ "$hc" != "running healthy" ] && [ "${hc%% *}" = running ]; then
      pass "$label: failed holds one plain line naming the cause, the flag is kept, no ready marker, the container runs ($((SECONDS - t1)) s)"
    else
      fail "$label: failed '$line', container '$hc'"
    fi
  }
  dw2_recover() { # dw2_recover <label>
    local label=$1 out_r rc_r
    out_r=$(bash "$stack" restore --name "$sname" 2>&1)
    rc_r=$?
    if [ "$rc_r" -eq 0 ] && wait_status "$surl" "$user" "$pw" 60; then
      http "$scratch/st4.json" -u "$user:$pw" "$surl/v1/status" >/dev/null
      if [ "$(json "$scratch/st4.json" 'j["data"]["resetNumber"]')" = "$(plus1 "$rn_now")" ] && ! in_tree "$sdir" test -e /durable/ocudocket/failed; then
        rn_now=$(plus1 "$rn_now")
        pass "$label: ci/stack.sh restore recovers (resetNumber plus 1, no failed left)"
      else
        fail "$label: after the restore resetNumber is $(json "$scratch/st4.json" 'j["data"]["resetNumber"]') (expected $(plus1 "$rn_now")) or failed is left"
      fi
    else
      fail "$label: ci/stack.sh restore exit $rc_r: $(printf '%s\n' "$out_r" | tail -n 3)"
    fi
  }
  dw2_case "unknown flag" bogus "'bogus'" 0
  dw2_recover "unknown flag"
  dw2_case "empty flag" "" "empty" 0
  dw2_recover "empty flag"
  dw2_case "restore with no saved copy" restore "there is none" 1
  out_r=$(bash "$stack" restore --name "$sname" 2>&1)
  rc_r=$?
  if [ "$rc_r" -eq 1 ] && printf '%s\n' "$out_r" | grep -q 'no saved copy' && printf '%s\n' "$out_r" | grep -q 'Nothing was changed'; then
    pass "restore with no saved copy: reset.sh refuses with its own plain line, exit 1, nothing changed"
  else
    fail "restore with no saved copy: reset.sh exit $rc_r: $(printf '%s\n' "$out_r" | tail -n 3)"
  fi
  in_tree "$sdir" mv /durable/ocudocket/saved.hidden /durable/ocudocket/saved
  dw2_recover "restore with no saved copy, once the copy is back"

  # Down: nothing is left.
  bash "$stack" down --name "$sname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v p="$sproject" '$1 == p' | wc -l | tr -d ' ')
  vols=$(docker volume ls -q 2>/dev/null | grep -c "^${sproject}_")
  imgs=$(docker image ls --format '{{.Repository}}' 2>/dev/null | grep -c "^${sproject}-")
  if [ "$left" = 0 ] && [ "$vols" = 0 ] && [ "$imgs" = 0 ] && [ ! -e "$sdir" ]; then
    pass "down: no project, volume, image or folder is left"
  else
    fail "down: projects $left, volumes $vols, images $imgs, folder $([ -e "$sdir" ] && echo present || echo gone)"
  fi
  echo "stack_up_seconds=$up_seconds"
  echo "refuse_seconds=${refuse_seconds:-?}"
  echo "reload_seconds=$reload_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo "### Stack tier"
      echo ""
      echo "- stack_up_seconds=$up_seconds"
      echo "- reload_seconds=$reload_seconds"
    } >> "$GITHUB_STEP_SUMMARY"
  fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
