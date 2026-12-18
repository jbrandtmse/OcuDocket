#!/usr/bin/env bash
# Tier 1, hermetic (Story 1.9, AC 7; Story 1.10, last AC; Story 1.11, last AC; Story 1.4, last AC; Story 1.7, E-112 and E-113; Story 1.8, E-114; Story 1.17, E-115 to E-117; Story 1.16, E-118; Story 1.13, E-119 to E-123; Story 1.14, E-124; Story 1.15, E-125, E-126 and section 6; Story 2.1, E-127, E-128 and DW-63; Story 2.2, E-129; Story 2.3, E-130): the architecture addendum holds the rows E-89 to E-95 of the dataset load
# and the IPM install, the rows E-96 to E-100 of the Python packages, the rows E-101 to E-108 of the product adapter, the rows E-109 to E-114 of the screen and the rows E-115 to E-117 of the change item, and section 3 is updated. Pins, against the repository's addendum and data/supplied/manifest.json:
#   - the rows E-89 to E-95 are table rows of section 2, once each, in order, right after E-88, and no row number repeats;
#   - each of the six facts the story's tasks list is there: the loaded case (E-89), the refused install inside IPM's
#     transaction with its `rows_after_refusal` counts and the copied folder (E-90), where the copied data lands (E-91),
#     whether `LoadData` loads a `bom.csv` (E-92), whether an invoked step's `Write` reaches the session (E-93) and the clean
#     IPM time (E-94);
#   - the numbers the rows quote agree with the committed manifest: the main tables' rows (30,899), the bill of materials (39),
#     the 10 checks before `SC_Data.SalesOrder` and its count against the altered one, and the 19 files of the folder;
#   - section 3 no longer carries the line that the story superseded.
#   - the rows E-96 to E-100 follow E-95 once each and in order, and each holds its facts: the planning measurements with the
#     module's `Root` and the missing `Overlay` (E-96), where the packages land on both paths (E-97), the survival of a restore
#     and a re-create (E-98), the stale removal and the broken module naming `ocudocket.warnings.zz_broken` (E-99), and the
#     tables reader and the times (E-100);
#   - section 3 no longer holds the line that the screen's bundle is checked by Story 1.4;
#   - the rows E-101 to E-108 follow E-100 once each and in order, and each holds its facts: the planning facts (E-101), the service
#     account on the data model API with and without its third role (E-102), creating what exists and `updatecustomapi` (E-103),
#     `OcuSetting`'s class, table, `APIPath` and uid length (E-104), the data API's times and the license units with three callers
#     (E-105), the dashboards' pages for an account with only `OcuDocket_User` (E-106), the IPM path and what a refusal after the
#     declarations leaves (E-107), and the production item and the times (E-108);
#   - E-107 holds the third read-only gate and the limit of a refusal after the declarations ran (a failing declaration or a
#     loader fault), and section 3 lists that limit;
#   - section 3 no longer lists the third role on the data model API and the create of something that exists;
#   - the rows E-109 to E-111 follow E-108 once each and in order, and each holds its facts: where the bundle lands on both paths and
#     that it survives `./reset.sh` and a re-create (E-109), the serving (types, cache headers, nosniff, 404 without the slash, the
#     license units before and at the peak, stale removal on a reload; E-110), and the build (`npm ci --ignore-scripts`, the bundle's
#     size, the lockfile's license counts; E-111);
#   - the rows E-112 and E-113 follow E-111 once each and in order: a refused sign-in in Chromium shows the app's own warning and opens
#     no dialog, with Safari and Firefox by hand at the rehearsal (E-112), and the policy's `style-src 'self' 'unsafe-inline'` and
#     `base-uri 'self'` with the violations that made them so (E-113); and section 3 no longer lists the refused sign-in in a browser.
#   - the row E-114 follows E-113 once, and holds the fact that a refresh token issued after the capture is refused (401) after `./reset.sh`,
#     like the access token (E-80), measured on a `ci/stack.sh` stack, so a local install's tab signs in again after a reset;
#   - the rows E-115 to E-117 follow E-114 once and in order, holding the facts of the change item (the step after the install on both
#     paths and the transaction's poll, what the API's process needs and cannot reach, the order and the times);
#   - the row E-118 follows E-117 once, holding the dataset fetch: the instance's Python, `urllib`, its CA store and OpenSSL, the 302 to
#     `raw.githubusercontent.com`, the measured hashes, the terminal session and the IPM transaction;
#   - the rows E-119 to E-123 follow E-118 once and in order, holding the facts of Story 1.13: the demo setting (the result for the accounts
#     the image ships, that none can sign in from outside and every attempt is refused, and none of how the platform defines or checks their
#     password; the rule's refusals, the reload with the rule on and the failure after the lift; E-119), the sign-in group with the shared account (the three facts and the
#     dashboard; E-120), HTTP Basic's units and seconds (E-121), the samplers' controls, settle and attribution with DW-47's cause (E-122),
#     and account inactivity (E-123); and section 3 no longer lists the sign-in group with a shared account or the password rule against
#     every account the image ships;
#   - the row E-124 follows E-123 once, holding the facts of Story 1.14: the figure lines of the loaded case, the no-figures stop, the figure
#     stop on IPM and on Docker with what each leaves (U-10's two, `figures_residue`), the log's prefix, and the failing step after the install (DW-49);
#   - the rows E-125 and E-126 follow E-124 once and in order, holding the facts of Story 1.15: what a first demo install that fails after the
#     shared account exists leaves (E-125, DW-57: the error returned, no account demo, no service account, no password rule, no copied
#     folder, and the two mutations that make the run go red), and each CI job's measured step time on the Mac, the hosted x64 runs (their ids,
#     per-job minutes, the Chromium step, the printed seconds and the caps now in force) and the tier 3 probe run (E-126); section 3 no longer
#     lists the DW-57 line or the x64 install and runner restore (E-126 holds them), names DW-11 where it waits for it, and neither the
#     addendum nor the spine says that no workflow has run or that a first workflow run or DW-1 is pending, the skeleton install's intro
#     points to E-126 and not to section 3, section 6 takes no `pending, DW-1`, and the spine's CI runners row points to E-126 (QA: E-126 also
#     holds each run's per-job minutes, the printed seconds and the caps now in force, which package-files.test.sh pins in the workflow);
#   - section 6 holds one line for every row of the spine's table "Confirm on a running instance before a story relies on it" whose
#     "Checked by" starts with Skeleton (the test reads the row texts from the spine), and at least 15 rows, the skeleton's rows before the
#     lead moves the settled ones out of the spine's table; each row has the E-ids of its result (each one a row of section 2) or
#     `pending, DW-11` (the 36-hour saved copy), and the check still passes once the spine's table keeps
#     only the pending rows;
#   - Story 2.2: the row E-129 follows E-128 once, holding the tables reader's column map, the value forms, the tables whose row order
#     differs and the agreement check;
#   - Story 2.3: the row E-130 follows E-129 once, holding the shapes of step 1's three custom objects and what the product does with
#     them (the refused name `hour`, `readingHour`, the alphabetical order of the definition, `scale` `2`, the partial PATCH, the String
#     instants and `listedAt`);
#   - Story 2.9: the row E-131 follows E-130 once, holding what a later install does with a partly written seed set (the two seed
#     cases, both message texts and their lengths, the remains sentence's guard, the Docker cut at 1000 characters, amended to
#     2000 (DW-792), the rerun and its seconds, and the mutations);
#   - Story 7.7, DW-193: E-126 also holds Epic 3's final hosted run (47484685325) with its eight job minutes and `tier3`'s cap of 32 minutes
#     by Story 3.5's rule, and its "unchanged" list no longer names `tier3`;
#   - Story 2.1, DW-63: the rows E-127 and E-128 follow E-126 once and in order; the eleven Conventions rows whose detail moved to the
#     addendum hold at most 500 characters of convention text (their bracketed tags excluded), and the Confirm table holds no row that
#     section 6 has settled (a result with no `pending`, and a "Checked by" that names no later step).
# Later stories add rows (E-132 on) and close section 3's other open items, so the check pins neither the last row number nor
# section 3's other lines. Each change below to a temporary copy must fail the check, and a later story's edit must pass it. Needs bash
# and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-addendum.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

