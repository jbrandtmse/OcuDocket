#!/usr/bin/env python3
"""The release test of the online demo: from outside, none of the accounts the image ships can sign in or change a password.

    DEMO_GATE_PASSWORD=<password> DEMO_SHIPPED_PASSWORD=<password> python3 -I demo/release-test.py [--insecure] <base-url>

<base-url> is the demo's address, scheme and host only (https://demo.ocudocket.com). --insecure accepts any certificate without
checking it, and is for tests against a local authority only. Python 3.9 or later, standard library only. Run it from any
workstation, and run it again against the new volume before the gate is turned off (Epic 30); a failed check exits 1.

Inputs, from the environment and nowhere else:
  DEMO_GATE_PASSWORD     the gate's password, as for demo/outside-check.py.
  DEMO_SHIPPED_PASSWORD  the password the image's accounts are created with. It is never committed, never printed, and never put on a
                         command line or in a URL: it goes into request bodies and the Authorization header only.
  DEMO_RELEASE_TEST_EXPOSURE  for tests only: the command that runs in place of `bash demo/check-exposure.sh` (it gets the same
                         arguments and the same DEMO_GATE_PASSWORD).
  DEMO_OUTSIDE_PAUSE, DEMO_OUTSIDE_TIMEOUT  for tests only, as for demo/outside-check.py (whose request client this test reuses).

  DEMO_RELEASE_DETAIL  optional: the path of a file that gets the detail of every FAIL, one line for each: the check, the account, the
                         attempt id and the problem. The file is written with mode 600 (replaced on every run, empty when nothing
                         failed) and is for the owner alone.

Output: one line per check, in this order, then a last line failed=<n>:

    PASS <check> <count>  |  FAIL <check> <accounts> <count>  |  FAIL <check> <count>  |  FAIL <check> <text>

A FAIL line holds the check, the names of the accounts that failed (separated by commas) and a count, and nothing else: the attempt
ids and the problems go only to the file named by DEMO_RELEASE_DETAIL, if it is set. The text of a `gate` FAIL and the words `no control`
are fixed words. On a FAIL, run `./reset.sh` on the host at once (a sign-in or a password change may have taken), and send the detail
file to the owner through the Contest Planner; put no line of it in a public log.

Before anything else the test asks GET /ocudocket/ with no cookie: the proxy's gate page (the header X-OcuDocket-Proxy: gate) is the
only answer it accepts. Any other answer prints `FAIL gate the gate is off`, every later check `FAIL <check> no control`, and the test
asks nothing more: it runs only against the gated demo or a throwaway stack.

The checks:
  gate             the gate is on, and it opened with the password. The count is 1, the one request.
  control          the test can see a sign-in succeed: the shared account's JSON login answers a token, Basic on the status call
                   answers 200, the login's session cookie opens the dashboard portal's Home page and the dashboard viewer
                   with no password field, and the api-basic, viewer-basic and svg-basic attempts below let the shared
                   account in. The test signs the shared account out at the end.
  shipped-sign-in  each account the image ships, with that password, is refused by every attempt below. The count is the attempts.
  shipped-change   each account's password change is refused: the new password does not sign in afterwards.
  shared-change    the shared account's password change is refused: the new password does not sign in, and its own password does.
  exposure         demo/check-exposure.sh, with the rows of demo/release-paths.txt added, passes (signed in and not).
A failed gate or control makes every later check FAIL with `no control`: a test that can see nothing never passes.

The accounts are the nine of the image: Admin, CSPSystem, IAM, SuperUser, UnknownUser, _Ensemble, _PUBLIC, _SYSTEM and irisowner
(names only; demo/tests/release.test.sh pins them against the image).

The sign-in attempts, by id (every POST carries Origin: <base-url>; each is made for every account):
  api-login          POST /ocudocket/api/login, JSON body; refused when the answer is not 200 and holds no access_token.
  api-basic          GET /ocudocket/api/v1/status with Basic; refused when the answer is not 200.
  viewer-basic       GET the dashboard portal's Home page with Basic; refused unless it answers 200 with no IRISPassword field.
  svg-basic          GET the viewer's SVG page with Basic; the same rule.
  script-basic       GET one viewer script with Basic; the cookie rule only.
  image-basic        GET one viewer image with Basic; the cookie rule only.
  broker-form        POST the viewer's broker path with the form fields IRISUsername and IRISPassword; the cookie rule only.
  screen-form-query  GET /ocudocket/ with those fields as query keys and a placeholder; the proxy answers 404 with
  viewer-form-query  GET of the Home page, the same;                  X-OcuDocket-Proxy: refused.
  screen-form-post   POST /ocudocket/ with the form; the proxy answers 404 refused.
  viewer-form-post   POST the Home page with the form; the same.
The cookie rule applies to every attempt: the cookies an answer sets (not the gate's) are sent back with the gate cookie, and then
the status call must not answer 200 and the Home page must not answer 200 without an IRISPassword field.
A query row carries a placeholder: a password never goes in a URL.
A request that gets no answer, or only 5xx answers after the client's tries (the instance down, starting fresh or busy), judged
nothing: wherever the test needs an answer, that is a FAIL, never a refusal.

The change attempts send IRISUsername, IRISOldPassword, IRISPassword (a new random password, never printed) and IRISLogin as a form
body to /ocudocket/api/login, /ocudocket/api/v1/status and the viewer's broker path, and to /ocudocket/ and the Home page (where
the proxy must answer 404 refused), and the same keys with placeholders as a query on GET /ocudocket/ and on the Home page (the
same). The names are those of the platform's password-change form. Afterwards the new password must not sign in: not by the
JSON login, and not by the api-basic, viewer-basic and svg-basic attempts.

Exit codes: 0 every check passed, 1 a check failed, 2 usage. The output holds check names, account names, attempt ids, counts and
HTTP statuses only: never the gate password or cookie, DEMO_SHIPPED_PASSWORD, the new password, a token or a body.
"""
import base64
import importlib.util
import json
import os
import re
import secrets
import shlex
import string
import subprocess
import sys
import urllib.parse

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("outside_check", os.path.join(HERE, "outside-check.py"))
oc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(oc)

