#!/usr/bin/env python3
"""The proxy's list of the request states that the dashboards and the IRIS BI user portal send to the broker (Story 18.11, DW-74).

demo/broker-states.json holds one kind for each request that the seven widgets of the dashboard and the portal were measured to send:
a list of fields, and for each field a list of pieces. A piece is a literal (as the browser sends it, percent-encoded), {"alt": [literals]} (one of them) or
{"slot": name} (a value of the shape SLOTS gives: a session token, a counter, a number). A request passes only when its whole body is
one kind, so every part of the posted state that is not a slot is one of the recorded values.

  python3 -I demo/broker-states.py snippet        prints demo/caddy/broker-states.caddy (the matcher the Caddyfile imports)
  python3 -I demo/broker-states.py pattern        prints the pattern of the rule
  python3 -I demo/broker-states.py sample N [SEED]  prints one body of kind number N (a request the dashboards or the portal could send)

Standard library only. The tier-1 test ci/tests/demo-broker-query.test.sh pins the snippet to this file's output.
"""
import json
import os
import random
import re
import string
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
STATES = os.path.join(HERE, "broker-states.json")
SNIPPET = os.path.join(HERE, "caddy", "broker-states.caddy")

TOKEN = "(?:[A-Za-z0-9_]|%24)"
# name -> (pattern, a sampler for the tests)
SLOTS = {
    "event": ("[A-Za-z0-9_$]{128}", lambda r: "".join(r.choice(string.ascii_letters + string.digits + "_$") for _ in range(128))),
    "event107": ("[A-Za-z0-9_$]{107}", lambda r: "".join(r.choice(string.ascii_letters + string.digits + "_$") for _ in range(107))),
    "t22": (TOKEN + "{22}", lambda r: "".join(r.choice(string.ascii_letters + string.digits + "_") for _ in range(22))),
    "t43": (TOKEN + "{43}", lambda r: "".join(r.choice(string.ascii_letters + string.digits + "_") for _ in range(43))),
    "t50": (TOKEN + "{50}", lambda r: "".join(r.choice(string.ascii_letters + string.digits + "_") for _ in range(50))),
    "blob": (TOKEN + "{100,800}", lambda r: "".join(r.choice(string.ascii_letters + string.digits + "_") for _ in range(r.randint(100, 300)))),
    "digits": ("[0-9]{7,10}", lambda r: str(r.randint(1000000, 999999999))),
    "small": ("[0-9]{0,3}", lambda r: str(r.randint(0, 100))),
    "index": ("[0-9]{1,4}", lambda r: str(r.randint(1, 60))),
    "counter": ("[0-9]{1,6}", lambda r: str(r.randint(1, 999))),
    "number": ("-?[0-9]{1,12}(?:\\.[0-9]{1,17})?", lambda r: str(r.randint(1, 99999))),
    "widget": ("[1-7]", lambda r: str(r.randint(1, 7))),
}
SPECIAL = set("\\.+*?()|[]{}^$")


def escape(text):
    return "".join("\\" + c if c in SPECIAL else "\\x27" if c == "'" else c for c in text)


def load():
    with open(STATES) as handle:
        return json.load(handle)["kinds"]


def piece_pattern(piece):
    if isinstance(piece, str):
        return escape(piece)
    if "alt" in piece:
        return "(?:" + "|".join(escape(a) for a in piece["alt"]) + ")"
    return SLOTS[piece["slot"]][0]


def kind_pattern(kind):
    return "&".join(key + "=" + "".join(piece_pattern(p) for p in pieces) for key, pieces in kind["fields"])


def pattern(kinds=None):
    kinds = load() if kinds is None else kinds
    return "^(?:" + "|".join(kind_pattern(k) for k in kinds) + ")$"


def sample(kind, rng):
    out = []
    for key, pieces in kind["fields"]:
        value = ""
        for piece in pieces:
            if isinstance(piece, str):
                value += piece
            elif "alt" in piece:
                value += rng.choice(piece["alt"])
            else:
                value += SLOTS[piece["slot"]][1](rng)
        out.append(key + "=" + value)
    return "&".join(out)


def snippet():
    return (
        "# The broker request states that the dashboards and the IRIS BI user portal send (demo/broker-states.json, written by demo/broker-states.py).\n"
        "# A broker POST passes when its body is exactly one of those states (each part that is not a session token, a counter or a number\n"
        "# is one of the recorded values), it has no query string and its content type is application/x-www-form-urlencoded. Anything else\n"
        "# answers 404 and never reaches the instance. The body clause is first, so the body is read before any answer.\n"
        "(brokerstates) {\n"
        "\t@ownquery expression `\n"
        "\t\t{http.request.body}.matches(r'" + pattern() + "')\n"
        "\t\t&& {http.request.uri.query} == ''\n"
        "\t\t&& {http.request.header.Content-Type} == 'application/x-www-form-urlencoded'\n"
        "\t`\n"
        "}\n"
    )


def main(argv):
    if len(argv) >= 2 and argv[1] == "snippet":
        sys.stdout.write(snippet())
        return 0
    if len(argv) >= 2 and argv[1] == "pattern":
        print(pattern())
        return 0
    if len(argv) >= 3 and argv[1] == "sample":
        kinds = load()
        rng = random.Random(int(argv[3]) if len(argv) > 3 else 1)
        print(sample(kinds[int(argv[2])], rng))
        return 0
    sys.stderr.write(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
