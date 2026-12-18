#!/usr/bin/env python3
"""Many presses at the same moment on the online demo: at least three, each from its own sign-in, released together.

    DEMO_GATE_PASSWORD=<password> [DEMO_PRESSES_ROWS=<command>] python3 -I demo/presses.py [--insecure] [--count N] <base-url>

<base-url> is the demo's address, scheme and host only (https://demo.ocudocket.com). --insecure accepts any certificate without
checking it, and is for tests against a local authority only. --count N is the number of presses, 3 or more (6 when absent).
Python 3.9 or later, standard library only. Run it against the gated demo or a throwaway stack only: it applies the decisions, and
the demo starts fresh again 10 minutes after the last change (on a stack, run ./reset.sh at once).

Inputs, from the environment and nowhere else:
  DEMO_GATE_PASSWORD  the gate's password, as for demo/outside-check.py (whose client this tool loads by path). Never printed.
  DEMO_PRESSES_ROWS   optional: a command, split into words, that prints the purchase order lines' statuses as `ROWS <status> <n>`
                      lines (`bash demo/press-rows.sh` in the folder that holds demo/; over ssh from a workstation, the caller's
                      own command). It is run before and after the presses. When it is absent, `rows` prints SKIP.

What it does. It opens the gate, signs in once to read the state, and requires that nothing is due (startsFreshAt null) and that at
least two decisions are open, `stop-buying__all` among them; otherwise `FAIL fresh`. It reads the options of `stop-buying__all` and of
the first other open decision. The presses go round and round over the two: stop-buying gets at least 3, its option `cancel` with the
amount it shows, and the other decision its recommended option with that option's amount. Each press has its own client and its own
token sign-in with sign-in.json. The presses wait on a barrier, then each POSTs /ocudocket/api/v1/decisions/<uid>/approve once, with no
second try, and the tool waits for every answer.

The checks, in order, each `PASS <check> [<count>]` or `FAIL <check> <text>`:
  gate      the gate opened.
  fresh     nothing is due and the decisions above are open.
  outcomes  every answer is 200 applied, 200 failed, 409 not-open or 409 changes-stopped, with at most one 200 for each decision. A
            409 not-ready (the demo had not finished its restart: wait, then run again), 503 no-outcome, any other 5xx, any other
            status and no answer are each a FAIL.
  log       the decision log gained as many entries as there were 200 answers, one for each decision that was answered 200.
  list      each decision answered `applied` has left the list of open decisions.
  stopped   changesStopped is false after the presses.
  rows      with DEMO_PRESSES_ROWS: the change in the `Cancelled` lines (the status in any letter case) is 0 when no stop-buying press applied, and, when one applied, is
            the figure stop-buying.stoppable.lines of expected/ (demo/expected-count.py reads it), with every other status falling by
            the same total in all and none rising: the rows are all before or all after. SKIP without DEMO_PRESSES_ROWS.
Then RESULT presses count=<N> applied=<a> failed=<f> refused=<r> spread_ms=<n> and failed=<n>. spread_ms is the milliseconds between
the first and the last press to leave the barrier, each timed just before it opens its own connection and sends its request (on
https the connection's handshake comes after that time).

Exit codes: 0 every check passed, 1 a check failed, 2 usage. The output holds check names, counts, statuses, outcome words and
milliseconds: never a secret, a token, an answer's body or a decision's text.
"""
import importlib.util
import json
import os
import re
import shlex
import subprocess
import sys
import threading
import time
import urllib.parse

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))


def load(name, file):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, file))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


oc = load("outside_check", "outside-check.py")
expected = load("expected_count", "expected-count.py")

CHECKS = ("gate", "fresh", "outcomes", "log", "list", "stopped", "rows")
STATUS = "/ocudocket/api/v1/status"
DECISIONS = "/ocudocket/api/v1/decisions"
LOG = "/ocudocket/api/v1/log"
STOP_BUYING = "stop-buying__all"
MIN_COUNT = 3
DEFAULT_COUNT = 6
MIN_STOP_BUYING = 3
PRESS_TIMEOUT = 90
ROWS_TIMEOUT = 120
ROWS_LINE = re.compile(r"ROWS ([A-Za-z][A-Za-z0-9 _-]{0,40}|-) ([0-9]{1,9})")


class Door(oc.Client):
    """The outside check's client with the address a browser would send as Origin on a POST, and a longer wait for a press."""

    def __init__(self, base, insecure):
        super().__init__(base, insecure)
        self.origin = base.rstrip("/")
        self.timeout = oc.whole_seconds("DEMO_OUTSIDE_TIMEOUT", PRESS_TIMEOUT, 1)

    def once(self, method, path, headers=None, body=None):
        sent = dict(headers or {})
        if method == "POST":
            sent.setdefault("Origin", self.origin)
        return super().once(method, path, sent, body)