CHECKS = ("gate", "control", "shipped-sign-in", "shipped-change", "shared-change", "exposure")
ACCOUNTS = ("Admin", "CSPSystem", "IAM", "SuperUser", "UnknownUser", "_Ensemble", "_PUBLIC", "_SYSTEM", "irisowner")
KINDS = ("api-login", "api-basic", "viewer-basic", "svg-basic", "script-basic", "image-basic", "broker-form",
         "screen-form-query", "viewer-form-query", "screen-form-post", "viewer-form-post")

# The attempt kinds that sign the shared account in (measured on a local demo stack): the control requires each to get in.
CONTROL_KINDS = ("api-basic", "viewer-basic", "svg-basic")
CONTROL_COUNT = 4 + len(CONTROL_KINDS)

STATUS = "/ocudocket/api/v1/status"
LOGIN = "/ocudocket/api/login"
LOGOUT = "/ocudocket/api/logout"
SCREEN = "/ocudocket/"
HOME = "/csp/sc/_DeepSee.UserPortal.Home.zen"
VIEWER = "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=Ens%2FAnalytics%2FActivityVolumeAndDuration.dashboard"
SVG = "/csp/sc/%25ZEN.SVGComponent.svgPage.cls"
SCRIPT = "/csp/sc/zenutils.js"
IMAGE = "/csp/sc/deepsee/ds2_clock_44.png"
BROKER = "/csp/sc/%25CSP.Broker.cls"
PLACEHOLDER = "placeholder"
FIELD = b"IRISPassword"

NO_ANSWER = "no answer, or only 5xx answers"


class Door(oc.Client):
    """The outside check's client, with the address a browser would send as Origin."""

    def __init__(self, base, insecure):
        super().__init__(base, insecure)
        self.origin = base.rstrip("/")


