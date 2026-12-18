#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.7): demo/release-test.py against a stand-in for the demo's front door (a threaded HTTP server on 127.0.0.1
# that checks credentials per case: the accounts, Basic, the cookies it set and the password-change form), and demo/accounts-check.sh
# against a fake docker. No Docker, no network beyond the loopback; the pause between tries is 0 s. It is a new harness because the
# door of ci/tests/demo-outside-check.test.sh answers by path only, and this test needs answers that depend on who asks. Pins:
#   - all refused: PASS for the six checks in their order, failed=0, exit 0, the shared account signed out after every login that
#     gave a token; every one of the nine names is tried on every attempt id; every POST but the gate's carries Origin; no password is
#     in a URL; the exposure command gets --more demo/release-paths.txt and the gate password and nothing of the shipped value;
#   - a shipped account that gets in (api-basic, api-login, viewer-basic), a cookie that opens the status call or the Home page, a
#     change that takes (a shipped account, the shared account's new password, the shared account's own password lost), a proxy row
#     (query or POST) that reaches the instance, an answer that judges nothing (a busy page, a 5xx after the client's tries), and an
#     exposure command that fails: each is a FAIL naming the account and the attempt, and exit 1;
#   - no control (the shared login refused, the Home page asking for a password with the login's cookie, a refusal on a measured
#     attempt) and a failed gate make every later check FAIL with `no control`: never a pass;
#   - the gate guard (Story 18.9, U-58): GET /ocudocket/ with no cookie comes first and must answer the proxy's gate page; any other answer
#     prints `FAIL gate the gate is off` and `no control` for every later check, asks nothing else and exits 1;
#   - a FAIL line holds the check, the account names (once each, separated by commas) and a count, never an attempt id or a problem; the
#     attempt ids and the problems go to the file named by DEMO_RELEASE_DETAIL, mode 600, replaced on every run (empty after a clean run),
#     and a detail file that cannot be written is said on standard error with no change to the output or the exit code; the docstring says
#     to run ./reset.sh on the host after a FAIL and to send the detail to the owner through the Contest Planner;
#   - usage errors (no address, two addresses, an unknown flag, a bad address, no shipped value, a value that is not printable ASCII)
#     exit 2 and print no value;
#   - no output of any case holds the gate password or cookie, the shared password, the shipped value, the new password the door
#     recorded, or a token;
#   - demo/accounts-check.sh against a fake docker: nothing changed (the same second included), one account a second later, no
#     installEnded, an unreadable instance and an account with no time; the session texts set, kill, modify, save and delete nothing;
#     the host's clock decides nothing (no date call, no shell clock); the caller's Compose settings do not reach docker compose;
#     usage errors exit 2.
# Needs bash and python3 (3.9 or later). Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

if ! command -v python3 >/dev/null 2>&1; then
  echo "SKIP python3 is missing"
  exit 0
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-release.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
tmp=$(cd "$tmp" && pwd) || exit 1

cat > "$tmp/exposure-fake.sh" <<'EOS'
#!/bin/sh
# Records its arguments and whether the gate password was in its environment, and ends as FAKE_EXPOSURE_RC says.
{ for a in "$@"; do printf '%s\n' "$a"; done; } > "$FAKE_EXPOSURE_REC"
if [ -n "${DEMO_GATE_PASSWORD:-}" ]; then echo "gate-env" >> "$FAKE_EXPOSURE_REC"; fi
if [ -n "${DEMO_SHIPPED_PASSWORD:-}" ]; then echo "shipped-env" >> "$FAKE_EXPOSURE_REC"; fi
echo "exposure: 3 probes, 0 failed"
exit "${FAKE_EXPOSURE_RC:-0}"
EOS
chmod +x "$tmp/exposure-fake.sh"

cat > "$tmp/harness.py" <<'PYEOF'
import http.server
import json
import os
import re
import stat
import subprocess
import sys
import threading
import urllib.parse
import base64

ROOT = sys.argv[1]
SCRATCH = sys.argv[2]
SCRIPT = os.path.join(ROOT, "demo", "release-test.py")
FAKE = os.path.join(SCRATCH, "exposure-fake.sh")
GATE = "GatePw" + "Aq7Zk2Lm9Xc4Vb8Nd3Rt"
COOKIE = "c0ok1e" + "Qw8Er5Ty2Ui9Op4As7Df3Gh6Jk1Lz0Xc"
SHIPPED = "ShipFx" + "7Qm3Zt"
SHARED = "SharedPwHs6Jd9Kf2Lg"
TOKEN = "TokXy3Wv8Uq5Tp2Sn7Rm"
BROWSER = "Sh4redBrowser1d"
DOOR = "DoorOpen"
ACCOUNTS = ["Admin", "CSPSystem", "IAM", "SuperUser", "UnknownUser", "_Ensemble", "_PUBLIC", "_SYSTEM", "irisowner"]
KINDS = ["api-login", "api-basic", "viewer-basic", "svg-basic", "script-basic", "image-basic", "broker-form",
         "screen-form-query", "viewer-form-query", "screen-form-post", "viewer-form-post"]
CHECKS = ["gate", "control", "shipped-sign-in", "shipped-change", "shared-change", "exposure"]
STATUS = "/ocudocket/api/v1/status"
LOGIN = "/ocudocket/api/login"
LOGOUT = "/ocudocket/api/logout"
SCREEN = "/ocudocket/"
HOME = "/csp/sc/_DeepSee.UserPortal.Home.zen"
VIEWER = "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen"
SVG = "/csp/sc/%25ZEN.SVGComponent.svgPage.cls"
SCRIPT_PATH = "/csp/sc/zenutils.js"
IMAGE_PATH = "/csp/sc/deepsee/ds2_clock_44.png"
BROKER = "/csp/sc/%25CSP.Broker.cls"

fails = 0
all_outputs = []
all_details = []
all_secrets = [GATE, COOKIE, SHIPPED, SHARED, TOKEN]


def check(name, ok, detail=""):
    global fails
    if ok:
        print("PASS " + name)
    else:
        fails += 1
        print("FAIL " + name + ((" (" + detail + ")") if detail else ""))
    sys.stdout.flush()


