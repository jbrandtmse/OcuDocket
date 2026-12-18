"""Tier 1: the dataset fetch, offline: a fake opener and small manifests in a temporary folder. The golden hash of fix_bom reads the
pinned BOM.csv from the host cache (python3 -I ci/dataset.py fetch)."""
import hashlib
import copy
import http.server
import importlib.util
import json
import os
import re
import shutil
import socket
import tempfile
import threading
import unittest
import unittest.mock
import urllib.error
import urllib.request

from ocudocket_io import dataset_fetch, manifest
from tests import dataset_cache

COMMIT = "0123456789abcdef0123456789abcdef01234567"
REPOSITORY = "https://github.com/some-owner/some-repo"
GOLDEN_BOM = "e24ed488adc54e3230d7025a3615bc1d87504df2c9c6f3930eaf9d0cdf4b61ed"
BOM_UPSTREAM = b"bomid,ParentItemId,Parent Item Id,Unit of Measure,Is Alternate,SubstituteFor\r\nB-0,P1,P3,EACH,NO,\r\nB-1,P1,P4,EACH,YES,x\r\nB-2,P1,P5,EACH,NO,\r\n"
BOM_LOADED = b"bomid,ParentItemId,ParentItemId,UnitOfMeasure,IsAlternate,SubstituteFor\r\nB-0,P1,P3,EACH,0,\r\nB-1,P1,P4,EACH,1,x\r\nB-2,P1,P5,EACH,0,\r\n"
BODIES = {"dataset/alpha.csv": b"h\r\n1\r\n2\r\n", "dataset/beta.csv": b"h\r\n1\r\n", "dataset/BOM.csv": BOM_UPSTREAM}


def sha(data):
    return hashlib.sha256(data).hexdigest()


def make_manifest(folder, source=None, **changes):
    entries = [
        {"file": "alpha.csv", "table": "SC_Data.Alpha", "rows": 2, "loader": "LoadData", "path": "dataset/alpha.csv", "sha256": sha(BODIES["dataset/alpha.csv"])},
        {"file": "beta.csv", "table": "SC_Data.Beta", "rows": 1, "loader": "LoadData", "path": "dataset/beta.csv", "sha256": sha(BODIES["dataset/beta.csv"])},
        {"file": "bom.csv", "table": "SC_Data.BOM", "rows": 3, "loader": "LoadBOM", "path": "dataset/BOM.csv", "sha256": sha(BOM_UPSTREAM)},
    ]
    for index, values in changes.items():
        entries[int(index[1:])].update(values)
    body = {"name": "t", "source": source or {"repository": REPOSITORY, "commit": COMMIT, "license": "MIT", "changes": "x"}, "files": entries}
    with open(os.path.join(folder, "manifest.json"), "w", encoding="utf-8") as handle:
        json.dump(body, handle)
    return body


class Opener:
    """A fake network: the bodies by URL, and a record of every request."""

    def __init__(self, bodies=None, failing=()):
        self.bodies = {"%s/raw/%s/%s" % (REPOSITORY, COMMIT, path): data for path, data in (bodies or BODIES).items()}
        self.failing = set(failing)
        self.requests = []

    def __call__(self, url):
        self.requests.append(url)
        if url in self.failing or url not in self.bodies:
            raise OSError("no answer")
        return self.bodies[url]

    def url(self, path):
        return "%s/raw/%s/%s" % (REPOSITORY, COMMIT, path)


