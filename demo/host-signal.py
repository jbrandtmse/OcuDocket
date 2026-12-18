#!/usr/bin/env python3
"""The host signal of the online demo: one JSON object the outside check reads (demo/outside-check.py).

    python3 -I demo/host-signal.py <written> <alerts> <started or ->  < gateway-log

  <written>   the instant the host check stamped for this run (YYYY-MM-DDTHH:MM:SSZ)
  <alerts>    the number of active alert keys (a whole number)
  <started>   when the gateway's container last started (an RFC 3339 instant, fractions of a second allowed), or - when
              it is not known

The gateway's log arrives on stdin, one JSON object per line. Lines that are not JSON, and JSON lines that are not access-log
entries (an entry has a "logger" that starts with http.log.access, a "status" that is a whole number and a "request" object),
are ignored; the error log's line for the same failed call (logger http.log.error...) is not an answer of its own. A forecast
answer is an access-log entry whose response headers do not carry X-Ocudocket-Proxy: refused, the gateway's own refusal. Its
"ts" is the time in epoch seconds, cut to whole seconds.

The object printed on stdout holds exactly these keys; each instant is YYYY-MM-DDTHH:MM:SSZ or null:

  written              <written>
  alerts               <alerts>
  gatewayStartedAt     <started>, or null for - or for a value that is not an instant
  weatherLastOk        the newest forecast answer with status 200, or null
  weatherFailedRun     how many forecast answers after the newest 200 had another status (all of them when there is no 200)
  weatherFailedSince   the first of those answers, or null when the run is 0

It reads no clock and no file. Exit codes: 0 the object was printed, 2 a usage error.
"""
import json
import re
import sys
import time

INSTANT = re.compile(r"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z")
STARTED = re.compile(r"([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2})(\.[0-9]+)?Z")


def instant_of(seconds):
    return time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(seconds))


def started_of(text):
    m = STARTED.fullmatch(text)
    if m is None or text.startswith("0001-"):
        return None
    return m.group(1) + "Z"


def refused(entry):
    headers = entry.get("resp_headers")
    if not isinstance(headers, dict):
        return False
    for name, value in headers.items():
        if isinstance(name, str) and name.lower() == "x-ocudocket-proxy":
            values = value if isinstance(value, list) else [value]
            if any(isinstance(v, str) and v.lower() == "refused" for v in values):
                return True
    return False


def answers(lines):
    """The forecast answers as (seconds, status), in the order of their time."""
    found = []
    for line in lines:
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        if not isinstance(entry, dict) or not isinstance(entry.get("request"), dict):
            continue
        logger = entry.get("logger")
        if not isinstance(logger, str) or not logger.startswith("http.log.access"):
            continue
        status = entry.get("status")
        ts = entry.get("ts")
        if isinstance(status, bool) or not isinstance(status, int):
            continue
        if isinstance(ts, bool) or not isinstance(ts, (int, float)) or ts != ts or abs(ts) > 1e11:
            continue
        if refused(entry):
            continue
        found.append((int(ts), status))
    found.sort(key=lambda a: a[0])
    return found


def main(argv):
    if len(argv) != 4 or INSTANT.fullmatch(argv[1]) is None or not re.fullmatch(r"[0-9]{1,6}", argv[2]):
        sys.stderr.write("usage: host-signal.py <written> <alerts> <started or -> < gateway-log\n")
        return 2
    seen = answers(sys.stdin.read().splitlines())
    last_ok = None
    for index, (seconds, status) in enumerate(seen):
        if status == 200:
            last_ok = index
    after = seen if last_ok is None else seen[last_ok + 1:]
    signal = {
        "written": argv[1],
        "alerts": int(argv[2]),
        "gatewayStartedAt": None if argv[3] == "-" else started_of(argv[3]),
        "weatherLastOk": None if last_ok is None else instant_of(seen[last_ok][0]),
        "weatherFailedRun": len(after),
        "weatherFailedSince": instant_of(after[0][0]) if after else None,
    }
    sys.stdout.write(json.dumps(signal) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
