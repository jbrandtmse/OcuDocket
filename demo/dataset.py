#!/usr/bin/env python3
"""The demo's host copy of a dataset (Python standard library only; run it with python3 -I).

  python3 -I demo/dataset.py fetch [<id> [<dir>]]   fetch the files of data/<id>/manifest.json from the pinned commit into <dir>
  python3 -I demo/dataset.py check [<id> [<dir>]]   check that copy against the manifest, with no request of any kind

<id> is a plain name (letters, digits, underscore and hyphen, beginning with a letter or digit) and defaults to supplied. <dir> is the
copy's folder, absolute or relative to this tree, and defaults to demo/dataset/<id>/. It must be a folder inside demo/dataset/ (a link
that leads out of it counts as outside); any other folder is refused with one FAIL line.

fetch runs the instance's own ocudocket_io.dataset_fetch.fetch from the python/ folder of this tree: a file already in
<dir>/upstream/ whose SHA-256 is the manifest's is reused without a request, every other file is requested over
https and must match. The copy holds upstream/ (the verified upstream bytes, the folder the daily install seeds into a new
volume) and load/. The copy is public data: its folders have mode 755 and its files mode 644, so that the one-off container
of the daily install, which runs as another user, can read it.

check makes no request: every manifest entry's file under <dir>/upstream/ must exist and have its SHA-256.

Each command prints one PASS or FAIL line and exits 0 or 1. A usage error exits 2.
"""
import hashlib
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLAIN = re.compile(r"[A-Za-z0-9][A-Za-z0-9_-]*")


def modules():
    """The instance's own fetch and manifest readers, imported from this tree's python/ (the -I flag drops the script's folder)."""
    path = os.path.join(ROOT, "python")
    if path not in sys.path:
        sys.path.insert(0, path)
    from ocudocket_io import dataset_fetch, manifest

    return dataset_fetch, manifest


class Counting:
    """The fetcher's opener, counting the requests it makes."""

    def __init__(self, module):
        self.module = module
        self.requests = 0

    def __call__(self, url):
        data = self.module.default_opener(url)
        self.requests += 1
        return data


def open_modes(target):
    """Folders 755 and files 644 under the copy, and the copy's own parent folders."""
    parent = os.path.dirname(target)
    for folder in (parent, target):
        if os.path.isdir(folder):
            os.chmod(folder, 0o755)
    for here, folders, files in os.walk(target):
        for name in folders:
            os.chmod(os.path.join(here, name), 0o755)
        for name in files:
            os.chmod(os.path.join(here, name), 0o644)


def target_of(name, where):
    """The copy's folder: the given one (relative to this tree unless absolute), else demo/dataset/<id>."""
    if where:
        return os.path.normpath(os.path.join(ROOT, where))
    return os.path.join(ROOT, "demo", "dataset", name)


def inside_copies(where):
    """True when the folder <where> (relative to this tree unless absolute) is a folder inside demo/dataset/, links resolved."""
    base = os.path.realpath(os.path.join(ROOT, "demo", "dataset"))
    target = os.path.realpath(os.path.join(ROOT, where))
    return target != base and os.path.commonpath([base, target]) == base


def fetch(name, where=None):
    folder = os.path.join(ROOT, "data", name)
    target = target_of(name, where)
    try:
        module, manifest_module = modules()
        manifest = manifest_module.load(folder)
        os.makedirs(target, exist_ok=True)
        opener = Counting(module)
        problem = module.fetch(folder, target, opener=opener)
    except Exception as error:
        print("FAIL %s: %s" % (name, error))
        return 1
    finally:
        open_modes(target)
    count = len(manifest["files"])
    if problem is None:
        print("PASS %s: %d files match their sha256 in %s (%d fetched, %d reused)" % (name, count, target, opener.requests, count - opener.requests))
        return 0
    what = "could not be fetched from" if problem["problem"] == "fetch" else "does not match its sha256, fetched from"
    print("FAIL %s: %s (%s) %s %s" % (name, problem["file"], problem["path"], what, problem["url"]))
    return 1


def check(name, where=None):
    folder = os.path.join(ROOT, "data", name)
    target = target_of(name, where)
    try:
        module, manifest_module = modules()
        manifest = manifest_module.load(folder)
        module.validate(manifest)
    except Exception as error:
        print("FAIL %s: %s" % (name, error))
        return 1
    for entry in manifest["files"]:
        stored = os.path.join(target, "upstream", *entry["path"].split("/"))
        try:
            with open(stored, "rb") as handle:
                digest = hashlib.sha256(handle.read()).hexdigest()
        except OSError:
            print("FAIL %s: %s (%s) is missing from %s" % (name, entry["file"], entry["path"], os.path.join(target, "upstream")))
            return 1
        if digest != entry["sha256"]:
            print("FAIL %s: %s (%s) does not match its sha256" % (name, entry["file"], entry["path"]))
            return 1
    print("PASS %s: %d files match their sha256 in %s" % (name, len(manifest["files"]), os.path.join(target, "upstream")))
    return 0


def main(argv):
    args = argv[1:]
    if not args or args[0] not in ("fetch", "check") or len(args) > 3:
        print("usage: python3 -I demo/dataset.py fetch|check [<id> [<dir>]]", file=sys.stderr)
        return 2
    name = args[1] if len(args) >= 2 else "supplied"
    where = args[2] if len(args) == 3 else None
    if PLAIN.fullmatch(name) is None:
        print("FAIL %r is not a plain dataset name" % (name,))
        return 1
    if where is not None and (where == "" or "\0" in where):
        print("FAIL the copy's folder is not a usable path")
        return 1
    if where is not None and not inside_copies(where):
        print("FAIL the copy's folder is not inside demo/dataset/")
        return 1
    return fetch(name, where) if args[0] == "fetch" else check(name, where)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
