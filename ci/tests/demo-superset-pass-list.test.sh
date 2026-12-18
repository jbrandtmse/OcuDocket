#!/usr/bin/env bash
# Tier 1, no daemon (Story 18.10, QA): what the proxy's four Superset matchers (demo/caddy/Caddyfile) match, tested as the patterns they are
# and not as text. The structural pins of demo-superset-files.test.sh name the shape of each matcher; this file runs each one (method and
# anchored path_regexp, the same pattern language in Python as in Caddy's Go regexps, the end anchor read as the end of the text), on
# the path as the proxy hands it to them (decoded once and cleaned, after the Caddyfile's @badpath and @twice refusals), against:
#   - the requests the report makes (AC 5: the pass-list is exact, and each listed shape is passed): the page, every static path of
#     the list (read from the Caddyfile: each alternative, with its hash filled in), the three reads by the report's name, the
#     chart-data call, with the methods each takes;
#   - the static list's alternatives (DW-394): each is anchored, names a full path in a fixed directory with a fixed file stem and
#     extension, and has the 20-character build hash as its only variable part; files of the same directory that are not listed (another
#     chunk of the bundle, another entry number, another stem, another extension) are not passed;
#   - near misses of each shape: another method, a trailing or doubled slash, a longer or shorter hash, a capital letter, a second
#     extension, a map file, a neighbour of the three reads, a dot segment or an encoded one (AC 6 and AC 8: nothing else of Superset
#     is passed, so the proxy answers 404 for it);
#   - every row of demo/check-exposure.sh's list and of demo/release-paths.txt, each with its own method: none may be passed by a
#     Superset matcher (a row that is a refusal must be refused here too, whatever the stack answers).
# Needs bash and python3. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1

python3 -I - demo/caddy/Caddyfile demo/check-exposure.sh demo/release-paths.txt <<'PY'
import posixpath
import re
import sys
from urllib.parse import unquote

caddy_file, exposure_file, release_file = sys.argv[1:4]
text = open(caddy_file).read()
fails = 0


def say(ok, what):
    global fails
    if not ok:
        fails += 1
    print(("PASS " if ok else "FAIL ") + what)


# The four matchers: name -> (methods, pattern). The pattern's $ is the end of the text, as in Go.
matchers = {}
for name in ("supersetpage", "supersetstatic", "supersetread", "supersetdata"):
    block = re.search(r"@" + name + r" \{\n\t\tmethod ([A-Z ]+)\n\t\tpath_regexp " + name + r" (\S+)\n\t\}", text)
    if not block:
        say(False, "the matcher %s is a method line and a path_regexp line" % name)
        continue
    pattern = block.group(2)
    assert pattern.startswith("^") and pattern.endswith("$"), pattern
    matchers[name] = (block.group(1).split(), re.compile(pattern[:-1] + r"\Z"))
say(len(matchers) == 4, "the four Superset matchers are read from the Caddyfile")
if len(matchers) != 4:
    print("FAIL cannot go on")
    sys.exit(1)


# Before a Superset matcher, as the Caddyfile orders them: @badpath refuses a dot segment, a doubled slash, a backslash or a control
# character in the decoded path, and @twice a percent sign left once the path is decoded. A matcher sees the decoded path, cleaned.
bad_m = re.search(r"@badpath expression `\{http\.request\.uri\.path\}\.matches\(r'(.+?)'\)`", text)
badpath = re.compile(bad_m.group(1)) if bad_m else None
twice = re.search(r"\n\t@twice \{\n\t\tpath_regexp twice %\n", text) is not None
order = [text.find(s) for s in ("handle @badpath {", "handle @twice {", "@supersetpage {")]
say(badpath is not None and twice and -1 not in order and order == sorted(order), "@badpath and @twice are read from the Caddyfile and come before the Superset handles")


def seen(raw):
    """The path a Superset matcher sees for this request, or None when @badpath or @twice refuses it first."""
    path = unquote(raw)
    if badpath is None or badpath.search(path) or (twice and "%" in path):
        return None
    cleaned = posixpath.normpath(path)
    return "/" + cleaned.lstrip("/") + ("/" if path.endswith("/") and cleaned != "/" else "")