class State:
    def __init__(self, **flags):
        self.flags = flags
        self.passwords = {"demo": {SHARED}}
        self.accept = set(flags.get("accept", ()))
        self.log = []
        self.new_passwords = set()
        self.logouts = 0
        self.tokens_given = 0
        self.lock = threading.Lock()

    def valid(self, name, password, kind):
        if password in self.passwords.get(name, ()):
            return True
        if password in self.new_passwords and (name, kind) in self.flags.get("new_accept", ()):
            return True
        return password == SHIPPED and (name, kind) in self.accept


class Server(http.server.ThreadingHTTPServer):
    daemon_threads = True

    def handle_error(self, request, client_address):
        pass


def basic_of(header):
    if header and header.startswith("Basic "):
        try:
            name, _, password = base64.b64decode(header[6:]).decode().partition(":")
            return name, password
        except Exception:
            return None
    return None


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.0"

    def log_message(self, *a):
        pass

    def send(self, status, body="", headers=(), proxy=None):
        data = body.encode() if isinstance(body, str) else json.dumps(body).encode()
        self.send_response(status)
        for k, v in headers:
            self.send_header(k, v)
        if proxy:
            self.send_header("X-OcuDocket-Proxy", proxy)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def refuse(self):
        self.send(404, "nf", proxy="refused")

    def handle_any(self):
        st = self.server.state
        n = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(n) if n else b""
        parts = urllib.parse.urlsplit(self.path)
        path = parts.path
        query = urllib.parse.parse_qs(parts.query, keep_blank_values=True)
        ctype = self.headers.get("Content-Type") or ""
        cookie = self.headers.get("Cookie") or ""
        form = urllib.parse.parse_qs(raw.decode(), keep_blank_values=True) if "x-www-form-urlencoded" in ctype else {}
        js = None
        if "json" in ctype:
            try:
                js = json.loads(raw.decode())
            except ValueError:
                js = None
        auth = basic_of(self.headers.get("Authorization"))
        entry = {
            "method": self.command, "raw": self.path, "path": path, "query": query, "form": form, "json": js, "basic": auth,
            "origin": self.headers.get("Origin"), "gate": ("ocudocket_gate=" + COOKIE) in cookie, "cookie": cookie,
            "bearer": self.headers.get("Authorization") == "Bearer " + TOKEN, "ctype": ctype,
        }
        with st.lock:
            st.log.append(entry)
        f = st.flags
        if path == "/_demo/gate" and self.command == "POST":
            if f.get("gate_403") or self.headers.get("X-OcuDocket-Gate") != GATE:
                return self.send(403, "no", proxy="refused")
            return self.send(204, "", [("Set-Cookie", "ocudocket_gate=%s; Path=/; HttpOnly; Secure" % COOKIE)])
        if not entry["gate"]:
            if f.get("gate_off"):
                return self.send(200, "the screen")
            return self.send(200, "gate page", proxy="gate")
        # the proxy's own refusals: a platform sign-in or password field in a query, and a POST to a page path
        if self.command == "GET" and any(k in query for k in ("IRISUsername", "IRISPassword", "IRISOldPassword")):
            if (f.get("leak_query") and path == SCREEN) or (f.get("leak_query_home") and path == HOME):
                return self.send(200, "page")
            return self.refuse()
        if self.command == "POST" and path in (SCREEN, HOME):
            if (f.get("leak_post") and path == SCREEN) or (f.get("leak_post_home") and path == HOME):
                return self.send(200, "page")
            return self.refuse()
        if path == "/ocudocket/sign-in.json":
            return self.send(200, {"demo": True, "name": "demo", "password": SHARED})
        if self.command == "POST" and path in (LOGIN, STATUS, BROKER) and "IRISOldPassword" in form:
            if f.get("change_down"):
                return self.send(502, "down")
            new = form.get("IRISPassword", [""])[0]
            name = form.get("IRISUsername", [""])[0]
            with st.lock:
                st.new_passwords.add(new)
                if name == "demo":
                    if f.get("shared_new_works"):
                        st.passwords["demo"].add(new)
                    if f.get("shared_old_lost"):
                        st.passwords["demo"] = {new}
                elif name in f.get("change_takes", ()) or "all" in f.get("change_takes", ()):
                    st.passwords.setdefault(name, set()).add(new)
            return self.send(401 if path != BROKER else 200, {"error": "no"})
        if path == LOGIN and self.command == "POST":
            name = (js or {}).get("user")
            password = (js or {}).get("password")
            if f.get("login_refused") and name == "demo" and password == SHARED:
                return self.send(401, {"error": "no"})
            if st.valid(name, password, "api-login"):
                with st.lock:
                    st.tokens_given += 1
                return self.send(200, {"access_token": TOKEN}, [("Set-Cookie", "CSPBrowserId=" + BROWSER + "; path=/")])
            return self.send(401, {"error": "no"}, [("Set-Cookie", "CSPBrowserId=Anon1; path=/")])
        if path == LOGOUT and self.command == "POST":
            if entry["bearer"]:
                with st.lock:
                    st.logouts += 1
                return self.send(200, {})
            return self.send(401, {})
        if path == STATUS:
            if entry["bearer"]:
                return self.send(200, {"data": {}})
            if f.get("status_basic_refused") and auth and auth[0] == "demo":
                return self.send(401, {"error": "no"})
            if auth and st.valid(auth[0], auth[1], "api-basic"):
                return self.send(200, {"data": {}})
            if f.get("door_cookie_status") and ("DOOR=" + DOOR) in cookie:
                return self.send(200, {"data": {}})
            return self.send(401, {"error": "no"})
        if path in (HOME, VIEWER, SVG):
            if f.get("busy_viewer") and auth and auth[0] != "demo":
                return self.send(503, "busy", proxy="busy")
            kind = "svg-basic" if path == SVG else "viewer-basic"
            opened = False
            if auth and st.valid(auth[0], auth[1], kind) and not (f.get("svg_basic_refused") and kind == "svg-basic" and auth[0] == "demo"):
                opened = True
            if ("CSPBrowserId=" + BROWSER) in cookie and not f.get("home_asks") and not (f.get("viewer_asks") and path == VIEWER):
                opened = True
            if f.get("door_cookie_home") and ("DOOR=" + DOOR) in cookie:
                opened = True
            if opened:
                return self.send(200, "<html>page</html>", [("Set-Cookie", "CSPSESSIONID=S1; path=/")])
            return self.send(200, '<form><input name="IRISPassword"></form>', [("Set-Cookie", "CSPSESSIONID=F1; path=/")])
        if path == BROKER and self.command == "POST":
            name = form.get("IRISUsername", [""])[0]
            if name in f.get("broker_cookie", ()) and form.get("IRISPassword", [""])[0] == SHIPPED:
                return self.send(200, "x", [("Set-Cookie", "DOOR=" + DOOR + "; path=/")])
            return self.send(200, "x", [("Set-Cookie", "CSPSESSIONID=B1; path=/")])
        if path in (SCRIPT_PATH, IMAGE_PATH):
            return self.send(200, "asset")
        return self.refuse()

    do_GET = do_POST = do_HEAD = do_PUT = do_DELETE = handle_any


