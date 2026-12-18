#!/usr/bin/env bash
# Tier 1, no daemon (Story 18.11, the proxy's part: DW-395, DW-81 and the tools that measure them), read as text and by behavior of the
# scripts that need no instance. Pins:
#   - DW-395: the Caddyfile's global options set the server's read_body to 10s; each passed POST path has a body cap in its own handle,
#     ahead of the upstream (the API 2 KiB, the viewer's broker 64 KiB, chart data 16 KiB), each a power of two; and each browser spec
#     that measures the largest body of its path fails unless that body is a quarter of the cap or less;
#   - DW-81: the upstream status 500 gives the short page on a page path only: `@down` holds 500 beside 502, 503 and 504 in the page
#     route's snippet, and no other `status` line of the Caddyfile (the busy rule of the viewer, the error route of the dial failures)
#     names 500; an API handle has no handle_response;
#   - demo/slow-body.py: it parses, is executable, has a usage line, and says FAIL with its reason when the gate does not open (no
#     password set), without any network; against local listeners that close the connection after 5, 10 and 15 seconds, only the 10 s
#     close is a PASS;
#   - every refusal of the chart-data rule is the snippet that answers 404 with X-OcuDocket-Proxy: refused and no-store.
# Needs bash and python3. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

caddy=demo/caddy/Caddyfile
text=$(cat "$caddy")
code=$(grep -vE '^[[:space:]]*#' "$caddy")

# --- DW-395: the body's time and size ---

if python3 -I - "$caddy" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
first = re.search(r"^\{\n(.*?)\n\}\n", text, re.S | re.M)
body = first.group(1) if first else ""
sys.exit(0 if body == "\tadmin off\n\tservers {\n\t\ttimeouts {\n\t\t\tread_body 10s\n\t\t}\n\t}" else 1)
PY
then pass "DW-395: the global options set servers { timeouts { read_body 10s } } and nothing else but admin off"; else fail "DW-395: the global options"; fi
if [ "$(printf '%s\n' "$code" | grep -cE '^[[:space:]]*read_body ')" = 1 ] && [ "$(printf '%s\n' "$code" | grep -cE '^[[:space:]]*(read_header|write|idle)[a-z_]* ')" = 0 ]; then pass "DW-395: read_body is set once, and no other server timeout is"; else fail "DW-395: read_body or another server timeout"; fi

