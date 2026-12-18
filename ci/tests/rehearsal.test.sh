#!/usr/bin/env bash
# Tier 1, hermetic: ci/rehearsal.py, the reader that the rehearsal case (ci/install-tier/rehearsal.sh) calls, run against a stub HTTP
# server on 127.0.0.1 and a fixture tree with a few expected/ files. No Docker, no instance. Pins:
#   - wait-list: a complete list (the count the status answer's features give through demo/expected-count.py) is recorded with its
#     seconds, got and want; a list that stays short ends FAIL with got and want at the limit; a list that turns complete late records
#     the seconds it took; the port is read from the tree's .env once it is pinned there; with --after a complete list counts only
#     once that file exists, and --from names where the seconds start (decision_list_from); a count read in an earlier poll is never
#     compared with a later poll's expected number;
#   - jordan: every row of every task check marked `matches` and `compared` true passes, and the four tasks 1 to 4 are seen; a row
#     marked `changed` or `differs`, a check with `compared` false and a missing task each fail; the README's lot (the JSON of the
#     api-next-expiring block) passes only when its uid is the one task check 2 gives and its sentence says "Lot of 10 units" and 2028;
#     the README's decision (the JSON of the api-decision block, with the uid the block names) passes only when the answer holds
#     `data.uid` equal to that uid: a not-found answer, another uid and an answer that is not JSON each fail;
#   - ready-line: an outcome line whose IsReady part is 1 passes, 0, an empty line and anything else fail;
#   - put, row and get build and read the JSON record; summary writes markdown to GITHUB_STEP_SUMMARY, or to standard output;
#   - image and budget put an image's pull figures and the install's instants (the log's stamps, STEP lines and item starts) in the record;
#   - manifest-digest and layer-bytes read an image index and a manifest; runner prints the runner's facts as JSON, its uname_m that of
#     uname -m; lscpu's Model name is read when lscpu indents it under Vendor ID (arm64 Linux);
#   - a sentinel password, set in the tree's .env and echoed by the stub in its refusal, is in no stdout, no stderr, no record and no
#     summary.
# Needs bash and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
py=$root/ci/rehearsal.py
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-rehearsal.XXXXXX") || exit 1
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

sentinel=pw-Sentinel-7Q3xK9
cat > "$tmp/server.py" <<'PY'
import http.server
import json
import sys
import time

control, portfile = sys.argv[1], sys.argv[2]
seen = {}


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def send(self, code, body):
        data = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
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
            self.send(401, {"code": "unauthorized", "message": "refused " + str(body.get("password"))})

    def do_GET(self):
        c = json.load(open(control))
        if self.headers.get("Authorization") != "Bearer T":
            self.send(401, {"message": "no token"})
            return
        path = self.path.split("?")[0]
        if path == "/ocudocket/api/v1/status":
            self.send(200, {"asOf": "2026-12-11", "dataset": "supplied", "data": {"features": c["features"]}})
        elif path == "/ocudocket/api/v1/decisions":
            d = c["decisions"]
            if d.get("fail"):
                self.send(503, {"message": "not now"})
                return
            key = json.dumps(d, sort_keys=True)
            seen.setdefault(key, time.time())
            value = d["value"]
            if "after" in d and time.time() - seen[key] < d["after"]:
                value = d["early"]
            self.send(200, {"data": {"count": {"value": value, "text": str(value)}}})
        elif path in ("/ocudocket/api/v1/kpis/task-checks", "/ocudocket/api/v1/lots/next-expiring/task-check", "/ocudocket/api/v1/humidity/task-check"):
            def check(task):
                spec = c["checks"].get(str(task))
                if spec is None:
                    return None
                row = {"checked": "a value", "now": {"value": c["lot"] if task == 2 else "v", "text": "t"}}
                if spec["compared"]:
                    row["expected"] = {"value": "v", "text": "t"}
                    row["mark"] = spec["mark"]
                return {"task": task, "compared": spec["compared"], "rows": [row]}
            if path.endswith("kpis/task-checks"):
                self.send(200, {"data": [x for x in (check(1), check(4)) if x]})
            elif path.endswith("task-check") and "lots" in path:
                self.send(200, {"data": check(2)})
            else:
                self.send(200, {"data": {"check": check(3)}})
        else:
            self.send(404, {})


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
open(portfile, "w").write(str(server.server_address[1]))
server.serve_forever()
PY

