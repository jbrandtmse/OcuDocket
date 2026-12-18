# --rules  runs only the Python packages' tier, on a copy of the tree (<tree>-rules) into which it writes probe plug-ins and probe
#         tools at run time (nothing of them is committed), and a stack that ci/stack.sh starts from the copy and the tier always
#         removes. It checks the status call's features, in the order the call lists them (`status` and the on-step probe; not
#         the off-step one; after the steps `0 back-test soft-goods` are recorded the features stay as last recorded until
#         Bridge.RecordFeatures runs, and then the others are there too, with soft-goods listed once
#         though two probes name it; the record put back and recorded again), OcuDocket.Rules.Bridge Call (a function
#         that returns decimals, and one that returns a float, which is refused naming it; and the reference-figure reader, whose
#         refusal reaches the caller as its own plain text), Tool (both dataset readers at the
#         manifest's counts, with the same tables), that the Python packages, data/, expected/ and release/ are in the manager
#         directory after a restore and after a container re-create (the features again), that a probe removed from the tree is gone
#         from the instance after a reload, that the same reload records the steps of the copy's release/steps (`0 back-test`, so the
#         back-test probe loads), and that a module without detect makes the reload fail naming the module (then that the
#         next reload, without it, succeeds). It prints rules_seconds= and reload_seconds=.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname="rules$$"
  rtree="$tree-rules"
  rules_cleanup() {
    bash "$stack" down --name "$sname" >/dev/null 2>&1
    [ -z "$rtree" ] || rm -rf "$rtree"
  }
  trap 'rules_cleanup; cleanup' EXIT
  user=sam
  pw=ocudocket

  # The probes: written into the copy at run time, never committed.
  down_tree "$rtree"
  rm -rf "$rtree"
  cp -R "$tree" "$rtree" && rm -f "$rtree/.env"
  py="$rtree/python"
  cat > "$py/ocudocket/warnings/zz_probe.py" <<'EOF'
STEP = "0"
KIND = "zz-probe"


def detect(tables, context, readings):
    return []
EOF
  cat > "$py/ocudocket/kinds/zz_later.py" <<'EOF'
STEP = "back-test"
KIND = "zz-later"


def detect(tables, context, readings):
    return []
EOF
  cat > "$py/ocudocket/jobs/zz_soft.py" <<'EOF'
STEP = "soft-goods"
KIND = "zz-soft"


def detect(tables, context, readings):
    return []
EOF
  cat > "$py/ocudocket/jobs/zz_soft_two.py" <<'EOF'
STEP = "soft-goods"
KIND = "zz-soft-two"


def detect(tables, context, readings):
    return []
EOF
  mkdir -p "$py/ocudocket/engine/zz_folder"
  : > "$py/ocudocket/engine/zz_folder/__init__.py"
  : > "$py/ocudocket/engine/zz_folder/inner.py"
  cat > "$py/ocudocket/engine/zz_probe.py" <<'EOF'
from decimal import Decimal


def sample():
    return {"money": Decimal("12.50"), "n": 3, "key": "common.x.y", "rows": (1, 2)}


def bad():
    return {"price": 1.5}
EOF
  cat > "$py/ocudocket_tools/zz_probe.py" <<'EOF'
from ocudocket_io import csv_files, manifest, tables


def main(args):
    folder, files = args[0], args[1]
    listed = manifest.load(folder)
    from_files = csv_files.read(folder, files)
    from_tables = tables.read(listed)
    return {
        "csv": {table: len(rows) for table, rows in from_files.items()},
        "tables": {table: len(rows) for table, rows in from_tables.items()},
        "rows_are_dicts": all(isinstance(row, dict) for rows in list(from_files.values()) + list(from_tables.values()) for row in rows),
        "args": args,
    }
