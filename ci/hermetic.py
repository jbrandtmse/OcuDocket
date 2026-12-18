#!/usr/bin/env python3
"""Checks that no test or CI path can reach the real weather service (Python standard library only; no instance is needed).

  ci/hermetic.py check [root]    one PASS or FAIL line per rule; exit 1 on any FAIL, each failure naming file:line

root is the folder that holds ci/, src/ and .github/ (default: this repository). A hermetic weather source is an empty value (no
fetch), or an http or https address whose host is localhost, 127.0.0.1 or ends in .invalid. The rules:
  (a) the pins exist: ci/stack.sh writes OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid into every stack's .env,
      ci/install-tier/lib.sh (tree_env) into every README-install tree's .env, and ci/bare-compose.yml gives the bare container the
      same value;
  (b) every literal OCUDOCKET_WEATHER_SOURCE=<address> or OCUDOCKET_WEATHER_SOURCE: <address> in ci/, .github/, web/,
      python/tests/, src/OcuDocket/Test/, docker/ and any compose file is hermetic (a value that is a shell, make or format
      placeholder is not an address and is not judged). This script and ci/tests/hermetic.test.sh hold the mutants and are exempt;
  (c) the real service's host name appears only in the files of ALLOWED_HOST_FILES: the product's default, the reader and the
      recording tool, the recorded sample, the notices, the documents, and the tests that name it to refuse it;
  (d) no workflow or action file under .github/ runs install.sh, docker compose up, run, start or create, or docker run, start or
      create, or starts a container through a services:, container: or uses: docker:// key: every instance of a job comes from
      ci/tier.sh or ci/install-tier.sh, which build it through ci/stack.sh or tree_env, where the weather source is pinned.
"""
import fnmatch
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from layers import files, text_of  # noqa: E402  (the source listing and reading the scans share)

DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VARIABLE = "OCUDOCKET_WEATHER_SOURCE"
REAL_HOST = "api." + "weather" + ".gov"
EXEMPT = {"ci/hermetic.py", "ci/tests/hermetic.test.sh"}
SCANNED_PREFIXES = ("ci/", ".github/", "web/", "python/tests/", "src/OcuDocket/Test/", "docker/")
ALLOWED_HOST_FILES = (
    "src/OcuDocket/Core/Config.cls",
    "src/OcuDocket/Test/Core/ConfigTest.cls",
    "python/ocudocket_io/weather*.py",
    "ci/weather.py",
    "ci/hermetic.py",
    "ci/tests/hermetic.test.sh",
    "ci/tests/stack-sh.test.sh",
    "ci/tests/tier.test.sh",
    "data/weather-sample*.json",
    ".env.example",
    "THIRD-PARTY-NOTICES.md",
    "README.md",
    "docs/*",
    "_bmad*/*",
    ".claude/*",
)
BINARY_SUFFIXES = (".png", ".jpg", ".jpeg", ".gif", ".ico", ".woff", ".woff2", ".ttf", ".eot", ".pdf", ".zip", ".gz", ".tar", ".whl", ".webp", ".mp4")
LITERAL = re.compile(VARIABLE + r"""["']?\]?[ \t]*[=:][ \t]*["']?([^\s"'`\\)$]*)""")
WORKFLOW_RUN = re.compile(r"""(?<![\w-])install\.sh\b|\bdocker[ -]compose\b(?:[ \t]+-{1,2}[\w-]+(?:[ \t=]+[^\s-][^\s]*)?)*[ \t]+(?:up|run|start|create)\b|\bdocker[ \t]+(?:container[ \t]+)?(?:run|start|create)\b""")
WORKFLOW_CONTAINER = re.compile(r"""^\s*(?:services|container)\s*:|\buses:\s*["']?docker://""")
STACK_PIN_VALUE = re.compile(r'^\s*weather_pin="https://weather-source\.invalid"\s*$')
STACK_PIN_WRITE = re.compile(r"""^\s*printf\s+'OCUDOCKET_WEATHER_SOURCE=%s\\n'\s+"\$weather_pin"\s*$""")
TREE_PIN_WRITE = re.compile(r"""^\s*printf\s+'OCUDOCKET_WEATHER_SOURCE=https://weather-source\.invalid\\n'\s*>>\s*"\$env"\s*$""")
COMPOSE_PIN = re.compile(r"^\s*" + VARIABLE + r":\s*https://weather-source\.invalid\s*$")