addendum_rel=_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md
spine_rel=_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md

cat > "$tmp/check.py" <<'PY'
import hashlib
import json
import re
import sys

addendum = open(sys.argv[1], encoding="utf-8").read()
manifest = json.load(open(sys.argv[2], encoding="utf-8"))
spine = open(sys.argv[3], encoding="utf-8").read()
bad = []

if "\n## 3. Not tested\n" not in addendum:
    print("no section 3 heading")
    sys.exit(1)
section2, section3 = addendum.split("\n## 3. Not tested\n", 1)
section3, rest = section3.split("\n## 4.", 1)
section6 = rest.split("\n## 6. The skeleton's Confirm items\n", 1)[1] if "\n## 6. The skeleton's Confirm items\n" in rest else None

numbers = re.findall(r"^\| E-(\d+) \|", section2, re.M)
if len(numbers) != len(set(numbers)):
    bad.append("a row number is used twice")
rows = {}
for line in section2.splitlines():
    match = re.match(r"^\| E-(\d+) \| (.*) \|$", line)
    if match:
        rows[int(match.group(1))] = match.group(2)
order = [int(n) for n in numbers]
if order != sorted(order):
    bad.append("the rows are not in number order")
for n in range(89, 132):
    if n not in rows:
        bad.append("E-%d is missing" % n)
if 88 not in rows or 89 not in rows or order.index(89) != order.index(88) + 1:
    bad.append("E-89 does not follow E-88")
if 95 not in rows or 96 not in rows or order.index(96) != order.index(95) + 1:
    bad.append("E-96 does not follow E-95")
if all(n in rows for n in range(96, 101)) and order[order.index(96):order.index(96) + 5] != [96, 97, 98, 99, 100]:
    bad.append("E-96 to E-100 are not in order")
for n in range(101, 109):
    if n not in rows:
        bad.append("E-%d is missing" % n)
if 100 not in rows or 101 not in rows or order.index(101) != order.index(100) + 1:
    bad.append("E-101 does not follow E-100")
if all(n in rows for n in range(101, 109)) and order[order.index(101):order.index(101) + 8] != list(range(101, 109)):
    bad.append("E-101 to E-108 are not in order")
if 108 not in rows or 109 not in rows or order.index(109) != order.index(108) + 1:
    bad.append("E-109 does not follow E-108")
if all(n in rows for n in range(109, 112)) and order[order.index(109):order.index(109) + 3] != [109, 110, 111]:
    bad.append("E-109 to E-111 are not in order")

if 111 not in rows or 112 not in rows or order.index(112) != order.index(111) + 1:
    bad.append("E-112 does not follow E-111")
if all(n in rows for n in (112, 113)) and order[order.index(112):order.index(112) + 2] != [112, 113]:
    bad.append("E-112 and E-113 are not in order")
if 113 not in rows or 114 not in rows or order.index(114) != order.index(113) + 1:
    bad.append("E-114 does not follow E-113")
if 114 not in rows or 115 not in rows or order.index(115) != order.index(114) + 1:
    bad.append("E-115 does not follow E-114")
if all(n in rows for n in (115, 116, 117)) and order[order.index(115):order.index(115) + 3] != [115, 116, 117]:
    bad.append("E-115 to E-117 are not in order")
if 117 not in rows or 118 not in rows or order.index(118) != order.index(117) + 1:
    bad.append("E-118 does not follow E-117")
if 118 not in rows or 119 not in rows or order.index(119) != order.index(118) + 1:
    bad.append("E-119 does not follow E-118")
if all(n in rows for n in range(119, 124)) and order[order.index(119):order.index(119) + 5] != [119, 120, 121, 122, 123]:
    bad.append("E-119 to E-123 are not in order")
if 123 not in rows or 124 not in rows or order.index(124) != order.index(123) + 1:
    bad.append("E-124 does not follow E-123")
if 124 not in rows or 125 not in rows or order.index(125) != order.index(124) + 1:
    bad.append("E-125 does not follow E-124")
if 125 not in rows or 126 not in rows or order.index(126) != order.index(125) + 1:
    bad.append("E-126 does not follow E-125")
if 126 not in rows or 127 not in rows or order.index(127) != order.index(126) + 1:
    bad.append("E-127 does not follow E-126")
if 127 not in rows or 128 not in rows or order.index(128) != order.index(127) + 1:
    bad.append("E-128 does not follow E-127")
if 128 not in rows or 129 not in rows or order.index(129) != order.index(128) + 1:
    bad.append("E-129 does not follow E-128")
if 129 not in rows or 130 not in rows or order.index(130) != order.index(129) + 1:
    bad.append("E-130 does not follow E-129")
if 130 not in rows or 131 not in rows or order.index(131) != order.index(130) + 1:
    bad.append("E-131 does not follow E-130")

def has(n, *phrases):
    for phrase in phrases:
        if phrase not in rows.get(n, ""):
            bad.append("E-%d lacks '%s'" % (n, phrase))

def lacks(n, *digests):
    # Each phrase of a removed detail is given as the first 16 hex digits of the sha256 of its words (lower case, joined by one space),
    # so that this file does not spell it; a phrase of one to six words is found wherever the row holds it.
    words = re.findall(r"[a-z0-9]+", rows.get(n, "").lower())
    found = {hashlib.sha256(" ".join(words[i:i + k]).encode()).hexdigest()[:16] for k in range(1, 7) for i in range(len(words) - k + 1)}
    for digest in digests:
        if digest in found:
            bad.append("E-%d holds a phrase of the removed detail (%s)" % (n, digest))

has(89, "loaded case", "LoadData", "without `bom.csv`", "`SC_Data.BOM` held 39 rows", "MAX(%ID)", "17 `CHECK` lines")
has(90, "refused install", "rows_after_refusal", "Activate FAILURE", "no `ocudocket` folder in the manager directory", "copied `ocudocket` folder was still there")
has(91, "/durable/iris/mgr/ocudocket/data/supplied/", "/durable/iris/mgr/ocudocket/expected/", "bare image", "/usr/irissys/mgr/")
has(92, "`LoadData` does not load a `bom.csv`", "`SC_Data.BOM` at 0 rows", "`LoadBOM`")
has(93, "`Write` reaches the session", "17 `CHECK` lines", "manifest order")
has(94, "ipm_clean_seconds", "Times")

has(96, "`Root` `/opt/ocudocket/pkg/`", "without `Overlay`", "confirms E-9", "`/durable/iris/mgr/python` seventh")
has(97, "/durable/iris/mgr/python/ocudocket_io/", "/usr/irissys/mgr/python/", "answered 200")
has(98, "force-recreate", "`ci/stack.sh restore`", "(17 tables)")
has(99, "`RemoveStale`", "ocudocket.warnings.zz_broken", "exit 1", "none of the three Python folders")
has(100, "_GetMetadata()", "not on column names", "`ipm_clean_seconds`")

