"""Tier 1: the README's whole-entry parts (docs/readme/01-tldr.md to 07-four-tasks.md) and the small edits that go with them.

The parts sort in front of every other part: the TL;DR, the screenshots, "Five minutes as Sam", "Why I built this", the Bonus Table,
the three-minute tour and "The four tasks". A part's detail page lives in docs/details/ (Story 30.19): `part()` reads a name from
docs/readme and, failing that, from docs/details. The TL;DR, "Why I built this" and the placed Bonus rows are the owner-approved words, held below as constants and
compared after whitespace is normalized. The tour and Sam's story are checked against the router, the catalogs and the
Tableau workbook: every link opens a route, every quoted label is a screen text, a heading or a dashboard of the workbook. The small
edits to the install, IPM, No Undo, short today, shipping-rule, feed-health and architecture texts are pinned by the words they add or
take out (the limit sentence says "one row" in the tour and No Undo and keeps "one order or line" in move suppliers; the due-date
sentence is in the tour and in short today and says nothing of the committed dates' information),
and the Tableau part, which keeps its text, by the items the bonus definitions ask for.

Each check is a function of a root folder that returns what is wrong, as a list of lines. A test runs it on the repository (no
finding) and on a copy with one change that breaks the rule (a finding). The copy holds only the files the checks read. Nothing
here starts a stack or reads an instance."""
import importlib.util
import json
import os
import re
import shutil
import tempfile
import unittest
from decimal import Decimal

from tests.test_second_dataset import RECORDED_SENTENCE

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
README_DIR = os.path.join("docs", "readme")
DETAILS_DIR = os.path.join("docs", "details")
REPO = "https://github.com/jbrandtmse/OcuDocket/blob/main/"
NEW_PARTS = (
    "01-tldr.md",
    "02-screenshots.md",
    "03-five-minutes-as-sam.md",
    "04-why-i-built-this.md",
    "05-bonus-table.md",
    "06-tour.md",
    "07-four-tasks.md",
)
NEXT_PART = "09-online-demo.md"
SAM_PARTS = ("03-five-minutes-as-sam.md", "06-tour.md")
DEMO = "https://demo.ocudocket.com/ocudocket/"
LOCAL = "http://localhost:52773/ocudocket/"
IMAGE = "containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3"
DUE_DATE = (
    "an order counts as due on the date the store requested, because OcuDocket takes the requested dates as the promise to the store "
    "and does not use the dataset's committed dates."
)
LIMIT = "a write that times out and that the product commits late can leave one row changed"
MOVE_LIMIT = "a write that times out and that the product commits late can leave one order or line changed"
MAIN_NUMBER = "the main number of every decision opens the rows behind it"
HEADER = ["Bonus Title", "Proof", "Added"]
SENTENCE_BONUS = "Each row is subject to the contest's published bonus definitions."

# The organizers' twelve titles, in the template's order.
TEMPLATE = [
    "Build Your Own Dataset",
    "Business Intelligence Visualization",
    "Embedded Python",
    "Docker Container Usage",
    "IPM Package Deployment",
    "Online Demo",
    "Implement an InterSystems Community Idea",
    "Find a Bug in Supply Chain Orchestrator",
    "Complete the Survey",
    "First Article on Developer Community",
    "Second Article on Developer Community",
    "Video",
]
# Rows that the release places at its own time (IPM and Online Demo, once the package is published and the demo serves the release),
# and the rows already placed from the owner-approved words. The story that places a row removes its title from NOT_YET_PLACED and
# adds its owner-approved words to PLACED_ROWS: check (b) fails for a title of LATER_ROWS that is in neither.
LATER_ROWS = ("Build Your Own Dataset", "Embedded Python", "IPM Package Deployment", "Online Demo")
NOT_YET_PLACED = []
# The parts this story edits besides the new ones: their whole text is held to US spelling and the banned words.
EDITED_PARTS = (
    "09-online-demo.md",
    "10-install.md",
    "11-ipm.md",
    "80-second-dataset.md",
    "90-more-detail.md",
    "30-api.md",
    "36-no-undo.md",
    "38-short-today.md",
    "39-move-suppliers.md",
    "39-order-short-parts.md",
    "41-tested-on.md",
    "53-humidity.md",
    "55-shipping-rule.md",
    "56-chase-overdue-shipments.md",
    "58-warehouse-kpis.md",
    "59-feed-health.md",
)
# The lead list of the tour, in order: a key each bullet holds.
LEAD_KEYS = ["puts back what it already changed", "before and after", "Cautious option", "back-test", "MCP server", "Five kinds"]
LEAD_STEPS = {"puts back what it already changed": 3, "before and after": 4, "Cautious option": 2, "Five kinds": 1}
# The release documents (docs/release/): read by the same spelling and banned-word lists as the parts above.
RELEASE_DOCS = (os.path.join("docs", "release", "procedure.md"), os.path.join("docs", "release", "notes.md"))
# The sections the placed texts (TL;DR, Bonus rows) and the tour name; each must be a heading of some part.
PLACED_SECTIONS = ["No Undo", "Tableau", "Five minutes as Sam", "Data feed health", "MCP server", "The back-test of the arrival estimates"]
# What each numbered step must hold, in order: one phrase, or a tuple of phrases.
TOUR_STEPS = [
    ("The decision list", "When a part is short today"),
    ("One decision", "the recommended option gives its reason"),
    ("Approve", '"Changed"'),
    "The decision log",
    "The four task checks",
    "Tableau",
]
SAM_STEPS = [
    "signs in",
    '"Next step"',
    '"Approve"',
    ('"Done."', '"Changed"'),
    '"See it in the decision log"',
    ('"Warehouse dashboard"', "each KPI of task 4"),
]

TLDR = (
    'OcuDocket is a Monday-morning decision list for Sam, the warehouse manager in the Holiday Rush '
    'scenario, built on InterSystems Supply Chain Orchestrator. Stated rules, which run as Embedded '
    "Python inside IRIS with no AI model, turn the warehouse's data into five kinds of decisions, each "
    'with its figures, options and deadline, plus three warehouse jobs and a storm warning. When Sam '
    "approves an option, OcuDocket makes the real change in the product's data. If a change fails, it "
    'puts back what it already changed (one limit is stated under "No Undo"). Every decision is logged '
    'with its effect before and after, and it stands until a reset: there is no Undo. It installs with '
    'one command in Docker or with IPM, and it has an online demo at https://demo.ocudocket.com/.'
)

WHY = [
    (
        "The contest asks a simple question: would Sam use this on a Monday morning in December? I didn't "
        'think another dashboard would answer it. By Monday, Sam already knows something is wrong. What Sam '
        'needs is to know what to do about it, why, and by when.'
    ),
    (
        'Supply Chain Orchestrator already has the machinery for that part: it raises issues, analyzes them '
        "and runs a workflow toward a decision. I wanted to build on it. OcuDocket turns the warehouse's data"
        ' into a short list of decisions, each with its figures, its options and a deadline, and every '
        'recommendation shows the numbers and the reason behind it.'
    ),
    (
        'I also wanted Approve to mean something. When Sam approves, OcuDocket makes the real change in the '
        "product's data. If a change fails, it puts back what it already changed, and every decision is "
        'logged with its effect before and after. There is no Undo, so the log matters.'
    ),
    (
        'I chose stated rules over an AI model on purpose. A warehouse manager should be able to read why a '
        'recommendation was made and check it against the data. The rules run as Embedded Python inside IRIS,'
        ' and the install needs no key or sign-up.'
    ),
]

