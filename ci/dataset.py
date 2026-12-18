#!/usr/bin/env python3
"""Checks the committed datasets (Python standard library only; no instance is needed).

  ci/dataset.py check [data-dir] [--files DIR]   check every data-dir/*/manifest.json; one PASS or FAIL line per check; exit 1 on any FAIL
  ci/dataset.py fetch [data-dir] [--to DIR]      fetch every sourced dataset's files from its pinned commit into the host cache
  ci/dataset.py generated [data-dir]             print <id>/<file>, sorted, for each CSV that a generated dataset's manifest lists

A sourced dataset is a folder data-dir/<id>/ that holds manifest.json and no CSV file. The manifest's keys are name, snapshotDate,
horizon, source (repository, commit, license, changes) and files, an ordered list of {file, table, rows, loader, path, sha256}.
The loader is LoadData or LoadBOM, and exactly one LoadBOM entry comes last. data-dir defaults to the repository's data folder.

A generated dataset is a folder whose manifest.json has exactly the keys name, snapshotDate, horizon, generator and files, in that
order. generator is {tool: "ocudocket_tools.generator", seed: a string of 1 to 9 digits with no leading zero, or "0"}, and each
files entry is {file, table, rows, loader} with file a plain name ending in .csv. Its files sit in its own folder, with nothing
else but manifest.json, and nothing is fetched for it. generated() is the one predicate, the instance's own
(ocudocket_io.dataset_fetch.generated); the shell guards ask the generated
subcommand and never read a manifest themselves, so a CSV file under data/ is allowed only when such a manifest lists it, directly
in its own folder.

fetch runs the same ocudocket_io.dataset_fetch.fetch that the instance runs. The host cache is
${OCD_DATASET_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/ocudocket/dataset}/<commit>/ with upstream/ and load/ in it (DIR replaces that
folder). A cached file whose bytes differ is fetched again; the others are reused. The cache is for CI and tests only: the product
has no cache.

check also checks a sourced dataset's fetched files (their rows, the bill of materials' name, header and IsAlternate values, each main file's
sha256, and for the supplied dataset the SHA-256 of the fixed bill of materials; the manifest's sha256 of the upstream bill of
materials is checked by fetch) in the folder that --files names (a load/ folder), else in the host cache's load/ of the dataset's
commit. A --files folder that does not exist is a FAIL. With no --files and no cache, it prints a SKIP line, and the manifest
checks stand. A manifest whose keys, source or entries are not complete is one FAIL line, and that dataset's other checks do not
run. For a generated dataset, check reads the files in the dataset's own folder (they exist, nothing else is there, each rows value is
the parsed data rows, the bill of materials), prints no SKIP line and ignores --files.
"""
import csv
import hashlib
import json
import os
import re
import sys

DEFAULT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")
KEYS = ["name", "snapshotDate", "horizon", "source", "files"]
SOURCE_KEYS = ["repository", "commit", "license", "changes"]
FILE_KEYS = ["file", "table", "rows", "loader", "path", "sha256"]
GENERATED_KEYS = ["name", "snapshotDate", "horizon", "generator", "files"]
GENERATOR_KEYS = ["tool", "seed"]
GENERATED_FILE_KEYS = ["file", "table", "rows", "loader"]
LOADERS = ("LoadData", "LoadBOM")
DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
SUPPLIED_ROWS = 30938
SUPPLIED_DATE = "2026-12-11"
# The SHA-256 of bom.csv as the install writes it from the pinned dataset/BOM.csv (Story 1.9's committed file).
SUPPLIED_BOM_SHA = "e24ed488adc54e3230d7025a3615bc1d87504df2c9c6f3930eaf9d0cdf4b61ed"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def cache_folder(commit):
    """The host cache of one commit: the fetched upstream/ and load/ folders. For CI and tests only."""
    base = os.environ.get("OCD_DATASET_CACHE") or os.path.join(
        os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache"), "ocudocket", "dataset"
    )
    return os.path.join(base, commit)


def dataset_fetch():
    """The instance's own fetcher, imported from the repository's python/ (the -I flag drops the script's folder)."""
    path = os.path.join(ROOT, "python")
    if path not in sys.path:
        sys.path.insert(0, path)
    from ocudocket_io import dataset_fetch as module

    return module