def passed(method, raw):
    """The names of the matchers that pass this request."""
    path = seen(raw)
    return [] if path is None else [n for n, (methods, rx) in matchers.items() if method in methods and rx.search(path)]


H = "0123456789abcdef0123"  # a hash of 20 hexadecimal characters

# --- shapes that must pass, each to the one matcher named ---
must = [
    ("GET", "/superset/dashboard/late-shipments/", "supersetpage"),
    ("HEAD", "/superset/dashboard/late-shipments/", "supersetpage"),
    ("GET", "/static/assets/images/superset-logo-horiz.png", "supersetstatic"),
    ("HEAD", "/static/assets/images/superset-logo-horiz.png", "supersetstatic"),
    ("GET", "/static/appbuilder/css/flags/flags16.css", "supersetstatic"),
    ("GET", "/api/v1/dashboard/late-shipments", "supersetread"),
    ("GET", "/api/v1/dashboard/late-shipments/charts", "supersetread"),
    ("GET", "/api/v1/dashboard/late-shipments/datasets", "supersetread"),
    ("POST", "/api/v1/chart/data", "supersetdata"),
]
for method, path, want in must:
    got = passed(method, path)
    say(got == [want], "passed to %s only: %s %s%s" % (want, method, path, "" if got == [want] else " (got %s)" % got))

# --- the static list: one anchored alternative for each measured file ---
static_pattern = re.search(r"path_regexp supersetstatic (\S+)", text).group(1)
say(static_pattern.startswith("^(/static/") and static_pattern.endswith(")$"), "the static pattern is one group of alternatives, anchored at both ends")
alternatives = static_pattern[2:-2].split("|")
say(len(alternatives) >= 40 and len(set(alternatives)) == len(alternatives), "the static list has %d alternatives, none twice" % len(alternatives))
HASH = r"[0-9a-f]{20}"
kinds = {"exact": [], "stemmed": [], "named": []}
shapes_ok = True
for alt in alternatives:
    exact = re.fullmatch(r"/static/assets/([0-9a-f]{20})\\\.(chunk\\\.js|woff2)", alt)
    stemmed = re.fullmatch(r"/static/assets/([A-Za-z0-9]+)\\\.\[0-9a-f\]\{20\}\\\.(entry\\\.js|entry\\\.css|chunk\\\.css)", alt)
    named = re.fullmatch(r"/static/(assets/images/superset-logo-horiz|appbuilder/css/flags/flags16)\\\.(png|css)", alt)
    if exact:
        kinds["exact"].append(alt)
    elif stemmed:
        kinds["stemmed"].append(alt)
    elif named:
        kinds["named"].append(alt)
    else:
        shapes_ok = False
        print("  alternative of no known shape: " + alt)
say(shapes_ok, "each alternative is a full path in a fixed directory with a fixed file stem and extension, and the build hash is its only variable part")
say(len(kinds["named"]) == 2 and len(kinds["stemmed"]) >= 15 and len(kinds["exact"]) >= 20, "the list holds %d files named by their whole hash, %d entries with a variable hash and 2 files by name" % (len(kinds["exact"]), len(kinds["stemmed"])))
say(not re.search(r"\.\*|\.\+|\[\^|\\[wWsSdD]|\)[*+?]|\][*+?]", static_pattern) and set(re.findall(r"\[[^\]]*\]", static_pattern)) == {"[0-9a-f]"}, "no open class or quantifier: [0-9a-f]{20} is the only class")
say(all(len(re.findall(r"\{[0-9,]+\}", alt)) == (1 if alt in kinds["stemmed"] else 0) for alt in alternatives), "a build hash is variable only in a stemmed entry, once")


def concrete(alt, hash_text=H):
    return alt.replace(HASH, hash_text).replace("\\.", ".")


