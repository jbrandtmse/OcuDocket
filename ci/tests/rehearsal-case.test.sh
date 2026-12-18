#!/usr/bin/env bash
# Tier 1, hermetic (Story 30.15 QA, DW-810 and DW-811): the rehearsal case, ci/install-tier/rehearsal.sh, run through ci/install-tier.sh
# against stubs: a `docker` and a `uname` on the PATH, a stub ci/stack.sh, a fixture release tree with its own README blocks, and a stub
# HTTP server on 127.0.0.1 for the product's API and index. The scripts under test are copies of the real ones in a temporary ci/ folder
# (so the copy's web/node_modules/.bin/playwright is the stub's, never the checkout's). No Docker, no instance, no network beyond the
# loopback. Pins:
#   - docker, all well (x64): rc 0, every row PASS, the record holds the mode, the steps and where they came from, the images with their
#     pull seconds, download bytes and disk bytes, install_seconds, the decision list with got and want, the DW-781 fields, the reset
#     seconds and result pass; OCD_REHEARSAL_STEPS goes into the tree's own release/steps; the job summary is written; the list's
#     seconds are from the command start, and a list complete before the install command returns counts only once it has; both
#     target rows (300 s and 60 s) PASS; the weather pin is recorded; a fresh image is not present before its pull; the README's
#     api-next-expiring block and its api-decision block (which must answer the decision whose uid the block names) run with 52773
#     replaced by the pinned port; the route spec gets the tree's stack name, folder and
#     reset folder and OCD_SCREEN_KINDS=all;
#   - the case's verdict counts the FAIL rows of ci/rehearsal.py: a task check marked changed, and a list with no expected files, are
#     each rc 1 with result fail; a route spec that skipped is a FAIL row;
#   - the install-output mask: a generated key of the tree's .env is in no printed line, no record and no summary, on the good
#     path, on a failed install (also its compose logs tail) and on a failed guide route (the account's password is replaced);
#   - a failed install: rc 1, the install row FAIL, no wait for the list (the case ends in seconds), the record says result fail and
#     counts the failures;
#   - the arm64 skip: on an aarch64 host an image with no linux/arm64 build ends the case with `skipped: no linux/arm64 build of <image>`,
#     rc 0 and result skipped, with nothing installed (no .env); the same skip after a failed check is rc 1 with result fail; on an x64
#     host an image with no linux/amd64 build is a FAIL, not a skip; an aarch64 host whose images have an arm64 build installs;
#   - a failed pull is a FAIL row and the case goes on; an OCD_REHEARSAL_STEPS given for a tree that is not an unpacked release tree is a
#     FAIL row and writes nothing;
#   - ipm: the bare stack (stub ci/stack.sh), the README's two objectscript blocks, IsReady polled, the index, the list, Jordan's rows,
#     DW-781 and the stack's removal all PASS with rc 0; an install with no `Activate SUCCESS` is a FAIL and the readiness wait is tried
#     once, not waited out;
#   - DW-811: the six bare-stack helpers (bare_cp, ipm_up, ipm_down, run_os_block, outcome_line, ipm_blocks) are defined once, in lib.sh,
#     and not in ipm.sh, whose cases call them; the ipm rehearsal above runs five of them through lib.sh, and bare_cp is run here against
#     the stub docker (the compose file, the project, the copy source and the target).
# Needs bash, python3 and curl. Takes about half a minute.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-rehearsal-case.XXXXXX") || exit 1
server_pid=""
cleanup() {
  if [ -n "$server_pid" ]; then
    kill "$server_pid" 2>/dev/null
    wait "$server_pid" 2>/dev/null
  fi
  rm -rf "$tmp"
}
trap cleanup EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
secret=pw-Secret-Sentinel-5Zk2Q8
guide_secret=pw-Account-Sentinel-9Tn4W1

# ---- the copy of the scripts under test, with a stub ci/stack.sh
work=$tmp/work
mkdir -p "$work/ci/install-tier" "$work/demo" "$work/web/node_modules/.bin" "$tmp/bin" "$tmp/scratch"
cp "$root/ci/install-tier.sh" "$work/ci/"
cp "$root/ci/rehearsal.py" "$work/ci/"
cp "$root/ci/install-tier/lib.sh" "$root/ci/install-tier/license.sh" "$root/ci/install-tier/rehearsal.sh" "$work/ci/install-tier/"
cp "$root/demo/expected-count.py" "$work/demo/"