has(101, "`/api/SC/scdata/v1/`", "`/api/SC/scmodel/v1/`", "`SC_Data_Model_API:R`", "`SC_Data_Model_API:RWU`", "`DeepSeeEnabled` 0", "`WebServerPort` 52773", "7 items")
has(102, "`POST objects`, `POST attributes/{name}` and `POST updatecustomapi` answered 403", "`SC_SC_API_Datamodel_Admin`", "answered 200 in 1.5 s", "`Lower()`", "new password")
has(103, "answered 400", "changed nothing", "`POST updatecustomapi` is not needed", "no way to remove a custom object is known", "`required`")
has(104, "`SC.Data.OcuSetting`", "`SC_Data.OcuSetting`", "`ocusettings`", "`maxLength` 50", "`not-found`")
has(105, "100 reads of one lot", "LUConsumed()", "three jobs", "never went above 1")
has(106, "`%Ens_Portal:U`", "`EnsPortal.ProductionConfig.zen`", "answered 403", "`DeepSeeEnabled` 1")
has(107, "inside IPM's transaction", "`--ipm other`", "`--ipm manifest`", "`ocudocket_service`", "`ipm_clean_seconds` 20", "third read-only gate", "before any write", "`SC.Data.OcuSetting`", "a declaration that fails after the custom objects were created", "No test forces either refusal")
has(108, "`ProductionDefinition`", "`TimeChanged`", "`adapter_seconds` 81", "`EnsureItem`")
has(109, "/durable/iris/mgr/ocudocket/web/", "`./reset.sh`", "force-recreate", "/usr/irissys/mgr/ocudocket/web/", "byte for byte", "inside the saved copy")
has(110, "public, max-age=31536000, immutable", "`X-Content-Type-Options: nosniff`", "`font/woff2`", "404", "`lu_before` 1", "`lu_peak` 1", "`lu_after` 1", "`RemoveStale`", "answered 401", "NUL character")
has(111, "`npm ci --ignore-scripts`", "203,886 bytes", "`3rdpartylicenses.txt`", "458 entries", "MIT 396", "`ng build`", "`ci/release-tree.sh` took")
has(112, "`web/browser/sign-in.spec.ts`", "bare 401", "kept the Name and the Password", "`page.on('dialog')` counted 0", "Safari and Firefox are checked by hand at the rehearsal")
has(113, "`style-src 'self' 'unsafe-inline'`", "5 `style-src-elem` violations", "`script-src` stays `'self'`", "no nonce", "`base-uri 'self'`", "no `securitypolicyviolation`")
has(114, "refresh token", "refused (401)", "`./reset.sh`", "(E-80)", "`ci/stack.sh` stack", "11 s after the sign-in", "signs in again after a reset")
has(115, "`Installer.AfterInstall()`", "`STEP changes started`", "polled once", "`InTransaction`", "the poll count was 1", "9 items", "`ci/stack.sh restore`")
has(116, "`%DB_SC:RW`", "no other grant", "No `%Ens_*` resource was added", "`Client.Credentials`", "`Security.Users`", "`_Ensemble`", "`ZzWrite`", "the installer's record of the full name removed", "409 with `not-open`", "500 `internal`")
has(118, "Embedded Python 3.12.3", "`urllib`", "/usr/lib/ssl/cert.pem", "OpenSSL 3.0.13", "302 to `raw.githubusercontent.com`", "840d398e22e3787031881cc6ba788cf7108c64499f54f41ca6bff1e911a77c16", "e24ed488adc54e3230d7025a3615bc1d87504df2c9c6f3930eaf9d0cdf4b61ed", "In a terminal session", "`--ipm clean`", "`ipm_clean_seconds` 32", "`--ipm hash`", "`--ipm unreachable`")
has(119, "`OCUDOCKET_DEMO=1`", "`demo_seconds`", "exactly the role `OcuDocket_User`", "`{\"demo\":true,\"name\":\"demo\",\"password\":...}`", "No account the image ships can sign in from outside", "every attempt is refused", "`CSPSystem`", "`Check^OcuDocket.PasswordRule`", "`^OcuDocket.PasswordRule`", "`The password of this account cannot be changed.`", "`%Developer`", "`reload_seconds` 23", "one Demo visitor account", "no line of the container's log", "no account `demo`")
lacks(119, "9a4918f0412f8b41", "9c399dc71deab5a9", "673c44df70b6d776", "2fbf1639a4e27181", "ca43233b63e2dee4", "22ba6a337cb2c0d5")
has(120, "`%ISCMgtPortal`", "10 token sign-ins", "separate clients", "took no license unit", "`group_refused` 0 of 20", "`/logout` answered 200", "`group_others_after_signout` 9of9", "`group_dashboard` open", "so `module.xml` joins the group")
has(121, "HTTP Basic", "20 status calls", "`lu_basic_before` 2", "`lu_basic_peak` 2", "`lu_basic_holder` none", "`lu_basic_held_seconds` 0")
has(122, "DW-25", "DW-47", "three equal readings 2 s apart", "positive control", "`ocdcontrol@<address>`", "`$SYSTEM.License.Login(\"ocudocket-control\")`", "type `Grace` for 300 s", "takes the page unit of its account away again when it ends", "`%SYSTEM.License:UserList`", "`lu_signin_peak` 2", "`lu_peak` 2")
has(123, "DW-28", "`InactiveLimit` 90", "`restore_login_back` yes", "`inactive_signin` 401", "`inactive_enabled` 0", "`inactive_never_signed_in_signin` 200", "`Enabled` to 1")
has(124, "`--ipm loaded`", "`CHECK zz-figures/carrier-rows is 3`", "`--ipm unchecked`", "the plan was `bom`", "`--ipm figures`", "`ocudocket_service` and the class `SC.Data.OcuSetting`", "`figures_residue` `custom=2,service=1`", "recorded limit, and DW-27 stays open", "`--stops figures`", "`ERROR #5001: ` prefix", "`stops_figures_residue`", "`--stops after-install`", "`ZzStop`", "`STEP after-install FAILED`", "no `flag`, `saved/` or `ready`", "`stops_seconds` 89")
has(125, "DW-57", "`demo_fail_seconds`", "`^OcuDocket.Test(\"failAfterRule\")`", "`^OcuDocket.Config(\"installEnded\")` was killed", "`Installer.Install()`", "no account `demo`", "no account `ocudocket_service`", "`PasswordValidationRoutine` was empty", "no `sign-in.json`", "`DemoSetting.Remove()`", "`demo remains`", "`LiftRule(.cleared)`", "`the password rule is still set`")
has(126, "Apple silicon", "x64", "DW-1", "`static`", "`release-tree`", "`install`", "`install-probes`", "`install-refusals`", "`ipm-install`", "`tier2`", "`tier3`", "`ci/tier.sh 3 --from`", "20 minutes", "47193208895", "47199467924", "47256506112", "8.25", "`install_seconds` 86 to 103", "`reset_seconds` 11 to 17", "`stack_up_seconds` 72 to 84", "`ipm_clean_seconds` 45 to 57", "`tier_seconds` 208 to 218", "`--no-bash` passed in runs 2, 3 and the final run", "answering 200 on the runner's default port", "Run 2, 47193208895 (2026-12-03, cancelled): `static` 10.2, `release-tree` 0.6, `tier2` 4.8, `tier3` 0.2, `install` 20.3 (cancelled by its 20 minute cap), `install-probes` 14.4, `install-refusals` 14.0, `ipm-install` 10.9", "Run 3, 47199467924 (2026-12-03, success): `static` 10.7, `release-tree` 0.7, `tier2` 4.8, `tier3` 0.1, `install` 12.4, `install-probes` 17.7, `install-refusals` 12.8, `ipm-install` 15.5", "(2026-12-04, success on its second attempt; the first attempt's `tier2`, 5.3, was red on the DW-25 flake): `static` 9.8, `release-tree` 0.5, `tier2` 5.0, `tier3` 0.1, `install` 12.7, `install-probes` 17.8, `install-refusals` 10.1, `ipm-install` 13.5", "Caps now in force: `static` 30, `install` 35, `install-probes` 43 and `install-refusals` 33 minutes", "The cap of `install-probes` is 43 minutes (Story 7.4)", "Epic 3's final run, 47484685325 (2026-12-05, success, on the branch `ci-check/epic3-run-1` at 9b0a38b): `static` 11.5, `release-tree` 0.6, `tier2` 7.4, `tier3` 12.6, `install` 13.6, `install-probes` 20.0, `install-refusals` 13.5, `ipm-install` 12.7", "`tier3`'s cap is 32 minutes (Story 7.7), by the same rule from its 12.6", "`release-tree`, `tier2` and `ipm-install` unchanged here")
has(127, "`ci/clock.py check`", "`^OcuDocket.Clock(\"testOffset\")`", "`OcuDocket.Core.Config`", "`weatherSource`")
has(128, "`Frame`", "every 2 s (at most 5 s)", "unanswered after 2 polls", "`ci/catalogs.py dump`", "`ci/stack.sh up --env`")
has(131, "`OtherStateMessage`", "`Installer.RemainsMessage`", "324 with", "`ServiceAccount.IsOurs()`", "`zz-seed-3` only", "`--stops figures`", "1000 characters instead of 500", "the cut is now 2000 characters", "`figures_rerun_seconds` 14", "`'earlier`", "declaration-step flag", "`adapter_seconds` 127", "Running the install again completes them", "veto")
has(130, "`readingHour`", "`hour`", "alphabetical order", "`scale` `2`", "kept as 93.46", "partial PATCH", "String instant", "`listedAt`")
has(129, "`ocudocket_io.tables.COLUMNS`", "`actualShipDate`->`ShipDate`", "`quantityShipped`->`Quantity`", "`230.0`", "a NULL as `None`", "8 of the 17 tables", "no figure depends on row order", "`ocudocket_io.agreement.differences`", "`OcuDocket.Test.Rules.ReadersTest`")
has(117, "the order 1 to 5", "never more than one at a time", "0.03 to 0.04 s", "`startsFreshAt`", "`changes_seconds` was 66 to 68", "`install_seconds` 37 to 39", "229 methods in 33 classes", "`ipm_clean_seconds` 20")