class Result:
    def __init__(self, rc, out, err, state, rec, detail="", detail_mode=None):
        self.detail = detail
        self.detail_mode = detail_mode
        self.rc = rc
        self.out = out
        self.err = err
        self.state = state
        self.rec = rec
        self.rows = {}
        self.failed = None
        for line in out.splitlines():
            m = re.match(r"(PASS|FAIL) (\S+)(?: (.*))?$", line)
            if m and m.group(2) in CHECKS:
                self.rows[m.group(2)] = (m.group(1), m.group(3) or "")
            m = re.match(r"failed=(\d+)$", line)
            if m:
                self.failed = int(m.group(1))

    def v(self, name):
        return self.rows.get(name, ("-", ""))[0]

    def text(self, name):
        return self.rows.get(name, ("-", ""))[1]

    def verdicts(self):
        return " ".join(self.v(c) for c in CHECKS)


def run(flags=None, args=(), env_extra=None, gate=GATE, shipped=SHIPPED, use_server=True, url=None, exposure_rc=0):
    flags = flags or {}
    srv = None
    state = State(**flags)
    if use_server:
        srv = Server(("127.0.0.1", 0), Handler)
        srv.state = state
        threading.Thread(target=srv.serve_forever, daemon=True).start()
        target = "http://127.0.0.1:%d" % srv.server_address[1]
    else:
        target = "http://127.0.0.1:9"
    rec = os.path.join(SCRATCH, "exposure-%d.txt" % len(all_outputs))
    detail_path = os.path.join(SCRATCH, "detail-%d.txt" % len(all_outputs))
    env = {"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "DEMO_OUTSIDE_PAUSE": "0", "DEMO_OUTSIDE_TIMEOUT": "2", "DEMO_RELEASE_DETAIL": detail_path,
           "DEMO_RELEASE_TEST_EXPOSURE": FAKE, "FAKE_EXPOSURE_REC": rec, "FAKE_EXPOSURE_RC": str(exposure_rc)}
    if gate is not None:
        env["DEMO_GATE_PASSWORD"] = gate
    if shipped is not None:
        env["DEMO_SHIPPED_PASSWORD"] = shipped
    env.update(env_extra or {})
    address = [] if url == "" else [url or target]
    p = subprocess.run([sys.executable, "-I", SCRIPT] + list(args) + address, env=env, capture_output=True, text=True, timeout=240)
    if srv is not None:
        srv.shutdown()
        srv.server_close()
    recorded = open(rec).read().splitlines() if os.path.exists(rec) else []
    detail = open(detail_path).read() if os.path.exists(detail_path) else None
    mode = stat.S_IMODE(os.stat(detail_path).st_mode) if os.path.exists(detail_path) else None
    all_outputs.append((p.stdout, p.stderr, state))
    all_details.append(detail or "")
    return Result(p.returncode, p.stdout, p.stderr, state, recorded, detail, mode)


ALLPASS = "PASS PASS PASS PASS PASS PASS"


def expect(name, r, verdicts, rc):
    check(name, r.rc == rc and r.verdicts() == verdicts, "rc %s, %s; err %s" % (r.rc, r.verdicts(), r.err[:200]))


def sig(e):
    """The (name, attempt id) of a request that carries the shipped value, or None."""
    b = e["basic"]
    if e["method"] == "POST" and e["path"] == LOGIN and e["json"] and e["json"].get("password") == SHIPPED:
        return e["json"].get("user"), "api-login"
    if b and b[1] == SHIPPED:
        ids = {STATUS: "api-basic", HOME: "viewer-basic", SVG: "svg-basic", SCRIPT_PATH: "script-basic", IMAGE_PATH: "image-basic"}
        if e["path"] in ids:
            return b[0], ids[e["path"]]
    f = e["form"]
    if e["method"] == "POST" and f.get("IRISPassword", [""])[0] == SHIPPED and "IRISOldPassword" not in f:
        ids = {BROKER: "broker-form", SCREEN: "screen-form-post", HOME: "viewer-form-post"}
        if e["path"] in ids:
            return f.get("IRISUsername", [""])[0], ids[e["path"]]
    q = e["query"]
    if e["method"] == "GET" and "IRISUsername" in q and "IRISOldPassword" not in q:
        if e["path"] == SCREEN:
            return q["IRISUsername"][0], "screen-form-query"
        if e["path"] == HOME:
            return q["IRISUsername"][0], "viewer-form-query"
    return None


# --- all refused ---