# setc <json>: the stub's scenario, read again by every request.
setc() { printf '%s\n' "$1" > "$tmp/control.json"; }
checks_ok='{"1":{"compared":true,"mark":"matches"},"2":{"compared":true,"mark":"matches"},"3":{"compared":true,"mark":"matches"},"4":{"compared":true,"mark":"matches"}}'
features='["status","stop-a","stop-b","stop-c","kpis","lots/next-expiring","humidity"]'
# scenario <decisions json> <checks json>
scenario() { setc "{\"user\":\"pat\",\"password\":\"$sentinel\",\"features\":$features,\"decisions\":$1,\"checks\":$2,\"lot\":\"UID-1\"}"; }
scenario '{"value":3}' "$checks_ok"

tree=$tmp/tree
mkdir -p "$tree/expected/supplied/2026-12-11"
for k in stop-a stop-b stop-c; do
  printf '{"figures":{"%s.deadline":"2026-12-12"}}\n' "$k" > "$tree/expected/supplied/2026-12-11/$k.json"
done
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
printf 'OCUDOCKET_USER=pat\nOCUDOCKET_PASSWORD=%s\nOCUDOCKET_WEB_PORT=%s\n' "$sentinel" "$port" > "$tree/.env"

# run <name> <args...>: sets out (stdout and stderr together) and rc, and keeps every output for the sentinel scan.
run() {
  out=$(python3 -I "$py" "$@" 2>&1)
  rc=$?
  printf '%s\n' "$out" >> "$tmp/all-output.txt"
}
# value <file> <key>: a key of a JSON record, as python prints it.
value() { python3 -I -c 'import json, sys; v = json.load(open(sys.argv[1])).get(sys.argv[2]); print(json.dumps(v) if isinstance(v, (list, dict)) else v)' "$1" "$2" 2>/dev/null; }

# ---- wait-list
rec=$tmp/w1.json
run wait-list --tree "$tree" --record "$rec" --interval 0.1 --limit 20
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^PASS ' && [ "$(value "$rec" decision_list_got)" = 3 ] && [ "$(value "$rec" decision_list_want)" = 3 ] && [ "$(value "$rec" decision_list_complete)" = True ] \
  && python3 -I -c 'import json, sys; s = json.load(open(sys.argv[1]))["decision_list_seconds"]; sys.exit(0 if 0 <= s < 5 else 1)' "$rec"; then
  pass "wait-list: a complete list is recorded with its seconds, got 3 and want 3"
else
  fail "wait-list, complete list: rc $rc, out '$out', record '$(cat "$rec" 2>/dev/null)'"
fi

scenario '{"value":2}' "$checks_ok"
rec=$tmp/w2.json
run wait-list --tree "$tree" --record "$rec" --interval 0.1 --limit 1.5
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL ' && printf '%s\n' "$out" | grep -q 'got 2' && printf '%s\n' "$out" | grep -q 'want 3' && [ "$(value "$rec" decision_list_complete)" = False ] \
  && [ "$(value "$rec" decision_list_got)" = 2 ] && [ "$(value "$rec" decision_list_want)" = 3 ]; then
  pass "wait-list: a list that stays short ends FAIL with got 2 and want 3 at the limit"
else
  fail "wait-list, short list: rc $rc, out '$out', record '$(cat "$rec" 2>/dev/null)'"
fi

scenario '{"early":2,"value":3,"after":1.2}' "$checks_ok"
rec=$tmp/w3.json
run wait-list --tree "$tree" --record "$rec" --interval 0.1 --limit 20
if [ "$rc" -eq 0 ] && python3 -I -c 'import json, sys; s = json.load(open(sys.argv[1]))["decision_list_seconds"]; sys.exit(0 if 1.2 <= s < 6 else 1)' "$rec" && [ "$(value "$rec" decision_list_complete)" = True ]; then
  pass "wait-list: a list that turns complete late records the seconds it took (at least 1.2)"
else
  fail "wait-list, late list: rc $rc, out '$out', record '$(cat "$rec" 2>/dev/null)'"
fi

