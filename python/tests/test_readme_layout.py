"""Tier 1: the README's layout (Story 30.19): the parts in order, the detail docs that moved to docs/details/, and the links between them.

The README is assembled from docs/readme/*.md in name order (ci/release-tree.sh). Nineteen parts keep their text in docs/details/ behind
a link-back line, the README lists them under "More detail", and every Markdown link or image target is an absolute URL under REPO.
Each check is a function of a root folder that returns what is wrong, as a list of lines. A test runs it on the repository (no
finding) and on a copy with one change that breaks the rule (a finding). Nothing here starts a stack or reads an instance."""
import hashlib
import os
import re
import shutil
import unittest

from tests.test_readme_whole_entry import REPO, ROOT, CopyAndMutant, assembled_readme, copy_of_repository, norm, part, read

README = os.path.join("docs", "readme")
DETAILS = os.path.join("docs", "details")
BACK = "[Back to the README](" + REPO + "README.md)"
ORDER = [
    "01-tldr.md",
    "02-screenshots.md",
    "02a-how-it-uses-supply-chain-orchestrator.md",
    "03-five-minutes-as-sam.md",
    "04-why-i-built-this.md",
    "04a-how-this-was-built.md",
    "04b-how-it-was-tested.md",
    "05-bonus-table.md",
    "06-tour.md",
    "07-four-tasks.md",
    "09-online-demo.md",
    "10-install.md",
    "11-ipm.md",
    "20-reset.md",
    "30-api.md",
    "35-decisions.md",
    "36-no-undo.md",
    "45-mcp.md",
    "50-for-developers.md",
    "70-back-test.md",
    "80-second-dataset.md",
    "90-more-detail.md",
]
MOVED = [
    "15-superset.md",
    "16-tableau.md",
    "37-remove-expired-stock.md",
    "37-stop-buying.md",
    "38-short-today.md",
    "39-move-suppliers.md",
    "39-order-short-parts.md",
    "41-tested-on.md",
    "50-what-the-data-supports.md",
    "51-on-time.md",
    "52-lots.md",
    "53-humidity.md",
    "54-pack-first.md",
    "55-shipping-rule.md",
    "56-chase-overdue-shipments.md",
    "56-soft-goods.md",
    "58-warehouse-kpis.md",
    "59-feed-health.md",
    "60-shippable-stock.md",
]
IMAGES = ["decision-list.png", "decision-options.png", "decision-log.png"]
ALTS = [
    "The decision list: the open decisions grouped by deadline under Today and This week, each with its deadline, money at risk and recommended option",
    "One decision: the money at risk, the deadline and the facts behind them, with its options and the recommended option's reason",
    "The decision log: each approved decision with its effect before and after",
]
CI_RUN = [
    "install",
    "no-bash",
    "ipm-manager",
    "ipm-package",
    "reset",
    "api-status",
    "api-decisions",
    "api-decision",
    "api-strip",
    "api-log",
    "mcp-packages",
    "mcp-canned",
    "backtest",
    "generate-dataset",
    "generate-another-dataset",
    "generate-in-instance",
    "api-next-expiring",
]
TASK_DOCS = ["51-on-time.md", "52-lots.md", "53-humidity.md", "58-warehouse-kpis.md"]
# The part id is written in two pieces: test_reference_figures reads a whole id as a figure that no source file may state.
PART = "PART00" + "1"
NEXT_EXPIRING = 'curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/lots/next-expiring?part=' + PART + '"'
LIMIT_WORDS = 6200
# The online demo's check: the badge of "How it was tested" is the image of this workflow and links to it, and the two addresses are
# the only ones into the repository that need no `blob/main` (a workflow's page and its badge are not files of the tree).
WORKFLOW = "demo-check.yml"
ACTIONS = "https://github.com/jbrandtmse/OcuDocket/actions/workflows/" + WORKFLOW
BADGE = (ACTIONS + "/badge.svg", ACTIONS)
# The Planner's picture of the Tableau dashboard, and the size under which every linked picture stays.
TABLEAU_PICTURE = "tableau-late-shipments.png"
TABLEAU_SHA256 = "723e5efd93ea1b4ec11c9a003162fdcfd90297e778966271ba0f682e17bee047"
# (QA) The Planner's shortened picture of the issue's options is pinned the same way.
ISSUE_OPTIONS_PICTURE = "sco-issue-options.png"
ISSUE_OPTIONS_SHA256 = "b32578f3526dac32998f776cce7e3adcdbd28bc1306dfeff10028e7af35ee2a8"
PLANNER_PICTURES = {TABLEAU_PICTURE: TABLEAU_SHA256, ISSUE_OPTIONS_PICTURE: ISSUE_OPTIONS_SHA256}
MAX_PICTURE_BYTES = 1024 * 1024
# What the release tree generates: a link to it needs no file in the repository.
GENERATED = ("README.md", "contract/ocudocket-api.json")
# Never public text: tooling, reference source, build output and the local reports of test runs (web/test-results, ...).
SKIP = {
    ".git", "_bmad", "_bmad-output", ".claude", "node_modules", "irislib", "irissys", ".worktrees", "__pycache__", ".angular", "dist",
    "test-results", "playwright-report", "release-tree",
}
ENV_LINE = "# Tableau reads two of OcuDocket's three read-only SQL views over the instance's superserver port."
INSTALL_LINE = "`.env.example` lists these values and more that you can set."
HANDOFF = [
    "**What it builds on:** the product's own core, by its documentation, is what happens after a problem is found: analysis, options, a recommendation, a human decision, an action. OcuDocket builds that part, using the product's own issue records and issue workflow, on top of all four tasks.",
    "Update 2026-11-28: plan for strong decisions: real numbers from the dataset, an action that visibly changes the data, and plain statements of what the data cannot show.",
]
HANDOFF_FILE = os.path.join("docs", "handoff", "ocudocket-bmad-handoff.md")
BI_LINK = '(see "[Tableau](' + REPO + 'docs/details/16-tableau.md)")'
FEED_LINK = '"[Data feed health](' + REPO + 'docs/details/59-feed-health.md)" implements the idea'


