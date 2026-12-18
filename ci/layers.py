#!/usr/bin/env python3
"""Checks the layer rules of the architecture (AD-1) from the source files (Python standard library only; no instance is needed).

  ci/layers.py check [root]    one PASS or FAIL line per rule; exit 1 on any FAIL

root is the folder that holds src/ and python/ (default: this repository). The rules:
  (a) python/ocudocket/ is the pure core: it imports only the standard library, and none of the modules that reach the world
      (iris, os, io, time, socket, ssl, urllib, http, subprocess, pathlib, shutil, glob, tempfile, sqlite3, requests, asyncio,
      and the other file, network and operating-system modules listed in BANNED_MODULES), and it calls none of open, getenv,
      get_data, .now, .today, .utcnow, .fromtimestamp;
  (b) only the classes under src/OcuDocket/Rules/ import ocudocket*, as a %SYS.Python Import or as an import in a method
      written in Python;
  (c) only src/OcuDocket/Product/ and src/OcuDocket/Test/Product/ call a product class (from ObjectScript, or from Python
      with iris.cls) or its REST API, extend one, or write a product table (INTO, FROM and %keywords optional, as SQL allows);
  (d) nothing reloads a module: no call of reload( in python/ or src/;
  (e) nothing is installed with the Python package installer: no requirements file, no wheel, and no command that runs it
      (pip, pip3, pip3.12, irispip) or bootstraps it, outside docs/ and _bmad*. The one exception is the Superset service's image
      (owner ruling U-64): superset/Dockerfile may hold exactly the two install lines of SUPERSET_INSTALLS, each once, and nothing
      else of the installer.
"""
import ast
import os
import re
import subprocess
import sys

DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BANNED_MODULES = {
    "iris", "os", "io", "time", "socket", "ssl", "urllib", "http", "subprocess", "pathlib", "shutil", "glob", "tempfile",
    "sqlite3", "requests", "asyncio", "ftplib", "smtplib", "poplib", "imaplib", "xmlrpc", "socketserver", "webbrowser",
    "fileinput", "linecache", "zipfile", "shelve", "dbm", "getpass", "ctypes", "mmap", "posix", "nt", "_io",
}
BANNED_CALLS = {"open", "getenv", "get_data", "now", "today", "utcnow", "fromtimestamp"}
SKIPPED = {".git", "irislib", "irissys", "node_modules", ".worktrees", "__pycache__", ".claude", "release-tree"}

PY_IMPORT = re.compile(r"^\s*(?:import\s+(?:[\w.]+\s*,\s*)*ocudocket|from\s+ocudocket)", re.M)
PY_DYNAMIC = re.compile(r"""(?:import_module|__import__)\(\s*["']ocudocket""")
OS_IMPORT = re.compile(r"""Import\(\s*"ocudocket""")
PRODUCT_USE = re.compile(
    r"""##class\(SC\.|\$ClassMethod\("SC\.|\$ZOBJCLASSMETHOD\("SC\.|^Class\s+\S+\s+Extends\s+\(?[^{\[\n]*\bSC\.|/api/SC/|\bsourceClass\s*=\s*"SC\.|\biris\.cls\(\s*["']SC\.""",
    re.M | re.I,
)
PRODUCT_SQL = re.compile(
    r"\b(?:INSERT\b[^;\n]{0,30}?\bINTO|(?:INSERT|UPDATE|DELETE)(?:\s+%\w+)*(?:\s+FROM)?|TRUNCATE\s+TABLE|LOAD\s+DATA\b[^;\n]{0,80}?\bINTO(?:\s+TABLE)?)\s+SC_",
    re.I,
)
PIP = re.compile(r"(?:\b|iris)" + "pip" + r"(?:3(?:\.\d+)?)?\s+install\b|\b" + "ensure" + "pip" + r"\b")
REQUIREMENTS = re.compile(r"requirements.*\.txt")
SUPERSET_DOCKERFILE = "superset/Dockerfile"
_UV = "RUN uv " + "pip" + " install --python /app/.venv/bin/python --no-cache --no-deps "
SUPERSET_INSTALLS = (
    _UV + "sqlalchemy-iris==0.18.1",
    _UV + "--no-build-isolation /tmp/ocudocket_superset",
)


def files(root):
    """The relative paths of the tracked and untracked, not ignored files of root; every file when root is not a git work tree."""
    try:
        out = subprocess.run(
            ["git", "-C", root, "ls-files", "--cached", "--others", "--exclude-standard", "-z"],
            check=True, capture_output=True,
        ).stdout.decode("utf-8", "replace")
        found = [name for name in out.split("\0") if name]
        top = subprocess.run(["git", "-C", root, "rev-parse", "--show-toplevel"], check=True, capture_output=True).stdout.decode().strip()
        if os.path.realpath(top) == os.path.realpath(root):
            return sorted(name for name in found if os.path.isfile(os.path.join(root, name)) and not set(name.split("/")) & SKIPPED)
    except (OSError, subprocess.CalledProcessError):
        pass
    found = []
    for folder, dirs, names in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIPPED]
        for name in names:
            found.append(os.path.relpath(os.path.join(folder, name), root).replace(os.sep, "/"))
    return sorted(found)


def text_of(root, name):
    try:
        with open(os.path.join(root, name), encoding="utf-8", errors="replace") as handle:
            return handle.read()
    except OSError:
        return ""


def line_of(text, index):
    return text.count("\n", 0, index) + 1


