#!/usr/bin/env python3
"""Checks that the clock is read in one place only (AD-3), from the source files (Python standard library only; no instance is
needed).

  ci/clock.py check [root]    one PASS or FAIL line per rule; exit 1 on any FAIL, each failure naming file:line

root is the folder that holds src/, docker/ and python/ (default: this repository). The rules:
  (a) no ObjectScript clock read under src/ and in docker/*.cos: $ZTimeStamp, $ZTS, $Horolog, $H (as a whole token),
      $ZHorolog, $ZH, $NOW, %Library.UTC Now*, %PosixTime CurrentTimeStamp, $SYSTEM.SYS.TimeStamp and Horolog, $ZU(188),
      the interoperability macros $$$timeUTC, $$$timeUTCH and $$$timeLocal (outside strings and comments), the Python time
      or datetime module imported through %SYS.Python, and the SQL words CURRENT_TIMESTAMP, CURRENT_DATE, CURRENT_TIME,
      GETDATE, GETUTCDATE, NOW(, CURDATE(, CURTIME(, UNIX_TIMESTAMP() and SYSDATE (in code and in strings, where dynamic SQL
      lives; not in comments). The body of an XData block is not ObjectScript: every clock read above is matched in it,
      strings included (a cube's source expression is a string);
  (b) no Python clock read in python/**/*.py or in the body of a method written in Python: a call of time, time_ns, monotonic,
      monotonic_ns, perf_counter, perf_counter_ns, process_time, process_time_ns, clock_gettime, clock_gettime_ns, localtime,
      gmtime or ctime of the time module, of datetime.now, utcnow or today, or of date.today; a call of a clock method of an
      IRIS clock class (iris.cls("%Library.UTC").NowUTC() and the like); and an SQL word of (a) in a string that is not a
      docstring;
  (c) no call of OcuDocket.Core.Clock from python/ocudocket/, src/OcuDocket/Rules/ or src/OcuDocket/BI/, by its full name or by
      a short name that an Import of OcuDocket or OcuDocket.Core makes possible.
Two files are exempt from every rule: src/OcuDocket/Core/Clock.cls, the one clock read, and src/OcuDocket/Test/Core/ClockTest.cls,
whose reference reads are the method's own positive control.
"""
import ast
import os
import re
import sys
import textwrap

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from layers import files, text_of, python_methods  # noqa: E402  (the source listing and reading the scans share)

DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXEMPT = {"src/OcuDocket/Core/Clock.cls", "src/OcuDocket/Test/Core/ClockTest.cls"}
OS_EXTENSIONS = (".cls", ".inc", ".mac", ".int", ".cos")

# ObjectScript clock reads, matched outside strings and comments.
OS_READS = re.compile(
    r"""\$(?:ZTIMESTAMP|ZTS|HOROLOG|H|ZHOROLOG|ZH|NOW)(?![A-Za-z0-9])"""
    r"""|\$SYSTEM\s*\.\s*SYS\s*\.\s*(?:TimeStamp|Horolog)\b"""
    r"""|\$SYSTEM\s*\.\s*UTC\s*\.\s*Now\w*"""
    r"""|\#\#class\(\s*%(?:Library\.)?UTC\s*\)\s*\.\s*Now\w*"""
    r"""|\#\#class\(\s*%(?:SYSTEM|SYS)\.SYS\s*\)\s*\.\s*(?:TimeStamp|Horolog)\b"""
    r"""|\#\#class\(\s*%(?:Library\.)?PosixTime\s*\)\s*\.\s*Current(?:UTC)?TimeStamp\b"""
    r"""|\$ZU(?:TIL)?\(\s*188\b"""
    r"""|\$\$\$time(?:UTCH|UTC|Local)(?![A-Za-z0-9])""",
    re.I,
)
# The Python clock modules reached from ObjectScript: the module's name is a string, so this is matched with strings kept.
OS_PYTHON_IMPORT = re.compile(r"""\#\#class\(\s*%SYS\.Python\s*\)\s*\.\s*Import\(\s*"(?:time|datetime)"\s*\)""", re.I)
# SQL clock words, matched in code and in strings. NOW( is not a method call (no dot or name before it); UNIX_TIMESTAMP reads
# the clock only without an argument.
SQL_READS = re.compile(
    r"""(?<![\w.$])(?:CURRENT_TIMESTAMP|CURRENT_DATE|CURRENT_TIME|GETDATE|GETUTCDATE|SYSDATE)(?!\w)"""
    r"""|(?<![\w.$])(?:NOW|CURDATE|CURTIME)\s*\(|(?<![\w.$])UNIX_TIMESTAMP\s*\(\s*\)""",
    re.I,
)
METHOD_LINE = re.compile(r"^\s*(?:Class)?Method\s", re.I)
XDATA_LINE = re.compile(r"^XData\s", re.I)
CLOCK_CLASS = re.compile(r"OcuDocket\.Core\.Clock\b")
# An Import of OcuDocket or OcuDocket.Core lets a class name the clock as Core.Clock or Clock.
IMPORTS_CORE = re.compile(r"^Import\b[^\n]*\bOcuDocket(?:\.Core)?(?![\w.])", re.I | re.M)
SHORT_CLOCK = re.compile(r"\#\#class\(\s*(?:Core\.)?Clock\s*\)", re.I)
TIME_CALLS = {"time", "time_ns", "monotonic", "monotonic_ns", "perf_counter", "perf_counter_ns", "process_time", "process_time_ns",
              "clock_gettime", "clock_gettime_ns", "localtime", "gmtime", "ctime"}