# stub ci/stack.sh: up --bare prints the stack's fields and makes its folder; session answers by what is typed into it; down moves the
# folder away; ls lists nothing.
cat > "$work/ci/stack.sh" <<'EOS'
#!/usr/bin/env bash
sub=$1
shift
case $sub in
  up)
    name=""
    while [ $# -gt 0 ]; do
      case $1 in --name) name=$2; shift 2 ;; *) shift ;; esac
    done
    dir=$STUB_STACKS/$name
    mkdir -p "$dir"
    : > "$dir/.bare"
    echo "project=stub-$name"
    echo "dir=$dir"
    echo "port=$STUB_PORT"
    echo "url=http://127.0.0.1:$STUB_PORT/ocudocket/api"
    ;;
  session)
    input=$(cat)
    case $input in
      *MANAGER*) if [ "${STUB_MANAGER_OK:-1}" = 1 ]; then echo "[ipm] Activate SUCCESS"; else echo "manager did not load"; fi ;;
      *PACKAGE*) if [ "${STUB_PACKAGE_OK:-1}" = 1 ]; then echo "[ocudocket] Activate SUCCESS"; else echo "[ocudocket] Activate FAILURE"; fi ;;
      *AfterInstallOutcome*) echo "RES outcome passed|${STUB_READY:-1}" ;;
      *minus219*) echo "RES minus219 3"; echo "RES running 1" ;;
      *Ens_Util.Log*) echo "RES item 2026-12-16 10:00:01|ConfigItem 'x' started in job 1" ;;
    esac
    ;;
  down)
    name=""
    while [ $# -gt 0 ]; do
      case $1 in --name) name=$2; shift 2 ;; *) shift ;; esac
    done
    if [ -n "$name" ] && [ -d "$STUB_STACKS/$name" ]; then mv "$STUB_STACKS/$name" "$STUB_STACKS/$name.gone"; fi
    ;;
  ls) ;;
esac
exit 0
EOS

# stub web/node_modules/.bin/playwright: prints what a passing (or failing) route spec prints; STUB_GUIDE_RC=1 echoes the account's password.
cat > "$work/web/node_modules/.bin/playwright" <<'EOS'
#!/usr/bin/env bash
printf 'dir=%s\nstack=%s\nreset=%s\nkinds=%s\n' "$OCD_SCREEN_STACK_DIR" "$OCD_SCREEN_STACK" "$OCD_SCREEN_RESET_DIR" "${OCD_SCREEN_KINDS:-}" > "$STUB_GUIDE_ENV"
echo "Running 2 tests using 1 worker"
if [ "${STUB_GUIDE_RC:-0}" = 1 ]; then
  echo "  1) browser/guide-route-clean.spec.ts failed: signed in as $OCD_SCREEN_USER with $OCD_SCREEN_PASSWORD"
  exit 1
fi
if [ "${STUB_GUIDE_SKIP:-0}" = 1 ]; then
  echo "  2 skipped (guide-route-clean.spec.ts)"
  exit 0
fi
echo "  2 passed (guide-route-clean.spec.ts)"
exit 0
EOS
chmod +x "$work/ci/stack.sh" "$work/web/node_modules/.bin/playwright"

# stub docker and uname on the PATH
cat > "$tmp/bin/docker" <<'EOS'
#!/usr/bin/env bash
case $1 in
  buildx)
    ref=${!#}
    case $ref in
      *@sha256:amd64x | *@sha256:arm64x)
        echo '{"config":{"size":100},"layers":[{"size":1000},{"size":2000}]}'
        ;;
      *)
        printf '{"manifests":['
        sep=""
        if [ -z "${STUB_NO_AMD64:-}" ] || [[ $ref != *"$STUB_NO_AMD64"* ]]; then printf '%s{"digest":"sha256:amd64x","platform":{"os":"linux","architecture":"amd64"}}' "$sep"; sep=","; fi
        if [ -z "${STUB_NO_ARM64:-}" ] || [[ $ref != *"$STUB_NO_ARM64"* ]]; then printf '%s{"digest":"sha256:arm64x","platform":{"os":"linux","architecture":"arm64"}}' "$sep"; fi
        printf ']}\n'
        ;;
    esac
    ;;
  pull)
    ref=${!#}
    if [ -n "${STUB_PULL_FAIL:-}" ] && [[ $ref == *"$STUB_PULL_FAIL"* ]]; then echo "pull access denied"; exit 1; fi
    echo "Pulled $ref"
    if [ -n "${STUB_PULLED:-}" ]; then mkdir -p "$STUB_PULLED"; : > "$STUB_PULLED/$(printf '%s' "$ref" | cksum | cut -d ' ' -f 1)"; fi
    ;;
  image)
    case $* in
      *'{{.Size}}'*) echo 4000 ;;
      *'{{.Os}}/{{.Architecture}}'*) echo "linux/${STUB_ARCH:-amd64}" ;;
      *) if [ -n "${STUB_PULLED:-}" ] && [ ! -e "$STUB_PULLED/$(printf '%s' "${!#}" | cksum | cut -d ' ' -f 1)" ]; then exit 1; fi ;;
    esac
    ;;
  compose)
    shift
    case $1 in
      logs) echo "iris-1  | starting"; echo "iris-1  | the password is $STUB_SECRET"; echo "iris-1  | key=$STUB_SECRET"; echo "iris-1  | PASSWORD was printed here" ;;
      exec) echo "STEP language-server answered after 1 s (try 1, budget 150 s)"; echo "first install begins 2026-12-16T08:08:46Z" ;;
      cp) printf 'COMPOSE_FILE=%s PROJECT=%s ARGS=%s\n' "${COMPOSE_FILE:-}" "${COMPOSE_PROJECT_NAME:-}" "$*" >> "$STUB_COPIES" ;;
    esac
    ;;
