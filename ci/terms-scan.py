#!/usr/bin/env python3
"""Scans folders for a list of terms and writes where each one is (Python standard library and git; nothing is started).

  python3 ci/terms-scan.py --terms <file> --out <file> <folder> [<folder> ...]

The terms file holds one term on each line; a blank line and a line that starts with # are skipped. The match is a case-insensitive
fixed string, on every text file under each folder (a file with a NUL byte in its first 8 KB is binary and is skipped; a symlink is not
followed). --out gets a Markdown list, one row for each line and term that match:
  | <folder as given> | <path under the folder> | <line> | <term> | <the line, trimmed to at most 160 characters> |
in the order of the folders; within a folder, its own files in sorted order and then its subfolders in sorted order; then the line
numbers and the term numbers. A run with no hit writes a list that says so.

Standard output holds the counts and nothing else: one line for each term number (the first term left in the file is term 1), the total
and the number of files scanned. It never holds a term, a line of a file or a file name. The list belongs outside the repository: the
run is refused (exit 2, one FAIL line on standard error, nothing written) when --out is inside a scanned folder or inside a git
repository, when the terms file is missing or holds no term, when a folder is missing, and on a wrong call. A run that finds hits exits 0.
"""
import os
import subprocess
import sys

LIMIT = 160
BINARY_HEAD = 8192
USAGE = "usage: python3 ci/terms-scan.py --terms <file> --out <file> <folder> [<folder> ...]"


class Refused(Exception):
    pass


def parse(argv):
    terms = out = None
    folders = []
    i = 1
    while i < len(argv):
        arg = argv[i]
        if arg in ("--terms", "--out"):
            if i + 1 >= len(argv):
                raise Refused("%s needs a value. %s" % (arg, USAGE))
            if arg == "--terms":
                terms = argv[i + 1]
            else:
                out = argv[i + 1]
            i += 2
        elif arg.startswith("--"):
            raise Refused("unknown option %s. %s" % (arg, USAGE))
        else:
            folders.append(arg)
            i += 1
    if terms is None or out is None or not folders:
        raise Refused("--terms, --out and at least one folder are needed. %s" % USAGE)
    return terms, out, folders


def read_terms(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as handle:
            lines = handle.read().split("\n")
    except OSError:
        raise Refused("the terms file cannot be read: %s" % path)
    terms = []
    for line in lines:
        line = line.strip()
        if line and not line.startswith("#"):
            terms.append(line)
    if not terms:
        raise Refused("the terms file holds no term")
    return terms


def inside(path, folder):
    path = os.path.realpath(path)
    folder = os.path.realpath(folder)
    return path == folder or path.startswith(folder.rstrip(os.sep) + os.sep)


def nearest_folder(path):
    """The closest folder of an --out path that exists (the path's own folder, or an ancestor of it)."""
    here = os.path.dirname(os.path.realpath(path)) or os.sep
    while not os.path.isdir(here):
        parent = os.path.dirname(here)
        if parent == here:
            break
        here = parent
    return here


def check_out(out, folders):
    for folder in folders:
        if inside(out, folder):
            raise Refused("--out is inside a scanned folder: %s" % folder)
    where = nearest_folder(out)
    try:
        done = subprocess.run(
            ["git", "-C", where, "rev-parse", "--show-toplevel"], capture_output=True, text=True, timeout=60
        )
    except (OSError, subprocess.SubprocessError):
        raise Refused("git could not be run, so the place of --out cannot be checked")
    if done.returncode == 0:
        raise Refused("--out is inside a git repository: %s" % done.stdout.strip())


def trim(line, index, length):
    """The line without its edges, cut to at most LIMIT characters around the match at index."""
    stripped = line.strip()
    lead = len(line) - len(line.lstrip())
    index = max(0, index - lead)
    if len(stripped) <= LIMIT:
        return stripped
    start = max(0, index - (LIMIT - length) // 2)
    end = start + LIMIT
    if end > len(stripped):
        end = len(stripped)
        start = end - LIMIT
    cut = stripped[start:end]
    if start > 0:
        cut = "..." + cut[3:]
    if end < len(stripped):
        cut = cut[:-3] + "..."
    return cut


def is_binary(path):
    with open(path, "rb") as handle:
        return b"\0" in handle.read(BINARY_HEAD)


def text_files(folder):
    for here, dirs, names in os.walk(folder):
        dirs.sort()
        for name in sorted(names):
            path = os.path.join(here, name)
            if os.path.islink(path) or not os.path.isfile(path):
                continue
            yield path


def escape(text):
    return text.replace("|", "\\|")


def scan(terms, folders):
    """(rows, counts, files): rows are (folder, path, line number, term number, context)."""
    lowered = [term.lower() for term in terms]
    rows = []
    counts = [0] * len(terms)
    files = 0
    for folder in folders:
        for path in text_files(folder):
            try:
                if is_binary(path):
                    continue
                with open(path, encoding="utf-8", errors="replace") as handle:
                    content = handle.read()
            except OSError:
                continue
            files += 1
            relative = os.path.relpath(path, folder)
            for number, line in enumerate(content.split("\n"), 1):
                low = line.lower()
                for index, term in enumerate(lowered):
                    at = low.find(term)
                    if at >= 0:
                        counts[index] += 1
                        rows.append((folder, relative, number, index, trim(line, at, len(term))))
    return rows, counts, files


def write_list(out, terms, rows):
    lines = ["# Terms scan hits", ""]
    if rows:
        lines.append("| Root | Path | Line | Term | Context |")
        lines.append("| --- | --- | --- | --- | --- |")
        for folder, relative, number, index, context in rows:
            lines.append("| %s | %s | %d | %s | %s |" % (escape(folder), escape(relative), number, escape(terms[index]), escape(context)))
    else:
        lines.append("No hit.")
    with open(out, "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")


def main(argv):
    try:
        terms_path, out, folders = parse(argv)
        terms = read_terms(terms_path)
        for folder in folders:
            if not os.path.isdir(folder):
                raise Refused("a folder to scan does not exist: %s" % folder)
        check_out(out, folders)
        rows, counts, files = scan(terms, folders)
        try:
            write_list(out, terms, rows)
        except OSError as error:
            raise Refused("--out cannot be written: %s" % error.__class__.__name__)
    except Refused as error:
        sys.stderr.write("FAIL terms-scan: %s\n" % error)
        return 2
    for index, count in enumerate(counts, 1):
        print("term %d: %d" % (index, count))
    print("total: %d" % sum(counts))
    print("files scanned: %d" % files)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