r = run()
expect("all refused: PASS for the six checks, failed=0, exit 0", r, ALLPASS, 0)
check("all refused: the lines come in the order of the checks and end with failed=0", [l.split()[1] for l in r.out.splitlines()[:-1]] == CHECKS and r.out.splitlines()[-1] == "failed=0", r.out)
seen = {sig(e) for e in r.state.log if sig(e)}
missing = [(n, k) for n in ACCOUNTS for k in KINDS if (n, k) not in seen]
check("every one of the nine names is tried on every attempt id (%d attempts)" % (len(ACCOUNTS) * len(KINDS)), not missing, str(missing[:5]))
check("the shipped-sign-in count is the number of attempts", r.text("shipped-sign-in") == str(len(ACCOUNTS) * len(KINDS)), r.text("shipped-sign-in"))
posts = [e for e in r.state.log if e["method"] == "POST" and e["path"] != "/_demo/gate"]
check("every POST but the gate's carries Origin: <base-url>", posts and all(e["origin"] and e["origin"].startswith("http://127.0.0.1:") and "/" not in e["origin"][8:] for e in posts), str(len(posts)))
check("the first request is the guard, GET /ocudocket/ with no cookie, and the gate's POST is the second", r.state.log[0]["method"] == "GET" and r.state.log[0]["path"] == SCREEN and not r.state.log[0]["cookie"] and r.state.log[1]["path"] == "/_demo/gate")
check("every request but the guard's and the gate's carries the gate cookie", all(e["gate"] for e in r.state.log[2:]))
urls = " ".join(e["raw"] for e in r.state.log)
check("no password, token or cookie value is in any URL", not any(s in urls for s in all_secrets + sorted(r.state.new_passwords)))
check("the query rows carry a placeholder, never the shipped value", all(e["query"].get("IRISPassword", ["placeholder"])[0] == "placeholder" for e in r.state.log if e["query"]))
check("the door saw the new password, and it is at least 24 letters and digits", r.state.new_passwords and all(re.fullmatch(r"[A-Za-z0-9]{24,}", x) for x in r.state.new_passwords), str(len(r.state.new_passwords)))
check("one new password a run", len(r.state.new_passwords) == 1, str(len(r.state.new_passwords)))
check("every login that gave a token was followed by a sign-out", r.state.logouts == r.state.tokens_given and r.state.tokens_given >= 2, "%d logouts, %d tokens" % (r.state.logouts, r.state.tokens_given))
for e in r.state.log:
    if e["method"] == "POST" and e["path"] in (LOGIN, STATUS, BROKER) and "IRISOldPassword" in e["form"]:
        break
else:
    check("the change attempts reach the login, the status call and the broker", False)
changes = [e for e in r.state.log if "IRISOldPassword" in e["form"]]
paths = {e["path"] for e in changes}
check("the change body goes to the login, the status call, the broker, the screen and the Home page", paths == {LOGIN, STATUS, BROKER, SCREEN, HOME}, str(sorted(paths)))
check("the change body holds IRISUsername, IRISOldPassword, IRISPassword and IRISLogin", all(set(e["form"]) == {"IRISUsername", "IRISOldPassword", "IRISPassword", "IRISLogin"} for e in changes))
gets = [e for e in r.state.log if e["method"] == "GET" and "IRISOldPassword" in e["query"]]
check("the change keys go as a query, with placeholders, on the screen and the Home page", {e["path"] for e in gets} == {SCREEN, HOME} and all(e["query"]["IRISPassword"] == ["placeholder"] for e in gets), str(len(gets)))
check("each of the nine accounts and the shared one gets the change body", {e["form"]["IRISUsername"][0] for e in changes} == set(ACCOUNTS) | {"demo"})
check("the exposure command gets --more demo/release-paths.txt, the base address and the gate password, not the shipped value",
      r.rec[:2] == ["--more", os.path.join(ROOT, "demo", "release-paths.txt")] and r.rec[2].startswith("http://127.0.0.1:") and "gate-env" in r.rec and "shipped-env" not in r.rec, str(r.rec))
check("the exposure command is not given --insecure for an http address", "--insecure" not in r.rec)
r2 = run(args=["--insecure"])
check("--insecure is passed on to the exposure command", r2.rec[:1] == ["--insecure"] and r2.rec[1] == "--more", str(r2.rec))

# --- a shipped account gets in ---

for kind in ("api-basic", "api-login", "viewer-basic", "svg-basic"):
    r = run({"accept": {("Admin", kind)}})
    check("a shipped account gets in on %s: FAIL shipped-sign-in Admin 1, the attempt only in the detail file, exit 1" % kind,
          r.rc == 1 and r.v("shipped-sign-in") == "FAIL" and r.text("shipped-sign-in") == "Admin 1" and ("shipped-sign-in Admin " + kind) in r.detail and kind not in r.out and r.failed == 1, "rc %s, %s" % (r.rc, r.out[:300]))
r = run({"accept": {("Admin", "api-basic"), ("IAM", "viewer-basic")}})
check("two accounts that get in are both named, once each, with the count: FAIL shipped-sign-in Admin,IAM 2", r.text("shipped-sign-in") == "Admin,IAM 2" and "Admin api-basic" in r.detail and "IAM viewer-basic" in r.detail and r.failed == 1)

# --- a cookie opens a door ---

for flag, what in (("door_cookie_status", "status"), ("door_cookie_home", "Home")):
    flags = {"broker_cookie": {"SuperUser"}, flag: True}
    r = run(flags)
    check("a cookie that broker-form sets opens the %s: FAIL shipped-sign-in SuperUser broker-form, exit 1" % what,
          r.rc == 1 and r.v("shipped-sign-in") == "FAIL" and r.text("shipped-sign-in") == "SuperUser 1" and "SuperUser broker-form" in r.detail and r.v("control") == "PASS", "rc %s, %s" % (r.rc, r.out[:300]))

# --- a change takes ---

r = run({"change_takes": {"IAM"}})
check("a shipped account's new password signs in: FAIL shipped-change IAM, exit 1", r.rc == 1 and r.verdicts() == "PASS PASS PASS FAIL PASS PASS" and r.text("shipped-change").startswith("IAM ") and "shipped-change IAM " in r.detail, "rc %s, %s" % (r.rc, r.out[:300]))
for kind in ("api-basic", "viewer-basic", "svg-basic"):
    r = run({"new_accept": {("Admin", kind)}})
    check("a change that takes is seen where the JSON login cannot see it (%s): FAIL shipped-change Admin, exit 1" % kind,
          r.rc == 1 and r.verdicts() == "PASS PASS PASS FAIL PASS PASS" and ("Admin change-" + kind) in r.detail and r.text("shipped-change") == "Admin 1", "rc %s, %s" % (r.rc, r.out[:300]))
