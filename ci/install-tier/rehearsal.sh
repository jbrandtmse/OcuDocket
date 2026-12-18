# --rehearsal [docker|ipm]  the rehearsal of the README install on a clean machine (Story 30.15): the README's blocks of the release
#   tree, run word for word and timed, with one JSON record of what happened and a job summary. The tree is the one
#   ci/release-tree.sh assembles; the case adds only tree_env --no-port (the compose project line and the weather pin), so that
#   ./install.sh picks the port itself, as it does on a reader's machine. Every check prints PASS or FAIL and the case goes on to the
#   next one; the record and the summary are always written, and the run fails at the end. The record is the file OCD_REHEARSAL_RECORD
#   names (default: ocd-rehearsal.json in TMPDIR, outside the case's scratch folder, which is removed at the end); the summary goes to
#   GITHUB_STEP_SUMMARY when it is set.
#   No password, .env value or answer's text is printed or recorded: the install's output is printed without the lines that hold
#   a generated secret of the tree's .env (the way default.sh does), and ci/rehearsal.py prints fixed words, numbers and names.
#
#   docker  (the default) the step list: OCD_REHEARSAL_STEPS, when set, is written into the tree's own release/steps (the unpacked
#           tree, never the repository's; the record carries the list and where it came from), else the tree's file is used. Then,
#           in order: each image of the tree's Dockerfile and superset/Dockerfile is pulled and timed (pull_seconds; download_bytes,
#           the layers of the platform's manifest from `docker buildx imagetools inspect --raw`; disk_bytes, docker image
#           inspect .Size). On linux/arm64 an image with no arm64 build ends the case with `skipped: no linux/arm64 build of
#           <image>` and exit 0; any other failure is FAIL. Then tree_env --no-port (the record's weather_source is the pin it
#           writes); ci/rehearsal.py wait-list in the background from the command start, and the README's install block, timed with
#           the images present (install_seconds). Rows: the install ran; the `Open:` address and the account sam printed; the
#           decision list is complete (decision_list_seconds from the command start, got and want: GET /v1/decisions
#           data.count.value equals demo/expected-count.py's number for the instance's features, counted only once the install
#           command has returned, as a reader sees it), within 300 s; DW-781 before any reset (minus219_count: the rows of
#           %SQL_Diag.Result with SQLCODE -219; language_server_running;
#           language_step: the STEP language-server line), unreadable values recorded as `unreadable`; the budget instants (the
#           stamps of the install's log and the production's `ConfigItem ... started` records); Jordan's rows (ci/rehearsal.py
#           jordan: a token sign-in, the four task checks all matching, the README's api-next-expiring block giving task check 2's
#           lot and its api-decision block answering the decision whose uid it names (data.uid), each with the printed port when it is
#           not 52773; and guide-route-clean.spec.ts on the tree, guide steps 5 to 8 and the
#           finish); the README's reset block, timed until the status call answers and the screen's index is served
#           (reset_seconds), within 60 s.
#   ipm     the same step list on the tree, then a bare stack of the required image (ci/stack.sh up --bare) and the README's ipm-manager
#           and ipm-package blocks, timed until the session returns (ipm_install_seconds) and until IsReady() prints 1, polled for up
#           to 600 s (ipm_ready_seconds, and ipm_ready_reached). Rows: the blocks succeeded; the screen's index is served; the
#           decision list is complete (its seconds from IsReady's 1, decision_list_from says so);
#           a token sign-in and the four task checks; the features; DW-781. The guide route is not run: the route spec starts and ends
#           with reset.sh, and the IPM install has no reset. The bare stack is removed at the end.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
rehearsal_py="$(cd "$(dirname "$0")" && pwd)/rehearsal.py"
checkout_root="$(cd "$(dirname "$0")/.." && pwd)"
record=${OCD_REHEARSAL_RECORD:-${TMPDIR:-/tmp}/ocd-rehearsal.json}
mkdir -p "$(dirname "$record")"
: > "$record"
mode=${rehearsal_case:-docker}
skip_reason=""
pull_n=0

