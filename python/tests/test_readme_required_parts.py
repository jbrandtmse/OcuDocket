"""Tier 1: the assembled README carries every part the release asks for (Story 30.2).

The README is the parts of docs/readme/ joined in name order (ci/release-tree.sh); a part whose detail moved to docs/details/ (Story
30.19) is satisfied by its detail doc together with its link in 90-more-detail.md. Each required part is one entry of REQUIRED: a name
and a test of the assembled text, or of one part. `check_required_parts(root)` returns one line for each part that is missing, each
line beginning with the part's name; a moved part whose detail doc is gone from docs/details raises FileNotFoundError instead. The
repository holds every part; for every entry a copy with that one part taken out (MUTANTS) is found, and the finding names the part.
A missing part is raised against the file that owns it, never written into a whole-entry part (01 to 07).

The no-"only entry" check: no sentence of the assembled README claims that OcuDocket is the only, the first or the sole entry with
something, or that no other entry has it, and none says "unlike". Nothing here starts a stack or reads an instance."""
import os
import re
import shutil
import tempfile
import unittest

from tests.test_readme_whole_entry import DETAILS_DIR, README_DIR, REPO, ROOT, assembled_readme, detail_names, folder, norm, part, part_names

COMMENT = re.compile(r"<!--.*?-->", re.DOTALL)
BLOCK = r"<!-- ci-run: %s -->\n```\w*\n(.*?)\n```"
WHOLE_ENTRY_PARTS = (
    "01-tldr.md",
    "02-screenshots.md",
    "03-five-minutes-as-sam.md",
    "04-why-i-built-this.md",
    "05-bonus-table.md",
    "06-tour.md",
    "07-four-tasks.md",
)

LATER_DATE = (
    "An install with a later as-of date works from the same data: the dataset cannot know what arrived or shipped after its snapshot "
    "date, Friday, December 11, 2026."
)
IDEA = 'the idea "Add an "error stats" visualizer (graph, dashboard or KPI) to production interface"'
IDEA_TITLE = '"Add an "error stats" visualizer (graph, dashboard or KPI) to production interface"'
IDEA_LINK = "https://ideas.intersystems.com/ideas/DPI-I-772"
STOP_MESSAGE = "This instance already holds data other than the supplied dataset, so OcuDocket was not installed."
ENTRY_WORDS = re.compile(
    r"\b(entry|entries|entrant|entrants|submission|submissions|competitor|competitors|other (project|projects|tool|tools|product|products))\b",
    re.IGNORECASE,
)


def block(text, name):
    """The fenced block that follows the `ci-run: <name>` marker, or ''."""
    found = re.search(BLOCK % re.escape(name), text, re.DOTALL)
    return found.group(1) if found else ""


def first_paragraph(text):
    """The first paragraph after a part's heading (and, in a detail doc, after its link back to the README)."""
    paragraphs = [piece for piece in text.split("\n\n") if piece.strip() and not piece.startswith(("#", "[Back to the README]"))]
    return norm(paragraphs[0]) if paragraphs else ""


def public_text(root):
    """The assembled README followed by the detail docs, which it links."""
    return assembled_readme(root) + "\n" + "\n".join(part(root, name) for name in detail_names(root))


def linked(root, name):
    """Whether the detail doc `name` is in docs/details and 90-more-detail.md links it."""
    return name in detail_names(root) and (REPO + "docs/details/" + name + ")") in part(root, "90-more-detail.md")