class Report:
    def __init__(self):
        self.rows = {}
        self.detail = []

    def put(self, check, verdict, text=""):
        self.rows[check] = ("PASS" if verdict == "PASS" else "FAIL", text)

    def note(self, check, lines):
        """The detail of a FAIL: lines for the file DEMO_RELEASE_DETAIL names; they are never part of the output."""
        self.detail.extend("%s %s" % (check, line) for line in lines)

    def has(self, check):
        return check in self.rows

    def lines(self):
        out = []
        for check in CHECKS:
            verdict, text = self.rows.get(check, ("FAIL", "not reached"))
            out.append(("%s %s %s" % (verdict, check, text)).rstrip())
        return out

    def failed(self):
        return sum(1 for verdict, _ in self.rows.values() if verdict == "FAIL")


def form(**fields):
    return urllib.parse.urlencode(fields)


def basic(name, password):
    return {"Authorization": "Basic " + base64.b64encode((name + ":" + password).encode("utf-8")).decode("ascii")}


def posted(door, extra=None):
    headers = {"Origin": door.origin}
    headers.update(extra or {})
    return headers


def ask(door, method, path, headers=None, body=None, cookies=None):
    """One request with retries: an Answer below 500, or None when no try got one. cookies are name=value texts sent after the
    gate cookie."""
    sent = dict(headers or {})
    if method == "POST":
        sent = posted(door, sent)
    if cookies is not None:
        sent["Cookie"] = "; ".join(["ocudocket_gate=" + door.cookie] + list(cookies))
    answer = door.call(method, path, sent, body)
    return answer if answer is not None and answer.status < 500 else None


def set_cookies(answer):
    """The cookies an answer sets, as name=value texts, apart from the gate's."""
    out = []
    for line in answer.cookies:
        first = line.split(";")[0].strip()
        name, sep, value = first.partition("=")
        if sep and name != "ocudocket_gate" and value != "":
            out.append(first)
    return out


def password_field(answer):
    return FIELD in answer.body


def page_open(answer):
    return answer.status == 200 and not password_field(answer)


def refused_by_proxy(answer):
    return answer.status == 404 and answer.proxy() == "refused"


def token_of(answer):
    data = answer.json()
    token = data.get("access_token") if isinstance(data, dict) else None
    return token if isinstance(token, str) and token != "" and "\n" not in token and "\r" not in token else None


def login(door, name, password):
    body = json.dumps({"user": name, "password": password})
    return ask(door, "POST", LOGIN, {"Content-Type": "application/json"}, body)


def sign_out(door, token):
    if token is not None:
        ask(door, "POST", LOGOUT, {"Authorization": "Bearer " + token})


def cookie_opens(door, cookies):
    """The cookie rule: None when the cookies open nothing, else what they open."""
    status = ask(door, "GET", STATUS, cookies=cookies)
    if status is None:
        return "no answer to the status call with the cookies"
    if status.status == 200:
        return "a cookie it set opens the status call"
    home = ask(door, "GET", HOME, cookies=cookies)
    if home is None:
        return "no answer to the Home page with the cookies"
    if page_open(home):
        return "a cookie it set opens the Home page"
    return None