class Report(oc.Report):
    """The outside check's report over this tool's checks: a check never reached is a FAIL, and failed() counts the FAIL lines."""

    def lines(self):
        out = []
        for check in CHECKS:
            verdict, text = self.rows.get(check, ("FAIL", "not reached"))
            out.append(("%s %s %s" % (verdict, check, text)).rstrip())
        return out

    def failed(self):
        return sum(1 for verdict, _ in self.rows.values() if verdict == "FAIL")


def bearer(token):
    return {"Authorization": "Bearer " + token}


def sign_in(base, insecure, cookie):
    """A client with the gate cookie and a token of its own. Returns (client, token) or (client, None)."""
    client = Door(base, insecure)
    client.cookie = cookie
    token = oc.check_sign_in(client, oc.Report())
    return client, token


def read(client, token, path):
    """The `data` of a read call, or None. A read is tried again on a 5xx by the client's own loop."""
    answer = client.call("GET", path, bearer(token))
    body = answer.json() if answer is not None and answer.status == 200 else None
    return (body.get("data"), body) if isinstance(body, dict) else (None, None)


def amount_of(option):
    amount = option.get("amount") if isinstance(option, dict) else None
    value = amount.get("value") if isinstance(amount, dict) else None
    return value if isinstance(value, str) and re.fullmatch(r"[0-9]+\.[0-9]{2}", value) else None


def plan_for(client, token, uid, want_cancel):
    """(optionId, amountShown) for one decision: `cancel` for stop-buying, else the recommended option. None when unreadable."""
    data, _ = read(client, token, DECISIONS + "/" + uid)
    options = data.get("options") if isinstance(data, dict) else None
    if not isinstance(options, list) or data.get("state") != "open":
        return None
    for option in options:
        if not isinstance(option, dict) or not isinstance(option.get("id"), str):
            continue
        if want_cancel and option["id"] == "cancel":
            return option["id"], amount_of(option)
        if not want_cancel and "recommended" in (option.get("labels") or []):
            return option["id"], amount_of(option)
    return None