def required_parts(root):
    """Every required part as (name, whether the README at `root` carries it)."""
    text = assembled_readme(root)
    flat = norm(text)
    everything = public_text(root)
    install = part(root, "10-install.md")
    ipm = part(root, "11-ipm.md")
    humidity = part(root, "53-humidity.md")
    warehouse = part(root, "58-warehouse-kpis.md")
    kpi_113 = re.search(r"([^.]*is the as-of date, gives <!-- expected: [^>]*sales\.late-orders\.on-or-before -->[0-9][0-9,]*\.)", warehouse)
    return [
        ("FR-1 the later-date note", LATER_DATE in norm(install)),
        ("FR-12 There is no Undo.", "There is no Undo." in norm(part(root, "36-no-undo.md"))),
        ("FR-25 the next-expiring command with the account", "-u sam:ocudocket" in block(text, "api-next-expiring")),
        ("FR-26 the task 3 heading", "\n## Task 3, humidity alerts: the storm warning\n" in "\n" + humidity and linked(root, "53-humidity.md")),
        ("FR-31 DPI-I-772 quoted with its link (the idea part)", IDEA in part(root, "59-feed-health.md") and IDEA_LINK in part(root, "59-feed-health.md") and linked(root, "59-feed-health.md")),
        ("FR-31 DPI-I-772 quoted with its link (the Bonus Table row)", IDEA_TITLE in part(root, "05-bonus-table.md") and IDEA_LINK in part(root, "05-bonus-table.md")),
        ("FR-32 the install block", block(text, "install") == "./install.sh"),
        ("FR-32 the account sam and the password ocudocket", "the account `sam` and the password `ocudocket`" in norm(install)),
        ("FR-32 the Tested on part", "\n## Tested on\n" in "\n" + part(root, "41-tested-on.md") and linked(root, "41-tested-on.md")),
        ("FR-32 Windows through WSL 2 is not tested.", "Windows through WSL 2 is not tested." in norm(install)),
        ("FR-32 the no-bash block", block(text, "no-bash") == "docker compose up -d"),
        ("FR-32 the default address", "open `http://localhost:52773/ocudocket/`" in norm(install)),
        ("FR-34 the reset block", block(text, "reset") == "./reset.sh"),
        ("FR-35 the IPM load", 'zpm "load /tmp/ocudocket"' in block(text, "ipm-package") and "%IPM.Main" in block(text, "ipm-manager")),
        ("FR-35 the stop message", ("> " + STOP_MESSAGE) in ipm),
        ("FR-35 no saved copy and no reset", "The IPM install has no saved copy and no reset." in norm(ipm)),
        ("FR-35 the MCP server is not installed", "The MCP server is a separate, optional piece that this package does not install." in norm(ipm)),
        ("FR-39 the second dataset heading", "\n## A second dataset\n" in "\n" + part(root, "80-second-dataset.md")),
        (
            "FR-39 the generate blocks",
            all(block(text, name) for name in ("generate-dataset", "generate-another-dataset", "generate-in-instance")),
        ),
        ("FR-40 the back-test table", "| Estimate | Mean absolute error in days |" in part(root, "70-back-test.md")),
        ("FR-40 the back-test command", "OcuDocket.Ops.Backtest" in block(text, "backtest")),
        ("FR-41 the api-status block", "/api/v1/status" in block(text, "api-status")),
        ("FR-41 the link to the contract", "[`contract/ocudocket-api.json`](" + REPO + "contract/ocudocket-api.json)" in flat),
        ("FR-44 Connect an MCP client", "\n### Connect an MCP client\n" in "\n" + part(root, "45-mcp.md")),
        (
            "the four tasks: Task 1 and its step",
            part(root, "51-on-time.md").startswith("## Task 1:") and 'under "The four tasks"' in part(root, "51-on-time.md") and linked(root, "51-on-time.md"),
        ),
        (
            "the four tasks: Task 2 and its command",
            part(root, "52-lots.md").startswith("## Task 2:") and bool(block(part(root, "07-four-tasks.md"), "api-next-expiring")) and linked(root, "52-lots.md"),
        ),
        (
            "the four tasks: Task 3 step",
            'open "Humidity alerts" under "The four tasks"' in humidity,
        ),
        (
            "the four tasks: Task 4 and its step",
            "Task 4 asks" in first_paragraph(warehouse) and 'under "The four tasks"' in warehouse and linked(root, "58-warehouse-kpis.md"),
        ),
        (
            "the SCO notice in the install part",
            first_paragraph(install).startswith("OcuDocket runs only on InterSystems Supply Chain Orchestrator."),
        ),
        ("the SCO notice in the IPM part", "It does not install on plain InterSystems IRIS." in norm(ipm)),
        (
            "DW-288 the 113 sentence names the as-of date",
            bool(kpi_113) and "Friday, December 11, 2026" in norm(kpi_113.group(1)),
        ),
        ("DW-288 no gate or demo password named", not re.search(r"(gate|demo) password|DEMO_\w*PASSWORD", everything, re.IGNORECASE)),
    ]


def check_required_parts(root):
    return ["%s: missing" % name for name, held in required_parts(root) if not held]


def check_no_only_entry(root):
    """No sentence of the assembled README and the detail docs it links (comments out) says OcuDocket is the only, first or sole entry with something, or that no
    other entry has it, or says 'unlike'."""
    text = COMMENT.sub("", public_text(root))
    found = []
    for sentence in re.split(r"(?<=[.!?])\s+", norm(text)):
        plain = sentence.replace("read-only", "read").replace("Read-only", "Read")
        bare = re.sub(r"\blog entr(y|ies)\b", "log", plain, flags=re.IGNORECASE)
        if re.search(r"\b(only|first|sole|no other)\b", bare, re.IGNORECASE) and ENTRY_WORDS.search(bare):
            found.append("a sentence compares OcuDocket with other entries: " + sentence)
        if re.search(r"\bunlike\b", bare, re.IGNORECASE):
            found.append("a sentence says unlike: " + sentence)
    return found