rec() { python3 -I "$rehearsal_py" "$@"; }
# Every PASS and FAIL line of the case, those of lib.sh's helpers included, is also a row of the record.
pass() {
  echo "PASS $1"
  rec row "$record" PASS "$1"
}
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
  rec row "$record" FAIL "$1"
}
rpass() { pass "$1"; }
rfail() { fail "$1"; }
# rows_of <exit code of a ci/rehearsal.py command that prints rows>: the number of FAIL rows it printed counts as failed checks.
rows_of() { fails=$((fails + $1)); }

# host_arch: amd64 or arm64, the platform of the Docker daemon on this machine.
host_arch() {
  case $(uname -m) in
    x86_64 | amd64) echo amd64 ;;
    aarch64 | arm64) echo arm64 ;;
    *) uname -m ;;
  esac
}

# from_image <Dockerfile>: the image of its first FROM line.
from_image() { awk '/^FROM[ \t]/ { for (i = 2; i <= NF; i++) if ($i !~ /^--/) { print $i; exit } }' "$1"; }

# rehearsal_pull <image>: reads the image's manifest, pulls it (timed) and records its row of the record's images. Returns 3 with
# skip_reason set when the machine is arm64 and the image has no arm64 build.
rehearsal_pull() {
  local img=$1 arch repo idx digest drc bytes="" pulled_s="" disk plat present=0 t
  pull_n=$((pull_n + 1))
  arch=$(host_arch)
  repo=${img%%@*}
  case ${repo##*/} in *:*) repo=${repo%:*} ;; esac
  idx="$scratch/idx-$pull_n.json"
  if ! docker buildx imagetools inspect --raw "$img" > "$idx" 2> /dev/null; then
    rfail "pull: the manifest of $img could not be read"
  else
    digest=$(rec manifest-digest "$idx" "$arch" 2> /dev/null)
    drc=$?
    if [ "$drc" -eq 3 ] && grep -q '"manifests"' "$idx"; then
      if [ "$arch" = arm64 ]; then
        skip_reason="no linux/arm64 build of $img"
        return 3
      fi
      rfail "pull: $img has no linux/$arch build"
    elif [ "$drc" -eq 3 ]; then
      bytes=$(rec layer-bytes "$idx" 2> /dev/null)
    elif docker buildx imagetools inspect --raw "$repo@$digest" > "$scratch/man-$pull_n.json" 2> /dev/null; then
      bytes=$(rec layer-bytes "$scratch/man-$pull_n.json" 2> /dev/null)
    else
      rfail "pull: the manifest of $repo@$digest could not be read"
    fi
  fi
  if docker image inspect "$img" > /dev/null 2>&1; then present=1; fi
  t=$SECONDS
  if docker pull "$img" > "$scratch/pull-$pull_n.out" 2>&1; then
    pulled_s=$((SECONDS - t))
    rpass "pull: $img pulled in $pulled_s s$([ "$present" -eq 1 ] && echo ' (it was on the machine already, so this is not a download)')"
  else
    rfail "pull: $img could not be pulled: $(tail -n 2 "$scratch/pull-$pull_n.out" | tr '\n' ' ')"
  fi
  disk=$(docker image inspect --format '{{.Size}}' "$img" 2> /dev/null)
  plat=$(docker image inspect --format '{{.Os}}/{{.Architecture}}' "$img" 2> /dev/null)
  rec image "$record" "$img" "${plat:-unknown}" "$pulled_s" "$bytes" "$disk" "$present"
}

# rehearsal_steps: the step list of the tree (OCD_REHEARSAL_STEPS goes into the unpacked tree's own release/steps), recorded with
# where it came from.
rehearsal_steps() {
  local from list
  if [ -n "${OCD_REHEARSAL_STEPS:-}" ] && { [ "$tree" = "$checkout_root" ] || [ ! -d "$tree/release" ]; }; then
    rfail "steps: OCD_REHEARSAL_STEPS is written only into an unpacked release tree, and $tree is not one"
    from="the tree's release/steps"
  elif [ -n "${OCD_REHEARSAL_STEPS:-}" ]; then
    printf '%s\n' "$OCD_REHEARSAL_STEPS" > "$tree/release/steps"
    from="OCD_REHEARSAL_STEPS, written into the tree's release/steps"
  else
    from="the tree's release/steps"
  fi
  list=$(tr -s ' \t\r\n' ' ' < "$tree/release/steps" | sed 's/^ //; s/ $//')
  rec put "$record" steps "$list" --str
  rec put "$record" steps_from "$from" --str
  echo "steps: $list ($from)"
}

# dw781 <dir>: the language server's reading, before any reset: the rows of %SQL_Diag.Result with SQLCODE -219, and whether the
# server's Java process runs. A value that cannot be read is recorded as unreadable, and is not a FAIL.
dw781() {
  local out m r
  cat > "$scratch/dw781.cos" <<'EOS'
Set n="unreadable"
Try { Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM %SQL_Diag.Result WHERE sqlcode = -219") If rs.%SQLCODE'<0,rs.%Next() { Set n=+rs.n } } Catch { }
Write !,"RES minus219 ",n
Set run="unreadable"
Try { Set d=$System.external.getServer("%Java Server") Set run=##class(OcuDocket.Ops.LanguageServer).JavaRunning(d.Port) If run="" Set run="unreadable" } Catch { }
Write !,"RES running ",run
EOS
  out=$(session_lines "$1" SC < "$scratch/dw781.cos")
  m=$(printf '%s\n' "$out" | sed -n 's/^RES minus219 //p' | head -n 1)
  r=$(printf '%s\n' "$out" | sed -n 's/^RES running //p' | head -n 1)
  case $m in '' | *[!0-9]*) m=unreadable ;; esac
  case $r in 0 | 1) ;; *) r=unreadable ;; esac
  rec put "$record" minus219_count "$m" --str
  rec put "$record" language_server_running "$r" --str
  echo "minus219_count=$m"
  echo "language_server_running=$r"
}

