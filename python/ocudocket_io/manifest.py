"""Reads and checks a dataset's manifest.json: the one list that both readers follow."""
import json
import os
import re

TABLE = re.compile(r"^SC_Data\.[A-Za-z][A-Za-z0-9]*$")
LOADERS = ("LoadData", "LoadBOM")


class ManifestError(Exception):
    """The dataset folder has no usable manifest."""


def is_entry(entry):
    """Whether a manifest entry is complete: file a string, table SC_Data. and a letter then letters or digits, rows a JSON
    integer of 0 or more (never a boolean, and written without a fraction or an exponent), and loader one of LOADERS."""
    return (
        isinstance(entry, dict)
        and isinstance(entry.get("file"), str)
        and isinstance(entry.get("table"), str)
        and TABLE.fullmatch(entry["table"]) is not None
        and isinstance(entry.get("rows"), int)
        and not isinstance(entry["rows"], bool)
        and entry["rows"] >= 0
        and entry.get("loader") in LOADERS
    )


def load(folder):
    """The manifest of the dataset folder: {name, snapshotDate, horizon, source, files}, files being an ordered list of
    {file, table, rows, loader}. A missing or unreadable manifest, or one with an unusable entry, raises ManifestError
    naming the folder."""
    path = os.path.join(folder, "manifest.json")
    try:
        with open(path, encoding="utf-8") as handle:
            manifest = json.load(handle)
    except (OSError, ValueError):
        raise ManifestError("The dataset folder %s has no readable manifest.json." % folder) from None
    files = manifest.get("files") if isinstance(manifest, dict) else None
    if not isinstance(files, list) or not files:
        raise ManifestError("The manifest.json in the dataset folder %s lists no files." % folder)
    for entry in files:
        if not is_entry(entry):
            raise ManifestError("The manifest.json in the dataset folder %s has an entry that is not {file, table, rows, loader}: %r." % (folder, entry))
    return manifest