def hermetic(value):
    """Whether the weather source value reaches no real service: empty, or an http(s) address on localhost, 127.0.0.1 or .invalid."""
    if value == "":
        return True
    value = value.lower()
    if not (value.startswith("http://") or value.startswith("https://")):
        return False
    host = value.split("://", 1)[1]
    for mark in "/?#":
        host = host.split(mark, 1)[0]
    host = host.rsplit("@", 1)[-1].split(":", 1)[0]
    return host in ("127.0.0.1", "localhost") or (host.endswith(".invalid") and len(host) > len(".invalid"))


def is_comment(line):
    stripped = line.lstrip()
    return stripped.startswith("#") or stripped.startswith("//")


def is_label(line):
    """A workflow line that only names a step or a job: it runs nothing."""
    return re.match(r"^\s*(?:-\s+)?(?:name|description):", line) is not None


def lines_of(root, name):
    return text_of(root, name).split("\n")


def has_line(root, name, pattern):
    """The 1-based number of the first line of the file, a comment aside, that matches the pattern; 0 when none does."""
    for number, line in enumerate(lines_of(root, name), 1):
        if not is_comment(line) and pattern.search(line):
            return number
    return 0


def rule_a(root):
    problems = []
    checks = (
        ("ci/stack.sh", STACK_PIN_VALUE, 'weather_pin="https://weather-source.invalid"'),
        ("ci/stack.sh", STACK_PIN_WRITE, "the write_env line that writes the pin"),
        ("ci/install-tier/lib.sh", TREE_PIN_WRITE, "the tree_env line that writes the pin"),
        ("ci/bare-compose.yml", COMPOSE_PIN, "OCUDOCKET_WEATHER_SOURCE: https://weather-source.invalid"),
    )
    for name, pattern, what in checks:
        if not os.path.isfile(os.path.join(root, name)):
            problems.append("%s: the file is missing" % name)
        elif not has_line(root, name, pattern):
            problems.append("%s: the pin is missing (%s)" % (name, what))
    return problems


def scanned(name):
    if name in EXEMPT:
        return False
    if name.startswith(SCANNED_PREFIXES):
        return True
    base = os.path.basename(name)
    return bool(re.match(r"^(?:docker-)?compose[\w.-]*\.ya?ml$", base))


def rule_b(root, names):
    problems = []
    for name in names:
        if not scanned(name) or name.lower().endswith(BINARY_SUFFIXES):
            continue
        for number, line in enumerate(lines_of(root, name), 1):
            for match in LITERAL.finditer(line):
                value = match.group(1)
                if value.lower().startswith(("http://", "https://")) and not hermetic(value):
                    problems.append("%s:%d: %s=%s" % (name, number, VARIABLE, value))
    return problems


def rule_c(root, names):
    problems = []
    for name in names:
        if name.lower().endswith(BINARY_SUFFIXES) or any(fnmatch.fnmatch(name, pattern) for pattern in ALLOWED_HOST_FILES):
            continue
        path = os.path.join(root, name)
        try:
            if os.path.getsize(path) > 4 * 1024 * 1024:
                continue
        except OSError:
            continue
        for number, line in enumerate(lines_of(root, name), 1):
            if REAL_HOST in line.lower():
                problems.append("%s:%d: names the real service" % (name, number))
                break
    return problems


def rule_d(root, names):
    problems = []
    for name in names:
        if not (name.startswith(".github/") and name.endswith((".yml", ".yaml"))):
            continue
        for number, line in enumerate(lines_of(root, name), 1):
            if not is_comment(line) and not is_label(line) and (WORKFLOW_RUN.search(line) or WORKFLOW_CONTAINER.search(line)):
                problems.append("%s:%d: %s" % (name, number, line.strip()[:100]))
    return problems


def check(root):
    names = files(root)
    results = (
        ("(a)", "the pins are in ci/stack.sh, ci/install-tier/lib.sh and ci/bare-compose.yml", rule_a(root)),
        ("(b)", "every literal weather source in a test or CI file is hermetic", rule_b(root, names)),
        ("(c)", "the real service's host name is in the allowed files only", rule_c(root, names)),
        ("(d)", "no workflow starts an instance except through ci/ scripts", rule_d(root, names)),
    )
    failed = False
    for label, text, problems in results:
        if problems:
            failed = True
            print("FAIL %s %s: %s" % (label, text, "; ".join(problems[:5]) + (" (and %d more)" % (len(problems) - 5) if len(problems) > 5 else "")))
        else:
            print("PASS %s %s" % (label, text))
    return 1 if failed else 0


def main(argv):
    if len(argv) < 2 or argv[1] != "check" or len(argv) > 3:
        print("usage: ci/hermetic.py check [root]", file=sys.stderr)
        return 2
    return check(os.path.abspath(argv[2]) if len(argv) == 3 else DEFAULT_ROOT)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