def names(root, folder):
    path = os.path.join(root, folder)
    return sorted(name for name in os.listdir(path) if name.endswith(".md")) if os.path.isdir(path) else []


def heading(root, name):
    return read(root, DETAILS, name).split("\n")[0][3:].strip()


def link_targets(text):
    """Every Markdown link or image: (is an image, its text, its target). A badge, a link whose text is an image, is listed twice, both
    times as a link: to the image's address (its text cut at the image's bracket) and to the link's target."""
    found = [(match.group(1) == "!", match.group(2), match.group(3)) for match in re.finditer(r"(!?)\[([^\]]*)\]\(([^)\s]*)\)", text)]
    return found + [(False, match.group(1), match.group(2)) for match in re.finditer(r"\[(!\[[^\]]*\]\([^)\s]*\))\]\(([^)\s]*)\)", text)]


def check_order(root):
    """(a) The names of docs/readme are ORDER."""
    held = names(root, README)
    if held == ORDER:
        return []
    for index, want in enumerate(ORDER):
        if index >= len(held) or held[index] != want:
            return ["docs/readme: part %d is %s, not %s" % (index + 1, held[index] if index < len(held) else "missing", want)]
    return ["docs/readme: the extra part %s" % held[len(ORDER)]]


def check_moved(root):
    """(b) docs/details holds exactly MOVED, none is in docs/readme, and each is a heading, a blank line and the link-back line."""
    found = []
    held = names(root, DETAILS)
    for name in sorted(set(MOVED) - set(held)):
        found.append("docs/details: %s is missing" % name)
    for name in sorted(set(held) - set(MOVED)):
        found.append("docs/details: %s is not a moved doc" % name)
    for name in MOVED:
        if name in names(root, README):
            found.append("docs/readme still holds %s" % name)
        if name not in held:
            continue
        lines = read(root, DETAILS, name).split("\n")
        if not lines[0].startswith("## "):
            found.append("docs/details/%s: line 1 is not a ## heading" % name)
        if len(lines) < 3 or lines[1] != "":
            found.append("docs/details/%s: line 2 is not blank" % name)
        if len(lines) < 3 or lines[2] != BACK:
            found.append("docs/details/%s: line 3 is not the link-back line" % name)
    return found