class Case(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp(prefix="ocd-fetch-")
        self.addCleanup(shutil.rmtree, self.root)
        self.manifest = os.path.join(self.root, "manifest")
        self.target = os.path.join(self.root, "fetched")
        os.makedirs(self.manifest)

    def fetch(self, opener):
        return dataset_fetch.fetch(self.manifest, self.target, opener=opener, pause=0)

    def exists(self, *parts):
        return os.path.exists(os.path.join(self.target, *parts))

    def read(self, *parts):
        with open(os.path.join(self.target, *parts), "rb") as handle:
            return handle.read()


class FetchTest(Case):
    def test_success_writes_the_upstream_bytes_and_the_load_files(self):
        make_manifest(self.manifest)
        opener = Opener()
        self.assertIsNone(self.fetch(opener))
        self.assertEqual(opener.requests, [opener.url("dataset/alpha.csv"), opener.url("dataset/beta.csv"), opener.url("dataset/BOM.csv")])
        self.assertEqual(self.read("upstream", "dataset", "alpha.csv"), BODIES["dataset/alpha.csv"])
        self.assertEqual(self.read("upstream", "dataset", "BOM.csv"), BOM_UPSTREAM)
        self.assertEqual(self.read("load", "alpha.csv"), BODIES["dataset/alpha.csv"])
        self.assertEqual(self.read("load", "beta.csv"), BODIES["dataset/beta.csv"])
        self.assertEqual(self.read("load", "bom.csv"), BOM_LOADED)
        self.assertEqual(sorted(os.listdir(os.path.join(self.target, "load"))), ["alpha.csv", "beta.csv", "bom.csv"], "the BOM is written under its lowercase name and no temporary file is left")

    def test_a_main_file_is_loaded_byte_for_byte_even_when_it_looks_like_a_bom(self):
        spaced = b"Is Alternate,Unit of Measure\r\nYES,NO\r\n"
        bodies = {**BODIES, "dataset/alpha.csv": spaced}
        make_manifest(self.manifest, e0={"sha256": sha(spaced)})
        self.assertIsNone(self.fetch(Opener(bodies)))
        self.assertEqual(self.read("load", "alpha.csv"), spaced, "only the entry whose loader is LoadBOM gets the fix")
        self.assertEqual(self.read("load", "bom.csv"), BOM_LOADED)

    def test_a_file_is_written_under_a_temporary_name_and_only_renamed_into_place(self):
        make_manifest(self.manifest)
        seen = []

        def refuse(source, target):
            seen.append((source, target))
            raise OSError("the rename failed")

        original = dataset_fetch.os.replace
        dataset_fetch.os.replace = refuse
        try:
            problem = self.fetch(Opener())
        finally:
            dataset_fetch.os.replace = original
        self.assertEqual((problem["file"], problem["problem"]), ("alpha.csv", "fetch"))
        self.assertEqual(len(seen), 1)
        self.assertNotEqual(seen[0][0], seen[0][1], "the bytes were written under another name first")
        self.assertFalse(self.exists("upstream", "dataset", "alpha.csv"), "the final name does not exist before the rename")

    def test_a_file_already_verified_is_reused_without_a_request(self):
        make_manifest(self.manifest)
        self.assertIsNone(self.fetch(Opener()))
        opener = Opener()
        self.assertIsNone(self.fetch(opener))
        self.assertEqual(opener.requests, [])

    def test_a_cached_file_whose_bytes_differ_is_fetched_again_and_the_others_are_reused(self):
        make_manifest(self.manifest)
        self.assertIsNone(self.fetch(Opener()))
        with open(os.path.join(self.target, "upstream", "dataset", "beta.csv"), "wb") as handle:
            handle.write(b"tampered")
        opener = Opener()
        self.assertIsNone(self.fetch(opener))
        self.assertEqual(opener.requests, [opener.url("dataset/beta.csv")])
        self.assertEqual(self.read("upstream", "dataset", "beta.csv"), BODIES["dataset/beta.csv"])

    def test_a_file_in_load_that_the_manifest_does_not_name_is_removed_after_a_successful_fetch(self):
        make_manifest(self.manifest)
        os.makedirs(os.path.join(self.target, "load", "sub"))
        for name in ("old.csv", "alpha.csv"):
            with open(os.path.join(self.target, "load", name), "wb") as handle:
                handle.write(b"stale")
        self.assertIsNone(self.fetch(Opener()))
        self.assertFalse(self.exists("load", "old.csv"))
        self.assertTrue(os.path.isdir(os.path.join(self.target, "load", "sub")), "only regular files are removed")
        self.assertEqual(self.read("load", "alpha.csv"), BODIES["dataset/alpha.csv"], "every listed file is written")
        self.assertEqual(sorted(os.listdir(os.path.join(self.target, "load"))), ["alpha.csv", "beta.csv", "bom.csv", "sub"])

    def test_a_stale_file_that_cannot_be_removed_is_a_fetch_problem_that_names_it(self):
        make_manifest(self.manifest)
        os.makedirs(os.path.join(self.target, "load"))
        with open(os.path.join(self.target, "load", "old.csv"), "wb") as handle:
            handle.write(b"stale")
        with unittest.mock.patch.object(dataset_fetch.os, "remove", side_effect=OSError("denied")):
            problem = self.fetch(Opener())
        self.assertEqual((problem["file"], problem["problem"]), ("old.csv", "fetch"))
        self.assertEqual(self.read("load", "alpha.csv"), BODIES["dataset/alpha.csv"], "the listed files were written before the removal")

    def test_a_symbolic_link_in_load_is_left_alone(self):
        make_manifest(self.manifest)
        os.makedirs(os.path.join(self.target, "load"))
        kept = os.path.join(self.root, "kept.csv")
        with open(kept, "wb") as handle:
            handle.write(b"kept")
        link = os.path.join(self.target, "load", "link.csv")
        os.symlink(kept, link)
        self.assertIsNone(self.fetch(Opener()))
        self.assertTrue(os.path.islink(link), "a link to a regular file is not removed")
        self.assertTrue(os.path.isfile(kept), "nor is the file it points at")

    def test_a_file_in_load_stays_when_the_fetch_has_a_hash_problem(self):
        make_manifest(self.manifest, e1={"sha256": "0" * 64})
        os.makedirs(os.path.join(self.target, "load"))
        with open(os.path.join(self.target, "load", "old.csv"), "wb") as handle:
            handle.write(b"stale")
        self.assertEqual(self.fetch(Opener())["problem"], "hash")
        self.assertEqual(self.read("load", "old.csv"), b"stale")

    def test_a_file_in_load_stays_when_the_fetch_has_a_fetch_problem(self):
        make_manifest(self.manifest)
        os.makedirs(os.path.join(self.target, "load"))
        with open(os.path.join(self.target, "load", "old.csv"), "wb") as handle:
            handle.write(b"stale")
        opener = Opener(failing={Opener().url("dataset/beta.csv")})
        self.assertEqual(self.fetch(opener)["problem"], "fetch")
        self.assertEqual(self.read("load", "old.csv"), b"stale")

    def test_a_hash_mismatch_names_the_file_and_is_in_neither_folder(self):
        make_manifest(self.manifest, e1={"sha256": "0" * 64})
        opener = Opener()
        problem = self.fetch(opener)
        self.assertEqual(problem, {"file": "beta.csv", "path": "dataset/beta.csv", "url": opener.url("dataset/beta.csv"), "problem": "hash"})
        self.assertEqual(opener.requests.count(opener.url("dataset/beta.csv")), 1, "a mismatch is never tried again")
        self.assertFalse(self.exists("upstream", "dataset", "beta.csv"))
        self.assertFalse(self.exists("load", "beta.csv"))
        self.assertFalse(self.exists("load"), "load/ is written only when every file matches")

    def test_a_stale_file_that_does_not_match_is_removed_when_the_fetched_one_does_not_match_either(self):
        make_manifest(self.manifest, e1={"sha256": "0" * 64})
        os.makedirs(os.path.join(self.target, "upstream", "dataset"))
        with open(os.path.join(self.target, "upstream", "dataset", "beta.csv"), "wb") as handle:
            handle.write(b"stale")
        self.assertEqual(self.fetch(Opener())["problem"], "hash")
        self.assertFalse(self.exists("upstream", "dataset", "beta.csv"))

    def test_three_failed_tries_are_a_fetch_problem(self):
        make_manifest(self.manifest)
        opener = Opener(failing={Opener().url("dataset/beta.csv")})
        problem = self.fetch(opener)
        self.assertEqual(problem["problem"], "fetch")
        self.assertEqual(problem["file"], "beta.csv")
        self.assertEqual(opener.requests.count(opener.url("dataset/beta.csv")), 3)
        self.assertFalse(self.exists("load"))

    def test_a_failed_try_followed_by_an_answer_succeeds(self):
        make_manifest(self.manifest)
        opener = Opener()
        answers = iter([OSError("once")])
        inner = opener.__call__

        asked = []

        def flaky(url):
            asked.append(url)
            error = next(answers, None)
            if error:
                raise error
            return inner(url)

        self.assertIsNone(dataset_fetch.fetch(self.manifest, self.target, opener=flaky, pause=0))
        self.assertEqual(asked.count(opener.url("dataset/alpha.csv")), 2, "the failed first try is asked again")
        self.assertEqual(self.read("load", "alpha.csv"), BODIES["dataset/alpha.csv"])

    def test_a_target_that_cannot_be_written_is_a_fetch_problem_and_never_raises(self):
        make_manifest(self.manifest)
        blocker = os.path.join(self.root, "blocker")
        with open(blocker, "wb") as handle:
            handle.write(b"a file, not a folder")
        problem = dataset_fetch.fetch(self.manifest, os.path.join(blocker, "fetched"), opener=Opener(), pause=0)
        self.assertEqual((problem["file"], problem["problem"]), ("alpha.csv", "fetch"))

    def test_a_load_folder_that_cannot_be_written_is_a_fetch_problem_and_never_raises(self):
        make_manifest(self.manifest)
        os.makedirs(self.target)
        with open(os.path.join(self.target, "load"), "wb") as handle:
            handle.write(b"a file, not a folder")
        problem = self.fetch(Opener())
        self.assertEqual((problem["file"], problem["problem"]), ("alpha.csv", "fetch"))
        self.assertTrue(self.exists("upstream", "dataset", "BOM.csv"), "every file was verified before load/ was written")

    def test_the_first_bad_file_in_manifest_order_is_the_one_named(self):
        make_manifest(self.manifest, e0={"sha256": "1" * 64}, e1={"sha256": "2" * 64})
        opener = Opener()
        problem = self.fetch(opener)
        self.assertEqual(problem["file"], "alpha.csv")
        self.assertEqual(opener.requests, [opener.url("dataset/alpha.csv")], "nothing after the first problem is requested")

    def test_a_body_over_16_mib_is_a_fetch_problem(self):
        make_manifest(self.manifest)
        big = {"dataset/alpha.csv": b"x" * (dataset_fetch.LIMIT + 1)}
        problem = self.fetch(Opener({**BODIES, **big}))
        self.assertEqual((problem["file"], problem["problem"]), ("alpha.csv", "fetch"))

    def test_the_pause_is_taken_between_tries_only(self):
        make_manifest(self.manifest)
        slept = []
        original = dataset_fetch.time.sleep
        dataset_fetch.time.sleep = slept.append
        try:
            dataset_fetch.fetch(self.manifest, self.target, opener=Opener(failing={Opener().url("dataset/alpha.csv")}), pause=2)
        finally:
            dataset_fetch.time.sleep = original
        self.assertEqual(slept, [2, 2])


class OpenerTest(unittest.TestCase):
    """The instance's own opener: its redirect rule, its size cap and its certificate verification, with no network."""

    def test_certificate_verification_is_never_turned_off(self):
        with open(dataset_fetch.__file__, encoding="utf-8") as handle:
            source = handle.read()
        found = re.findall(r"\bssl\b|HTTPSHandler|CERT_NONE|check_hostname|verify_mode|unverified|context\s*=", source)
        self.assertEqual(found, [], "the fetch uses urllib's default https context, which verifies the certificate and the host name")

    def test_a_redirect_to_plain_http_is_refused(self):
        handler = dataset_fetch.SecureRedirects()
        with self.assertRaises(OSError):
            handler.redirect_request(urllib.request.Request("https://github.com/o/r"), None, 302, "Found", {}, "http://example.com/x")

    def test_a_redirect_to_https_is_followed(self):
        handler = dataset_fetch.SecureRedirects()
        request = handler.redirect_request(urllib.request.Request("https://github.com/o/r"), None, 302, "Found", {}, "https://raw.githubusercontent.com/x")
        self.assertEqual(request.full_url, "https://raw.githubusercontent.com/x")

    def test_a_body_over_the_limit_is_refused_and_one_at_the_limit_is_returned(self):
        class Response:
            def __init__(self, size):
                self.size = size

            def __enter__(self):
                return self

            def __exit__(self, *exc):
                return False

            def read(self, count):
                return b"x" * min(self.size, count)

        class Built:
            def __init__(self, size):
                self.size = size

            def open(self, url, timeout):
                return Response(self.size)

        original = dataset_fetch.urllib.request.build_opener
        try:
            dataset_fetch.urllib.request.build_opener = lambda *handlers: Built(dataset_fetch.LIMIT + 1)
            with self.assertRaises(OSError):
                dataset_fetch.default_opener("https://github.com/o/r/raw/c/p")
            dataset_fetch.urllib.request.build_opener = lambda *handlers: Built(dataset_fetch.LIMIT)
            self.assertEqual(len(dataset_fetch.default_opener("https://github.com/o/r/raw/c/p")), dataset_fetch.LIMIT)
        finally:
            dataset_fetch.urllib.request.build_opener = original


class LiveRedirectTest(unittest.TestCase):
    """default_opener through the real urllib opener, against a stand-in server on 127.0.0.1 (plain http, no network): the redirect
    rule must hold on a real 302, not only when its handler is called directly, and a body cut before its Content-Length is
    refused."""

    def setUp(self):
        self.hits = []
        hits = self.hits
        routes = self.routes = {}

        class Handler(http.server.BaseHTTPRequestHandler):
            def do_GET(self):
                hits.append(self.path)
                code, location, body, *declared = routes.get(self.path, (404, None, b"missing"))
                self.send_response(code)
                if location:
                    self.send_header("Location", location)
                self.send_header("Content-Length", str(declared[0] if declared else len(body)))
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, *args):
                pass

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.base = "http://127.0.0.1:%d" % self.server.server_address[1]
        thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        thread.start()
        self.addCleanup(thread.join, 5)
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)
        patched = unittest.mock.patch.dict(os.environ, {"no_proxy": "*", "NO_PROXY": "*", "http_proxy": "", "HTTP_PROXY": "", "https_proxy": "", "HTTPS_PROXY": ""})
        patched.start()
        self.addCleanup(patched.stop)

    def test_an_answer_with_no_redirect_is_returned(self):
        self.routes["/ok"] = (200, None, b"the bytes")
        self.assertEqual(dataset_fetch.default_opener(self.base + "/ok"), b"the bytes")

    def test_a_real_302_to_plain_http_is_refused_and_the_target_is_never_asked(self):
        self.routes["/start"] = (302, self.base + "/plain", b"")
        self.routes["/plain"] = (200, None, b"must not be read")
        with self.assertRaises(OSError) as caught:
            dataset_fetch.default_opener(self.base + "/start")
        self.assertIn("not https", str(caught.exception))
        self.assertEqual(self.hits, ["/start"], "the plain http address is not requested")

    def test_a_body_that_ends_before_its_content_length_is_refused(self):
        self.routes["/short"] = (200, None, b"x" * 50, 100)
        with self.assertRaises(OSError) as caught:
            dataset_fetch.default_opener(self.base + "/short")
        self.assertIn("before its Content-Length", str(caught.exception), "a cut connection is a failed try, never bytes to hash")

    def test_a_real_302_to_https_is_followed(self):
        listener = socket.socket()
        listener.bind(("127.0.0.1", 0))
        listener.listen(1)
        listener.settimeout(10)
        self.addCleanup(listener.close)
        contacted = []

        def accept():
            try:
                connection, _ = listener.accept()
            except OSError:
                return
            contacted.append(True)
            connection.close()

        waiter = threading.Thread(target=accept, daemon=True)
        waiter.start()
        self.routes["/start"] = (302, "https://127.0.0.1:%d/x" % listener.getsockname()[1], b"")
        with self.assertRaises(OSError) as caught:
            dataset_fetch.default_opener(self.base + "/start")
        waiter.join(10)
        self.assertEqual(contacted, [True], "the redirect was followed: the https address was contacted (its TLS handshake then fails)")
        self.assertNotIsInstance(caught.exception, urllib.error.HTTPError, "the 302 itself is not the answer")
        self.assertNotIn("not https", str(caught.exception))