DATE_CALLS = {"now", "utcnow", "today"}
IRIS_CLOCK_CLASS = re.compile(r"%(?:Library\.)?UTC|%(?:SYSTEM|SYS)\.SYS|%(?:Library\.)?PosixTime", re.I)
IRIS_CLOCK_METHOD = re.compile(r"Now\w*|TimeStamp|Horolog|Current(?:UTC)?TimeStamp", re.I)


def object_script_lines(text, raw=frozenset()):
    """(line number, code with strings kept, code with strings blanked) of every line, comments removed.
    Comments are //, ///, ; and #; to the end of the line, and /* */ across lines. A string is "..." with "" inside.
    A line whose number is in raw is not ObjectScript (a Python method, an XData body): it is given whole, both times, and no
    comment or string in it changes how the lines after it are read."""
    found = []
    in_block = False
    for number, line in enumerate(text.split("\n"), 1):
        if number in raw:
            found.append((number, line, line))
            continue
        kept = []
        blank = []
        i = 0
        in_string = False
        while i < len(line):
            two = line[i:i + 2]
            ch = line[i]
            if in_block:
                if two == "*/":
                    in_block = False
                    i += 2
                else:
                    i += 1
                continue
            if in_string:
                if ch == '"':
                    if line[i + 1:i + 2] == '"':
                        kept.append('""')
                        blank.append("  ")
                        i += 2
                        continue
                    in_string = False
                    kept.append(ch)
                    blank.append(ch)
                else:
                    kept.append(ch)
                    blank.append(" ")
                i += 1
                continue
            if ch == '"':
                in_string = True
                kept.append(ch)
                blank.append(ch)
                i += 1
                continue
            if two == "/*":
                in_block = True
                i += 2
                continue
            if two == "//" or ch == ";":
                break
            kept.append(ch)
            blank.append(ch)
            i += 1
        found.append((number, "".join(kept), "".join(blank)))
    return found


def python_method_spans(text):
    """(first body line, body text) of every method of a class written in Python, and the set of the lines the methods occupy."""
    lines = text.split("\n")
    spans = []
    covered = set()
    for start, body in python_methods(text):
        brace = start - 1
        while brace < len(lines) and lines[brace] != "{":
            brace += 1
        count = len(body.split("\n")) if body else 0
        spans.append((brace + 2, body))
        covered.update(range(start, brace + 2 + count + 1))
    return spans, covered


def xdata_lines(text):
    """The line numbers of the bodies of a class's XData blocks, from the line after the header's { to the line before its }."""
    lines = text.split("\n")
    inside = set()
    i = 0
    while i < len(lines):
        if XDATA_LINE.match(lines[i]):
            while i < len(lines) and lines[i] != "{":
                i += 1
            i += 1
            while i < len(lines) and lines[i] != "}":
                inside.add(i + 1)
                i += 1
        i += 1
    return inside


def scan_object_script(root, names):
    bad = []
    for name in names:
        if name in EXEMPT or not (name.startswith("src/") and name.endswith(OS_EXTENSIONS) or name.startswith("docker/") and name.endswith(".cos") and name.count("/") == 1):
            continue
        text = text_of(root, name)
        python = python_method_spans(text)[1] if name.endswith(".cls") else set()
        xdata = xdata_lines(text) if name.endswith(".cls") else set()
        for number, kept, blank in object_script_lines(text, python | xdata):
            if number in python:
                continue
            found = OS_READS.search(blank) or OS_PYTHON_IMPORT.search(kept)
            if not found and not METHOD_LINE.match(kept):
                found = SQL_READS.search(kept)
            if found:
                bad.append("%s:%d reads the clock: %s" % (name, number, found.group(0).strip()))
    return bad


def iris_clock_class(node):
    """The class name when node is a call such as iris.cls("%Library.UTC") that names an IRIS clock class, else ""."""
    if isinstance(node, ast.Call) and node.args and isinstance(node.args[0], ast.Constant) and isinstance(node.args[0].value, str) \
            and IRIS_CLOCK_CLASS.fullmatch(node.args[0].value):
        return node.args[0].value
    return ""