cap_of() { # <handle name>: the KiB of the first max_size after that handle, and the line of request_body and of the upstream
  printf '%s\n' "$code" | awk -v h="handle @$1 {" 'index($0, h) { f = 1 } f && /request_body \{/ { rb = NR } f && /max_size/ { sub(/KiB/, "", $2); print $2; exit }'
}
order_ok() { # <handle name> <upstream word>: request_body comes before the upstream inside the handle
  printf '%s\n' "$code" | awk -v h="handle @$1 {" -v u="$2" 'index($0, h) { f = 1; next } f && /request_body \{/ { rb = NR } f && index($0, u) { if (rb && rb < NR) ok = 1; exit } END { exit ok ? 0 : 1 }'
}
for row in 'api|2|reverse_proxy iris:52773' 'broker|64|import viewerupstream' 'supersetdata|16|@recorded'; do
  name=${row%%|*}
  rest=${row#*|}
  want=${rest%%|*}
  upstream=${rest#*|}
  got=$(cap_of "$name")
  if [ "$got" = "$want" ]; then pass "DW-395: the $name handle cuts the request body at $want KiB"; else fail "DW-395: the $name handle's cap is '$got' KiB, not $want"; fi
  if [ -n "$got" ] && [ $((got & (got - 1))) -eq 0 ]; then pass "DW-395: the $name cap is a power of two KiB"; else fail "DW-395: the $name cap '$got' is not a power of two"; fi
  if order_ok "$name" "$upstream"; then pass "DW-395: in the $name handle the body cap comes before the upstream"; else fail "DW-395: the order in the $name handle"; fi
done
if [ "$(printf '%s\n' "$code" | grep -cE '^[[:space:]]*request_body \{$')" = 3 ] && [ "$(printf '%s\n' "$code" | grep -cE '^[[:space:]]*max_size ')" = 3 ]; then pass "DW-395: three handles have a body cap: the API, the broker and chart data"; else fail "DW-395: the number of body caps"; fi
# each measuring spec fails when its largest body is above a quarter of its cap, and its shell part reads the cap from the Caddyfile
for row in 'demo/tests/browser/superset.spec.mjs|chart-data' 'demo/tests/browser/dashboard.spec.mjs|broker' 'demo/tests/browser/route.spec.mjs|API' 'demo/tests/browser/race.spec.mjs|API'; do
  f=${row%%|*}
  what=${row#*|}
  if grep -qF 'OCD_DEMO_CAP_BYTES' "$f" && grep -qE 'Math\.max\(0, \.\.\.sent\) \* 4' "$f" && grep -qF 'quarter of the proxy cap' "$f" && grep -qF 'OCD_DEMO_BODIES' "$f"; then pass "DW-395: $f records its largest $what body and fails above a quarter of the cap"; else fail "DW-395: $f does not measure its bodies"; fi
done
if grep -qF 'handle @broker {' demo/tests/capacity.test.sh && grep -qF 'OCD_DEMO_CAP_BYTES' demo/tests/capacity.test.sh && grep -qF 'handle @api {' demo/tests/route.test.sh && grep -qF 'OCD_DEMO_CAP_BYTES' demo/tests/route.test.sh && grep -qF 'handle @supersetdata {' demo/tests/superset.test.sh && grep -qF 'OCD_DEMO_CAP_BYTES' demo/tests/superset.test.sh; then pass "DW-395: capacity.test.sh render, route.test.sh and superset.test.sh read the cap of their path from the Caddyfile and pass it to the spec"; else fail "DW-395: a shell part does not read its cap"; fi
if grep -qF 'slow-body.py' demo/tests/proxy.test.sh && grep -qF 'slow-body.py' demo/tests/superset.test.sh; then pass "DW-395: proxy.test.sh and superset.test.sh run demo/slow-body.py"; else fail "DW-395: the slow-body runs"; fi

# --- DW-81: 500 on a page path ---

page_snippet=$(printf '%s\n' "$code" | awk '/^\(pageupstream\) \{$/ { on = 1 } on { print } on && /^\}$/ { on = 0 }')
if printf '%s\n' "$page_snippet" | grep -qxE '[[:space:]]*@down status 500 502 503 504'; then pass "DW-81: the page route's @down names 500, 502, 503 and 504"; else fail "DW-81: the page route's @down"; fi
others=$(printf '%s\n' "$code" | grep -E '(@[a-z]+ status |expression \{http\.error\.status_code\} in )' | grep -vE '@down status 500 502 503 504$')
if [ "$(printf '%s\n' "$others" | grep -c .)" = 2 ] && ! printf '%s\n' "$others" | grep -qE '\b500\b'; then pass "DW-81: the other two status rules (the viewer's busy page, the error route's dial failures) do not name 500"; else fail "DW-81: another status rule names 500 or the rules changed: $others"; fi
if [ "$(printf '%s\n' "$code" | grep -cE '^[[:space:]]*handle_response ')" = 2 ] && ! printf '%s\n' "$code" | awk '/^\thandle @api \{$/ { on = 1 } on { print } on && /^\t\}$/ { on = 0 }' | grep -q handle_response; then pass "DW-81: two handle_response rules exist (the page route's and the viewer's), and the API handle has none"; else fail "DW-81: handle_response rules"; fi
if [ "$(printf '%s\n' "$code" | grep -cE '^[[:space:]]*import pageupstream$')" = 1 ] && printf '%s\n' "$code" | awk '/^\thandle @screen \{$/ { on = 1 } on { print } on && /^\t\}$/ { on = 0 }' | grep -q 'import pageupstream'; then pass "DW-81: the page route's snippet is imported by the screen's handle alone"; else fail "DW-81: who imports the page route's snippet"; fi

# --- the refusals of the chart-data rule ---

data_block=$(printf '%s\n' "$code" | awk '/^\thandle @supersetdata \{$/ { on = 1 } on { print } on && /^\t\}$/ { on = 0 }')
if printf '%s\n' "$data_block" | grep -qE '^[[:space:]]*handle \{$' && printf '%s\n' "$data_block" | grep -qE '^[[:space:]]*import refuse$' && printf '%s\n' "$text" | awk '/^\(refuse\) \{$/ { on = 1 } on { print } on && /^\}$/ { on = 0 }' | grep -qF 'respond "Not found" 404'; then pass "DW-393: a chart-data call that is not recorded is refused by the snippet that answers 404 with X-OcuDocket-Proxy: refused and no-store"; else fail "DW-393: the chart-data refusal"; fi
if printf '%s\n' "$text" | awk '/^\(refuse\) \{$/ { on = 1 } on { print } on && /^\}$/ { on = 0 }' | grep -qF 'header X-OcuDocket-Proxy refused' && printf '%s\n' "$text" | awk '/^\(refuse\) \{$/ { on = 1 } on { print } on && /^\}$/ { on = 0 }' | grep -qF 'header Cache-Control no-store'; then pass "DW-393: the refuse snippet sets X-OcuDocket-Proxy: refused and Cache-Control: no-store"; else fail "DW-393: the refuse snippet's headers"; fi

# --- demo/slow-body.py ---

tool=demo/slow-body.py
if [ -x "$tool" ] && head -n 1 "$tool" | grep -qx '#!/usr/bin/env python3' && python3 -I -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$tool"; then pass "demo/slow-body.py exists, is executable and parses"; else fail "demo/slow-body.py"; fi
out=$(env -u DEMO_GATE_PASSWORD python3 -I "$tool" --insecure https://demo.invalid /ocudocket/api/zz 2>&1)
rc=$?
if [ "$rc" = 1 ] && [ "$out" = "FAIL slow-body /ocudocket/api/zz gate" ]; then pass "demo/slow-body.py with no gate password prints FAIL slow-body <path> gate and exits 1, with no network"; else fail "demo/slow-body.py with no password: exit $rc, '$out'"; fi
out=$(python3 -I "$tool" 2>&1)
rc=$?
if [ "$rc" = 2 ] && printf '%s' "$out" | grep -q '^usage: '; then pass "demo/slow-body.py with no argument prints its usage and exits 2"; else fail "demo/slow-body.py usage: exit $rc"; fi
if grep -qF 'PASS slow-body' "$tool" && grep -qE '^LOW = 8\.0$' "$tool" && grep -qE '^HIGH = 12\.0$' "$tool" && ! grep -qiE 'print\(.*(password|cookie)' "$tool"; then pass "demo/slow-body.py passes between 8 and 12 seconds and prints no secret"; else fail "demo/slow-body.py's window or its output"; fi
if grep -qF 'oc.open_gate' "$tool" && grep -qF 'spec_from_file_location("outside_check"' "$tool"; then pass "demo/slow-body.py loads open_gate from demo/outside-check.py by path"; else fail "demo/slow-body.py does not reuse open_gate"; fi

# The window by behavior: three local plain-HTTP listeners that open the gate and then close the connection 5, 10 and 15 seconds after the
# request arrives, with the tool run against each at the same time. Only the 10 s close is a PASS.
window=$(python3 -I - "$root/$tool" <<'PY'
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

tool = sys.argv[1]


def listener(delay):
    class Handler(BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"

        def log_message(self, *args):
            pass

        def do_POST(self):
            if self.path == "/_demo/gate":
                self.send_response(204)
                self.send_header("Set-Cookie", "ocudocket_gate=abc123; Path=/")
                self.send_header("Content-Length", "0")
                self.end_headers()
                return
            time.sleep(delay)
            self.close_connection = True

    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    server.daemon_threads = True
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


rows = []
for delay in (5, 10, 15):
    server = listener(delay)
    env = {"DEMO_GATE_PASSWORD": "zzzzzzzz", "PATH": "/usr/bin:/bin"}
    proc = subprocess.Popen([sys.executable, "-I", tool, "http://127.0.0.1:%d" % server.server_address[1], "/zz"], env=env, stdout=subprocess.PIPE, text=True)
    rows.append((delay, proc))
for delay, proc in rows:
    try:
        out = proc.communicate(timeout=60)[0].strip()
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.communicate()
        print("%d 124 none" % delay)
        continue
    print("%d %d %s" % (delay, proc.returncode, out.split(" ")[0] if out else "none"))
PY
)
if [ "$window" = "$(printf '5 1 FAIL\n10 0 PASS\n15 1 FAIL')" ]; then pass "demo/slow-body.py by behavior: a close at 5 s and at 15 s is a FAIL (exit 1) and a close at 10 s is a PASS (exit 0)"; else fail "demo/slow-body.py's window by behavior: $(printf '%s' "$window" | tr '\n' ' ')"; fi

[ "$fails" -eq 0 ]
