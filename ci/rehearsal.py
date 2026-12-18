#!/usr/bin/env python3
"""What the rehearsal case (ci/install-tier/rehearsal.sh) calls: the readings of a README install and its JSON record (Python
standard library only; Python 3.9 or later).

  ci/rehearsal.py wait-list --tree DIR [--url BASE] [--record FILE] [--limit S] [--interval S] [--after FILE] [--from WORDS]
  ci/rehearsal.py jordan --tree DIR [--url BASE] [--record FILE] [--lot-json FILE] [--decision-json FILE --decision-uid UID]
  ci/rehearsal.py ready-line LINE
  ci/rehearsal.py put FILE KEY VALUE [--str]    |  row FILE PASS|FAIL TEXT  |  get FILE KEY  |  within FILE KEY LIMIT
  ci/rehearsal.py image FILE IMAGE PLATFORM PULL-SECONDS DOWNLOAD-BYTES DISK-BYTES [PRESENT-BEFORE]
  ci/rehearsal.py budget FILE LOG-FILE ITEMS-FILE
  ci/rehearsal.py summary FILE
  ci/rehearsal.py runner
  ci/rehearsal.py manifest-digest INDEX-FILE ARCH   |  layer-bytes MANIFEST-FILE

The account is read from <tree>/.env (OCUDOCKET_USER and OCUDOCKET_PASSWORD) and is the README's account when the file names none.
The address is http://127.0.0.1:<OCUDOCKET_WEB_PORT of <tree>/.env>/ocudocket/api, or BASE. A password is sent to the sign-in call and
nowhere else: no line, record or summary holds it, and no answer's text is printed (an answer is read, never echoed).

  wait-list  run from the command start of the install: reads the port from <tree>/.env once it is pinned there, signs in, and every
             interval (2 s) reads the status call and the decision list. The list is complete when GET /v1/decisions
             data.count.value equals open_decisions(<tree>, dataset, asOf, features) of demo/expected-count.py for the status
             answer's dataset, as-of date and features (the rule of demo/outside-check.py check_decisions), and that number is at
             least 1 (an instance that lists no kind yet has an empty list that equals nothing). Only the count read in the same
             poll as the status answer is compared. With --after FILE a complete list counts only once FILE exists (the case
             makes it when the install command has returned, so a list that is complete before the install's restart is not
             the reader's). --from names where the seconds start (default: the command started). It ends after the limit (900 s)
             with FAIL, got and want. It records decision_list_seconds, decision_list_from, decision_list_got,
             decision_list_want and decision_list_complete, and prints one PASS or FAIL line. Exit 0 complete, 1 not.
  jordan     the rows of Jordan's journey that the API gives: a token sign-in, the status call and its features, the task checks of the
             areas the status call lists (kpis, lots/next-expiring, humidity), each with `compared` true and every row marked
             `matches` (a row marked `changed` or `differs` is FAIL: the install is fresh), the four tasks 1 to 4 all seen, and, with
             --lot-json (the output of the README's api-next-expiring block), that block's lot is the lot task check 2 gives and its
             sentence says "Lot of 10 units" and 2028, and, with --decision-json and --decision-uid (the output of the README's api-decision
             block and the uid that block names), that the answer holds `data.uid` equal to that uid (a not-found answer is FAIL). It prints PASS and FAIL lines, records them and the features, and exits with the
             number of FAIL lines.
  ready-line exit 0 only for an answer `RES outcome <outcome>|1` of the install tier's outcome_line: IsReady() is 1.
  put/row/get/within  the record: a JSON object that holds the keys, the rows (status and text) and nothing secret.
  image      appends one image (its platform, the seconds of its pull, the bytes a pull downloads, its size on disk and whether it was
             there before the pull) to the record's `images`; an empty number is null.
  budget     the install's instants, from the container's /durable/ocudocket/log and the lines `RES item <TimeLogged>|<Text>` of the
             production log: the stamps of `first install begins`, `installed, capture requested` and `ready`, the STEP lines of the
             last install and the item starts (`ConfigItem '<name>' started in job <n>`), into the record's `budget`.
  summary    the record as markdown, appended to the file GITHUB_STEP_SUMMARY names, or printed when it names none.
  runner     the runner's facts as one JSON object.
  manifest-digest  the digest of the build of an image index for linux and ARCH (amd64 or arm64); exit 3 when there is none.
  layer-bytes      the sum of the config and layer sizes of an image manifest, the bytes a pull downloads.
"""
import importlib.util
import json
import os
import platform
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DEFAULT_USER = "sam"
DEFAULT_PASSWORD = "ocudocket"
LOT_WORDS = ("Lot of 10 units", "2028")
TASKS = (1, 2, 3, 4)
AREAS = (
    ("kpis", "/v1/kpis/task-checks"),
    ("lots/next-expiring", "/v1/lots/next-expiring/task-check"),
    ("humidity", "/v1/humidity/task-check"),
)