esac
exit 0
EOS
cat > "$tmp/bin/uname" <<'EOS'
#!/usr/bin/env bash
if [ "${1:-}" = -m ]; then echo "${STUB_UNAME:-x86_64}"; exit 0; fi
exec /usr/bin/uname "$@"
EOS
chmod +x "$tmp/bin/docker" "$tmp/bin/uname"

# ---- the stub HTTP server
cat > "$tmp/server.py" <<'PY'
import base64
import http.server
import json
import sys

control, portfile = sys.argv[1], sys.argv[2]


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def send(self, code, body, kind="application/json"):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self):
        length = int(self.headers.get("Content-Length") or 0)
        body = json.loads(self.rfile.read(length) or b"{}")
        c = json.load(open(control))
        if self.path == "/ocudocket/api/login" and body.get("user") == c["user"] and body.get("password") == c["password"]:
            self.send(200, {"access_token": "T"})
        else:
            self.send(401, {"message": "refused"})

    def do_GET(self):
        c = json.load(open(control))
        path = self.path.split("?")[0]
        if path == "/ocudocket/":
            self.send(200, open(c["index"], "rb").read(), "text/html")
            return
        auth = self.headers.get("Authorization") or ""
        basic = "Basic " + base64.b64encode(("%s:%s" % (c["user"], c["password"])).encode()).decode()
        if auth != "Bearer T" and not (path == "/ocudocket/api/v1/status" and auth == basic):
            self.send(401, {"message": "no token"})
            return
        if path == "/ocudocket/api/v1/status":
            self.send(200, {"asOf": c.get("as_of", "2026-12-11"), "dataset": "supplied", "data": {"features": c["features"]}})
        elif path == "/ocudocket/api/v1/decisions":
            self.send(200, {"data": {"count": {"value": c["count"], "text": str(c["count"])}}})
        elif path in ("/ocudocket/api/v1/kpis/task-checks", "/ocudocket/api/v1/lots/next-expiring/task-check", "/ocudocket/api/v1/humidity/task-check"):
            def check(task):
                row = {"checked": "a value", "now": {"value": "UID-1" if task == 2 else "v", "text": "t"}, "expected": {"value": "v", "text": "t"}, "mark": c.get("mark", "matches")}
                return {"task": task, "compared": True, "rows": [row]}
            if path.endswith("kpis/task-checks"):
                self.send(200, {"data": [check(1), check(4)]})
            elif "lots" in path:
                self.send(200, {"data": check(2)})
            else:
                self.send(200, {"data": {"check": check(3)}})
        else:
            self.send(404, {})


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
open(portfile, "w").write(str(server.server_address[1]))
server.serve_forever()
PY

# ---- the fixture release tree
fixture=$tmp/fixture
mkdir -p "$fixture/superset" "$fixture/web/dist" "$fixture/release" "$fixture/expected/supplied/2026-12-11"
printf 'FROM example.invalid/product:1 AS base\nRUN true\n' > "$fixture/Dockerfile"
printf 'FROM example.invalid/superset:1@sha256:0000000000000000000000000000000000000000000000000000000000000000\n' > "$fixture/superset/Dockerfile"
printf '0\n' > "$fixture/release/steps"
printf '<html>the screen</html>\n' > "$fixture/web/dist/index.html"
for k in stop-a stop-b; do printf '{"figures":{"%s.deadline":"2026-12-12"}}\n' "$k" > "$fixture/expected/supplied/2026-12-11/$k.json"; done
printf '{"data":{"lot":{"uid":"UID-1","units":10,"expiry":"2028-01-14"},"sentence":"Lot of 10 units, expires Friday, January 14, 2028."}}\n' > "$fixture/lot.json"
printf '{"data":{"uid":"stop-a__all","kind":"stop-a"}}\n' > "$fixture/decision.json"
cat > "$fixture/install.sh" <<'EOS'
#!/usr/bin/env bash
printf 'OCUDOCKET_WEB_PORT=%s\nOCUDOCKET_SECRET_KEY=%s\n' "$STUB_PORT" "$STUB_SECRET" >> .env
echo "Waiting, 3 s"
echo "  Open:  http://localhost:$STUB_PORT/ocudocket/"
echo "  User:  sam"
echo "  Key:   $STUB_SECRET"
sleep "${STUB_INSTALL_SLEEP:-0}"
exit "${STUB_INSTALL_RC:-0}"
EOS
printf '#!/usr/bin/env bash\nexit 0\n' > "$fixture/reset.sh"
chmod +x "$fixture/install.sh" "$fixture/reset.sh"
{
  echo '# fixture'
  echo
  echo '<!-- ci-run: install -->'
  printf '\n```sh\n./install.sh\n```\n\n'
  echo '<!-- ci-run: reset -->'
  printf '\n```sh\n./reset.sh\n```\n\n'
  echo '<!-- ci-run: api-next-expiring -->'
  printf '\n```sh\n[ 52773 = "$STUB_PORT" ] && cat lot.json\n```\n\n'
  echo '<!-- ci-run: api-decision -->'
  printf '\n```sh\n[ 52773 = "$STUB_PORT" ] && echo http://localhost:52773/ocudocket/api/v1/decisions/stop-a__all > /dev/null && cat decision.json\n```\n\n'
  echo '<!-- ci-run: ipm-manager -->'
  printf '\n```objectscript\nWrite "MANAGER"\n```\n\n'
  echo '<!-- ci-run: ipm-package -->'
  printf '\n```objectscript\nWrite "PACKAGE"\n```\n'
} > "$fixture/README.md"