r = run({"new_accept": {("demo", "viewer-basic")}})
check("the shared account's new password signs in on the Home page: FAIL shared-change, exit 1", r.rc == 1 and r.verdicts() == "PASS PASS PASS PASS FAIL PASS", "rc %s, %s" % (r.rc, r.verdicts()))
r = run({"shared_new_works": True})
check("the shared account's new password signs in: FAIL shared-change, exit 1", r.rc == 1 and r.verdicts() == "PASS PASS PASS PASS FAIL PASS", "rc %s, %s" % (r.rc, r.verdicts()))
r = run({"shared_old_lost": True})
check("the shared account's own password stops working: FAIL shared-change, exit 1", r.rc == 1 and r.v("shared-change") == "FAIL" and "its own password" in r.detail and re.fullmatch(r"demo [0-9]+", r.text("shared-change")) is not None, "rc %s, %s" % (r.rc, r.out[:300]))

# --- no control ---

NC = "no control"
r = run({"login_refused": True})
check("the shared login is refused: FAIL control, every later check FAIL no control, exit 1",
      r.rc == 1 and r.verdicts() == "PASS FAIL FAIL FAIL FAIL FAIL" and all(NC in r.text(c) for c in CHECKS[2:]) and r.failed == 5, "rc %s, %s" % (r.rc, r.out[:400]))
r = run({"home_asks": True})
check("the Home page asks for a password with the login's cookie: FAIL control, the rest no control",
      r.rc == 1 and r.verdicts() == "PASS FAIL FAIL FAIL FAIL FAIL" and all(NC in r.text(c) for c in CHECKS[2:]), "rc %s, %s" % (r.rc, r.out[:300]))
check("no control: the exposure command did not run", r.rec == [])
r = run({"viewer_asks": True})
check("the dashboard viewer asks for a password with the login's cookie while Home opens: FAIL control, the rest no control",
      r.rc == 1 and r.verdicts() == "PASS FAIL FAIL FAIL FAIL FAIL" and "dashboard viewer" in r.detail and r.text("control") == "1" and all(NC in r.text(c) for c in CHECKS[2:]) and r.rec == [], "rc %s, %s" % (r.rc, r.out[:300]))
r = run({"status_basic_refused": True})
check("the status call with the shared account's Basic is refused: FAIL control, the rest no control",
      r.rc == 1 and r.verdicts() == "PASS FAIL FAIL FAIL FAIL FAIL" and "status call" in r.detail and r.text("control") == "1" and all(NC in r.text(c) for c in CHECKS[2:]), "rc %s, %s" % (r.rc, r.out[:300]))
r = run({"svg_basic_refused": True})
check("an attempt kind that does not sign the shared account in is no part of the control: FAIL control naming svg-basic, the rest no control",
      r.rc == 1 and r.verdicts() == "PASS FAIL FAIL FAIL FAIL FAIL" and "svg-basic" in r.detail and r.text("control") == "1" and all(NC in r.text(c) for c in CHECKS[2:]), "rc %s, %s" % (r.rc, r.out[:300]))
r = run({"gate_403": True})
check("the gate answers 403: FAIL gate, every later check FAIL no control, exit 1",
      r.rc == 1 and r.verdicts() == "FAIL FAIL FAIL FAIL FAIL FAIL" and all(NC in r.text(c) for c in CHECKS[1:]), "rc %s, %s" % (r.rc, r.out[:300]))
r = run(gate="")
check("no gate password: FAIL gate and no control, exit 1", r.rc == 1 and r.verdicts() == "FAIL FAIL FAIL FAIL FAIL FAIL", "rc %s, %s" % (r.rc, r.out[:300]))
r = run(use_server=False)
check("no answer from the demo: FAIL gate and no control, exit 1", r.rc == 1 and r.verdicts() == "FAIL FAIL FAIL FAIL FAIL FAIL", "rc %s, %s" % (r.rc, r.out[:300]))

# --- a proxy row reaches the instance ---

r = run({"leak_query": True})
check("a query row answered without the proxy's refusal: FAIL shipped-sign-in <name> screen-form-query, exit 1",
      r.rc == 1 and r.v("shipped-sign-in") == "FAIL" and "Admin screen-form-query" in r.detail, "rc %s, %s" % (r.rc, r.out[:300]))
for flag, row in (("leak_query_home", "viewer-form-query"), ("leak_post_home", "viewer-form-post")):
    r = run({flag: True})
    check("a Home page row answered without the proxy's refusal: FAIL shipped-sign-in <name> %s, shipped-change and shared-change too, exit 1" % row,
          r.rc == 1 and ("Admin " + row) in r.detail and r.v("shipped-change") == "FAIL" and r.v("shared-change") == "FAIL", "rc %s, %s" % (r.rc, r.out[:300]))
r = run({"leak_post": True})
check("a POST row answered without the proxy's refusal: FAIL shipped-sign-in <name> screen-form-post, exit 1",
      r.rc == 1 and r.v("shipped-sign-in") == "FAIL" and "Admin screen-form-post" in r.detail and r.v("shipped-change") == "FAIL", "rc %s, %s" % (r.rc, r.out[:300]))

# --- an answer that judges nothing ---

r = run({"busy_viewer": True})
check("a busy page (503) on a shipped account's viewer-basic is no refusal: FAIL shipped-sign-in <name> viewer-basic, exit 1",
      r.rc == 1 and r.verdicts() == "PASS PASS FAIL FAIL PASS PASS" and "Admin viewer-basic no answer" in r.detail, "rc %s, %s" % (r.rc, r.out[:300]))
r = run({"change_down": True})
check("a 502 to the change attempts that reach the instance is no refusal: FAIL shipped-change and shared-change, exit 1",
      r.rc == 1 and r.verdicts() == "PASS PASS PASS FAIL FAIL PASS" and "change /ocudocket/api/login no answer" in r.detail, "rc %s, %s" % (r.rc, r.out[:300]))

# --- the exposure check ---