files = manifest["files"]
main_rows = sum(e["rows"] for e in files if e["loader"] == "LoadData")
bom_rows = sum(e["rows"] for e in files if e["loader"] == "LoadBOM")
tables = [e["table"] for e in files]
before = tables.index("SC_Data.SalesOrder")
sales = files[before]["rows"]
has(89, "(%s rows)" % format(main_rows, ","), "held %d rows" % bom_rows)
has(90, "the %d checks before that table" % before, "at %s rows against %s" % (format(sales, ","), format(sales + 1, ",")))
has(91, "(%d files: the %d CSV files" % (len(files) + 2, len(files)))

if "The token sign-in on an application inside the portal's sign-in group" in section3:
    bad.append("section 3 still lists the sign-in group with a shared account")
if "The password rule and random passwords against every account the image ships" in section3:
    bad.append("section 3 still lists the password rule against every shipped account")
if "Where the package's copied files and Python packages land" in section3:
    bad.append("section 3 still carries the superseded line on where copied files land")
if "Where the screen's bundle lands" in section3 or "checked by Story 1.4" in section3:
    bad.append("section 3 still carries the line on the screen's bundle, checked by Story 1.4")
if "A refused sign-in in a real browser" in section3:
    bad.append("section 3 still lists the refused sign-in in a real browser")
if "A first install refused after the declarations ran" not in section3:
    bad.append("section 3 does not list the install refused after the declarations ran")
for line in ("The service account calling the data model API with a third role.", "Creating a custom object or attribute that already exists."):
    if line in section3:
        bad.append("section 3 still lists: " + line)
if "Where the package's Python packages land on an instance with a durable folder" in section3:
    bad.append("section 3 still lists the Python packages as not tested")
if "A first demo install that fails after the shared account exists" in section3:
    bad.append("section 3 still lists the first demo install that fails (DW-57)")
for line in section3.splitlines():
    if line.startswith("- The install on an x64 Linux machine"):
        bad.append("section 3 still lists the x64 install (E-126)")
    if line.startswith("- The time of a restore on a CI runner"):
        bad.append("section 3 still lists the restore time on a runner (E-126)")
    if line.startswith("- A saved copy that is hours or days old") and "DW-11" not in line:
        bad.append("section 3 lists the 36-hour copy without naming DW-11")

# No document says that no workflow has run or that the hosted run times are pending.
for phrase in ("No workflow has run", "first workflow run", "The x64 Linux times are in section 3"):
    if phrase in addendum:
        bad.append("the addendum still says '%s'" % phrase)
if "first workflow run" in spine or re.search(r"pending: DW-1\b", spine):
    bad.append("the spine still says that a first workflow run or DW-1 is pending")
runners = [line for line in spine.splitlines() if line.startswith("| CI runners: hosted or self-hosted")]
if len(runners) != 1 or "(addendum E-126)" not in runners[0]:
    bad.append("the spine's CI runners row does not point to addendum E-126")

# Section 6: every skeleton row of the spine's Confirm table, with its E-ids or the DW id of its owner-run.
confirm = spine.split("## Confirm on a running instance before a story relies on it", 1)[1].split("\n## ", 1)[0]
skeleton = []
for line in confirm.splitlines():
    match = re.match(r"^\| (.*) \| ([^|]*) \|$", line)
    if match and match.group(2).startswith("Skeleton"):
        skeleton.append(match.group(1))
if section6 is None:
    bad.append("section 6 (the skeleton's Confirm items) is missing")
else:
    held = {}
    for line in section6.splitlines():
        match = re.match(r"^\| (.*) \| ([^|]*) \|$", line)
        if match and match.group(1) not in ("Item (the spine's text)", "---"):
            held[match.group(1)] = match.group(2)
    # A row that only a later story's rows answer (every E-id it names is above E-131) is not a skeleton row.
    skeleton_held = [text for text, result in held.items() if [n for n in re.findall(r"\bE-(\d+)\b", result) if int(n) <= 131] or re.search(r"pending, DW-11\b", result)]
    if len(skeleton_held) < 15:
        bad.append("section 6 holds %d rows, fewer than the 15 skeleton rows of the spine's Confirm table" % len(skeleton_held))
    for text in skeleton:
        if text not in held:
            bad.append("section 6 lacks the skeleton row '%s'" % text[:70])
    for text, result in held.items():
        ids = [int(n) for n in re.findall(r"\bE-(\d+)\b", result)]
        owner = re.findall(r"pending, DW-11\b", result)
        if not ids and not owner:
            bad.append("section 6 gives the skeleton row '%s' no E-id and no DW id" % text[:70])
        for n in ids:
            if n not in rows:
                bad.append("section 6 names E-%d for the row '%s', and section 2 has no such row" % (n, text[:50]))
        if text.startswith("The install on an x64 Linux machine") and "E-126" not in result:
            bad.append("section 6 does not name E-126 for the x64 row")
        if text.startswith("A saved copy 36 hours old") and "pending, DW-11" not in result:
            bad.append("section 6 does not name DW-11 for the 36-hour row")

# DW-63 (Story 2.1): the Conventions rows whose as-built detail lives in the addendum stay short, and the Confirm table
# keeps no row that section 6 has settled.
long_rows = ("Commands and presses", "Clock and context", "Datasets", "Dataset files", "Expected answers", "Declarations",
             "Screen build and serving", "Screen security headers", "Sign-in and session", "Demo setting", "App frame")
