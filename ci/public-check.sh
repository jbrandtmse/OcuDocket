#!/usr/bin/env bash
# The check that runs before a tree or a history becomes public. Starts nothing, changes nothing, needs bash, git and python3.
#   ci/public-check.sh tree <dir>                  scan every file of the folder
#   ci/public-check.sh history <repo> <rev>...     scan every blob and every commit message reachable from the revisions, and every path
#                                                  of their history, once
# One PASS line per category when it finds nothing; otherwise one FAIL line per hit, "FAIL <category>: <file>:<line>" (a history FAIL
# also names the blob and the first commit that holds it; a commit message is named "commit <sha> message:<line>"). A FAIL line never prints what matched. Exit 0 when nothing fails, 1 on
# any FAIL, 2 on a usage error. The categories:
#   machine-path      an absolute path of a machine: /Users/<name>, /home/<name> (not runner), a scratch folder of macOS (the two
#                     under /private, and /var/folders)
#   private-key       a PEM private key header, or the header of an armored PGP private key
#   token             a GitHub token (ghp_, gho_, ghu_, ghs_, ghr_, github_pat_), an AWS access key id (AKIA..., ASIA...), an Anthropic
#                     API key (sk-ant-) or a Slack token (xox...)
#   reference-stub    the first line of an exported class that has no source: "// DEPLOYED WITHOUT SOURCE"
#   reference-header  the notice line that every file of the reference source carries
#   reference-path    a file or folder named irislib or irissys
# The reference-header pattern is the one notice line of the reference source: 7,066 of the 7,096 class, include and routine files of
# the two reference folders carry it (the other 30 are routines with no header), and no tracked file of this repository does. The
# patterns are written so that this script does not match itself.
# A hit whose text is listed in ALLOW below, in a file under the listed folder, passes: each entry is a made-up name that a test
# writes on purpose, with its reason.
set -u