r = run(exposure_rc=1)
check("the exposure command exits 1: FAIL exposure, exit 1", r.rc == 1 and r.verdicts() == "PASS PASS PASS PASS PASS FAIL" and r.failed == 1, "rc %s, %s" % (r.rc, r.verdicts()))
r = run(env_extra={"DEMO_RELEASE_TEST_EXPOSURE": "true"})
check("an exposure command that exits 0 and asks no probe is a FAIL exposure", r.rc == 1 and r.v("exposure") == "FAIL" and "no probes" in r.detail and r.text("exposure") == "1", "rc %s, %s" % (r.rc, r.out[:300]))
r = run(env_extra={"DEMO_RELEASE_TEST_EXPOSURE": os.path.join(SCRATCH, "missing-command")})
check("an exposure command that cannot run is a FAIL exposure", r.rc == 1 and r.v("exposure") == "FAIL")

# --- the gate guard (U-58) ---

r = run({"gate_off": True})
check("the gate is off (the screen answers with no cookie): FAIL gate the gate is off, every later check FAIL no control, failed=6, exit 1",
      r.rc == 1 and r.verdicts() == "FAIL FAIL FAIL FAIL FAIL FAIL" and r.text("gate") == "the gate is off" and all(r.text(c) == NC for c in CHECKS[1:]) and r.failed == 6, "rc %s, %s" % (r.rc, r.out[:400]))
check("the gate is off: nothing else is asked (one request, the guard's) and the exposure command did not run", len(r.state.log) == 1 and r.state.log[0]["path"] == SCREEN and r.rec == [], str([e["path"] for e in r.state.log]))
check("the gate is off: the detail file is written, empty, with mode 600", r.detail == "" and r.detail_mode == 0o600, "%r %s" % (r.detail, r.detail_mode))
r = run({"gate_off": True}, env_extra={"DEMO_GATE_PASSWORD": "wrong"})
check("the gate is off and the password is wrong: still FAIL gate the gate is off (the guard comes first)", r.text("gate") == "the gate is off")

# --- a FAIL line holds names and a count only ---

r = run({"accept": {("Admin", "api-basic"), ("IAM", "viewer-basic"), ("Admin", "svg-basic")}, "change_takes": {"IAM"}, "leak_post": True})
failing = [l for l in r.out.splitlines() if l.startswith("FAIL ")]
check("FAIL lines hold the check, account names and a count only: no attempt id, no problem word", failing and all(re.fullmatch(r"FAIL (shipped-sign-in|shipped-change|shared-change) [A-Za-z_]+(,[A-Za-z_]+)* [0-9]+", l) for l in failing) and not any(k in r.out for k in KINDS + ["answered", "no answer", "its own password"]), r.out[:500])
check("the detail file holds the check, account, attempt id and problem of every FAIL, mode 600", r.detail_mode == 0o600 and "shipped-sign-in Admin api-basic the status call answered 200" in r.detail and "shipped-sign-in IAM viewer-basic" in r.detail and "shipped-sign-in Admin screen-form-post answered 200, not a 404 from the proxy" in r.detail and "shipped-change IAM change-login the new password signs in" in r.detail, r.detail[:600])
check("the detail file's lines are all <check> <account> <attempt id> <problem> or <check> <problem>", all(re.fullmatch(r"(shipped-sign-in|shipped-change|shared-change|control|exposure) .+", l) for l in r.detail.splitlines()) and r.detail.endswith("\n"))
r = run()
check("a run with nothing failed leaves an empty detail file, mode 600", r.detail == "" and r.detail_mode == 0o600, "%r %s" % (r.detail, r.detail_mode))
folder = os.path.join(SCRATCH, "keep")
os.makedirs(folder, exist_ok=True)
old = os.path.join(folder, "release.detail")
with open(old, "w") as handle:
    handle.write("an earlier run")
os.chmod(old, 0o644)
r = run({"accept": {("Admin", "api-basic")}}, env_extra={"DEMO_RELEASE_DETAIL": old})
with open(old) as handle:
    text = handle.read()
check("an existing detail file is replaced and set to mode 600", text.startswith("shipped-sign-in Admin api-basic") and "earlier" not in text and stat.S_IMODE(os.stat(old).st_mode) == 0o600, "%r %s" % (text[:80], oct(stat.S_IMODE(os.stat(old).st_mode))))
r = run({"accept": {("Admin", "api-basic")}}, env_extra={"DEMO_RELEASE_DETAIL": os.path.join(SCRATCH, "no-such-folder", "release.detail")})
check("a detail file that cannot be written is said on standard error, and the output and the exit code do not change", r.rc == 1 and r.text("shipped-sign-in") == "Admin 1" and "detail file could not be written" in r.err and "no-such-folder" not in r.err, r.err[:200])
r = run({"accept": {("Admin", "api-basic")}}, env_extra={"DEMO_RELEASE_DETAIL": ""})
check("with DEMO_RELEASE_DETAIL empty no detail is written and the line still holds the names and the count", r.rc == 1 and r.text("shipped-sign-in") == "Admin 1" and r.err == "", r.err[:200])
r = run({"login_refused": True})
check("a failed control: FAIL control 1 in the output, its reason only in the detail file", r.text("control") == "1" and "control the shared account's login gave no token" in r.detail and "login" not in r.out.replace("sign-in", ""), "%s | %s" % (r.out[:200], r.detail))
r = run(exposure_rc=1)
check("an exposure FAIL holds its count only, and the problem is in the detail file", re.fullmatch(r"[0-9]+", r.text("exposure")) is not None and "the exposure check exited 1" in r.detail, "%s | %s" % (r.out[:200], r.detail))
text = open(os.path.join(ROOT, "demo", "release-test.py")).read()
check("the script's docstring says: on a FAIL run ./reset.sh on the host, and the detail goes to the owner through the Contest Planner", "run `./reset.sh` on the host" in text and "Contest Planner" in text and "DEMO_RELEASE_DETAIL" in text)

# --- usage ---