# ---------------------------------------------------------------------------------------------------------------------
# The record.


def load_record(path):
    try:
        with open(path, encoding="utf-8") as handle:
            data = json.load(handle)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def save_record(path, data):
    folder = os.path.dirname(os.path.abspath(path))
    os.makedirs(folder, exist_ok=True)
    temporary = path + ".tmp"
    with open(temporary, "w", encoding="utf-8") as handle:
        json.dump(data, handle, indent=2, sort_keys=False)
        handle.write("\n")
    os.replace(temporary, path)


def put_keys(path, **keys):
    data = load_record(path)
    data.update(keys)
    save_record(path, data)


def put_row(path, status, text):
    data = load_record(path)
    data.setdefault("rows", []).append({"status": status, "text": text})
    save_record(path, data)


# ---------------------------------------------------------------------------------------------------------------------
# The tree and the instance.


def env_value(tree, name):
    """The last NAME=value of <tree>/.env, without quotes and carriage returns; empty when there is none."""
    found = ""
    try:
        with open(os.path.join(tree, ".env"), encoding="utf-8", errors="replace") as handle:
            for line in handle:
                line = line.rstrip("\r\n")
                if line.startswith(name + "="):
                    found = line[len(name) + 1:].strip().strip("\"'")
    except OSError:
        return ""
    return found


def account(tree):
    return env_value(tree, "OCUDOCKET_USER") or DEFAULT_USER, env_value(tree, "OCUDOCKET_PASSWORD") or DEFAULT_PASSWORD


def base_of(tree, url):
    """The API's base address, or None while the tree's .env pins no port."""
    if url:
        return url.rstrip("/")
    port = env_value(tree, "OCUDOCKET_WEB_PORT")
    return "http://127.0.0.1:%s/ocudocket/api" % port if port.isdigit() else None


def call(method, url, body=None, token=None, timeout=10):
    """(status, parsed JSON or None) of one request; (None, None) when nothing answered. An answer's text is never kept."""
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    data = json.dumps(body).encode("utf-8") if body is not None else None
    request = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=timeout) as answer:
            status, raw = answer.status, answer.read()
    except urllib.error.HTTPError as error:
        status, raw = error.code, error.read()
    except Exception:  # noqa: BLE001  (a refused connection, a timeout and a reset all mean: not answering yet)
        return None, None
    try:
        return status, json.loads(raw.decode("utf-8"))
    except ValueError:
        return status, None


def sign_in(base, user, password):
    """The access token, or (None, status)."""
    status, answer = call("POST", base + "/login", {"user": user, "password": password})
    token = answer.get("access_token") if status == 200 and isinstance(answer, dict) else None
    return (token, status) if isinstance(token, str) and token else (None, status)