if [ $# -lt 1 ]; then
  echo "usage: ci/public-check.sh tree <dir> | history <repo> <rev>..." >&2
  exit 2
fi

exec python3 -I - "$@" <<'PY'
import os
import re
import subprocess
import sys
import tempfile

CATEGORIES = ("machine-path", "private-key", "token", "reference-stub", "reference-header", "reference-path")

# (category, folder prefix, matched text, reason)
ALLOW = (
    ("machine-path", "ci/tests/", b"/Us" b"ers/someone", "a made-up user name that the static check's tests write into a fixture on purpose"),
    ("machine-path", "python/tests/test_tableau_workbook.py", b"/Us" b"ers/x", "a made-up path that the workbook's test checks the workbook does not hold"),
    ("machine-path", "python/tests/test_tableau_workbook.py", b"/ho" b"me/x", "a made-up path that the workbook's test checks the workbook does not hold"),
)

EDGE = rb"(?<![A-Za-z0-9._~-])"
PATTERNS = {
    "machine-path": re.compile(
        EDGE + rb"(?:/Users/[A-Za-z0-9._-]+|/home/(?!runner(?![A-Za-z0-9._-]))[A-Za-z0-9._-]+|/private/(?:tmp|var)/|/var/fol[d]ers/)"
    ),
    "private-key": re.compile(rb"-----BEGIN (?:[A-Z0-9]+ )*PRIVATE KEY(?: BLOCK)?-----"),
    "token": re.compile(
        rb"(?<![A-Za-z0-9])(?:gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{22,}|(?:AKIA|ASIA)[0-9A-Z]{16}|sk-ant-[A-Za-z0-9_-]{20,}|xox[baprs]-[A-Za-z0-9-]{10,})"
    ),
    "reference-stub": re.compile(rb"^//[ \t]*DEPLOYED WITHOUT SOURCE", re.M),
    "reference-header": re.compile(rb"^[ \t/*#;]*Confidential property of Inter[S]ystems Corporation", re.M),
}
REFERENCE_PATH = re.compile(r"^(?:.*/)?(?:irislib|irissys)(?=/|$)")
CAP = 200


def allowed(category, path, text):
    for cat, folder, literal, _reason in ALLOW:
        if cat == category and path.startswith(folder) and text == literal:
            return True
    return False


def scan(path, data):
    """Yield (category, line) for every hit in the content of one file."""
    if b"\0" in data[:8192]:
        return
    for category, pattern in PATTERNS.items():
        for match in pattern.finditer(data):
            if allowed(category, path, match.group(0)):
                continue
            yield category, data.count(b"\n", 0, match.start()) + 1


class Report:
    def __init__(self):
        self.hits = {category: [] for category in CATEGORIES}
        self.seen = set()

    def add(self, category, text):
        if (category, text) not in self.seen:
            self.seen.add((category, text))
            self.hits[category].append(text)

    def finish(self):
        failed = False
        for category in CATEGORIES:
            lines = self.hits[category]
            if not lines:
                print("PASS " + category)
                continue
            failed = True
            for text in lines[:CAP]:
                print("FAIL %s: %s" % (category, text))
            if len(lines) > CAP:
                print("FAIL %s: and %d more" % (category, len(lines) - CAP))
        return 1 if failed else 0


def git(repo, *args, **kwargs):
    return subprocess.run(["git", "-C", repo, "-c", "core.quotepath=off", "-c", "log.showRoot=true"] + list(args), capture_output=True, **kwargs)


def tree_mode(folder):
    if not os.path.isdir(folder):
        print("public-check: %s is not a folder" % folder, file=sys.stderr)
        return 2
    report = Report()
    for top, dirs, files in os.walk(folder):
        dirs[:] = sorted(d for d in dirs if d != ".git")
        for name in sorted(files + dirs):
            if name in ("irislib", "irissys"):
                report.add("reference-path", os.path.relpath(os.path.join(top, name), folder).replace(os.sep, "/"))
        for name in sorted(files):
            full = os.path.join(top, name)
            rel = os.path.relpath(full, folder).replace(os.sep, "/")
            if os.path.islink(full) or not os.path.isfile(full):
                continue
            with open(full, "rb") as handle:
                data = handle.read()
            for category, line in scan(rel, data):
                report.add(category, "%s:%d" % (rel, line))
    return report.finish()


def history_mode(repo, revs):
    if not os.path.isdir(repo) or git(repo, "rev-parse", "--git-dir").returncode != 0:
        print("public-check: %s is not a repository" % repo, file=sys.stderr)
        return 2
    for rev in revs:
        if git(repo, "rev-parse", "--verify", "--quiet", rev + "^{commit}").returncode != 0:
            print("public-check: %s is not a revision of %s" % (rev, repo), file=sys.stderr)
            return 2
    report = Report()

    # Every path of the history and every blob it adds, each with the first commit that holds it (oldest first; merges against each parent).
    first = {}
    first_blob = {}
    log = git(repo, "log", "--reverse", "--no-renames", "-m", "--raw", "--no-abbrev", "--format=%x01%h", *revs)
    if log.returncode != 0:
        print("public-check: git log failed", file=sys.stderr)
        return 2
    commit = ""
    for raw in log.stdout.decode("utf-8", "replace").split("\n"):
        if raw.startswith("\x01"):
            commit = raw[1:]
        elif raw.startswith(":"):
            fields, _, path = raw.partition("\t")
            first.setdefault(path, commit)
            first_blob.setdefault(fields.split()[3], commit)
    for path, commit in first.items():
        reference = REFERENCE_PATH.match(path)
        if reference:
            report.add("reference-path", "%s (first commit %s)" % (reference.group(0), commit))

    # Every commit message reachable from the revisions: a machine path or a token there is public too.
    messages = git(repo, "log", "--format=%x01%h%x02%B", *revs)
    if messages.returncode != 0:
        print("public-check: git log failed", file=sys.stderr)
        return 2
    for chunk in messages.stdout.split(b"\x01"):
        sha, _, body = chunk.partition(b"\x02")
        for category, line in sorted(set(scan("", body))):
            report.add(category, "commit %s message:%d" % (sha.decode("ascii", "replace"), line))

    # Every blob reachable from the revisions, once.
    listing = git(repo, "rev-list", "--objects", *revs)
    if listing.returncode != 0:
        print("public-check: git rev-list failed", file=sys.stderr)
        return 2
    names = {}
    for raw in listing.stdout.decode("utf-8", "replace").split("\n"):
        if raw:
            sha, _, name = raw.partition(" ")
            names[sha] = name
    with tempfile.TemporaryDirectory(prefix="ocd-pubcheck.", dir=os.environ.get("TMPDIR") or None) as tmp:
        if not scan_blobs(repo, names, first_blob, tmp, report):
            print("public-check: git cat-file failed, so the history's blobs were not all scanned", file=sys.stderr)
            return 2
    return report.finish()


def scan_blobs(repo, names, first_blob, tmp, report):
    """Scan every blob of names; False when git could not list or read them all."""
    shas_file = os.path.join(tmp, "shas")
    with open(shas_file, "w") as handle:
        handle.write("".join(sha + "\n" for sha in names))
    with open(shas_file, "rb") as handle:
        checked = subprocess.run(
            ["git", "-C", repo, "cat-file", "--batch-check=%(objectname) %(objecttype)"], stdin=handle, capture_output=True
        )
    if checked.returncode != 0:
        return False
    blobs = [line.split()[0] for line in checked.stdout.decode().split("\n") if line.endswith(" blob")]
    blobs_file = os.path.join(tmp, "blobs")
    with open(blobs_file, "w") as handle:
        handle.write("".join(sha + "\n" for sha in blobs))
    with open(blobs_file, "rb") as handle:
        proc = subprocess.Popen(["git", "-C", repo, "cat-file", "--batch"], stdin=handle, stdout=subprocess.PIPE)
        stream = proc.stdout
        for _ in blobs:
            head = stream.readline().split()
            if len(head) != 3 or head[1] != b"blob":
                proc.kill()
                proc.wait()
                return False
            size = int(head[2])
            data = stream.read(size)
            stream.read(1)
            path = names.get(head[0].decode(), "")
            hits = set(scan(path, data))
            if not hits:
                continue
            where = first_blob.get(head[0].decode(), "unknown")
            for category, line in sorted(hits):
                report.add(category, "%s:%d (blob %s, first commit %s)" % (path, line, head[0].decode()[:10], where))
        return proc.wait() == 0


def main(argv):
    if argv[0] == "tree" and len(argv) == 2:
        return tree_mode(argv[1])
    if argv[0] == "history" and len(argv) >= 3:
        return history_mode(argv[1], argv[2:])
    print("usage: ci/public-check.sh tree <dir> | history <repo> <rev>...", file=sys.stderr)
    return 2


sys.exit(main(sys.argv[1:]))
PY
