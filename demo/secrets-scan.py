#!/usr/bin/env python3
"""Looks for the demo's secrets in files that must not hold them: deploy output, logs and every committed file.

    python3 -I demo/secrets-scan.py [--env-file F]... [--env-stdin] [--tracked] [PATH...]

The secrets are the values of the names in the env files (--env-file, repeatable) and on standard input (--env-stdin) whose name
contains PASSWORD, COOKIE or SECRET and whose value is at least 8 characters long. A file is NAME=value lines; blank lines and lines
that start with # are skipped, and a value in single or double quotes loses the quotes. On the host the files are the deploy's .env
and demo/.env; on a workstation the lead sends them over ssh into --env-stdin, so that no secret is on a command line.

It searches each PATH (a file, or a folder searched recursively) and, with --tracked, every file that `git ls-files` lists in this
repository (the folder above demo/), for each secret as it is and percent-encoded (every character but letters and digits as %XX, in capitals
and in small letters, and the space as + too). The env files named with --env-file are not searched, since they hold the secrets by definition.

Output: PASS secrets <files> files <n> secrets, or one FAIL secrets <path> <NAME> line for each file and name that was found, then
failed=<n>. A file that cannot be read, or is over 256 MiB, is a FAIL line too, with `unreadable` or `too-large` in place of the name,
so that a PASS means every listed file was searched; so is a folder that cannot be listed, and a named path that is neither a file
nor a folder. A name that two files give different values for counts each value, and a file holding a name is one FAIL line. The output holds paths, names and counts: never a value. Exit codes: 0 nothing was found, 1 something was, 2 usage (an
unknown flag, a missing file or folder, nothing to search, or fewer than one secret). Python 3.9 or later, standard library only.
"""
import os
import re
import subprocess
import sys
import urllib.parse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAME = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
MARKS = ("PASSWORD", "COOKIE", "SECRET")
MIN_LENGTH = 8
MAX_FILE = 256 * 1024 * 1024


def usage(text=""):
    if text:
        sys.stderr.write(text + "\n")
    sys.stderr.write("usage: python3 -I demo/secrets-scan.py [--env-file F]... [--env-stdin] [--tracked] [PATH...]\n")
    return 2


def secrets_of(text):
    """{(NAME, value)} for each line of an env text whose name holds PASSWORD, COOKIE or SECRET and whose value has 8 characters or more."""
    found = set()
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("export "):
            line = line[7:].lstrip()
        name, sep, value = line.partition("=")
        name = name.strip()
        if not sep or NAME.fullmatch(name) is None:
            continue
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "'\"":
            value = value[1:-1]
        if len(value) >= MIN_LENGTH and any(mark in name.upper() for mark in MARKS):
            found.add((name, value))
    return found


def forms(value):
    """The byte strings to look for: the value as it is, and percent-encoded (quote and quote_plus, with and without the slash kept,
    and every character but a letter or a digit as %XX in capitals and in small letters)."""
    texts = {value, urllib.parse.quote(value, safe=""), urllib.parse.quote(value), urllib.parse.quote_plus(value, safe=""), urllib.parse.quote_plus(value)}
    every = "".join(c if c.isascii() and c.isalnum() else "".join("%%%02X" % b for b in c.encode("utf-8")) for c in value)
    texts.update({every, re.sub(r"%[0-9A-F]{2}", lambda m: m.group(0).lower(), every)})
    return sorted(t.encode("utf-8") for t in texts)


def listed_files(paths, skip, unreadable):
    """The files under the paths, each once, in order; a folder is walked, a link to a folder is not followed. A folder that cannot
    be listed, and a named path that is neither a file nor a folder, go to `unreadable`."""
    seen = set()
    out = []
    for path in paths:
        if os.path.isdir(path) and not os.path.islink(path):
            walk = []
            for here, dirs, names in os.walk(path, onerror=lambda error: unreadable.append(error.filename or path)):
                dirs.sort()
                walk.extend(os.path.join(here, name) for name in sorted(names))
        else:
            if not os.path.isfile(path):
                unreadable.append(path)
            walk = [path]
        for item in walk:
            key = os.path.realpath(item)
            if key in seen or key in skip or not os.path.isfile(item):
                continue
            seen.add(key)
            out.append(item)
    return out


def tracked_files():
    """The repository's tracked files as paths, or None when git cannot list them."""
    try:
        done = subprocess.run(["git", "-C", ROOT, "ls-files", "-z"], capture_output=True, timeout=120, stdin=subprocess.DEVNULL)
    except (OSError, subprocess.SubprocessError):
        return None
    if done.returncode != 0:
        return None
    return [os.path.join(ROOT, name.decode("utf-8", "surrogateescape")) for name in done.stdout.split(b"\0") if name]


def main(argv):
    env_files = []
    from_stdin = False
    tracked = False
    paths = []
    i = 1
    while i < len(argv):
        arg = argv[i]
        i += 1
        if arg == "--env-file":
            if i >= len(argv) or argv[i].startswith("-"):
                return usage()
            env_files.append(argv[i])
            i += 1
        elif arg == "--env-stdin":
            from_stdin = True
        elif arg == "--tracked":
            tracked = True
        elif arg.startswith("-"):
            return usage()
        else:
            paths.append(arg)
    secrets = set()
    for env in env_files:
        try:
            with open(env, encoding="utf-8", errors="replace") as handle:
                secrets.update(secrets_of(handle.read()))
        except OSError:
            return usage("an env file cannot be read: " + env)
    if from_stdin:
        secrets.update(secrets_of(sys.stdin.buffer.read().decode("utf-8", "replace")))
    if not secrets:
        return usage("fewer than one secret was supplied")
    for path in paths:
        if not os.path.exists(path):
            return usage("a path does not exist: " + path)
    files = list(paths)
    if tracked:
        listed = tracked_files()
        if listed is None:
            return usage("git could not list the tracked files")
        files.extend(path for path in listed if os.path.lexists(path))
    if not files:
        return usage("there is nothing to search")
    skip = {os.path.realpath(env) for env in env_files}
    unreadable = []
    searched = listed_files(files, skip, unreadable)
    needles = [(name, forms(value)) for name, value in sorted(secrets)]
    hits = [(path, "unreadable") for path in unreadable]
    for path in searched:
        try:
            if os.path.getsize(path) > MAX_FILE:
                hits.append((path, "too-large"))
                continue
            with open(path, "rb") as handle:
                data = handle.read()
        except OSError:
            hits.append((path, "unreadable"))
            continue
        named = set()
        for name, variants in needles:
            if name not in named and any(v in data for v in variants):
                named.add(name)
                hits.append((path, name))
        data = b""
    if hits:
        lines = ["FAIL secrets %s %s" % (path, name) for path, name in hits]
    else:
        lines = ["PASS secrets %d files %d secrets" % (len(searched), len(secrets))]
    lines.append("failed=%d" % len(hits))
    sys.stdout.write("\n".join(lines) + "\n")
    sys.stdout.flush()
    return 1 if hits else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