# The port is read from .env once it is pinned there.
scenario '{"value":3}' "$checks_ok"
late=$tmp/late
mkdir -p "$late"
cp -R "$tree/expected" "$late/expected"
(
  sleep 1
  printf 'OCUDOCKET_USER=pat\nOCUDOCKET_PASSWORD=%s\nOCUDOCKET_WEB_PORT=%s\n' "$sentinel" "$port" > "$late/.env"
) &
writer=$!
rec=$tmp/w4.json
run wait-list --tree "$late" --record "$rec" --interval 0.1 --limit 20
wait "$writer" 2>/dev/null
if [ "$rc" -eq 0 ] && python3 -I -c 'import json, sys; s = json.load(open(sys.argv[1]))["decision_list_seconds"]; sys.exit(0 if 0 <= s < 8 else 1)' "$rec"; then
  pass "wait-list: with no port in .env yet it waits, and reads the port once it is pinned"
else
  fail "wait-list, port pinned late: rc $rc, out '$out', record '$(cat "$rec" 2>/dev/null)'"
fi

# --after: a list that is complete at once counts only once the file exists (the case makes it when the install has returned);
# --from names where the seconds start, in the line and in the record.
scenario '{"value":3}' "$checks_ok"
(
  sleep 1
  : > "$tmp/returned"
) &
writer=$!
rec=$tmp/w8.json
run wait-list --tree "$tree" --record "$rec" --interval 0.1 --limit 20 --after "$tmp/returned"
wait "$writer" 2>/dev/null
if [ "$rc" -eq 0 ] && python3 -I -c 'import json, sys; s = json.load(open(sys.argv[1]))["decision_list_seconds"]; sys.exit(0 if 0.5 <= s < 8 else 1)' "$rec" \
  && [ "$(value "$rec" decision_list_from)" = "the command started" ] && printf '%s\n' "$out" | grep -q '^PASS .* after the command started'; then
  pass "wait-list --after: a list complete at once counts only once the file exists, and the seconds are from the command start"
else
  fail "wait-list --after: rc $rc, out '$out', record '$(cat "$rec" 2>/dev/null)'"
fi
rec=$tmp/w9.json
run wait-list --tree "$tree" --record "$rec" --interval 0.1 --limit 0.5 --after "$tmp/never" --from "IsReady() printed 1"
if [ "$rc" -eq 1 ] && [ "$(value "$rec" decision_list_complete)" = False ] && [ "$(value "$rec" decision_list_from)" = "IsReady() printed 1" ] \
  && printf '%s\n' "$out" | grep -q '^FAIL decision list: not complete .* after IsReady() printed 1 (got 3, want 3)'; then
  pass "wait-list --after: with no such file the list never counts as complete, and --from is the line's and the record's start"
else
  fail "wait-list --after, no file: rc $rc, out '$out', record '$(cat "$rec" 2>/dev/null)'"
fi

# A count read in an earlier poll is not compared with a later poll's expected number: the list answers 3 while 2 kinds are listed,
# then the list fails while 3 kinds are listed. A stale 3 against the new 3 would be a false complete.
setc "{\"user\":\"pat\",\"password\":\"$sentinel\",\"features\":[\"stop-a\",\"stop-b\"],\"decisions\":{\"value\":3},\"checks\":$checks_ok,\"lot\":\"UID-1\"}"
(
  sleep 1
  setc "{\"user\":\"pat\",\"password\":\"$sentinel\",\"features\":$features,\"decisions\":{\"fail\":true},\"checks\":$checks_ok,\"lot\":\"UID-1\"}"
) &
writer=$!
rec=$tmp/w10.json
run wait-list --tree "$tree" --record "$rec" --interval 0.1 --limit 2.5
wait "$writer" 2>/dev/null
if [ "$rc" -eq 1 ] && [ "$(value "$rec" decision_list_complete)" = False ] && [ "$(value "$rec" decision_list_want)" = 3 ]; then
  pass "wait-list: a count from an earlier poll is not taken as complete when the list later fails to answer"
else
  fail "wait-list, stale count: rc $rc, out '$out', record '$(cat "$rec" 2>/dev/null)'"
fi
scenario '{"value":3}' "$checks_ok"

# A tree with no expected/ folder for the dataset and date stops at once with its own line.
bare=$tmp/bare
mkdir -p "$bare"
cp "$tree/.env" "$bare/.env"
run wait-list --tree "$bare" --record "$tmp/w5.json" --interval 0.1 --limit 20
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*no expected files for supplied 2026-12-11'; then
  pass "wait-list: a tree with no expected files for the dataset and date fails at once, naming them"