def python_methods(text):
    """(first line number, body text) of every method of a class written in Python."""
    lines = text.split("\n")
    found = []
    i = 0
    while i < len(lines):
        if re.match(r"^(Class)?Method\s", lines[i]):
            start = i
            header = []
            while i < len(lines) and lines[i] != "{":
                header.append(lines[i])
                i += 1
                if i < len(lines) and re.match(r"^(Class)?Method\s", lines[i]):
                    break
            if i < len(lines) and lines[i] == "{" and re.search(r"Language\s*=\s*python", " ".join(header), re.I):
                body = []
                i += 1
                while i < len(lines) and lines[i] != "}":
                    body.append(lines[i])
                    i += 1
                found.append((start + 1, "\n".join(body)))
            continue
        i += 1
    return found


def rule_a(root, names):
    bad = []
    stdlib = sys.stdlib_module_names
    for name in names:
        if not (name.startswith("python/ocudocket/") and name.endswith(".py")):
            continue
        try:
            tree = ast.parse(text_of(root, name))
        except SyntaxError as error:
            bad.append("%s:%s is not valid Python" % (name, error.lineno))
            continue
        for node in ast.walk(tree):
            modules = []
            if isinstance(node, ast.Import):
                modules = [alias.name for alias in node.names]
            elif isinstance(node, ast.ImportFrom) and node.level == 0:
                modules = [node.module or ""]
            for module in modules:
                top = module.split(".")[0]
                if top == "ocudocket":
                    continue
                if top in BANNED_MODULES or top not in stdlib:
                    bad.append("%s:%d imports %s" % (name, node.lineno, module))
            if isinstance(node, ast.Call):
                func = node.func
                called = func.id if isinstance(func, ast.Name) else func.attr if isinstance(func, ast.Attribute) else ""
                if called in BANNED_CALLS:
                    bad.append("%s:%d calls %s" % (name, node.lineno, called))
    return bad


def rule_b(root, names):
    bad = []
    for name in names:
        if not name.endswith(".cls") or name.startswith("src/OcuDocket/Rules/"):
            continue
        text = text_of(root, name)
        for match in OS_IMPORT.finditer(text):
            bad.append("%s:%d imports ocudocket with %%SYS.Python" % (name, line_of(text, match.start())))
        for line, body in python_methods(text):
            if PY_IMPORT.search(body) or PY_DYNAMIC.search(body):
                bad.append("%s:%d has a Python method that imports ocudocket" % (name, line))
    return bad


def rule_c(root, names):
    bad = []
    for name in names:
        in_scope = name.endswith(".cls") and name.startswith("src/") or name.startswith("python/") and name.endswith(".py")
        if not in_scope or name.startswith(("src/OcuDocket/Product/", "src/OcuDocket/Test/Product/")):
            continue
        text = text_of(root, name)
        for pattern in (PRODUCT_USE, PRODUCT_SQL):
            for match in pattern.finditer(text):
                if name.startswith("src/OcuDocket/BI/") and match.group(0).lower().startswith("sourceclass"):
                    continue
                bad.append("%s:%d reaches the product: %s" % (name, line_of(text, match.start()), match.group(0).strip()[:40]))
    return bad


def rule_d(root, names):
    bad = []
    for name in names:
        if (name.startswith("python/") and name.endswith(".py")) or (name.startswith("src/") and name.endswith(".cls")):
            text = text_of(root, name)
            for match in re.finditer(r"\breload\(", text):
                bad.append("%s:%d calls reload(" % (name, line_of(text, match.start())))
    return bad


def rule_e(root, names):
    bad = []
    for name in names:
        if name.startswith(("docs/", "_bmad")):
            continue
        if REQUIREMENTS.fullmatch(os.path.basename(name)):
            bad.append("%s is a requirements file" % name)
            continue
        if name.endswith(".whl"):
            bad.append("%s is a wheel" % name)
            continue
        text = text_of(root, name)
        allowed = list(SUPERSET_INSTALLS) if name == SUPERSET_DOCKERFILE else []
        for match in PIP.finditer(text):
            line = text.split("\n")[line_of(text, match.start()) - 1].strip()
            if line in allowed:
                allowed.remove(line)
                continue
            bad.append("%s:%d runs the Python package installer" % (name, line_of(text, match.start())))
    return bad


RULES = [
    ("AD-1 (a)", "python/ocudocket imports only the standard library, reaches no file, clock, environment or network", rule_a),
    ("AD-1 (b)", "only the classes under src/OcuDocket/Rules/ import ocudocket", rule_b),
    ("AD-1 (c)", "only src/OcuDocket/Product/ reaches the product's classes, its REST API and its tables", rule_c),
    ("AD-1 (d)", "nothing reloads a module", rule_d),
    ("AD-1 (e)", "nothing is installed with the Python package installer, and no requirements file or wheel exists", rule_e),
]


def check(root):
    names = files(root)
    failed = 0
    for label, text, rule in RULES:
        bad = rule(root, names)
        if bad:
            failed += 1
            print("FAIL %s: %s: %s" % (label, text, "; ".join(bad[:5]) + ("; and %d more" % (len(bad) - 5) if len(bad) > 5 else "")))
        else:
            print("PASS %s: %s" % (label, text))
    return 1 if failed else 0


def main(argv):
    if len(argv) in (2, 3) and argv[1] == "check":
        return check(os.path.abspath(argv[2]) if len(argv) == 3 else DEFAULT_ROOT)
    sys.stderr.write("usage: ci/layers.py check [root]\n")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