# finish: the record's last keys, the summary, the figures and the verdict.
finish() {
  rec put "$record" fails "$fails"
  rec put "$record" result "$([ "$fails" -eq 0 ] && echo pass || echo fail)" --str
  rec summary "$record"
  for key in install_seconds decision_list_seconds reset_seconds ipm_install_seconds ipm_ready_seconds; do
    value=$(rec get "$record" "$key")
    [ -z "$value" ] || echo "$key=$value"
  done
  echo "rehearsal_record=$record"
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
}

# skip_exit: an image with no build for this machine ends the case with `skipped: <reason>` and exit 0, unless a check already failed.
skip_exit() {
  rec put "$record" skipped "$skip_reason" --str
  echo "skipped: $skip_reason"
  rec put "$record" fails "$fails"
  rec put "$record" result "$([ "$fails" -eq 0 ] && echo skipped || echo fail)" --str
  rec summary "$record"
  [ "$fails" -eq 0 ] || exit 1
  exit 0
}

rec put "$record" mode "$mode" --str
rec put "$record" runner "$(rec runner)"
rehearsal_steps

if [ "$mode" = docker ]; then
  # ---- the images: each pulled and timed, before the install.
  for dockerfile in "$tree/Dockerfile" "$tree/superset/Dockerfile"; do
    image=$(from_image "$dockerfile")
    if [ -z "$image" ]; then
      rfail "pull: $dockerfile names no image"
      continue
    fi
    rehearsal_pull "$image"
    if [ "$?" -eq 3 ]; then skip_exit; fi
  done

  # ---- the install, with the images present. The list is read from the command start.
  tree_env "$tree" --no-port
  rec put "$record" weather_source "$(env_value "$tree" OCUDOCKET_WEATHER_SOURCE)" --str
  user=$(env_value "$tree" OCUDOCKET_USER)
  user=${user:-sam}
  pw=$(env_value "$tree" OCUDOCKET_PASSWORD)
  pw=${pw:-ocudocket}
  python3 -I "$rehearsal_py" wait-list --tree "$tree" --record "$record" --after "$scratch/install.returned" > "$scratch/wait-list.out" 2>&1 &
  wl_pid=$!
  t0=$SECONDS
  install_ok=0
  run_block "$tree" install > "$scratch/install.out" 2>&1 && install_ok=1
  install_seconds=$((SECONDS - t0))
  : > "$scratch/install.returned"
  # The install's output is printed without the lines that hold a generated secret of .env (a password or a key), so that none
  # reaches the job's log.
  (umask 077; sed -n -E 's/^[A-Z_]*(PASSWORD|SECRET_KEY)=//p' "$tree/.env" 2> /dev/null | tr -d '\r"'"'" | grep . > "$scratch/install-mask"; : >> "$scratch/install-mask")
  if [ "$install_ok" -eq 1 ]; then
    tr -d '\r' < "$scratch/install.out" | grep -v '^Waiting, ' | grep -v -F -f "$scratch/install-mask"
  else
    grep -v -F -f "$scratch/install-mask" "$scratch/install.out"
    kill "$wl_pid" 2> /dev/null
  fi
  wait "$wl_pid" 2> /dev/null
  wl_rc=$?
  if [ "$install_ok" -ne 1 ]; then wl_rc=0; fi
  rec put "$record" install_seconds "$install_seconds"
  if [ "$install_ok" -eq 1 ]; then
    rpass "install: the README command ran, $install_seconds s with the images present"
    port=$(env_value "$tree" OCUDOCKET_WEB_PORT)
    rec put "$record" port "${port:-none}" --str
    open_url=$(sed -n 's/^ *Open: *//p' "$scratch/install.out" | tr -d '\r' | head -n 1)
    case $open_url in
      "http://localhost:$port/ocudocket/") rpass "install: the Open: address printed is $open_url, the port pinned in .env" ;;
      *) rfail "install: the Open: address printed is '$open_url', and .env pins port '$port'" ;;
    esac
    if tr -d '\r' < "$scratch/install.out" | grep -q "^  User:  $user\$"; then rpass "install: the account $user is printed"; else rfail "install: the install printed no line for the account $user"; fi
  else
    rfail "install: the README command failed after $install_seconds s"
    (cd "$tree" && docker compose logs --tail 80 iris 2>&1 | grep -v -i 'password' | grep -v -F -f "$scratch/install-mask")
  fi

  # ---- the decision list, read from the command start by the process above.
  cat "$scratch/wait-list.out"
  rows_of "$wl_rc"
  # The wait's own row already says a list that never completed (got and want); the target adds a row only for a complete list.
  if [ "$install_ok" -eq 1 ] && [ "$wl_rc" -eq 0 ]; then
    if rec within "$record" decision_list_seconds 300; then
      rpass "target: the decision list was complete $(rec get "$record" decision_list_seconds) s after the command started, within 300 s"
    else
      rfail "target: the decision list took $(rec get "$record" decision_list_seconds) s to be complete, over 300 s"
    fi
  fi

  if [ "$install_ok" -eq 1 ]; then
    base="http://127.0.0.1:${port:-0}/ocudocket/api"
    # ---- DW-781 and the budget instants, before any reset.
    dw781 "$tree"
    language_line=$(in_tree "$tree" cat /durable/ocudocket/log | tr -d '\r' | grep '^STEP language-server answered' | tail -n 1)
    rec put "$record" language_step "${language_line:-none}" --str
    echo "language_step=${language_line:-none}"
    in_tree "$tree" cat /durable/ocudocket/log | tr -d '\r' > "$scratch/instance.log"
    cat > "$scratch/items.cos" <<'EOS'