class UnsafeManifestTest(Case):
    def refused(self, **kwargs):
        make_manifest(self.manifest, **kwargs)
        opener = Opener()
        with self.assertRaises(manifest.ManifestError):
            self.fetch(opener)
        self.assertEqual(opener.requests, [], "an unsafe manifest is refused before any request")
        self.assertFalse(os.path.exists(self.target))

    def source(self, **changes):
        return {"repository": REPOSITORY, "commit": COMMIT, "license": "MIT", "changes": "x", **changes}

    def test_a_repository_that_is_not_github(self):
        for bad in ("http://github.com/o/r", "https://github.com/../r", "https://github.com/o/..", "https://github.com/./r", "https://example.com/o/r", "https://github.com/o", "https://github.com/o/r/extra", "https://github.com/o/r?x=1", "https://github.com.evil.example/o/r", ""):
            self.refused(source=self.source(repository=bad))

    def test_a_commit_that_is_not_40_lowercase_hex(self):
        for bad in ("main", COMMIT.upper(), COMMIT[:-1], COMMIT + "0", ""):
            self.refused(source=self.source(commit=bad))

    def test_a_path_with_an_empty_or_dot_dot_segment(self):
        for bad in ("dataset/../alpha.csv", "dataset//alpha.csv", "/dataset/alpha.csv", "dataset/alpha.csv/", "", "..", "./alpha.csv", "dataset/a?b.csv"):
            self.refused(e0={"path": bad})

    def test_a_file_that_holds_a_slash(self):
        for bad in ("a/b.csv", "../b.csv", "a\\b.csv", "", ".."):
            self.refused(e0={"file": bad})

    def test_a_sha256_that_is_not_64_lowercase_hex(self):
        for bad in ("A" * 64, "a" * 63, "g" * 64, ""):
            self.refused(e1={"sha256": bad})

    def test_a_missing_path_or_sha256(self):
        for key in ("path", "sha256"):
            make_manifest(self.manifest)
            path = os.path.join(self.manifest, "manifest.json")
            with open(path, encoding="utf-8") as handle:
                body = json.load(handle)
            del body["files"][0][key]
            with open(path, "w", encoding="utf-8") as handle:
                json.dump(body, handle)
            with self.assertRaises(manifest.ManifestError):
                self.fetch(Opener())