PLACED_ROWS = [
    (
        'Build Your Own Dataset',
        (
            'A second dataset in `data/second/`, made by OcuDocket\'s own dataset generator '
            '(`python/ocudocket_tools/generator.py`) from seed `1` and the snapshot date 2026-12-11. It has the supplied '
            'catalog with its own orders, stock, shipments, demand, prices and dates. It installs with '
            '`OCUDOCKET_DATASET=second` (see "A second dataset"), and its expected figures are in '
            '`expected/second/2026-12-11/`. ' + RECORDED_SENTENCE
        ),
        '+',
    ),
    (
        'Business Intelligence Visualization',
        (
            'A Tableau Desktop workbook, `bi/tableau/OcuDocket.twb`, with the dashboard "Late shipments and the '
            'sales orders they hold up". Sam picks a supplier and sees its late shipments and the sales orders '
            'they hold up, to decide which supplier to call. It reads two of OcuDocket\'s three read-only SQL views over a read-only '
            'account (see "[Tableau](' + REPO + 'docs/details/16-tableau.md)").'
        ),
        '+',
    ),
    (
        'Embedded Python',
        (
            "OcuDocket's rules (every decision, job and warning) are Python packages in `python/` that IRIS runs as "
            'Embedded Python through `OcuDocket.Rules.Bridge`. So do the weather feed and the dataset generator '
            '(`##class(OcuDocket.Ops.Generator).Run`).'
        ),
        '+',
    ),
    (
        'Docker Container Usage',
        (
            '`./install.sh` (or `docker compose up -d`) runs OcuDocket on the required Supply Chain Orchestrator '
            'Community Edition image. "Five minutes as Sam" walks one warehouse task after the install.'
        ),
        '+',
    ),
    (
        'IPM Package Deployment',
        (
            '`zpm "install ocudocket"` installs the package published with the Open Exchange listing from the community package '
            'registry, in place of the `zpm "load /tmp/ocudocket"` line of "Install into your own instance with IPM". If the '
            'package manager has no repository yet, run `zpm "repo -r -n registry -url https://pm.community.intersystems.com/"` '
            'first. To verify the install: `Write ##class(OcuDocket.Core.SavedCopy).IsReady()` prints 1, and the install prints a '
            '`CHECK` line for each of the 17 tables and each reference figure (see "Install into your own instance with IPM").'
        ),
        '+',
    ),
    (
        'Online Demo',
        (
            'https://demo.ocudocket.com/: press "Enter the demo" on its sign-in page; no account or password is needed. Some '
            'controls are switched off on the demo and listed under "The online demo".'
        ),
        '+',
    ),
    (
        'Implement an InterSystems Community Idea',
        (
            '"[Data feed health](' + REPO + 'docs/details/59-feed-health.md)" implements the idea DPI-I-772, "Add an "error stats" visualizer (graph, dashboard'
            ' or KPI) to production interface": https://ideas.intersystems.com/ideas/DPI-I-772. It counts the '
            "weather feed's attempts and errors by type, so Sam can tell whether a humidity reading that looks "
            'old comes from a failing feed.'
        ),
        '+',
    ),
    (
        'Find a Bug in Supply Chain Orchestrator',
        (
            'https://github.com/intersystems-community/sco-bug-reports/issues/7 and '
            'https://github.com/intersystems-community/sco-bug-reports/issues/8'
        ),
        '+',
    ),
]


def norm(text):
    return " ".join(text.split())


def read(root, *parts):
    with open(os.path.join(root, *parts), encoding="utf-8") as handle:
        return handle.read()


def folder(root, name):
    """The folder that holds the part: docs/readme, else docs/details (a moved part)."""
    return README_DIR if os.path.exists(os.path.join(root, README_DIR, name)) else DETAILS_DIR


def part(root, name):
    return read(root, folder(root, name), name)


def part_names(root):
    return sorted(name for name in os.listdir(os.path.join(root, README_DIR)) if name.endswith(".md"))


def blocks(text):
    """The text's paragraphs, each on one line: a blank line, a numbered item or a bullet starts a new one."""
    found, buffer = [], []
    for line in text.split("\n"):
        if not line.strip():
            if buffer:
                found.append(" ".join(buffer))
            buffer = []
        elif re.match(r"(\d+\.|-) ", line) and buffer:
            found.append(" ".join(buffer))
            buffer = [line.strip()]
        else:
            buffer.append(line.strip())
    if buffer:
        found.append(" ".join(buffer))
    return found


def detail_names(root):
    path = os.path.join(root, DETAILS_DIR)
    return sorted(name for name in os.listdir(path) if name.endswith(".md")) if os.path.isdir(path) else []


def headings(root, details=True):
    """Every ## or ### heading of every part and, unless `details` is false, of every detail doc."""
    found = set()
    for name in part_names(root) + (detail_names(root) if details else []):
        for line in part(root, name).split("\n"):
            match = re.match(r"#{2,3} (.+)", line)
            if match:
                found.add(match.group(1).strip())
    return found


def table(root):
    """The Bonus Table's header cells and its rows' cells, from the part's lines that start with a bar."""
    lines = [line.strip() for line in part(root, "05-bonus-table.md").split("\n") if line.strip().startswith("|")]
    cells = [[cell.strip() for cell in line.strip("|").split("|")] for line in lines]
    return (cells[0] if cells else []), [row for row in cells[1:] if not all(re.fullmatch(r":?-+:?", cell) for cell in row)]