python3 -I "$tmp/server.py" "$tmp/control.json" "$tmp/port" &
server_pid=$!
for _ in $(seq 1 100); do
  [ -s "$tmp/port" ] && break
  sleep 0.1
done
port=$(cat "$tmp/port" 2>/dev/null)
if [ -z "$port" ]; then
  fail "the stub server did not start"
  exit 1
fi
# control <password> [mark] [as-of]: the account the stub accepts, the mark of every task check row and the status call's asOf.
control() {
  printf '{"user":"sam","password":"%s","features":["status","stop-a","stop-b","kpis","lots/next-expiring","humidity"],"count":2,"index":"%s","mark":"%s","as_of":"%s"}\n' "$1" "$fixture/web/dist/index.html" "${2:-matches}" "${3:-2026-12-11}" > "$tmp/control.json"
}

n=0
# run_case <word> [VAR=value ...]: a fresh tree, one run of the case; sets tree, rc, out (standard output and error together), rec and sum.
run_case() {
  local word=$1
  shift
  n=$((n + 1))
  tree=$tmp/tree-$n
  cp -R "$fixture" "$tree"
  rec=$tmp/record-$n.json
  sum=$tmp/summary-$n.md
  : > "$sum"
  local pw=ocudocket mark=matches as_of=2026-12-11 a
  for a in "$@"; do
    case $a in
      STUB_ACCOUNT_PW=*) pw=${a#STUB_ACCOUNT_PW=}; printf 'OCUDOCKET_PASSWORD=%s\n' "$pw" > "$tree/.env" ;;
      STUB_MARK=*) mark=${a#STUB_MARK=} ;;
      STUB_AS_OF=*) as_of=${a#STUB_AS_OF=} ;;
    esac
  done
  control "$pw" "$mark" "$as_of"
  out=$(cd "$work" && env PATH="$tmp/bin:$PATH" TMPDIR="$tmp/scratch" STUB_PORT="$port" STUB_SECRET="$secret" STUB_STACKS="$tmp/stacks" STUB_COPIES="$tmp/copies.txt" STUB_GUIDE_ENV="$tmp/guide-env-$n.txt" STUB_PULLED="$tmp/pulled-$n" \
    OCD_REHEARSAL_RECORD="$rec" GITHUB_STEP_SUMMARY="$sum" "$@" bash ci/install-tier.sh --tree "$tree" --rehearsal "$word" 2>&1)
  rc=$?
  printf '%s\n' "$out" > "$tmp/out-$n.txt"
}
mkdir -p "$tmp/stacks"
# value <file> <key>: a key of a JSON record, as python prints it.
value() { python3 -I -c 'import json, sys; v = json.load(open(sys.argv[1])).get(sys.argv[2]); print(json.dumps(v) if isinstance(v, (list, dict)) else v)' "$1" "$2" 2>/dev/null; }
# leak_free: neither the generated key nor the account's password is in the output, the record, the summary or the guide's tail.
leak_free() { ! grep -q -F -e "$secret" -e "$guide_secret" "$tmp/out-$n.txt" "$rec" "$sum" 2>/dev/null; }

# ---- docker, all well on x64 (the install takes 2 s, and the stub's list is complete from the start)
run_case docker OCD_REHEARSAL_STEPS="0 1 2a 3" STUB_INSTALL_SLEEP=2
if [ "$rc" -eq 0 ] && ! printf '%s\n' "$out" | grep -q '^FAIL ' && printf '%s\n' "$out" | grep -q '^install-tier: all checks passed' \
  && [ "$(value "$rec" result)" = pass ] && [ "$(value "$rec" fails)" = 0 ] && [ "$(value "$rec" mode)" = docker ]; then
  pass "docker, all well: rc 0, no FAIL line, all checks passed, the record says result pass with 0 fails"
else
  fail "docker, all well: rc $rc, result '$(value "$rec" result)', FAIL lines: $(printf '%s\n' "$out" | grep '^FAIL ' | head -n 4 | tr '\n' '|')"
fi
if [ "$(value "$rec" steps)" = "0 1 2a 3" ] && [ "$(cat "$tree/release/steps")" = "0 1 2a 3" ] && value "$rec" steps_from | grep -q 'OCD_REHEARSAL_STEPS'; then
  pass "docker: OCD_REHEARSAL_STEPS is written into the tree's release/steps and the record says where the list came from"