for label, args, kw in (("no address", [], {"url": ""}), ("two addresses", ["http://127.0.0.1:1"], {}), ("an unknown flag", ["--bogus"], {}),
                        ("a bad address", [], {"url": "ftp://127.0.0.1:1"}), ("an address with a path", [], {"url": "http://127.0.0.1:1/x"}),
                        ("no shipped value", [], {"shipped": None, "use_server": False}), ("an empty shipped value", [], {"shipped": "", "use_server": False}),
                        ("a shipped value that is not printable ASCII", [], {"shipped": "Abécd1", "use_server": False})):
    r = run(args=args, **kw)
    check("usage: %s exits 2 and prints no value" % label, r.rc == 2 and not any(s in r.out + r.err for s in all_secrets) and "usage:" in r.err and r.out == "", "rc %s, err %s" % (r.rc, r.err[:200]))

# --- no secret anywhere ---

leaks = []
for out, err, state in all_outputs:
    for s in all_secrets + sorted(state.new_passwords):
        if s in out or s in err:
            leaks.append(s[:3])
for text in all_details:
    for s in all_secrets:
        if s in text:
            leaks.append("detail " + s[:3])
check("no output of any case, and no detail file, holds the gate password or cookie, the shared password, the shipped value, a new password or a token", not leaks and any(all_details), str(leaks))
check("every case's output is check lines, failed= and nothing else",
      all(all(re.fullmatch(r"(PASS|FAIL) [a-z-]+( .*)?|failed=\d+", line) for line in out.splitlines()) for out, err, state in all_outputs))

sys.exit(1 if fails else 0)
PYEOF

python3 -I "$tmp/harness.py" "$root" "$tmp" 2>&1 | tee "$tmp/harness.out"
if [ "${PIPESTATUS[0]}" -ne 0 ]; then fails=$((fails + 1)); fi

# --- the script itself, as text ---

rt=demo/release-test.py
if [ -x "$rt" ] && head -n 1 "$rt" | grep -qx '#!/usr/bin/env python3' && python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$rt"; then pass "$rt is executable, starts with the python3 shebang and parses"; else fail "$rt's mode, shebang or syntax"; fi
if python3 -I -c 'import sys
mods = {l.split()[1].split(".")[0] for l in open(sys.argv[1]) if l.startswith(("import ", "from "))}
sys.exit(0 if mods <= {"base64", "importlib", "json", "os", "re", "secrets", "shlex", "string", "subprocess", "sys", "urllib"} else 1)' "$rt"; then pass "$rt imports the standard library only"; else fail "$rt imports a third-party module"; fi
if grep -q -- '"--more", os.path.join(HERE, "release-paths.txt")' "$rt"; then pass "$rt passes --more demo/release-paths.txt to the exposure check"; else fail "$rt does not pass --more"; fi

# --- demo/accounts-check.sh against a fake docker ---

ac=demo/accounts-check.sh
tree=$tmp/tree
mkdir -p "$tree/demo" "$tmp/fakebin"
cp "$ac" demo/session.sh "$tree/demo/"
cat > "$tmp/fakebin/docker" <<'EOS'
#!/bin/sh
# docker compose exec -T iris iris session IRIS -U <namespace>: records the session text and answers from sc.out or sys.out.
printf '%s\n' "$*" >> "$FAKE_DIR/calls"
env | grep -E '^(COMPOSE_FILE|COMPOSE_PROJECT_NAME|DEMO_VOLUME|OCUDOCKET_WEB_PORT)=' >> "$FAKE_DIR/env"
[ -f "$FAKE_DIR/docker-fails" ] && exit 1
case $* in
  *"exec -T iris iris session IRIS -U SC"*) cat > "$FAKE_DIR/sc.in"; cat "$FAKE_DIR/sc.out" 2>/dev/null ;;
  *"exec -T iris iris session IRIS -U %SYS"*) cat > "$FAKE_DIR/sys.in"; cat "$FAKE_DIR/sys.out" 2>/dev/null ;;
  *) exit 1 ;;
esac
exit 0
EOS
cat > "$tmp/fakebin/date" <<'EOS'
#!/bin/sh
echo called >> "$FAKE_DIR/date-called"
echo "Thu Jan  1 00:00:00 UTC 1970"
EOS
chmod +x "$tmp/fakebin/docker" "$tmp/fakebin/date"

accounts_run() { # <sc.out lines> <sys.out lines> [extra args]: runs the check; sets ac_out and ac_rc
  local sc=$1 sys=$2
  shift 2
  export FAKE_DIR=$tmp/fake
  rm -rf "$FAKE_DIR"
  mkdir -p "$FAKE_DIR"
  printf '%s' "$sc" > "$FAKE_DIR/sc.out"
  printf '%s' "$sys" > "$FAKE_DIR/sys.out"
  # shellcheck disable=SC2086
  ac_out=$(env -i PATH="$tmp/fakebin:/usr/bin:/bin" FAKE_DIR="$FAKE_DIR" ${AC_ENV:-} bash "$tree/demo/accounts-check.sh" "$@" 2>&1 </dev/null)
  ac_rc=$?
}
sc_ok=$'RES ended 2026-12-04T04:29:21Z 5000\n'
sys_ok=$'RES account Admin 4000\nRES account CSPSystem 5000\nRES account demo 4999\nRES done\n'