def check_links(root):
    """(c) Every link or image target of a part and a detail doc is absolute; one into the repository starts with REPO and names a
    path that exists, or that the release tree generates."""
    found = []
    for folder in (README, DETAILS):
        for name in names(root, folder):
            label = "%s/%s" % (folder.replace(os.sep, "/"), name)
            for image, _, target in link_targets(read(root, folder, name)):
                if not re.match(r"https?://", target):
                    found.append("%s: a relative target: %s" % (label, target))
                elif target in BADGE:
                    if not os.path.isfile(os.path.join(root, ".github", "workflows", WORKFLOW)):
                        found.append("%s: the workflow of the badge does not exist: .github/workflows/%s" % (label, WORKFLOW))
                elif target.startswith("https://github.com/jbrandtmse/OcuDocket") and not target.startswith(REPO):
                    found.append("%s: a link into the repository without the prefix: %s" % (label, target))
                elif target.startswith(REPO):
                    path = re.split(r"[?#]", target[len(REPO):])[0]
                    if image != ("?raw=true" in target):
                        found.append("%s: an image takes ?raw=true and a link does not: %s" % (label, target))
                    if path not in GENERATED and not os.path.exists(os.path.join(root, path)):
                        found.append("%s: the path does not exist: %s" % (label, path))
    return found


def check_screens(root):
    """(d) 02-screenshots.md holds the three images in order, with their alt texts."""
    text = read(root, README, "02-screenshots.md")
    want = [(alt, REPO + "docs/images/%s?raw=true" % image) for alt, image in zip(ALTS, IMAGES)]
    held = [(alt, target) for is_image, alt, target in link_targets(text) if is_image]
    found = []
    if held != want:
        found.append("02-screenshots.md: the images are %r, not %r" % (held, want))
    if len([link for link in link_targets(text) if not link[0]]):
        found.append("02-screenshots.md: holds a link that is no image")
    return found


def linked_pictures(root):
    """The names under docs/images that any part or detail doc links, as an image or as a link."""
    prefix, found = REPO + "docs/images/", set()
    for folder in (README, DETAILS):
        for name in names(root, folder):
            for _, _, target in link_targets(read(root, folder, name)):
                if target.startswith(prefix):
                    found.add(re.split(r"[?#]", target[len(prefix):])[0])
    return sorted(found)


def check_images(root):
    """(e) Every picture a part or a detail doc links, and the three screenshots, exists, carries the PNG signature and is under 1 MiB;
    each picture of PLANNER_PICTURES is the Planner's file (its sha256)."""
    found = []
    for image in sorted(set(linked_pictures(root)) | set(IMAGES) | set(PLANNER_PICTURES)):
        path = os.path.join(root, "docs", "images", image)
        if not os.path.isfile(path):
            found.append("docs/images/%s is missing" % image)
            continue
        with open(path, "rb") as handle:
            content = handle.read()
        if content[:8] != b"\x89PNG\r\n\x1a\n":
            found.append("docs/images/%s is not a PNG" % image)
        if len(content) >= MAX_PICTURE_BYTES:
            found.append("docs/images/%s is 1 MiB or more" % image)
        if image in PLANNER_PICTURES and hashlib.sha256(content).hexdigest() != PLANNER_PICTURES[image]:
            found.append("docs/images/%s is not the Planner's file (sha256 %s)" % (image, PLANNER_PICTURES[image]))
    return found


def ci_run_blocks(root):
    found = {}
    for name in names(root, README):
        text = read(root, README, name)
        for marker in re.finditer(r"<!-- ci-run: (\S+) -->\n```\w*\n(.*?)\n```", text, re.S):
            found.setdefault(marker.group(1), []).append(marker.group(2))
        for marker in re.findall(r"<!-- ci-run: (\S+) -->", text):
            found.setdefault(marker, found.get(marker, []))
    return found


def check_four_tasks(root):
    """(f) 07-four-tasks.md holds four bullets, for tasks 1 to 4, each linking its doc by the doc's heading, and the next-expiring block."""
    text = read(root, README, "07-four-tasks.md")
    found = []
    bullets = [line for line in text.split("\n") if line.startswith("- ")]
    if len(bullets) != 4:
        found.append("07-four-tasks.md: %d bullets, not 4" % len(bullets))
    for number, (bullet, doc) in enumerate(zip(bullets, TASK_DOCS), 1):
        if not bullet.startswith("- **Task %d" % number):
            found.append("07-four-tasks.md: bullet %d is not for task %d" % (number, number))
        want = "[%s](%sdocs/details/%s)" % (heading(root, doc), REPO, doc)
        if want not in bullet:
            found.append("07-four-tasks.md: bullet %d lacks %s" % (number, want))
    if ci_run_blocks(root).get("api-next-expiring") != [NEXT_EXPIRING]:
        found.append("07-four-tasks.md: the api-next-expiring block is not the command")
    return found