listed = [concrete(alt) for alt in alternatives]
for path in listed:
    got_get, got_head = passed("GET", path), passed("HEAD", path)
    if got_get != ["supersetstatic"] or got_head != ["supersetstatic"]:
        say(False, "a listed file is passed by the static matcher alone on GET and HEAD: %s (GET %s, HEAD %s)" % (path, got_get, got_head))
say(all(passed("GET", p) == ["supersetstatic"] and passed("HEAD", p) == ["supersetstatic"] for p in listed), "each of the %d listed files is passed on GET and HEAD, to the static matcher alone" % len(listed))
say(all(passed(m, p) == [] for p in listed for m in ("POST", "PUT", "DELETE", "PATCH", "OPTIONS")), "no listed file is passed on another method")
# the same directory, a file that is not listed: another hash of a whole-hash name, another number or stem, another extension
unlisted = []
for alt in kinds["exact"]:
    name = concrete(alt)
    stem = name.rsplit("/", 1)[1].split(".", 1)[0]
    flipped = stem[:-1] + ("0" if stem[-1] != "0" else "1")
    unlisted.append(name.replace(stem, flipped))
    unlisted.append(name + ".map")
    unlisted.append(name.replace(".chunk.js", ".chunk.css").replace(".woff2", ".woff"))
for alt in kinds["stemmed"]:
    name = concrete(alt)
    stem = name.rsplit("/", 1)[1].split(".", 1)[0]
    rest = name.rsplit("/", 1)[1].split(".", 1)[1]
    other = stem + "9" if stem.isdigit() else stem + "x"
    unlisted.append("/static/assets/%s.%s" % (other, rest))
    unlisted.append(name + ".map")
    unlisted.append(name.replace(".entry.js", ".entry.json").replace(".entry.css", ".entry.js").replace(".chunk.css", ".chunk.js"))
    unlisted.append(name.rsplit("/", 1)[0] + "/x/" + name.rsplit("/", 1)[1])
    unlisted.append(name.replace("/static/assets/", "/static/assets/images/"))
unlisted += ["/static/assets/%s.chunk.js" % ("f" * 20), "/static/assets/%s.woff2" % ("0" * 20), "/static/assets/%s.chunk.js" % "0123456789abcdef0123", "/static/assets/manifest.json", "/static/assets/runtime.%s.entry.js" % H]
unlisted = [path for path in unlisted if path not in listed]
bad = [path for path in unlisted for m in ("GET", "HEAD") if passed(m, path)]
say(len(unlisted) > 150 and not bad, "no matcher passes any of the %d files of the same directories that are not listed%s" % (len(unlisted), "" if not bad else ": %s" % bad[:4]))
other_hash = [concrete(alt, "fedcba9876543210fedc") for alt in kinds["stemmed"]]
say(all(passed("GET", path) == ["supersetstatic"] for path in other_hash), "a rebuilt entry of the same number or stem passes with another build hash")

# --- near misses that no matcher may pass ---
refused = []
for method in ("POST", "PUT", "DELETE", "PATCH", "OPTIONS"):
    refused += [(method, "/superset/dashboard/late-shipments/"), (method, "/static/assets/%s.chunk.js" % H),
                (method, "/api/v1/dashboard/late-shipments"), (method, "/api/v1/dashboard/late-shipments/charts")]
for method in ("GET", "HEAD", "PUT", "DELETE", "PATCH", "OPTIONS"):
    refused.append((method, "/api/v1/chart/data"))
for method in ("HEAD", "PUT", "DELETE"):
    refused += [(method, "/api/v1/dashboard/late-shipments"), (method, "/api/v1/dashboard/late-shipments/datasets")]