else
  fail "wait-list, no expected files: rc $rc, out '$out'"
fi

# A tree whose expected files give no open decision has nothing to be complete against: 0 equal to 0 is not a complete list.
zero=$tmp/zero
mkdir -p "$zero/expected/supplied/2026-12-11"
cp "$tree/.env" "$zero/.env"
scenario '{"value":0}' "$checks_ok"
run wait-list --tree "$zero" --record "$tmp/w7.json" --interval 0.1 --limit 1
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*got 0.*want 0'; then
  pass "wait-list: an empty list against 0 expected decisions is not complete"
else
  fail "wait-list, zero expected: rc $rc, out '$out'"
fi
scenario '{"value":3}' "$checks_ok"

# A wrong password: the list is never read, the run ends FAIL, and the refusal's text (it echoes the password) is not printed.
printf 'OCUDOCKET_USER=pat\nOCUDOCKET_PASSWORD=%s\nOCUDOCKET_WEB_PORT=%s\n' "wrong-$sentinel" "$port" > "$bare/.env"
cp -R "$tree/expected" "$bare/"
run wait-list --tree "$bare" --record "$tmp/w6.json" --interval 0.1 --limit 1
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^FAIL '; then
  pass "wait-list: a refused sign-in ends FAIL at the limit"
else
  fail "wait-list, refused sign-in: rc $rc, out '$out'"
fi

# ---- jordan
scenario '{"value":3}' "$checks_ok"
rec=$tmp/j1.json
run jordan --tree "$tree" --record "$rec"
if [ "$rc" -eq 0 ] && ! printf '%s\n' "$out" | grep -q '^FAIL ' && printf '%s\n' "$out" | grep -q '^PASS .*sign-in' && printf '%s\n' "$out" | grep -q '^PASS .*tasks 1, 2, 3, 4' \
  && [ "$(value "$rec" features)" = '["status", "stop-a", "stop-b", "stop-c", "kpis", "lots/next-expiring", "humidity"]' ]; then
  pass "jordan: every row matches, compared is true, tasks 1 to 4 are seen, and the features are recorded"
else
  fail "jordan, all matches: rc $rc, out '$out', features '$(value "$rec" features)'"
fi