def valid_date(text):
    if not isinstance(text, str) or not DATE.match(text):
        return False
    year, month, day = (int(part) for part in text.split("-"))
    days = [31, 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    return 1 <= month <= 12 and 1 <= day <= days[month - 1]


def data_rows(path):
    """The parsed data rows of a CSV file (every row but the header), and its header."""
    with open(path, newline="", encoding="utf-8") as handle:
        rows = list(csv.reader(handle))
    return (rows[0] if rows else []), max(len(rows) - 1, 0)


def sha256_of(path):
    with open(path, "rb") as handle:
        return hashlib.sha256(handle.read()).hexdigest()


def entry_ok(entry, keys):
    return (
        isinstance(entry, dict) and list(entry) == keys and isinstance(entry["file"], str) and isinstance(entry["table"], str)
        and isinstance(entry["rows"], int) and not isinstance(entry["rows"], bool) and entry["loader"] in LOADERS
    )


def generated(manifest):
    """True when the manifest is a generated dataset's: exactly the keys name, snapshotDate, horizon, generator and files in that
    order, a generator block of the tool and a seed, and every files entry {file, table, rows, loader}, complete as the instance's manifest check
    reads it (manifest.is_entry), with a plain .csv name (letters, digits, dot, underscore and hyphen only, so no folder part, no dot-dot and no control character that could split the
    line-per-path output of the generated subcommand). It is the instance's own predicate, ocudocket_io.dataset_fetch.generated."""
    return dataset_fetch().generated(manifest)


def read_manifest(folder):
    """The folder's manifest.json as a value, or None when it cannot be read."""
    try:
        with open(os.path.join(folder, "manifest.json"), encoding="utf-8") as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return None


def dataset_folders(data_dir):
    """The dataset folders of data_dir: the sorted paths of the folders that hold a manifest.json."""
    if not os.path.isdir(data_dir):
        return []
    return sorted(os.path.join(data_dir, name) for name in os.listdir(data_dir) if os.path.isfile(os.path.join(data_dir, name, "manifest.json")))


def generated_files(data_dir):
    """The sorted <id>/<file> lines of every CSV that a generated dataset of data_dir lists."""
    found = set()
    for folder in dataset_folders(data_dir):
        manifest = read_manifest(folder)
        if generated(manifest):
            found.update("%s/%s" % (os.path.basename(folder), e["file"]) for e in manifest["files"])
    return sorted(found)


def parse_rows(files, files_dir, missing, headers):
    """The rows of every listed file that exists, checked against its rows value: fills headers and returns the wrong ones."""
    wrong = []
    for entry in files:
        if entry["file"] in missing:
            continue
        try:
            header, rows = data_rows(os.path.join(files_dir, entry["file"]))
        except (OSError, ValueError) as error:
            wrong.append("%s (%s)" % (entry["file"], error))
            continue
        headers[entry["file"]] = header
        if rows != entry["rows"]:
            wrong.append("%s has %d rows, the manifest says %d" % (entry["file"], rows, entry["rows"]))
    return wrong


def check_tail(files, files_dir, headers, record, supplied):
    """The checks that a sourced and a generated dataset share: the loaders, the tables, the name order and the bill of materials."""
    loaders = [e["loader"] for e in files]
    bom_entries = [e for e in files if e["loader"] == "LoadBOM"]
    record(loaders.count("LoadBOM") == 1 and loaders[-1] == "LoadBOM", "exactly one LoadBOM entry, and it comes last")
    tables = [e["table"] for e in files]
    record(len(set(tables)) == len(tables), "no table is listed twice")
    main = [e["file"] for e in files if e["loader"] == "LoadData"]
    record(main == sorted(main), "the LoadData files are in name order")

    for entry in bom_entries:
        name = entry["file"]
        record(name == name.lower(), "the bill of materials file name %s is lowercase" % name)
        header = headers.get(name)
        if header is None:
            continue
        record(not any(" " in column for column in header), "the bill of materials header has no space")
        try:
            column = header.index("IsAlternate")
        except ValueError:
            record(False, "the bill of materials header has an IsAlternate column")
            continue
        with open(os.path.join(files_dir, name), newline="", encoding="utf-8") as handle:
            values = {row[column] for row in list(csv.reader(handle))[1:] if len(row) > column}
        record(values <= {"0", "1"}, "IsAlternate holds only 0 or 1" + ("" if values <= {"0", "1"} else " (found %s)" % sorted(values)))
        if supplied:
            record(sha256_of(os.path.join(files_dir, name)) == SUPPLIED_BOM_SHA, "the bill of materials file %s has the SHA-256 of the fixed pinned file" % name)


def check_generated(folder, manifest, record):
    """The checks of one generated dataset, its files in its own folder (--files and the host cache play no part). An entry whose
    name starts with a dot (.DS_Store) is not an unlisted file. A manifest that has a generator block but that generated() refuses
    is one FAIL line on the keys."""
    ok = generated(manifest)
    record(ok, "the manifest keys are %s, generator %s and each file entry %s" % (GENERATED_KEYS, GENERATOR_KEYS, GENERATED_FILE_KEYS))
    if not ok:
        return
    files = manifest["files"]
    record(isinstance(manifest["name"], str) and bool(manifest["name"]), "the name is a non-empty string")
    record(valid_date(manifest["snapshotDate"]) and valid_date(manifest["horizon"]), "snapshotDate and horizon are dates written YYYY-MM-DD")
    listed = [e["file"] for e in files]
    record(len(set(listed)) == len(listed), "no file is listed twice")
    missing = [name for name in listed if not os.path.isfile(os.path.join(folder, name))]
    record(not missing, "every listed file exists" + ("" if not missing else " (missing: %s)" % ", ".join(missing)))
    extra = sorted(name for name in os.listdir(folder) if name != "manifest.json" and name not in listed and not name.startswith("."))
    record(not extra, "the folder holds nothing but manifest.json and the listed files" + ("" if not extra else " (extra: %s)" % ", ".join(extra)))
    headers = {}
    wrong = parse_rows(files, folder, missing, headers)
    record(not wrong, "every rows value equals the parsed data rows" + ("" if not wrong else " (%s)" % "; ".join(wrong)))
    check_tail(files, folder, headers, record, False)


def check_dataset(folder, results, files_arg=None):
    """Appends (ok, text) to results for every check of one dataset folder. files_arg is the folder of the fetched load/ files
    (--files); without it the host cache of the dataset's commit is used, and a SKIP stands where there is none."""
    dataset = os.path.basename(folder)

    def record(ok, text):
        results.append((ok, "%s: %s" % (dataset, text)))

    path = os.path.join(folder, "manifest.json")
    try:
        with open(path, encoding="utf-8") as handle:
            manifest = json.load(handle)
    except (OSError, ValueError) as error:
        record(False, "manifest.json cannot be read (%s)" % error)
        return
    if not isinstance(manifest, dict):
        record(False, "manifest.json is not an object")
        return
    if generated(manifest) or "generator" in manifest:
        check_generated(folder, manifest, record)
        return

    keys_ok = list(manifest) == KEYS
    source = manifest.get("source")
    source_ok = isinstance(source, dict) and list(source) == SOURCE_KEYS and all(isinstance(v, str) and v for v in source.values())
    files = manifest.get("files")
    entries_ok = isinstance(files, list) and bool(files) and all(entry_ok(e, FILE_KEYS) for e in files)
    record(keys_ok and source_ok and entries_ok, "the manifest keys are %s, source %s and each file entry %s" % (KEYS, SOURCE_KEYS, FILE_KEYS))
    if not (keys_ok and source_ok and entries_ok):
        return
    record(isinstance(manifest["name"], str) and bool(manifest["name"]), "the name is a non-empty string")
    record(valid_date(manifest["snapshotDate"]) and valid_date(manifest["horizon"]), "snapshotDate and horizon are dates written YYYY-MM-DD")

    listed = [e["file"] for e in files]
    in_folder = sorted(name for name in os.listdir(folder) if name.lower().endswith(".csv"))
    record(not in_folder, "no CSV file is in the dataset folder" + ("" if not in_folder else " (found: %s)" % ", ".join(in_folder)))
    try:
        dataset_fetch().validate(manifest)
        formats = ""
    except Exception as error:
        formats = str(error)
    record(not formats, "every entry's path and sha256 and the source's repository and commit are well formed" + ("" if not formats else " (%s)" % formats))
    record(len(set(listed)) == len(listed), "no file is listed twice")

    headers = {}
    files_dir = files_arg or os.path.join(cache_folder(manifest["source"]["commit"]), "load")
    if os.path.isdir(files_dir):
        missing = [name for name in listed if not os.path.isfile(os.path.join(files_dir, name))]
        on_disk = sorted(name for name in os.listdir(files_dir) if name.lower().endswith(".csv"))
        extra = [name for name in on_disk if name not in listed]
        record(not missing, "every listed file exists" + ("" if not missing else " (missing: %s)" % ", ".join(missing)))
        record(not extra, "no unlisted CSV file is present" + ("" if not extra else " (extra: %s)" % ", ".join(extra)))
        wrong = parse_rows(files, files_dir, missing, headers)
        record(not wrong, "every rows value equals the parsed data rows" + ("" if not wrong else " (%s)" % "; ".join(wrong)))
        off = [e["file"] for e in files if e["loader"] == "LoadData" and e["file"] not in missing and sha256_of(os.path.join(files_dir, e["file"])) != e["sha256"]]
        record(not off, "every main file's bytes match its sha256" + ("" if not off else " (%s does not match its sha256)" % ", ".join(off)))
    elif files_arg:
        record(False, "the folder --files names does not exist: %s" % files_arg)
    else:
        record(None, "the fetched files are not checked: %s does not exist (run python3 -I ci/dataset.py fetch)" % files_dir)

    check_tail(files, files_dir, headers, record, dataset == "supplied")

    if dataset == "supplied":
        total = sum(e["rows"] for e in files)
        record(total == SUPPLIED_ROWS, "the supplied dataset's rows add up to %d (%d)" % (SUPPLIED_ROWS, total))
        record(manifest["snapshotDate"] == SUPPLIED_DATE, "the supplied dataset's snapshot date is %s" % SUPPLIED_DATE)
        record(os.path.isfile(os.path.join(folder, "LICENSE")), "the supplied dataset's folder holds the upstream LICENSE")


def check(data_dir, files_arg=None):
    results = []
    folders = dataset_folders(data_dir)
    results.append((bool(folders), "%s holds at least one dataset folder with a manifest.json" % os.path.basename(os.path.normpath(data_dir))))
    if os.path.isdir(data_dir):
        for name in sorted(os.listdir(data_dir)):
            if os.path.isdir(os.path.join(data_dir, name)):
                results.append((os.path.isfile(os.path.join(data_dir, name, "manifest.json")), "the dataset folder %s has a manifest.json" % name))
    for folder in folders:
        check_dataset(folder, results, files_arg)
    failed = 0
    for ok, text in results:
        print("%s %s" % ("SKIP" if ok is None else "PASS" if ok else "FAIL", text))
        if ok is False:
            failed += 1
    return 1 if failed else 0


class Counting:
    """The instance's own opener, counting the requests that answered."""

    def __init__(self, module):
        self.module = module
        self.requests = 0

    def __call__(self, url):
        data = self.module.default_opener(url)
        self.requests += 1
        return data


def fetch(data_dir, to=None):
    """Fetches every sourced dataset of data_dir into the host cache (or into to): the same fetch the instance runs. A manifest with
    a generator block is a generated dataset's, as check reads it: nothing is fetched for it, and it gets one PASS line, or one FAIL
    line when generated() refuses it. --to takes exactly one sourced dataset."""
    module = dataset_fetch()
    folders = dataset_folders(data_dir)
    manifests = {folder: read_manifest(folder) for folder in folders}
    sourced = [
        folder for folder in folders if not (generated(manifests[folder]) or (isinstance(manifests[folder], dict) and "generator" in manifests[folder]))
    ]
    if not folders or (to and len(sourced) != 1):
        what = "no dataset folder with a manifest.json" if not folders else "%s sourced dataset folder (--to takes one)" % ("no" if not sourced else "more than one")
        print("FAIL %s holds %s" % (data_dir, what))
        return 1
    failed = 0
    for folder in folders:
        name = os.path.basename(folder)
        if folder not in sourced:
            if generated(manifests[folder]):
                print("PASS %s: a generated dataset, its files are in its own folder and nothing is fetched" % name)
            else:
                print("FAIL %s: the manifest has a generator block but is not a generated dataset's (ci/dataset.py check names the fault)" % name)
                failed += 1
            continue
        try:
            manifest = module.manifest_module.load(folder)
            target = to or cache_folder(manifest["source"]["commit"])
            opener = Counting(module)
            problem = module.fetch(folder, target, opener=opener)
        except Exception as error:
            print("FAIL %s: %s" % (name, error))
            failed += 1
            continue
        count = len(manifest["files"])
        if problem is None:
            print("PASS %s: %d files match their sha256 in %s (%d fetched, %d reused)" % (name, count, target, opener.requests, count - opener.requests))
        else:
            what = "could not be fetched from" if problem["problem"] == "fetch" else "does not match its sha256, fetched from"
            print("FAIL %s: %s (%s) %s %s" % (name, problem["file"], problem["path"], what, problem["url"]))
            failed += 1
    return 1 if failed else 0


def main(argv):
    args = argv[1:]
    if args and args[0] in ("check", "fetch"):
        option = "--files" if args[0] == "check" else "--to"
        rest, value = [], None
        i = 1
        while i < len(args):
            if args[i] == option and i + 1 < len(args):
                value = args[i + 1]
                i += 2
            else:
                rest.append(args[i])
                i += 1
        if len(rest) <= 1 and not any(a.startswith("--") for a in rest):
            data_dir = rest[0] if rest else DEFAULT_DIR
            return check(data_dir, value) if args[0] == "check" else fetch(data_dir, value)
    if args and args[0] == "generated" and len(args) <= 2 and not any(a.startswith("--") for a in args[1:]):
        for line in generated_files(args[1] if len(args) == 2 else DEFAULT_DIR):
            print(line)
        return 0
    sys.stderr.write("usage: ci/dataset.py check [data-dir] [--files DIR] | fetch [data-dir] [--to DIR] | generated [data-dir]\n")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
