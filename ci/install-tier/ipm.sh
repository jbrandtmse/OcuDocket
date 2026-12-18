# --ipm  runs only the IPM cases, one after another (all nine by default, or the named ones), each on its own bare stack from
#         ci/stack.sh up --bare --name ipm-<case> that it always removes: the README's ipm-manager block (in %SYS) and ipm-package
#         block (in SC) are run word for word, and
#           hash      changes the sha256 of salesOrders.csv in the tree copy's manifest: the install fetches the files in manifest order for real
#                     (the 10 before it match) and stops at it with the manifest's hash message naming dataset/salesOrders.csv and its address, after
#                     `Activate FAILURE`, with no CHECK line and no loader line, every product table empty and nothing of OcuDocket left;
#           unreachable  sets source.commit of the tree copy's manifest to 40 zeros (the address answers 404): the install stops with the
#                     fetch-failed message naming dataset/carriers.csv, the first file, with the same assertions as hash;
#           clean     fetches the dataset for real, then expects the STEP language-server line before the 17 CHECK lines, CHECK
#                     step-1-engine lines only when release/steps lists
#                     step 1 (the shipped file holds 0, so none; DW-94), the loader's 17 Loaded lines (so the loader-line checks can see them) and success, then
#                     final_check, the screen (/ocudocket/ answers the tree's index.html and /ocudocket/3rdpartylicenses.txt its licenses
#                     file, byte for byte, from <manager directory>ocudocket/web/), a status call with capturedAt null and
#                     resetNumber 0, a second ipm-package run (over a tree copy whose source.commit answers 404, with the fetched upstream/ files removed, so a fetch would fail) that runs no loader, deletes and replaces nothing (every count and
#                     MAX(%ID) unchanged) and passes the same 17 checks, then the ipm-package block typed twice into one SC session (both runs end
#                     Activate SUCCESS, the output shows no restart text and no PluginMessage text, the step after the install then passes
#                     for the install that ended last and stays passed with IsReady() 1, and no table changes), then an upgrade: the
#                     package loaded again, in a new session, from a tree copy with one changed Python file (Activate SUCCESS; within
#                     120 tries of a second the step passes with IsReady() 1; its lines say STEP changes restarted and none already
#                     running; no restart text; OcuDocket Changes has one job; no table changes; it prints ipm_upgrade_seconds=),
#                     and then a last run over a manifest with SC_Data.SalesOrder
#                     plus one row that is refused and leaves the earlier install, its copied folder, its seven OcuDocket items,
#                     the change item's one job and the tables as they were; it also checks the IPM path of the step after the install twice (a job that Install() started inside IPM's
#                     transaction waits until the transaction ends and then runs the step. On the real install: within 120 tries of a
#                     second the step is recorded passed with a poll count (the job wrote it) and OcuDocket Changes has one job; the
#                     number of polls is not judged, because IPM's own transaction may have ended before the job's first check; it
#                     prints ipm_after_install_polls=. Held: a session opens a transaction of its own with one write, calls
#                     ScheduleAfterInstall() and holds the transaction until the job's own process reads State HANG inside the
#                     installer's routine (it sleeps in its poll, waiting for the transaction to end; up to 60 s, checked every 0.2 s), prints
#                     seen=1, and rolls it back; while it is held the job has started and nothing is recorded, and after the release the step is recorded passed within 120 tries of a second, the job
#                     polled at least once, and OcuDocket Changes still has one job; it prints ipm_held_polls=; the real install's record
#                     of the step, saved before the held check, is then put back as it was), and only then IsReady() 1 with an empty SavedCopy.Folder(), the step's outcome passed and the start
#                     record set and not after the end record (ready on this path is the step's passed
#                     record for the install that ended last), IsReady() 0 with the record forced to failed and 1 again with it put back to passed; it also checks the install's adapter (through step1_state, the settings and classes by SQL and the objects through
#                     the data model API: with step 1 off in the copy's release/steps
#                     SC_Data.OcuSetting holds minimum-days 21 alone and no class of OcuHumidityReading, OcuHumidPeriod or OcuFeedEvent is compiled; with
#                     step 1 on it holds 21, 90, 12 and 48 for minimum-days, humidity-threshold, shortest-humid-period and storm-look-ahead and the three
#                     objects are there, each definition holding its declared attributes; the service account holds exactly its two roles; IRIS BI is on
#                     for /csp/sc); it prints ipm_clean_seconds=;
#           manifest  alters the tree copy's manifest (SC_Data.SalesOrder plus one row): the failure naming the table and its file
#                     before anything is written (no CHECK line and no loader line), and nothing of OcuDocket left (module, classes, application, roles, resources,
#                     the account, ^OcuDocket.Config, the copied folder, the three Python folders, and of the adapter: the service
#                     account, its credential and every SC.Data.Ocu* class, and of the change item: no configuration item named
#                     OcuDocket * and no job of OcuDocket Changes), and the output holds no remains sentence (the refusal comes before the
#                     declarations); it prints rows_after_refusal=;
#           loaded    runs the product's loader on a copy of the dataset without bom.csv (the files of the host cache's load/, filled by
#                     ci/dataset.py fetch and copied into the bare container) and writes the test-only plug-in zz-figures with its matching
#                     expected file (and the files that must stay unread) into the tree copy, and adds step 1 to the copy's release/steps
#                     (DW-94), then the README blocks: success, the 16 main tables' MAX(%ID) unchanged, the bill of materials at its count,
#                     after the 17 dataset lines one CHECK step-1-engine/<name> line for each figure of the copy's
#                     expected/supplied/<snapshot>/step-1-engine.json, in file order (read from the copy), then the three lines
#                     CHECK zz-figures/carrier-rows, minimum-days and as-of, and final_check, and the step 1 objects
#                     (the three objects, each definition holding its declared attributes, and the records humidity-threshold 90,
#                     shortest-humid-period 12 and storm-look-ahead 48); then (DW-61) minimum-days is set to 14 and humidity-threshold to 85
#                     through the data API and the README's ipm-package block runs again: it succeeds, the step-1-engine lines and the three
#                     CHECK zz- lines are the same (minimum-days is compared at its declared default, 21), the record still says 14, each of
#                     the three definitions reads back identical to the first run's, humidity-threshold still says 85 and there are 4 records;
#           unchecked  runs the loader on the same copy and runs the README blocks over the shipped tree, which holds no expected file of an owner the
#                     install compares (a loaded plug-in, or the engine owner of a step that is on: the shipped release/steps holds 0 alone): the
#                     install stops with the figure stop and its no-figures detail after `Activate FAILURE`, before the dataset is loaded
#                     (no CHECK line and no loader line), nothing of OcuDocket remains and the product tables are as they were;
#           nobom     a bare clean stack and a tree copy whose manifest has no LoadBOM entry (16 tables), then the README blocks over
#                     the shipped tree, which holds no expected file of an owner the install compares (release/steps holds 0 alone): the install
#                     succeeds (an empty instance held nothing: no figure stop),
#                     shows the 16 CHECK lines and no loader line of the bill of materials, the 16 main tables are at their counts and
#                     SC_Data.BOM is empty;
#           figures   writes the plug-in with an expected file that says minimum-days 22 (the install works out 21): the README blocks stop
#                     after the load with the figure stop that names zz-figures/minimum-days, after the 17 dataset lines and one figure line
#                     (carrier-rows), every product table is empty after the rollback, and nothing of OcuDocket remains but
#                     ocudocket_service and SC.Data.OcuSetting (it prints figures_residue=, fails on anything else, and fails unless both
#                     remain, since they are what the remains sentence names and the rerun completes); the stop ends with
#                     the remains sentence (Installer.RemainsMessage: it names ocudocket_service and the custom object OcuSetting with its
#                     records) one space after the figure stop; then the file is made to say 21 and the README's ipm-package block runs again over the
#                     residue (it prints figures_rerun_seconds=): Activate SUCCESS, the 17 CHECK lines, SC_Data.OcuSetting holds one record,
#                     minimum-days 21, and the service account holds exactly its two roles (Story 2.9);
#           other     runs the loader on a copy with one carriers row removed and no bom.csv (the same files), then the README blocks: the stop
#                     message, no CHECK line and no loader line, nothing of OcuDocket left (the adapter's included) and the
#                     product tables unchanged.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname=""
  ipm_cleanup() {
    [ -z "$sname" ] || bash "$stack" down --name "$sname" >/dev/null 2>&1
  }
  trap 'ipm_cleanup; cleanup' EXIT
  stop_message=$(sed -n 's/^Parameter OtherStateMessage = "\(.*\)";$/\1/p' "$tree/src/OcuDocket/Product/Dataset.cls" | head -n 1)
  [ -n "$stop_message" ] || { echo "install-tier: the tree's Dataset class has no OtherStateMessage" >&2; exit 2; }

  # in_bare <dir> <command...>: runs the command inside that bare stack's container (as the instance's user).
  in_bare() {
    local d=$1
    shift
    (cd "$d" && COMPOSE_FILE=ci/bare-compose.yml COMPOSE_PROJECT_NAME=$(basename "$d") COMPOSE_ENV_FILES="$d/.env" docker compose exec -T iris "$@" </dev/null 2>/dev/null)
  }

  counts_line() { table_state "$sdir" | awk '{printf "%s%s=%s", sep, $3, $4; sep = ","}'; }

  # product_loader <dir-in-container> : runs the product's loader on that folder of the bare stack, prints its status.
  product_loader() {
    printf 'Set sc=##class(SC.Core.Util.DataLoader).LoadData("%s/")\nWrite !,"RES loader ",sc\nHalt\n' "$1" | bash "$stack" session --dir "$sdir" SC | tr -d '\r' | grep '^RES loader '
  }

  # bare_loaded <case> <main-only|short>: starts the case's bare stack and runs the product's loader on the host cache's files in
  # the container's /tmp/ocd-ds: main-only leaves out bom.csv; short leaves it out too and drops one carriers row. It sets before
  # (the tables' state after the load) and fails the case, with the stack removed, when the loader or its precondition fails.
  bare_loaded() {
    local name=$1 mode=$2 f
    ipm_up "$name" || return 1
    load_files=$(host_cache_load) || { fail "$name: the host cache could not be filled"; ipm_down "$name"; return 1; }
    fixture=$(mktemp -d "$scratch/ds.XXXXXX")
    for f in "$load_files"/*.csv; do
      [ "$(basename "$f")" = bom.csv ] || cp "$f" "$fixture/"
    done
    [ "$mode" != short ] || sed '2d' "$load_files/carriers.csv" > "$fixture/carriers.csv"
    bare_cp "$sdir" "$fixture" /tmp/ocd-ds
    loader=$(product_loader /tmp/ocd-ds)
    if [ "$loader" = "RES loader 1" ] && table_state "$sdir" | state_check "$mode"; then
      if [ "$mode" = short ]; then
        pass "$name: the product's loader filled the tables with one carriers row missing and no bill of materials"
      else
        pass "$name: the product's loader filled the 16 main tables and left the bill of materials empty"
      fi
    else
      fail "$name: the precondition does not hold: '$loader' $(counts_line)"
      ipm_down "$name"
      return 1
    fi
    before=$(table_state "$sdir")
  }

  case_clean() {
    case_name=clean
    ipm_up clean || return 0
    t0=$SECONDS
    ipm_blocks "$scratch/clean-1.out"
    clean_seconds=$((SECONDS - t0))
    cat "$scratch/clean-1.out"
    if grep -q 'ocudocket.*Activate SUCCESS' "$scratch/clean-1.out" && ! grep -q 'FAILURE' "$scratch/clean-1.out"; then pass "clean: the README's IPM blocks succeed"; else fail "clean: the install did not succeed"; fi
    if checks_ok prefixed 17 "$scratch/clean-1.out"; then pass "clean: the terminal shows the 17 CHECK lines in manifest order"; else fail "clean: the terminal does not show the 17 CHECK lines in manifest order"; fi
    if tr -d '\r' < "$scratch/clean-1.out" | awk '/^CHECK SC_Data\./ { exit } /^STEP language-server answered after [0-9]+ s \(try [0-9]+, budget [0-9]+ s\)$/ { found = 1 } END { exit !found }'; then pass "clean: the terminal shows the STEP language-server line (the External Language Server answered) before the first CHECK line"; else fail "clean: the terminal shows no STEP language-server line before the first CHECK line"; fi
    step1=$(tr -d '\r' < "$sdir/release/steps" | grep -cx 1)
    engine1=$(grep -c '^CHECK step-1-engine/' "$scratch/clean-1.out")
    if [ "$step1" = 0 ] && [ "$engine1" = 0 ]; then
      pass "clean: step 1 is off in release/steps, and the install compares no step-1-engine figure (DW-94)"
    elif [ "$step1" != 0 ] && [ "$engine1" -gt 0 ]; then
      pass "clean: step 1 is on in release/steps, and the install compares the $engine1 step-1-engine figures"
    else
      fail "clean: step 1 is $([ "$step1" = 0 ] && echo off || echo on) in release/steps, and the install compared $engine1 step-1-engine figures"
    fi
    if [ "$(grep -c ' Loaded\.$' "$scratch/clean-1.out")" = 17 ] && grep -q '^BOM Loaded\.$' "$scratch/clean-1.out"; then pass "clean: the first run's output has the loader's 17 Loaded lines, so the loader-line checks below can see them"; else fail "clean: the first run's output does not have the loader's 17 Loaded lines, so the loader-line checks prove nothing"; fi
    final_check "clean" "$surl" "$sdir"
    screen_index_check "clean" "${surl%/api}/" "$tree"
    screen_file_check "clean: file 3rdpartylicenses.txt (the IPM package carries the bundled packages' licenses)" "${surl%/api}/3rdpartylicenses.txt" "$tree/web/dist/3rdpartylicenses.txt" 3rdpartylicenses.txt
    if [ "$(in_bare "$sdir" sh -c 'ls /usr/irissys/mgr/ocudocket/fetched/supplied/load/*.csv | wc -l' | tr -d ' \r')" = 17 ] && [ "$(in_bare "$sdir" sh -c 'ls /usr/irissys/mgr/ocudocket/data/supplied/*.csv 2>/dev/null | wc -l' | tr -d ' \r')" = 0 ]; then
      pass "clean: the install fetched the 17 files for real into fetched/supplied/load/, and data/supplied/ holds none"
    else
      fail "clean: fetched/supplied/load/ does not hold 17 CSV files, or data/supplied/ holds one"
    fi
    if in_bare "$sdir" test -f /usr/irissys/mgr/ocudocket/web/index.html; then
      echo "screen_folder=/usr/irissys/mgr/ocudocket/web/"
      pass "clean: the screen is served from <manager directory>ocudocket/web/ (/usr/irissys/mgr/ocudocket/web/)"
    else
      fail "clean: /usr/irissys/mgr/ocudocket/web/index.html does not exist"
    fi
    cat > "$scratch/adapter.cos" <<'EOF'
Write !,"RES roles ",##class(OcuDocket.Ops.ServiceAccount).RolesHeld()
Zn "%SYS"
Do ##class(Security.Applications).Get("/csp/sc",.p) Write !,"RES bi ",p("DeepSeeEnabled")
Halt
EOF
    adapter_state=$(bash "$stack" session --dir "$sdir" SC < "$scratch/adapter.cos" | tr -d '\r' | grep '^RES ')
    step1_state "$scratch/clean-step1.out"
    if [ "$step1" = 0 ]; then
      if grep -qx 'RES settings 1' "$scratch/clean-step1.out" && grep -qx 'RES setting minimum-days 21' "$scratch/clean-step1.out" && grep -qx 'RES step1classes 0' "$scratch/clean-step1.out" \
         && [ "$(grep -c '^RES object .* missing$' "$scratch/clean-step1.out")" = 3 ] && [ "$(grep -c '^RES setting .* none$' "$scratch/clean-step1.out")" = 3 ]; then
        pass "clean: with step 1 off, the IPM install put the setting minimum-days = 21 in SC_Data.OcuSetting through the data API (read back by SQL) and created no object of step 1 (settings 1, step1classes 0)"
      else
        fail "clean: with step 1 off the install left: $(tr '\n' '|' < "$scratch/clean-step1.out")"
      fi
    else
      if grep -qx 'RES settings 4' "$scratch/clean-step1.out" && grep -qx 'RES setting minimum-days 21' "$scratch/clean-step1.out" && grep -qx 'RES setting humidity-threshold 90' "$scratch/clean-step1.out" \
         && grep -qx 'RES setting shortest-humid-period 12' "$scratch/clean-step1.out" && grep -qx 'RES setting storm-look-ahead 48' "$scratch/clean-step1.out" && grep -qx 'RES step1classes 3' "$scratch/clean-step1.out" \
         && [ "$(grep -c '^RES object .* ok$' "$scratch/clean-step1.out")" = 3 ]; then
        pass "clean: with step 1 on, the IPM install created the three objects (each definition holds its declared attributes) and the four setting records 21, 90, 12 and 48"
      else
        fail "clean: with step 1 on the install left: $(tr '\n' '|' < "$scratch/clean-step1.out")"
      fi
    fi
    if printf '%s\n' "$adapter_state" | grep -qx 'RES roles SC_SC_API_Analytics,SC_SC_API_CRUD'; then
      pass "clean: the service account holds exactly SC_SC_API_CRUD and SC_SC_API_Analytics after the IPM install"
    else
      fail "clean: the service account holds: $(printf '%s\n' "$adapter_state" | sed -n 's/^RES roles //p')"
    fi
    if printf '%s\n' "$adapter_state" | grep -qx 'RES bi 1'; then pass "clean: IRIS BI is on for /csp/sc after the IPM install"; else fail "clean: IRIS BI is not on for /csp/sc"; fi
    if in_bare "$sdir" sh -c 'test -f /usr/irissys/mgr/python/ocudocket/plugins.py && test -f /usr/irissys/mgr/python/ocudocket_io/tables.py && test -d /usr/irissys/mgr/python/ocudocket_tools && test -f /usr/irissys/mgr/ocudocket/release/steps'; then
      pass "clean: the Python packages are under /usr/irissys/mgr/python/ and release/ is in the copied folder (the status call above imported them in a fresh process)"
    else
      fail "clean: the Python packages are not under /usr/irissys/mgr/python/"
    fi
    http "$scratch/clean-status.json" -u "$user:$pw" "$surl/v1/status" >/dev/null
    if [ "$(json "$scratch/clean-status.json" 'j["data"]["capturedAt"]')" = null ] && [ "$(json "$scratch/clean-status.json" 'j["data"]["resetNumber"]')" = 0 ]; then
      pass "clean: the status call answers capturedAt null and resetNumber 0"
    else
      fail "clean: the status call answers $(head -c 300 "$scratch/clean-status.json")"
    fi
    # The IPM path: the job that Install() started waits for IPM's transaction to end and then runs the step after the install. On the
    # real install the check asserts the outcome the product guarantees (the step is recorded passed, with the poll count the job
    # writes, and the item has one job): how many polls the job made depends on how long IPM's transaction outlasted the job's start,
    # which the run does not control. The held check below counts polls on a transaction this run holds.
    # after_wait: waits, at most 120 tries of a second, until the job has written its poll count (its last write, after the step's
    # outcome), then sets after_line (the outcome and the count read last), after_ok (1 when the outcome is passed), after_polls (the
    # count when passed, else empty) and ipm_jobs (the jobs of OcuDocket Changes).
    after_wait() {
      after_line=""
      for ipm_try in $(seq 1 120); do
        after_line=$(printf 'Write !,"RES after ",$Get(^OcuDocket.Config("afterInstall")),"|",$Get(^OcuDocket.Config("afterInstall","polls"))\nHalt\n' | bash "$stack" session --dir "$sdir" SC | tr -d '\r' | grep '^RES after ')
        case $after_line in 'RES after '*'|'[0-9]*) break ;; esac
        sleep 1
      done
      case $after_line in 'RES after passed|'[0-9]*) after_ok=1 after_polls=${after_line#RES after passed|} ;; *) after_ok=0 after_polls= ;; esac
      ipm_jobs=$(printf 'Set j=##class(%%ResultSet).%%New("Ens.Util.Statistics:EnumerateJobStatus") Do j.Execute("OcuDocket Changes") Set n=0 While j.Next() { Set n=n+1 } Write !,"RES jobs ",n\nHalt\n' | bash "$stack" session --dir "$sdir" SC | tr -d '\r' | sed -n 's/^RES jobs //p' | head -n 1)
    }
    after_wait
    real_line=$after_line
    if [ "$after_ok" = 1 ] && [ "$ipm_jobs" = 1 ]; then
      pass "clean: the step after the install was recorded passed with the poll count the job wrote ($after_polls), and OcuDocket Changes has one job"
    else
      fail "clean: the step after the install: '$after_line', jobs '$ipm_jobs'"
    fi
    echo "ipm_after_install_polls=${after_polls:-?}"
    # The held check: a session of this run holds a transaction of its own (one write, so that its process reads as in a transaction)
    # around the product's ScheduleAfterInstall(), and releases it when the job's process is seen sleeping in its poll (State HANG in
    # the installer's routine, OcuDocket.Ops.Installer.1: the job's only Hang is the one that follows a poll), for at most 60 s, so that
    # no fixed window decides the outcome. While it is held the job has started and has recorded nothing; after the release the job
    # runs the step and records the polls it made, which are at least one. The real install's record is saved first, outside the
    # transaction, and put back after the check. The session is typed into a terminal, so the loop is on one line.
    cat > "$scratch/held.cos" <<'EOF'
Kill ^OcuDocket.Test("real")
Merge ^OcuDocket.Test("real") = ^OcuDocket.Config("afterInstall")
Kill ^OcuDocket.Config("afterInstall")
TSTART
Set ^OcuDocket.Test("held") = 1
Set sc = ##class(OcuDocket.Ops.Installer).ScheduleAfterInstall()
Set child = $ZChild
Set seen = 0, last = ""
For tries = 1:1:300 { Hang 0.2 Set process = ##class(%SYS.ProcessQuery).%OpenId(child) If $IsObject(process) { Set last = process.State_" "_process.CurrentLineAndRoutine If (process.State = "HANG") && (process.CurrentLineAndRoutine [ "OcuDocket.Ops.Installer") { Set seen = 1 } } Else { Set last = "gone" } If seen Quit }
Write !,"RES held ",(sc = 1),"|",child,"|",$Data(^OcuDocket.Config("afterInstall")),"|seen=",seen
Write !,"RES heldlast ",last
TROLLBACK
Halt
EOF
    held_out=$(bash "$stack" session --dir "$sdir" SC < "$scratch/held.cos" | tr -d '\r')
    held_line=$(printf '%s\n' "$held_out" | grep '^RES held ')
    held_last=$(printf '%s\n' "$held_out" | sed -n 's/^RES heldlast //p')
    after_wait
    held_child=$(printf '%s\n' "$held_line" | sed -n 's/^RES held 1|\([0-9]*\)|0|seen=1$/\1/p')
    if [ -n "$held_child" ] && [ "$held_child" -gt 0 ] 2>/dev/null && [ "$after_ok" = 1 ] && [ "${after_polls:-0}" -ge 1 ] 2>/dev/null && [ "$ipm_jobs" = 1 ]; then
      pass "clean: with a transaction held around ScheduleAfterInstall() until the job was seen polling (process $held_child, seen=1) a job started and recorded nothing while it was held, then the step passed and the job polled $after_polls times, and OcuDocket Changes has one job"
    else
      fail "clean: the held transaction: '$held_line' (the job's process last read '$held_last'), then the step after the install '$after_line', jobs '$ipm_jobs'"
    fi
    echo "ipm_held_polls=${after_polls:-?}"
    # The real install's record of the step is put back, so the checks below read what the real install's job wrote.
    cat > "$scratch/held-restore.cos" <<'EOF'
If $Data(^OcuDocket.Test("real")) { Kill ^OcuDocket.Config("afterInstall") Merge ^OcuDocket.Config("afterInstall") = ^OcuDocket.Test("real") }
Kill ^OcuDocket.Test("real")
Write !,"RES restored ",$Get(^OcuDocket.Config("afterInstall")),"|",$Get(^OcuDocket.Config("afterInstall","polls")),"|",$Data(^OcuDocket.Test("real"))
Halt
EOF
    restored=$(bash "$stack" session --dir "$sdir" SC < "$scratch/held-restore.cos" | tr -d '\r' | grep '^RES restored ')
    if [ -n "$real_line" ] && [ "$restored" = "RES restored ${real_line#RES after }|0" ]; then
      pass "clean: after the held check the real install's record of the step after the install is back (${real_line#RES after })"
    else
      fail "clean: after the held check the step's record reads '$restored', and the real install's job wrote '$real_line'"
    fi
    # Ready on the IPM path is the step after the install's passed record for the install that ended last, so these checks come after
    # the wait above: the record is forced to failed and put back to passed on this same stack.
    cat > "$scratch/ready.cos" <<'EOF'
Write !,"RES ready ",##class(OcuDocket.Core.SavedCopy).IsReady(),"|",##class(OcuDocket.Core.SavedCopy).Folder(),"|",##class(OcuDocket.Core.Config).AfterInstallOutcome(),"|",((##class(OcuDocket.Core.Config).InstallStarted()'="")&&'(##class(OcuDocket.Core.Config).InstallStarted()]##class(OcuDocket.Core.Config).InstallEnded()))
Halt
EOF
    ready=$(bash "$stack" session --dir "$sdir" SC < "$scratch/ready.cos" | tr -d '\r' | grep '^RES ready ')
    if [ "$ready" = 'RES ready 1||passed|1' ]; then pass "clean: IsReady() is 1 once the step after the install recorded passed, SavedCopy.Folder() is empty, and the install recorded its start no later than its end"; else fail "clean: the ready method, the folder, the step's outcome and the start record read '$ready'"; fi
    printf 'Set ^OcuDocket.Config("afterInstall")="failed"\nWrite !,"RES ready ",##class(OcuDocket.Core.SavedCopy).IsReady(),"|",##class(OcuDocket.Core.Config).AfterInstallOutcome()\nHalt\n' > "$scratch/ready-failed.cos"
    ready=$(bash "$stack" session --dir "$sdir" SC < "$scratch/ready-failed.cos" | tr -d '\r' | grep '^RES ready ')
    if [ "$ready" = 'RES ready 0|failed' ]; then pass "clean: with the step's record forced to failed, IsReady() is 0 and the outcome is failed"; else fail "clean: with the record forced to failed the ready method and the outcome read '$ready'"; fi
    printf 'Set ^OcuDocket.Config("afterInstall")="passed"\nWrite !,"RES ready ",##class(OcuDocket.Core.SavedCopy).IsReady(),"|",##class(OcuDocket.Core.Config).AfterInstallOutcome()\nHalt\n' > "$scratch/ready-passed.cos"
    ready=$(bash "$stack" session --dir "$sdir" SC < "$scratch/ready-passed.cos" | tr -d '\r' | grep '^RES ready ')
    if [ "$ready" = 'RES ready 1|passed' ]; then pass "clean: with the record put back to passed, IsReady() is 1 again"; else fail "clean: with the record put back to passed the ready method and the outcome read '$ready'"; fi
    before=$(table_state "$sdir")
    # The second run's tree copy points at a commit that answers 404 (40 zeros), and the instance's verified upstream/ files are
    # removed: a plan of none must fetch nothing and read no file, so the run still succeeds (a fetch would find no file to reuse and
    # fail on the 404).
    in_bare "$sdir" rm -rf /usr/irissys/mgr/ocudocket/fetched/supplied/upstream
    if in_bare "$sdir" test -e /usr/irissys/mgr/ocudocket/fetched/supplied/upstream; then
      fail "clean: the instance's upstream/ files were not removed, so the second run could not tell a fetch from none"
    else
      pass "clean: the instance's verified upstream/ files are removed before the second run"
    fi
    python3 -I - "$sdir/data/supplied/manifest.json" <<'PY'
import json, sys
path = sys.argv[1]
manifest = json.load(open(path))
manifest["source"]["commit"] = "0" * 40
open(path, "w").write(json.dumps(manifest, indent=2) + "\n")
PY
    run_os_block ipm-package SC "$scratch/clean-2.out"
    if grep -q 'ocudocket.*Activate SUCCESS' "$scratch/clean-2.out" && checks_ok prefixed 17 "$scratch/clean-2.out"; then
      pass "clean: a second ipm-package run, over a manifest whose commit answers 404, succeeds and passes the same 17 checks (a plan of none fetches nothing)"
    else
      fail "clean: the second ipm-package run: $(grep -v 'Rows Affected' "$scratch/clean-2.out" | tail -n 6)"
    fi
    if grep -Eq 'Loaded\.|LOAD DATA' "$scratch/clean-2.out"; then fail "clean: the second ipm-package run ran the product's loader"; else pass "clean: the second run ran no loader (its output has no loader line)"; fi
    after=$(table_state "$sdir")
    if [ -n "$before" ] && [ "$before" = "$after" ]; then pass "clean: the second run deletes and replaces nothing (the count and MAX(%ID) of all 17 tables are unchanged)"; else fail "clean: the tables changed over the second run"; fi
    # A repeat in one session (DW-84): the README's ipm-package block typed twice into one SC session, so the first run's bridge call
    # loads the Python packages and the second run, which copies the same files again, meets that process. Neither run is refused with
    # the restart text, and no plug-in is named.
    restart_message=$(sed -n 's/^Parameter RestartMessage = "\(.*\)";$/\1/p' "$tree/src/OcuDocket/Rules/Bridge.cls" | head -n 1)
    plugin_message=$(sed -n 's/^Parameter PluginMessage = "\(.*\)";$/\1/p' "$tree/src/OcuDocket/Ops/Installer.cls" | head -n 1)
    if [ -z "$restart_message" ] || [ -z "$plugin_message" ]; then fail "clean: the tree's Bridge or Installer class has no RestartMessage or PluginMessage parameter"; fi
    block_text=$(block "$tree/README.md" ipm-package objectscript)
    printf '%s\n%s\nHalt\n' "$block_text" "$block_text" | bash "$stack" session --dir "$sdir" SC | tr -d '\r' > "$scratch/clean-same.out"
    if [ "$(grep -c 'ocudocket.*Activate SUCCESS' "$scratch/clean-same.out")" = 2 ] && ! grep -q 'FAILURE' "$scratch/clean-same.out"; then
      pass "clean: two README ipm-package runs in one session both end Activate SUCCESS"
    else
      fail "clean: the two runs in one session: $(grep -v 'Rows Affected' "$scratch/clean-same.out" | tail -n 6)"
    fi
    if [ -n "$restart_message" ] && ! grep -qF "$restart_message" "$scratch/clean-same.out"; then pass "clean: the repeat in the same session shows no restart text"; else fail "clean: the repeat in the same session shows the restart text"; fi
    if [ -n "$plugin_message" ] && ! grep -qF "$plugin_message" "$scratch/clean-same.out"; then pass "clean: the repeat in the same session names no plug-in (no PluginMessage text)"; else fail "clean: the repeat in the same session shows the plug-in message"; fi
    # Each run of the pair started a job that waits until the session has left its transaction and then runs the step after the
    # install. The outcome for the install that ended last is read a second apart until it is passed with the instance ready (at
    # most 120 tries), and it must stay so for ten more reads, while the other job may still record.
    pair_line=""
    for ipm_try in $(seq 1 120); do
      pair_line=$(outcome_line)
      [ "$pair_line" = 'RES outcome passed|1' ] && break
      sleep 1
    done
    if [ "$pair_line" = 'RES outcome passed|1' ]; then
      for ipm_try in $(seq 1 10); do
        sleep 1
        pair_line=$(outcome_line)
        [ "$pair_line" = 'RES outcome passed|1' ] || break
      done
    fi
    if [ "$pair_line" = 'RES outcome passed|1' ]; then pass "clean: after the two runs in one session, the step after the install passed for the install that ended last, and the instance is ready"; else fail "clean: after the two runs in one session, the step's outcome and IsReady() read '$pair_line'"; fi
    if [ "$(table_state "$sdir")" = "$after" ]; then pass "clean: the two runs in one session delete and replace nothing (all 17 tables unchanged)"; else fail "clean: the tables changed over the two runs in one session: $(counts_line)"; fi
    # An upgrade over the running instance (DW-219): the package is loaded again, in a new session, from a copy of the tree with one
    # changed Python file. The items that ran before hold the old files, so the step after the install restarts them (a restarted
    # item's new job loads the new files), and the install-time commands end applied. The step passes with the instance ready, the
    # change item keeps one job, no step line or install output holds the restart text, and nothing in the 17 tables changes.
    upgrade_start=$(date +%s)
    in_bare "$sdir" sh -c 'cp -r /tmp/ocudocket /tmp/ocd-e79-upgrade && chmod -R u+w /tmp/ocd-e79-upgrade && echo "# upgrade" >> /tmp/ocd-e79-upgrade/python/ocudocket/__init__.py'
    printf 'zpm "load /tmp/ocd-e79-upgrade"\nHalt\n' | bash "$stack" session --dir "$sdir" SC | tr -d '\r' > "$scratch/clean-upgrade.out"
    if grep -q 'ocudocket.*Activate SUCCESS' "$scratch/clean-upgrade.out" && ! grep -q 'FAILURE' "$scratch/clean-upgrade.out"; then
      pass "clean: the package loaded again from a tree copy with one changed Python file, in a new session, ends Activate SUCCESS"
    else
      fail "clean: the upgrade run: $(grep -v 'Rows Affected' "$scratch/clean-upgrade.out" | tail -n 6)"
    fi
    upgrade_line=""
    for ipm_try in $(seq 1 120); do
      upgrade_line=$(outcome_line)
      [ "$upgrade_line" = 'RES outcome passed|1' ] && break
      sleep 1
    done
    echo "ipm_upgrade_seconds=$(( $(date +%s) - upgrade_start ))"
    if [ "$upgrade_line" = 'RES outcome passed|1' ]; then pass "clean: after the upgrade, the step after the install passed for the install that ended last, and the instance is ready"; else fail "clean: after the upgrade, the step's outcome and IsReady() read '$upgrade_line'"; fi
    upgrade_lines=$(printf 'Set i="" For { Set i=$Order(^OcuDocket.Config("afterInstall","line",i)) Quit:i=""  Write !,"RES step ",^OcuDocket.Config("afterInstall","line",i) }\nHalt\n' | bash "$stack" session --dir "$sdir" SC | tr -d '\r' | grep '^RES step ')
    if printf '%s\n' "$upgrade_lines" | grep -qx 'RES step STEP changes restarted' && ! printf '%s\n' "$upgrade_lines" | grep -q 'already running'; then
      pass "clean: the step after the upgrade restarted the change item and found none already running"
    else
      fail "clean: the step lines after the upgrade: $(printf '%s\n' "$upgrade_lines" | tr '\n' '|')"
    fi
    if [ -n "$restart_message" ] && ! grep -qF "$restart_message" "$scratch/clean-upgrade.out" && ! printf '%s\n' "$upgrade_lines" | grep -qF "$restart_message"; then pass "clean: the upgrade shows no restart text"; else fail "clean: the upgrade shows the restart text"; fi
    upgrade_jobs=$(printf 'Set j=##class(%%ResultSet).%%New("Ens.Util.Statistics:EnumerateJobStatus") Do j.Execute("OcuDocket Changes") Set n=0 While j.Next() { Set n=n+1 } Write !,"RES jobs ",n\nHalt\n' | bash "$stack" session --dir "$sdir" SC | tr -d '\r' | sed -n 's/^RES jobs //p' | head -n 1)
    if [ "$upgrade_jobs" = 1 ]; then pass "clean: OcuDocket Changes has one job after the upgrade"; else fail "clean: OcuDocket Changes has '$upgrade_jobs' jobs after the upgrade"; fi
    if [ "$(table_state "$sdir")" = "$after" ]; then pass "clean: the upgrade deletes and replaces nothing (all 17 tables unchanged)"; else fail "clean: the tables changed over the upgrade: $(counts_line)"; fi
    # A last run, refused: the tree copy's manifest now says SC_Data.SalesOrder holds one row more. The earlier install stays
    # (IPM rolls back), with its copied folder, and no product row changes.
    python3 -I - "$sdir/data/supplied/manifest.json" <<'PY'
import json, sys
path = sys.argv[1]
manifest = json.load(open(path))
for entry in manifest["files"]:
    if entry["table"] == "SC_Data.SalesOrder":
        entry["rows"] += 1
open(path, "w").write(json.dumps(manifest, indent=2) + "\n")
PY
    run_os_block ipm-package SC "$scratch/clean-3.out"
    if grep -qF "$stop_message" "$scratch/clean-3.out" && grep -q 'Activate FAILURE' "$scratch/clean-3.out"; then pass "clean: a third run over a manifest the tables do not match is refused with the stop message"; else fail "clean: the third run was not refused: $(tail -n 4 "$scratch/clean-3.out")"; fi
    remains "$scratch/clean-remains.out"
    if grep -qx 'RES module 1' "$scratch/clean-remains.out" && grep -qx 'RES folder 1' "$scratch/clean-remains.out" \
      && grep -qx 'RES items 7' "$scratch/clean-remains.out" && grep -qx 'RES jobs 1' "$scratch/clean-remains.out" && grep -qx 'RES kpijobs 2' "$scratch/clean-remains.out"; then
      pass "clean: the earlier install stays after the refused run, with its copied folder, its seven OcuDocket items, the change item's one job and the KPI reader's two jobs"
    else
      fail "clean: after the refused run: $(tr '\n' ' ' < "$scratch/clean-remains.out")"
    fi
    if [ "$(table_state "$sdir")" = "$after" ]; then pass "clean: the refused run changed no product row"; else fail "clean: the refused run changed the tables: $(counts_line)"; fi
    echo "ipm_clean_seconds=$clean_seconds"
    if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then printf '### IPM tier\n\n- ipm_clean_seconds=%s\n' "$clean_seconds" >> "$GITHUB_STEP_SUMMARY"; fi
    ipm_down clean
  }

  # fetch_refused <case> <python statements on m (the copy's manifest)> <Dataset parameter that holds the message> <the path it names>:
  # the tree copy's manifest is changed, and the README's IPM blocks must stop the install after the fetch, with that message
  # naming the path and its address, and leave nothing.
  fetch_refused() {
    local name=$1 edit=$2 parameter=$3 path=$4 text start middle expected url
    case_name=$name
    ipm_up "$name" || return 0
    python3 -I - "$sdir/data/supplied/manifest.json" "$edit" <<'PY'
import json, sys
path = sys.argv[1]
m = json.load(open(path))
exec(sys.argv[2])
open(path, "w").write(json.dumps(m, indent=2) + "\n")
PY
    text=$(sed -n "s/^Parameter $parameter = \"\(.*\)\";\$/\1/p" "$tree/src/OcuDocket/Product/Dataset.cls" | head -n 1)
    start=${text%%'{path}'*}
    middle=${text#*'{path}'}
    middle=${middle%%'{url}'*}
    expected="$start$path$middle"
    url=$(python3 -I -c 'import json, sys; m = json.load(open(sys.argv[1])); e = [f for f in m["files"] if f["path"] == sys.argv[2]][0]; print("%s/raw/%s/%s" % (m["source"]["repository"], m["source"]["commit"], e["path"]))' "$sdir/data/supplied/manifest.json" "$path")
    ipm_blocks "$scratch/$name.out"
    cat "$scratch/$name.out"
    if [ -n "$text" ] && grep -qF "$expected$url" "$scratch/$name.out" && grep -q 'Activate FAILURE' "$scratch/$name.out" && ! grep -q 'ocudocket.*Activate SUCCESS' "$scratch/$name.out"; then
      pass "$name: the IPM load fails with the message that names $path and its address"
    else
      fail "$name: the failure is not as expected (wanted '$expected$url'): $(tail -n 4 "$scratch/$name.out")"
    fi
    if checks_ok prefixed 0 "$scratch/$name.out" && ! grep -q ' Loaded\.$' "$scratch/$name.out"; then pass "$name: no check line and no loader line is shown, so nothing was loaded"; else fail "$name: a check or a loader line is shown, so something was loaded"; fi
    nothing_remains "$name"
    if table_state "$sdir" | state_check empty; then pass "$name: every product table is empty"; else fail "$name: product rows exist: $(counts_line)"; fi
    ipm_down "$name"
  }

  # hash: the manifest's sha256 for salesOrders.csv is not the file's. The 10 files before it are fetched and match, it is
  # fetched and does not, the 6 after it are not requested, and no loader runs.
  case_hash() {
    fetch_refused hash "e = [f for f in m['files'] if f['file'] == 'salesOrders.csv'][0]; e['sha256'] = e['sha256'][:-1] + ('0' if e['sha256'][-1] != '0' else '1')" HashMessage dataset/salesOrders.csv
  }

  # unreachable: the pinned commit is 40 zeros, so the first file (carriers.csv) answers 404 on every try.
  case_unreachable() {
    fetch_refused unreachable "m['source']['commit'] = '0' * 40" FetchFailedMessage dataset/carriers.csv
  }

  case_manifest() {
    case_name=manifest
    ipm_up manifest || return 0
    python3 -I - "$sdir/data/supplied/manifest.json" <<'PY'
import json, sys
path = sys.argv[1]
manifest = json.load(open(path))
for entry in manifest["files"]:
    if entry["table"] == "SC_Data.SalesOrder":
        entry["rows"] += 1
open(path, "w").write(json.dumps(manifest, indent=2) + "\n")
PY
    ipm_blocks "$scratch/manifest.out"
    cat "$scratch/manifest.out"
    if grep -q 'SC_Data.SalesOrder (salesOrders.csv) has ' "$scratch/manifest.out" && grep -q 'Activate FAILURE' "$scratch/manifest.out" && ! grep -q 'ocudocket.*Activate SUCCESS' "$scratch/manifest.out"; then
      pass "manifest: the IPM load fails before any write, with a message naming SC_Data.SalesOrder (salesOrders.csv)"
    else
      fail "manifest: the failure is not as expected"
    fi
    if checks_ok prefixed 0 "$scratch/manifest.out" && ! grep -q ' Loaded\.$' "$scratch/manifest.out"; then pass "manifest: no check line and no loader line is shown, so nothing was loaded"; else fail "manifest: a check or a loader line is shown, so something was loaded"; fi
    remains_start=$(installer_text RemainsMessage) || remains_start=""
    remains_start=${remains_start%%,*}
    if [ -z "$remains_start" ]; then
      fail "manifest: the Installer has no RemainsMessage to look for"
    elif grep -qF "$remains_start" "$scratch/manifest.out"; then
      fail "manifest: a refusal before the declarations carries the remains sentence"
    else
      pass "manifest: a refusal before the declarations carries no remains sentence"
    fi
    nothing_remains "manifest"
    echo "rows_after_refusal=$(counts_line)"
    if table_state "$sdir" | state_check empty; then pass "manifest: every product table is empty after the rollback"; else fail "manifest: product rows survived the rollback: $(counts_line)"; fi
    ipm_down manifest
  }

  # engine_lines <tree copy> <as-of date>: one line for each figure of the copy's expected/supplied/<as-of>/step-1-engine.json, in file
  # order, as the install writes it when it matches: CHECK step-1-engine/<name> is <value>, as <file> says.
  engine_lines() {
    python3 -I - "$1" "$2" <<'PY'
import json, os, sys
folder, as_of = sys.argv[1:3]
relative = "expected/supplied/%s/step-1-engine.json" % as_of
for name, value in json.load(open(os.path.join(folder, relative)))["figures"].items():
    print("CHECK step-1-engine/%s is %s, as %s says" % (name, value, relative))
PY
  }

  case_loaded() {
    case_name=loaded
    bare_loaded loaded main-only || return 0
    write_figures_probe "$sdir" match
    printf '1\n' >> "$sdir/release/steps"
    read -r snap rows <<EOF
$(probe_values "$sdir")
EOF
    ipm_blocks "$scratch/loaded.out"
    cat "$scratch/loaded.out"
    if grep -q 'ocudocket.*Activate SUCCESS' "$scratch/loaded.out" && ! grep -q 'FAILURE' "$scratch/loaded.out"; then pass "loaded: the README's IPM blocks succeed"; else fail "loaded: the install did not succeed"; fi
    if checks_ok prefixed 17 "$scratch/loaded.out"; then pass "loaded: the terminal shows the 17 CHECK lines in manifest order"; else fail "loaded: the terminal does not show the 17 CHECK lines in manifest order"; fi
    if [ "$(grep '^CHECK ' "$scratch/loaded.out" | tail -n 3)" = "$(figure_lines supplied "$snap" "$rows")" ]; then
      pass "loaded: after the 17 dataset lines the terminal shows one CHECK line for each figure of zz-figures, in file order (carrier-rows $rows, minimum-days 21, as-of $snap)"
    else
      fail "loaded: the figure lines are not as expected: $(grep '^CHECK zz-' "$scratch/loaded.out" | tr '\n' '|')"
    fi
    engine=$(engine_lines "$sdir" "$snap")
    if [ -n "$engine" ] && [ "$(grep '^CHECK ' "$scratch/loaded.out" | grep -v '^CHECK SC_Data\.')" = "$engine
$(figure_lines supplied "$snap" "$rows")" ]; then
      pass "loaded: with step 1 on, after the 17 dataset lines the terminal shows one CHECK step-1-engine line for each of the $(printf '%s\n' "$engine" | wc -l | tr -d ' ') figures of expected/supplied/$snap/step-1-engine.json, in file order, before the three zz-figures lines"
    else
      fail "loaded: the step-1-engine lines are not as expected: $(grep -c '^CHECK step-1-engine/' "$scratch/loaded.out") of $(printf '%s\n' "$engine" | wc -l | tr -d ' '), first: $(grep -m 1 '^CHECK step-1-engine/' "$scratch/loaded.out")"
    fi
    if [ "$(grep -c '^CHECK zz-' "$scratch/loaded.out")" = 3 ] && ! grep -q 'zz-later\|zz-nobody' "$scratch/loaded.out"; then
      pass "loaded: no other figure is compared: the files of a plug-in whose step is off, of an owner that is no plug-in and of another as-of date are not read"
    else
      fail "loaded: the figure lines are not exactly the three of zz-figures: $(grep '^CHECK zz-' "$scratch/loaded.out" | tr '\n' '|')"
    fi
    after=$(table_state "$sdir")
    if [ "$(printf '%s\n' "$before" | grep -v 'SC_Data.BOM ')" = "$(printf '%s\n' "$after" | grep -v 'SC_Data.BOM ')" ] && [ "$(printf '%s\n' "$after" | grep -vc 'SC_Data.BOM ')" = 16 ]; then
      pass "loaded: the 16 main tables kept their counts and MAX(%ID)"
    else
      fail "loaded: the main tables changed: before $(printf '%s' "$before" | awk '{printf "%s=%s/%s ", $3, $4, $5}') after $(printf '%s' "$after" | awk '{printf "%s=%s/%s ", $3, $4, $5}')"
    fi
    if printf '%s\n' "$after" | state_check full; then pass "loaded: the bill of materials is at its count"; else fail "loaded: the tables are not at the manifest's counts"; fi
    final_check "loaded" "$surl" "$sdir"
    step1_state "$scratch/loaded-step1-1.out"
    if [ "$(grep -c '^RES object .* ok$' "$scratch/loaded-step1-1.out")" = 3 ] && grep -qx 'RES setting humidity-threshold 90' "$scratch/loaded-step1-1.out" \
       && grep -qx 'RES setting shortest-humid-period 12' "$scratch/loaded-step1-1.out" && grep -qx 'RES setting storm-look-ahead 48' "$scratch/loaded-step1-1.out" && grep -qx 'RES step1classes 3' "$scratch/loaded-step1-1.out"; then
      pass "loaded: with step 1 on, the install created the three objects (each definition holds its declared attributes) and the records humidity-threshold 90, shortest-humid-period 12 and storm-look-ahead 48"
    else
      fail "loaded: the step 1 objects and records after the first run: $(tr '\n' '|' < "$scratch/loaded-step1-1.out")"
    fi
    # DW-61: a repeat install after a setting was changed compares the figures worked with the declared defaults, so it does not stop
    # on minimum-days, and it leaves the changed record as it is; humidity-threshold (step 1) is changed too, and kept the same way.
    cat > "$scratch/loaded-set.cos" <<'EOF'
Set sc=##class(OcuDocket.Product.DataApi).Update("ocusettings","minimum-days",{"settingValue":"14"})
Write !,"RES update ",$SYSTEM.Status.IsOK(sc)
Set sc=##class(OcuDocket.Product.DataApi).Update("ocusettings","humidity-threshold",{"settingValue":"85"})
Write !,"RES update-threshold ",$SYSTEM.Status.IsOK(sc)
Halt
EOF
    bash "$stack" session --dir "$sdir" SC < "$scratch/loaded-set.cos" | tr -d '\r' | grep '^RES ' > "$scratch/loaded-set.out"
    if grep -qx 'RES update 1' "$scratch/loaded-set.out" && grep -qx 'RES update-threshold 1' "$scratch/loaded-set.out"; then
      pass "loaded: minimum-days is set to 14 and humidity-threshold to 85 through the data API"
    else
      fail "loaded: minimum-days could not be set to 14 or humidity-threshold to 85"
    fi
    run_os_block ipm-package SC "$scratch/loaded-2.out"
    if grep -q 'ocudocket.*Activate SUCCESS' "$scratch/loaded-2.out" && ! grep -q 'FAILURE' "$scratch/loaded-2.out"; then
      pass "loaded: the README's ipm-package block runs again after the change and succeeds"
    else
      fail "loaded: the repeat install did not succeed: $(grep -v 'Rows Affected' "$scratch/loaded-2.out" | tail -n 6)"
    fi
    if [ "$(grep -c '^CHECK zz-' "$scratch/loaded-2.out")" = 3 ] && [ "$(grep '^CHECK ' "$scratch/loaded-2.out" | tail -n 3)" = "$(figure_lines supplied "$snap" "$rows")" ]; then
      pass "loaded: the repeat shows exactly the three CHECK zz- lines, with CHECK zz-figures/minimum-days is 21 (the declared default)"
    else
      fail "loaded: the repeat's figure lines are not as expected: $(grep '^CHECK zz-' "$scratch/loaded-2.out" | tr '\n' '|')"
    fi
    if [ "$(grep '^CHECK ' "$scratch/loaded-2.out" | grep -v '^CHECK SC_Data\.')" = "$engine
$(figure_lines supplied "$snap" "$rows")" ]; then
      pass "loaded: the repeat shows the same step-1-engine lines, then the three zz-figures lines"
    else
      fail "loaded: the repeat's step-1-engine lines are not as expected: $(grep -c '^CHECK step-1-engine/' "$scratch/loaded-2.out") of $(printf '%s\n' "$engine" | wc -l | tr -d ' ')"
    fi
    cat > "$scratch/loaded-get.cos" <<'EOF'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT settingValue v FROM SC_Data.OcuSetting WHERE uid = 'minimum-days'") Do r.%Next() Write !,"RES minimum-days ",r.v
Halt
EOF
    if bash "$stack" session --dir "$sdir" SC < "$scratch/loaded-get.cos" | tr -d '\r' | grep -qx 'RES minimum-days 14'; then
      pass "loaded: the record still says 14 after the repeat"
    else
      fail "loaded: the minimum-days record is not 14 after the repeat"
    fi
    step1_state "$scratch/loaded-step1-2.out"
    if [ "$(grep '^RES definition ' "$scratch/loaded-step1-1.out")" = "$(grep '^RES definition ' "$scratch/loaded-step1-2.out")" ] && [ "$(grep -c '^RES definition ' "$scratch/loaded-step1-2.out")" = 3 ] \
       && [ "$(grep -c '^RES object .* ok$' "$scratch/loaded-step1-2.out")" = 3 ]; then
      pass "loaded: after the repeat each of the three definitions reads back identical to the first run's, and each holds its declared attributes"
    else
      fail "loaded: the definitions after the repeat differ from the first run's: $(tr '\n' '|' < "$scratch/loaded-step1-2.out" | cut -c1-600)"
    fi
    if grep -qx 'RES setting humidity-threshold 85' "$scratch/loaded-step1-2.out" && grep -qx 'RES setting shortest-humid-period 12' "$scratch/loaded-step1-2.out" && grep -qx 'RES setting storm-look-ahead 48' "$scratch/loaded-step1-2.out" \
       && grep -qx 'RES settings 4' "$scratch/loaded-step1-2.out" && grep -qx 'RES step1classes 3' "$scratch/loaded-step1-2.out"; then
      pass "loaded: after the repeat humidity-threshold still says 85, the other two step 1 records are as they were, there are 4 records (one for each key) and the 3 objects' classes"
    else
      fail "loaded: the step 1 records after the repeat: $(tr '\n' '|' < "$scratch/loaded-step1-2.out" | cut -c1-600)"
    fi
    ipm_down loaded
  }

  case_other() {
    case_name=other
    bare_loaded other short || return 0
    ipm_blocks "$scratch/other.out"
    cat "$scratch/other.out"
    if grep -qF "$stop_message" "$scratch/other.out" && grep -q 'SC_Data.Carrier' "$scratch/other.out" && grep -q 'Activate FAILURE' "$scratch/other.out"; then
      pass "other: the install stops with the stop message, naming the first table that does not match"
    else
      fail "other: the stop message is not in the output: $(tail -n 4 "$scratch/other.out")"
    fi
    if ! grep -q '^CHECK ' "$scratch/other.out"; then pass "other: no CHECK line is shown"; else fail "other: CHECK lines were shown"; fi
    if grep -Eq 'Loaded\.|LOAD DATA' "$scratch/other.out"; then fail "other: the refused install ran the product's loader"; else pass "other: the refused install ran no loader (its output has no loader line)"; fi
    nothing_remains "other"
    after=$(table_state "$sdir")
    if [ -n "$before" ] && [ "$before" = "$after" ]; then pass "other: the product tables are unchanged"; else fail "other: the product tables changed: $(counts_line)"; fi
    echo "rows_after_refusal=$(counts_line)"
    ipm_down other
  }

  # unchecked: the instance held data (the loader filled the 16 main tables) and the shipped tree holds no expected file of an owner the install
  # compares (no plug-in has one, and release/steps holds 0 alone, so no step-<n>-engine file is read), so there is nothing to compare it with: the
  # install stops before the dataset is loaded.
  case_unchecked() {
    case_name=unchecked
    bare_loaded unchecked main-only || return 0
    read -r snap rows <<EOF
$(probe_values "$sdir")
EOF
    ipm_blocks "$scratch/unchecked.out"
    cat "$scratch/unchecked.out"
    expected=$(installer_text --figure NoFiguresDetail dataset=supplied "asOf=$snap")
    if grep -qF "$expected" "$scratch/unchecked.out" && grep -q 'Activate FAILURE' "$scratch/unchecked.out" && ! grep -q 'ocudocket.*Activate SUCCESS' "$scratch/unchecked.out"; then
      pass "unchecked: the install stops after Activate FAILURE with the figure stop and the no-figures detail for supplied on $snap, ending with the clean-instance sentence"
    else
      fail "unchecked: the stop is not as expected (wanted '$expected'): $(tail -n 4 "$scratch/unchecked.out")"
    fi
    if ! grep -q '^CHECK ' "$scratch/unchecked.out" && ! grep -Eq 'Loaded\.|LOAD DATA' "$scratch/unchecked.out"; then pass "unchecked: no CHECK line and no loader line is shown"; else fail "unchecked: a check or a loader line is shown"; fi
    nothing_remains "unchecked"
    after=$(table_state "$sdir")
    if [ -n "$before" ] && [ "$before" = "$after" ]; then pass "unchecked: the product tables are as they were"; else fail "unchecked: the product tables changed: $(counts_line)"; fi
    ipm_down unchecked
  }

  # nobom: a clean instance and a manifest with no LoadBOM entry. The plan is main (the manifest has no bill of materials to load),
  # and a clean instance held nothing: the install must not stop at the figure gate with the "held data" detail (R-2).
  case_nobom() {
    case_name=nobom
    ipm_up nobom || return 0
    python3 -I - "$sdir/data/supplied/manifest.json" <<'PY'
import json, sys
path = sys.argv[1]
manifest = json.load(open(path))
manifest["files"] = [e for e in manifest["files"] if e["loader"] != "LoadBOM"]
open(path, "w").write(json.dumps(manifest, indent=2) + "\n")
PY
    if [ "$(python3 -I -c 'import json, sys; print(len(json.load(open(sys.argv[1]))["files"]))' "$sdir/data/supplied/manifest.json")" = 16 ]; then
      pass "nobom: the tree copy's manifest names 16 files and no LoadBOM entry"
    else
      fail "nobom: the tree copy's manifest was not changed to 16 files"
    fi
    ipm_blocks "$scratch/nobom.out"
    cat "$scratch/nobom.out"
    if grep -q 'ocudocket.*Activate SUCCESS' "$scratch/nobom.out" && ! grep -q 'FAILURE' "$scratch/nobom.out" && ! grep -q 'reference figures' "$scratch/nobom.out"; then
      pass "nobom: the README's IPM blocks succeed, with no figure stop"
    else
      fail "nobom: the install did not succeed, or it stopped at the figure gate: $(grep -v 'Rows Affected' "$scratch/nobom.out" | tail -n 4)"
    fi
    if checks_ok prefixed 16 "$scratch/nobom.out"; then pass "nobom: the terminal shows the 16 CHECK lines in manifest order"; else fail "nobom: the terminal does not show the 16 CHECK lines in manifest order"; fi
    if ! grep -q 'SC_Data.BOM' "$scratch/nobom.out" && ! grep -q '^BOM Loaded\.$' "$scratch/nobom.out"; then pass "nobom: no check line and no loader line names the bill of materials"; else fail "nobom: the bill of materials is named in the output"; fi
    if table_state "$sdir" | state_check main-only; then pass "nobom: the 16 main tables are at their counts and SC_Data.BOM is empty"; else fail "nobom: the tables are not as expected: $(counts_line)"; fi
    ipm_down nobom
  }

  # figures: the plug-in's figure differs from its expected file after the load; the install stops and the load is rolled back.
  case_figures() {
    case_name=figures
    ipm_up figures || return 0
    write_figures_probe "$sdir" differs
    read -r snap rows <<EOF
$(probe_values "$sdir")
EOF
    ipm_blocks "$scratch/figures.out"
    cat "$scratch/figures.out"
    expected=$(installer_text --figure DifferDetail figure=zz-figures/minimum-days worked=21 "file=expected/supplied/$snap/zz-figures.json" expected=22)
    remains=$(installer_text RemainsMessage account=ocudocket_service "objects=the custom object OcuSetting with its records")
    if grep -qF "$expected $remains" "$scratch/figures.out" && grep -q 'Activate FAILURE' "$scratch/figures.out" && ! grep -q 'ocudocket.*Activate SUCCESS' "$scratch/figures.out"; then
      pass "figures: the install stops after Activate FAILURE with the figure stop: zz-figures/minimum-days works out 21 and the file says 22, ending with the clean-instance sentence and then the remains sentence, which names ocudocket_service and the custom object OcuSetting with its records"
    else
      fail "figures: the stop is not as expected (wanted '$expected $remains'): $(tail -n 4 "$scratch/figures.out")"
    fi
    if checks_ok prefixed 17 "$scratch/figures.out" && [ "$(grep '^CHECK zz-' "$scratch/figures.out")" = "$(figure_lines supplied "$snap" "$rows" | sed -n 1p)" ]; then
      pass "figures: the 17 dataset lines show, then one figure line, for carrier-rows, and none for the figure that differs or the one after it"
    else
      fail "figures: the check lines are not as expected: $(grep '^CHECK ' "$scratch/figures.out" | tail -n 3 | tr '\n' '|')"
    fi
    nothing_remains figures "service=1 custom=2"
    if grep -qx 'RES service 1' "$scratch/remains.out" && grep -qx 'RES custom 2' "$scratch/remains.out"; then
      pass "figures: the refusal left the service account and SC.Data.OcuSetting, which the remains sentence names and the rerun below completes"
    else
      fail "figures: the refusal did not leave what the remains sentence names: $(grep -E '^RES (service|custom) ' "$scratch/remains.out" | tr '\n' ' ')"
    fi
    if table_state "$sdir" | state_check empty; then pass "figures: every product table is empty after the rollback"; else fail "figures: product rows survived the rollback: $(counts_line)"; fi
    # The residue of the refusal is what the remains sentence says a later install completes: with the cause removed (the file
    # says 21) the README's ipm-package block runs again over it, and the install succeeds.
    write_figures_probe "$sdir" match
    t0=$SECONDS
    run_os_block ipm-package SC "$scratch/figures-2.out"
    echo "figures_rerun_seconds=$((SECONDS - t0))"
    if grep -q 'ocudocket.*Activate SUCCESS' "$scratch/figures-2.out" && ! grep -q 'FAILURE' "$scratch/figures-2.out" && checks_ok prefixed 17 "$scratch/figures-2.out"; then
      pass "figures: with the cause removed, the README's ipm-package block runs again over the residue and succeeds, with the 17 CHECK lines"
    else
      fail "figures: the rerun did not succeed: $(grep -v 'Rows Affected' "$scratch/figures-2.out" | tail -n 6)"
    fi
    cat > "$scratch/figures-adapter.cos" <<'EOF'
Write !,"RES roles ",##class(OcuDocket.Ops.ServiceAccount).RolesHeld()
Halt
EOF
    adapter_state=$(bash "$stack" session --dir "$sdir" SC < "$scratch/figures-adapter.cos" | tr -d '\r' | grep '^RES ')
    step1_state "$scratch/figures-step1.out"
    if grep -qx 'RES settings 1' "$scratch/figures-step1.out" && grep -qx 'RES setting minimum-days 21' "$scratch/figures-step1.out"; then
      pass "figures: after the rerun SC_Data.OcuSetting holds one record, minimum-days 21"
    else
      fail "figures: after the rerun the settings are: $(tr '\n' '|' < "$scratch/figures-step1.out")"
    fi
    if printf '%s\n' "$adapter_state" | grep -qx 'RES roles SC_SC_API_Analytics,SC_SC_API_CRUD'; then
      pass "figures: after the rerun the service account holds exactly SC_SC_API_CRUD and SC_SC_API_Analytics"
    else
      fail "figures: after the rerun the service account holds: $(printf '%s\n' "$adapter_state" | sed -n 's/^RES roles //p')"
    fi
    ipm_down figures
  }

  for c in $ipm_cases; do
    "case_$c"
  done
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
