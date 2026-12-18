"""The dataset fetch: gets the files a dataset's manifest names from its pinned upstream commit and checks every file's SHA-256. A
generated dataset (generated(): a manifest with no source, made by the dataset generator) is not fetched: its listed files are
copied from the manifest's own folder into load/, and nothing is requested; a failed write there is the problem "copy".

The manifest's source holds the repository and the commit, and each file entry holds the upstream path and the hash of the
upstream bytes. A file is used only when its bytes match that hash; TLS verification stays on, and there is no fallback to any
other copy. Standard library only (urllib, hashlib, os).

The target folder holds two folders:
  upstream/<path>   the verified upstream bytes, one file for each manifest entry
  load/<file>       what the product's loader reads: the files byte for byte, and the bill of materials as fix_bom writes it;
                    after a successful fetch no other regular file is directly in it (folders and links are left)
A generated dataset's target folder holds load/ only (no upstream/).
"""
import hashlib
import os
import re
import time
import urllib.request

from ocudocket_io import manifest as manifest_module

REPOSITORY = re.compile(r"https://github\.com/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+")
COMMIT = re.compile(r"[0-9a-f]{40}")
SHA256 = re.compile(r"[0-9a-f]{64}")
SEGMENT = re.compile(r"[A-Za-z0-9._-]+")
SEED = re.compile(r"0|[1-9][0-9]{0,8}")
PLAIN_CSV = re.compile(r"[A-Za-z0-9._-]+\.csv")
GENERATED_KEYS = ["name", "snapshotDate", "horizon", "generator", "files"]
GENERATOR_KEYS = ["tool", "seed"]
GENERATED_FILE_KEYS = ["file", "table", "rows", "loader"]
GENERATOR_TOOL = "ocudocket_tools.generator"

TRIES = 3
TIMEOUT = 30
LIMIT = 16 * 1024 * 1024
UPSTREAM = "upstream"
LOAD = "load"

_YES_NO = {b"YES": b"1", b"NO": b"0"}


def url_of(source, path):
    """The raw-file URL of a path at the manifest's pinned commit."""
    return "%s/raw/%s/%s" % (source["repository"], source["commit"], path)


def _refuse(text):
    raise manifest_module.ManifestError("The dataset manifest cannot be fetched from: %s" % text)


def _plain_segment(text):
    return isinstance(text, str) and SEGMENT.fullmatch(text) is not None and text not in (".", "..")


def generated(manifest):
    """True when the manifest is a generated dataset's: exactly the keys name, snapshotDate, horizon, generator and files in that
    order, a generator block of exactly the tool ocudocket_tools.generator and a seed of 1 to 9 digits with no leading zero (0 is
    allowed), and every files entry exactly {file, table, rows, loader}, complete as manifest.is_entry says (so as strict as
    manifest.load), with a plain .csv file name (letters, digits, dot, underscore and hyphen, no ..). It is the one predicate: ci/dataset.py, which is not in the package, imports it from here."""
    if not isinstance(manifest, dict) or list(manifest) != GENERATED_KEYS:
        return False
    block = manifest["generator"]
    if not (isinstance(block, dict) and list(block) == GENERATOR_KEYS and block["tool"] == GENERATOR_TOOL):
        return False
    if not (isinstance(block["seed"], str) and SEED.fullmatch(block["seed"])):
        return False
    files = manifest["files"]
    return isinstance(files, list) and bool(files) and all(_generated_entry(entry) for entry in files)


def _generated_entry(entry):
    return (
        isinstance(entry, dict)
        and list(entry) == GENERATED_FILE_KEYS
        and isinstance(entry["file"], str)
        and PLAIN_CSV.fullmatch(entry["file"]) is not None
        and ".." not in entry["file"]
        and manifest_module.is_entry(entry)
    )