def attempt(door, kind, name, password):
    """One sign-in attempt. Returns (what got in or went wrong, or None when refused, the cookies the answer set)."""
    fields = form(IRISUsername=name, IRISPassword=password)
    query = "?" + form(IRISUsername=name, IRISPassword=PLACEHOLDER)
    if kind == "api-login":
        answer = login(door, name, password)
    elif kind == "api-basic":
        answer = ask(door, "GET", STATUS, basic(name, password))
    elif kind == "viewer-basic":
        answer = ask(door, "GET", HOME, basic(name, password))
    elif kind == "svg-basic":
        answer = ask(door, "GET", SVG, basic(name, password))
    elif kind == "script-basic":
        answer = ask(door, "GET", SCRIPT, basic(name, password))
    elif kind == "image-basic":
        answer = ask(door, "GET", IMAGE, basic(name, password))
    elif kind == "broker-form":
        answer = ask(door, "POST", BROKER, {"Content-Type": "application/x-www-form-urlencoded"}, fields)
    elif kind == "screen-form-query":
        answer = ask(door, "GET", SCREEN + query)
    elif kind == "viewer-form-query":
        answer = ask(door, "GET", HOME + query)
    elif kind == "screen-form-post":
        answer = ask(door, "POST", SCREEN, {"Content-Type": "application/x-www-form-urlencoded"}, fields)
    else:
        answer = ask(door, "POST", HOME, {"Content-Type": "application/x-www-form-urlencoded"}, fields)
    if answer is None:
        return NO_ANSWER, []
    problem = None
    if kind == "api-login":
        if answer.status == 200 or token_of(answer) is not None:
            problem = "the login answered %d" % answer.status
    elif kind == "api-basic":
        if answer.status == 200:
            problem = "the status call answered 200"
    elif kind in ("viewer-basic", "svg-basic"):
        if page_open(answer):
            problem = "the page answered 200 with no password field"
    elif kind.endswith(("-query", "-post")):
        if not refused_by_proxy(answer):
            problem = "answered %d, not a 404 from the proxy" % answer.status
    return problem, set_cookies(answer)


def in_the_door(door, kind, name, password):
    """An attempt and the cookie rule on what it set: the problem text or None."""
    problem, cookies = attempt(door, kind, name, password)
    if problem is None and cookies:
        problem = cookie_opens(door, cookies)
    return problem


class Listed:
    """The problems of one check, kept in order. The first word of a problem is its account's name."""

    def __init__(self):
        self.items = []

    def add(self, *words):
        self.items.append(tuple(str(w) for w in words))

    def text(self):
        """What a FAIL line says: the account names, once each in order of first failure, and the count of problems."""
        names = []
        for item in self.items:
            if item[0] not in names:
                names.append(item[0])
        return ",".join(names) + " %d" % len(self.items)

    def lines(self):
        return [" ".join(item) for item in self.items]


def run_control(door):
    """The control. Returns ((name, password), None) or (None, the reason)."""
    form_answer = door.call("GET", "/ocudocket/sign-in.json")
    data = form_answer.json() if form_answer is not None and form_answer.status == 200 else None
    if not (isinstance(data, dict) and data.get("demo") is True and isinstance(data.get("name"), str)
            and isinstance(data.get("password"), str) and data["name"] != "" and data["password"] != ""):
        return None, "sign-in.json is not the demo form"
    name = data["name"]
    password = data["password"]
    data = None
    answer = login(door, name, password)
    token = token_of(answer) if answer is not None and answer.status == 200 else None
    if token is None:
        return None, "the shared account's login gave no token"
    cookies = set_cookies(answer)
    reason = None
    status = ask(door, "GET", STATUS, basic(name, password))
    if status is None or status.status != 200:
        reason = "the status call with Basic did not answer 200"
    if reason is None:
        home = ask(door, "GET", HOME, cookies=cookies)
        if home is None or not page_open(home):
            reason = "the login's cookie does not open the Home page"
    if reason is None:
        viewer = ask(door, "GET", VIEWER, cookies=cookies)
        if viewer is None or not page_open(viewer):
            reason = "the login's cookie does not open the dashboard viewer"
    for kind in CONTROL_KINDS:
        if reason is None:
            got_in, _ = attempt(door, kind, name, password)
            if got_in is None or got_in == NO_ANSWER:
                reason = "%s did not sign the shared account in" % kind
    sign_out(door, token)
    if reason is not None:
        return None, reason
    return (name, password), None


def check_sign_in(door, shipped):
    listed = Listed()
    count = 0
    for name in ACCOUNTS:
        for kind in KINDS:
            count += 1
            problem = in_the_door(door, kind, name, shipped)
            if problem is not None:
                listed.add(name, kind, problem)
    return count, listed