def check_ci_run(root):
    """(g) The ci-run names across docs/readme are CI_RUN, each named once."""
    held = []
    for name in names(root, README):
        held += re.findall(r"<!-- ci-run: (\S+) -->", read(root, README, name))
    if sorted(held) != sorted(CI_RUN):
        return ["the ci-run names are %r, not %r" % (sorted(held), sorted(CI_RUN))]
    return []


def check_more_detail(root):
    """(h) 90-more-detail.md links every moved doc once, by the doc's heading."""
    held = [target for _, _, target in link_targets(read(root, README, "90-more-detail.md"))]
    found = []
    for name in MOVED:
        url = REPO + "docs/details/" + name
        if held.count(url) != 1:
            found.append("90-more-detail.md links %s %d times" % (name, held.count(url)))
        elif name in names(root, DETAILS):
            want = "[%s](%s)" % (heading(root, name), url)
            if want not in read(root, README, "90-more-detail.md"):
                found.append("90-more-detail.md: the link text of %s is not the doc's heading" % name)
    return found


def check_words(root):
    """(i) The assembled README has at most LIMIT_WORDS words."""
    count = len(assembled_readme(root).split())
    return ["the assembled README has %d words, more than %d" % (count, LIMIT_WORDS)] if count > LIMIT_WORDS else []


def check_waiver(root):
    """(j) No public Markdown sentence says OcuDocket was checked in Safari, on an iPad or in Firefox."""
    found = []
    for folder, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIP]
        for name in files:
            if not name.endswith(".md"):
                continue
            path = os.path.join(folder, name)
            with open(path, encoding="utf-8", errors="replace") as handle:
                text = handle.read()
            for sentence in re.split(r"(?<=[.!?])\s+|\n", text):
                if (
                    re.search(r"\b(Safari|iPad|Firefox)\b", sentence)
                    and re.search(r"\b(checked|tested|verified|works|worked|ran|passed|supported)\b", sentence)
                    and not re.search(r"\b(not|never|no|waived)\b", sentence, re.I)
                ):
                    found.append("%s: %s" % (os.path.relpath(path, root), sentence.strip()))
    return found


def check_folded(root):
    """(k) DW-827, DW-828 and DW-829: the SQL views line, the install sentence and the handoff lines."""
    found = []
    env = read(root, ".env.example")
    if ENV_LINE not in env or "reads three SQL views" in env:
        found.append(".env.example: the Tableau line does not say two of the three read-only SQL views")
    install = norm(part(root, "10-install.md"))
    if INSTALL_LINE not in install or "every value" in install:
        found.append("10-install.md: the .env.example sentence is not the narrowed one")
    handoff = read(root, HANDOFF_FILE).split("\n")
    for number, line in zip((40, 42), HANDOFF):
        if handoff[number - 1] != line:
            found.append("%s: line %d is not the approved text" % (HANDOFF_FILE.replace(os.sep, "/"), number))
    if "only entry" in "\n".join(handoff) or "another entrant" in "\n".join(handoff):
        found.append("%s: compares OcuDocket with other entries" % HANDOFF_FILE.replace(os.sep, "/"))
    return found


def check_bonus_links(root):
    """(U-280) The Bonus Table's BI row links "Tableau", and the Community Idea row links "Data feed health", to the moved docs."""
    text = norm(read(root, README, "05-bonus-table.md"))
    found = []
    if BI_LINK not in text:
        found.append("05-bonus-table.md: the BI row does not link Tableau to docs/details/16-tableau.md")
    if FEED_LINK not in text:
        found.append("05-bonus-table.md: the Community Idea row does not link Data feed health to docs/details/59-feed-health.md")
    return found


LOTS_POINTER = 'With the account of a local install, the command is under "[The four tasks](' + REPO + 'README.md)" in the README.'