def validate(manifest):
    """Raises ManifestError, before any request, for a manifest whose source or entries are not safe to fetch: a repository that
    is not https://github.com/<owner>/<repo>, a commit that is not 40 lowercase hex characters, a path with an empty, . or ..
    segment, a file name that holds a slash, or a hash that is not 64 lowercase hex characters."""
    source = manifest.get("source")
    if not isinstance(source, dict):
        _refuse("it has no source")
    if (
        not isinstance(source.get("repository"), str)
        or REPOSITORY.fullmatch(source["repository"]) is None
        or not all(_plain_segment(segment) for segment in source["repository"].split("/")[3:])
    ):
        _refuse("the repository is not https://github.com/<owner>/<repo>: %r" % (source.get("repository"),))
    if not isinstance(source.get("commit"), str) or COMMIT.fullmatch(source["commit"]) is None:
        _refuse("the commit is not 40 lowercase hex characters: %r" % (source.get("commit"),))
    for entry in manifest["files"]:
        path = entry.get("path")
        if not isinstance(path, str) or not all(_plain_segment(segment) for segment in path.split("/")):
            _refuse("the path of %s is not a plain relative path: %r" % (entry["file"], path))
        if not _plain_segment(entry["file"]):
            _refuse("the file name %r is not a plain name" % (entry["file"],))
        if not isinstance(entry.get("sha256"), str) or SHA256.fullmatch(entry["sha256"]) is None:
            _refuse("the sha256 of %s is not 64 lowercase hex characters" % entry["file"])


class SecureRedirects(urllib.request.HTTPRedirectHandler):
    """Follows a redirect only to another https address."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        if not newurl.lower().startswith("https://"):
            raise OSError("a redirect to an address that is not https")
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def default_opener(url):
    """The bytes at an https URL, with the system's certificate verification on, a 30 second timeout, and at most 16 MiB. A
    redirect is followed only to another https address. A body that ends before its Content-Length is a failed try, not bytes."""
    opener = urllib.request.build_opener(SecureRedirects)
    with opener.open(url, timeout=TIMEOUT) as response:
        data = response.read(LIMIT + 1)
        missing = getattr(response, "length", None)
    if len(data) > LIMIT:
        raise OSError("the response is over %d bytes" % LIMIT)
    if missing:
        raise OSError("the response ended %d bytes before its Content-Length" % missing)
    return data


def _hash(data):
    return hashlib.sha256(data).hexdigest()


def _read(path):
    try:
        with open(path, "rb") as handle:
            return handle.read()
    except OSError:
        return None


def _write(path, data):
    """Writes the bytes under a temporary name and renames it into place."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    temporary = "%s.%d.part" % (path, os.getpid())
    with open(temporary, "wb") as handle:
        handle.write(data)
    os.replace(temporary, path)


def _get(url, opener, pause):
    """The bytes of the URL: up to three tries, with a pause between them. None when every try failed."""
    for attempt in range(TRIES):
        try:
            data = opener(url)
            if isinstance(data, bytes) and len(data) <= LIMIT:
                return data
        except Exception:
            pass
        if attempt < TRIES - 1:
            time.sleep(pause)
    return None


def _split_fields(line):
    """The fields of one CSV record as bytes, so that b",".join(fields) is the record. A comma inside double quotes does not split."""
    fields, start, inside = [], 0, False
    for index, byte in enumerate(line):
        if byte == 0x22:
            inside = not inside
        elif byte == 0x2C and not inside:
            fields.append(line[start:index])
            start = index + 1
    fields.append(line[start:])
    return fields


def _header_name(name):
    """A header name without spaces, each word after the first with a capital first letter."""
    words = name.split(b" ")
    return words[0] + b"".join(word[:1].upper() + word[1:] for word in words[1:])


def fix_bom(data):
    """The upstream bill of materials as the product's loader reads it: header names without spaces (Parent Item Id becomes
    ParentItemId, Unit of Measure becomes UnitOfMeasure, Is Alternate becomes IsAlternate), and YES and NO in the IsAlternate
    column written as 1 and 0. Every other byte stays as it was, line endings included. A record is a line."""
    lines = data.splitlines(keepends=True)
    if not lines:
        return data
    body = lines[0].rstrip(b"\r\n")
    ending = lines[0][len(body):]
    names = [_header_name(name) for name in _split_fields(body)]
    out = [b",".join(names) + ending]
    column = names.index(b"IsAlternate") if b"IsAlternate" in names else -1
    for line in lines[1:]:
        if column >= 0:
            body = line.rstrip(b"\r\n")
            ending = line[len(body):]
            fields = _split_fields(body)
            if column < len(fields):
                fields[column] = _YES_NO.get(fields[column], fields[column])
            line = b",".join(fields) + ending
        out.append(line)
    return b"".join(out)