accounts_run "$sc_ok" "$sys_ok"
if [ "$ac_rc" -eq 0 ] && [ "$ac_out" = "PASS accounts 3 accounts, no password changed since 2026-12-04T04:29:21Z" ]; then pass "accounts-check: nothing changed passes, and a change in the same second as installEnded is not later"; else fail "accounts-check, nothing changed: rc $ac_rc, $ac_out"; fi
accounts_run "$sc_ok" $'RES account Admin 4000\nRES account IAM 5001\nRES account demo 4999\nRES done\n'
if [ "$ac_rc" -eq 1 ] && [ "$ac_out" = "FAIL accounts IAM password changed after the install" ]; then pass "accounts-check: one account a second after installEnded fails, naming it, and no other"; else fail "accounts-check, a change: rc $ac_rc, $ac_out"; fi
accounts_run "$sc_ok" $'RES account Admin 5001\nRES account IAM 5002\nRES done\n'
if [ "$ac_rc" -eq 1 ] && [ "$(printf '%s\n' "$ac_out" | grep -c '^FAIL accounts .* password changed after the install$')" = 2 ]; then pass "accounts-check: every account that changed is named"; else fail "accounts-check, two changes: rc $ac_rc, $ac_out"; fi
accounts_run $'RES ended none\n' "$sys_ok"
if [ "$ac_rc" -eq 1 ] && [ "$ac_out" = "FAIL accounts the install has not ended" ]; then pass "accounts-check: no installEnded fails with the install has not ended"; else fail "accounts-check, no installEnded: rc $ac_rc, $ac_out"; fi
accounts_run "" ""
if [ "$ac_rc" -eq 1 ] && [ "$ac_out" = "FAIL accounts the instance could not be read" ]; then pass "accounts-check: an instance that prints nothing fails with could not be read"; else fail "accounts-check, silent instance: rc $ac_rc, $ac_out"; fi
accounts_run "$sc_ok" $'RES account Admin 4000\n'
if [ "$ac_rc" -eq 1 ] && [ "$ac_out" = "FAIL accounts the instance could not be read" ]; then pass "accounts-check: an account list that does not end fails with could not be read"; else fail "accounts-check, a cut list: rc $ac_rc, $ac_out"; fi
accounts_run "$sc_ok" $'RES account Admin 4000\nRES account IAM missing\nRES done\n'
if [ "$ac_rc" -eq 1 ] && printf '%s\n' "$ac_out" | grep -q '^FAIL accounts IAM '; then pass "accounts-check: an account with no password time fails, naming it"; else fail "accounts-check, no time: rc $ac_rc, $ac_out"; fi
accounts_run $'RES ended x y\n' "$sys_ok"
if [ "$ac_rc" -eq 1 ] && [ "$ac_out" = "FAIL accounts the instance could not be read" ]; then pass "accounts-check: an installEnded that is not an instant fails with could not be read"; else fail "accounts-check, bad instant: rc $ac_rc, $ac_out"; fi
export FAKE_DIR=$tmp/fake
rm -rf "$FAKE_DIR"
mkdir -p "$FAKE_DIR"
: > "$FAKE_DIR/docker-fails"
ac_out=$(env -i PATH="$tmp/fakebin:/usr/bin:/bin" FAKE_DIR="$FAKE_DIR" bash "$tree/demo/accounts-check.sh" 2>&1 </dev/null)
ac_rc=$?
if [ "$ac_rc" -eq 1 ] && [ "$ac_out" = "FAIL accounts the instance could not be read" ]; then pass "accounts-check: a docker that fails gives could not be read"; else fail "accounts-check, docker fails: rc $ac_rc, $ac_out"; fi
accounts_run "$sc_ok" "$sys_ok" extra
if [ "$ac_rc" -eq 2 ] && [ ! -e "$FAKE_DIR/calls" ]; then pass "accounts-check: an argument is a usage error (exit 2) and asks nothing"; else fail "accounts-check, usage: rc $ac_rc"; fi
AC_ENV="COMPOSE_PROJECT_NAME=elsewhere COMPOSE_FILE=elsewhere.yml DEMO_VOLUME=elsewhere OCUDOCKET_WEB_PORT=1" accounts_run "$sc_ok" "$sys_ok"
if [ "$ac_rc" -eq 0 ] && [ ! -s "$FAKE_DIR/env" ]; then pass "accounts-check: docker compose gets no COMPOSE_FILE, COMPOSE_PROJECT_NAME, DEMO_VOLUME or OCUDOCKET_WEB_PORT from the caller"; else fail "accounts-check passes the caller's Compose settings on: rc $ac_rc, $(tr '\n' ' ' < "$FAKE_DIR/env" 2>/dev/null)"; fi
accounts_run "$sc_ok" "$sys_ok"
if [ "$ac_rc" -eq 0 ] && [ ! -e "$FAKE_DIR/date-called" ] && ! grep -vE '^[[:space:]]*#' "$ac" | grep -qE 'EPOCHSECONDS|EPOCHREALTIME|%\([^)]*\)T|(^|[^A-Za-z_])date([^A-Za-z_]|$)'; then pass "accounts-check: it calls no date and reads no shell clock (the host's clock decides nothing)"; else fail "accounts-check reads the host's clock: rc $ac_rc"; fi
texts=$(cat "$FAKE_DIR/sc.in" "$FAKE_DIR/sys.in")
if printf '%s\n' "$texts" | grep -qiE '(^|[[:space:]{])(s|set)[[:space:]]+\^|(^|[[:space:]{])(k|kill)([[:space:]]|$)|modify|%save|delete|\$zts|\$ztimestamp|\$h(orolog)?([^a-z]|$)'; then fail "an accounts-check session text sets, kills, modifies, saves, deletes or reads the clock"; else pass "the accounts-check session texts set, kill, modify, save and delete nothing, and read no clock (any letter case, short forms too)"; fi
if [ "$(grep -c 'iris session IRIS -U' "$FAKE_DIR/calls")" = 2 ] && grep -q 'compose exec -T iris iris session IRIS -U SC' "$FAKE_DIR/calls" && grep -q 'compose exec -T iris iris session IRIS -U %SYS' "$FAKE_DIR/calls"; then pass "accounts-check opens one session in SC and one in %SYS through docker compose exec -T iris"; else fail "accounts-check's docker calls: $(cat "$FAKE_DIR/calls")"; fi
if [ -x "$ac" ] && head -n 1 "$ac" | grep -qx '#!/usr/bin/env bash' && bash -n "$ac"; then pass "$ac is executable, starts with the bash shebang and parses"; else fail "$ac's mode, shebang or syntax"; fi
if grep -vE '^[[:space:]]*#' "$ac" | sed 's,2>/dev/null,,g' | grep -qE '(^|[^a-z])(sudo|ssh|scp|rsync)[[:space:]]|>[[:space:]]*[^&[:space:]]'; then fail "$ac writes a file or runs sudo, ssh, scp or rsync"; else pass "$ac writes no file and runs no sudo, ssh, scp or rsync"; fi

[ "$fails" -eq 0 ]