SECOND = os.path.join(dataset_cache.ROOT, "data", "second")


def ci_generated():
    """ci/dataset.py's generated(), loaded from the repository path (ci/ is not in the package)."""
    spec = importlib.util.spec_from_file_location("ocd_ci_dataset", os.path.join(dataset_cache.ROOT, "ci", "dataset.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module.generated


class GeneratedFetch(Case):
    """A generated dataset (a manifest with no source) is copied from its own folder into load/ and nothing is requested."""

    def setUp(self):
        super().setUp()
        self.manifest = os.path.join(self.root, "second")
        shutil.copytree(SECOND, self.manifest)

    def files(self):
        with open(os.path.join(self.manifest, "manifest.json"), encoding="utf-8") as handle:
            return [entry["file"] for entry in json.load(handle)["files"]]

    def change(self, edit):
        path = os.path.join(self.manifest, "manifest.json")
        with open(path, encoding="utf-8") as handle:
            body = json.load(handle)
        edit(body)
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(body, handle)

    def refused(self, edit):
        self.change(edit)
        opener = Opener()
        with self.assertRaises(manifest.ManifestError) as caught:
            self.fetch(opener)
        self.assertEqual(opener.requests, [])
        self.assertFalse(os.path.exists(self.target))
        return str(caught.exception)

    def test_the_17_files_are_copied_byte_for_byte_with_no_upstream_and_no_request(self):
        def never(url):
            raise AssertionError("the generated branch asked for %s" % url)

        self.assertIsNone(self.fetch(never))
        names = self.files()
        self.assertEqual(len(names), 17)
        self.assertEqual(sorted(os.listdir(os.path.join(self.target, "load"))), sorted(names))
        for name in names:
            with self.subTest(file=name):
                with open(os.path.join(SECOND, name), "rb") as handle:
                    self.assertEqual(self.read("load", name), handle.read())
        self.assertFalse(self.exists("upstream"))
        self.assertEqual(sorted(os.listdir(self.target)), ["load"])

    def test_the_opener_is_not_called(self):
        opener = Opener()
        self.assertIsNone(self.fetch(opener))
        self.assertEqual(opener.requests, [])

    def test_a_stale_regular_file_in_load_is_removed_and_a_folder_is_left(self):
        os.makedirs(os.path.join(self.target, "load", "sub"))
        with open(os.path.join(self.target, "load", "old.csv"), "wb") as handle:
            handle.write(b"stale")
        with open(os.path.join(self.target, "load", "carriers.csv"), "wb") as handle:
            handle.write(b"stale")
        self.assertIsNone(self.fetch(Opener()))
        self.assertFalse(self.exists("load", "old.csv"))
        self.assertTrue(os.path.isdir(os.path.join(self.target, "load", "sub")))
        with open(os.path.join(SECOND, "carriers.csv"), "rb") as handle:
            self.assertEqual(self.read("load", "carriers.csv"), handle.read())

    def test_the_bill_of_materials_goes_through_fix_bom_which_leaves_the_generated_file_as_it_is(self):
        with open(os.path.join(SECOND, "bom.csv"), "rb") as handle:
            data = handle.read()
        self.assertEqual(dataset_fetch.fix_bom(data), data)
        self.assertIsNone(self.fetch(Opener()))
        self.assertEqual(self.read("load", "bom.csv"), data)

    def test_a_bill_of_materials_with_spaced_headers_is_written_as_fix_bom_writes_it(self):
        with open(os.path.join(self.manifest, "bom.csv"), "wb") as handle:
            handle.write(BOM_UPSTREAM)
        self.assertIsNone(self.fetch(Opener()))
        self.assertEqual(self.read("load", "bom.csv"), BOM_LOADED)

    def test_a_listed_file_that_is_missing_raises_a_plain_error_naming_it_and_the_folder_and_load_is_untouched(self):
        os.makedirs(os.path.join(self.target, "load"))
        with open(os.path.join(self.target, "load", "keep.csv"), "wb") as handle:
            handle.write(b"kept")
        shutil.move(os.path.join(self.manifest, "carriers.csv"), os.path.join(self.root, "carriers.csv"))
        opener = Opener()
        with self.assertRaises(manifest.ManifestError) as caught:
            self.fetch(opener)
        text = str(caught.exception)
        self.assertIn("carriers.csv", text)
        self.assertIn(self.manifest, text)
        self.assertEqual(text, "The dataset folder %s has no readable file carriers.csv that its manifest lists." % self.manifest)
        self.assertEqual(opener.requests, [])
        self.assertEqual(os.listdir(os.path.join(self.target, "load")), ["keep.csv"])

    def test_a_listed_file_that_cannot_be_read_raises_the_same_error(self):
        os.remove(os.path.join(self.manifest, "suppliers.csv"))
        os.makedirs(os.path.join(self.manifest, "suppliers.csv"))
        with self.assertRaises(manifest.ManifestError) as caught:
            self.fetch(Opener())
        self.assertIn("suppliers.csv", str(caught.exception))

    def test_a_load_folder_that_cannot_be_written_is_a_copy_problem_naming_load_and_never_raises(self):
        os.makedirs(self.target)
        with open(os.path.join(self.target, "load"), "wb") as handle:
            handle.write(b"a file, not a folder")
        first = self.files()[0]
        self.assertEqual(self.fetch(Opener()), {"file": first, "path": "load/" + first, "url": "", "problem": "copy"})

    def test_a_stale_file_that_cannot_be_removed_is_a_copy_problem_naming_it_and_never_raises(self):
        os.makedirs(os.path.join(self.target, "load"))
        with open(os.path.join(self.target, "load", "old.csv"), "wb") as handle:
            handle.write(b"stale")
        with unittest.mock.patch.object(dataset_fetch.os, "remove", side_effect=OSError("denied")):
            problem = self.fetch(Opener())
        self.assertEqual(problem, {"file": "old.csv", "path": "load/old.csv", "url": "", "problem": "copy"})

    def test_a_manifest_with_no_source_that_is_not_generated_is_refused_as_before(self):
        def seed(body):
            body["generator"]["seed"] = "01"

        self.assertIn("it has no source", self.refused(seed))

    def test_a_generator_of_another_tool_is_refused(self):
        def tool(body):
            body["generator"]["tool"] = "another.generator"

        self.assertIn("it has no source", self.refused(tool))

    def test_a_file_name_with_a_slash_is_refused(self):
        def slash(body):
            body["files"][0]["file"] = "sub/carriers.csv"

        self.assertIn("it has no source", self.refused(slash))

    def test_a_sourced_manifest_with_its_source_removed_is_refused(self):
        make_manifest(self.manifest)
        self.change(lambda body: body.pop("source"))
        with self.assertRaises(manifest.ManifestError) as caught:
            self.fetch(Opener())
        self.assertIn("it has no source", str(caught.exception))

    def test_dataset_fetch_and_ci_dataset_give_the_same_answer_on_the_manifest_and_each_mutant(self):
        agree = ci_generated()
        with open(os.path.join(SECOND, "manifest.json"), encoding="utf-8") as handle:
            original = json.load(handle)

        def mutant(edit):
            body = copy.deepcopy(original)
            edit(body)
            return body

        mutants = {
            "none": (lambda body: None, True),
            "seed 01": (lambda body: body["generator"].update(seed="01"), False),
            "seed 0": (lambda body: body["generator"].update(seed="0"), True),
            "seed 9 digits": (lambda body: body["generator"].update(seed="123456789"), True),
            "seed 10 digits": (lambda body: body["generator"].update(seed="1234567890"), False),
            "seed number": (lambda body: body["generator"].update(seed=1), False),
            "tool": (lambda body: body["generator"].update(tool="other"), False),
            "generator key": (lambda body: body["generator"].update(extra=1), False),
            "slash": (lambda body: body["files"][0].update(file="a/b.csv"), False),
            "dot dot": (lambda body: body["files"][0].update(file="a..csv"), False),
            "not csv": (lambda body: body["files"][0].update(file="a.txt"), False),
            "entry key": (lambda body: body["files"][0].update(path="x"), False),
            "loader": (lambda body: body["files"][0].update(loader="Other"), False),
            "rows bool": (lambda body: body["files"][0].update(rows=True), False),
            "table not SC_Data": (lambda body: body["files"][0].update(table="not a table"), False),
            "rows -1": (lambda body: body["files"][0].update(rows=-1), False),
            "no files": (lambda body: body.update(files=[]), False),
            "source": (lambda body: body.update(source={}), False),
        }
        for label, (edit, expected) in mutants.items():
            with self.subTest(mutant=label):
                body = mutant(edit)
                self.assertIs(dataset_fetch.generated(body), expected, label)
                self.assertEqual(dataset_fetch.generated(body), agree(body), label)
        reordered = {key: original[key] for key in ("snapshotDate", "name", "horizon", "generator", "files")}
        self.assertEqual((dataset_fetch.generated(original), dataset_fetch.generated(reordered)), (True, False))
        self.assertEqual(agree(original), True)
        self.assertEqual(agree(reordered), False)
        self.assertEqual((dataset_fetch.generated([]), agree([])), (False, False))


class FixBomTest(unittest.TestCase):
    def test_headers_lose_their_spaces_and_yes_no_become_1_0(self):
        self.assertEqual(dataset_fetch.fix_bom(BOM_UPSTREAM), BOM_LOADED)

    def test_the_other_bytes_stay_crlf_included(self):
        mixed = b"a,Is Alternate,Unit of Measure\r\n\"x,NO\",NO,y\n,YES,\r\nNO,yes,NO"
        self.assertEqual(dataset_fetch.fix_bom(mixed), b"a,IsAlternate,UnitOfMeasure\r\n\"x,NO\",0,y\n,1,\r\nNO,yes,NO")

    def test_a_file_without_the_column_only_gets_its_header_fixed(self):
        self.assertEqual(dataset_fetch.fix_bom(b"A b,c\r\nNO,YES\r\n"), b"AB,c\r\nNO,YES\r\n")
        self.assertEqual(dataset_fetch.fix_bom(b""), b"")

    def test_the_pinned_bom_gives_the_hash_of_story_1_9s_file(self):
        dataset_cache.load_folder()
        with open(os.path.join(dataset_cache.cache_folder(), "upstream", "dataset", "BOM.csv"), "rb") as handle:
            upstream = handle.read()
        self.assertEqual(sha(dataset_fetch.fix_bom(upstream)), GOLDEN_BOM)


if __name__ == "__main__":
    unittest.main()
