#!/usr/bin/env python3
"""A request body that arrives too slowly, sent to a path the proxy passes: the proxy must stop reading it at 10 s.

    DEMO_GATE_PASSWORD=<password> python3 -I demo/slow-body.py [--insecure] <base-url> <path>

<base-url> is the demo's address, scheme and host only. <path> is a passed POST path (the API, the viewer's broker or Superset's chart
data). --insecure accepts any certificate without checking it, and is for tests against a local authority only. The gate password
comes from the environment variable DEMO_GATE_PASSWORD and from nowhere else. Python 3.9 or later, standard library only.

The tool opens the gate as demo/outside-check.py does, then sends the request line, the headers (with a Content-Length of 1000
bytes) and the first 10 bytes of the body, and waits. It measures the seconds from the last byte sent to the proxy's answer or to the
close of the connection.

Output: one line, `PASS slow-body <path> <seconds>` when that took 8 to 12 seconds, else `FAIL slow-body <path> <seconds or reason>`.
The line holds the path and a number only: never a secret or an answer's body. Exit codes: 0 PASS, 1 FAIL, 2 usage.
"""
import importlib.util
import os
import socket
import ssl
import sys
import time
import urllib.parse

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("outside_check", os.path.join(HERE, "outside-check.py"))
oc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(oc)

LENGTH = 1000
SENT = 10
LOW = 8.0
HIGH = 12.0
WAIT = 30.0


def usage():
    print("usage: python3 -I demo/slow-body.py [--insecure] <base-url> <path>", file=sys.stderr)
    return 2


def measure(client, path):
    """The seconds from the last byte sent to the answer or the close, or a word saying why there is none."""
    port = client.port or (443 if client.scheme == "https" else 80)
    raw = socket.create_connection((client.host, port), timeout=client.timeout)
    try:
        sock = client.context.wrap_socket(raw, server_hostname=client.host) if client.scheme == "https" else raw
        head = (
            "POST %s HTTP/1.1\r\nHost: %s\r\nCookie: ocudocket_gate=%s\r\nContent-Type: application/json\r\n"
            "Content-Length: %d\r\nConnection: close\r\n\r\n" % (path, client.host, client.cookie, LENGTH)
        )
        sock.sendall(head.encode("ascii") + b"x" * SENT)
        began = time.monotonic()
        sock.settimeout(WAIT)
        try:
            sock.recv(1)
        except (socket.timeout, TimeoutError):
            return "none"
        except (ConnectionError, ssl.SSLError, OSError):
            pass
        return time.monotonic() - began
    finally:
        raw.close()


def main(argv):
    args = argv[1:]
    insecure = False
    if args and args[0] == "--insecure":
        insecure = True
        args = args[1:]
    if len(args) != 2:
        return usage()
    base, path = args
    parts = urllib.parse.urlsplit(base)
    if parts.scheme not in ("http", "https") or not parts.hostname or not path.startswith("/"):
        return usage()
    client = oc.Client(base, insecure)
    report = oc.Report()
    if oc.open_gate(client, report) != "open":
        print("FAIL slow-body %s gate" % path)
        return 1
    try:
        seconds = measure(client, path)
    except (OSError, ssl.SSLError):
        print("FAIL slow-body %s connect" % path)
        return 1
    if seconds == "none":
        print("FAIL slow-body %s no answer in %d s" % (path, int(WAIT)))
        return 1
    if LOW <= seconds <= HIGH:
        print("PASS slow-body %s %.1f" % (path, seconds))
        return 0
    print("FAIL slow-body %s %.1f" % (path, seconds))
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