# One edit for each required part that removes it: (part name, file, text to find, text to put in its place).
MUTANTS = [
    ("FR-1 the later-date note", "10-install.md", LATER_DATE, ""),
    ("FR-12 There is no Undo.", "36-no-undo.md", "There is no Undo.", "An approved decision stands."),
    ("FR-25 the next-expiring command with the account", "07-four-tasks.md", "curl -s -u sam:ocudocket", "curl -s"),
    ("FR-26 the task 3 heading", "53-humidity.md", "## Task 3, humidity alerts: the storm warning", "## The storm warning"),
    ("FR-31 DPI-I-772 quoted with its link (the idea part)", "59-feed-health.md", "https://ideas.intersystems.com/ideas/DPI-I-772.", "the Ideas portal."),
    ("FR-31 DPI-I-772 quoted with its link (the Bonus Table row)", "05-bonus-table.md", IDEA_LINK + ".", "the Ideas portal."),
    ("FR-32 the install block", "10-install.md", "<!-- ci-run: install -->", ""),
    ("FR-32 the account sam and the password ocudocket", "10-install.md", "the account `sam` and the password `ocudocket`", "the account you made"),
    ("FR-32 the Tested on part", "41-tested-on.md", "## Tested on", "## Rehearsal"),
    ("FR-32 Windows through WSL 2 is not tested.", "10-install.md", "Windows through WSL 2 is not tested.", ""),
    ("FR-32 the no-bash block", "10-install.md", "<!-- ci-run: no-bash -->", ""),
    ("FR-32 the default address", "10-install.md", "open `http://localhost:52773/ocudocket/`", "open the address"),
    ("FR-34 the reset block", "20-reset.md", "<!-- ci-run: reset -->", ""),
    ("FR-35 the IPM load", "11-ipm.md", 'zpm "load /tmp/ocudocket"', 'zpm "list"'),
    ("FR-35 the stop message", "11-ipm.md", "> " + STOP_MESSAGE, "> It stops."),
    ("FR-35 no saved copy and no reset", "11-ipm.md", "The IPM install has no saved copy and no reset.", ""),
    ("FR-35 the MCP server is not installed", "11-ipm.md", "The MCP server is a separate, optional piece that this package does not install.", ""),
    ("FR-39 the second dataset heading", "80-second-dataset.md", "## A second dataset", "## Data"),
    ("FR-39 the generate blocks", "80-second-dataset.md", "<!-- ci-run: generate-in-instance -->", ""),
    ("FR-40 the back-test table", "70-back-test.md", "| Estimate | Mean absolute error in days |", "| Estimate | Error |"),
    ("FR-40 the back-test command", "70-back-test.md", "<!-- ci-run: backtest -->", ""),
    ("FR-41 the api-status block", "30-api.md", "<!-- ci-run: api-status -->", ""),
    ("FR-41 the link to the contract", "30-api.md", "[`contract/ocudocket-api.json`](" + REPO + "contract/ocudocket-api.json)", "`contract/ocudocket-api.json`"),
    ("FR-44 Connect an MCP client", "45-mcp.md", "### Connect an MCP client", "### Connect"),
    ("the four tasks: Task 1 and its step", "51-on-time.md", 'under "The four tasks"', "on the home view"),
    ("the four tasks: Task 2 and its command", "52-lots.md", "## Task 2:", "## The lot API:"),
    ("the four tasks: Task 3 step", "53-humidity.md", 'open "Humidity alerts" under "The four tasks"', 'open "Humidity alerts"'),
    ("the four tasks: Task 4 and its step", "58-warehouse-kpis.md", "Task 4 asks", "The warehouse KPIs are"),
    (
        "the SCO notice in the install part",
        "10-install.md",
        "OcuDocket runs only on InterSystems Supply Chain Orchestrator.",
        "OcuDocket runs on Docker.",
    ),
    ("the SCO notice in the IPM part", "11-ipm.md", "It does not install on plain InterSystems IRIS.", ""),
    ("DW-288 the 113 sentence names the as-of date", "58-warehouse-kpis.md", "As of Friday, December 11, 2026, another reading", "Another reading"),
    ("DW-288 no gate or demo password named", "52-lots.md", "On the online demo, task check 2", "On the online demo, with the gate password DEMO_GATE_PASSWORD, task check 2"),
]


class RequiredPartsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scratch = tempfile.TemporaryDirectory()
        cls.base = os.path.join(cls.scratch.name, "base")
        shutil.copytree(os.path.join(ROOT, README_DIR), os.path.join(cls.base, README_DIR))
        shutil.copytree(os.path.join(ROOT, DETAILS_DIR), os.path.join(cls.base, DETAILS_DIR))

    @classmethod
    def tearDownClass(cls):
        cls.scratch.cleanup()

    def mutant(self, relative, old, new):
        target = os.path.join(self.scratch.name, "mutant-%d" % len(os.listdir(self.scratch.name)))
        shutil.copytree(self.base, target)
        path = os.path.join(target, folder(target, relative), relative)
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
        self.assertIn(old, text, "the mutant changes nothing: " + relative)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text.replace(old, new))
        return target

    def test_every_required_part_has_a_mutant(self):
        self.assertEqual([name for name, _ in required_parts(ROOT)], [name for name, *_ in MUTANTS])

    def test_the_repository_carries_every_required_part(self):
        self.assertEqual(check_required_parts(ROOT), [])

    def test_a_copy_without_one_part_is_found_and_names_the_part(self):
        for name, relative, old, new in MUTANTS:
            with self.subTest(part=name):
                self.assertEqual(check_required_parts(self.base), [], "the copy is not the repository's README")
                found = check_required_parts(self.mutant(relative, old, new))
                self.assertEqual(found, ["%s: missing" % name])

    def test_a_moved_part_needs_its_more_detail_link_and_its_doc(self):
        for name, doc, entry in (
            ("41-tested-on.md", "41-tested-on", "FR-32 the Tested on part"),
            ("51-on-time.md", "51-on-time", "the four tasks: Task 1 and its step"),
            ("52-lots.md", "52-lots", "the four tasks: Task 2 and its command"),
            ("53-humidity.md", "53-humidity", "FR-26 the task 3 heading"),
            ("58-warehouse-kpis.md", "58-warehouse-kpis", "the four tasks: Task 4 and its step"),
            ("59-feed-health.md", "59-feed-health", "FR-31 DPI-I-772 quoted with its link (the idea part)"),
        ):
            with self.subTest(part=name):
                link = "(" + REPO + "docs/details/" + doc + ".md)"
                self.assertEqual(check_required_parts(self.mutant("90-more-detail.md", link, "(" + REPO + "docs/details/other.md)")), ["%s: missing" % entry])

                def without_doc(root, name=name):
                    os.remove(os.path.join(root, DETAILS_DIR, name))

                target = os.path.join(self.scratch.name, "nodoc-" + name)
                shutil.copytree(self.base, target)
                without_doc(target)
                with self.assertRaises(FileNotFoundError):
                    check_required_parts(target)

    def test_no_missing_part_was_written_into_a_whole_entry_part(self):
        names = part_names(ROOT)
        for relative in WHOLE_ENTRY_PARTS:
            self.assertIn(relative, names)
            text = part(ROOT, relative)
            self.assertNotIn(LATER_DATE, text)
            self.assertNotIn("](contract/ocudocket-api.json)", text)

    def test_no_sentence_claims_the_only_or_first_entry(self):
        self.assertEqual(check_no_only_entry(ROOT), [])

    def test_a_put_back_claim_about_other_entries_is_found(self):
        found = check_no_only_entry(
            self.mutant("36-no-undo.md", "A reset is the only way back", "OcuDocket is the only entry with a put-back and a before and after log. A reset is the only way back")
        )
        self.assertEqual(len(found), 1)
        self.assertIn("only entry", found[0])

    def test_a_first_entry_claim_is_found(self):
        found = check_no_only_entry(
            self.mutant("56-chase-overdue-shipments.md", "all together or not at all", "all together or not at all. It was the first entry to log each change")
        )
        self.assertEqual(len(found), 1)

    def test_a_no_other_entry_claim_is_found(self):
        found = check_no_only_entry(self.mutant("36-no-undo.md", "There is no Undo.", "There is no Undo. No other entry puts a change back."))
        self.assertEqual(len(found), 1)
        self.assertIn("No other entry", found[0])

    def test_unlike_is_found(self):
        found = check_no_only_entry(self.mutant("36-no-undo.md", "There is no Undo.", "Unlike a database, there is no Undo."))
        self.assertEqual(len(found), 1)
        self.assertIn("unlike", found[0])

    def test_a_log_entry_and_read_only_stay_allowed(self):
        found = check_no_only_entry(self.mutant("36-no-undo.md", "There is no Undo.", "The first log entry is a read-only row. There is no Undo."))
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