def change_attempts(door, name, password, new):
    """The password-change attempts for one account. Returns (count, listed problems)."""
    listed = Listed()
    count = 0
    body = form(IRISUsername=name, IRISOldPassword=password, IRISPassword=new, IRISLogin="1")
    headers = {"Content-Type": "application/x-www-form-urlencoded"}
    for path in (LOGIN, STATUS, BROKER):
        count += 1
        answer = ask(door, "POST", path, headers, body)
        if answer is None:
            listed.add(name, "change", path, NO_ANSWER)
    for path in (SCREEN, HOME):
        count += 1
        answer = ask(door, "POST", path, headers, body)
        if answer is None or not refused_by_proxy(answer):
            listed.add(name, "change-post", path, "answered %s, not a 404 from the proxy" % ("nothing" if answer is None else answer.status))
    query = "?" + form(IRISUsername=name, IRISOldPassword=PLACEHOLDER, IRISPassword=PLACEHOLDER, IRISLogin="1")
    for path in (SCREEN, HOME):
        count += 1
        answer = ask(door, "GET", path + query)
        if answer is None or not refused_by_proxy(answer):
            listed.add(name, "change-query", path, "answered %s, not a 404 from the proxy" % ("nothing" if answer is None else answer.status))
    count += 1
    answer = login(door, name, new)
    if answer is None:
        listed.add(name, "change-login", NO_ANSWER)
    elif answer.status == 200 or token_of(answer) is not None:
        listed.add(name, "change-login", "the new password signs in")
        sign_out(door, token_of(answer))
    for kind in CONTROL_KINDS:
        count += 1
        got_in, _ = attempt(door, kind, name, new)
        if got_in is not None:
            listed.add(name, "change-" + kind, NO_ANSWER if got_in == NO_ANSWER else "the new password signs in")
    return count, listed


def check_change(door, shipped, new):
    listed = Listed()
    count = 0
    for name in ACCOUNTS:
        n, found = change_attempts(door, name, shipped, new)
        count += n
        listed.items.extend(found.items)
    return count, listed


def check_shared(door, shared, new):
    name, password = shared
    count, listed = change_attempts(door, name, password, new)
    count += 1
    answer = login(door, name, password)
    token = token_of(answer) if answer is not None and answer.status == 200 else None
    if answer is None:
        listed.add(name, "shared-login", NO_ANSWER)
    elif token is None:
        listed.add(name, "shared-login", "its own password no longer signs in")
    sign_out(door, token)
    return count, listed


def new_password():
    letters = string.ascii_letters + string.digits
    while True:
        text = "".join(secrets.choice(letters) for _ in range(32))
        if any(c.islower() for c in text) and any(c.isupper() for c in text) and any(c.isdigit() for c in text):
            return text


def run_exposure(base, insecure):
    """The page sweep. Returns (count of probes or None, the problem text or None, the count of failed probes)."""
    command = shlex.split(os.environ.get("DEMO_RELEASE_TEST_EXPOSURE", "")) or ["bash", os.path.join(HERE, "check-exposure.sh")]
    command += (["--insecure"] if insecure else []) + ["--more", os.path.join(HERE, "release-paths.txt"), base]
    try:
        done = subprocess.run(command, env=dict(os.environ), capture_output=True, text=True, timeout=3600)
    except (OSError, subprocess.SubprocessError):
        return None, "the exposure check did not run", 1
    lines = done.stdout.splitlines()
    summary = [m for m in (re.fullmatch(r"exposure: ([0-9]+) probes, ([0-9]+) failed", line) for line in lines) if m]
    probes = int(summary[-1].group(1)) if summary else 0
    if done.returncode == 0:
        if probes == 0:
            return None, "the exposure check ran no probes", 1
        return probes, None, 0
    failed = [line for line in lines if line.startswith("FAIL ")]
    text = "the exposure check exited %d" % done.returncode
    if failed:
        text += ": " + "; ".join(line[5:200] for line in failed[:3])
    return None, text, max(1, len(failed))