def clock_reads_in_python(source, offset=0):
    """(line, text) of every clock read in Python source, by its syntax tree."""
    tree = ast.parse(source)
    time_modules = {"time"}
    time_names = {}
    date_classes = {"datetime", "date"}
    docstrings = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for alias in node.names:
                if alias.name == "time":
                    time_modules.add(alias.asname or "time")
        elif isinstance(node, ast.ImportFrom) and node.level == 0:
            for alias in node.names:
                if node.module == "time" and alias.name == "*":
                    time_names.update({name: name for name in TIME_CALLS})
                if node.module == "time" and alias.name in TIME_CALLS:
                    time_names[alias.asname or alias.name] = alias.name
                if node.module == "datetime" and alias.name in ("datetime", "date"):
                    date_classes.add(alias.asname or alias.name)
        elif isinstance(node, (ast.Module, ast.ClassDef, ast.FunctionDef, ast.AsyncFunctionDef)) and node.body \
                and isinstance(node.body[0], ast.Expr) and isinstance(node.body[0].value, ast.Constant):
            docstrings.add(id(node.body[0].value))
    found = []
    for node in ast.walk(tree):
        if isinstance(node, ast.Constant) and isinstance(node.value, str) and id(node) not in docstrings:
            word = SQL_READS.search(node.value)
            if word:
                found.append((node.lineno + offset, "SQL %s" % word.group(0).strip()))
            continue
        if not isinstance(node, ast.Call):
            continue
        func = node.func
        if isinstance(func, ast.Name) and func.id in time_names:
            found.append((node.lineno + offset, "%s()" % time_names[func.id]))
        elif isinstance(func, ast.Attribute):
            value = func.value
            if func.attr in TIME_CALLS and isinstance(value, ast.Name) and value.id in time_modules:
                found.append((node.lineno + offset, "time.%s()" % func.attr))
            elif iris_clock_class(value) and IRIS_CLOCK_METHOD.fullmatch(func.attr):
                found.append((node.lineno + offset, "%s.%s()" % (iris_clock_class(value), func.attr)))
            elif func.attr in DATE_CALLS:
                last = value.id if isinstance(value, ast.Name) else value.attr if isinstance(value, ast.Attribute) else ""
                if last in date_classes:
                    found.append((node.lineno + offset, "%s.%s()" % (last, func.attr)))
    return sorted(found)


def scan_python(root, names):
    bad = []
    for name in names:
        if name in EXEMPT:
            continue
        if name.startswith("python/") and name.endswith(".py"):
            try:
                reads = clock_reads_in_python(text_of(root, name))
            except SyntaxError as error:
                bad.append("%s:%s is not valid Python" % (name, error.lineno))
                continue
            bad.extend("%s:%d reads the clock: %s" % (name, line, what) for line, what in reads)
        elif name.startswith("src/") and name.endswith(".cls"):
            for first, body in python_method_spans(text_of(root, name))[0]:
                try:
                    reads = clock_reads_in_python(textwrap.dedent(body), first - 1)
                except SyntaxError:
                    bad.append("%s:%d has a Python method that is not valid Python" % (name, first))
                    continue
                bad.extend("%s:%d reads the clock: %s" % (name, line, what) for line, what in reads)
    return bad


def scan_clock_calls(root, names):
    bad = []
    for name in names:
        if name in EXEMPT:
            continue
        text = text_of(root, name)
        if name.startswith("python/ocudocket/") and name.endswith(".py"):
            for number, line in enumerate(text.split("\n"), 1):
                if not line.lstrip().startswith("#") and CLOCK_CLASS.search(line):
                    bad.append("%s:%d calls OcuDocket.Core.Clock" % (name, number))
        elif name.startswith(("src/OcuDocket/Rules/", "src/OcuDocket/BI/")) and name.endswith(OS_EXTENSIONS):
            raw = (python_method_spans(text)[1] | xdata_lines(text)) if name.endswith(".cls") else set()
            imports = IMPORTS_CORE.search(text) is not None
            for number, kept, blank in object_script_lines(text, raw):
                if CLOCK_CLASS.search(kept) or (imports and SHORT_CLOCK.search(kept)):
                    bad.append("%s:%d calls OcuDocket.Core.Clock" % (name, number))
    return bad


RULES = [
    ("AD-3 (a)", "no ObjectScript or SQL clock read outside OcuDocket.Core.Clock", scan_object_script),
    ("AD-3 (b)", "no Python clock read in python/ or in a method written in Python", scan_python),
    ("AD-3 (c)", "python/ocudocket, OcuDocket.Rules and OcuDocket.BI never call OcuDocket.Core.Clock", scan_clock_calls),
]


def check(root):
    names = files(root)
    failed = 0
    for label, text, rule in RULES:
        bad = rule(root, names)
        if bad:
            failed += 1
            print("FAIL %s: %s: %s" % (label, text, "; ".join(bad)))
        else:
            print("PASS %s: %s" % (label, text))
    return 1 if failed else 0


def main(argv):
    if len(argv) in (2, 3) and argv[1] == "check":
        return check(os.path.abspath(argv[2]) if len(argv) == 3 else DEFAULT_ROOT)
    sys.stderr.write("usage: ci/clock.py check [root]\n")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