def load_expected():
    """demo/expected-count.py, loaded by path (its name holds a hyphen)."""
    spec = importlib.util.spec_from_file_location("expected_count", os.path.join(ROOT, "demo", "expected-count.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def whole_count(value):
    if isinstance(value, bool):
        return None
    if isinstance(value, int):
        return value if value >= 0 else None
    return int(value) if isinstance(value, str) and re.fullmatch(r"[0-9]{1,9}", value) else None


def option(args, name, default=None):
    """The value after --name in args, removed from it."""
    if name in args:
        at = args.index(name)
        if at + 1 >= len(args):
            raise SystemExit("rehearsal.py: %s needs a value" % name)
        value = args[at + 1]
        del args[at:at + 2]
        return value
    return default


# ---------------------------------------------------------------------------------------------------------------------
# wait-list


def wait_list(args):
    tree = option(args, "--tree")
    url = option(args, "--url")
    record = option(args, "--record")
    limit = float(option(args, "--limit", "900"))
    interval = float(option(args, "--interval", "2"))
    after = option(args, "--after")
    since = option(args, "--from", "the command started")
    if tree is None or args:
        raise SystemExit("usage: ci/rehearsal.py wait-list --tree DIR [--url BASE] [--record FILE] [--limit S] [--interval S] [--after FILE] [--from WORDS]")
    start = time.monotonic()
    got = want = None
    complete = False
    stop = ""
    token = None
    while True:
        base = base_of(tree, url)
        if base is not None:
            user, password = account(tree)
            if token is None:
                token, _ = sign_in(base, user, password)
            if token is not None:
                status, answer = call("GET", base + "/v1/status", token=token)
                if status == 401:
                    token = None
                data = answer.get("data") if status == 200 and isinstance(answer, dict) else None
                if isinstance(data, dict) and isinstance(data.get("features"), list):
                    try:
                        want = load_expected().open_decisions(tree, str(answer.get("dataset") or ""), str(answer.get("asOf") or ""), data["features"])
                    except Exception as error:  # noqa: BLE001
                        if type(error).__name__ == "NoExpected":
                            stop = str(error)
                            break
                        want = None
                    status, answer = call("GET", base + "/v1/decisions", token=token)
                    if status == 401:
                        token = None
                    count = (answer.get("data") or {}).get("count") if status == 200 and isinstance(answer, dict) and isinstance(answer.get("data"), dict) else None
                    value = whole_count(count.get("value")) if isinstance(count, dict) else None
                    if value is not None:
                        got = value
                    if value is not None and want is not None and want > 0 and value == want and (after is None or os.path.exists(after)):
                        complete = True
                        break
        elapsed = time.monotonic() - start
        if elapsed >= limit:
            break
        time.sleep(max(0.0, min(interval, limit - elapsed)))
    seconds = round(time.monotonic() - start, 1)
    if stop:
        line = "FAIL decision list: %s" % stop
    elif complete:
        line = "PASS decision list: complete %s s after %s (got %s, want %s)" % (seconds, since, got, want)
    else:
        line = "FAIL decision list: not complete %s s after %s (got %s, want %s)" % (seconds, since, got if got is not None else "nothing", want if want is not None else "nothing")
    print(line)
    if record:
        put_keys(record, decision_list_seconds=seconds, decision_list_from=since, decision_list_got=got, decision_list_want=want, decision_list_complete=complete)
        put_row(record, "PASS" if complete else "FAIL", line.split(" ", 1)[1])
    return 0 if complete else 1


# ---------------------------------------------------------------------------------------------------------------------
# jordan


def judge(task, check):
    """(status, text) of one task check: compared, and every row `matches`."""
    if not isinstance(check, dict) or not isinstance(check.get("rows"), list) or not isinstance(check.get("compared"), bool):
        return "FAIL", "task %s check: the answer is not shaped as the contract says" % task
    rows = check["rows"]
    if not check["compared"]:
        return "FAIL", "task %s check: not compared (%s)" % (task, check.get("notCompared", "no reason given") if isinstance(check.get("notCompared"), str) else "no reason given")
    marks = [row.get("mark") if isinstance(row, dict) else None for row in rows]
    changed = marks.count("changed")
    differs = marks.count("differs")
    unmarked = len([m for m in marks if m not in ("matches", "changed", "differs")])
    if differs:
        return "FAIL", "task %s check: %d of %d rows marked differs" % (task, differs, len(rows))
    if changed:
        return "FAIL", "task %s check: %d of %d rows marked changed, and a fresh install changes none" % (task, changed, len(rows))
    if unmarked or not rows:
        return "FAIL", "task %s check: %s" % (task, "no rows" if not rows else "%d of %d rows have no mark" % (unmarked, len(rows)))
    return "PASS", "task %s check: %d rows, compared, every row matches" % (task, len(rows))


def lot_of_check(check):
    rows = check.get("rows") if isinstance(check, dict) else None
    row = rows[0] if isinstance(rows, list) and rows and isinstance(rows[0], dict) else None
    now = row.get("now") if row else None
    value = now.get("value") if isinstance(now, dict) else None
    return value if isinstance(value, str) else None


def decision_row(path, want):
    """(status, text) of the README's api-decision block: the answer holds `data.uid` equal to the uid the block names (a not-found
    answer, the API's error shape {code, message} with no data, is FAIL and names its code)."""
    try:
        with open(path, encoding="utf-8") as handle:
            answer = json.load(handle)
    except (OSError, ValueError):
        return "FAIL", "jordan: README block api-decision gave no JSON answer"
    data = answer.get("data") if isinstance(answer, dict) else None
    if not isinstance(data, dict):
        code = answer.get("code") if isinstance(answer, dict) and isinstance(answer.get("code"), str) else "no data"
        return "FAIL", "jordan: README block api-decision for %s answered %s, not the decision" % (want, code)
    if data.get("uid") != want:
        return "FAIL", "jordan: README block api-decision gives decision %s, the block names %s" % (data.get("uid"), want)
    return "PASS", "jordan: README block api-decision: the answer is the decision %s the block names" % want


def jordan(args):
    tree = option(args, "--tree")
    url = option(args, "--url")
    record = option(args, "--record")
    lot_json = option(args, "--lot-json")
    decision_json = option(args, "--decision-json")
    decision_uid = option(args, "--decision-uid")
    if tree is None or args or (decision_json is None) != (decision_uid is None):
        raise SystemExit("usage: ci/rehearsal.py jordan --tree DIR [--url BASE] [--record FILE] [--lot-json FILE] [--decision-json FILE --decision-uid UID]")
    fails = 0

    def row(status, text):
        nonlocal fails
        print("%s %s" % (status, text))
        if status == "FAIL":
            fails += 1
        if record:
            put_row(record, status, text)

    base = base_of(tree, url)
    user, password = account(tree)
    token, code = sign_in(base, user, password) if base else (None, None)
    if token is None:
        row("FAIL", "jordan: the token sign-in as %s was refused (status %s)" % (user, code if code is not None else "none"))
        return fails
    row("PASS", "jordan: a token sign-in as %s" % user)
    status, answer = call("GET", base + "/v1/status", token=token)
    data = answer.get("data") if status == 200 and isinstance(answer, dict) else None
    features = data.get("features") if isinstance(data, dict) else None
    if not isinstance(features, list):
        row("FAIL", "jordan: the status call answered %s with no features" % status)
        return fails
    row("PASS", "jordan: the status call answers 200 with the features %s" % " ".join(str(f) for f in features))
    if record:
        put_keys(record, features=features)
    seen = set()
    lot_now = None
    for area, path in AREAS:
        if area not in features:
            row("FAIL", "jordan: the status call lists no %s feature, so its task check is not there" % area)
            continue
        status, answer = call("GET", base + path, token=token, timeout=60)
        body = answer.get("data") if status == 200 and isinstance(answer, dict) else None
        if area == "humidity" and isinstance(body, dict):
            body = body.get("check")
        checks = body if isinstance(body, list) else [body]
        if status != 200 or any(not isinstance(check, dict) for check in checks):
            row("FAIL", "jordan: the %s task check answered %s" % (area, status))
            continue
        for check in checks:
            task = check.get("task")
            if isinstance(task, int) and not isinstance(task, bool):
                seen.add(task)
                if task == 2:
                    lot_now = lot_of_check(check)
            result = judge(task, check)
            row(result[0], result[1])
    shown = ", ".join(str(t) for t in sorted(seen))
    if all(task in seen for task in TASKS):
        row("PASS", "jordan: task checks: tasks %s seen" % shown)
    else:
        row("FAIL", "jordan: task checks: tasks %s seen, want tasks %s" % (shown or "none", ", ".join(str(t) for t in TASKS)))
    if lot_json is not None:
        try:
            with open(lot_json, encoding="utf-8") as handle:
                lot = json.load(handle)
            lot_data = lot.get("data") if isinstance(lot, dict) else None
            uid = (lot_data.get("lot") or {}).get("uid") if isinstance(lot_data, dict) and isinstance(lot_data.get("lot"), dict) else None
            sentence = lot_data.get("sentence") if isinstance(lot_data, dict) else None
        except (OSError, ValueError):
            uid = sentence = None
        if not isinstance(uid, str) or not isinstance(sentence, str):
            row("FAIL", "jordan: README block api-next-expiring gave no lot and no sentence")
        elif lot_now is None or uid != lot_now:
            row("FAIL", "jordan: README block api-next-expiring gives lot %s, task check 2 gives %s" % (uid, lot_now if lot_now is not None else "none"))
        elif not all(word in sentence for word in LOT_WORDS):
            row("FAIL", "jordan: README block api-next-expiring: the sentence does not say %s" % " and ".join('"%s"' % w for w in LOT_WORDS))
        else:
            row("PASS", "jordan: README block api-next-expiring: lot %s is the lot task check 2 gives, and its sentence says %s" % (uid, " and ".join('"%s"' % w for w in LOT_WORDS)))
    if decision_json is not None:
        row(*decision_row(decision_json, decision_uid))
    return min(fails, 100)


# ---------------------------------------------------------------------------------------------------------------------
# ready-line, the record, the summary, the runner, the image files


def ready_line(args):
    if len(args) != 1:
        raise SystemExit("usage: ci/rehearsal.py ready-line LINE")
    return 0 if re.fullmatch(r"RES outcome [^|]*\|1", args[0].strip()) else 1


def put(args):
    forced = "--str" in args
    args = [a for a in args if a != "--str"]
    if len(args) != 3:
        raise SystemExit("usage: ci/rehearsal.py put FILE KEY VALUE [--str]")
    path, key, text = args
    value = text
    if not forced:
        try:
            value = json.loads(text)
        except ValueError:
            value = text
    put_keys(path, **{key: value})
    return 0


def row_command(args):
    if len(args) != 3 or args[1] not in ("PASS", "FAIL"):
        raise SystemExit("usage: ci/rehearsal.py row FILE PASS|FAIL TEXT")
    put_row(args[0], args[1], args[2])
    return 0


def get(args):
    if len(args) != 2:
        raise SystemExit("usage: ci/rehearsal.py get FILE KEY")
    value = load_record(args[0]).get(args[1])
    print(json.dumps(value) if isinstance(value, (list, dict)) else ("" if value is None else value))
    return 0


def within(args):
    """Exit 0 when the record's number is at most the limit; 1 when it is over, not a number, or the record says the list never completed."""
    if len(args) != 3:
        raise SystemExit("usage: ci/rehearsal.py within FILE KEY LIMIT")
    record = load_record(args[0])
    if record.get("decision_list_complete") is False:
        return 1
    value = record.get(args[1])
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return 1
    return 0 if value <= float(args[2]) else 1


def number_or_none(text):
    try:
        return int(text)
    except (TypeError, ValueError):
        try:
            return float(text)
        except (TypeError, ValueError):
            return None


def image(args):
    if len(args) not in (6, 7):
        raise SystemExit("usage: ci/rehearsal.py image FILE IMAGE PLATFORM PULL-SECONDS DOWNLOAD-BYTES DISK-BYTES [PRESENT-BEFORE]")
    path, name, plat, pull, download, disk = args[:6]
    data = load_record(path)
    entry = {"image": name, "platform": plat, "pull_seconds": number_or_none(pull), "download_bytes": number_or_none(download), "disk_bytes": number_or_none(disk)}
    if len(args) == 7:
        entry["present_before"] = args[6] == "1"
    data.setdefault("images", []).append(entry)
    save_record(path, data)
    return 0


def budget(args):
    if len(args) != 3:
        raise SystemExit("usage: ci/rehearsal.py budget FILE LOG-FILE ITEMS-FILE")
    path, log_file, items_file = args
    found = {"first_install_begins": None, "installed_capture_requested": None, "ready": None, "step_lines": [], "item_starts": []}
    try:
        with open(log_file, encoding="utf-8", errors="replace") as handle:
            for line in handle:
                line = line.rstrip("\r\n")
                stamped = re.match(r"^(\S+) after-start: (.*)$", line)
                if stamped and stamped.group(2) == "first install begins":
                    found["first_install_begins"] = stamped.group(1)
                    found["step_lines"] = []
                elif stamped and stamped.group(2).startswith("installed, capture requested"):
                    found["installed_capture_requested"] = stamped.group(1)
                elif stamped and stamped.group(2) == "ready":
                    found["ready"] = stamped.group(1)
                elif line.startswith("STEP "):
                    found["step_lines"].append(line)
    except OSError:
        pass
    try:
        with open(items_file, encoding="utf-8", errors="replace") as handle:
            for line in handle:
                line = line.rstrip("\r\n")
                if line.startswith("RES item ") and "|" in line:
                    when, text = line[len("RES item "):].split("|", 1)
                    if "started in job" in text:
                        found["item_starts"].append({"time": when, "text": text})
    except OSError:
        pass
    put_keys(path, budget=found)
    return 0


def megabytes(count):
    """A size for the summary: GB or MB to one decimal, with the bytes beside it."""
    if isinstance(count, bool) or not isinstance(count, (int, float)):
        return "unknown"
    return "%.1f %s (%d bytes)" % (count / 1e9, "GB", count) if count >= 1e9 else "%.1f %s (%d bytes)" % (count / 1e6, "MB", count)


def summary(args):
    if len(args) != 1:
        raise SystemExit("usage: ci/rehearsal.py summary FILE")
    r = load_record(args[0])
    lines = []
    runner = r.get("runner") if isinstance(r.get("runner"), dict) else {}
    lines.append("### Rehearsal: the README install, %s" % r.get("mode", "?"))
    lines.append("")
    if "result" in r:
        lines += ["Result: %s (%s failed checks)" % (r["result"], r.get("fails", "?")), ""]
    if r.get("skipped"):
        lines += ["Skipped: %s" % r["skipped"], ""]
    lines += ["| Runner | |", "| --- | --- |"]
    for key in ("ImageOS", "ImageVersion", "RUNNER_ARCH", "uname_m", "cpu_model", "vcpus", "memory_bytes"):
        if key in runner:
            lines.append("| %s | %s |" % (key, runner[key]))
    lines.append("")
    if "steps" in r:
        lines += ["Step list: `%s` (from %s)" % (r["steps"], r.get("steps_from", "?")), ""]
    images = r.get("images")
    if isinstance(images, list) and images:
        lines += ["| Image | Platform | Pull seconds | Download | On disk |", "| --- | --- | --- | --- | --- |"]
        for image in images:
            lines.append("| %s | %s | %s | %s | %s |" % (image.get("image"), image.get("platform"), image.get("pull_seconds"), megabytes(image.get("download_bytes")), megabytes(image.get("disk_bytes"))))
        lines.append("")
    figures = [k for k in ("install_seconds", "decision_list_seconds", "decision_list_from", "decision_list_got", "decision_list_want", "reset_seconds", "ipm_install_seconds", "ipm_ready_seconds", "ipm_ready_reached", "weather_source") if k in r]
    if figures:
        lines += ["| Figure | Value |", "| --- | --- |"] + ["| %s | %s |" % (k, r[k]) for k in figures] + [""]
    dw = [k for k in ("minus219_count", "language_server_running", "language_step") if k in r]
    if dw:
        lines += ["DW-781:"] + ["- %s: %s" % (k, r[k]) for k in dw] + [""]
    budget = r.get("budget")
    if isinstance(budget, dict) and budget:
        lines += ["Budget instants:"] + ["- %s: %s" % (k, json.dumps(v) if isinstance(v, (list, dict)) else v) for k, v in budget.items()] + [""]
    if isinstance(r.get("features"), list):
        lines += ["Features: %s" % " ".join(str(f) for f in r["features"]), ""]
    rows = r.get("rows") if isinstance(r.get("rows"), list) else []
    if rows:
        lines += ["| Result | Row |", "| --- | --- |"] + ["| %s | %s |" % (x.get("status"), " ".join(str(x.get("text")).split()).replace("|", "\\|")) for x in rows] + [""]
        lines.append("%d PASS, %d FAIL" % (sum(1 for x in rows if x.get("status") == "PASS"), sum(1 for x in rows if x.get("status") == "FAIL")))
    text = "\n".join(lines) + "\n"
    target = os.environ.get("GITHUB_STEP_SUMMARY")
    if target:
        with open(target, "a", encoding="utf-8") as handle:
            handle.write(text)
    else:
        sys.stdout.write(text)
    return 0


def first_line(command):
    try:
        out = subprocess.run(command, capture_output=True, text=True, timeout=10, check=False).stdout.strip()
        return out.split("\n")[0].strip() if out else ""
    except Exception:  # noqa: BLE001
        return ""


def lscpu_model(listing):
    """The `Model name:` value of an lscpu listing, which lscpu indents under `Vendor ID:` (arm64 Linux); empty when there is none."""
    for line in (listing or "").split("\n"):
        if line.strip().startswith("Model name:"):
            return line.split(":", 1)[1].strip()
    return ""


def runner(args):
    model = ""
    memory = None
    try:
        with open("/proc/cpuinfo", encoding="utf-8", errors="replace") as handle:
            for line in handle:
                if line.lower().startswith("model name") or line.startswith("Hardware"):
                    model = line.split(":", 1)[1].strip()
                    break
    except OSError:
        pass
    if not model:
        listing = first_line(["lscpu"]) and subprocess.run(["lscpu"], capture_output=True, text=True, check=False).stdout
        model = lscpu_model(listing)
    if not model:
        model = first_line(["sysctl", "-n", "machdep.cpu.brand_string"]) or "unknown"
    try:
        with open("/proc/meminfo", encoding="utf-8") as handle:
            for line in handle:
                if line.startswith("MemTotal:"):
                    memory = int(line.split()[1]) * 1024
                    break
    except (OSError, ValueError):
        pass
    if memory is None:
        text = first_line(["sysctl", "-n", "hw.memsize"])
        memory = int(text) if text.isdigit() else None
    print(json.dumps({
        "ImageOS": os.environ.get("ImageOS", ""),
        "ImageVersion": os.environ.get("ImageVersion", ""),
        "RUNNER_ARCH": os.environ.get("RUNNER_ARCH", ""),
        "uname_m": platform.machine(),
        "cpu_model": model,
        "vcpus": os.cpu_count(),
        "memory_bytes": memory,
    }))
    return 0


def manifest_digest(args):
    if len(args) != 2:
        raise SystemExit("usage: ci/rehearsal.py manifest-digest INDEX-FILE ARCH")
    try:
        with open(args[0], encoding="utf-8") as handle:
            index = json.load(handle)
    except (OSError, ValueError):
        index = None
    for entry in (index.get("manifests") if isinstance(index, dict) and isinstance(index.get("manifests"), list) else []):
        platform_of = entry.get("platform") if isinstance(entry, dict) else None
        if isinstance(platform_of, dict) and platform_of.get("os") == "linux" and platform_of.get("architecture") == args[1] and isinstance(entry.get("digest"), str):
            print(entry["digest"])
            return 0
    sys.stderr.write("no linux/%s build in the image index\n" % args[1])
    return 3


def layer_bytes(args):
    if len(args) != 1:
        raise SystemExit("usage: ci/rehearsal.py layer-bytes MANIFEST-FILE")
    try:
        with open(args[0], encoding="utf-8") as handle:
            manifest = json.load(handle)
        total = int((manifest.get("config") or {}).get("size", 0)) + sum(int(layer["size"]) for layer in manifest["layers"])
    except (OSError, ValueError, KeyError, TypeError):
        sys.stderr.write("the image manifest could not be read\n")
        return 1
    print(total)
    return 0


COMMANDS = {
    "wait-list": wait_list,
    "jordan": jordan,
    "ready-line": ready_line,
    "put": put,
    "row": row_command,
    "get": get,
    "within": within,
    "image": image,
    "budget": budget,
    "summary": summary,
    "runner": runner,
    "manifest-digest": manifest_digest,
    "layer-bytes": layer_bytes,
}


def main(argv):
    if len(argv) < 2 or argv[1] not in COMMANDS:
        sys.stderr.write("usage: ci/rehearsal.py %s ...\n" % "|".join(COMMANDS))
        return 2
    return COMMANDS[argv[1]](list(argv[2:]))


if __name__ == "__main__":
    sys.exit(main(sys.argv))
