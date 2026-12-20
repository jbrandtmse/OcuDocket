"""Tier 1: the release documents, docs/release/procedure.md and docs/release/notes.md, and the listing check, ci/listing-check.py.

The procedure is pinned by its headings in order, by the three lines every owner step carries (What to do, What was checked, Wait),
by the owner-fixed freeze sentences word for word, by the steps list it gives to ci/release-tree.sh (the list of the install-readme
job of .github/workflows/ci.yml and of rehearsal.yml), and by the commands and settings it names. The notes are pinned by a heading for
each released build step, the second dataset and the MCP server, and by the sentence that moves an install from an earlier version.
Both are held to the public-text rules: US spelling, the banned words, no "only", no "the first", no ledger id or story number, no
machine path, no review marker. The listing check passes on a file built at run time around the real TL;DR and fails, with its own line,
on each one-item change. Each check is a function of a text that returns what is wrong, and a test runs it on the repository's text (no
finding) and on a copy of the text with one change that breaks the rule (a finding). Nothing here starts a stack or reads an instance."""
import hashlib
import importlib.util
import os
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROCEDURE = os.path.join("docs", "release", "procedure.md")
NOTES = os.path.join("docs", "release", "notes.md")
MODULE = "module.xml"
LISTING_CHECK = os.path.join(ROOT, "ci", "listing-check.py")

HEADINGS = [
    "1. Feature freeze",
    "2. Switch on the steps complete at the freeze",
    "3. Assemble the release tree and run every install tier on it",
    "4. The rehearsals",
    "5. The demo: a new volume, its tests, then the gate off (owner)",
    "6. The hour of the demo's daily install",
    "7. Push the release to main and tag it (owner)",
    "8. Publish the IPM package through the Open Exchange listing (owner)",
    "9. Release notes (owner)",
    "10. Submit the listing (owner)",
    "11. The contest application (owner)",
    "12. The last check, then the hand-over",
    "13. Back up the repository and delete the branches other than main (owner)",
    "14. Make the repository public (owner)",
    "15. Run the workflow on main, if you choose (owner)",
    "After the push",
    "Demo deploys after the release",
    "The public release and the code freeze",
]
OWNER_LINES = ("What to do:", "What was checked:", "Wait:")
FEATURE_FREEZE = "Feature freeze: Thursday, December 17, 2026, 8 PM Pacific. A build step not complete with its tests then is cut."
CODE_FREEZE = "Code freeze: Sunday, December 20, 2026, 11:59 PM Eastern (8:59 PM Pacific). Nothing is released after it."
FREEZE_LIFTED = "The owner lifted this freeze on December 17, 2026. The code freeze, at the end of this document, is unchanged."
SURVIVES = "Planned work survives a cut in this order: health view, second dataset, step 3, soft goods, back-test, MCP server."
REDEPLOY = "bash demo/deploy.sh --config <file> --ref v1.0.0 up"
# What the redeploy section says of the package digest, and the line of demo/deploy.sh's header it rests on.
REDEPLOY_DIGEST = ("When its package is the one that step 5 put on the host, the command is `up`", "The package digest reads every file under `python/`, its tests included", "`up` stops with one line that names `update`")
DEPLOY_DIGEST = "expected/, release/, python/ and web/ without web/dist"
STEP_ONE = "Step 1 is switched on here, before the README's task commands are said to answer"
RELEASE_DAY = "a weekday if everything is complete and green, otherwise Saturday, December 19, with Sunday, December 20, in reserve"
NAMED = (
    "bash demo/tests/all.sh",
    "demo/tests/expected-totals.txt",
    "DEMO_INSTALL_HOUR=6",
    "DEMO_GATE=off",
    "ci/release-commit.sh",
    "bash ci/release-commit.sh <folder> --orphan",
    "git ls-remote --heads origin",
    REDEPLOY,
    "git ls-remote --heads --tags origin",
    "ci/public-check.sh",
    "ci/listing-check.py",
    "ci/release-tree.sh",
    "ci/steps.py check",
    "ci/release-check.sh",
    "install-readme (ubuntu-24.04)",
    "install-readme (ubuntu-24.04-arm)",
    "Contest Planner's pre-flip list",
    "v1.0.0",
)
NOTE_HEADINGS = [
    "Step 0",
    "Step 1",
    "Step 2a",
    "Health view",
    "Step 3",
    "Soft goods",
    "Back-test",
    "The second dataset",
    "The MCP server",
]
# The published section "What changed in 1.0.1": the sha256 of its text, heading line to the next heading, as `git show
# v1.0.1:docs/release/notes.md` holds it.
PUBLISHED_SECTION = "What changed in 1.0.1"
PUBLISHED_SHA256 = "16d89d751d74979f033833d92e9f6866f89fe53b5f324577b34332b74f0beb67"
OLDER_VOLUME = (
    "Install on a new volume (docker compose down -v, then ./install.sh); on a test stack, run ci/stack.sh reload."
)


def read(relative, root=ROOT):
    with open(os.path.join(root, relative), encoding="utf-8") as handle:
        return handle.read()


def norm(text):
    return " ".join(text.split())


