"""The CSV reader: the dataset's files, by its manifest."""
import csv
import os

from ocudocket_io import manifest as manifest_module


def read(folder, files=None):
    """{table: [row dict]} for the dataset folder's manifest, in the manifest's order. files is the folder the CSV files are read
    from (default: folder). Every value is the text of the cell. The files keep their CR LF line endings, so they are opened with
    newline=""."""
    manifest = manifest_module.load(folder)
    files = folder if files is None else files
    tables = {}
    for entry in manifest["files"]:
        with open(os.path.join(files, entry["file"]), newline="", encoding="utf-8") as handle:
            tables[entry["table"]] = [dict(row) for row in csv.DictReader(handle)]
    return tables