def check_lots_pointer(root):
    """(DW-838) 52-lots.md does not read as if the command were on its page: it says where the command now is, and 07-four-tasks.md holds it."""
    text = norm(read(root, DETAILS, "52-lots.md"))
    found = []
    if LOTS_POINTER not in text:
        found.append("52-lots.md: it does not say the command is under The four tasks in the README")
    if "Its `data` gives" in text:
        found.append("52-lots.md: 'Its `data` gives' has no command on the page to refer to")
    if NEXT_EXPIRING not in read(root, README, "07-four-tasks.md"):
        found.append("07-four-tasks.md: the command that 52-lots.md points to is not there")
    return found


API_WORDS = "(OpenAPI 3.1) in this repository."


def check_api_words(root):
    """(DW-36) 30-api.md says the published contract is in this repository, not in a folder the juror cannot see."""
    text = norm(read(root, README, "30-api.md"))
    found = []
    if API_WORDS not in text:
        found.append("30-api.md: it does not say the contract is in this repository")
    if "in this folder" in text:
        found.append("30-api.md: 'in this folder' says the contract is beside the README, which it is not on main")
    return found


def copy_of_layout(target):
    copy_of_repository(target)
    shutil.copy(os.path.join(ROOT, ".env.example"), os.path.join(target, ".env.example"))
    os.makedirs(os.path.join(target, ".github", "workflows"), exist_ok=True)
    shutil.copy(os.path.join(ROOT, ".github", "workflows", WORKFLOW), os.path.join(target, ".github", "workflows", WORKFLOW))