def _publish(target_folder, pairs, describe, kind):
    """Writes load/<file> for each (entry, data) of pairs, the bill of materials as fix_bom writes it, then removes every regular
    file directly in load/ that no entry names (a link or a folder is left). None when it all worked; else the result of a failed
    write or removal, {"file", "path", "url", "problem": kind}, where describe(entry) gives the (path, url) of an entry and kind is
    "fetch" for a fetched dataset and "copy" for a generated one."""
    try:
        for entry, data in pairs:
            _write(os.path.join(target_folder, LOAD, entry["file"]), fix_bom(data) if entry["loader"] == "LoadBOM" else data)
    except OSError:
        path, url = describe(entry)
        return {"file": entry["file"], "path": path, "url": url, "problem": kind}
    named = {entry["file"] for entry, _ in pairs}
    load_folder = os.path.join(target_folder, LOAD)
    name = ""
    try:
        for name in os.listdir(load_folder):
            stale = os.path.join(load_folder, name)
            if name not in named and os.path.isfile(stale) and not os.path.islink(stale):
                os.remove(stale)
    except OSError:
        return {"file": name, "path": LOAD + "/" + name, "url": "", "problem": kind}
    return None


def _copy_generated(manifest, manifest_folder, target_folder):
    """The generated dataset's files, copied from the manifest's own folder into load/ (the same write and stale removal as the
    fetch, with fix_bom on the loader LoadBOM entry). A listed file that is missing or unreadable raises ManifestError naming the
    file and the folder, before anything is written. No request is made. None, or a problem as _publish gives it, with the kind
    "copy"."""
    pairs = []
    for entry in manifest["files"]:
        data = _read(os.path.join(manifest_folder, entry["file"]))
        if data is None:
            raise manifest_module.ManifestError(
                "The dataset folder %s has no readable file %s that its manifest lists." % (manifest_folder, entry["file"])
            )
        pairs.append((entry, data))
    return _publish(target_folder, pairs, lambda entry: (LOAD + "/" + entry["file"], ""), "copy")


def fetch(manifest_folder, target_folder, opener=None, pause=2):
    """Fetches every file of the dataset's manifest, in manifest order, into target_folder, and checks each against its sha256.
    A file already in upstream/ whose hash matches is reused without a request. The first file that cannot be fetched (three
    tries, 30 seconds each, at most 16 MiB) or whose bytes do not match stops the fetch: the result is
    {"file", "path", "url", "problem"} with problem "fetch" or "hash", and a file that did not match is in neither folder. A
    mismatch is never tried again. When every file matches, load/ is written, every regular file directly in load/ that no manifest
    entry names is removed, and the result is None. A manifest that is not safe
    to fetch raises manifest.ManifestError before any request; a network error, or an error writing upstream/ or load/, never
    raises.

    A generated dataset (generated(manifest)) requests nothing and has no upstream/: each listed file is copied from the manifest's
    folder into load/ (the bill of materials through fix_bom, which leaves the generated one as it is), stale files are removed as
    above, and the result is None. A listed file that is missing or unreadable raises ManifestError, and load/ is left as it was;
    an error writing load/ or removing a stale file is the result {"file", "path": "load/<file>", "url": "", "problem": "copy"}
    (a fetched dataset's is "fetch").
    Every other manifest with no source is refused as above.

    opener (url -> bytes, raising on failure) and pause (seconds between tries) are for tests."""
    manifest = manifest_module.load(manifest_folder)
    if generated(manifest):
        return _copy_generated(manifest, manifest_folder, target_folder)
    validate(manifest)
    opener = opener or default_opener
    source = manifest["source"]
    verified = []
    for entry in manifest["files"]:
        url = url_of(source, entry["path"])
        problem = {"file": entry["file"], "path": entry["path"], "url": url}
        stored = os.path.join(target_folder, UPSTREAM, *entry["path"].split("/"))
        data = _read(stored)
        if data is None or _hash(data) != entry["sha256"]:
            if data is not None:
                try:
                    os.remove(stored)
                except OSError:
                    problem["problem"] = "fetch"
                    return problem
            data = _get(url, opener, pause)
            if data is None:
                problem["problem"] = "fetch"
                return problem
            if _hash(data) != entry["sha256"]:
                problem["problem"] = "hash"
                return problem
            try:
                _write(stored, data)
            except OSError:
                problem["problem"] = "fetch"
                return problem
        verified.append((entry, data))
    return _publish(target_folder, verified, lambda entry: (entry["path"], url_of(source, entry["path"])), "fetch")
