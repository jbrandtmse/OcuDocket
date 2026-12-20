#!/usr/bin/env bash
# Tier 1, hermetic (Story 30.17): the README's "tested on" part and the install-time budget, pinned to the records of the hosted rehearsal.
#   1. docs/rehearsal/49778391326/ holds the four records of Story 30.15's run, byte for byte (sha256 pins), and nothing else.
#   2. docs/details/41-tested-on.md says, for each runner, what the records give: image and version, CPU kind, vCPUs, memory (decimal GB
#      to one decimal), the download size and time of the images, the install, the complete decision list and the reset (whole seconds,
#      half up), and the IPM times. Each time is written as `N min S s` or `S s` with S below 60, so ci/readme.py watches none. Every
#      number of the part is one the records give (besides the date, the run id, the image versions and the CPU names).
#   3. The IPM record's features equal the x64 Docker record's; the three install records say result pass and fails 0; every run id the
#      part names has a docs/rehearsal/<id>/ folder with records; the part is in docs/details and not in docs/readme (Story 30.19).
#   4. A sentence that names Apple Silicon, a Mac, a MacBook, macOS or an Apple M chip never says it is tested or clean, in any README
#      part, in docs/architecture.md or in docs/handoff/ocudocket-bmad-handoff.md (the other shipped prose, U-277), and the part
#      says the Mac is not a clean machine and is not listed as tested. No README part states a capacity figure (visitors, license
#      units, capacity or at once, with a number). The part holds no only, "first", undo, every KPI, TBD or review marker.
#   5. docs/architecture.md, "Install time": the eight bound rows (the weather stop counted twice, the installer's own production update
#      once) and row 2's label equal install.sh's nine-number formula and sum to its default wait; each
#      measured cell is computed from the records' stamps; install.sh's whole wait is set against the install tier's limit, read from
#      ci/install-tier/rehearsal.sh; the time outside the installer's stamps is said to fall before it began and after it was ready.
#      DW-821: the part names the three settings in which the rehearsal differed from a reader's run (the compose project, the weather
#      pin, the step list), pinned to the records, ci/install-tier/lib.sh and ci/bare-compose.yml, and never says "word for word".
#   6. Story 30.5 Part B: docs/rehearsal/50167149289/ holds the two install-readme records of the hosted release run (sha256 pins) and
#      nothing else; each says result pass, fails 0, the release list of steps (the install-readme job's list in ci.yml), and the guide
#      route and the four task checks passing; the part says that run installed a release tree of version 1.0.0 on both architectures,
#      names its two jobs and its records folder, names the two settings in which it differed from a reader's run as the rehearsal did,
#      gives the same kind of facts as above for each runner, and says nothing of Tableau (it was not installed on hosted CI).
#   7. docs/readme/10-install.md gives the range of the part's four install times: "the command took between <shortest> and
#      <longest> in four installs", each time written as in the part.
# Each rule also runs against mutated copies of the files and must fail there; a mutant whose change did nothing is a FAIL. No request is
# made; no container is started. Needs bash and python3 (3.9 or later).
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-tested-on.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cat > "$tmp/check.py" <<'PYEOF'
import hashlib
import json
import os
import re
import sys
from datetime import datetime, timedelta
from decimal import ROUND_HALF_UP, Decimal

root = sys.argv[1]
RUN = "49778391326"
RUN2 = "50167149289"
RELEASE_STEPS = "0 1 2a health-view 3 soft-goods back-test"
# The records as the artifact of the run held them (sha256), under the names they are committed with.
PINS = {
    "docker-ubuntu-24.04.json": "59635fd458799de707edc2d67b9b08d213c9be6c57c1569f777388ea8a3a5ce1",
    "docker-ubuntu-24.04-arm.json": "9a0151a85511059b0621a629f91fa41ec38b659fcc2c13ca095856866a9f037d",
    "ipm.json": "6112e232dfca848a599ddde7e853b5b035842625b1f44564df280ad09a8a62c6",
    "capacity.txt": "ba3154c3ff9ecb78fe067f613cc732c2684c53a4146dac64985baec764526246",
}
# The two install-readme records of the hosted release run, as the artifact of the run held them (sha256), under the names they are committed with.
PINS2 = {
    "docker-ubuntu-24.04.json": "4b5745d2387a53a22968f62f1c75bc5db09df56cb582fd567874e492e93fd8c6",
    "docker-ubuntu-24.04-arm.json": "c46d603d49d7e7de27fb4fab11fb9289b38609dbd24249962bc53c32fc9bd7b9",
}
# How the part writes each CPU model of the records.
CPU = {
    "Intel(R) Xeon(R) 6975P-C": "an Intel Xeon 6975P-C",
    "AMD EPYC 7763 64-Core Processor": "an AMD EPYC 7763",
    "Neoverse-N2": "a Neoverse-N2",
    "AMD EPYC 9V74 80-Core Processor": "an AMD EPYC 9V74",
    "Neoverse-V3": "a Neoverse-V3",
}
found = []


def bad(text):
    found.append(text)


def path(*parts):
    return os.path.join(root, *parts)


def read(*parts):
    try:
        with open(path(*parts), encoding="utf-8") as handle:
            return handle.read()
    except OSError:
        bad("%s is missing" % "/".join(parts))
        return ""


def whole(value):
    return int(Decimal(str(value)).quantize(Decimal(1), ROUND_HALF_UP))