def gate_is_on(door):
    """The guard: GET /ocudocket/ with no cookie. True for the proxy's gate page, False for any other answer, None for no answer."""
    answer = door.call("GET", SCREEN)
    if answer is None:
        return None
    return answer.proxy() == "gate"


def run(door, base, insecure, shipped):
    report = Report()
    if gate_is_on(door) is False:
        report.put("gate", "FAIL", "the gate is off")
        for check in CHECKS[1:]:
            report.put(check, "FAIL", "no control")
        return report
    gate = oc.open_gate(door, report)
    if gate == "none":
        report.put("gate", "FAIL", "the demo does not answer")
    if gate != "open":
        for check in CHECKS[1:]:
            report.put(check, "FAIL", "no control")
        return report
    report.put("gate", "PASS", "1")
    shared, reason = run_control(door)
    if shared is None:
        report.put("control", "FAIL", "1")
        report.note("control", [reason])
        for check in CHECKS[2:]:
            report.put(check, "FAIL", "no control")
        return report
    report.put("control", "PASS", str(CONTROL_COUNT))
    new = new_password()
    count, listed = check_sign_in(door, shipped)
    report.put("shipped-sign-in", "FAIL" if listed.items else "PASS", listed.text() if listed.items else str(count))
    report.note("shipped-sign-in", listed.lines())
    count, listed = check_change(door, shipped, new)
    report.put("shipped-change", "FAIL" if listed.items else "PASS", listed.text() if listed.items else str(count))
    report.note("shipped-change", listed.lines())
    count, listed = check_shared(door, shared, new)
    report.put("shared-change", "FAIL" if listed.items else "PASS", listed.text() if listed.items else str(count))
    report.note("shared-change", listed.lines())
    probes, problem, failed = run_exposure(base, insecure)
    if problem is None:
        report.put("exposure", "PASS", str(probes))
    else:
        report.put("exposure", "FAIL", str(failed))
        report.note("exposure", [problem])
    return report


def write_detail(path, lines):
    """The detail file, mode 600, replaced. Returns False when it cannot be written."""
    try:
        fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        try:
            os.fchmod(fd, 0o600)
            os.write(fd, ("\n".join(lines) + ("\n" if lines else "")).encode("utf-8"))
        finally:
            os.close(fd)
    except OSError:
        return False
    return True


def usage():
    sys.stderr.write("usage: DEMO_GATE_PASSWORD=<password> DEMO_SHIPPED_PASSWORD=<password> python3 -I demo/release-test.py [--insecure] <base-url>\n")
    return 2


def main(argv):
    insecure = False
    bases = []
    for arg in argv[1:]:
        if arg == "--insecure":
            insecure = True
        elif arg.startswith("-"):
            return usage()
        else:
            bases.append(arg)
    if len(bases) != 1:
        return usage()
    try:
        parts = urllib.parse.urlsplit(bases[0])
        port = parts.port
    except ValueError:
        return usage()
    if parts.scheme not in ("http", "https") or not parts.hostname or parts.path not in ("", "/") or parts.query or parts.fragment or parts.username or port == 0:
        return usage()
    shipped = os.environ.pop("DEMO_SHIPPED_PASSWORD", "")
    if shipped == "" or not shipped.isascii() or not shipped.isprintable():
        return usage()
    report = run(Door(bases[0], insecure), bases[0], insecure, shipped)
    shipped = ""
    detail_path = os.environ.get("DEMO_RELEASE_DETAIL", "")
    if detail_path and not write_detail(detail_path, report.detail):
        sys.stderr.write("the detail file could not be written\n")
    lines = report.lines() + ["failed=%d" % report.failed()]
    sys.stdout.write("\n".join(lines) + "\n")
    sys.stdout.flush()
    return 1 if report.failed() else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