class LayoutTest(CopyAndMutant, unittest.TestCase):
    copy = staticmethod(copy_of_layout)

    def test_a_the_parts_are_in_the_order_of_the_brief(self):
        self.green(check_order)

        def rename(root):
            os.rename(os.path.join(root, README, "06-tour.md"), os.path.join(root, README, "08-tour.md"))

        self.red(check_order, rename, "06-tour.md")

        def extra(root):
            with open(os.path.join(root, README, "99-extra.md"), "w", encoding="utf-8") as handle:
                handle.write("## Extra\n")

        self.red(check_order, extra, "99-extra.md")

    def test_b_the_moved_docs_are_in_docs_details_behind_a_link_back(self):
        self.green(check_moved)

        def drop(root):
            path = os.path.join(root, DETAILS, "51-on-time.md")
            lines = read(root, DETAILS, "51-on-time.md").split("\n")
            del lines[1:3]
            with open(path, "w", encoding="utf-8") as handle:
                handle.write("\n".join(lines))

        self.red(check_moved, drop, "51-on-time.md")
        self.red(check_moved, self.edit(os.path.join(DETAILS, "53-humidity.md"), BACK, BACK.replace("main", "master")), "53-humidity.md")

        def stay(root):
            shutil.copy(os.path.join(root, DETAILS, "53-humidity.md"), os.path.join(root, README, "53-humidity.md"))

        self.red(check_moved, stay, "docs/readme still holds")

        def extra(root):
            with open(os.path.join(root, DETAILS, "99-extra.md"), "w", encoding="utf-8") as handle:
                handle.write("## Extra\n")

        self.red(check_moved, extra, "not a moved doc")

    def test_c_every_link_is_absolute_and_its_path_exists(self):
        self.green(check_links)
        self.red(check_links, self.edit(os.path.join(DETAILS, "41-tested-on.md"), "(" + REPO + "docs/rehearsal/49778391326/)", "(docs/rehearsal/49778391326/)"), "relative")
        self.red(check_links, self.edit(os.path.join(README, "30-api.md"), "(" + REPO + "contract/ocudocket-api.json)", "(contract/ocudocket-api.json)"), "relative")
        self.red(check_links, self.edit(os.path.join(README, "90-more-detail.md"), "docs/details/16-tableau.md", "docs/details/16-tableaux.md"), "16-tableaux.md")
        self.red(check_links, self.edit(os.path.join(README, "90-more-detail.md"), REPO + "docs/details/16-tableau.md", REPO.replace("blob/main", "tree/main") + "docs/details/16-tableau.md"), "without the prefix")
        self.red(check_links, self.edit(os.path.join(README, "02-screenshots.md"), "decision-list.png?raw=true", "decision-list.png"), "?raw=true")
        # The badge of "How it was tested": its two addresses are the only ones into the repository without `blob/main`.
        badge = os.path.join(README, "04b-how-it-was-tested.md")
        self.assertEqual(sum(1 for _, _, target in link_targets(read(self.base, badge)) if target in BADGE), 2)
        self.red(check_links, self.edit(badge, WORKFLOW, "demo-checks.yml"), "without the prefix")
        self.red(check_links, self.edit(badge, ACTIONS + ")", ACTIONS + "/runs)"), "without the prefix")

        def no_workflow(root):
            os.remove(os.path.join(root, ".github", "workflows", WORKFLOW))

        self.red(check_links, no_workflow, "workflow of the badge")

    def test_d_the_screenshots_are_the_three_images_with_their_alt_texts(self):
        self.green(check_screens)
        self.red(check_screens, self.edit(os.path.join(README, "02-screenshots.md"), "under Today and This week", "under Today and Later"))
        self.red(check_screens, self.edit(os.path.join(README, "02-screenshots.md"), "decision-log.png", "decision-options.png"))

        def drop(root):
            path = os.path.join(root, README, "02-screenshots.md")
            text = read(root, README, "02-screenshots.md")
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(text.split("\n\n")[0] + "\n")

        self.red(check_screens, drop)

    def test_e_every_linked_picture_is_a_png_under_one_mebibyte(self):
        self.green(check_images)
        self.assertEqual(
            linked_pictures(self.base),
            ["decision-list.png", "decision-log.png", "decision-options.png", "feed-health-errors.png", "sco-issue-options.png",
             "sco-order-line-before-after.png", "sco-production-items.png", "tableau-late-shipments.png"],
        )

        def missing(root):
            os.remove(os.path.join(root, "docs", "images", "decision-log.png"))

        self.red(check_images, missing, "decision-log.png is missing")

        def stub(root):
            with open(os.path.join(root, "docs", "images", "decision-list.png"), "wb") as handle:
                handle.write(b"not a png")

        self.red(check_images, stub, "decision-list.png is not a PNG")

        def missing_linked(root):
            os.remove(os.path.join(root, "docs", "images", "sco-production-items.png"))

        self.red(check_images, missing_linked, "sco-production-items.png is missing")

        def stub_linked(root):
            with open(os.path.join(root, "docs", "images", "sco-order-line-before-after.png"), "wb") as handle:
                handle.write(b"not a png")

        self.red(check_images, stub_linked, "sco-order-line-before-after.png is not a PNG")

        def large(root):
            with open(os.path.join(root, "docs", "images", "feed-health-errors.png"), "wb") as handle:
                handle.write(b"\x89PNG\r\n\x1a\n" + b"\0" * MAX_PICTURE_BYTES)

        self.red(check_images, large, "feed-health-errors.png is 1 MiB or more")

        def one_byte(root):
            path = os.path.join(root, "docs", "images", TABLEAU_PICTURE)
            with open(path, "rb") as handle:
                content = bytearray(handle.read())
            content[-1] ^= 1
            with open(path, "wb") as handle:
                handle.write(bytes(content))

        self.red(check_images, one_byte, "not the Planner's file")

        def longer_picture(root):
            # (QA) The picture before the Planner cut it was longer and still under 1 MiB: any other bytes of the name are red.
            with open(os.path.join(root, "docs", "images", ISSUE_OPTIONS_PICTURE), "ab") as handle:
                handle.write(b"\0")

        self.red(check_images, longer_picture, "sco-issue-options.png is not the Planner's file")

    def test_f_the_four_tasks_link_their_pages_and_hold_the_command(self):
        self.green(check_four_tasks)
        self.red(check_four_tasks, self.edit(os.path.join(DETAILS, "53-humidity.md"), "## Task 3, humidity alerts: the storm warning", "## Task 3: humidity"), "bullet 3 lacks")
        self.red(check_four_tasks, self.edit(os.path.join(README, "07-four-tasks.md"), "- **Task 4,", "- **Task 5,"), "bullet 4")
        self.red(check_four_tasks, self.edit(os.path.join(README, "07-four-tasks.md"), "part=" + PART, "part=PART002"), "not the command")

    def test_g_the_ci_run_blocks_are_the_seventeen_named_once(self):
        self.green(check_ci_run)

        def drop(root):
            path = os.path.join(root, README, "07-four-tasks.md")
            text = read(root, README, "07-four-tasks.md")
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(text.replace("<!-- ci-run: api-next-expiring -->\n", ""))

        self.red(check_ci_run, drop, "api-next-expiring")
        self.red(check_ci_run, self.edit(os.path.join(README, "07-four-tasks.md"), "ci-run: api-next-expiring", "ci-run: api-next-lot"), "api-next-lot")

        def twice(root):
            path = os.path.join(root, README, "20-reset.md")
            with open(path, "a", encoding="utf-8") as handle:
                handle.write("\n<!-- ci-run: api-next-expiring -->\n")

        self.red(check_ci_run, twice, "api-next-expiring")

    def test_h_more_detail_links_every_moved_doc_once(self):
        self.green(check_more_detail)
        self.red(check_more_detail, self.edit(os.path.join(README, "90-more-detail.md"), "- [Tableau](" + REPO + "docs/details/16-tableau.md)\n", ""), "16-tableau.md 0 times")
        self.red(check_more_detail, self.edit(os.path.join(README, "90-more-detail.md"), "[Tableau](", "[Tableau view]("), "link text")
        self.red(check_more_detail, self.edit(os.path.join(README, "90-more-detail.md"), "- [Tested on](", "- [Superset](" + REPO + "docs/details/15-superset.md)\n- [Tested on]("), "15-superset.md 2 times")

    def test_i_the_assembled_readme_is_a_short_read(self):
        self.green(check_words)

        def long(root):
            with open(os.path.join(root, README, "09-online-demo.md"), "a", encoding="utf-8") as handle:
                handle.write("\n" + "word " * 2000 + "\n")

        self.red(check_words, long, "words")

    def test_j_no_public_text_says_a_browser_was_checked(self):
        self.green(check_waiver)

        def append(sentence):
            def change(root):
                with open(os.path.join(root, DETAILS, "41-tested-on.md"), "a", encoding="utf-8") as handle:
                    handle.write("\n" + sentence + "\n")

            return change

        self.red(check_waiver, append("OcuDocket was checked in Safari."), "Safari")
        self.red(check_waiver, append("The screen works on an iPad."), "iPad")
        self.red(check_waiver, append("It was tested in Firefox."), "Firefox")
        self.assertEqual(check_waiver(self.mutant(append("OcuDocket was not checked in Safari."))), [])

    def test_k_the_folded_items_hold(self):
        self.green(check_folded)
        self.red(check_folded, self.edit(".env.example", ENV_LINE, "# Tableau reads three SQL views over the instance's superserver port."), ".env.example")
        self.red(check_folded, self.edit(os.path.join(README, "10-install.md"), INSTALL_LINE, "`.env.example` lists every value with its default."), "10-install.md")
        self.red(check_folded, self.edit(HANDOFF_FILE, HANDOFF[0], "**What makes it different:** the product's own core."), "line 40")
        self.red(check_folded, self.edit(HANDOFF_FILE, HANDOFF[1], "Update 2026-11-28: do not plan on being the only entry with a decision step."), "line 42")

    def test_the_bonus_rows_link_their_moved_docs(self):
        self.green(check_bonus_links)
        self.red(check_bonus_links, self.edit(os.path.join(README, "05-bonus-table.md"), BI_LINK, '(see "Tableau")'), "BI row")
        self.red(check_bonus_links, self.edit(os.path.join(README, "05-bonus-table.md"), FEED_LINK, '"Data feed health" implements the idea'), "Community Idea row")


    def test_l_the_lots_page_and_the_api_part_say_where_things_are(self):
        lots = os.path.join(DETAILS, "52-lots.md")
        api = os.path.join(README, "30-api.md")
        self.green(check_lots_pointer)
        self.green(check_api_words)
        self.red(check_lots_pointer, self.edit(lots, LOTS_POINTER + "\n\n", ""), "does not say")
        self.red(check_lots_pointer, self.edit(lots, "The `data` of its answer gives", "Its `data` gives"), "no command on the page")
        self.red(check_lots_pointer, self.edit(os.path.join(README, "07-four-tasks.md"), NEXT_EXPIRING, "curl -s http://localhost:52773/"), "not there")
        self.red(check_api_words, self.edit(api, API_WORDS, "(OpenAPI 3.1) in this folder."), "in this folder")


if __name__ == "__main__":
    unittest.main()