conventions = spine.split("## Consistency Conventions", 1)[1].split("\n## ", 1)[0] if "## Consistency Conventions" in spine else ""
for name in long_rows:
    match = re.search(r"^\| " + re.escape(name) + r" \| (.*) \|$", conventions, re.M)
    if not match:
        bad.append("the Conventions row '%s' is missing" % name)
        continue
    text = re.sub(r"\s*\[(?:ADDED|AMENDED)[^\]]*\]", "", match.group(1)).strip()
    if len(text) > 500:
        bad.append("the Conventions row '%s' holds %d characters of text, over 500" % (name, len(text)))
if section6 is not None:
    for line in confirm.splitlines():
        match = re.match(r"^\| (.*) \| ([^|]*) \|$", line)
        if match and match.group(1) in held and "pending" not in held[match.group(1)] and not re.search(r"[Ss]tep \d", match.group(2)):
            bad.append("the Confirm table still holds the settled row '%s'" % match.group(1)[:60])

for line in bad:
    print(line)
sys.exit(1 if bad else 0)
PY

# check <addendum file>: the check against the repository's manifest.
check() { python3 -I "$tmp/check.py" "$1" "$root/data/supplied/manifest.json" "${2:-$root/$spine_rel}"; }

out=$(check "$root/$addendum_rel" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then pass "the addendum holds E-89 to E-131, the updated section 3 and section 6, and its numbers agree with the manifest"; else fail "the repository's addendum: $out"; fi

n=0
# mutant <name> <expected finding> <python statement on text>: the check must exit 1 and print the finding.
mutant() {
  local name=$1 expect=$2 file
  n=$((n + 1))
  file=$tmp/addendum-$n.md
  python3 -I - "$root/$addendum_rel" "$file" "$3" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
before = text
exec(sys.argv[3])
if text == before:
    sys.exit("the mutant changed nothing")
open(sys.argv[2], "w", encoding="utf-8").write(text)
PY
  if [ $? -ne 0 ]; then
    fail "$name: the mutant could not be made"
    return
  fi
  out=$(check "$file" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "$expect"; then pass "$name: '$expect'"; else fail "$name: rc $rc, wanted '$expect': $out"; fi
}

mutant "a row lost" "E-92 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-92 |'))"
mutant "the last row lost" "E-95 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-95 |'))"
mutant "a row number used twice" "a row number is used twice" "text = text.replace('| E-93 |', '| E-92 |', 1)"
mutant "the refusal row without its counts" "E-90 lacks 'rows_after_refusal'" "text = text.replace('rows_after_refusal', 'rows')"
mutant "the loaded row with another row total" "E-89 lacks '(30,899 rows)'" "text = text.replace('(30,899 rows)', '(30,898 rows)')"
mutant "the refusal row with another count of checks" "E-90 lacks 'the 10 checks before that table'" "text = text.replace('the 10 checks before', 'the 9 checks before')"
mutant "the copied-data row with another file count" "E-91 lacks '(19 files: the 17 CSV files'" "text = text.replace('(19 files:', '(18 files:')"
mutant "the time row without its figure name" "E-94 lacks 'ipm_clean_seconds'" "text = text.replace('ipm_clean_seconds', 'seconds')"
mutant "section 3 with the superseded line back" "section 3 still carries the superseded line" "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- Where the package\'s copied files and Python packages land.\n', 1)"
mutant "the E-96 row lost" "E-96 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-96 |'))"
mutant "the E-100 row lost" "E-100 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-100 |'))"
mutant "the planning row without the module's root" "E-96 lacks '\`Root\` \`/opt/ocudocket/pkg/\`'" "text = text.replace('\`Root\` \`/opt/ocudocket/pkg/\`', 'a root')"
mutant "the landing row without the bare path" "E-97 lacks '/usr/irissys/mgr/python/'" "text = text.replace('/usr/irissys/mgr/python/', '/somewhere/')"
mutant "the survival row without the re-create" "E-98 lacks 'force-recreate'" "text = text.replace('force-recreate', 'recreate')"
mutant "the stale row without the broken module's name" "E-99 lacks 'ocudocket.warnings.zz_broken'" "text = text.replace('ocudocket.warnings.zz_broken', 'a module')"
mutant "section 3 with the Story 1.4 line back" "section 3 still carries the line on the screen's bundle" "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- Where the screen\'s bundle lands, and that it survives a re-create and a restore: checked by Story 1.4.\n', 1)"
mutant "E-96 placed before E-95" "E-96 does not follow E-95" "i = text.index('| E-96 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-95 |'); text = text[:k] + row + text[k:]"

mutant "the E-101 row lost" "E-101 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-101 |'))"
mutant "the E-102 row lost" "E-102 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-102 |'))"
mutant "the E-109 row lost" "E-109 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-109 |'))"
mutant "the E-112 row lost" "E-112 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-112 |'))"
mutant "the E-114 row lost" "E-114 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-114 |'))"
mutant "E-114 placed before E-113" "E-114 does not follow E-113" "i = text.index('| E-114 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-113 |'); text = text[:k] + row + text[k:]"
mutant "the reset row without the refresh token" "E-114 lacks 'refresh token'" "text = text.replace('A refresh token issued after the capture', 'A token issued after the capture')"
mutant "the E-116 row lost" "E-116 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-116 |'))"
mutant "E-115 placed before E-114" "E-115 does not follow E-114" "i = text.index('| E-115 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-114 |'); text = text[:k] + row + text[k:]"
mutant "the privilege row without the write grant" "E-116 lacks '\`%DB_SC:RW\`'" "text = text.replace('With \`OcuDocket_App\` at \`%DB_SC:RW\`', 'With \`OcuDocket_App\` at a grant')"
mutant "the privilege row without the credential refusal" "E-116 lacks '\`Client.Credentials\`'" "text = text.replace('\`Client.Credentials\`', 'a call')"
mutant "the item row without the poll count" "E-115 lacks 'the poll count was 1'" "text = text.replace('the poll count was 1', 'the poll count was not read')"
mutant "the fetch row without the CA store" "E-118 lacks '/usr/lib/ssl/cert.pem'" "text = text.replace('/usr/lib/ssl/cert.pem', 'a store')"
mutant "the fetch row without the redirect" "E-118 lacks '302 to \`raw.githubusercontent.com\`'" "text = text.replace('302 to \`raw.githubusercontent.com\`', 'an answer')"
mutant "the fetch row without the IPM transaction measurement" "E-118 lacks '\`--ipm clean\`'" "text = text.replace('\`--ipm clean\`', 'a case')"
mutant "the fetch row without the fixed bill of materials hash" "E-118 lacks 'e24ed488adc54e3230d7025a3615bc1d87504df2c9c6f3930eaf9d0cdf4b61ed'" "text = text.replace('e24ed488adc54e3230d7025a3615bc1d87504df2c9c6f3930eaf9d0cdf4b61ed', 'a hash')"
mutant "the E-118 row lost" "E-118 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-118 |'))"
mutant "the times row without the queue order" "E-117 lacks 'the order 1 to 5'" "text = text.replace('the order 1 to 5', 'an order')"
mutant "the reset row without the 11 s" "E-114 lacks '11 s after the sign-in'" "text = text.replace('11 s after the sign-in', 'after the sign-in')"
mutant "the E-113 row lost" "E-113 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-113 |'))"
mutant "E-112 placed before E-111" "E-112 does not follow E-111" "i = text.index('| E-112 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-111 |'); text = text[:k] + row + text[k:]"
mutant "the refusal row without the dialog count" "E-112 lacks '\`page.on('dialog')\` counted 0'" "text = text.replace('\`page.on(\'dialog\')\` counted 0', 'no dialog')"
mutant "the refusal row without the other browsers" "E-112 lacks 'Safari and Firefox are checked by hand at the rehearsal'" "text = text.replace('Safari and Firefox are checked by hand at the rehearsal', 'other browsers')"
mutant "the policy row without the style fallback" "E-113 lacks '\`style-src 'self' 'unsafe-inline'\`'" "text = text.replace('\`style-src \'self\' \'unsafe-inline\'\`', 'a style policy')"
mutant "the policy row without the base element" "E-113 lacks '\`base-uri 'self'\`'" "text = text.replace('\`base-uri \'self\'\`', 'a base policy')"
mutant "section 3 with the refused sign-in back" "section 3 still lists the refused sign-in in a real browser" "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- A refused sign-in in a real browser.\n', 1)"
mutant "the E-111 row lost" "E-111 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-111 |'))"
mutant "E-109 placed before E-108" "E-109 does not follow E-108" "i = text.index('| E-109 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-108 |'); text = text[:k] + row + text[k:]"
mutant "the landing row without the reset" "E-109 lacks '\`./reset.sh\`'" "text = text.replace('\`./reset.sh\`', 'a reset')"
mutant "the landing row without the IPM folder" "E-109 lacks '/usr/irissys/mgr/ocudocket/web/'" "text = text.replace('/usr/irissys/mgr/ocudocket/web/', '/somewhere/')"
mutant "the serving row without the license units" "E-110 lacks '\`lu_peak\` 1'" "text = text.replace('\`lu_peak\` 1', 'a peak')"
mutant "the serving row without the cache header" "E-110 lacks 'public, max-age=31536000, immutable'" "text = text.replace('public, max-age=31536000, immutable', 'cached')"
mutant "the build row without the lifecycle-script fact" "E-111 lacks '\`npm ci --ignore-scripts\`'" "text = text.replace('\`npm ci --ignore-scripts\`', 'npm')"
mutant "the E-108 row lost" "E-108 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-108 |'))"
mutant "E-101 placed before E-100" "E-101 does not follow E-100" "i = text.index('| E-101 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-100 |'); text = text[:k] + row + text[k:]"
mutant "the service account row without the refused write" "E-102 lacks '\`POST objects\`, \`POST attributes/{name}\` and \`POST updatecustomapi\` answered 403'" "text = text.replace('answered 403: the read', 'answered 200: the read')"
mutant "the existing-create row without the updatecustomapi finding" "E-103 lacks '\`POST updatecustomapi\` is not needed'" "text = text.replace('\`POST updatecustomapi\` is not needed', 'a call is wanted')"
mutant "the setting row with another path" "E-104 lacks '\`ocusettings\`'" "text = text.replace('\`ocusettings\`', '\`settings\`')"
mutant "the license row without the highest value" "E-105 lacks 'never went above 1'" "text = text.replace('never went above 1', 'went up')"
mutant "the dashboards row with another refusal" "E-106 lacks 'answered 403'" "text = text.replace('answered 403. The sign-out', 'answered 200. The sign-out')"
mutant "the IPM row without the manifest refusal" "E-107 lacks '\`--ipm manifest\`'" "text = text.replace('\`--ipm manifest\`', 'a case')"
mutant "the production row without the class's time of change" "E-108 lacks '\`TimeChanged\`'" "text = text.replace('\`TimeChanged\`', 'a time')"
mutant "the IPM row without the third gate" "E-107 lacks 'third read-only gate'" "text = text.replace('third read-only gate', 'a gate')"
mutant "the IPM row without the failing-declaration limit" "E-107 lacks 'a declaration that fails after the custom objects were created'" "text = text.replace('a declaration that fails after the custom objects were created', 'a fault')"
mutant "section 3 without the refused-after-declarations line" "section 3 does not list the install refused after the declarations ran" "text = text.replace('A first install refused after the declarations ran', 'A refused first install')"
mutant "section 3 with the third role back" "section 3 still lists: The service account calling the data model API with a third role." "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- The service account calling the data model API with a third role.\n', 1)"
mutant "section 3 with the existing create back" "section 3 still lists: Creating a custom object or attribute that already exists." "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- Creating a custom object or attribute that already exists.\n', 1)"

mutant "the E-124 row lost" "E-124 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-124 |'))"
mutant "E-124 placed before E-123" "E-124 does not follow E-123" "i = text.index('| E-124 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-123 |'); text = text[:k] + row + text[k:]"
mutant "the figures row without the residue" "E-124 lacks '\`figures_residue\` \`custom=2,service=1\`'" "text = text.replace('\`figures_residue\` \`custom=2,service=1\`', 'a residue')"
mutant "the figures row without the recorded limit" "E-124 lacks 'recorded limit, and DW-27 stays open'" "text = text.replace('recorded limit, and DW-27 stays open', 'a limit')"
mutant "the figures row without the Docker residue" "E-124 lacks '\`stops_figures_residue\`'" "text = text.replace('\`stops_figures_residue\`', 'a residue')"
mutant "the figures row without the package manager's prefix" "E-124 lacks '\`ERROR #5001: \` prefix'" "text = text.replace('\`ERROR #5001: \` prefix', 'a prefix')"
mutant "the figures row without the failing step" "E-124 lacks '\`STEP after-install FAILED\`'" "text = text.replace('\`STEP after-install FAILED\`', 'a step')"
mutant "the E-119 row lost" "E-119 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-119 |'))"
mutant "the E-123 row lost" "E-123 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-123 |'))"
mutant "E-119 placed before E-118" "E-119 does not follow E-118" "i = text.index('| E-119 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-118 |'); text = text[:k] + row + text[k:]"
mutant "the demo row without the result for the image's accounts" "E-119 lacks 'No account the image ships can sign in from outside'" "text = text.replace('No account the image ships can sign in from outside', 'The image ships accounts')"
mutant "the demo row without the refusal of every attempt" "E-119 lacks 'every attempt is refused'" "text = text.replace('every attempt is refused', 'attempts were made')"
mutant "the demo row with a phrase of the removed detail back" "E-119 holds a phrase of the removed detail (2fbf1639a4e27181)" "text = text.replace('The password rule was set last', 'It left the record as it was. The password rule was set last')"
mutant "the demo row without the rule's text" "E-119 lacks '\`The password of this account cannot be changed.\`'" "text = text.replace('\`The password of this account cannot be changed.\`', 'a text')"
mutant "the demo row without the reload time" "E-119 lacks '\`reload_seconds\` 23'" "text = text.replace('\`reload_seconds\` 23', 'a reload')"
mutant "the demo row without the failure after the lift" "E-119 lacks '\`%Developer\`'" "text = text.replace('\`%Developer\`', 'a role')"
mutant "the group row without the three facts" "E-120 lacks '\`group_others_after_signout\` 9of9'" "text = text.replace('\`group_others_after_signout\` 9of9', 'the others')"
mutant "the group row without the dashboard" "E-120 lacks '\`group_dashboard\` open'" "text = text.replace('\`group_dashboard\` open', 'a dashboard')"
mutant "the group row without the decision" "E-120 lacks 'so \`module.xml\` joins the group'" "text = text.replace('so \`module.xml\` joins the group', 'so the group is open')"
mutant "the Basic row without the seconds" "E-121 lacks '\`lu_basic_held_seconds\` 0'" "text = text.replace('\`lu_basic_held_seconds\` 0', 'a time')"
mutant "the Basic row without the holder" "E-121 lacks '\`lu_basic_holder\` none'" "text = text.replace('\`lu_basic_holder\` none', 'a holder')"
mutant "the sampler row without the control" "E-122 lacks 'positive control'" "text = text.replace('positive control', 'check')"
mutant "the sampler row without the grace" "E-122 lacks 'type \`Grace\` for 300 s'" "text = text.replace('type \`Grace\` for 300 s', 'a type')"
mutant "the sampler row without the release by a token call" "E-122 lacks 'takes the page unit of its account away again when it ends'" "text = text.replace('takes the page unit of its account away again when it ends', 'is neutral')"
mutant "the sampler row without the settle" "E-122 lacks 'three equal readings 2 s apart'" "text = text.replace('three equal readings 2 s apart', 'a reading')"
mutant "the sampler row without the in-instance control" "E-122 lacks '\`\$SYSTEM.License.Login(\"ocudocket-control\")\`'" "text = text.replace('\`\$SYSTEM.License.Login(\"ocudocket-control\")\`', 'a login')"
mutant "the inactivity row without the 91 days" "E-123 lacks '\`inactive_signin\` 401'" "text = text.replace('\`inactive_signin\` 401', 'a sign-in')"
mutant "the inactivity row without the restore" "E-123 lacks '\`restore_login_back\` yes'" "text = text.replace('\`restore_login_back\` yes', 'a restore')"
mutant "section 3 with the sign-in group line back" "section 3 still lists the sign-in group with a shared account" "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- The token sign-in on an application inside the portal\'s sign-in group, under load and with a shared account.\n', 1)"
mutant "section 3 with the password rule line back" "section 3 still lists the password rule against every shipped account" "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- The password rule and random passwords against every account the image ships, and a repeated install with the rule on.\n', 1)"

mutant "the E-125 row lost" "E-125 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-125 |'))"
mutant "the E-126 row lost" "E-126 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-126 |'))"
mutant "E-125 placed before E-124" "E-125 does not follow E-124" "i = text.index('| E-125 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-124 |'); text = text[:k] + row + text[k:]"
mutant "E-126 placed before E-125" "E-126 does not follow E-125" "i = text.index('| E-126 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-125 |'); text = text[:k] + row + text[k:]"
mutant "the DW-57 row without the cleanup's mutation" "E-125 lacks '\`demo remains\`'" "text = text.replace('\`demo remains\`', 'a failure')"
mutant "the DW-57 row without the rule's mutation" "E-125 lacks '\`LiftRule(.cleared)\`'" "text = text.replace('\`LiftRule(.cleared)\`', 'a call')"
mutant "the DW-57 row without the flag" "E-125 lacks '\`^OcuDocket.Test(\"failAfterRule\")\`'" "text = text.replace('\`^OcuDocket.Test(\"failAfterRule\")\`', 'a flag')"
mutant "the job times row without the x64 note" "E-126 lacks 'DW-1'" "i = text.index('| E-126 |'); j = text.index('\n', i); text = text[:i] + text[i:j].replace('DW-1', 'a ledger entry') + text[j:]"
mutant "the job times row without the tier 3 job" "E-126 lacks '\`tier3\`'" "i = text.index('| E-126 |'); j = text.index('\n', i); text = text[:i] + text[i:j].replace('\`tier3\`', 'a job') + text[j:]"
mutant "section 3 with the first demo install line back" "section 3 still lists the first demo install that fails (DW-57)" "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- A first demo install that fails after the shared account exists: pinned by source only.\n', 1)"
mutant "the job times row without run 3's id" "E-126 lacks '47199467924'" "i = text.index('| E-126 |'); j = text.index('\n', i); text = text[:i] + text[i:j].replace('47199467924', 'a run') + text[j:]"
mutant "run 3's install-probes minutes changed" "E-126 lacks 'Run 3, 47199467924" "i = text.index('| E-126 |'); j = text.index('\\n', i); text = text[:i] + text[i:j].replace('\`install-probes\` 17.7', '\`install-probes\` 17.9') + text[j:]"
mutant "the caps in force changed" "E-126 lacks 'Caps now in force" "i = text.index('| E-126 |'); j = text.index('\\n', i); text = text[:i] + text[i:j].replace('and \`install-refusals\` 33 minutes', 'and \`install-refusals\` 20 minutes') + text[j:]"
mutant "the tier3 cap changed" "E-126 lacks '\`tier3\`'s cap is 32 minutes (Story 7.7)" "i = text.index('| E-126 |'); j = text.index('\\n', i); text = text[:i] + text[i:j].replace('cap is 32 minutes (Story 7.7)', 'cap is 29 minutes (Story 7.7)') + text[j:]"
mutant "Epic 3's final run's tier3 minutes changed" "E-126 lacks 'Epic 3's final run, 47484685325" "i = text.index('| E-126 |'); j = text.index('\\n', i); text = text[:i] + text[i:j].replace('\`tier3\` 12.6, \`install\` 13.6', '\`tier3\` 9.3, \`install\` 13.6') + text[j:]"
mutant "the printed tier seconds changed" "E-126 lacks '\`tier_seconds\` 208 to 218'" "i = text.index('| E-126 |'); j = text.index('\\n', i); text = text[:i] + text[i:j].replace('208 to 218', '208 to 230') + text[j:]"
mutant "the old no-workflow sentence back" "the addendum still says 'No workflow has run'" "text = text.replace(\"These are the times of the job's commands on the Mac\", \"No workflow has run yet, so these are the times of the job's commands on the Mac\", 1)"
mutant "section 3 with the x64 line back" "section 3 still lists the x64 install (E-126)" "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- The install on an x64 Linux machine, and its time: pending.\n', 1)"
mutant "section 3 with the runner restore line back" "section 3 still lists the restore time on a runner (E-126)" "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- The time of a restore on a CI runner: pending.\n', 1)"
mutant "section 3 with the IPM x64 line back" "the addendum still says 'first workflow run'" "text = text.replace('## 3. Not tested\n', '## 3. Not tested\n\n- The IPM cases on an x64 Linux machine: the first workflow run of the ipm-install job is pending.\n', 1)"
mutant "the skeleton install's pointer to section 3 back" "the addendum still says 'The x64 Linux times are in section 3'" "text = text.replace('The hosted x64 run times are in E-126.', 'The x64 Linux times are in section 3.', 1)"
mutant "section 3 with the 36-hour line without DW-11" "section 3 lists the 36-hour copy without naming DW-11" "text = text.replace('result pending, DW-11.', 'result pending.')"
mutant "section 6 lost" "section 6 (the skeleton's Confirm items) is missing" "text = text.split('\n## 6. The skeleton')[0] + '\n'"
mutant "a skeleton row dropped from section 6" "section 6 holds 14 rows, fewer than the 15 skeleton rows" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| A token issued before a restore, used after it |'))"
mutant "another skeleton row dropped from section 6" "section 6 holds 14 rows, fewer than the 15 skeleton rows" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| Creating a custom object or attribute that already exists |'))"
mutant "a skeleton row of the Confirm table dropped from section 6" "section 6 lacks the skeleton row 'A saved copy 36 hours old" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| A saved copy 36 hours old, which is the bound'))"
mutant "a skeleton row with no result" "section 6 gives the skeleton row 'A token issued before a restore, used after it' no E-id and no DW id" "text = text.replace('| E-80, E-114. |', '| Done. |')"
mutant "a skeleton row naming a row that does not exist" "section 6 names E-999 for the row" "text = text.replace('| E-75. |', '| E-999. |')"
mutant "a skeleton row pending on the settled DW-1" "section 6 gives the skeleton row 'A token issued before a restore, used after it' no E-id and no DW id" "text = text.replace('| E-80, E-114. |', '| pending, DW-1. |')"
mutant "the x64 row without E-126" "section 6 does not name E-126 for the x64 row" "text = text.replace('E-78 (the Mac) and E-126 (the hosted x64 runs).', 'E-78 (the Mac).')"
mutant "the 36-hour row without its owner-run id" "section 6 does not name DW-11 for the 36-hour row" "text = text.replace('pending, DW-11.', 'pending.')"

# DW-63 mutants on temporary copies of the spine: a settled Confirm row put back, and a Conventions row grown past the cap. Each must fail.
python3 -I - "$root/$spine_rel" "$tmp/spine-settled.md" "$tmp/spine-long.md" "$tmp/spine-x64.md" "$tmp/spine-pending.md" "$tmp/spine-first-run.md" "$tmp/spine-no-e126.md" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
row = "| A token issued before a restore, used after it | Skeleton |\n"
anchor = "| --- | --- |\n"
i = text.index("| Not yet tested | Checked by |\n") + len("| Not yet tested | Checked by |\n") + len(anchor)
open(sys.argv[2], "w", encoding="utf-8").write(text[:i] + row + text[i:])
marker = "| App frame | "
j = text.index(marker) + len(marker)
open(sys.argv[3], "w", encoding="utf-8").write(text[:j] + ("Detail that belongs in the addendum. " * 14) + text[j:])
x64 = "| The install on an x64 Linux machine, and its time; the time of a restore on the CI runner | Skeleton, first story |\n"
open(sys.argv[4], "w", encoding="utf-8").write(text[:i] + x64 + text[i:])
old = "pending: DW-11 for the 36-hour saved copy"
assert old in text
open(sys.argv[5], "w", encoding="utf-8").write(text.replace(old, "pending: DW-1 for the x64 times, DW-11 for the 36-hour saved copy", 1))
old = "A hosted run comes near a job's cap"
assert old in text
open(sys.argv[6], "w", encoding="utf-8").write(text.replace(old, "The first workflow run on `main` gives the times", 1))
old = "(addendum E-126)"
assert text.count(old) == 1
open(sys.argv[7], "w", encoding="utf-8").write(text.replace(old, "(the addendum)", 1))
PY
out=$(check "$root/$addendum_rel" "$tmp/spine-settled.md" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "the Confirm table still holds the settled row 'A token issued before a restore, used after it'"; then pass "a settled Confirm row put back: 'the Confirm table still holds the settled row'"; else fail "a settled Confirm row put back: rc $rc: $out"; fi
out=$(check "$root/$addendum_rel" "$tmp/spine-long.md" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "the Conventions row 'App frame' holds"; then pass "a Conventions row past the cap: 'the Conventions row App frame holds'"; else fail "a Conventions row past the cap: rc $rc: $out"; fi

out=$(check "$root/$addendum_rel" "$tmp/spine-x64.md" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "the Confirm table still holds the settled row 'The install on an x64 Linux machine"; then pass "the x64 Confirm row put back: 'the Confirm table still holds the settled row'"; else fail "the x64 Confirm row put back: rc $rc: $out"; fi
out=$(check "$root/$addendum_rel" "$tmp/spine-pending.md" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "the spine still says that a first workflow run or DW-1 is pending"; then pass "the spine with DW-1 pending again: 'the spine still says'"; else fail "the spine with DW-1 pending again: rc $rc: $out"; fi
out=$(check "$root/$addendum_rel" "$tmp/spine-first-run.md" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "the spine still says that a first workflow run or DW-1 is pending"; then pass "the spine with the first workflow run back: 'the spine still says'"; else fail "the spine with the first workflow run back: rc $rc: $out"; fi
out=$(check "$root/$addendum_rel" "$tmp/spine-no-e126.md" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "the spine's CI runners row does not point to addendum E-126"; then pass "the spine's CI runners row without E-126: 'does not point to addendum E-126'"; else fail "the spine's CI runners row without E-126: rc $rc: $out"; fi

# The lead moves the settled skeleton rows out of the spine's Confirm table (Spine audit, AD-26): only the pending 36-hour row stays. The
# check must still pass, and a row dropped from section 6 must still fail it, by the count.
python3 -I - "$root/$spine_rel" "$tmp/spine-moved.md" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
head, rest = text.split("## Confirm on a running instance before a story relies on it", 1)
table, tail = rest.split("\n## ", 1)
keep = []
for line in table.split("\n"):
    match = re.match(r"^\| (.*) \| ([^|]*) \|$", line)
    if match and match.group(2).startswith("Skeleton") and not match.group(1).startswith("A saved copy 36 hours old"):
        continue
    keep.append(line)
open(sys.argv[2], "w", encoding="utf-8").write(head + "## Confirm on a running instance before a story relies on it" + "\n".join(keep) + "\n## " + tail)
PY
out=$(check "$root/$addendum_rel" "$tmp/spine-moved.md" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then pass "the spine's Confirm table with only its pending skeleton row left: the addendum still passes"; else fail "the spine with the settled rows moved out: rc $rc: $out"; fi
python3 -I - "$root/$addendum_rel" "$tmp/addendum-moved.md" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write("\n".join(l for l in text.split("\n") if not l.startswith("| A token issued before a restore, used after it |")))
PY
out=$(check "$tmp/addendum-moved.md" "$tmp/spine-moved.md" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "section 6 holds 14 rows, fewer than the 15"; then pass "with the settled rows moved out of the spine, a row dropped from section 6 still fails: 'section 6 holds 14 rows'"; else fail "a row dropped with the settled rows moved out: rc $rc: $out"; fi

# A later story's edit: a row after the last E-row, and section 3's other open items closed. The check must still pass.
python3 -I - "$root/$addendum_rel" "$tmp/later.md" <<'PY'
import re
import sys
text = open(sys.argv[1], encoding="utf-8").read()
last = max(int(number) for number in re.findall(r"^\| E-(\d+) \|", text, re.M))
end = text.index("\n", text.index("\n| E-%d |" % last) + 1)
text = text[:end] + "\n| E-%d | A later story's fact. |" % (last + 1) + text[end:]
section2, section3 = text.split("\n## 3. Not tested\n", 1)
rest = section3.split("\n## 4.", 1)
items = [l for l in rest[0].split("\n") if not l.startswith("- ") or "refused after the declarations ran" in l]
text = section2 + "\n## 3. Not tested\n" + "\n".join(items) + ("\n## 4." + rest[1] if len(rest) > 1 else "")
open(sys.argv[2], "w", encoding="utf-8").write(text)
PY
out=$(check "$tmp/later.md" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then pass "a later story's edit passes: a row after the last E-row, and section 3's other open items closed"; else fail "a later story's edit fails the check: rc $rc: $out"; fi

mutant "the E-131 row lost" "E-131 is missing" "text = '\n'.join(l for l in text.split('\n') if not l.startswith('| E-131 |'))"
mutant "E-131 placed before E-130" "E-131 does not follow E-130" "i = text.index('| E-131 |'); j = text.index('\n', i); row = text[i:j + 1]; text = text[:i] + text[j + 1:]; k = text.index('| E-130 |'); text = text[:k] + row + text[k:]"
mutant "the seed row without the Docker cut" "E-131 lacks '1000 characters instead of 500'" "text = text.replace('1000 characters instead of 500', 'a longer cut')"
mutant "the seed row without the amended cut" "E-131 lacks 'the cut is now 2000 characters'" "text = text.replace('the cut is now 2000 characters', 'the cut is longer')"
mutant "the seed row without the remains guard" "E-131 lacks '\`ServiceAccount.IsOurs()\`'" "text = text.replace('\`ServiceAccount.IsOurs()\` holds', 'the account holds')"

[ "$fails" -eq 0 ]