def spread(count, others):
    """The uids of `count` presses in order: stop-buying and the other decision round and round, stop-buying at least 3 times."""
    stop = max(MIN_STOP_BUYING, (count + 1) // 2) if others else count
    other = count - stop
    order = []
    while stop or other:
        if stop:
            order.append(STOP_BUYING)
            stop -= 1
        if other:
            order.append(others[0])
            other -= 1
    return order


def parse_rows(text):
    """{status: count} from the ROWS lines of a command's output, or None when there is no such line."""
    found = {}
    for line in text.splitlines():
        m = ROWS_LINE.fullmatch(line.strip())
        if m:
            found[m.group(1)] = found.get(m.group(1), 0) + int(m.group(2))
    return found or None


def read_rows(command):
    try:
        done = subprocess.run(command, env={k: v for k, v in os.environ.items() if k != "DEMO_GATE_PASSWORD"}, capture_output=True, text=True,
                              timeout=ROWS_TIMEOUT, stdin=subprocess.DEVNULL)
    except (OSError, subprocess.SubprocessError):
        return None
    return parse_rows(done.stdout) if done.returncode == 0 else None


class Press(threading.Thread):
    def __init__(self, base, insecure, cookie, uid, option, amount, barrier, marks):
        super().__init__(daemon=True)
        self.base, self.insecure, self.cookie = base, insecure, cookie
        self.uid, self.option, self.amount = uid, option, amount
        self.barrier, self.marks = barrier, marks
        self.answer = None
        self.signed_in = False

    def run(self):
        try:
            client, token = sign_in(self.base, self.insecure, self.cookie)
        except Exception:
            client, token = None, None
        self.signed_in = token is not None
        try:
            self.barrier.wait(timeout=120)
        except threading.BrokenBarrierError:
            if token is not None:
                client.once("POST", "/ocudocket/api/logout", bearer(token))
            return
        if token is None:
            return
        body = json.dumps({"optionId": self.option, "amountShown": self.amount})
        self.marks.append(time.monotonic())
        self.answer = client.once("POST", "%s/%s/approve" % (DECISIONS, self.uid), {"Content-Type": "application/json", **bearer(token)}, body)
        client.once("POST", "/ocudocket/api/logout", bearer(token))


def classify(answer):
    """(kind, word): kind is 200, 409 or bad; word is the outcome or the code."""
    if answer is None:
        return "bad", "no-answer"
    body = answer.json()
    data = body.get("data") if isinstance(body, dict) else None
    if answer.status == 200 and isinstance(data, dict) and data.get("outcome") in ("applied", "failed"):
        return "200", data["outcome"]
    code = body.get("code") if isinstance(body, dict) else None
    if answer.status == 409 and code in ("not-open", "changes-stopped"):
        return "409", code
    if answer.status == 503 and code == "no-outcome":
        return "bad", "no-outcome"
    if answer.status == 409 and code == "not-ready":
        # The demo had not finished its restart (OcuDocket.Core.SavedCopy IsReady() was 0): nothing was pressed. A FAIL that says so.
        return "bad", "not-ready"
    return "bad", "status-%d" % answer.status


def run(base, insecure, count, rows_command):
    report = Report()
    door = Door(base, insecure)
    scratch = oc.Report()
    state = oc.open_gate(door, scratch)
    if state != "open":
        report.put("gate", "FAIL", scratch.rows.get("gate", ("", "the demo did not answer"))[1] or "the demo did not answer")
        for check in CHECKS[1:]:
            report.put(check, "FAIL", "no control")
        return report, None
    report.put("gate", "PASS", "1")
    cookie = door.cookie

    reader, token = sign_in(base, insecure, cookie)

    def fresh(text):
        if token is not None:
            reader.once("POST", "/ocudocket/api/logout", bearer(token))
        report.put("fresh", "FAIL", text)
        for check in CHECKS[2:]:
            report.put(check, "FAIL", "no control")
        return report, None

    if token is None:
        return fresh("no sign-in")
    status, envelope = read(reader, token, STATUS)
    listing, _ = read(reader, token, DECISIONS)
    log_before, _ = read(reader, token, LOG)
    if not isinstance(status, dict) or status.get("startsFreshAt", "x") is not None or not isinstance(listing, dict) or not isinstance(log_before, list):
        return fresh("something is due, or the state could not be read")
    groups = listing.get("groups") if isinstance(listing.get("groups"), list) else []
    open_uids = [d.get("uid") for g in groups if isinstance(g, dict) for d in (g.get("decisions") or []) if isinstance(d, dict) and d.get("state") == "open"]
    others = [u for u in open_uids if isinstance(u, str) and u != STOP_BUYING]
    if STOP_BUYING not in open_uids or not others:
        return fresh("stop-buying and one more decision are not both open")
    stop_plan = plan_for(reader, token, STOP_BUYING, True)
    other_plan = plan_for(reader, token, others[0], False)
    if stop_plan is None or other_plan is None:
        return fresh("the options could not be read")
    reader.once("POST", "/ocudocket/api/logout", bearer(token))
    report.put("fresh", "PASS", "%d open" % len(open_uids))
    before_ids = {e.get("id") for e in log_before if isinstance(e, dict)}
    plans = {STOP_BUYING: stop_plan, others[0]: other_plan}
    rows_before = read_rows(rows_command) if rows_command else None

    order = spread(count, others)
    barrier = threading.Barrier(count)
    marks = []
    presses = [Press(base, insecure, cookie, uid, plans[uid][0], plans[uid][1], barrier, marks) for uid in order]
    for press in presses:
        press.start()
    for press in presses:
        press.join(timeout=PRESS_TIMEOUT * 2 + 150)
    spread_ms = int(round((max(marks) - min(marks)) * 1000)) if marks else 0

    applied = failed = refused = 0
    bad = []
    wins = {}
    for press in presses:
        kind, word = classify(press.answer) if press.signed_in else ("bad", "no-sign-in")
        if kind == "200":
            wins[press.uid] = wins.get(press.uid, 0) + 1
            if word == "applied":
                applied += 1
            else:
                failed += 1
        elif kind == "409":
            refused += 1
        else:
            bad.append(word)
    doubles = sorted(uid for uid, n in wins.items() if n > 1)
    if bad:
        report.put("outcomes", "FAIL", "%d answers outside the four: %s" % (len(bad), ", ".join(sorted(set(bad)))))
    elif doubles:
        report.put("outcomes", "FAIL", "%d decisions answered 200 more than once" % len(doubles))
    else:
        report.put("outcomes", "PASS", "%d answers" % count)

    reader2, token_after = sign_in(base, insecure, cookie)
    after_status = after_list = after_log = None
    if token_after is not None:
        after_status, _ = read(reader2, token_after, STATUS)
        after_list, _ = read(reader2, token_after, DECISIONS)
        after_log, _ = read(reader2, token_after, LOG)
        reader2.once("POST", "/ocudocket/api/logout", bearer(token_after))
    won = [press.uid for press in presses if press.answer is not None and classify(press.answer) == ("200", "applied")]
    if not isinstance(after_log, list):
        report.put("log", "FAIL", "the log could not be read")
    else:
        new = [e for e in after_log if isinstance(e, dict) and e.get("id") not in before_ids]
        mine = [e.get("decision") for e in new]
        if len(new) != sum(wins.values()) or any(mine.count(uid) != 1 for uid in set(won)):
            report.put("log", "FAIL", "%d new entries for %d answers of 200" % (len(new), sum(wins.values())))
        else:
            report.put("log", "PASS", str(len(new)))
    if not isinstance(after_list, dict):
        report.put("list", "FAIL", "the list could not be read")
    else:
        still = {d.get("uid") for g in (after_list.get("groups") or []) if isinstance(g, dict) for d in (g.get("decisions") or []) if isinstance(d, dict)}
        listed = [uid for uid in set(won) if uid in still]
        report.put("list", "FAIL" if listed else "PASS", "%d applied decisions still listed" % len(listed) if listed else str(len(set(won))))
    if not isinstance(after_status, dict) or after_status.get("changesStopped") is not False:
        report.put("stopped", "FAIL", "changes are stopped, or the state could not be read")
    else:
        report.put("stopped", "PASS")

    if not rows_command:
        report.put("rows", "SKIP", "DEMO_PRESSES_ROWS is not set")
    else:
        rows_after = read_rows(rows_command)
        report.put("rows", *rows_verdict(rows_before, rows_after, STOP_BUYING in won, envelope))
    result = "RESULT presses count=%d applied=%d failed=%d refused=%d spread_ms=%d" % (count, applied, failed, refused, spread_ms)
    return report, result


CANCELLED = "CANCELLED"


def fold(rows):
    """The rows with each status in capitals, the counts of statuses that differ only in case added together."""
    out = {}
    for name, n in rows.items():
        out[name.upper()] = out.get(name.upper(), 0) + n
    return out


def rows_verdict(before, after, stop_applied, envelope):
    """(verdict, text): the rows are all before or all after."""
    if before is None or after is None:
        return "FAIL", "the rows could not be read"
    # The read groups the statuses in capitals (CANCELLED for the stored Cancelled); the comparison is by letters, whatever their case.
    before = fold(before)
    after = fold(after)
    names = set(before) | set(after)
    change = {n: after.get(n, 0) - before.get(n, 0) for n in names}
    cancelled = change.get(CANCELLED, 0)
    if not stop_applied:
        moved = sum(abs(v) for v in change.values())
        return ("PASS", "0 changed") if moved == 0 else ("FAIL", "%d lines changed with no stop-buying press applied" % moved)
    want = None
    try:
        dataset, as_of = envelope.get("dataset"), envelope.get("asOf")
        want = expected.figure(os.path.dirname(HERE), dataset, as_of, "stop-buying", "stop-buying.stoppable.lines")
    except (expected.NoExpected, ValueError, AttributeError):
        want = None
    if not isinstance(want, int) or isinstance(want, bool):
        return "FAIL", "the expected number of lines is not known"
    others = [v for n, v in change.items() if n != CANCELLED]
    if cancelled != want:
        return "FAIL", "%d lines canceled, expected %d" % (cancelled, want)
    if any(v > 0 for v in others) or -sum(others) != want:
        return "FAIL", "the other statuses fell by %d, expected %d" % (-sum(others), want)
    return "PASS", "%d changed" % want


def usage():
    sys.stderr.write("usage: DEMO_GATE_PASSWORD=<password> [DEMO_PRESSES_ROWS=<command>] python3 -I demo/presses.py [--insecure] [--count N] <base-url>\n")
    return 2


def main(argv):
    insecure = False
    count = DEFAULT_COUNT
    bases = []
    i = 1
    while i < len(argv):
        arg = argv[i]
        i += 1
        if arg == "--insecure":
            insecure = True
        elif arg == "--count":
            if i >= len(argv) or re.fullmatch(r"[0-9]{1,3}", argv[i]) is None:
                return usage()
            count = int(argv[i])
            i += 1
        elif arg.startswith("-"):
            return usage()
        else:
            bases.append(arg)
    if len(bases) != 1 or count < MIN_COUNT or count > 200:
        return usage()
    try:
        parts = urllib.parse.urlsplit(bases[0])
        port = parts.port
    except ValueError:
        return usage()
    if parts.scheme not in ("http", "https") or not parts.hostname or parts.path not in ("", "/") or parts.query or parts.fragment or parts.username or port == 0:
        return usage()
    try:
        command = shlex.split(os.environ.get("DEMO_PRESSES_ROWS", ""))
    except ValueError:
        return usage()
    report, result = run(bases[0], insecure, count, command)
    lines = report.lines()
    if result is not None:
        lines.append(result)
    lines.append("failed=%d" % report.failed())
    sys.stdout.write("\n".join(lines) + "\n")
    sys.stdout.flush()
    return 1 if report.failed() else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