def catalogs_module():
    spec = importlib.util.spec_from_file_location("ocd_catalogs", os.path.join(ROOT, "ci", "catalogs.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def route_paths(root):
    found = []
    for folder, _, files in os.walk(os.path.join(root, "web", "src", "app")):
        if "routes.ts" in files:
            found += re.findall(r"path:\s*'([^']+)'", read(root, os.path.relpath(os.path.join(folder, "routes.ts"), root)))
    return sorted(set(found))


def links(text):
    return [link.rstrip(".,;:") for link in re.findall(r"https?://[^\s<>\"`)]+", text)]


def unfenced(text):
    """The text without its fenced blocks: a fenced block is a command, not a label or a link to open."""
    return re.sub(r"```.*?```", "", text, flags=re.S)


def check_order(root):
    """(a) The new parts are the first five parts, in this order, then the online demo."""
    names, want = part_names(root), list(NEW_PARTS) + [NEXT_PART]
    for index, name in enumerate(want):
        if index >= len(names) or names[index] != want[index]:
            return ["part %d is %s, not %s" % (index + 1, names[index] if index < len(names) else "missing", name)]
    return []


def check_placed(root, not_yet=None):
    """(b) The TL;DR, the placed Bonus rows and "Why I built this" are the owner-approved words, and a row of LATER_ROWS that is no
    longer in `not_yet` (NOT_YET_PLACED by default) has its words in PLACED_ROWS."""
    not_yet = NOT_YET_PLACED if not_yet is None else not_yet
    found = []
    held = [title for title, _, _ in PLACED_ROWS]
    for title in LATER_ROWS:
        if title not in not_yet and title not in held:
            found.append("Bonus row %s: placed with no owner-approved words in PLACED_ROWS" % title)
    tldr = part(root, "01-tldr.md")
    if [line for line in tldr.split("\n") if line.strip()][:2] != ["# OcuDocket", "## TL;DR"]:
        found.append("TL;DR: the part does not open with '# OcuDocket' and '## TL;DR'")
    if norm("\n".join(line for line in tldr.split("\n") if not line.startswith("#"))) != norm(TLDR):
        found.append("TL;DR: the words differ from the owner-approved text")
    why = part(root, "04-why-i-built-this.md")
    if why.split("\n")[0] != "## Why I built this":
        found.append("Why I built this: the heading differs")
    if [norm(p) for p in why.split("\n\n")[1:] if p.strip()] != [norm(p) for p in WHY]:
        found.append("Why I built this: the four paragraphs differ from the owner-approved text")
    _, rows = table(root)
    by_title = {row[0]: row for row in rows}
    for title, proof, added in PLACED_ROWS:
        row = by_title.get(title)
        if row is None:
            found.append("Bonus row %s: missing" % title)
        elif len(row) != 3 or norm(row[1]) != norm(proof) or row[2] != added:
            found.append("Bonus row %s: the words differ from the owner-approved text" % title)
    return found


def check_bonus(root):
    """(c) The Bonus Table follows the template: its header, its titles in order, each Proof non-blank, each Added a plus."""
    text = part(root, "05-bonus-table.md")
    found = []
    if text.split("\n")[0] != "## Bonus Table":
        found.append("the heading is not '## Bonus Table'")
    if SENTENCE_BONUS not in norm(text):
        found.append("the part lacks: " + SENTENCE_BONUS)
    header, rows = table(root)
    if header != HEADER:
        found.append("the header is %r, not %r" % (header, HEADER))
    last = -1
    for row in rows:
        if len(row) != 3:
            found.append("a row has %d cells: %s" % (len(row), row[0]))
            continue
        title, proof, added = row
        if title not in TEMPLATE:
            found.append("a title is not in the template: " + title)
            continue
        if TEMPLATE.index(title) <= last:
            found.append("a row is out of the template's order or repeated: " + title)
        last = max(last, TEMPLATE.index(title))
        if not proof.strip() or re.search(r"\[(?:AFTER|CHECK|OWNER)|\bTBD\b|\bTODO\b", proof):
            found.append("a Proof is blank or a placeholder: " + title)
        if added != "+":
            found.append("Added is not +: " + title)
        if title in NOT_YET_PLACED:
            found.append("a row that another story places is here: " + title)
    return found


def decision_uid(root):
    """The uid of the stop-buying decision as the code builds it: the kind's KIND and its subject, joined the way
    ocudocket.candidates.uid joins them; "?" when any of the three is not found."""
    kind_file = read(root, "python", "ocudocket", "kinds", "stop_buying.py")
    kind = re.search(r'^KIND = "([^"]+)"', kind_file, re.M)
    subject = re.search(r'"subject": "([^"]+)"', kind_file)
    joined = re.search(r'"%s([^%"]*)%s" % \(kind, subject\)', read(root, "python", "ocudocket", "candidates.py"))
    return kind.group(1) + joined.group(1) + subject.group(1) if kind and subject and joined else "?"


def route_matches(path, uid, fragment):
    pattern = "/".join(re.escape(uid) if seg == ":uid" else (r"[^/]+" if seg.startswith(":") else re.escape(seg)) for seg in path.split("/"))
    return re.fullmatch(pattern, fragment) is not None


def check_claims(root):
    """(d) Every backticked path, class (with its class method when one is named), section and link the new parts name exists."""
    found = []
    # A section quoted bare is a section of the README itself; a section that moved to docs/details is quoted as a link (below).
    paths, known, uid = route_paths(root), headings(root, details=False), decision_uid(root)
    for name in NEW_PARTS:
        text = part(root, name)
        for token in re.findall(r"`([^`\n]+)`", text):
            if re.fullmatch(r"(\./)?[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)*/?", token) and ("/" in token or re.search(r"\.[a-z]{1,4}$", token)):
                if not os.path.exists(os.path.join(root, token)):
                    found.append("%s: the path does not exist: %s" % (name, token))
            # A class of ours (`OcuDocket.Rules.Bridge`) is a file under src/; `##class(<class>).<method>` also names its class method.
            named = re.fullmatch(r"(##class\()?(OcuDocket(?:\.[A-Za-z0-9]+)+)(?(1)\)\.([A-Za-z0-9]+))", token)
            if named:
                source = os.path.join(root, "src", *named.group(2).split(".")) + ".cls"
                if not os.path.isfile(source):
                    found.append("%s: the class does not exist: %s" % (name, named.group(2)))
                elif named.group(3) and "ClassMethod %s(" % named.group(3) not in read(source):
                    found.append("%s: the class has no class method: %s" % (name, token))
        flat = norm(text)
        for pattern in (r"\(see \"([^\"]+)\"\)", r"the section \"([^\"]+)\"", r"under \"(No [A-Z]\w+)\""):
            for section in re.findall(pattern, flat):
                linked = re.fullmatch(r"\[([^\]]+)\]\(%s([^)\s]+)\)" % re.escape(REPO), section)
                if linked:
                    # A section quoted as "[Text](REPO path)": the linked doc exists and its heading is Text.
                    path = os.path.join(root, linked.group(2))
                    if not os.path.isfile(path) or read(root, linked.group(2)).split("\n")[0] != "## " + linked.group(1):
                        found.append("%s: the link of the section does not reach a doc headed %s: %s" % (name, linked.group(1), linked.group(2)))
                elif section not in known:
                    found.append("%s: no part has the section: %s" % (name, section))
    for name in SAM_PARTS + ("07-four-tasks.md",):
        demo, local = [], []
        for link in links(unfenced(part(root, name))):
            if link.startswith(REPO):
                if not os.path.exists(os.path.join(root, re.split(r"[?#]", link[len(REPO):])[0])):
                    found.append("%s: the link names no path of the repository: %s" % (name, link))
                continue
            for prefix, bucket in ((DEMO, demo), (LOCAL, local)):
                if link.startswith(prefix):
                    rest = link[len(prefix):]
                    bucket.append(rest)
                    if rest and not (rest.startswith("#/") and any(route_matches(path, uid, rest[2:]) for path in paths)):
                        found.append("%s: the link opens no route: %s" % (name, link))
                    break
            else:
                found.append("%s: a link is neither the demo's nor a local install's: %s" % (name, link))
        if demo != local:
            found.append("%s: the demo links %s and the local links %s name different routes" % (name, demo, local))
        if not demo:
            found.append("%s: no link" % name)
    return found


def check_public(root):
    """(e) Public text rules over the new parts."""
    module = catalogs_module()
    found = []
    for name in NEW_PARTS:
        text = part(root, name)
        flat = norm(text)
        for label, pattern in module.BRITISH:
            if re.search(pattern, text, re.I):
                found.append("%s: British spelling: %s" % (name, label))
        for label, pattern, flags in module.BANNED:
            if re.search(pattern, text, flags):
                found.append("%s: banned word: %s" % (name, label))
        if re.search(r"\bonly\b", re.sub(r"read-only", "", flat, flags=re.I), re.I):
            found.append("%s: says only" % name)
        if re.search(r"\b(?:the|a|is|was) first\b", flat, re.I):
            found.append("%s: says first" % name)
        if "undo" in re.sub(r"\bno undo\b", "", flat, flags=re.I).lower():
            found.append("%s: says undo outside 'no Undo'" % name)
        if re.search(r"every KPI", flat, re.I):
            found.append("%s: says every KPI" % name)
        if re.search(r"\[(AFTER|CHECK|OWNER)", text):
            found.append("%s: a review marker is left" % name)
        for paragraph in blocks(text):
            if re.search(r"all[ -]or[ -]nothing|guarantee", paragraph, re.I) and "commits late" not in paragraph:
                found.append("%s: all or nothing or guarantee in a paragraph with no 'commits late'" % name)
        if re.search(r"main number", flat, re.I) and MAIN_NUMBER not in flat.lower():
            found.append("%s: states the main-number rule in other words" % name)
        if name in SAM_PARTS:
            bare = re.sub(r"https?://\S+", "", text)
            bare = re.sub(r"(?m)^\s*\d+\. ", "", bare)
            bare = re.sub(r"\b(?:[Ss]tep|[Tt]ask check|[Tt]ask) \d\b", "", bare)
            for number in re.findall(r"\d+", bare):
                found.append("%s: a figure: %s" % (name, number))
    for relative in list(EDITED_PARTS) + [os.path.join("docs", "architecture.md")] + list(RELEASE_DOCS):
        if relative in RELEASE_DOCS or relative.endswith("architecture.md"):
            text = read(root, relative)
        else:
            text = part(root, relative)
        for label, pattern in module.BRITISH:
            if re.search(pattern, text, re.I):
                found.append("%s: British spelling: %s" % (relative, label))
        for label, pattern, flags in module.BANNED:
            if re.search(pattern, text, flags):
                found.append("%s: banned word: %s" % (relative, label))
    return found


def check_labels(root):
    """(f) Every quoted phrase in the tour and Sam's story is a whole catalog text, a heading or a dashboard of the Tableau workbook."""
    texts = [value[2] for value in catalogs_module().collect(root, []).values()]
    known = headings(root)
    dashboards = re.findall(r"<dashboard name='([^']+)'", read(root, "bi", "tableau", "OcuDocket.twb"))
    found = []
    for name in SAM_PARTS + ("07-four-tasks.md",):
        flat = norm(unfenced(part(root, name)))
        if flat.count('"') % 2:
            found.append("%s: an odd number of quotation marks" % name)
        for phrase in re.findall(r'"([^"]+)"', flat):
            if phrase not in known and phrase not in texts and phrase not in dashboards:
                found.append("%s: a quoted label is no screen text: %s" % (name, phrase))
    return found


def check_lead(root):
    """(g) The tour's lead list is six bullets, in this order, each pointing to where it is seen."""
    lines = part(root, "06-tour.md").split("\n")
    end = next((index for index, line in enumerate(lines) if re.match(r"\d+\. ", line)), len(lines))
    bullets = [line for line in lines[:end] if line.startswith("- ")]
    found = []
    if len(bullets) != len(LEAD_KEYS):
        return ["the lead list has %d bullets, not %d" % (len(bullets), len(LEAD_KEYS))]
    for bullet, key in zip(bullets, LEAD_KEYS):
        if key not in bullet:
            found.append("a lead bullet lacks %r, or is out of order: %s" % (key, bullet[:60]))
        if not re.search(r"Step \d|see the section \"", bullet):
            found.append("a lead bullet does not say where it is seen: %s" % bullet[:60])
        if key in LEAD_STEPS and ("Step %d " % LEAD_STEPS[key]) not in bullet:
            found.append("the lead bullet for %r does not point to step %d" % (key, LEAD_STEPS[key]))
    return found


def check_steps(root):
    """(g2) The tour holds its six numbered steps and Sam's story its six, each doing what the lead bullets and the story promise."""
    found = []
    for name, keys in (("06-tour.md", TOUR_STEPS), ("03-five-minutes-as-sam.md", SAM_STEPS)):
        steps = {int(m.group(1)): m.group(2) for m in re.finditer(r"^(\d+)\. (.*)$", part(root, name), re.M)}
        for number, held in enumerate(keys, 1):
            for key in (held,) if isinstance(held, str) else held:
                if key not in steps.get(number, ""):
                    found.append("%s: step %d lacks %r" % (name, number, key))
    return found


def assembled_readme(root):
    """The README as ci/release-tree.sh joins the parts: C-locale name order."""
    names = sorted(part_names(root), key=lambda name: name.encode("utf-8"))
    return "\n".join(part(root, name).rstrip("\n") + "\n" for name in names)


def check_assembled_wording(root):
    """(n, QA, Story 30.13) The rulings as a reader of the assembled README and its detail docs meets them: the limit says "one row" in
    one place (No Undo; the tour points to it) and "one order or line" in one (move suppliers); the due-date sentence stands twice and the committed dates are
    said to carry no information nowhere; a shipment already chased keeps its first time, said once."""
    text = " ".join((assembled_readme(root) + "\n" + "\n".join(part(root, name) for name in detail_names(root))).split())
    found = []
    for needle, count in (
        ("can leave one row changed", 1),
        ("can leave one order or line changed", 1),
        ("does not use the dataset's committed dates.", 2),
        ("carry no information", 0),
        ("keeps the time it was first chased, and the approval does not count it", 1),
    ):
        held = text.count(needle)
        if held != count:
            found.append("the assembled README holds %r %d times, not %d" % (needle, held, count))
    return found


def check_assembled(root):
    """(m, QA) The README as ci/release-tree.sh joins the parts (C-locale name order): `# OcuDocket` is its first line and its only
    top-level heading, the TL;DR is the first section and "Five minutes as Sam" the second, and every section a placed text names is a heading."""
    assembled = assembled_readme(root)
    top, sections, fenced = [], [], False
    for line in assembled.split("\n"):
        if line.startswith("```"):
            fenced = not fenced
        elif not fenced and line.startswith("# "):
            top.append(line)
        elif not fenced and line.startswith("## "):
            sections.append(line[3:].strip())
    found = []
    if assembled.split("\n")[0] != "# OcuDocket":
        found.append("the assembled README does not open with '# OcuDocket'")
    if top != ["# OcuDocket"]:
        found.append("the assembled README's top-level headings are %r, not just '# OcuDocket'" % top)
    if sections[:2] != ["TL;DR", "Five minutes as Sam"]:
        found.append("the first two sections are %r, not the TL;DR and Five minutes as Sam" % sections[:2])
    known = headings(root)
    for section in PLACED_SECTIONS:
        if section not in known:
            found.append("a placed text names the section '%s' and no part has it" % section)
    return found


def check_due(root):
    """(h) The tour and the short today part say why an order counts as due on the requested date, and neither says the committed dates
    carry no information (DW-794, U-263)."""
    found = []
    tour = norm(part(root, "06-tour.md"))
    short_today = norm(part(root, "38-short-today.md"))
    if DUE_DATE not in tour:
        found.append("the tour lacks the due-date sentence")
    if DUE_DATE[0].upper() + DUE_DATE[1:] not in short_today:
        found.append("38-short-today.md lacks the due-date sentence")
    for name, text in (("06-tour.md", tour), ("38-short-today.md", short_today)):
        if "carry no information" in text:
            found.append(name + " says the committed dates carry no information")
    return found


def check_small_parts(root):
    """(i) The SCO-only notice, the warehouse task, the IPM notice and the part that links the warehouse dashboard."""
    found = []
    install = part(root, "10-install.md")
    body = [line for line in install.split("\n") if line.strip() and not line.startswith("#")]
    if not body or not body[0].startswith("OcuDocket runs only on InterSystems Supply Chain Orchestrator."):
        found.append("10-install.md: the first body line does not start with the SCO notice")
    if IMAGE not in install:
        found.append("10-install.md: the image is no longer named")
    at = install.find("### Try a warehouse task")
    marks = [install.find("<!-- ci-run: install -->"), install.find("<!-- ci-run: no-bash -->")]
    if at < 0 or at < max(marks) or min(marks) < 0:
        found.append("10-install.md: '### Try a warehouse task' does not follow both launch blocks")
    elif '"Warehouse dashboard"' not in install[at:]:
        found.append("10-install.md: the warehouse task does not name Warehouse dashboard")
    elif "each KPI of task 4" not in norm(install[at:]):
        found.append("10-install.md: the warehouse task does not keep task check 4 to the KPIs of task 4")
    ipm = part(root, "11-ipm.md")
    first = next(paragraph for paragraph in blocks(ipm) if not paragraph.startswith("#"))
    if "It does not install on plain InterSystems IRIS." not in first:
        found.append("11-ipm.md: the first paragraph lacks the plain-IRIS sentence")
    if "IsReady()" not in ipm:
        found.append("11-ipm.md: no IsReady() check")
    if "#/warehouse-dashboard" not in part(root, "03-five-minutes-as-sam.md"):
        found.append("03-five-minutes-as-sam.md: no link to the warehouse dashboard")
    return found


def check_feed_and_tableau(root):
    """(j) The feed-health part names Sam; the Tableau part has the published bonus items."""
    found = []
    if "so that Sam can tell whether a humidity reading that looks out of date comes from a feed that is failing" not in norm(part(root, "59-feed-health.md")):
        found.append("59-feed-health.md: the purpose sentence does not name Sam")
    tableau = norm(part(root, "16-tableau.md"))
    for item in ("OcuDocket_BI_Tableau.Suppliers", "OcuDocket_BI_Tableau.LateShipments", "OcuDocket_BI_Tableau.OrdersAtStake", "bi/tableau/OcuDocket.twb", "Tableau Desktop", "local install", "which supplier to call"):
        if item not in tableau:
            found.append("16-tableau.md lacks: " + item)
    return found


def check_architecture(root):
    """(k) The demo proxy's paragraph names the Superset report."""
    paragraph = next((p for p in blocks(read(root, "docs", "architecture.md")) if p.startswith("The online demo runs the same container")), "")
    return [] if "the Superset report" in paragraph else ["docs/architecture.md: the demo proxy's paragraph lacks 'the Superset report'"]


def check_shipping_rule(root):
    """(l) The shipping-rule part claims what a test pins and shows only the figures that add up."""
    text = part(root, "55-shipping-rule.md")
    found = []
    if "every figure that rests on it" in norm(text):
        found.append("55-shipping-rule.md: claims every figure that rests on the minimum days")
    paragraph = next((p for p in blocks(text) if p.startswith("Approving a lower minimum days")), "")
    if "the shippable stock follows it" not in paragraph:
        found.append("55-shipping-rule.md: the approving paragraph does not name the shippable stock")
    for marker in re.findall(r"<!-- expected: \S+/(\S+) -->", paragraph):
        if not marker.startswith("stock.shippable."):
            found.append("55-shipping-rule.md: the approving paragraph shows another moving figure: " + marker)
    if re.search(r"<!-- expected: \S+/supply\.expires-unused\.(21|14|7)\.", text):
        found.append("55-shipping-rule.md: shows an expires-unused figure that does not add up to the savings")
    figures = json.loads(read(root, "expected", "supplied", "2026-12-11", "step-2a-engine.json"))["figures"]
    if Decimal(figures["supply.saves.0.value"]) + Decimal(figures["supply.expires-unused.0.value"]) != Decimal(figures["supply.expires-unused.21.value"]):
        found.append("expected/: the savings and the stock left do not add up to the 21-day figure")
    return found


def check_limit(root):
    """The No Undo part states Approve's one limit, which the TL;DR says is stated under "No Undo"; the tour points to it and the move
    suppliers part keeps its own words (one order or line)."""
    found = []
    if "Approve has one limit: %s." % LIMIT not in norm(part(root, "36-no-undo.md")):
        found.append("36-no-undo.md: the limit sentence is missing or changed")
    tour = norm(part(root, "06-tour.md"))
    if 'puts back what it already changed (one limit is stated under "No Undo")' not in tour or "This has one limit" in tour:
        found.append("06-tour.md: the pointer to the limit under No Undo is missing or changed")
    if "This has one limit: %s." % MOVE_LIMIT not in norm(part(root, "39-move-suppliers.md")):
        found.append("39-move-suppliers.md: the limit sentence is missing or changed")
    return found


# What the copy holds: the files the checks read.
COPIED = [
    "docs",
    "expected",
    os.path.join("src", "OcuDocket", "Text"),
    os.path.join("python", "ocudocket", "kinds", "stop_buying.py"),
    os.path.join("python", "ocudocket", "candidates.py"),
    os.path.join("python", "ocudocket_tools", "generator.py"),
    os.path.join("data", "second", "manifest.json"),
    os.path.join("src", "OcuDocket", "Rules", "Bridge.cls"),
    os.path.join("src", "OcuDocket", "Ops", "Generator.cls"),
    os.path.join("bi", "tableau", "OcuDocket.twb"),
    "install.sh",
]


def copy_of_repository(target):
    for item in COPIED:
        source = os.path.join(ROOT, item)
        destination = os.path.join(target, item)
        os.makedirs(os.path.dirname(destination), exist_ok=True)
        if os.path.isdir(source):
            shutil.copytree(source, destination, ignore=shutil.ignore_patterns("__pycache__"))
        else:
            shutil.copy(source, destination)
    for folder, _, files in os.walk(os.path.join(ROOT, "web", "src", "app")):
        if "routes.ts" in files:
            destination = os.path.join(target, os.path.relpath(folder, ROOT))
            os.makedirs(destination, exist_ok=True)
            shutil.copy(os.path.join(folder, "routes.ts"), destination)


class CopyAndMutant:
    """The copy-and-mutant harness of a README check test, mixed into a unittest.TestCase: `base` is one copy made by `copy`, each
    mutant is a fresh copy of it with one change, `red` asserts that the check finds the mutant and `green` that it finds nothing on
    the repository and on the copy."""

    copy = staticmethod(copy_of_repository)

    @classmethod
    def setUpClass(cls):
        cls.scratch = tempfile.TemporaryDirectory()
        cls.base = os.path.join(cls.scratch.name, "base")
        cls.copy(cls.base)

    @classmethod
    def tearDownClass(cls):
        cls.scratch.cleanup()

    def mutant(self, change):
        """A fresh copy with `change(root)` applied."""
        target = os.path.join(self.scratch.name, "mutant-%d" % len(os.listdir(self.scratch.name)))
        shutil.copytree(self.base, target)
        change(target)
        return target

    def edit(self, relative, old, new):
        """A change that replaces every `old` in the file and fails the test when `old` is not there (a mutant that changes nothing)."""

        def change(root):
            path = os.path.join(root, relative)
            text = read(root, relative)
            self.assertIn(old, text, "the mutant changes nothing: " + relative)
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(text.replace(old, new))

        return change

    def red(self, check, change, expected=None):
        found = check(self.mutant(change))
        self.assertTrue(found, "the mutant is not found by " + check.__name__)
        if expected is not None:
            self.assertTrue(any(expected in line for line in found), "%r not in %s" % (expected, found))

    def green(self, check):
        self.assertEqual(check(ROOT), [])
        self.assertEqual(check(self.base), [])


class WholeEntryTest(CopyAndMutant, unittest.TestCase):
    def in_part(self, name, old, new):
        return self.edit(os.path.join(folder(self.base, name), name), old, new)

    def test_a_the_new_parts_come_first_in_name_order(self):
        self.green(check_order)

        def move(root):
            os.rename(os.path.join(root, README_DIR, "06-tour.md"), os.path.join(root, README_DIR, "08-tour.md"))

        self.red(check_order, move, "06-tour.md")

        def to_details(root):
            # part() finds a part in docs/details too; the order still names the part that left docs/readme.
            os.rename(os.path.join(root, README_DIR, "07-four-tasks.md"), os.path.join(root, DETAILS_DIR, "07-four-tasks.md"))

        self.red(check_order, to_details, "07-four-tasks.md")

    def test_b_the_placed_texts_are_the_owner_approved_words(self):
        self.green(check_placed)
        self.red(check_placed, self.in_part("01-tldr.md", "decision list", "decision page"), "TL;DR")
        self.red(check_placed, self.in_part("04-why-i-built-this.md", "stated rules", "fixed rules"), "Why I built this")
        self.red(check_placed, self.in_part("05-bonus-table.md", "Tableau Desktop workbook", "Tableau workbook"), "Business Intelligence")
        self.red(check_placed, self.in_part("05-bonus-table.md", "from seed `1`", "from seed `2`"), "Build Your Own Dataset")
        self.red(check_placed, self.in_part("05-bonus-table.md", "So do the weather feed", "So does the weather feed"), "Embedded Python")
        self.red(check_placed, self.in_part("05-bonus-table.md", "community package registry", "package registry"), "IPM Package Deployment")
        self.red(check_placed, self.in_part("05-bonus-table.md", "no account or password is needed", "no account is needed"), "Online Demo")

    def test_c_the_bonus_table_follows_the_template(self):
        self.green(check_bonus)

        def swap(root):
            path = os.path.join(root, README_DIR, "05-bonus-table.md")
            lines = read(root, README_DIR, "05-bonus-table.md").split("\n")
            rows = [i for i, line in enumerate(lines) if line.startswith("| Docker Container Usage") or line.startswith("| Business Intelligence")]
            lines[rows[0]], lines[rows[1]] = lines[rows[1]], lines[rows[0]]
            with open(path, "w", encoding="utf-8") as handle:
                handle.write("\n".join(lines))

        self.red(check_bonus, swap, "out of the template")

        def blank(root):
            path = os.path.join(root, README_DIR, "05-bonus-table.md")
            lines = [re.sub(r"^(\| Docker Container Usage \|)[^|]*(\|)", r"\1  \2", line) for line in read(root, README_DIR, "05-bonus-table.md").split("\n")]
            with open(path, "w", encoding="utf-8") as handle:
                handle.write("\n".join(lines))

        self.red(check_bonus, blank, "blank")
        self.red(check_bonus, self.in_part("05-bonus-table.md", "| Added |", "| Added | Status |"), "header")
        self.red(check_bonus, self.in_part("05-bonus-table.md", "| Find a Bug in Supply Chain Orchestrator |", "| Find a Bug in Everything |"), "template")
        self.red(check_bonus, self.in_part("05-bonus-table.md", "| + |\n| Docker", "| yes |\n| Docker"), "Added is not")
        self.red(check_bonus, self.in_part("05-bonus-table.md", "| Docker Container Usage |", "| Online Demo |"), "repeated")
        docker = "`./install.sh` (or `docker compose up -d`) runs"
        self.red(check_bonus, self.in_part("05-bonus-table.md", docker, "[AFTER release] runs"), "placeholder")
        # A Proof may hold a Markdown link: the rows the owner adds later as README-only changes can carry one.
        issue = "https://github.com/intersystems-community/sco-bug-reports/issues/7"
        self.assertEqual(check_bonus(self.mutant(self.in_part("05-bonus-table.md", issue, "[issue 7](%s)" % issue))), [])

    def test_d_every_path_section_and_link_exists(self):
        self.green(check_claims)
        self.red(check_claims, self.in_part("06-tour.md", "#/log", "#/logs"), "#/logs")
        self.red(check_claims, self.in_part("06-tour.md", "`bi/tableau/OcuDocket.twb`", "`bi/tableau/Other.twb`"), "Other.twb")
        self.red(check_claims, self.in_part("05-bonus-table.md", "`data/second/`", "`data/third/`"), "data/third/")
        self.red(check_claims, self.in_part("05-bonus-table.md", "`OcuDocket.Rules.Bridge`", "`OcuDocket.Rules.Bridges`"), "OcuDocket.Rules.Bridges")
        self.red(check_claims, self.in_part("05-bonus-table.md", "Generator).Run`", "Generator).Start`"), "Generator).Start")
        self.red(check_claims, self.in_part("06-tour.md", 'the section "MCP server"', 'the section "MCP servers"'), "MCP servers")
        # A section that moved to docs/details is no section of the README: quoted bare, it is not found.
        self.red(check_claims, self.in_part("06-tour.md", 'the section "MCP server"', 'the section "Warehouse KPIs"'), "Warehouse KPIs")
        # The task-check links of "The four tasks" open routes, the same on the demo and on a local install.
        self.red(check_claims, self.in_part("07-four-tasks.md", "#/humidity-alerts", "#/humidity-alertz"), "humidity-alertz")
        self.red(check_claims, self.in_part("07-four-tasks.md", "(local: http://localhost:52773/ocudocket/#/supplier-kpi)", "(local: http://localhost:52773/ocudocket/#/humidity-alerts)"), "different routes")
        self.red(check_claims, self.in_part("01-tldr.md", 'under "No Undo"', 'under "No Redo"'), "No Redo")
        self.red(check_claims, self.in_part("03-five-minutes-as-sam.md", "http://localhost:52773/ocudocket/#/warehouse-dashboard", "http://localhost:52773/ocudocket/"), "different routes")
        self.red(check_claims, self.in_part("06-tour.md", "http://localhost:52773/ocudocket/#/log", "http://localhost:8080/ocudocket/#/log"), "neither")
        self.red(check_claims, self.edit(os.path.join("web", "src", "app", "log", "routes.ts"), "path: 'log'", "path: 'journal'"), "#/log")
        # A link of the repository's prefix reaches a file; a section quoted as a link names the linked doc's heading.
        self.red(check_claims, self.in_part("06-tour.md", "docs/details/16-tableau.md", "docs/details/16-tableaux.md"), "16-tableaux.md")
        self.red(check_claims, self.in_part("05-bonus-table.md", '(see "[Tableau](', '(see "[Tableaus]('), "Tableaus")
        self.red(check_claims, self.in_part("05-bonus-table.md", "docs/details/16-tableau.md", "docs/details/16-tableaux.md"), "16-tableaux.md")
        kind = os.path.join("python", "ocudocket", "kinds", "stop_buying.py")
        self.red(check_claims, self.edit(kind, 'KIND = "stop-buying"', 'KIND = "stop-buy"'), "stop-buying__all")

    def test_e_the_public_text_rules_hold(self):
        self.green(check_public)
        self.red(check_public, self.in_part("04-why-i-built-this.md", "on purpose", "only on purpose"), "only")
        self.red(check_public, self.in_part("04-why-i-built-this.md", "There is no Undo", "There is an undo"), "undo")
        self.red(check_public, self.in_part("04-why-i-built-this.md", "the real change", "every KPI"), "every KPI")
        self.red(check_public, self.in_part("04-why-i-built-this.md", "the numbers", "the colours"), "British")
        self.red(check_public, self.in_part("04-why-i-built-this.md", "the numbers", "the tickets"), "banned")
        self.red(check_public, self.in_part("38-short-today.md", "No stock record changes.", "No stock record colour changes."), "British")
        self.red(check_public, self.in_part("06-tour.md", "When a part is short today,", "When 12 parts are short today,"), "figure")
        self.red(check_public, self.in_part("06-tour.md", "When a part is short today,", "When 3 parts are short today,"), "figure: 3")
        self.red(check_public, self.in_part("03-five-minutes-as-sam.md", "one decision fewer is open", "1 decision fewer is open"), "figure: 1")
        self.red(check_public, self.in_part("10-install.md", "try a warehouse task:", "try a warehouse ticket:"), "banned")
        self.red(check_public, self.edit(os.path.join("docs", "architecture.md"), "the Superset report.", "the Superset report in colour."), "British")
        self.red(check_public, self.edit(os.path.join("docs", "release", "procedure.md"), "Feature freeze: Thursday", "Feature colour freeze: Thursday"), "British")
        self.red(check_public, self.edit(os.path.join("docs", "release", "notes.md"), "Step 1 also loads", "Step 1 also loads the ticket"), "banned")
        self.red(check_public, self.in_part("06-tour.md", "Approve makes the real change", "Approve makes all or nothing of the real change"), "all or nothing")
        self.red(check_public, self.in_part("01-tldr.md", "https://demo.ocudocket.com/.", "https://demo.ocudocket.com/ [AFTER release]."), "marker")
        self.red(check_public, self.in_part("06-tour.md", "The main number of every decision opens the rows behind it", "The main number of a decision opens its rows"), "main-number")

    def test_f_quoted_labels_are_screen_texts(self):
        self.green(check_labels)
        self.red(check_labels, self.in_part("06-tour.md", 'Press "Approve" on', 'Press "Approve it now" on'), "Approve it now")
        self.red(check_labels, self.in_part("03-five-minutes-as-sam.md", 'marked "Next step"', 'marked "Next steps"'), "Next steps")
        self.red(check_labels, self.in_part("03-five-minutes-as-sam.md", 'marked "Next step"', 'marked "Next"'), "Next")
        self.red(check_labels, self.in_part("06-tour.md", 'Press "Approve" on', 'Press "Appro" on'), "Appro")
        # A phrase another part quotes is no screen text unless a catalog, a heading or the workbook holds it.
        dashboard = '"Late shipments and the sales orders they hold up". See'
        self.red(check_labels, self.in_part("06-tour.md", dashboard, '"Late shipments by supplier". See'), "Late shipments by supplier")
        self.red(check_labels, self.in_part("06-tour.md", '(press "Enter the demo")', '(press "Other Databases (JDBC)")'), "Other Databases")
        self.red(check_labels, self.in_part("07-four-tasks.md", '"Next-expiring lot API"', '"Next expiring lot API"'), "Next expiring lot API")

    def test_g_the_lead_list_is_six_bullets_in_order(self):
        self.green(check_lead)

        def swap(root):
            path = os.path.join(root, README_DIR, "06-tour.md")
            lines = read(root, README_DIR, "06-tour.md").split("\n")
            bullets = [i for i, line in enumerate(lines) if line.startswith("- ")][:2]
            lines[bullets[0]], lines[bullets[1]] = lines[bullets[1]], lines[bullets[0]]
            with open(path, "w", encoding="utf-8") as handle:
                handle.write("\n".join(lines))

        self.red(check_lead, swap, "lacks")
        self.red(check_lead, self.in_part("06-tour.md", "- Five kinds of decisions", "Five kinds of decisions"), "bullets")
        self.red(check_lead, self.in_part("06-tour.md", "Step 4 opens the log", "Step 1 opens the log"), "step 4")
        self.red(check_lead, self.in_part("06-tour.md", "Step 3 approves", "Step 9 approves"), "step 3")

    def test_g2_the_tour_and_sam_hold_their_numbered_steps(self):
        self.green(check_steps)
        self.red(check_steps, self.in_part("06-tour.md", "4. **The decision log.**", "4. **The log.**"), "step 4")
        self.red(check_steps, self.in_part("03-five-minutes-as-sam.md", '5. Sam opens "See it in the decision log".', "5. Sam opens the log."), "step 5")
        self.red(check_steps, self.in_part("03-five-minutes-as-sam.md", 'OcuDocket says "Done." with', "OcuDocket says it is done with"), "step 4")
        moved = ', and the decision count shows "Changed": one decision fewer is open'
        self.red(check_steps, self.in_part("03-five-minutes-as-sam.md", moved, ""), "step 4")
        self.red(check_steps, self.in_part("06-tour.md", 'the decision count shows "Changed".', "the decision count changes."), "step 3")
        self.red(check_steps, self.in_part("06-tour.md", "the recommended option gives its reason", "each gives its reason"), "step 2")
        self.red(check_steps, self.in_part("03-five-minutes-as-sam.md", "each KPI of task 4", "each warehouse KPI"), "step 6")

    def test_h_the_tour_says_why_an_order_is_due_on_the_requested_date(self):
        self.green(check_due)
        self.red(check_due, self.in_part("06-tour.md", "committed dates.", "committed dates, which carry no information."), "carry no information")
        self.red(check_due, self.in_part("06-tour.md", "as the promise to the store", "as the target"), "the tour lacks")
        self.red(check_due, self.in_part("38-short-today.md", " An order counts as due on the date the store requested, because OcuDocket takes the requested dates as the promise to the store and does not use the dataset's committed dates.", ""), "38-short-today.md lacks")
        self.red(check_due, self.in_part("38-short-today.md", "An order counts", "A line counts"), "38-short-today.md lacks")
        self.red(check_due, self.in_part("38-short-today.md", "does not use the dataset's committed dates.", "does not use the dataset's committed dates, which carry no information."), "38-short-today.md says")

    def test_i_the_install_ipm_and_sam_parts_hold_what_the_bonus_definitions_ask(self):
        self.green(check_small_parts)
        self.red(check_small_parts, self.in_part("11-ipm.md", " It does not install on plain InterSystems IRIS.", ""), "plain-IRIS")
        self.red(check_small_parts, self.in_part("10-install.md", "OcuDocket runs only on InterSystems Supply Chain Orchestrator. ", ""), "SCO notice")
        self.red(check_small_parts, self.in_part("10-install.md", "### Try a warehouse task", "### Try a task"), "does not follow")
        self.red(check_small_parts, self.in_part("10-install.md", "this README's figure for each KPI of task 4", "each warehouse KPI's figure in this README"), "KPIs of task 4")
        self.red(check_small_parts, self.in_part("03-five-minutes-as-sam.md", "#/warehouse-dashboard", "#/warehouse"), "warehouse dashboard")

    def test_j_the_feed_health_and_tableau_parts_hold_what_the_bonus_definitions_ask(self):
        self.green(check_feed_and_tableau)
        self.red(check_feed_and_tableau, self.in_part("59-feed-health.md", "so that Sam can tell whether", "so that a person can tell whether"), "Sam")
        self.red(check_feed_and_tableau, self.in_part("16-tableau.md", "which supplier to call", "which supplier to ring"), "which supplier to call")

    def test_k_the_architecture_names_the_superset_report_among_what_the_proxy_passes(self):
        self.green(check_architecture)
        self.red(check_architecture, self.edit(os.path.join("docs", "architecture.md"), "the Superset report", "the dashboards"))

    def test_l_the_shipping_rule_part_claims_no_more_than_a_test_pins(self):
        self.green(check_shipping_rule)
        self.red(check_shipping_rule, self.in_part("55-shipping-rule.md", "and the shippable stock follows it", "for every figure that rests on it"), "every figure")
        self.red(check_shipping_rule, self.in_part("55-shipping-rule.md", "supplied/2026-12-11/step-1-engine/stock.shippable.21.units", "supplied/2026-12-11/step-2a-engine/supply.expires-unused.21.units"), "another moving figure")
        self.red(check_shipping_rule, self.edit(os.path.join("expected", "supplied", "2026-12-11", "step-2a-engine.json"), '"supply.saves.0.value": "9', '"supply.saves.0.value": "8'), "add up")

    def test_n_the_assembled_readme_carries_the_rulings_where_a_reader_meets_them(self):
        self.green(check_assembled_wording)
        # The old limit sentence, added back to the tour, makes the count 2.
        old_limit = " This has one limit: %s." % LIMIT
        self.red(check_assembled_wording, self.in_part("06-tour.md", "Step 3 approves a decision.", "Step 3 approves a decision." + old_limit), "can leave one row changed")
        self.red(check_assembled_wording, self.in_part("36-no-undo.md", "one row changed", "one order or line changed"), "can leave one row changed")
        self.red(check_assembled_wording, self.in_part("39-move-suppliers.md", "one order or line changed", "one row changed"), "can leave one order or line changed")
        self.red(check_assembled_wording, self.in_part("38-short-today.md", "keeps the time it was first chased", "keeps the time of the approval"), "first chased")
        self.red(check_assembled_wording, self.in_part("06-tour.md", "committed dates.", "committed dates, which carry no information."), "carry no information")

    def test_m_the_assembled_readme_opens_with_one_title_the_tldr_and_five_minutes_as_sam(self):
        self.green(check_assembled)
        self.red(check_assembled, self.in_part("05-bonus-table.md", "## Bonus Table", "# Bonus Table"), "top-level")
        self.red(check_assembled, self.in_part("01-tldr.md", "## TL;DR", "## Summary"), "first two sections")

        def move(root):
            os.rename(os.path.join(root, README_DIR, "01-tldr.md"), os.path.join(root, README_DIR, "06-tldr.md"))

        self.red(check_assembled, move, "does not open")
        self.red(check_assembled, self.in_part("59-feed-health.md", "## Data feed health", "## Feed health"), "Data feed health")
        self.red(check_assembled, self.in_part("03-five-minutes-as-sam.md", "## Five minutes as Sam", "## Five minutes with Sam"), "Five minutes as Sam")

    def test_the_limit_sentence_is_in_the_no_undo_part(self):
        self.green(check_limit)
        self.red(check_limit, self.in_part("36-no-undo.md", "Approve has one limit", "Approve has a limit"), "limit sentence")
        self.red(check_limit, self.in_part("36-no-undo.md", "commits late", "finishes late"), "limit sentence")
        self.red(check_limit, self.in_part("36-no-undo.md", "one row changed", "one order or line changed"), "36-no-undo.md")
        self.red(check_limit, self.in_part("06-tour.md", "(one limit is stated under", "(a limit is stated under"), "06-tour.md")
        self.red(check_limit, self.in_part("06-tour.md", "Step 3 approves a decision.", "Step 3 approves a decision. This has one limit: %s." % LIMIT), "06-tour.md")
        self.red(check_limit, self.in_part("39-move-suppliers.md", "one order or line changed", "one row changed"), "39-move-suppliers.md")


if __name__ == "__main__":
    unittest.main()