for method in ("GET", "POST"):
    refused += [
        # the page: its neighbours
        (method, "/superset/dashboard/late-shipments"), (method, "/superset/dashboard/late-shipments//"), (method, "/superset/dashboard/late-shipments/x"),
        (method, "/superset/dashboard/late-shipments/charts/"), (method, "/superset/dashboard/Late-Shipments/"), (method, "/Superset/dashboard/late-shipments/"),
        (method, "/superset/dashboard/1/"), (method, "/superset/dashboard/late-shipments/\n"), (method, "/superset/dashboard/late-shipments/ "),
        (method, "/x/superset/dashboard/late-shipments/"), (method, "//superset/dashboard/late-shipments/"),
        (method, "/superset/dashboard/late-shipments/../../../sqllab/"), (method, "/superset/dashboard/late-shipments/%2e%2e/%2e%2e/sqllab/"),
        # the reads: neighbours and encodings
        (method, "/api/v1/dashboard/late-shipments/"), (method, "/api/v1/dashboard/late-shipments/charts/"), (method, "/api/v1/dashboard/late-shipments/export"),
        (method, "/api/v1/dashboard/late-shipments/embedded"), (method, "/api/v1/dashboard/late-shipments/tabs"), (method, "/api/v1/dashboard/late-shipments/filter_state"),
        (method, "/api/v1/dashboard/late-shipments/charts/1"), (method, "/api/v1/dashboard/late-shipments/charts/../../"),
        (method, "/api/v1/dashboard/late-shipments/../../chart/"), (method, "/api/v1/dashboard/late-shipments/%2e%2e/%2e%2e/chart/"),
        (method, "/api/v1/dashboard/late-shipments%252fcharts"),
        (method, "/api/v1/dashboard/late-shipments-2"), (method, "/api/v1/dashboard/late-shipment"), (method, "/api/v1/dashboard/Late-Shipments"),
        (method, "/api/v1/dashboard/1"), (method, "/api/v1/dashboard/"), (method, "/api/v1/dashboard"), (method, "/api/v1/dashboard/late-shipments/charts\n"),
        (method, "/api/v2/dashboard/late-shipments"), (method, "/x/api/v1/dashboard/late-shipments"),
        # chart data: neighbours
        (method, "/api/v1/chart/data/"), (method, "/api/v1/chart/data/1"), (method, "/api/v1/chart/data/../"), (method, "/api/v1/chart/"), (method, "/api/v1/chart/1/data/"),
        (method, "/api/v1/chart/data\n"), (method, "/api/v1/Chart/data"), (method, "/api/v1/chart/DATA"),
        # static: near misses of each file kind
        (method, "/static/"), (method, "/static/assets/"), (method, "/static/assets/app.js"), (method, "/static/assets/%s.js" % H),
        (method, "/static/assets/%s.chunk.js.map" % H), (method, "/static/assets/%s.map" % H), (method, "/static/assets/%s.woff" % H),
        (method, "/static/assets/%s.png" % H), (method, "/static/assets/%s.geojson" % H), (method, "/static/assets/%s.chunk.css" % H),
        (method, "/static/assets/%s.chunk.js" % H[:19]), (method, "/static/assets/%s.chunk.js" % (H + "4")), (method, "/static/assets/%s.chunk.js" % H.upper()),
        (method, "/static/assets/%s.chunk.js/" % H), (method, "/static/assets/%s.chunk.js\n" % H), (method, "/static/assets/%s.chunk.js.php" % H),
        (method, "/static/assets/x/%s.chunk.js" % H), (method, "/static/assets//%s.chunk.js" % H), (method, "/static//assets/%s.chunk.js" % H),
        (method, "/static/assets/other.%s.entry.js" % H), (method, "/static/assets/spa.%s.entry.css" % H), (method, "/static/assets/123.%s.entry.json" % H),
        (method, "/static/assets/123.%s.entry.js.map" % H), (method, "/static/assets/12345.%s.entry.js" % H), (method, "/static/assets/1.%s.entry.js" % H),
        (method, "/static/assets/DashboardContainer.%s.chunk.js" % H), (method, "/static/assets/DashboardContainer.%s.chunk.css.map" % H),
        (method, "/static/assets/images/favicon.png"), (method, "/static/assets/images/superset-logo-horiz.svg"), (method, "/static/assets/images/superset-logo-horiz.png.bak"),
        (method, "/static/assets/images/../images/superset-logo-horiz.png"), (method, "/static/assets/../../login/"), (method, "/static/assets/%2e%2e/%2e%2e/login/"),
        (method, "/static/assets/images/superset-logo-horiz.png/../../../../login/"), (method, "/static/appbuilder/css/flags/flags32.css"),
        (method, "/static/appbuilder/css/bootstrap.min.css"), (method, "/static/appbuilder/js/"), (method, "/static/appbuilder/css/flags/flags16.css/x"),
        (method, "/static/appbuilder/css/flags/flags16.css.map"), (method, "/static/appbuilder//css/flags/flags16.css"),
        # the other doors of Superset
        (method, "/"), (method, "/login/"), (method, "/logout/"), (method, "/sqllab/"), (method, "/explore/"), (method, "/health"), (method, "/users/list/"),
        (method, "/api/v1/security/login"), (method, "/api/v1/sqllab/execute/"), (method, "/api/v1/dataset/"), (method, "/api/v1/database/"),
        (method, "/superset/log/"), (method, "/superset/welcome/"), (method, "/dashboard/list/"), (method, "/chart/list/"),
    ]