else
  fail "docker steps: record '$(value "$rec" steps)' from '$(value "$rec" steps_from)', file '$(cat "$tree/release/steps")'"
fi
if [ "$(value "$rec" decision_list_got)" = 2 ] && [ "$(value "$rec" decision_list_want)" = 2 ] && [ "$(value "$rec" decision_list_complete)" = True ] \
  && [ "$(value "$rec" minus219_count)" = 3 ] && [ "$(value "$rec" language_server_running)" = 1 ] && value "$rec" language_step | grep -q '^STEP language-server answered' \
  && [ -n "$(value "$rec" install_seconds)" ] && [ -n "$(value "$rec" reset_seconds)" ] && [ "$(value "$rec" port)" = "$port" ]; then
  pass "docker: the record holds the list's got and want, the DW-781 fields, the language server's step line, the install and reset seconds and the port"
else
  fail "docker record: $(python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); d.pop("rows", None); d.pop("budget", None); print(json.dumps(d)[:700])' "$rec" 2>&1)"
fi
if python3 -I -c '
import json, sys
d = json.load(open(sys.argv[1]))
imgs = d["images"]
ok = len(imgs) == 2 and imgs[0]["image"] == "example.invalid/product:1" and imgs[1]["image"].startswith("example.invalid/superset:1@sha256:")
ok = ok and all(i["download_bytes"] == 3100 and i["disk_bytes"] == 4000 and i["pull_seconds"] is not None and i["platform"] == "linux/amd64" for i in imgs)
sys.exit(0 if ok else 1)' "$rec"; then
  pass "docker: the record holds both images of the tree's Dockerfiles with the pull seconds, the layers' bytes (3100) and the disk bytes (4000)"
else
  fail "docker images in the record: $(value "$rec" images)"