EOF

  durable=/durable/iris/mgr
  features() { # prints the status call's features in the order the call lists them, as Python prints a list; ? when it does not answer 200
    if [ "$(http "$scratch/rf.json" -u "$user:$pw" "$surl/v1/status")" = 200 ]; then json "$scratch/rf.json" "j['data']['features']"; else echo "?"; fi
  }
  # rules_lines: runs the lines on stdin in an IRIS session in SC, then Halt, and prints the RES lines.
  rules_lines() { session_lines "$sdir" SC; }
  # files_there <label>: the Python packages, the copied data, expected and release folders, and the probe files.
  files_there() {
    local missing="" path
    for path in python/ocudocket/plugins.py python/ocudocket/plain.py python/ocudocket/warnings/zz_probe.py python/ocudocket_io/csv_files.py \
      python/ocudocket_io/tables.py python/ocudocket_io/manifest.py python/ocudocket_tools/zz_probe.py ocudocket/data/supplied/manifest.json \
      ocudocket/data/supplied/LICENSE ocudocket/fetched/supplied/load/bom.csv ocudocket/fetched/supplied/upstream/dataset/BOM.csv ocudocket/expected ocudocket/release/steps; do
      in_tree "$sdir" test -e "$durable/$path" || missing="$missing $path"
    done
    if [ -z "$missing" ]; then pass "$1: the Python packages and the copies of data/, expected/ and release/ are in the manager directory"; else fail "$1: missing under $durable:$missing"; fi
  }
  tool_line() {
    rules_lines <<'EOF'
Set sc=##class(OcuDocket.Rules.Bridge).Tool("zz_probe",[(##class(OcuDocket.Core.Config).PackageFolder()_"data/supplied"),(##class(OcuDocket.Product.Dataset).FilesFolder("supplied")),"extra"],.r)
Write !,"RES tool ",$SYSTEM.Status.IsOK(sc),"|",$Select($IsObject(r):r.%ToJSON(),1:$SYSTEM.Status.GetErrorText(sc))
EOF
  }
  # tool_ok: the probe tool's answer holds both readers' counts at the manifest's, the same tables, dict rows and its arguments.
  tool_ok() {
    tool_line | sed -n 's/^RES tool 1|//p' | python3 -I -c '
import json, sys
manifest = json.load(open(sys.argv[1] + "/data/supplied/manifest.json"))["files"]
j = json.loads(sys.stdin.read())
want = [(e["table"], e["rows"]) for e in manifest]
ok = len(want) == 17 and list(j["csv"].items()) == want and list(j["tables"].items()) == want and j["rows_are_dicts"] is True and j["args"][2:] == ["extra"]
sys.exit(0 if ok else 1)
' "$tree"
  }

  rules_t0=$SECONDS
  t0=$SECONDS
  up_out=$(bash "$stack" up --name "$sname" --from "$rtree" 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$surl" ]; then
    pass "rules stack: up from the tree copy with the probes ($((SECONDS - t0)) s)"
  else
    fail "rules stack: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    exit 1
  fi

  # The scan, through the status call: the on-step probe is a feature, the off-step ones are not.
  if [ "$(features)" = "['status', 'zz-probe']" ]; then pass "features: status and zz-probe, and neither zz-later nor soft-goods"; else fail "features: $(features)"; fi
  files_there "install"

  # The bridge: a function that returns decimals, a tuple and numbers, and one that returns a float.
  call_out=$(rules_lines <<'EOF'
Set sc=##class(OcuDocket.Rules.Bridge).Call("ocudocket.engine.zz_probe:sample",[],.r)
Write !,"RES sample ",$SYSTEM.Status.IsOK(sc),"|",r.%ToJSON()
Set sc=##class(OcuDocket.Rules.Bridge).Call("ocudocket.engine.zz_probe:bad",[],.r)
Write !,"RES bad ",$SYSTEM.Status.IsOK(sc),"|",$SYSTEM.Status.GetErrorText(sc)
Set sc=##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read",[(##class(OcuDocket.Core.Config).PackageFolder()_"expected/"),"../x","2026-12-11",["a"]],.r)
Write !,"RES figures ",$SYSTEM.Status.IsOK(sc),"|",$SYSTEM.Status.GetErrorText(sc)
EOF
)
  if printf '%s\n' "$call_out" | grep -qxF 'RES sample 1|{"money":"12.50","n":3,"key":"common.x.y","rows":[1,2]}'; then
    pass "bridge: Call returns the decimal as the string 12.50, the tuple as a list, the integer and the key unchanged"
  else
    fail "bridge: Call on sample answered: $call_out"
  fi
  if printf '%s\n' "$call_out" | grep '^RES bad 0|' | grep -qF 'ocudocket.engine.zz_probe:bad'; then
    pass "bridge: a float is refused, with an error that names the function"
  else
    fail "bridge: Call on bad answered: $call_out"
  fi
  if printf '%s\n' "$call_out" | grep '^RES figures 0|' | grep -qF "is not a plain name." && ! printf '%s\n' "$call_out" | grep '^RES figures ' | grep -qF "failed:"; then
    pass "bridge: a reference-figure reader that refuses its arguments gives its own plain text, not a 'failed:' line"
  else
    fail "bridge: Call on ocudocket_io.expected:read answered: $call_out"
  fi
  if tool_ok; then pass "bridge: Tool runs the probe tool, and both readers give the 17 tables at the manifest's counts"; else fail "bridge: the probe tool answered: $(tool_line)"; fi

  # The steps: recorded steps switch the other probes on, and the record is put back.
  old_steps=$(rules_lines <<'EOF'
Write !,"RES steps ",$Get(^OcuDocket.Config("steps"))
EOF
)
  old_steps=${old_steps#RES steps }
  rules_lines <<'EOF' >/dev/null
Set ^OcuDocket.Config("steps")="0 back-test soft-goods"
EOF
  if [ "$(features)" = "['status', 'zz-probe']" ]; then
    pass "steps: with the steps changed and the features not yet recorded again, the status features stay as last recorded"
  else
    fail "steps: before RecordFeatures the features are $(features), not as last recorded"
  fi
  rules_lines <<'EOF' >/dev/null
Do ##class(OcuDocket.Rules.Bridge).RecordFeatures()
EOF
  if [ "$(features)" = "['soft-goods', 'status', 'zz-later', 'zz-probe', 'zz-soft', 'zz-soft-two']" ]; then
    pass "steps: with 0 back-test soft-goods recorded, zz-later, zz-soft and zz-soft-two load, and soft-goods is a feature once, in sorted order"
  else
    fail "steps: with the steps recorded the features are $(features)"
  fi
  printf 'Set ^OcuDocket.Config("steps")="%s"\nDo ##class(OcuDocket.Rules.Bridge).RecordFeatures()\n' "$old_steps" | rules_lines >/dev/null
  if [ "$(features)" = "['status', 'zz-probe']" ]; then pass "steps: with the record put back the features are as before"; else fail "steps: after the record was put back the features are $(features)"; fi

  # The copies survive a restore and a re-create of the container.
  bash "$stack" restore --name "$sname" >/dev/null 2>&1
  restore_rc=$?
  if [ "$restore_rc" -eq 0 ] && wait_status "$surl" "$user" "$pw" 60; then
    files_there "restore"
    if [ "$(features)" = "['status', 'zz-probe']" ]; then pass "restore: the features are the same"; else fail "restore: the features are $(features)"; fi
    if tool_ok; then pass "restore: the tool still runs, in a fresh process"; else fail "restore: the probe tool answered: $(tool_line)"; fi
  else
    fail "restore: ci/stack.sh restore ended with $restore_rc, or the status call does not answer"
  fi
  id_before=$(cd "$sdir" && docker compose ps -q iris </dev/null 2>/dev/null)
  (cd "$sdir" && docker compose up -d --force-recreate </dev/null >/dev/null 2>&1)
  id_after=$(cd "$sdir" && docker compose ps -q iris </dev/null 2>/dev/null)
  if [ -n "$id_before" ] && [ "$id_before" != "$id_after" ]; then pass "re-create: the container is a new one"; else fail "re-create: the container was not re-created (before '$id_before', after '$id_after')"; fi
  if wait_healthy "$sdir" 180 && wait_status "$surl" "$user" "$pw" 60; then
    files_there "re-create"
    if [ "$(features)" = "['status', 'zz-probe']" ]; then pass "re-create: the features are the same"; else fail "re-create: the features are $(features)"; fi
    if tool_ok; then pass "re-create: the tool still runs, in a fresh process"; else fail "re-create: the probe tool answered: $(tool_line)"; fi
  else
    fail "re-create: the container is not healthy 180 s after docker compose up -d --force-recreate"
  fi

  # A probe removed from the tree is gone from the instance after a reload: the file, and a folder with its files.
  rm -f "$py/ocudocket/warnings/zz_probe.py"
  rm -rf "$py/ocudocket/engine/zz_folder"
  # The same reload switches back-test on through the copy's release/steps (the repository's file is never edited).
  printf '0\nback-test\n' > "$rtree/release/steps"
  in_tree "$sdir" test -e "$durable/python/ocudocket/engine/zz_folder/inner.py" || fail "stale: the folder to be removed was not in the instance before the reload"
  t0=$SECONDS
  reload_out=$(bash "$stack" reload --name "$sname" --from "$rtree" 2>&1)
  reload_rc=$?
  reload_seconds=$((SECONDS - t0))
  if [ "$reload_rc" -eq 0 ] && wait_status "$surl" "$user" "$pw" 60; then
    if ! in_tree "$sdir" test -e "$durable/python/ocudocket/warnings/zz_probe.py" && ! in_tree "$sdir" test -e "$durable/python/ocudocket/engine/zz_folder" \
      && in_tree "$sdir" test -e "$durable/python/ocudocket_tools/zz_probe.py"; then
      pass "stale: after the reload the removed file and folder are gone and the files that remain are still there ($reload_seconds s)"
    else
      fail "stale: after the reload the removed file or folder is still in the instance, or a file that remains is gone"
    fi
    steps_line=$(rules_lines <<'EOF'
Write !,"RES steps ",$Get(^OcuDocket.Config("steps"))
EOF
)
    if [ "$steps_line" = "RES steps 0 back-test" ]; then pass "release/steps: the reload recorded the steps 0 back-test from the copied release/steps"; else fail "release/steps: after the reload the recorded steps are '$steps_line'"; fi
    if [ "$(features)" = "['status', 'zz-later']" ]; then pass "stale: the removed probe is no longer a feature, and zz-later, switched on by release/steps, is"; else fail "stale: the features are $(features)"; fi
  else
    fail "stale: the reload ended with $reload_rc: $(printf '%s\n' "$reload_out" | tail -n 6)"
  fi

  # A module without detect stops the reload, and the message names it.
  cat > "$py/ocudocket/warnings/zz_broken.py" <<'EOF'
STEP = "0"
KIND = "zz-broken"
EOF
  broken_out=$(bash "$stack" reload --name "$sname" --from "$rtree" 2>&1)
  broken_rc=$?
  if [ "$broken_rc" -eq 1 ] && printf '%s\n' "$broken_out" | grep -qF 'ocudocket.warnings.zz_broken'; then
    pass "broken: a module without detect makes the reload fail with exit 1, and the message names ocudocket.warnings.zz_broken"
  else
    fail "broken: the reload ended with $broken_rc: $(printf '%s\n' "$broken_out" | tail -n 6)"
  fi
  kept=""
  for path in python/ocudocket/plugins.py python/ocudocket_io/csv_files.py python/ocudocket_tools/zz_probe.py ocudocket/data/supplied/manifest.json ocudocket/fetched/supplied/load/bom.csv ocudocket/release/steps; do
    in_tree "$sdir" test -e "$durable/$path" || kept="$kept $path"
  done
  if [ -z "$kept" ]; then pass "broken: the failed reload kept the copies of the install before it"; else fail "broken: the failed reload removed the copies:$kept"; fi
  rm -f "$py/ocudocket/warnings/zz_broken.py"
  recover_out=$(bash "$stack" reload --name "$sname" --from "$rtree" 2>&1)
  recover_rc=$?
  if [ "$recover_rc" -eq 0 ] && wait_status "$surl" "$user" "$pw" 60 && ! in_tree "$sdir" test -e "$durable/python/ocudocket/warnings/zz_broken.py" && [ "$(features)" = "['status', 'zz-later']" ]; then
    pass "broken: the next reload, without the module, succeeds and removes the copied file"
  else
    fail "broken: the reload without the module ended with $recover_rc: $(printf '%s\n' "$recover_out" | tail -n 6)"
  fi

  rules_seconds=$((SECONDS - rules_t0))
  bash "$stack" down --name "$sname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$sname" 'index($1, n)' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "down: the rules stack is removed"; else fail "down: the rules stack is still there ($left projects)"; fi
  echo "rules_seconds=$rules_seconds"
  echo "reload_seconds=$reload_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo "### Rules tier"
      echo ""
      echo "- rules_seconds=$rules_seconds"
      echo "- reload_seconds=$reload_seconds"
    } >> "$GITHUB_STEP_SUMMARY"
  fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