Try { Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TimeLogged, Text FROM Ens_Util.Log WHERE Text LIKE 'ConfigItem%started in job%' ORDER BY ID") If rs.%SQLCODE'<0 { While rs.%Next() { Write !,"RES item ",rs.TimeLogged,"|",rs.Text } } } Catch { }
EOS
    session_lines "$tree" SC < "$scratch/items.cos" > "$scratch/items.txt"
    rec budget "$record" "$scratch/instance.log" "$scratch/items.txt"
    echo "budget: $(grep -c 'started in job' "$scratch/items.txt") item starts, $(grep -c '^STEP ' "$scratch/instance.log") STEP lines read"

    # ---- Jordan: the README's api-next-expiring block, the task checks, and the guide route.
    jordan_args=(--tree "$tree" --record "$record")
    lot_text=$(block "$tree/README.md" api-next-expiring)
    if [ -n "$lot_text" ]; then
      if [ "$port" != 52773 ]; then lot_text=${lot_text//52773/$port}; fi
      if (cd "$tree" && bash -e -c "$lot_text") > "$scratch/lot.json" 2> /dev/null; then
        jordan_args+=(--lot-json "$scratch/lot.json")
      else
        rfail "jordan: the README block api-next-expiring failed"
      fi
    else
      rfail "jordan: the README has no block api-next-expiring"
    fi
    # The README's api-decision block: the decision of the uid the block names must answer, with that uid in data.uid.
    decision_text=$(block "$tree/README.md" api-decision)
    decision_uid=$(printf '%s\n' "$decision_text" | sed -n 's|.*/api/v1/decisions/\([^"/ ]*\).*|\1|p' | head -n 1)
    if [ -n "$decision_text" ] && [ -n "$decision_uid" ]; then
      if [ "$port" != 52773 ]; then decision_text=${decision_text//52773/$port}; fi
      if (cd "$tree" && bash -e -c "$decision_text") > "$scratch/decision.json" 2> /dev/null; then
        jordan_args+=(--decision-json "$scratch/decision.json" --decision-uid "$decision_uid")
      else
        rfail "jordan: the README block api-decision failed"
      fi
    else
      rfail "jordan: the README has no block api-decision that names a decision"
    fi
    rec jordan "${jordan_args[@]}"
    rows_of "$?"
    checkout_web="$checkout_root/web"
    if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
      (cd "$checkout_web" && OCD_SCREEN_KINDS=all OCD_SCREEN_STACK="${tree##*/}" OCD_SCREEN_STACK_DIR="$tree" OCD_SCREEN_RESET_DIR="$tree" OCD_SCREEN_URL="$open_url" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/guide-route-clean.spec.ts) > "$scratch/guide.raw" 2>&1
      guide_rc=$?
      if [ "$pw" = ocudocket ]; then cp "$scratch/guide.raw" "$scratch/guide.out"; else P="$pw" python3 -I -c 'import os, sys; p = os.environ["P"]; t = sys.stdin.read(); sys.stdout.write(t.replace(p, "(password)") if p else t)' < "$scratch/guide.raw" > "$scratch/guide.out"; fi
      if [ "$guide_rc" -eq 0 ] && grep -q 'guide-route-clean\.spec\.ts' "$scratch/guide.out" && ! grep -qi 'skipped' "$scratch/guide.out"; then
        rpass "jordan: guide-route-clean.spec.ts passes on the tree (guide steps 5 to 8 and the finish)"
      else
        rfail "jordan: guide-route-clean.spec.ts did not run, was skipped or failed"
        tail -n 30 "$scratch/guide.out" | grep -v -F -f "$scratch/install-mask"
      fi
    else
      rfail "jordan: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium"
    fi

    # ---- the reset, timed until the status call answers and the screen's index is served.
    t0=$SECONDS
    if run_block "$tree" reset > "$scratch/reset.out" 2>&1; then rpass "reset: the README command ran"; else rfail "reset: the README command failed: $(tail -n 3 "$scratch/reset.out" | grep -v -F -f "$scratch/install-mask" | tr '\n' ' ')"; fi
    usable=0
    if wait_status "$base" "$user" "$pw" 120; then
      while :; do
        if [ "$(http "$scratch/reset-index.body" "http://127.0.0.1:$port/ocudocket/")" = 200 ] && cmp -s "$scratch/reset-index.body" "$tree/web/dist/index.html"; then usable=1; break; fi
        if [ $((SECONDS - t0)) -ge 120 ]; then break; fi
        sleep 1
      done
    fi
    reset_seconds=$((SECONDS - t0))
    rec put "$record" reset_seconds "$reset_seconds"
    # A screen that never became usable is one FAIL row; the target adds a row only for a usable screen.
    if [ "$usable" -eq 1 ]; then
      rpass "reset: the status call answers and the screen's index is served again"
      if [ "$reset_seconds" -le 60 ]; then rpass "target: reset to a usable screen took $reset_seconds s, within 60 s"; else rfail "target: reset to a usable screen took $reset_seconds s, over 60 s"; fi
    else
      rfail "reset: the screen is not usable again $reset_seconds s after the reset"
    fi
  fi
  finish
fi

# ---- ipm: the package manager's install into a bare instance of the required image.
export OCD_STACK_ROOT="$scratch/stacks"
mkdir -p "$OCD_STACK_ROOT"
sname=""
ipm_cleanup() {
  [ -z "$sname" ] || bash "$stack" down --name "$sname" > /dev/null 2>&1
}
trap 'ipm_cleanup; cleanup' EXIT
case_name=rehearsal
image=$(from_image "$tree/Dockerfile")
rehearsal_pull "$image"
if [ "$?" -eq 3 ]; then skip_exit; fi
ipm_up rehearsal || finish
t0=$SECONDS
ipm_blocks "$scratch/ipm.out"
ipm_install_seconds=$((SECONDS - t0))
rec put "$record" ipm_install_seconds "$ipm_install_seconds"
cat "$scratch/ipm.out" 2> /dev/null
ipm_ok=0
if grep -q 'ocudocket.*Activate SUCCESS' "$scratch/ipm.out" 2> /dev/null && ! grep -q 'FAILURE' "$scratch/ipm.out"; then
  ipm_ok=1
  rpass "ipm: the README's blocks ran, $ipm_install_seconds s until the session returned"
else
  rfail "ipm: the install did not succeed: $(cat "$scratch/ipm.out" "$scratch/ipm-manager.out" 2> /dev/null | grep -v 'Rows Affected' | tail -n 4 | tr '\n' ' ')"
fi
# After a failed install the waits that follow it are tried once, not waited out.
ready_limit=600
[ "$ipm_ok" -eq 1 ] || ready_limit=0
ready_t0=$SECONDS
ipm_ready=0
while :; do
  ready_line=$(outcome_line)
  if rec ready-line "$ready_line"; then ipm_ready=1; break; fi
  if [ $((SECONDS - ready_t0)) -ge "$ready_limit" ]; then break; fi
  sleep 2
done
ipm_ready_seconds=$((SECONDS - t0))
rec put "$record" ipm_ready_seconds "$ipm_ready_seconds"
rec put "$record" ipm_ready_reached "$([ "$ipm_ready" -eq 1 ] && echo true || echo false)"
if [ "$ipm_ready" -eq 1 ]; then rpass "ipm: IsReady() printed 1 after $ipm_ready_seconds s"; else rfail "ipm: IsReady() was not 1 within $ready_limit s of the session's return (the last answer: '${ready_line:-none}')"; fi
# The IPM tree has no .env: the account is the README's, and the address is the bare stack's.
if [ "$(http "$scratch/ipm-index.body" "http://127.0.0.1:$sport/ocudocket/")" = 200 ] && cmp -s "$scratch/ipm-index.body" "$tree/web/dist/index.html"; then
  rpass "ipm: the screen's index is served at http://127.0.0.1:$sport/ocudocket/"
else
  rfail "ipm: the screen's index is not served at the instance's port"
fi
python3 -I "$rehearsal_py" wait-list --tree "$tree" --url "$surl" --record "$record" --limit "$ready_limit" --from "IsReady() printed 1"
rows_of "$?"
rec jordan --tree "$tree" --url "$surl" --record "$record"
rows_of "$?"
rec put "$record" guide "not run: the route spec starts and ends with reset.sh, and the IPM install has no reset" --str
echo "guide: not run: the route spec starts and ends with reset.sh, and the IPM install has no reset"
dw781 "$sdir"
language_line=$(tr -d '\r' < "$scratch/ipm.out" 2> /dev/null | grep '^STEP language-server answered' | tail -n 1)
rec put "$record" language_step "${language_line:-none}" --str
echo "language_step=${language_line:-none}"
ipm_down rehearsal
finish