fi
if grep -q 'Open' "$sum" && grep -qi 'pass' "$sum" && [ "$(cat "$tmp/guide-env-$n.txt")" = "$(printf 'dir=%s\nstack=%s\nreset=%s\nkinds=all' "$tree" "${tree##*/}" "$tree")" ]; then
  pass "docker: the job summary is written, and the route spec is given the tree as OCD_SCREEN_STACK_DIR and OCD_SCREEN_RESET_DIR, its name as OCD_SCREEN_STACK, and OCD_SCREEN_KINDS=all"
else
  fail "docker: the summary or the route spec's environment: $(head -c 300 "$sum"), '$(cat "$tmp/guide-env-$n.txt" 2>/dev/null)'"
fi
if leak_free && ! grep -q 'Key: ' "$tmp/out-$n.txt" && grep -q '^PASS install: the account sam is printed' "$tmp/out-$n.txt"; then
  pass "docker: the install's output is printed without the line that holds the generated key (the mask), and the password is in no record or summary"
else
  fail "docker mask: the generated key reached an output, the record or the summary, or the install output is gone"
fi

if python3 -I -c 'import json, sys; r = json.load(open(sys.argv[1])); sys.exit(0 if r["decision_list_seconds"] >= r["install_seconds"] - 1 and r["install_seconds"] >= 2 else 1)' "$rec"; then
  pass "docker: a list that is complete before the install command returns counts only once it has returned (the seconds are at least the install's)"
else
  fail "docker, the list before the install returned: decision_list_seconds '$(value "$rec" decision_list_seconds)', install_seconds '$(value "$rec" install_seconds)'"
fi
if [ "$(value "$rec" decision_list_from)" = "the command started" ] && printf '%s\n' "$out" | grep -q '^PASS target: the decision list was complete .* within 300 s' \
  && printf '%s\n' "$out" | grep -q '^PASS target: reset to a usable screen took [0-9]* s, within 60 s' && [ "$(value "$rec" weather_source)" = https://weather-source.invalid ]; then
  pass "docker: the list's seconds are from the command start, both target rows PASS, and the record names the weather pin that tree_env wrote"
else
  fail "docker, targets and pin: from '$(value "$rec" decision_list_from)', weather '$(value "$rec" weather_source)', target rows: $(printf '%s\n' "$out" | grep 'target:' | tr '\n' '|')"
fi
if python3 -I -c 'import json, sys; imgs = json.load(open(sys.argv[1]))["images"]; sys.exit(0 if imgs and all(i.get("present_before") is False for i in imgs) else 1)' "$rec" \
  && ! printf '%s\n' "$out" | grep -q 'on the machine already'; then
  pass "docker: an image that was not on the machine before its pull is recorded as not present (its pull is a download)"
else
  fail "docker, present_before: $(value "$rec" images)"
fi
if printf '%s\n' "$out" | grep -q '^PASS jordan: README block api-next-expiring: lot UID-1 is the lot task check 2 gives'; then
  pass "docker: the README's api-next-expiring block runs with 52773 replaced by the pinned port"
else
  fail "docker, the README block that names 52773: $(printf '%s\n' "$out" | grep 'api-next-expiring' | head -n 2 | tr '\n' '|')"
fi

if printf '%s\n' "$out" | grep -q '^PASS jordan: README block api-decision: the answer is the decision stop-a__all the block names'; then
  pass "docker: the README's api-decision block runs with 52773 replaced by the pinned port and answers the decision it names"
else
  fail "docker, the README api-decision block: $(printf '%s\n' "$out" | grep 'api-decision' | head -n 2 | tr '\n' '|')"
fi

# ---- the verdict counts the FAIL rows of ci/rehearsal.py: task checks marked changed (jordan) and a list with no expected files
# (wait-list); a route spec that skipped is a FAIL row.
run_case docker STUB_MARK=changed
if [ "$rc" -eq 1 ] && [ "$(value "$rec" result)" = fail ] && [ "$(value "$rec" fails)" = 4 ] \
  && [ "$(printf '%s\n' "$out" | grep -c '^FAIL task [1-4] check: 1 of 1 rows marked changed')" = 4 ]; then
  pass "docker: four task checks marked changed are four FAIL rows of jordan, counted in the verdict (rc 1, result fail, 4 failures)"
else
  fail "docker, changed rows: rc $rc, result '$(value "$rec" result)', fails '$(value "$rec" fails)', FAIL lines: $(printf '%s\n' "$out" | grep '^FAIL ' | head -n 5 | tr '\n' '|')"
fi
run_case docker STUB_AS_OF=2026-12-14
if [ "$rc" -eq 1 ] && [ "$(value "$rec" result)" = fail ] && [ "$(value "$rec" fails)" = 1 ] && printf '%s\n' "$out" | grep -q '^FAIL decision list: no expected files for supplied 2026-12-14'; then
  pass "docker: a list with no expected files for the instance's date is one FAIL row of wait-list, counted in the verdict"
else
  fail "docker, no expected files: rc $rc, result '$(value "$rec" result)', fails '$(value "$rec" fails)', FAIL lines: $(printf '%s\n' "$out" | grep '^FAIL ' | head -n 3 | tr '\n' '|')"
fi
run_case docker STUB_GUIDE_SKIP=1
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL jordan: guide-route-clean.spec.ts did not run, was skipped or failed' && [ "$(value "$rec" fails)" = 1 ]; then
  pass "docker: a route spec that skipped its tests is a FAIL row, not a PASS"
else
  fail "docker, skipped route spec: rc $rc, fails '$(value "$rec" fails)', FAIL lines: $(printf '%s\n' "$out" | grep '^FAIL ' | head -n 3 | tr '\n' '|')"
fi

# ---- the guide route fails: its tail is printed without the account's password
run_case docker STUB_GUIDE_RC=1 STUB_ACCOUNT_PW="$guide_secret"
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL jordan: guide-route-clean.spec.ts did not run, was skipped or failed' && leak_free \
  && printf '%s\n' "$out" | grep -q '(password)\|signed in as'; then
  pass "docker: a failed route spec is one FAIL row and rc 1, and its tail does not hold the account's password"
else
  fail "docker, failed guide: rc $rc, leak_free $(leak_free && echo yes || echo no), FAIL lines: $(printf '%s\n' "$out" | grep '^FAIL ' | head -n 3 | tr '\n' '|')"
fi
if [ "$(value "$rec" result)" = fail ] && [ "$(value "$rec" fails)" = 1 ]; then
  pass "docker, failed guide: the record says result fail and counts 1 failure"
else
  fail "docker, failed guide record: result '$(value "$rec" result)', fails '$(value "$rec" fails)'"
fi

# ---- the install fails: the FAIL count and exit, the mask, no wait for the list
t0=$SECONDS
run_case docker STUB_INSTALL_RC=1
took=$((SECONDS - t0))
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL install: the README command failed' && printf '%s\n' "$out" | grep -q '^install-tier: [0-9]* check(s) failed' \
  && [ "$(value "$rec" result)" = fail ] && [ "$(value "$rec" fails)" -ge 1 ] 2>/dev/null; then
  pass "docker, a failed install: rc 1, the install row FAIL, the failure count printed, the record says result fail"
else
  fail "docker, failed install: rc $rc, result '$(value "$rec" result)', fails '$(value "$rec" fails)', out: $(printf '%s\n' "$out" | tail -n 4 | tr '\n' '|')"
fi
if [ "$took" -lt 60 ]; then pass "docker, a failed install: the wait for the list is cut short (took $took s, not 900)"; else fail "docker, a failed install took $took s"; fi
if leak_free && printf '%s\n' "$out" | grep -q 'iris-1  | starting' && ! printf '%s\n' "$out" | grep -q 'the password is'; then
  pass "docker, a failed install: the install output and the compose logs tail are printed without the generated key"
else
  fail "docker, failed install mask: the generated key reached the output, or the logs tail is missing"
fi

# ---- the arm64 skip
run_case docker STUB_UNAME=aarch64 STUB_ARCH=arm64 STUB_NO_ARM64=superset
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^skipped: no linux/arm64 build of example.invalid/superset:1@sha256:' && [ "$(value "$rec" result)" = skipped ] \
  && value "$rec" skipped | grep -q '^no linux/arm64 build of example.invalid/superset' && [ ! -e "$tree/.env" ] && ! printf '%s\n' "$out" | grep -q '^FAIL '; then
  pass "arm64: an image with no linux/arm64 build ends the case with 'skipped: no linux/arm64 build of <image>', rc 0, result skipped, nothing installed"
else
  fail "arm64 skip: rc $rc, result '$(value "$rec" result)', out: $(printf '%s\n' "$out" | tail -n 3 | tr '\n' '|')"
fi
run_case docker STUB_UNAME=aarch64 STUB_ARCH=arm64 STUB_NO_ARM64=superset STUB_PULL_FAIL=example.invalid/product
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL pull: example.invalid/product:1 could not be pulled' && printf '%s\n' "$out" | grep -q '^skipped: no linux/arm64 build' \
  && [ "$(value "$rec" result)" = fail ] && [ "$(value "$rec" fails)" = 1 ]; then
  pass "arm64: a skip after a failed check is rc 1 with result fail (the failed pull is the one failure)"
else
  fail "arm64 skip after a FAIL: rc $rc, result '$(value "$rec" result)', fails '$(value "$rec" fails)'"
fi
run_case docker STUB_NO_AMD64=superset
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL pull: example.invalid/superset:1@sha256:.* has no linux/amd64 build' && ! printf '%s\n' "$out" | grep -q '^skipped:'; then
  pass "x64: an image with no linux/amd64 build is a FAIL row, never a skip"
else
  fail "x64 without an amd64 build: rc $rc, out: $(printf '%s\n' "$out" | grep -E '^(FAIL|skipped)' | head -n 3 | tr '\n' '|')"
fi
run_case docker STUB_UNAME=aarch64 STUB_ARCH=arm64
if [ "$rc" -eq 0 ] && [ "$(value "$rec" result)" = pass ] && value "$rec" images | grep -q 'linux/arm64'; then
  pass "arm64: when both images have an arm64 build the case installs and records linux/arm64"
else
  fail "arm64 with both builds: rc $rc, result '$(value "$rec" result)', FAIL lines: $(printf '%s\n' "$out" | grep '^FAIL ' | head -n 3 | tr '\n' '|')"
fi

# ---- a failed pull goes on; OCD_REHEARSAL_STEPS needs an unpacked release tree
run_case docker STUB_PULL_FAIL=superset
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL pull: example.invalid/superset:1@sha256:.* could not be pulled' && printf '%s\n' "$out" | grep -q '^PASS install: the README command ran' \
  && [ "$(value "$rec" fails)" = 1 ]; then
  pass "a failed pull is one FAIL row, and the case goes on to the install"
else
  fail "a failed pull: rc $rc, fails '$(value "$rec" fails)', FAIL lines: $(printf '%s\n' "$out" | grep '^FAIL ' | head -n 3 | tr '\n' '|')"
fi
n=$((n + 1))
tree=$tmp/tree-$n
cp -R "$fixture" "$tree"
mv "$tree/release" "$tree/release.moved"
rec=$tmp/record-$n.json
out=$(cd "$work" && env OCD_REHEARSAL_STEPS="0 1" PATH="$tmp/bin:$PATH" TMPDIR="$tmp/scratch" STUB_PORT="$port" STUB_SECRET="$secret" STUB_STACKS="$tmp/stacks" STUB_COPIES="$tmp/copies.txt" STUB_GUIDE_ENV="$tmp/guide-env-$n.txt" \
  OCD_REHEARSAL_RECORD="$rec" GITHUB_STEP_SUMMARY="$tmp/summary-$n.md" bash ci/install-tier.sh --tree "$tree" --rehearsal docker 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL steps: OCD_REHEARSAL_STEPS is written only into an unpacked release tree' && [ ! -e "$tree/release/steps" ]; then
  pass "OCD_REHEARSAL_STEPS for a tree with no release folder is a FAIL row and writes no file"
else
  fail "steps for a tree that is not a release tree: rc $rc, release/steps exists $([ -e "$tree/release/steps" ] && echo yes || echo no)"
fi

# ---- ipm
run_case ipm
if [ "$rc" -eq 0 ] && ! printf '%s\n' "$out" | grep -q '^FAIL ' && [ "$(value "$rec" result)" = pass ] && [ "$(value "$rec" mode)" = ipm ] \
  && printf '%s\n' "$out" | grep -q '^PASS ipm: IsReady() printed 1' && printf '%s\n' "$out" | grep -q '^PASS ipm: the README.s blocks ran' \
  && printf '%s\n' "$out" | grep -q '^PASS rehearsal: the stack is removed' && printf '%s\n' "$out" | grep -q '^PASS rehearsal: bare stack stub-ipm-rehearsal is up'; then
  pass "ipm: the bare stack comes up, the README's two blocks run, IsReady is 1, the index and the list pass, and the stack is removed (ipm_up, ipm_blocks, run_os_block, outcome_line, ipm_down of lib.sh)"
else
  fail "ipm, all well: rc $rc, result '$(value "$rec" result)', out: $(printf '%s\n' "$out" | grep -E '^(FAIL|install-tier)' | head -n 4 | tr '\n' '|')"
fi
if [ "$(value "$rec" decision_list_complete)" = True ] && [ -n "$(value "$rec" ipm_install_seconds)" ] && [ -n "$(value "$rec" ipm_ready_seconds)" ] && [ "$(value "$rec" minus219_count)" = 3 ] \
  && [ "$(value "$rec" language_server_running)" = 1 ] && value "$rec" guide | grep -q '^not run' && value "$rec" features | grep -q 'stop-a' && [ -e "$tmp/stacks/ipm-rehearsal.gone" ] \
  && [ "$(value "$rec" decision_list_from)" = "IsReady() printed 1" ] && [ "$(value "$rec" ipm_ready_reached)" = True ]; then
  pass "ipm: the record holds the install and ready seconds (IsReady reached), the list with its seconds from IsReady's 1, the features, the DW-781 fields and the guide's not-run line, and the stack's folder is gone"
else
  fail "ipm record: $(python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); d.pop("rows", None); d.pop("budget", None); print(json.dumps(d)[:600])' "$rec" 2>&1)"
fi
t0=$SECONDS
run_case ipm STUB_PACKAGE_OK=0 STUB_READY=0
took=$((SECONDS - t0))
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL ipm: the install did not succeed' && printf '%s\n' "$out" | grep -q '^FAIL ipm: IsReady() was not 1 within 0 s' && [ "$took" -lt 60 ] \
  && [ "$(value "$rec" result)" = fail ] && [ "$(value "$rec" ipm_ready_reached)" = False ]; then
  pass "ipm: an install with no Activate SUCCESS is a FAIL, and the readiness wait is tried once, not waited out (took $took s)"
else
  fail "ipm, failed install: rc $rc, took $took s, FAIL lines: $(printf '%s\n' "$out" | grep '^FAIL ' | head -n 3 | tr '\n' '|')"
fi

# ---- DW-811: the six helpers moved from ipm.sh to lib.sh
missing=""
for helper in bare_cp ipm_up ipm_down run_os_block outcome_line ipm_blocks; do
  in_lib=$(grep -c "^$helper() {" "$root/ci/install-tier/lib.sh")
  in_ipm=$(grep -c "^ *$helper() {" "$root/ci/install-tier/ipm.sh")
  calls=$(grep -c "$helper" "$root/ci/install-tier/ipm.sh")
  if [ "$in_lib" -ne 1 ] || [ "$in_ipm" -ne 0 ] || [ "$calls" -lt 1 ]; then missing="$missing $helper($in_lib,$in_ipm,$calls)"; fi
done
if [ -z "$missing" ]; then
  pass "DW-811: bare_cp, ipm_up, ipm_down, run_os_block, outcome_line and ipm_blocks are each defined once in lib.sh, not in ipm.sh, and ipm.sh calls them"
else
  fail "DW-811: a helper is not defined once in lib.sh and called by ipm.sh (name(in lib, in ipm, calls)):$missing"
fi
first=$(awk '!/^#/ && NF { print; exit }' "$root/ci/install-tier/ipm.sh")
case $first in
  *'lib.sh'*) pass "DW-811: the first line of ipm.sh that is not a comment sources lib.sh, so its cases see the six helpers" ;;
  *) fail "DW-811: ipm.sh does not source lib.sh first: '$first'" ;;
esac
# bare_cp, run for real against the stub docker: the bare compose file, the stack's folder as the project, the host folder's files into the container's folder.
bare=$tmp/bare-stack
mkdir -p "$bare" "$tmp/fixture-ds"
: > "$tmp/fixture-ds/a.csv"
printf 'X=1\n' > "$bare/.env"
: > "$tmp/copies.txt"
(
  set -u
  export PATH="$tmp/bin:$PATH" STUB_COPIES="$tmp/copies.txt"
  down=0 nobash=1 scratch=$tmp/scratch copy="" custom="" tree=$fixture stack=/nonexistent
  . "$work/ci/install-tier/lib.sh" > /dev/null 2>&1
  trap - EXIT
  bare_cp "$bare" "$tmp/fixture-ds" /tmp/ocd-ds
)
if grep -q "COMPOSE_FILE=ci/bare-compose.yml PROJECT=bare-stack ARGS=cp $tmp/fixture-ds/. iris:/tmp/ocd-ds" "$tmp/copies.txt"; then
  pass "DW-811: bare_cp runs docker compose cp with the bare compose file, the folder's own project and the host folder's files into the container's folder"
else
  fail "DW-811: bare_cp did not call the stub docker as expected: '$(cat "$tmp/copies.txt")'"
fi

echo "FAILS=$fails"
[ "$fails" -eq 0 ]