def catalogs_module():
    spec = importlib.util.spec_from_file_location("ocd_catalogs", os.path.join(ROOT, "ci", "catalogs.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def sections(text):
    """[(heading, body)] of the "## " headings of a document, in order."""
    parts = re.split(r"(?m)^## (.+)$", text)
    return list(zip(parts[1::2], parts[2::2]))


def steps_value(text):
    """The OCD_REHEARSAL_STEPS values of a workflow's text."""
    return re.findall(r'OCD_REHEARSAL_STEPS: "([^"]*)"', text)


def check_headings(text):
    found = []
    got = [heading for heading, _ in sections(text)]
    if got != HEADINGS:
        found.append("the headings are %r, not %r" % (got, HEADINGS))
    return found


def check_owner_steps(text):
    found = []
    for heading, body in sections(text):
        if not heading.endswith("(owner)"):
            continue
        lines = [line for line in body.split("\n") if line.strip()]
        for want in OWNER_LINES:
            if not any(line.startswith(want) for line in lines):
                found.append("%s: no line that starts %r" % (heading, want))
        starts = [next((i for i, line in enumerate(lines) if line.startswith(want)), -1) for want in OWNER_LINES]
        if -1 not in starts and starts != sorted(starts):
            found.append("%s: the lines are not in the order %s" % (heading, ", ".join(OWNER_LINES)))
    return found


def check_sentences(text):
    found = []
    flat = norm(text)
    for label, sentence in (("feature freeze", FEATURE_FREEZE), ("freeze lifted", FREEZE_LIFTED), ("survives a cut", SURVIVES), ("code freeze", CODE_FREEZE), ("step 1", STEP_ONE), ("release day", RELEASE_DAY)):
        if sentence not in flat:
            found.append("the %s sentence is not word for word: %s" % (label, sentence))
    body = dict(sections(text))
    if FEATURE_FREEZE not in norm(body.get(HEADINGS[0], "")):
        found.append("the feature freeze sentence is not under its heading")
    if FREEZE_LIFTED not in norm(body.get(HEADINGS[0], "")):
        found.append("the freeze lifted sentence is not under its heading")
    if CODE_FREEZE not in norm(body.get(HEADINGS[-1], "")):
        found.append("the code freeze sentence is not under its heading")
    if STEP_ONE not in norm(body.get(HEADINGS[1], "")):
        found.append("the step 1 sentence is not under step 2")
    return found


def check_steps_list(text, ci_text, rehearsal_text):
    """The --steps value of the procedure is the value of ci.yml's install-readme job and of rehearsal.yml."""
    found = []
    values = re.findall(r'--steps "([^"]*)"', text)
    if len(values) != 1:
        found.append("the procedure gives %d --steps values, not 1" % len(values))
        return found
    job = ci_text[ci_text.index("  install-readme:"):ci_text.index("  install-probes:")]
    ci_values = steps_value(job)
    if ci_values != [values[0]]:
        found.append("--steps %r is not the install-readme job's OCD_REHEARSAL_STEPS %r" % (values[0], ci_values))
    if steps_value(rehearsal_text) != [values[0]]:
        found.append("--steps %r is not rehearsal.yml's OCD_REHEARSAL_STEPS %r" % (values[0], steps_value(rehearsal_text)))
    if values[0].split()[0] != "0":
        found.append("--steps does not start with 0")
    return found


SCAN = "ci/terms-scan.py"


def body_of(text, number):
    """The body of the step whose heading starts with "<number>. "."""
    for heading, body in sections(text):
        if heading.startswith("%d. " % number):
            return body
    return ""


def check_terms_scan(text):
    """Step 7 holds the precondition of the Contest Planner's ruling on the terms scan; step 12 names the scan beside the public check."""
    found = []
    seven = norm(body_of(text, 7))
    push = seven.find("bash ci/release-commit.sh")
    ruling = seven.find("the Contest Planner has ruled on every hit of the terms scan")
    if ruling < 0:
        found.append("step 7 does not say that the Contest Planner has ruled on every hit of the terms scan")
    elif push >= 0 and ruling > push:
        found.append("step 7 gives the ruling after the push command, not before it")
    for want in (SCAN, "_bmad-output/", "docs/handoff/"):
        if want not in seven:
            found.append("step 7 does not name %s" % want)
    twelve = body_of(text, 12)
    blocks = re.findall(r"```sh\n(.*?)```", twelve, re.S)
    if not any("ci/public-check.sh tree" in block and SCAN in block for block in blocks):
        found.append("step 12 does not name %s in the block of the public check" % SCAN)
    for block in re.findall(r"```sh\n(.*?)```", text, re.S):
        for flag in ("--terms", "--out"):
            for value in re.findall(flag + r" (\S+)", block):
                if not value.startswith("<"):
                    found.append("the procedure gives %s a value that is not a placeholder: %s" % (flag, value))
    return found


def check_main_run(text, ci_text):
    """Step 15: the run of ci.yml on main after the repository is public is the owner's choice, on demand."""
    found = []
    body = norm(body_of(text, 15))
    for want in (".github/workflows/ci.yml", "workflow_dispatch", "main", "the owner's choice", "public", "free"):
        if want not in body:
            found.append("step 15 does not say %r" % want)
    if "a push to main starts no workflow" not in body:
        found.append("step 15 does not say that a push to main starts no workflow")
    if not re.search(r"(?m)^  workflow_dispatch:", ci_text):
        found.append("ci.yml has no workflow_dispatch trigger")
    return found


def check_orphan_release(text):
    """Step 7 builds main's commit with --orphan alone, and no section but the last (the route of a later README commit) names --onto;
    step 13 backs up and deletes the other branches before the flip."""
    found = []
    flat = norm(text)
    seven = norm(body_of(text, 7))
    if "--onto" in seven:
        found.append("step 7 names --onto: main gets a one-commit history")
    if "--onto" in text.replace(dict(sections(text)).get(HEADINGS[-1], ""), ""):
        found.append("the procedure names --onto outside the route of a later README commit")
    command = "bash ci/release-commit.sh <folder> --orphan"
    if command not in seven:
        found.append("step 7 does not give %r" % command)
    for want in ("git fetch origin", "git push --force-with-lease origin refs/release/candidate:refs/heads/main", "forced push", "replaces main's history", "v1.0.0"):
        if want not in seven:
            found.append("step 7 does not say %r" % want)
    if "three choices" in flat or "publish onto the present history" in flat:
        found.append("the procedure still lays out a choice of main's history")
    thirteen = body_of(text, 13)
    flat13 = norm(thirteen)
    for want in ("git ls-remote --heads origin", "git clone --mirror", "refs/heads/main", "ci-check/", "rehearsal/", "the epic branch", "the feature branch", "git push origin --delete", "gh pr list --state all"):
        if want not in flat13:
            found.append("step 13 does not say %r" % want)
    if "local mirror backup" not in flat13 or flat13.find("git clone --mirror") > flat13.find("git push origin --delete"):
        found.append("step 13 does not make the backup before the deletion")
    if "the owner's act" not in flat13 and "no script here" not in flat13:
        found.append("step 13 does not say that no script deletes a branch")
    if "Before any branch is deleted, the backup holds every branch of that list" not in flat13:
        found.append("step 13 does not check the backup before the deletion")
    fourteen = norm(body_of(text, 14))
    listing = fourteen.find("git ls-remote --heads --tags origin")
    if listing == -1 or "refs/tags/v1.0.0" not in fourteen or listing > fourteen.find("change the repository's visibility to public"):
        found.append("step 14 does not list the remote's branches and tags again before the change")
    headings = [heading for heading, _ in sections(text)]
    if "13. Back up the repository and delete the branches other than main (owner)" in headings and "14. Make the repository public (owner)" in headings:
        if headings.index("13. Back up the repository and delete the branches other than main (owner)") + 1 != headings.index("14. Make the repository public (owner)"):
            found.append("the branch cleanup is not the step before the visibility step")
    return found


RUN_HEAD_PATHS = ("docs/", "_bmad-output/", "ci/tests/", "python/tests/")
RUN_HEAD_LIST = ", ".join("`%s`" % path for path in RUN_HEAD_PATHS[:-1]) + " and `%s`" % RUN_HEAD_PATHS[-1]
RUN_HEAD_WANTS = (
    "the head that the green run of step 3 checked",
    "or from a later head",
    "git diff --name-only --no-renames <the run's head> <head>",
    "lists no path outside",
    "git diff <the run's head> <head> -- docs/readme/",
    "changes no line of a command block",
    "the install jobs run the README's install commands as written",
    "bash ci/tests/python-unit.test.sh",
    "ci/release-tree.sh",
    "ci/release-check.sh",
    "the terms scan above",
    "A change to any other path needs a new green run of step 3 first",
    "on your workstation",
)


def check_release_head(text):
    """Main is built from the head the green run checked, which step 3 names, or from a later head whose diff stays in the document,
    record and test folders, changes no command block of the README's parts and passes the local checks."""
    found = []
    seven_raw = body_of(text, 7)
    seven = norm(seven_raw)
    for want in RUN_HEAD_WANTS:
        if want not in seven:
            found.append("step 7 does not say %r" % want)
    listed = re.search(r"lists no path outside (.*?) \(documents, run records, tests and build records", seven)
    if not listed or listed.group(1) != RUN_HEAD_LIST:
        found.append("step 7's folders are not %s" % RUN_HEAD_LIST)
    checked = norm(next((part for part in seven_raw.split("\n\n") if part.startswith("What was checked:")), ""))
    if "the head that the tree was built from is the head that the green run checked, or a later head" not in checked:
        found.append("step 7 does not say, under what was checked, which head the tree was built from")
    if "or from a later head that the rule of step 7 allows" not in norm(text.split("\n## ", 1)[0]):
        found.append("the opening does not say that main may be built from a later head")
    if "step 7 says when a later head may stand in for it" not in norm(body_of(text, 2)):
        found.append("step 2 does not point to step 7 for a later head")
    three = norm(body_of(text, 3))
    if "or a later head under the rule that step gives" not in three:
        found.append("step 3 does not say that step 7 may build from a later head")
    if not re.search(r"It checked the commit `[0-9a-f]{40}`, which is `<the run's head>` in the rule of step 7\.", three):
        found.append("step 3 does not name the commit that the run checked")
    return found


LATER_ROUTE = [
    "git clone <repository address> <clone folder>",
    "cd <clone folder>",
    "# change a README part under docs/readme/ and the same lines of README.md, and nothing else",
    "git status --short",
    "git add docs/readme/<part> README.md",
    "git checkout-index -a --prefix=<tree folder>/",
    "python3 ci/readme.py check <tree folder>",
    "python3 ci/terms-scan.py --terms <terms file> --out <hit list file> <tree folder>/_bmad-output <tree folder>/docs/handoff",
    "bash ci/release-commit.sh <tree folder> --onto origin/main",
]
LATER_PUSH = "git push origin refs/release/candidate:refs/heads/main"
LATER_WANTS = (
    "A later commit to the README is the owner's act",
    "onto main's present history",
    "The commits are the survey, article and video rows of the bonus table",
    "fresh clone of main",
    "never in a clone of a build branch",
    "a new folder outside the clone",
    "`git status --short` lists the changed README files and no other",
    "into `<tree folder>`, which is the `<tree>` of the script",
    "The tree is never the clone's own folder",
    "compiled files (`__pycache__/`)",
    "The mirror backup of step 13 is not used: it has no work tree",
    "The Contest Planner rules on a hit of the terms scan before the push, as in step 7",
    "No `git fetch origin` runs between the clone and the script",
    "the script makes it the new commit's one parent",
    "ci/steps.py check",
    "ci/public-check.sh tree",
    "it pushes nothing",
    "the script prints no push command then",
    "The push is not forced, and it is the owner's act",
    "It is refused when main has moved since the clone",
    "After the push, run `ci/public-check.sh history <repository> origin/main`",
    "The IPM and Online Demo rows are not made by this route alone",
    "December 27",
)


def check_later_commits(text):
    """A later README commit reaches main from a fresh clone of main: the script builds it with --onto origin/main from a copy of the
    clone's index outside the clone, with no fetch before it, after the README check and the terms scan, and the owner pushes it with
    a normal push, then runs the history check."""
    found = []
    body = dict(sections(text)).get(HEADINGS[-1], "")
    flat = norm(body)
    blocks = [block.strip("\n").split("\n") for block in re.findall(r"```sh\n(.*?)```", body, re.S)]
    if not blocks or blocks[0] != LATER_ROUTE:
        found.append("the route's commands are not these, in this order: %s" % " | ".join(LATER_ROUTE))
    if len(blocks) < 2 or blocks[1] != [LATER_PUSH]:
        found.append("the route's push is not %r" % LATER_PUSH)
    for want in LATER_WANTS:
        if want not in flat:
            found.append("the last section does not say %r" % want)
    if re.search(r"git push\b.*?(?:--force|\s-f\b|\s\+refs/)", body) or "--orphan" in body:
        found.append("the route of a later commit names a forced push or --orphan")
    history = flat.find("After the push, run `ci/public-check.sh history")
    if history != -1 and history < flat.find(LATER_PUSH):
        found.append("the route runs the history check before the push")
    return found


def check_redeploys(text):
    """After the release every deploy of the demo is from main's commit or the tag, from a fresh clone, never from a build branch."""
    found = []
    body = dict(sections(text)).get("Demo deploys after the release", "")
    flat = norm(body)
    for want in (REDEPLOY, "fresh clone", "v1.0.0", "the commit of main", "ci/release-tree.sh", "ci/release-check.sh", "refuses the package the host already runs") + REDEPLOY_DIGEST:
        if want not in flat:
            found.append("the section on demo deploys does not say %r" % want)
    for banned in ("ci-check", "--from", "rehearsal/", "--ref v1.0.0 update", "not in the repository"):
        if banned in flat:
            found.append("the section on demo deploys names %r" % banned)
    if "never" not in flat:
        found.append("the section on demo deploys does not say that a build branch is never used")
    return found


def check_records_named(text, root=ROOT):
    """Every records folder the procedure names (docs/rehearsal/<run>/) holds the run's records, and step 3 names the release run's."""
    found = []
    for run in sorted(set(re.findall(r"docs/rehearsal/([0-9]{9,})/", text))):
        folder = os.path.join(root, "docs", "rehearsal", run)
        if not (os.path.isdir(folder) and any(name.endswith(".json") for name in os.listdir(folder))):
            found.append("the procedure names docs/rehearsal/%s/, which holds no records" % run)
    named = re.search(r"This release's run was run ([0-9]{9,}),.*Its install records are in `docs/rehearsal/\1/`", norm(body_of(text, 3)))
    if not named:
        found.append("step 3 does not name the release run with its records folder")
    elif "Release run %s," % named.group(1) not in read(os.path.join("docs", "details", "41-tested-on.md"), root):
        found.append("the tested-on page does not name the release run %s of step 3" % named.group(1))
    return found


def check_deploy_script(deploy_text):
    """demo/deploy.sh takes the redeploy's options, and its update refuses the package the host already runs."""
    found = []
    for want in ("--config <file> [--ref <commit> | --from <folder>] check|up|update", "there is no code to update; use up", DEPLOY_DIGEST):
        if want not in deploy_text:
            found.append("demo/deploy.sh does not say %r" % want)
    return found


def check_named(text):
    return ["the procedure does not name %s" % name for name in NAMED if name not in text]


def check_public(name, text):
    """The public-text rules for a release document."""
    found = []
    flat = norm(text)
    module = catalogs_module()
    for label, pattern in module.BRITISH:
        if re.search(pattern, text, re.I):
            found.append("%s: British spelling: %s" % (name, label))
    for label, pattern, flags in module.BANNED:
        if re.search(pattern, text, flags):
            found.append("%s: banned word: %s" % (name, label))
    if re.search(r"\bonly\b", re.sub(r"read-only|git diff --name-only", "", flat, flags=re.I), re.I):
        found.append("%s: says only" % name)
    if re.search(r"\b(?:the|a|is|was) first\b", flat, re.I):
        found.append("%s: says first" % name)
    if "undo" in flat.lower():
        found.append("%s: says undo" % name)
    if re.search(r"\b(?:DW|U|E|AD|AR|FR|NFR)-\d+\b|\bStory \d+\.\d+|\bEpic \d+", text):
        found.append("%s: a ledger id or a story number" % name)
    if re.search(r"(?<![A-Za-z0-9._~-])(?:/Users/|/home/|/private/|/var/fol[d]ers/|[A-Za-z]:\\)", text):
        found.append("%s: an absolute machine path" % name)
    if re.search(r"\[(?:AFTER|CHECK|OWNER|Paste)", text):
        found.append("%s: a review marker is left" % name)
    return found


def package_version():
    return re.search(r"<Version>([^<]+)</Version>", read(MODULE)).group(1)


def check_notes(text):
    found = []
    version = package_version()
    intro = text.split("\n\n")[1] if len(text.split("\n\n")) > 1 else ""
    if not intro.startswith("OcuDocket %s is " % version):
        found.append("the notes' intro does not start with 'OcuDocket %s is' (the version of module.xml)" % version)
    heads = [heading for heading, _ in sections(text)]
    current = "What changed in %s" % version
    if current not in heads:
        found.append("the notes have no section %r" % current)
    elif PUBLISHED_SECTION in heads and heads.index(current) > heads.index(PUBLISHED_SECTION):
        found.append("the section %r is not above %r" % (current, PUBLISHED_SECTION))
    published = [("## %s%s" % (heading, body)) for heading, body in sections(text) if heading == PUBLISHED_SECTION]
    if len(published) != 1 or hashlib.sha256(published[0].encode("utf-8")).hexdigest() != PUBLISHED_SHA256:
        found.append("the published section %r differs from the tag's text" % PUBLISHED_SECTION)
    got = [heading.split(":")[0] for heading, _ in sections(text)]
    for want in NOTE_HEADINGS:
        if want not in got:
            found.append("the notes have no section for %s" % want)
    wanted_order = [h for h in NOTE_HEADINGS if h in got]
    if [h for h in got if h in NOTE_HEADINGS] != wanted_order:
        found.append("the notes' sections are not in the order of the build steps")
    if OLDER_VOLUME not in norm(text):
        found.append("the notes lack the sentence that moves an install from an earlier version: %s" % OLDER_VOLUME)
    if "docker compose down -v" not in text or "deletes the instance and all its data" not in text:
        found.append("the notes do not say what docker compose down -v deletes")
    return found


def tldr_text():
    """The README's TL;DR: the part's lines under "## TL;DR", with the hidden markers of its figures."""
    lines = read(os.path.join("docs", "readme", "01-tldr.md")).split("\n")
    return "\n".join(lines[lines.index("## TL;DR") + 1:]).strip()


def without_markers(text):
    return re.sub(r"<!--.*?-->", "", text, flags=re.S)


def build_listing_dir(extra=""):
    """A folder with the listing text of the real TL;DR, built at run time, and its path."""
    scratch = tempfile.TemporaryDirectory()
    tldr = tldr_text()
    path = os.path.join(scratch.name, "listing.txt")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("Supply chain decision support.\n\n" + tldr + "\n\n" + extra)
    return scratch, path, tldr


def run_listing(path):
    done = subprocess.run([sys.executable, "-I", LISTING_CHECK, path], capture_output=True, text=True, cwd=ROOT)
    return done.returncode, done.stdout + done.stderr


class ProcedureTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.text = read(PROCEDURE)
        cls.ci = read(os.path.join(".github", "workflows", "ci.yml"))
        cls.rehearsal = read(os.path.join(".github", "workflows", "rehearsal.yml"))

    def red(self, check, text, expected):
        found = check(text)
        self.assertTrue(found, "the mutant is not found by %s" % check.__name__)
        self.assertTrue(any(expected in line for line in found), "%r not in %s" % (expected, found))

    def swap(self, old, new, count=1):
        self.assertEqual(self.text.count(old), count, "the mutant changes the wrong number of places: %r" % old)
        return self.text.replace(old, new)

    def test_the_repository_text_has_no_finding(self):
        self.assertEqual(check_headings(self.text), [])
        self.assertEqual(check_owner_steps(self.text), [])
        self.assertEqual(check_sentences(self.text), [])
        self.assertEqual(check_steps_list(self.text, self.ci, self.rehearsal), [])
        self.assertEqual(check_named(self.text), [])
        self.assertEqual(check_terms_scan(self.text), [])
        self.assertEqual(check_main_run(self.text, self.ci), [])
        self.assertEqual(check_orphan_release(self.text), [])
        self.assertEqual(check_release_head(self.text), [])
        self.assertEqual(check_later_commits(self.text), [])
        self.assertEqual(check_redeploys(self.text), [])
        self.assertEqual(check_records_named(self.text), [])
        self.assertEqual(check_deploy_script(read(os.path.join("demo", "deploy.sh"))), [])
        self.assertEqual(check_public(PROCEDURE, self.text), [])

    def test_the_owner_steps_are_the_nine_marked_in_the_headings(self):
        owners = [heading for heading, _ in sections(self.text) if heading.endswith("(owner)")]
        self.assertEqual(
            owners,
            [h for h in HEADINGS if h.endswith("(owner)")],
        )
        self.assertEqual(len(owners), 9)

    def test_a_heading_moved_is_found(self):
        moved = self.swap("## 6. The hour of the demo's daily install", "## 6. The hour of the demo's daily install (moved)")
        self.red(check_headings, moved, "the headings are")
        first = self.text.index("## 1. Feature freeze")
        second = self.text.index("## 2. Switch on")
        third = self.text.index("## 3. Assemble")
        swapped = self.text[:first] + self.text[second:third] + self.text[first:second] + self.text[third:]
        self.red(check_headings, swapped, "the headings are")

    def test_an_owner_step_without_a_line_is_found(self):
        for line in OWNER_LINES:
            mutant = re.sub(r"(?m)^%s" % re.escape(line), "Not that: ", self.text, count=1)
            self.assertNotEqual(mutant, self.text)
            self.red(check_owner_steps, mutant, "no line that starts %r" % line)

    def test_an_owner_step_that_loses_its_wait_is_found_in_the_whole_text(self):
        head, tail = self.text.split("## 9. Release notes (owner)", 1)
        body, rest = tail.split("## 10.", 1)
        mutant = head + "## 9. Release notes (owner)" + re.sub(r"(?m)^Wait:.*$", "", body) + "## 10." + rest
        self.red(check_owner_steps, mutant, "Release notes (owner): no line that starts 'Wait:'")

    def test_the_freeze_sentences_are_word_for_word(self):
        self.red(check_sentences, self.swap(FEATURE_FREEZE, FEATURE_FREEZE.replace("8 PM", "9 PM")), "feature freeze")
        self.red(check_sentences, self.swap(CODE_FREEZE, CODE_FREEZE.replace("11:59", "11:58")), "code freeze")
        self.red(check_sentences, self.swap(FREEZE_LIFTED, FREEZE_LIFTED.replace("lifted", "kept")), "freeze lifted")
        self.red(check_sentences, self.swap(FREEZE_LIFTED + "\n", "") + "\n" + FREEZE_LIFTED + "\n", "freeze lifted sentence is not under its heading")
        self.red(check_sentences, self.swap(SURVIVES, SURVIVES.replace("health view, second dataset", "second dataset, health view")), "survives a cut")
        self.red(check_sentences, self.swap(STEP_ONE, "Step 1 is switched on here"), "step 1")
        self.red(check_sentences, self.swap(RELEASE_DAY, "a weekday"), "release day")

    def test_the_steps_list_is_the_list_of_the_install_job(self):
        value = steps_value(self.rehearsal)[0]
        self.assertIn('--steps "%s"' % value, self.text)
        self.red(lambda text: check_steps_list(text, self.ci, self.rehearsal), self.swap('--steps "%s"' % value, '--steps "0 1 2a"'), "is not the install-readme job's")
        job_start = self.ci.index("  install-readme:")
        changed = self.ci[:job_start] + self.ci[job_start:].replace('OCD_REHEARSAL_STEPS: "%s"' % value, 'OCD_REHEARSAL_STEPS: "0 1"', 1)
        self.red(lambda text: check_steps_list(text, changed, self.rehearsal), self.text, "is not the install-readme job's")
        self.red(lambda text: check_steps_list(text, self.ci, self.rehearsal.replace(value, "0 1")), self.text, "is not rehearsal.yml's")

    def test_the_names_are_there(self):
        for name in NAMED:
            mutant = self.text.replace(name, "something else")
            self.assertNotEqual(mutant, self.text, name)
            self.red(check_named, mutant, name)

    def test_the_terms_scan_is_a_precondition_of_the_push_and_named_beside_the_public_check(self):
        ruling = "the Contest Planner has ruled on every hit of the terms scan"
        self.red(check_terms_scan, self.swap(ruling, "the scan has been looked at"), "does not say that the Contest Planner has ruled")
        before = self.text.index(ruling)
        push = self.text.index("bash ci/release-commit.sh")
        self.assertLess(before, push)
        moved = self.swap(ruling, "")
        command = "bash ci/release-commit.sh <folder> --orphan\n"
        self.assertEqual(moved.count(command), 1)
        self.red(check_terms_scan, moved.replace(command, command + "# " + ruling + "\n", 1), "after the push command")
        seven = body_of(self.text, 7)
        self.red(check_terms_scan, self.text.replace(seven, seven.replace("_bmad-output/", "records/")), "does not name _bmad-output/")
        self.red(check_terms_scan, self.text.replace(seven, seven.replace("docs/handoff/", "records/")), "does not name docs/handoff/")
        self.red(check_terms_scan, self.text.replace(seven, seven.replace(SCAN, "ci/other.py")), "step 7 does not name")
        twelve = body_of(self.text, 12)
        block = re.search(r"```sh\n(.*?)```", twelve, re.S).group(0)
        self.assertIn(SCAN, block)
        self.red(check_terms_scan, self.text.replace(block, "\n".join(line for line in block.split("\n") if SCAN not in line)), "step 12 does not name")
        self.red(check_terms_scan, self.text.replace("--terms <terms file>", "--terms ~/lists/terms.txt", 1), "not a placeholder")
        self.red(check_terms_scan, self.text.replace("--out <hit list file>", "--out /elsewhere/hits.md", 1), "not a placeholder")

    def test_the_run_of_the_workflow_on_main_is_an_owner_step_after_the_flip(self):
        self.red(lambda text: check_main_run(text, self.ci), self.swap("the owner's choice", "decided"), "the owner's choice")
        self.red(lambda text: check_main_run(text, self.ci), self.swap("workflow_dispatch", "a button"), "workflow_dispatch")
        self.red(lambda text: check_main_run(text, self.ci), self.swap("a push to main starts no workflow", "a push may start one"), "starts no workflow")
        self.red(lambda text: check_main_run(text, self.ci), self.text.replace("free", "cheap"), "free")
        self.assertIn("## 15. Run the workflow on main, if you choose (owner)", self.text)
        self.assertTrue(check_main_run(self.text, self.ci.replace("  workflow_dispatch:", "  other_event:")))
        headings = [heading for heading, _ in sections(self.text)]
        self.assertEqual(headings.index("15. Run the workflow on main, if you choose (owner)"), headings.index("14. Make the repository public (owner)") + 1)

    def test_main_gets_a_one_commit_history_and_the_other_branches_go_before_the_flip(self):
        seven_body = body_of(self.text, 7)
        self.red(check_orphan_release, self.text.replace(seven_body, seven_body + "\n`bash ci/release-commit.sh <folder> --onto origin/main`\n"), "step 7 names --onto")
        self.assertEqual(check_orphan_release(self.text + "\n`bash ci/release-commit.sh <tree folder> --onto origin/main`\n"), [])
        twelve = body_of(self.text, 12)
        self.red(check_orphan_release, self.text.replace(twelve, twelve + "\nOr build main's commit with `bash ci/release-commit.sh <folder> --onto origin/main`.\n"), "names --onto outside the route")
        self.red(check_orphan_release, self.text.replace("bash ci/release-commit.sh <folder> --orphan", "bash ci/release-commit.sh <folder>", 1), "step 7 does not give")
        self.red(check_orphan_release, self.text.replace("git fetch origin", "git fetch", 1), "step 7 does not say 'git fetch origin'")
        self.red(check_orphan_release, self.text.replace("replaces main's history", "keeps main's history", 1), "replaces main's history")
        self.red(check_orphan_release, self.text + "\nThe owner picks one of three choices.\n", "still lays out a choice")
        self.red(check_orphan_release, self.text + "\nOr publish onto the present history of main.\n", "still lays out a choice")
        seven = body_of(self.text, 7)
        for want in ("git push --force-with-lease origin refs/release/candidate:refs/heads/main", "forced push"):
            self.red(check_orphan_release, self.text.replace(seven, seven.replace(want, "the printed command")), "step 7 does not say %r" % want)
        thirteen = body_of(self.text, 13)
        self.red(check_orphan_release, self.text.replace(thirteen, thirteen.replace("Deleting branches is the owner's act: no script here does it.", "Delete them.")), "no script deletes a branch")
        self.red(check_orphan_release, self.text.replace(thirteen, thirteen.replace("Before any branch is deleted, the backup", "After the deletions, the backup")), "does not check the backup before the deletion")
        block = re.search(r"```sh\n(.*?)```", thirteen, re.S).group(1)
        lines = block.strip("\n").split("\n")
        self.assertEqual(len(lines), 3)
        self.red(check_orphan_release, self.text.replace(block, "\n".join([lines[2], lines[1], lines[0]]) + "\n"), "does not make the backup before the deletion")
        fourteen = body_of(self.text, 14)
        self.red(check_orphan_release, self.text.replace(fourteen, fourteen.replace("git ls-remote --heads --tags origin", "git status")), "step 14 does not list")
        self.red(check_orphan_release, self.text.replace(fourteen, fourteen.replace("refs/tags/v1.0.0", "the tag")), "step 14 does not list")
        head13 = "## 13. Back up the repository and delete the branches other than main (owner)" + thirteen
        head14 = "## 14. Make the repository public (owner)" + fourteen
        self.assertIn(head13 + head14, self.text)
        self.red(check_orphan_release, self.text.replace(head13 + head14, head14 + head13), "the branch cleanup is not the step before the visibility step")
        for want in ("git ls-remote --heads origin", "git clone --mirror", "refs/heads/main", "ci-check/", "rehearsal/", "the epic branch", "the feature branch", "git push origin --delete", "gh pr list --state all"):
            self.assertIn(want, thirteen, want)
            self.red(check_orphan_release, self.text.replace(thirteen, thirteen.replace(want, "something else")), "step 13 does not say %r" % want)
        swapped = thirteen.replace("git clone --mirror", "git XX").replace("git push origin --delete", "git clone --mirror")
        self.red(check_orphan_release, self.text.replace(thirteen, swapped), "does not make the backup before the deletion")
        heads = [heading for heading, _ in sections(self.text)]
        self.assertEqual(heads.index("14. Make the repository public (owner)"), heads.index("13. Back up the repository and delete the branches other than main (owner)") + 1)
        # the push of step 7 comes before the cleanup of step 13, and both before the flip
        self.assertLess(self.text.index("## 7."), self.text.index("## 13."))
        self.assertLess(self.text.index("## 13."), self.text.index("## 14."))

    def test_main_is_built_from_the_green_runs_head_or_a_later_head_that_changed_no_code(self):
        seven = body_of(self.text, 7)
        for want in RUN_HEAD_WANTS:
            self.assertIn(want, seven, want)
            self.red(check_release_head, self.text.replace(seven, seven.replace(want, "something else")), "step 7 does not say %r" % want)
        self.assertEqual(seven.count(RUN_HEAD_LIST), 1)
        for wrong in ("`_bmad-output/`, `ci/tests/` and `python/tests/`", "`docs/`, `ci/tests/` and `python/tests/`", "`docs/`, `_bmad-output/`, `ci/` and `python/tests/`", RUN_HEAD_LIST + ", `src/`"):
            self.red(check_release_head, self.text.replace(seven, seven.replace(RUN_HEAD_LIST, wrong)), "step 7's folders are not")
        self.red(check_release_head, self.swap("or a later head that passes the rule above", "the head"), "which head the tree was built from")
        said = "the head that the tree was built from is the head that the green run checked, or a later head that passes the rule above. "
        self.assertEqual(seven.count(said), 1)
        self.red(check_release_head, self.text.replace(seven, seven.replace(said, "") + "\nAlso: " + said + "\n"), "which head the tree was built from")
        self.red(check_release_head, self.swap(", or from a later head that the rule of step 7 allows", "") + "\nMain may be built otherwise, or from a later head that the rule of step 7 allows.\n", "the opening does not say")
        self.red(check_release_head, self.swap("step 7 says when a later head may stand in for it", "the head is pushed"), "step 2 does not point")
        self.red(check_release_head, self.swap("or a later head under the rule that step gives", "alone"), "step 3 does not say")
        run_head = "It checked the commit `09336225ca1e0e4976241cfaec471a4fd10f58c1`, which is `<the run's head>` in the rule of step 7. "
        self.red(check_release_head, self.swap(run_head, ""), "step 3 does not name the commit")
        self.red(check_release_head, self.swap("`09336225ca1e0e4976241cfaec471a4fd10f58c1`", "`09336225`"), "step 3 does not name the commit")

    def test_a_later_readme_commit_reaches_main_with_onto_in_a_fresh_clone_and_a_normal_push(self):
        body = dict(sections(self.text))[HEADINGS[-1]]
        for want in LATER_WANTS:
            self.assertIn(want, body, want)
            self.red(check_later_commits, self.text.replace(body, body.replace(want, "something else")), "the last section does not say %r" % want)
        route = "\n".join(LATER_ROUTE) + "\n"
        self.assertIn("```sh\n" + route + "```", body)
        script = LATER_ROUTE[-1] + "\n"
        copy = "git checkout-index -a --prefix=<tree folder>/\n"
        check = "python3 ci/readme.py check <tree folder>\n"
        scan = LATER_ROUTE[-2] + "\n"
        for mutant in (
            route.replace(script, "git fetch origin\n" + script),
            route.replace(script, "bash ci/release-commit.sh . --onto origin/main\n"),
            route.replace(copy, ""),
            route.replace(copy + check, check + copy),
            route.replace(scan, "").replace(script, script + scan),
            route.replace("git add docs/readme/<part> README.md\n", ""),
        ):
            self.red(check_later_commits, self.text.replace(body, body.replace(route, mutant)), "the route's commands are not")
        pushblock = "```sh\n" + LATER_PUSH + "\n```\n"
        self.assertIn(pushblock, body)
        for forced in ("git push -f origin refs/release/candidate:refs/heads/main", "git push origin +refs/release/candidate:refs/heads/main", "git push --force-with-lease origin refs/release/candidate:refs/heads/main"):
            self.red(check_later_commits, self.text.replace(body, body.replace(pushblock, "```sh\n" + forced + "\n```\n")), "forced push")
        self.assertEqual(check_later_commits(self.text.replace(body, body + "\nNever with --orphan.\n")), ["the route of a later commit names a forced push or --orphan"])
        moved = body.replace(pushblock, "").replace("```sh\ngit clone", pushblock + "\n```sh\ngit clone", 1)
        self.red(check_later_commits, self.text.replace(body, moved), "the route's commands are not")
        history = "After the push, run `ci/public-check.sh history <repository> origin/main` as in step 12."
        self.assertIn(history, body)
        self.red(check_later_commits, self.text.replace(body, body.replace(history, "").replace("```sh\ngit clone", history + "\n\n```sh\ngit clone", 1)), "history check before the push")

    def test_a_demo_deploy_after_the_release_is_from_main_or_the_tag(self):
        body = dict(sections(self.text))["Demo deploys after the release"]
        for want in (REDEPLOY, "fresh clone", "the commit of main", "ci/release-tree.sh", "ci/release-check.sh", "refuses the package the host already runs") + REDEPLOY_DIGEST:
            self.assertIn(want, body, want)
            self.red(check_redeploys, self.text.replace(body, body.replace(want, "something else")), "does not say %r" % want)
        self.red(check_redeploys, self.text.replace(body, body + "\nUse a ci-check/ branch.\n"), "names 'ci-check'")
        self.red(check_redeploys, self.text.replace(body, body + "\nUse --from <folder>.\n"), "names '--from'")
        self.red(check_redeploys, self.text.replace(body, body + "\nUse a rehearsal/ branch.\n"), "names 'rehearsal/'")
        self.red(check_redeploys, self.text.replace(body, body + "\n`bash demo/deploy.sh --config <file> --ref v1.0.0 update`\n"), "names '--ref v1.0.0 update'")
        self.red(check_redeploys, self.text.replace(body, body + "\nThe commits of the build branches are not in the repository after step 13.\n"), "names 'not in the repository'")
        self.red(check_redeploys, self.text.replace(body, body.replace("never", "not")), "never")

    def test_the_redeploy_command_is_one_demo_deploy_takes(self):
        deploy = read(os.path.join("demo", "deploy.sh"))
        self.assertEqual(check_deploy_script(deploy), [])
        self.assertTrue(check_deploy_script(deploy.replace("there is no code to update; use up", "there is no code to update")))
        self.assertTrue(check_deploy_script(deploy.replace("check|up|update", "check|update")))
        self.assertTrue(check_deploy_script(deploy.replace(DEPLOY_DIGEST, "expected/, release/ and web/ without web/dist")))

    def test_the_release_run_of_step_3_has_its_records_and_is_on_the_tested_on_page(self):
        three = body_of(self.text, 3)
        self.assertIn("docs/rehearsal/50167149289/", three)
        self.red(check_records_named, self.text.replace(three, three.replace("docs/rehearsal/50167149289/", "docs/rehearsal/50167149288/")), "step 3 does not name the release run")
        other = self.text.replace(three, three.replace("50167149289", "50167149288"))
        self.red(check_records_named, other, "docs/rehearsal/50167149288/, which holds no records")
        self.red(check_records_named, other, "does not name the release run 50167149288")

    def test_the_public_rules_find_what_they_name(self):
        for what, add, expected in (
            ("only", "It is only one step.", "says only"),
            ("first", "It is the first step.", "says first"),
            ("british", "Check the colour.", "British"),
            ("banned", "Check the ticket.", "banned"),
            ("ledger id", "See DW-36.", "ledger id"),
            ("story number", "See Story 30.5.", "story number"),
            ("machine path", "See %s." % ("/Us" + "ers/someone/x"), "machine path"),
            ("marker", "Name it [AFTER release].", "marker"),
            ("undo", "It has an undo.", "undo"),
        ):
            self.red(lambda text: check_public(PROCEDURE, text), self.text + "\n" + add + "\n", expected)

    def test_the_procedure_carries_out_no_owner_act(self):
        flat = norm(self.text)
        self.assertIn("nothing in this document or in any script it names carries it out", flat)
        self.assertIn("No script here runs an owner step by itself, and none pushes, tags, publishes, turns the demo's gate off or changes the repository's visibility.", flat)


class NotesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.text = read(NOTES)

    def test_the_repository_text_has_no_finding(self):
        self.assertEqual(check_notes(self.text), [])
        self.assertEqual(check_public(NOTES, self.text), [])

    def test_a_missing_section_is_found(self):
        for name in NOTE_HEADINGS:
            mutant = re.sub(r"(?m)^## %s\b" % re.escape(name), "## Something else", self.text)
            self.assertNotEqual(mutant, self.text, name)
            self.assertTrue(any(name in line for line in check_notes(mutant)), name)

    def test_the_older_volume_sentence_is_pinned(self):
        mutant = self.text.replace(OLDER_VOLUME, "Install again.")
        self.assertNotEqual(mutant, self.text)
        self.assertTrue(any("earlier version" in line for line in check_notes(mutant)))

    def test_the_sentence_is_the_one_the_start_prints(self):
        start = read(os.path.join("docker", "after-start.sh"))
        self.assertIn("Install on a new volume (docker compose down -v, then ./install.sh); on a test stack, run ci/stack.sh reload.", start)

    def test_the_intro_names_the_version_of_the_package(self):
        mutant = self.text.replace("OcuDocket %s is " % package_version(), "OcuDocket 1.0.1 is ", 1)
        self.assertNotEqual(mutant, self.text)
        self.assertTrue(any("intro" in line for line in check_notes(mutant)))

    def test_the_section_of_this_version_is_above_the_published_one(self):
        current, published = "## What changed in %s\n" % package_version(), "## What changed in 1.0.1\n"
        first, second = self.text.index(current), self.text.index(published)
        self.assertLess(first, second)
        end = self.text.index("## Step 0")
        swapped = self.text[:first] + self.text[second:end] + self.text[first:second] + self.text[end:]
        self.assertNotEqual(swapped, self.text)
        self.assertTrue(any("not above" in line for line in check_notes(swapped)))
        gone = self.text[:first] + self.text[second:]
        self.assertTrue(any("have no section" in line for line in check_notes(gone)))

    def test_the_published_section_is_the_tags_text_byte_for_byte(self):
        mutant = self.text.replace("carry the README as it stands now", "carry the README as it stands today", 1)
        self.assertNotEqual(mutant, self.text)
        self.assertTrue(any("differs from the tag" in line for line in check_notes(mutant)))
        self.assertTrue(any("differs from the tag" in line for line in check_notes(self.text.replace("## What changed in 1.0.1", "## What changed in 1.0.1 ", 1))))

    def test_the_second_dataset_and_the_mcp_server_are_not_steps_of_the_list(self):
        flat = norm(self.text)
        self.assertIn("OCUDOCKET_DATASET=second", flat)
        self.assertIn("MCP server", flat)

    def test_the_public_rules_find_what_they_name(self):
        for add, expected in (("It is only one.", "says only"), ("A colour.", "British"), ("See DW-36.", "ledger id")):
            self.assertTrue(any(expected in line for line in check_public(NOTES, self.text + "\n" + add + "\n")), add)


class ListingCheckTest(unittest.TestCase):
    def test_the_real_tldr_passes(self):
        scratch, path, tldr = build_listing_dir()
        self.assertEqual(tldr.count("<!-- expected: "), 4)
        self.assertEqual(len([p for p in tldr.split("\n\n") if p.strip()]), 3)
        with scratch:
            code, out = run_listing(path)
        self.assertEqual(code, 0, out)
        self.assertEqual(out.count("PASS"), 3, out)
        self.assertNotIn("FAIL", out)

    def test_the_tldr_pasted_without_its_four_hidden_markers_passes(self):
        scratch, path, tldr = build_listing_dir()
        with scratch:
            with open(path, "w", encoding="utf-8") as handle:
                handle.write("Intro\n\n" + without_markers(tldr) + "\n")
            code, out = run_listing(path)
        self.assertEqual(code, 0, out)
        self.assertEqual(out.count("PASS"), 3, out)

    def test_a_changed_figure_of_the_tldr_fails_with_or_without_the_markers(self):
        scratch, path, tldr = build_listing_dir()
        with scratch:
            for text in (tldr, without_markers(tldr)):
                with open(path, "w", encoding="utf-8") as handle:
                    handle.write("Intro\n\n" + text.replace("172 purchase order lines", "173 purchase order lines") + "\n")
                code, out = run_listing(path)
                self.assertEqual(code, 1, out)
                self.assertIn("FAIL the listing does not hold the README's TL;DR", out)

    def test_white_space_in_the_text_does_not_matter(self):
        scratch, path, tldr = build_listing_dir()
        with scratch:
            with open(path, "w", encoding="utf-8") as handle:
                handle.write("Intro\n\n" + tldr.replace(". ", ".\n  ") + "\n")
            code, out = run_listing(path)
        self.assertEqual(code, 0, out)

    def test_one_changed_word_of_the_tldr_fails(self):
        scratch, path, tldr = build_listing_dir()
        with scratch:
            with open(path, "w", encoding="utf-8") as handle:
                handle.write("Intro\n\n" + tldr.replace("Holiday Rush", "Holiday Crush") + "\n")
            code, out = run_listing(path)
        self.assertEqual(code, 1, out)
        self.assertIn("FAIL the listing does not hold the README's TL;DR", out)
        self.assertIn("PASS the listing holds the demo's address", out)

    def test_one_changed_word_of_the_tldr_last_paragraph_fails(self):
        scratch, path, tldr = build_listing_dir()
        with scratch:
            changed = tldr.replace("It installs with one command", "It installs with two commands")
            self.assertNotEqual(changed, tldr)
            with open(path, "w", encoding="utf-8") as handle:
                handle.write("Intro\n\n" + changed + "\n")
            code, out = run_listing(path)
        self.assertEqual(code, 1, out)
        self.assertIn("FAIL the listing does not hold the README's TL;DR", out)

    def test_a_listing_without_the_demo_address_fails(self):
        scratch, path, tldr = build_listing_dir()
        with scratch:
            with open(path, "w", encoding="utf-8") as handle:
                handle.write("Intro\n\n" + tldr.replace("https://demo.ocudocket.com/", "the demo") + "\n")
            code, out = run_listing(path)
        self.assertEqual(code, 1, out)
        self.assertIn("FAIL the listing does not hold the demo's address", out)
        self.assertIn("FAIL the listing does not hold the README's TL;DR", out)

    def test_a_left_marker_fails_with_its_line(self):
        for marker in ("[AFTER release]", "[CHECK the date]", "[Paste the text]", "[OWNER decides]", "[COUNT needed]", "[CONFIRM AT RELEASE]"):
            scratch, path, tldr = build_listing_dir("A line with %s in it.\n" % marker)
            with scratch:
                code, out = run_listing(path)
            self.assertEqual(code, 1, marker + out)
            # The intro line, a blank line, the TL;DR, a blank line, then the line with the marker.
            self.assertIn("FAIL line %d holds the marker %s" % (4 + tldr.count("\n") + 1, marker.split()[0].rstrip("]")), out)

    def test_two_markers_are_two_lines(self):
        scratch, path, _ = build_listing_dir("[AFTER x]\n[OWNER y]\n")
        with scratch:
            code, out = run_listing(path)
        self.assertEqual(code, 1)
        self.assertEqual(out.count("FAIL line"), 2, out)

    def test_a_usage_error_and_an_unreadable_file_exit_2(self):
        done = subprocess.run([sys.executable, "-I", LISTING_CHECK], capture_output=True, text=True, cwd=ROOT)
        self.assertEqual(done.returncode, 2)
        scratch = tempfile.TemporaryDirectory()
        with scratch:
            code, _ = run_listing(os.path.join(scratch.name, "missing.txt"))
        self.assertEqual(code, 2)


if __name__ == "__main__":
    unittest.main()
