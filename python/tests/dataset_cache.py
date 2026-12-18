"""Tier 1 helper: the supplied dataset's files from the host cache, which `python3 -I ci/dataset.py fetch` fills. The cache is for
tests only; the product has none. A reader only reads the cache: it builds its load/ folder in a folder private to the process, so
it never writes, renames or removes anything in the shared cache that another lane may be filling (DW-578)."""
import atexit
import os
import shutil
import tempfile

from ocudocket_io import dataset_fetch, manifest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SUPPLIED = os.path.join(ROOT, "data", "supplied")
_private = []


def cache_folder():
    """The host cache folder of the supplied dataset's pinned commit (the same rule as ci/dataset.py)."""
    base = os.environ.get("OCD_DATASET_CACHE") or os.path.join(
        os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache"), "ocudocket", "dataset"
    )
    return os.path.join(base, manifest.load(SUPPLIED)["source"]["commit"])


def _private_target():
    """The one folder of this process that dataset_fetch.fetch writes into, removed when the process ends."""
    if not _private:
        root = tempfile.mkdtemp(prefix="ocd-dataset-load-")
        atexit.register(shutil.rmtree, root, True)
        _private.append(root)
    return _private[0]


def _reader(shared):
    """An opener that answers a manifest URL with the verified bytes of the shared cache's upstream/ file, and refuses any
    other URL, so no request leaves the process."""
    source = manifest.load(SUPPLIED)["source"]
    paths = {dataset_fetch.url_of(source, entry["path"]): entry["path"] for entry in manifest.load(SUPPLIED)["files"]}

    def opener(url):
        if url not in paths:
            raise OSError("the host cache has no copy of %s" % url)
        with open(os.path.join(shared, dataset_fetch.UPSTREAM, *paths[url].split("/")), "rb") as handle:
            return handle.read()

    return opener


def load_folder():
    """A folder private to this process that holds the load/ files of the supplied dataset, built through dataset_fetch.fetch
    from the files of the host cache. Every call reads the shared cache again, and fetch checks each file against its sha256. It
    makes no request: a cache that is missing or has a file that does not match its hash fails with the command that fills it.
    The folder is read only for the tests (no test writes under it) and is removed when the process ends."""
    shared = cache_folder()
    target = _private_target()
    shutil.rmtree(os.path.join(target, dataset_fetch.UPSTREAM), ignore_errors=True)
    problem = dataset_fetch.fetch(SUPPLIED, target, opener=_reader(shared), pause=0)
    if problem is not None:
        raise AssertionError("the host cache has no verified %s in %s: run python3 -I ci/dataset.py fetch" % (problem["path"], shared))
    return os.path.join(target, dataset_fetch.LOAD)