scenario '{"value":3}' '{"1":{"compared":true,"mark":"matches"},"2":{"compared":true,"mark":"matches"},"3":{"compared":true,"mark":"changed"},"4":{"compared":true,"mark":"matches"}}'
run jordan --tree "$tree" --record "$tmp/j2.json"
if [ "$rc" -ge 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*task 3.*changed'; then
  pass "jordan: a row marked changed is FAIL, because the install is fresh"
else
  fail "jordan, a changed row: rc $rc, out '$out'"
fi

scenario '{"value":3}' '{"1":{"compared":true,"mark":"matches"},"2":{"compared":true,"mark":"differs"},"3":{"compared":true,"mark":"matches"},"4":{"compared":true,"mark":"matches"}}'
run jordan --tree "$tree" --record "$tmp/j3.json"
if [ "$rc" -ge 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*task 2.*differs'; then
  pass "jordan: a row marked differs is FAIL"
else
  fail "jordan, a differs row: rc $rc, out '$out'"
fi

scenario '{"value":3}' '{"1":{"compared":true,"mark":"matches"},"2":{"compared":true,"mark":"matches"},"3":{"compared":true,"mark":"matches"},"4":{"compared":false,"mark":"matches"}}'
run jordan --tree "$tree" --record "$tmp/j4.json"
if [ "$rc" -ge 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*task 4.*not compared'; then
  pass "jordan: a check with compared false is FAIL"
else
  fail "jordan, compared false: rc $rc, out '$out'"
fi

scenario '{"value":3}' '{"1":{"compared":true,"mark":"matches"},"2":{"compared":true,"mark":"matches"},"4":{"compared":true,"mark":"matches"}}'
run jordan --tree "$tree" --record "$tmp/j5.json"
if [ "$rc" -ge 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*tasks 1, 2, 4'; then
  pass "jordan: a missing task check (task 3) is FAIL, naming the tasks seen"
else
  fail "jordan, a missing task: rc $rc, out '$out'"
fi

# The README's lot.
scenario '{"value":3}' "$checks_ok"
printf '{"data":{"lot":{"uid":"UID-1","units":10,"expiry":"2028-01-14"},"sentence":"Lot of 10 units, expires Friday, January 14, 2028. As-of date used: Friday, December 11, 2026. Minimum days used: 21."}}\n' > "$tmp/lot-same.json"
printf '{"data":{"lot":{"uid":"UID-9","units":10,"expiry":"2028-01-14"},"sentence":"Lot of 10 units, expires Friday, January 14, 2028."}}\n' > "$tmp/lot-other.json"
printf '{"data":{"lot":{"uid":"UID-1","units":10,"expiry":"2027-01-14"},"sentence":"Lot of 10 units, expires Thursday, January 14, 2027."}}\n' > "$tmp/lot-year.json"
printf '{"data":{"lot":{"uid":"UID-1","units":12,"expiry":"2028-01-14"},"sentence":"Lot of 12 units, expires Friday, January 14, 2028."}}\n' > "$tmp/lot-units.json"
printf 'not json\n' > "$tmp/lot-bad.json"
run jordan --tree "$tree" --record "$tmp/j6.json" --lot-json "$tmp/lot-same.json"
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^PASS .*api-next-expiring.*UID-1'; then
  pass "jordan: the README block's lot is the lot task check 2 gives, and its sentence says Lot of 10 units and 2028"
else
  fail "jordan, the same lot: rc $rc, out '$out'"
fi
run jordan --tree "$tree" --record "$tmp/j7.json" --lot-json "$tmp/lot-other.json"
if [ "$rc" -ge 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*api-next-expiring.*UID-9.*UID-1'; then
  pass "jordan: a different lot is FAIL, naming both"
else
  fail "jordan, a different lot: rc $rc, out '$out'"
fi
run jordan --tree "$tree" --record "$tmp/j8.json" --lot-json "$tmp/lot-year.json"
rc_year=$rc
run jordan --tree "$tree" --record "$tmp/j9.json" --lot-json "$tmp/lot-units.json"
rc_units=$rc
run jordan --tree "$tree" --record "$tmp/j10.json" --lot-json "$tmp/lot-bad.json"
if [ "$rc_year" -ge 1 ] && [ "$rc_units" -ge 1 ] && [ "$rc" -ge 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*api-next-expiring'; then
  pass "jordan: a sentence without 2028, one without Lot of 10 units and an answer that is not JSON are each FAIL"
else
  fail "jordan, a bad sentence: rc $rc_year, $rc_units and $rc, out '$out'"
fi

# The README's api-decision block: the decision of the uid the block names, answered 200 with that uid in `data.uid`; a not-found
# answer (the uid is not on the list: the API's one error shape, {code, message}) is FAIL.
scenario '{"value":3}' "$checks_ok"
printf '{"data":{"uid":"stop-buying__all","kind":"stop-buying"}}\n' > "$tmp/decision-same.json"
printf '{"code":"not-found","message":"No such decision."}\n' > "$tmp/decision-missing.json"
printf '{"data":{"uid":"stop-buying__some","kind":"stop-buying"}}\n' > "$tmp/decision-other.json"
run jordan --tree "$tree" --record "$tmp/j12.json" --decision-json "$tmp/decision-same.json" --decision-uid stop-buying__all
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q '^PASS .*api-decision.*stop-buying__all'; then
  pass "jordan: the README's api-decision block answers the decision whose uid it names"
else
  fail "jordan, the same decision: rc $rc, out '$out'"
fi
run jordan --tree "$tree" --record "$tmp/j13.json" --decision-json "$tmp/decision-missing.json" --decision-uid stop-buying__all
rc_missing=$rc
out_missing=$out
run jordan --tree "$tree" --record "$tmp/j14.json" --decision-json "$tmp/decision-other.json" --decision-uid stop-buying__all
rc_other=$rc
out_other=$out
printf 'not json\n' > "$tmp/decision-bad.json"
run jordan --tree "$tree" --record "$tmp/j15.json" --decision-json "$tmp/decision-bad.json" --decision-uid stop-buying__all
if [ "$rc_missing" -ge 1 ] && printf '%s\n' "$out_missing" | grep -q '^FAIL .*api-decision.*not-found' \
  && [ "$rc_other" -ge 1 ] && printf '%s\n' "$out_other" | grep -q '^FAIL .*api-decision.*stop-buying__some.*stop-buying__all' \
  && [ "$rc" -ge 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*api-decision.*gave no JSON answer'; then
  pass "jordan: a not-found answer, another uid and an answer that is not JSON are each FAIL, naming the block"
else
  fail "jordan, a bad decision: rc $rc_missing, $rc_other and $rc, out '$out_missing' '$out_other' '$out'"
fi

# A refused sign-in is FAIL and never prints the password: a tree of its own whose .env names a wrong password.
refused=$tmp/refused
mkdir -p "$refused"
printf 'OCUDOCKET_USER=pat\nOCUDOCKET_PASSWORD=%s\nOCUDOCKET_WEB_PORT=%s\n' "wrong-$sentinel" "$port" > "$refused/.env"
run jordan --tree "$refused" --record "$tmp/j11.json"
if [ "$rc" -ge 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*sign-in'; then
  pass "jordan: a refused sign-in is FAIL"
else
  fail "jordan, a refused sign-in: rc $rc, out '$out'"
fi

# ---- ready-line
ready() { python3 -I "$py" ready-line "$1" > /dev/null 2>&1; }
if ready 'RES outcome passed|1'; then pass "ready-line: an outcome line with IsReady 1 passes"; else fail "ready-line: 'RES outcome passed|1' does not pass"; fi
if ! ready 'RES outcome |0'; then pass "ready-line: an outcome line with IsReady 0 fails"; else fail "ready-line: 'RES outcome |0' passes"; fi
if ! ready 'RES outcome passed|0'; then pass "ready-line: passed with IsReady 0 fails"; else fail "ready-line: 'RES outcome passed|0' passes"; fi
if ! ready ''; then pass "ready-line: an empty line fails"; else fail "ready-line: an empty line passes"; fi
if ! ready 'RES outcome passed|10' && ! ready 'RES outcome passed|' && ! ready 'garbage'; then pass "ready-line: IsReady 10, an empty IsReady and a line of another kind fail"; else fail "ready-line: a malformed line passes"; fi

scenario '{"value":3}' '{"1":{"compared":true,"mark":"matches"},"2":{"compared":true,"mark":"matches"},"3":{"compared":true,"mark":"unmarked"},"4":{"compared":true,"mark":"matches"}}'
run jordan --tree "$tree" --record "$tmp/j4b.json"
if [ "$rc" -ge 1 ] && printf '%s\n' "$out" | grep -q '^FAIL .*task 3.*no mark'; then
  pass "jordan: a row with a mark that is none of matches, changed and differs is FAIL"
else
  fail "jordan, an unmarked row: rc $rc, out '$out'"
fi

# ---- within: the target of the wait reads a complete list only
printf '{"decision_list_seconds":12.5,"decision_list_complete":true}\n' > "$tmp/in1.json"
printf '{"decision_list_seconds":2.0,"decision_list_complete":false}\n' > "$tmp/in2.json"
printf '{"decision_list_seconds":301}\n' > "$tmp/in3.json"
printf '{"decision_list_seconds":"12"}\n' > "$tmp/in4.json"
printf '{}\n' > "$tmp/in5.json"
python3 -I "$py" within "$tmp/in1.json" decision_list_seconds 300; w1=$?
python3 -I "$py" within "$tmp/in2.json" decision_list_seconds 300; w2=$?
python3 -I "$py" within "$tmp/in3.json" decision_list_seconds 300; w3=$?
python3 -I "$py" within "$tmp/in4.json" decision_list_seconds 300; w4=$?
python3 -I "$py" within "$tmp/in5.json" decision_list_seconds 300; w5=$?
if [ "$w1" -eq 0 ] && [ "$w2" -eq 1 ] && [ "$w3" -eq 1 ] && [ "$w4" -eq 1 ] && [ "$w5" -eq 1 ]; then
  pass "within: a complete list under the limit passes; a list that never completed, a number over the limit, a string and a missing key do not"
else
  fail "within: exit codes $w1 $w2 $w3 $w4 $w5, want 0 1 1 1 1"
fi

# ---- put, row, get, summary
rec=$tmp/r1.json
python3 -I "$py" put "$rec" install_seconds 211 && python3 -I "$py" put "$rec" steps "0 1 2a" --str && python3 -I "$py" put "$rec" first_step 0 --str \
  && python3 -I "$py" put "$rec" runner '{"ImageOS":"ubuntu24","vcpus":4}' && python3 -I "$py" row "$rec" PASS "install: the README command ran" && python3 -I "$py" row "$rec" FAIL "reset: 61 s is over 60 s"
if [ "$(value "$rec" install_seconds)" = 211 ] && [ "$(value "$rec" steps)" = "0 1 2a" ] && [ "$(value "$rec" first_step)" = 0 ] && [ "$(python3 -I -c 'import json, sys; print(type(json.load(open(sys.argv[1]))["first_step"]).__name__)' "$rec")" = str ] \
  && [ "$(python3 -I "$py" get "$rec" install_seconds)" = 211 ] && python3 -I -c 'import json, sys; r = json.load(open(sys.argv[1])); sys.exit(0 if r["runner"]["vcpus"] == 4 and [x["status"] for x in r["rows"]] == ["PASS", "FAIL"] else 1)' "$rec"; then
  pass "put, row and get: numbers, forced strings, JSON values and rows are kept in the record"
else
  fail "put, row, get: record '$(cat "$rec")'"
fi
summary=$tmp/summary.md
: > "$summary"
GITHUB_STEP_SUMMARY=$summary python3 -I "$py" summary "$rec" > "$tmp/summary.out" 2>&1
sum_rc=$?
if [ "$sum_rc" -eq 0 ] && grep -q '^### ' "$summary" && grep -q 'PASS' "$summary" && grep -q 'FAIL' "$summary" && grep -q 'install_seconds' "$summary" && grep -q '0 1 2a' "$summary" && [ ! -s "$tmp/summary.out" ]; then
  pass "summary: markdown goes to GITHUB_STEP_SUMMARY, with the figures, the step list and every row"
else
  fail "summary: rc $sum_rc, file '$(head -c 300 "$summary")', out '$(cat "$tmp/summary.out")'"
fi
python3 -I "$py" row "$rec" FAIL "ipm: the install did not succeed: line one
line two | with a bar"
python3 -I "$py" put "$rec" result fail --str && python3 -I "$py" put "$rec" fails 2
: > "$summary"
GITHUB_STEP_SUMMARY=$summary python3 -I "$py" summary "$rec" > /dev/null 2>&1
if grep -q 'line one line two \\| with a bar |$' "$summary" && grep -q '^Result: fail (2 failed checks)' "$summary"; then
  pass "summary: a row's text is one table line (a newline is a space, a bar is escaped), and the verdict is stated"
else
  fail "summary: a multi-line row or the verdict is wrong: $(tail -n 8 "$summary")"
fi
if env -u GITHUB_STEP_SUMMARY python3 -I "$py" summary "$rec" | grep -q '^### '; then pass "summary: with no GITHUB_STEP_SUMMARY it prints the markdown"; else fail "summary: nothing printed with no GITHUB_STEP_SUMMARY"; fi

# ---- image index and manifest, the runner
cat > "$tmp/index.json" <<'EOF'
{"manifests":[{"digest":"sha256:aaa","platform":{"os":"linux","architecture":"amd64"}},{"digest":"sha256:bbb","platform":{"os":"linux","architecture":"arm64","variant":"v8"}},{"digest":"sha256:ccc","platform":{"os":"unknown","architecture":"unknown"}}]}
EOF
cat > "$tmp/manifest.json" <<'EOF'
{"config":{"size":1000},"layers":[{"size":5000},{"size":250}]}
EOF
printf '{"config":{"size":1}}\n' > "$tmp/single.json"
if [ "$(python3 -I "$py" manifest-digest "$tmp/index.json" arm64)" = sha256:bbb ] && [ "$(python3 -I "$py" manifest-digest "$tmp/index.json" amd64)" = sha256:aaa ]; then
  pass "manifest-digest: the amd64 and arm64 builds of an index are found"
else
  fail "manifest-digest: wrong digests"
fi
python3 -I "$py" manifest-digest "$tmp/index.json" s390x > /dev/null 2>&1
no_build=$?
python3 -I "$py" manifest-digest "$tmp/single.json" arm64 > /dev/null 2>&1
no_index=$?
if [ "$no_build" -eq 3 ] && [ "$no_index" -eq 3 ]; then pass "manifest-digest: an index with no such build, and a file with no index, exit 3"; else fail "manifest-digest: exits $no_build and $no_index, not 3"; fi
if [ "$(python3 -I "$py" layer-bytes "$tmp/manifest.json")" = 6250 ]; then pass "layer-bytes: the config and layer sizes of a manifest are summed"; else fail "layer-bytes: '$(python3 -I "$py" layer-bytes "$tmp/manifest.json")', not 6250"; fi
if python3 -I "$py" runner | python3 -I -c 'import json, sys; r = json.load(sys.stdin); ok = all(k in r for k in ("ImageOS", "ImageVersion", "RUNNER_ARCH", "uname_m", "cpu_model", "vcpus", "memory_bytes")); sys.exit(0 if ok and r["uname_m"] == sys.argv[1] and isinstance(r["vcpus"], int) and r["vcpus"] > 0 and r["cpu_model"] else 1)' "$(uname -m)"; then
  pass "runner: the runner's image, architecture, CPU, vCPUs and memory are printed as JSON"
else
  fail "runner: the JSON lacks a field, its uname_m is not uname -m's, or its vCPUs or CPU model are empty"
fi
lscpu_arm=$'Architecture:             aarch64\n  CPU op-mode(s):         64-bit\nVendor ID:                ARM\n  Model name:             Neoverse-N2\n    Thread(s) per core:   1'
if [ "$(python3 -I -c 'import importlib.util, sys; spec = importlib.util.spec_from_file_location("rehearsal", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); print(m.lscpu_model(sys.argv[2]))' "$py" "$lscpu_arm")" = Neoverse-N2 ]; then
  pass "runner: lscpu's Model name is read when lscpu indents it under Vendor ID (arm64 Linux)"
else
  fail "runner: lscpu's indented Model name is not read"
fi

# ---- image rows and the budget instants
rec=$tmp/r2.json
python3 -I "$py" image "$rec" "registry.example/app:1" linux/amd64 12 1234567 2345678 0 && python3 -I "$py" image "$rec" "other:2" linux/amd64 3 "" 99
cat > "$tmp/log.txt" <<'EOF'
2026-12-15T10:00:00Z after-start: first install begins
STEP ipm installed 0.10.10
STEP language-server answered after 3 s (try 1, budget 150 s)
CHECK SC_Data.Customer 10
2026-12-15T10:02:10Z after-start: installed, capture requested, process 1 is stopped
2026-12-15T10:03:00Z after-start: ready
EOF
cat > "$tmp/items.txt" <<'EOF'
RES item 2026-12-15 10:01:00.5|ConfigItem 'OcuDocket Changes' started in job 301
RES item 2026-12-15 10:01:20.1|Something else
RES item 2026-12-15 10:01:30.9|ConfigItem 'OcuDocket Analysis' started in job 302
EOF
python3 -I "$py" budget "$rec" "$tmp/log.txt" "$tmp/items.txt"
if python3 -I - "$rec" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
a, b = r["images"]
ok = a["pull_seconds"] == 12 and a["download_bytes"] == 1234567 and a["disk_bytes"] == 2345678 and a["present_before"] is False and b["download_bytes"] is None and b["disk_bytes"] == 99 and "present_before" not in b
g = r["budget"]
ok = ok and g["first_install_begins"] == "2026-12-15T10:00:00Z" and g["installed_capture_requested"] == "2026-12-15T10:02:10Z" and g["ready"] == "2026-12-15T10:03:00Z"
ok = ok and g["step_lines"] == ["STEP ipm installed 0.10.10", "STEP language-server answered after 3 s (try 1, budget 150 s)"] and [x["time"] for x in g["item_starts"]] == ["2026-12-15 10:01:00.5", "2026-12-15 10:01:30.9"]
sys.exit(0 if ok else 1)
PY
then
  pass "image and budget: the image rows keep their numbers (empty is null), and the budget holds the three stamps, the STEP lines and the item starts"
else
  fail "image and budget: record '$(cat "$rec")'"
fi

# ---- the sentinel
cat "$tmp"/w[0-9].json "$tmp"/j[0-9]*.json "$tmp/r1.json" "$tmp/r2.json" "$tmp/summary.md" "$tmp/all-output.txt" 2>/dev/null > "$tmp/everything.txt"
if [ -s "$tmp/all-output.txt" ] && ! grep -qF -- "$sentinel" "$tmp/everything.txt"; then
  pass "the sentinel password is in no output, no record and no summary (the stub echoed it in its refusal)"
else
  fail "the sentinel password reached an output, a record or the summary"
fi

[ "$fails" -eq 0 ]