def fmt_time(seconds):
    seconds = whole(seconds)
    if seconds >= 60:
        return "%d min %d s" % (seconds // 60, seconds % 60)
    return "%d s" % seconds


def gb(count):
    return str((Decimal(count) / Decimal(10 ** 9)).quantize(Decimal("0.1"), ROUND_HALF_UP))


def commas(number):
    return "{:,}".format(number)


def stamp(text):
    """Seconds since the epoch of a record's UTC stamp: `2026-12-16T10:49:22Z` or `2026-12-16 10:49:20.43`."""
    when = datetime.strptime(text[:19].replace("T", " "), "%Y-%m-%d %H:%M:%S")
    fraction = re.match(r"^[0-9T: -]{19}\.([0-9]+)", text)
    seconds = Decimal(int((when - datetime(1970, 1, 1)).total_seconds()))
    return seconds + (Decimal("0." + fraction.group(1)) if fraction else 0)


# ---- 1. the records
folder = path("docs", "rehearsal", RUN)
records = {}
if not os.path.isdir(folder):
    bad("docs/rehearsal/%s/ is missing" % RUN)
else:
    names = sorted(os.listdir(folder))
    if names != sorted(PINS):
        bad("docs/rehearsal/%s/ holds %s, not exactly %s" % (RUN, names, sorted(PINS)))
    for name, want in PINS.items():
        try:
            with open(os.path.join(folder, name), "rb") as handle:
                data = handle.read()
        except OSError:
            continue
        if hashlib.sha256(data).hexdigest() != want:
            bad("the record %s differs from the artifact (sha256)" % name)
        if name.endswith(".json"):
            try:
                records[name[:-5]] = json.loads(data.decode("utf-8"))
            except ValueError:
                bad("the record %s is not JSON" % name)

folder2 = path("docs", "rehearsal", RUN2)
records2 = {}
if not os.path.isdir(folder2):
    bad("docs/rehearsal/%s/ is missing" % RUN2)
else:
    names2 = sorted(os.listdir(folder2))
    if names2 != sorted(PINS2):
        bad("docs/rehearsal/%s/ holds %s, not exactly %s" % (RUN2, names2, sorted(PINS2)))
    for name, want in PINS2.items():
        try:
            with open(os.path.join(folder2, name), "rb") as handle:
                data2 = handle.read()
        except OSError:
            continue
        if hashlib.sha256(data2).hexdigest() != want:
            bad("the record %s of run %s differs from the artifact (sha256)" % (name, RUN2))
        try:
            records2[name[:-5]] = json.loads(data2.decode("utf-8"))
        except ValueError:
            bad("the record %s of run %s is not JSON" % (name, RUN2))
x64b = records2.get("docker-ubuntu-24.04")
armb = records2.get("docker-ubuntu-24.04-arm")
# The release list the run installed is the list this release switches on: the install-readme job's value in ci.yml.
workflow = read(".github", "workflows", "ci.yml")
job = workflow[workflow.find("\n  install-readme:"):] if "\n  install-readme:" in workflow else ""
listed = re.search(r'OCD_REHEARSAL_STEPS: "([^"]*)"', job)
if workflow and (not listed or listed.group(1) != RELEASE_STEPS):
    bad("ci.yml's install-readme job installs %r, not the release run's list %r" % (listed.group(1) if listed else None, RELEASE_STEPS))

x64 = records.get("docker-ubuntu-24.04")
arm = records.get("docker-ubuntu-24.04-arm")
ipm = records.get("ipm")
part = read("docs", "details", "41-tested-on.md")
arch_text = read("docs", "architecture.md")

# ---- 3. the records agree with each other
if x64 and ipm and x64.get("features") != ipm.get("features"):
    bad("the IPM record's features differ from the x64 Docker record's: %s" % sorted(set(x64.get("features", [])) ^ set(ipm.get("features", []))))
for label, record in (("docker-ubuntu-24.04", x64), ("docker-ubuntu-24.04-arm", arm), ("ipm", ipm)):
    if record and (record.get("result") != "pass" or record.get("fails") != 0):
        bad("the record %s does not say result pass and fails 0" % label)
    if record:
        for number in (1, 2, 3, 4):
            if not any(re.fullmatch(r"task %d check: .*every row matches" % number, row["text"]) and row["status"] == "PASS" for row in record["rows"]):
                bad("the record %s has no PASS row where task check %d matches every row" % (label, number))
for label, record in (("docker-ubuntu-24.04", x64), ("docker-ubuntu-24.04-arm", arm)):
    if record:
        if not any(row["status"] == "PASS" and "guide-route-clean.spec.ts passes" in row["text"] for row in record["rows"]):
            bad("the record %s has no PASS row for the guide route" % label)
        if not any(row["status"] == "PASS" and "api-next-expiring" in row["text"] and "is the lot task check 2 gives" in row["text"] for row in record["rows"]):
            bad("the record %s has no PASS row for the next-expiring lot" % label)
# Story 30.5 Part B: the release run's records say what the part says of them.
for label, record in (("run %s docker-ubuntu-24.04" % RUN2, x64b), ("run %s docker-ubuntu-24.04-arm" % RUN2, armb)):
    if record:
        if record.get("result") != "pass" or record.get("fails") != 0:
            bad("the record %s does not say result pass and fails 0" % label)
        if record.get("mode") != "docker" or record.get("steps") != RELEASE_STEPS:
            bad("the record %s does not say the docker install with the release list %r: %r" % (label, RELEASE_STEPS, record.get("steps")))
        if not str(record.get("steps_from", "")).startswith("OCD_REHEARSAL_STEPS, written into the tree's release/steps"):
            bad("the record %s does not say that the run set the step list" % label)
        if record.get("decision_list_complete") is not True:
            bad("the record %s does not say the decision list was complete" % label)
        for number in (1, 2, 3, 4):
            if not any(re.fullmatch(r"task %d check: .*every row matches" % number, row["text"]) and row["status"] == "PASS" for row in record["rows"]):
                bad("the record %s has no PASS row where task check %d matches every row" % (label, number))
        if not any(row["status"] == "PASS" and "guide-route-clean.spec.ts passes" in row["text"] for row in record["rows"]):
            bad("the record %s has no PASS row for the guide route" % label)
        if not any(row["status"] == "PASS" and "api-next-expiring" in row["text"] and "is the lot task check 2 gives" in row["text"] for row in record["rows"]):
            bad("the record %s has no PASS row for the next-expiring lot" % label)
        if not re.fullmatch(r"https?://[A-Za-z0-9.-]*\.invalid", str(record.get("weather_source", ""))):
            bad("the record %s does not pin the weather source to an address that cannot exist" % label)
# DW-821: the part names two differences from a reader's run; each is true only if the records and the script say it.
for label, record in (("docker-ubuntu-24.04", x64), ("docker-ubuntu-24.04-arm", arm)):
    if record:
        weather = str(record.get("weather_source", ""))
        if not re.fullmatch(r"https?://[A-Za-z0-9.-]*\.invalid", weather):
            bad("the record %s does not pin the weather source to an address that cannot exist: %r" % (label, weather))
for label, record in (("docker-ubuntu-24.04", x64), ("docker-ubuntu-24.04-arm", arm), ("ipm", ipm)):
    if record and not str(record.get("steps_from", "")).startswith("OCD_REHEARSAL_STEPS, written into the tree's release/steps"):
        bad("the record %s does not say that the rehearsal set the step list: %r" % (label, record.get("steps_from")))
bare = read("ci", "bare-compose.yml")
if bare and not re.search(r"OCUDOCKET_WEATHER_SOURCE:\s*https?://[A-Za-z0-9.-]*\.invalid\s*$", bare, re.M):
    bad("ci/bare-compose.yml does not pin the weather source of the IPM run to an address that cannot exist")
lib = read("ci", "install-tier", "lib.sh")
if lib and not (re.search(r"printf 'COMPOSE_PROJECT_NAME=[^']*' ", lib) and re.search(r"OCUDOCKET_WEATHER" r"_SOURCE=https://weather-source\.invalid", lib)):
    bad("ci/install-tier/lib.sh's tree_env no longer writes the compose project name and the weather pin the part names")
if "word for word" in part:
    bad("the part says the install ran word for word, and the records show settings that differ")
if ipm and not (ipm.get("ipm_ready_reached") is True and ipm.get("decision_list_complete") is True and ipm.get("decision_list_from") == "IsReady() printed 1"):
    bad("the IPM record does not say that IsReady() printed 1 and the decision list was complete after it")

# ---- 2. the part
allowed = set()


def number_parts(text):
    allowed.update(re.findall(r"[0-9]+(?:\.[0-9]+)?", text))


def runner_sentences(record):
    run = record["runner"]
    cpu = CPU.get(run["cpu_model"])
    if cpu is None:
        bad("the record's CPU model %r has no written name in this test" % run["cpu_model"])
        cpu = "?"
    memory = gb(run["memory_bytes"])
    text = "The runner image %s, version %s, with %s, %d vCPUs and %s GB of memory." % (run["ImageOS"], run["ImageVersion"], cpu, run["vcpus"], memory)
    return text, cpu


expected = []
if x64 and arm and ipm:
    date = datetime.strptime(x64["budget"]["first_install_begins"][:10], "%Y-%m-%d")
    expected.append("a rehearsal ran this README's install commands as written on clean GitHub-hosted runners, on %s %d, %d (run %s)." % (date.strftime("%B"), date.day, date.year, RUN))
    expected.append("Three settings differed from a reader's run: `.env` named the Docker Compose project, the live weather feed was pointed at an address that does not exist, so no call reached the US National Weather Service, and the rehearsal set the list of steps that `release/steps` holds in its copy of the release tree.")
    expected.append("[`docs/rehearsal/%s/`](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/%s/)" % (RUN, RUN))
    for label, record in (("**Linux on x86_64.**", x64), ("**Linux on aarch64 (arm64).**", arm)):
        if record["runner"]["uname_m"] not in label:
            bad("the runner of a Docker record is %s, not the one the part names" % record["runner"]["uname_m"])
        runner_text, _ = runner_sentences(record)
        pulls = record["images"]
        if len(pulls) != 2:
            bad("a Docker record holds %d images, not 2" % len(pulls))
        size = gb(sum(i["download_bytes"] for i in pulls))
        pulled = fmt_time(sum(i["pull_seconds"] for i in pulls))
        install = fmt_time(record["install_seconds"])
        listed = fmt_time(record["decision_list_seconds"])
        reset = fmt_time(record["reset_seconds"])
        expected.append("- %s %s Downloading the two images, %s GB, took %s. With the images present, `./install.sh` took %s, and the decision list was complete %s after the command started. `./reset.sh` gave a usable screen again in %s." % (label, runner_text, size, pulled, install, listed, reset))
    ipm_text, _ = runner_sentences(ipm)
    ipm_text = ipm_text.replace("The runner image", "on the runner image", 1)
    expected.append("- **IPM, on x86_64.** A clean instance of the required image, %s Counted from the start of the two IPM steps above, they returned after %s, and `IsReady()` printed 1 after %s, with the decision list complete." % (ipm_text, fmt_time(ipm["ipm_install_seconds"]), fmt_time(ipm["ipm_ready_seconds"])))
    expected.append("On each runner the four task checks matched this README's figures.")
    expected.append("On the two Docker runners the guide's route through Approve, the decision log and the four task checks to its finish passed, and the README's next-expiring lot command gave the lot that task check 2 gives.")
    expected.append("During development OcuDocket was also installed on a Mac with Apple Silicon. That Mac is not a clean machine, and it is not listed here as tested.")
    expected.append("## Tested on")
    if x64b and armb:
        day2 = datetime.strptime(x64b["budget"]["first_install_begins"][:10], "%Y-%m-%d")
        if armb["budget"]["first_install_begins"][:10] != x64b["budget"]["first_install_begins"][:10]:
            bad("the two records of run %s are of different days" % RUN2)
        expected.append("Release run %s, on %s %d, %d, installed a release tree of version 1.0.0, with the steps this release switches on, by this README's install commands on clean GitHub-hosted runners: Linux on x86_64 and Linux on aarch64 (arm64). Both install jobs passed. Its records are in [`docs/rehearsal/%s/`](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/%s/)." % (RUN2, day2.strftime("%B"), day2.day, day2.year, RUN2, RUN2))
        expected.append("The jobs were `install-readme (ubuntu-24.04)` and `install-readme (ubuntu-24.04-arm)`. As in the rehearsal, `.env` named the Docker Compose project, and the live weather feed was pointed at an address that does not exist, so no call reached the US National Weather Service.")
        for label, record in (("**Linux on x86_64, release run.**", x64b), ("**Linux on aarch64 (arm64), release run.**", armb)):
            if record["runner"]["uname_m"] not in label:
                bad("the runner of a release run record is %s, not the one the part names" % record["runner"]["uname_m"])
            runner_text, _ = runner_sentences(record)
            pulls = record["images"]
            if len(pulls) != 2:
                bad("a release run record holds %d images, not 2" % len(pulls))
            expected.append("- %s %s Downloading the two images, %s GB, took %s. With the images present, `./install.sh` took %s, and the decision list was complete %s after the command started. `./reset.sh` gave a usable screen again in %s." % (label, runner_text, gb(sum(i["download_bytes"] for i in pulls)), fmt_time(sum(i["pull_seconds"] for i in pulls)), fmt_time(record["install_seconds"]), fmt_time(record["decision_list_seconds"]), fmt_time(record["reset_seconds"])))
        expected.append("On both of these runners the four task checks matched this README's figures, the guide's route through Approve, the decision log and the four task checks to its finish passed, and the README's next-expiring lot command gave the lot that task check 2 gives.")
    for text in expected:
        number_parts(text)
    flat = re.sub(r"\s+", " ", part)
    for text in expected:
        if text not in flat:
            bad("the part lacks: %s" % text)

    # Every number of the part is one the records give.
    rest = flat
    rest = re.sub(r"install-readme \(ubuntu-24\.04(?:-arm)?\)", " ", rest)
    rest = re.sub(r"\b[0-9]{8}\.[0-9]+\.[0-9]+\b", " ", rest)
    rest = re.sub(r"\b[0-9]{9,}\b", " ", rest)
    for written in CPU.values():
        rest = rest.replace(written[written.index(" ") + 1:], " ")
    rest = re.sub(r"\b[A-Za-z][A-Za-z0-9_-]*[0-9][A-Za-z0-9_-]*\b", " ", rest)
    rest = re.sub(r"December [0-9]+, [0-9]+", " ", rest)
    rest = re.sub(r"steps 5 to 8|task check 2|printed 1", " ", rest)
    for number in re.findall(r"[0-9]+(?:\.[0-9]+)?", rest):
        if number not in allowed:
            bad("the part has a number the records do not give: %s" % number)

    # A time is `N min S s` or `S s` with S below 60.
    minutes = re.findall(r"([0-9]+) min ([0-9]+) s\b", flat)
    for _, seconds in minutes:
        if int(seconds) >= 60:
            bad("a time in the part has %s s after the minutes" % seconds)
    bare = re.sub(r"[0-9]+ min [0-9]+ s\b", " ", flat)
    for seconds in re.findall(r"\b([0-9]+) (?:s|seconds?)\b", bare):
        if int(seconds) >= 60:
            bad("the part writes %s s: a time of 60 s or more is written as N min S s" % seconds)

    # Every run id the part names has a records folder.
    ids = set(re.findall(r"\b[0-9]{9,}\b", part))
    if RUN not in ids:
        bad("the part does not name the run %s" % RUN)
    if RUN2 not in ids:
        bad("the part does not name the run %s" % RUN2)
    if re.search(r"tableau", part, re.I):
        bad("the part names Tableau: its install was not checked on hosted CI")
    for run_id in ids:
        records_folder = path("docs", "rehearsal", run_id)
        if not (os.path.isdir(records_folder) and any(name.endswith(".json") for name in os.listdir(records_folder))):
            bad("the part names run %s, which has no records folder" % run_id)

# ---- the part's place and public rules
def md_names(folder):
    return sorted(n for n in os.listdir(path("docs", folder)) if n.endswith(".md")) if os.path.isdir(path("docs", folder)) else []


readme_names = md_names("readme")
details_names = md_names("details")
if "41-tested-on.md" not in details_names:
    bad("docs/details/41-tested-on.md is missing")
if "41-tested-on.md" in readme_names:
    bad("41-tested-on.md is in docs/readme: it belongs in docs/details")
if re.search(r"\bonly\b", re.sub(r"read-only", "", part), re.I):
    bad("the part says only")
if re.search(r"\b(?:the|a|is|was) first\b", part, re.I):
    bad("the part says first")
for word, label in ((r"undo", "undo"), (r"every KPI", "every KPI"), (r"\bTBD\b", "TBD"), (r"\[(?:AFTER|CHECK|OWNER)", "a review marker")):
    if re.search(word, part, re.I):
        bad("the part says %s" % label)
if part and not part.startswith("## Tested on\n"):
    bad("the part does not start with its heading")

# ---- 4. Apple Silicon, and no capacity claim, in any README part
APPLE_SENTENCE = "That Mac is not a clean machine, and it is not listed here as tested."
for folder, name in [("readme", n) for n in readme_names] + [("details", n) for n in details_names]:
    body = read("docs", folder, name)
    for sentence in re.split(r"(?<=[.!?])\s+", re.sub(r"\s+", " ", body)):
        if re.search(r"Apple Silicon|\bApple M[0-9]|\bMac(?:s|Book\w*)?\b|\bmacOS\b", sentence) and re.search(r"tested|clean", sentence, re.I) and sentence != APPLE_SENTENCE:
            bad("%s: a sentence calls a Mac tested or clean: %s" % (name, sentence[:80]))
        if re.search(r"visitors|license units?|capacity|at once", sentence, re.I) and re.search(r"[0-9]", sentence):
            bad("%s: a sentence states a capacity figure: %s" % (name, sentence[:80]))
for other in (("docs", "architecture.md"), ("docs", "handoff", "ocudocket-bmad-handoff.md")):
    for sentence in re.split(r"(?<=[.!?])\s+", re.sub(r"\s+", " ", read(*other))):
        if re.search(r"Apple Silicon|\bApple M[0-9]|\bMac(?:s|Book\w*)?\b|\bmacOS\b", sentence) and re.search(r"tested|clean", sentence, re.I):
            bad("%s: a sentence calls a Mac tested or clean: %s" % ("/".join(other), sentence[:80]))
if part and not re.search(r"Apple Silicon[^\n]*\n?[^\n]*not a clean machine", part):
    bad("the part does not say the Apple Silicon Mac is not a clean machine")

# ---- 5. the install-time budget
terms = []
item_wait = update_wait = item_count = stop_wait = None
install_default = None
try:
    with open(path("install.sh"), encoding="utf-8") as handle:
        install = handle.read()
    comment = " ".join(line[1:].strip() for line in install.splitlines() if line.startswith("#"))
    match = re.search(r"([0-9]+) \+ 2 x \(([0-9]+) \+ ([0-9]+)\) x ([0-9]+) \+ 2 x ([0-9]+) \+ ([0-9]+) \+ 2 x ([0-9]+) \+ ([0-9]+) \+ ([0-9]+)\.", comment)
    if not match:
        bad("install.sh does not give the sum of its waits in its header")
    else:
        a, b, u, c, d, r, e, f, g = (int(x) for x in match.groups())
        terms = [a, 2 * (b + u) * c, 2 * d, r, 2 * e, f, g]
        item_wait, update_wait, item_count, stop_wait = b, u, c, d
    match = re.search(r"max_wait=\$\(secs_of OCUDOCKET_INSTALL_WAIT ([0-9]+)\)", install)
    install_default = int(match.group(1)) if match else None
except OSError:
    bad("install.sh is missing")
if terms and install_default != sum(terms):
    bad("install.sh's default wait %s is not the sum of its terms %d" % (install_default, sum(terms)))
# The install tier's limit for the decision list: the target the rehearsal checks its record against.
tier = re.search(r'rec within "\$record" decision_list_seconds ([0-9]+);', read("ci", "install-tier", "rehearsal.sh"))
tier_limit = int(tier.group(1)) if tier else None
if tier_limit is None:
    bad("ci/install-tier/rehearsal.sh does not give the install tier's limit for the decision list")

section = ""
match = re.search(r"^## Install time\n(.*?)(?=^## |\Z)", arch_text, re.S | re.M)
if not match:
    bad("docs/architecture.md has no section ## Install time")
else:
    section = match.group(1)
rows = [[cell.strip() for cell in line.strip().strip("|").split("|")] for line in section.splitlines() if line.startswith("|")]
if rows and rows[0] != ["Wait", "Bound", "x86_64", "aarch64"]:
    bad("the Install time table's header is %s" % rows[0])
data = [row for row in rows[2:]]
if section and len(data) != 8:
    bad("the Install time table has %d rows, not 8" % len(data))
WORDS = {1: "One", 2: "Two", 3: "Three", 4: "Four", 5: "Five", 6: "Six", 7: "Seven", 8: "Eight", 9: "Nine"}
if x64 and arm and terms and len(data) == 8:
    cells = []
    for record in (x64, arm):
        budget = record["budget"]
        begin = stamp(budget["first_install_begins"])
        capture = stamp(budget["installed_capture_requested"])
        ready = stamp(budget["ready"])
        starts = [stamp(item["time"]) for item in budget["item_starts"] if item["text"].startswith("ConfigItem 'OcuDocket ") and stamp(item["time"]) > begin]
        if not starts:
            bad("a record has no OcuDocket item start after the install began")
            continue
        first = min(starts)
        cells.append({"A": whole(first - begin), "BCD": whole(capture - first), "E": whole(ready - capture), "T": whole(ready - begin), "before": record["install_seconds"] - whole(ready - begin)})
    if len(cells) == 2:
        for cell in cells:
            if cell["A"] + cell["BCD"] + cell["E"] != cell["T"]:
                bad("the rounded spans %s do not add to the total" % cell)
        want = [
            ("package load", "300 s", "%d s" % cells[0]["A"], "%d s" % cells[1]["A"]),
            ("%s item starts, 2 x (%d s + %d s) each" % (WORDS.get(item_count, str(item_count)), item_wait, update_wait), "%s s" % commas(terms[1]), "%d s for these five rows together" % cells[0]["BCD"], "%d s together" % cells[1]["BCD"]),
            ("weather item's stop, 2 x %d s" % stop_wait, "%s s" % commas(terms[2]), "(above)", "(above)"),
            ("own production update", "%s s" % commas(terms[3]), "(above)", "(above)"),
            ("install-time commands", "%s s" % commas(terms[4]), "(above)", "(above)"),
            ("every candidate is listed", "%s s" % commas(terms[5]), "(above)", "(above)"),
            ("capture restart", "%s s" % commas(terms[6]), "%d s" % cells[0]["E"], "%d s" % cells[1]["E"]),
            ("All the installer's waits", "%s s" % commas(sum(terms)), "%d s" % cells[0]["T"], "%d s" % cells[1]["T"]),
        ]
        want[0] = ("package load", "%s s" % commas(terms[0]), want[0][2], want[0][3])
        for index, (label, bound, first_cell, second_cell) in enumerate(want):
            row = data[index]
            if len(row) != 4:
                bad("row %d of the Install time table has %d cells" % (index + 1, len(row)))
                continue
            if label and label not in row[0]:
                bad("row %d of the Install time table lacks %r in its label" % (index + 1, label))
            if row[1] != bound:
                bad("row %d of the Install time table: the bound is %s, install.sh's term is %s" % (index + 1, row[1], bound))
            if row[2] != first_cell or row[3] != second_cell:
                bad("row %d of the Install time table: the measured cells are %s and %s, the records give %s and %s" % (index + 1, row[2], row[3], first_cell, second_cell))
        ready_step = [re.search(r"answered after ([0-9]+) s", record["language_step"]) for record in (x64, arm)]
        if not all(ready_step) or ready_step[0].group(1) != ready_step[1].group(1):
            bad("the records do not give one answer time for the language server")
        elif "Ready answered after %s s" % ready_step[0].group(1) not in data[0][0]:
            bad("the first row does not say that Ready answered after %s s" % ready_step[0].group(1))
        flat_section = re.sub(r"\s+", " ", section)
        day = datetime.strptime(x64["budget"]["first_install_begins"][:10], "%Y-%m-%d")
        run_day = "%s %d, %d" % (day.strftime("%B"), day.day, day.year)
        for text in (
            "`./install.sh` took %d s on x86_64 and %d s on aarch64 in all" % (x64["install_seconds"], arm["install_seconds"]),
            "The installer's whole wait is %s s" % commas(sum(terms)),
            "The install tier's limit for the decision list is %s s" % commas(tier_limit or 0),
            "%s s and %s s after the command started" % (whole(x64["decision_list_seconds"]), whole(arm["decision_list_seconds"])),
            "The other %d s and %d s fall outside the installer's stamps: before it began (the image build, the container's creation and the instance's start) and after it was ready, until `./install.sh` returned." % (cells[0]["before"], cells[1]["before"]),
            "run %s, %s, with the records in `docs/rehearsal/%s/`" % (RUN, run_day, RUN),
        ):
            if text not in flat_section:
                bad("the Install time section lacks: %s" % text)
        if re.search(r"passed before the installer began", flat_section):
            bad("the Install time section says the time outside the installer's stamps all passed before it began")

# ---- 7. the install part's range of install times is the range of the part's own install times
install_part = read("docs", "readme", "10-install.md")
seconds = [int(m or 0) * 60 + int(sec) for m, sec in re.findall(r"With the images present, `\./install\.sh` took (?:([0-9]+) min )?([0-9]+) s", part)]
if len(seconds) != 4:
    bad("the part gives %d install times, not the four the install part counts" % len(seconds))
else:
    range_text = "the command took between %s and %s in four installs" % (fmt_time(min(seconds)), fmt_time(max(seconds)))
    if range_text not in re.sub(r"\s+", " ", install_part):
        bad("the install part lacks: %s" % range_text)

for line in found:
    print("FAIL " + line)
sys.exit(1 if found else 0)
PYEOF

# ---- the real tree
python3 -I "$tmp/check.py" "$root" > "$tmp/real.out" 2>&1
rc=$?
if [ "$rc" -eq 0 ]; then
  pass "the records, the part and the Install time table agree"
else
  fail "the tree does not pass: $(head -n 12 "$tmp/real.out" | tr '\n' ';')"
fi

# ---- the mutants: a copy of the files each, one change each, and the check must fail
copy_tree() {
  local dest=$1
  mkdir -p "$dest/docs"
  cp -R "$root/docs/readme" "$dest/docs/readme" 2> /dev/null
  cp -R "$root/docs/details" "$dest/docs/details" 2> /dev/null
  cp -R "$root/docs/rehearsal" "$dest/docs/rehearsal" 2> /dev/null
  cp "$root/docs/architecture.md" "$dest/docs/architecture.md" 2> /dev/null
  mkdir -p "$dest/docs/handoff" && cp "$root/docs/handoff/ocudocket-bmad-handoff.md" "$dest/docs/handoff/ocudocket-bmad-handoff.md" 2> /dev/null
  cp "$root/install.sh" "$dest/install.sh" 2> /dev/null
  mkdir -p "$dest/ci/install-tier" && cp "$root/ci/install-tier/lib.sh" "$dest/ci/install-tier/lib.sh" 2> /dev/null
  cp "$root/ci/install-tier/rehearsal.sh" "$dest/ci/install-tier/rehearsal.sh" 2> /dev/null
  cp "$root/ci/bare-compose.yml" "$dest/ci/bare-compose.yml" 2> /dev/null
  mkdir -p "$dest/.github/workflows" && cp "$root/.github/workflows/ci.yml" "$dest/.github/workflows/ci.yml" 2> /dev/null
}

# mutant <name> <file under the copy> <old text> <new text> [<text the output must hold>]: a change that finds nothing is a FAIL.
n=0
mutant() {
  local name=$1 file=$2 old=$3 new=$4 want=${5:-} dest out
  n=$((n + 1))
  dest="$tmp/m$n"
  copy_tree "$dest"
  if ! python3 -I - "$dest/$file" "$old" "$new" << 'PYEOF'; then
import sys
path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
if old not in text:
    sys.exit(1)
open(path, "w", encoding="utf-8").write(text.replace(old, new, 1))
PYEOF
    fail "mutant $name: the change found nothing in $file"
    return
  fi
  out=$(python3 -I "$tmp/check.py" "$dest" 2>&1)
  if [ "$?" -eq 0 ]; then
    fail "mutant $name: the check stayed green"
  elif [ -n "$want" ] && ! printf '%s\n' "$out" | grep -qF -- "$want"; then
    fail "mutant $name: red, but the output lacks '$want': $(printf '%s' "$out" | head -n 3 | tr '\n' ';')"
  else
    pass "mutant $name: red"
  fi
}

part=docs/details/41-tested-on.md
arch=docs/architecture.md
mutant "a records byte changed" "docs/rehearsal/49778391326/docker-ubuntu-24.04.json" '"vcpus": 2' '"vcpus": 3' "differs from the artifact"
mutant "a changed second" "$part" "2 min 38 s" "2 min 37 s" "the part lacks"
mutant "an install range that left the records" "docs/readme/10-install.md" "3 min 7 s" "2 min 7 s" "the install part lacks"
mutant "an install range of three installs" "docs/readme/10-install.md" "in four installs" "in three installs" "the install part lacks"
mutant "a bare 158 s" "$part" "2 min 38 s" "158 s" "written as N min S s"
mutant "a dropped arm64 bullet" "$part" "- **Linux on aarch64 (arm64).**" "- **Linux on something.**" "the part lacks"
mutant "an extra figure" "$part" "gave a usable screen again in 15 s." "gave a usable screen again in 15 s, 42 times." "a number the records do not give: 42"
mutant "Apple Silicon tested" "$part" "That Mac is not a clean machine, and it is not listed here as tested." "That Mac is tested." "calls a Mac tested or clean"
mutant "Apple Silicon tested after a not" "$part" "That Mac is not a clean machine, and it is not listed here as tested." "That Mac is not old, and it is tested." "calls a Mac tested or clean"
mutant "Apple Silicon clean" "$part" "That Mac is not a clean machine" "That Mac is a clean machine" "the part lacks"
mutant "unequal features" "docs/rehearsal/49778391326/ipm.json" '"status",' '"state",' "features differ"
mutant "a run id with no folder" "$part" "(run 49778391326)" "(run 49778391327)" "has no records folder"
mutant "a capacity claim" "$part" "## Tested on" "## Tested on

Up to 40 visitors at once were served." "a capacity figure"
mutant "the records link made relative again" "$part" "](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/49778391326/)" "](docs/rehearsal/49778391326/)" "the part lacks"
mutant "word for word again" "$part" "install commands as written" "install word for word" "the part lacks"
mutant "the weather difference dropped" "$part" 'Three settings differed from a reader'"'"'s run: `.env` named the Docker Compose project, the live weather feed was pointed at an address that does not exist, so no call reached the US National Weather Service, and' 'One setting differed from a reader'"'"'s run: `.env` named the Docker Compose project, and' "the part lacks"
mutant "the IPM weather pin gone" "ci/bare-compose.yml" "https://weather-source.invalid" "https://weather-source.example.com" "ci/bare-compose.yml does not pin"
mutant "tree_env without the weather pin" "ci/install-tier/lib.sh" "OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid" "OCUDOCKET_WEATHER_SOURCE=" "no longer writes the compose project name"
mutant "an only" "$part" "Before release," "Before release only," "says only"
mutant "word for word added" "$part" "(https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/49778391326/)." "(https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/49778391326/). It ran word for word." "says the install ran word for word"
mutant "a first" "$part" "Before release, a rehearsal" "Before release, the first rehearsal" "says first"
mutant "an undo" "$part" "Before release," "Before release, with no undo," "says undo"
mutant "an every KPI" "$part" "matched this README's figures." "matched every KPI of this README." "says every KPI"
mutant "a TBD" "$part" "## Tested on" "## Tested on TBD" "says TBD"
mutant "a changed heading" "$part" "## Tested on" "## Tested" "does not start with its heading"
mutant "60 s after the minutes" "$part" "2 min 38 s" "1 min 98 s" "98 s after the minutes"
mutant "Apple Silicon tested in architecture.md" "$arch" "## " "Tested on a MacBook Pro with Apple Silicon.

## " "calls a Mac tested or clean"
mutant "Apple Silicon clean in the handoff document" "docs/handoff/ocudocket-bmad-handoff.md" "published for Apple Silicon and Intel" "published for Apple Silicon and Intel, and the Apple Silicon Mac is a clean machine" "calls a Mac tested or clean"
mutant "a MacBook tested" "$part" "it is not listed here as tested." "it is not listed here as tested. A MacBook Pro was tested." "calls a Mac tested or clean"
mutant "a weather source outside .invalid" "docs/rehearsal/49778391326/docker-ubuntu-24.04.json" '"weather_source": "https://weather-source.invalid"' '"weather_source": "https://weather.example.com"' "does not pin the weather source"
mutant "a step list from the tree" "docs/rehearsal/49778391326/ipm.json" '"steps_from": "OCD_REHEARSAL_STEPS' '"steps_from": "the tree' "does not say that the rehearsal set the step list"
mutant "IPM ready not reached" "docs/rehearsal/49778391326/ipm.json" '"ipm_ready_reached": true' '"ipm_ready_reached": false' "does not say that IsReady() printed 1"
mutant "a record that failed" "docs/rehearsal/49778391326/docker-ubuntu-24.04-arm.json" '"result": "pass"' '"result": "fail"' "does not say result pass and fails 0"
mutant "a changed budget measurement" "$arch" "| 11 s | 15 s |" "| 12 s | 15 s |" "the records give"
mutant "a swapped row label" "$arch" "| The capture restart |" "| The reboot |" "lacks 'capture restart'"
mutant "a changed bound" "$arch" "| 120 s | 11 s |" "| 130 s | 11 s |" "the bound is"
mutant "a changed weather stop bound" "$arch" "| 480 s |" "| 240 s |" "the bound is"
mutant "a changed install.sh default" "install.sh" "OCUDOCKET_INSTALL_WAIT 4402" "OCUDOCKET_INSTALL_WAIT 4403" "default wait"
mutant "a dropped tier limit sentence" "$arch" "The install tier's limit for the decision list is 300 s" "The limit is 300 s" "the Install time section lacks"
mutant "a changed tier limit" "ci/install-tier/rehearsal.sh" "decision_list_seconds 300;" "decision_list_seconds 360;" "limit for the decision list is 360 s"
mutant "the outside time said to pass before the installer" "$arch" "The other 32 s and 33 s fall outside the installer's stamps: before it began (the image build, the container's creation and the instance's start) and after it was ready, until \`./install.sh\` returned." "Of the 158 s and 163 s, 32 s and 33 s passed before the installer began: container creation and the instance's start." "all passed before it began"
mutant "a changed run date" "$arch" "run 49778391326, December 16, 2026," "run 49778391326, December 17, 2026," "the Install time section lacks: run 49778391326, December 16, 2026"
mutant "a row 2 label off install.sh" "$arch" "| Five item starts, 2 x (60 s + 80 s) each |" "| Five item starts, 3 x 40 s each |" "lacks 'Five item starts, 2 x (60 s + 80 s) each'"

# Story 30.5 Part B: the release run's records and the paragraph that names them.
rr=docs/rehearsal/50167149289
mutant "a release run records byte changed" "$rr/docker-ubuntu-24.04.json" '"vcpus": 2' '"vcpus": 3' "of run 50167149289 differs from the artifact"
mutant "a release run arm record failed" "$rr/docker-ubuntu-24.04-arm.json" '"result": "pass"' '"result": "fail"' "does not say result pass and fails 0"
mutant "a release run record with another step list" "$rr/docker-ubuntu-24.04.json" '"steps": "0 1 2a health-view 3 soft-goods back-test"' '"steps": "0"' "does not say the docker install with the release list"
mutant "a release run record without its guide route" "$rr/docker-ubuntu-24.04-arm.json" "guide-route-clean.spec.ts passes" "guide-route.spec.ts passes" "has no PASS row for the guide route"
mutant "the release run named wrongly" "$part" "Release run 50167149289, on" "Release run 50167149288, on" "the part lacks"
mutant "the release run's date changed" "$part" "Release run 50167149289, on December 17, 2026," "Release run 50167149289, on December 16, 2026," "the part lacks"
mutant "one install job passed" "$part" "Both install jobs passed." "One install job passed." "the part lacks"
mutant "the release run's records link made relative" "$part" "](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/50167149289/)" "](docs/rehearsal/50167149289/)" "the part lacks"
mutant "the release run's job names changed" "$part" "\`install-readme (ubuntu-24.04-arm)\`" "\`install (ubuntu-24.04-arm)\`" "the part lacks"
mutant "a changed second of the release run" "$part" "3 min 7 s" "3 min 6 s" "the part lacks"
mutant "a bare second count of the release run" "$part" "2 min 18 s" "138 s" "written as N min S s"
mutant "a dropped release run arm64 bullet" "$part" "- **Linux on aarch64 (arm64), release run.**" "- **Linux on something, release run.**" "the part lacks"
mutant "an extra figure of the release run" "$part" "gave a usable screen again in 13 s." "gave a usable screen again in 13 s, 77 times." "a number the records do not give: 77"
mutant "Tableau named" "$part" "Both install jobs passed." "Both install jobs passed, and the Tableau install too." "the part names Tableau"
mutant "the task checks of the release run dropped" "$part" "On both of these runners the four task checks matched" "On both of these runners the task checks matched" "the part lacks"
mutant "the release run's id dropped from its sentence" "$part" "Release run 50167149289," "Release run," "the part lacks"
mutant "a release run record's step list from the tree" "$rr/docker-ubuntu-24.04.json" '"steps_from": "OCD_REHEARSAL_STEPS' '"steps_from": "the tree' "does not say that the run set the step list"
mutant "a release run record whose list was not complete" "$rr/docker-ubuntu-24.04-arm.json" '"decision_list_complete": true' '"decision_list_complete": false' "does not say the decision list was complete"
mutant "a release run record with a task check that differs" "$rr/docker-ubuntu-24.04.json" "task 3 check: 4 rows, compared, every row matches" "task 3 check: 4 rows, compared, a row differs" "where task check 3 matches every row"
mutant "a release run record without its next-expiring lot" "$rr/docker-ubuntu-24.04-arm.json" "is the lot task check 2 gives" "is a lot" "has no PASS row for the next-expiring lot"
mutant "a release run record with a weather source outside .invalid" "$rr/docker-ubuntu-24.04.json" '"weather_source": "https://weather-source.invalid"' '"weather_source": "https://weather.example.com"' "does not pin the weather source to an address that cannot exist"
mutant "the release list of ci.yml changed" ".github/workflows/ci.yml" 'OCD_REHEARSAL_STEPS: "0 1 2a health-view 3 soft-goods back-test"' 'OCD_REHEARSAL_STEPS: "0 1 2a health-view 3 soft-goods"' "not the release run's list"
mutant "the release run's differences dropped" "$part" " As in the rehearsal, \`.env\` named the Docker Compose project, and the live weather feed was pointed at an address that does not exist, so no call reached the US National Weather Service." "" "the part lacks"

# The part's place is decided by its folder: moved out of docs/details it is missing there, and copied into docs/readme it is a part of the README.
mutant_move() {
  local name=$1 command=$2 want=$3 dest out
  n=$((n + 1))
  dest="$tmp/m$n"
  copy_tree "$dest"
  if ! (cd "$dest" && eval "$command") 2> /dev/null; then
    fail "mutant $name: the change did nothing"
    return
  fi
  out=$(python3 -I "$tmp/check.py" "$dest" 2>&1)
  if [ "$?" -ne 0 ] && printf '%s\n' "$out" | grep -qF -- "$want"; then pass "mutant $name: red"; else fail "mutant $name: the check stayed green or lacks '$want'"; fi
}
mutant_move "a part missing" "mv docs/details/41-tested-on.md docs/details/46-tested-on.md" "docs/details/41-tested-on.md is missing"
mutant_move "a file added to the release run's records folder" "cp docs/rehearsal/50167149289/docker-ubuntu-24.04.json docs/rehearsal/50167149289/ipm.json" "docs/rehearsal/50167149289/ holds"
mutant_move "the release run's records folder missing" "mv docs/rehearsal/50167149289 docs/rehearsal/50167149288" "docs/rehearsal/50167149289/ is missing"
mutant_move "a part moved back to docs/readme" "cp docs/details/41-tested-on.md docs/readme/41-tested-on.md" "41-tested-on.md is in docs/readme"

echo "failed=$fails"
[ "$fails" -eq 0 ]