say(passed("GET", "/api/v1/dashboard/late-shipments%2fcharts") == ["supersetread"] and passed("POST", "/api/v1/dashboard/late-shipments%2fcharts") == [],
    "an encoded slash is decoded before the match: GET .../late-shipments%2fcharts reaches the passed read /charts itself, and nothing else")
bad = [(m, p) for m, p in refused if passed(m, p)]
say(not bad, "no matcher passes any of the %d near misses and other doors%s" % (len(refused), "" if not bad else ": %s" % [(m, p, passed(m, p)) for m, p in bad]))

# --- one case for each family, so a failure names the family ---
families = {
    "page": [(m, p) for m, p in refused if "/superset/dashboard/" in p],
    "static": [(m, p) for m, p in refused if p.startswith("/static")],
    "reads": [(m, p) for m, p in refused if p.startswith("/api/v1/dashboard")],
    "chart data": [(m, p) for m, p in refused if p.startswith("/api/v1/chart")],
}
for family, rows in families.items():
    bad = [(m, p) for m, p in rows if passed(m, p)]
    say(bool(rows) and not bad, "the %s family: %d near misses, none passed%s" % (family, len(rows), "" if not bad else " (passed: %s)" % bad))

# --- every row of the exposure check and of the release paths ---
rows = []
list_text = re.search(r"^paths=\$\(cat <<'LIST'\n(.*?)\nLIST\n", open(exposure_file).read(), re.S | re.M)
say(list_text is not None, "the exposure check's list is read")
if list_text:
    rows += [line for line in list_text.group(1).split("\n") if line.strip()]
rows += [line.strip() for line in open(release_file) if line.strip() and not line.lstrip().startswith("#")]
parsed = []
for row in rows:
    method, _, path = row.partition(" ")
    parsed.append((method, path.split("?")[0]))
say(len(parsed) > 400, "the exposure check and the release paths give %d rows" % len(parsed))
listed = set(rows)
wanted_rows = [
    "GET /superset/dashboard/late-shipments/../../../sqllab/", "GET /api/v1/dashboard/late-shipments/../../chart/", "GET /static/assets/../../login/",
    "GET /static/assets/%2e%2e/%2e%2e/login/", "GET /api/v1/dashboard/late-shipments/%2e%2e/%2e%2e/chart/", "GET /api/v1/dashboard/late-shipments%252fcharts",
    "GET /superset/dashboard/late-shipments/%252e%252e/sqllab/",
]
lacking = [r for r in wanted_rows if r not in listed]
say(not lacking, "check-exposure.sh asks, on a stack, the dot-segment and encoded forms that start at a passed Superset path%s" % ("" if not lacking else ": missing %s" % lacking))
bad = [(m, p) for m, p in parsed if passed(m, p)]
say(not bad, "no row of check-exposure.sh or release-paths.txt is passed by a Superset matcher%s" % ("" if not bad else ": %s" % bad[:5]))

sys.exit(1 if fails else 0)
PY
