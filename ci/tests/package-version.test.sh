#!/usr/bin/env bash
# Tier 1, hermetic: the package version, read as data. Starts no container. Pins 1.0.0 (the owner's ruling for the entry's first
# release) in module.xml, every contract file's info.version, mcp/ and web/ (package.json and each lock's root and packages entry)
# and the version mcp/src/server.ts announces, and reads the built contract bundle's info.version (the running server's announced version is pinned by mcp/test/server-version.test.mjs), with a mutant for the server, one contract file, module.xml alone and a lock's
# packages entry. The module.xml version is also pinned by package-files.test.sh. Needs bash and python3. Prints one PASS or FAIL
# line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-version.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# check <name> <command...>: the command prints nothing and exits 0 when the case holds, else prints what is wrong.
check() {
  local name=$1 result
  shift
  if result=$("$@" 2>&1); then pass "$name"; else fail "$name: $result"; fi
}

# version_check <dir>: the package's version, 1.0.0 (the owner's ruling for the entry's first release), is the same in every place that
# holds one literally: module.xml, the info.version of every contract file, the version of mcp/ and of web/ (package.json and each
# lock's root and packages[""] entry) and the version mcp/src/server.ts announces to clients. Each place that differs is printed with both
# versions. The other packages' own versions (the Superset engine spec, synthetic fixtures of other tests) are not read.
version_check() {
  python3 - "$1" <<'PY'
import json, os, re, sys
import xml.etree.ElementTree as ET
root = sys.argv[1]
want = "1.0.0"
bad = []
def differs(place, got):
    if got != want:
        bad.append("%s is %r, not %r" % (place, got, want))
module = ET.parse(root + "/module.xml").getroot().find("Document/Module")
node = module.find("Version")
differs("module.xml Version", node.text if node is not None else None)
# Every contract file as ci/contract.py lists them: each *.json of contract/ but the codes and the bundle.
for name in sorted(n for n in os.listdir(root + "/contract") if n.endswith(".json") and n not in ("codes.json", "ocudocket-api.json")):
    path = "contract/" + name
    differs(path + " info.version", json.load(open(root + "/" + path)).get("info", {}).get("version"))
for folder in ("mcp", "web"):
    differs(folder + "/package.json version", json.load(open("%s/%s/package.json" % (root, folder)))["version"])
    lock = json.load(open("%s/%s/package-lock.json" % (root, folder)))
    differs(folder + "/package-lock.json version", lock["version"])
    differs(folder + '/package-lock.json packages[""].version', lock["packages"][""]["version"])
server = re.findall(r"new McpServer\(\{ name: 'ocudocket', version: '([^']*)' \}", open(root + "/mcp/src/server.ts").read())
if len(server) != 1:
    bad.append("mcp/src/server.ts: %d McpServer constructions with the name and a version, not 1" % len(server))
else:
    differs("mcp/src/server.ts McpServer version", server[0])
if bad:
    print("; ".join(bad))
    sys.exit(1)
PY
}
check "version: module.xml, every contract file, mcp/ and web/ package files and locks, and the MCP server's announced version are all 1.0.0" version_check "$root"

# bundle_check: the published contract, as the release tree builds it (ci/contract.py bundle, the call of ci/release-tree.sh), carries
# info.version 1.0.0: the version a reader of contract/ocudocket-api.json sees, read from the built file, not from the sources.
bundle_check() {
  local out=$tmp/ocudocket-api.json said
  said=$(python3 "$root/ci/contract.py" bundle "$out" "$root" 2>&1) || { echo "ci/contract.py bundle failed: $said"; return 1; }
  python3 - "$out" <<'PY'
import json, sys
got = json.load(open(sys.argv[1]))["info"]["version"]
if got != "1.0.0":
    print("the bundle's info.version is %r, not '1.0.0'" % got)
    sys.exit(1)
PY
}
check "the published contract bundle (ci/contract.py bundle) announces info.version 1.0.0" bundle_check

# version_tree <name>: a copy of the files version_check reads in $tmp/version-<name>.
version_tree() {
  local dir=$tmp/version-$1
  mkdir -p "$dir/contract" "$dir/mcp/src" "$dir/web"
  cp "$root/module.xml" "$dir/"
  cp "$root"/contract/*.json "$dir/contract/"
  cp "$root/mcp/package.json" "$root/mcp/package-lock.json" "$dir/mcp/"
  cp "$root/mcp/src/server.ts" "$dir/mcp/src/"
  cp "$root/web/package.json" "$root/web/package-lock.json" "$dir/web/"
  printf '%s' "$dir"
}
# version_mutant <name> <file under the copy> <old> <new> <wanted>: the copy must FAIL version_check, naming <wanted>.
version_mutant() {
  local name=$1 file=$2 old=$3 new=$4 wanted=$5 dir out
  dir=$(version_tree "$name")
  if ! python3 - "$dir/$file" "$old" "$new" <<'PY'
import sys
path, old, new = sys.argv[1:4]
text = open(path).read()
if text.count(old) != 1:
    sys.exit("the text to change occurs %d times in %s" % (text.count(old), path))
open(path, "w").write(text.replace(old, new))
PY
  then
    fail "version mutant $name: the edit itself failed"
    return
  fi
  if out=$(version_check "$dir" 2>&1); then
    fail "version mutant $name: the check still passes"
  elif printf '%s\n' "$out" | grep -qF -e "$wanted"; then
    pass "version mutant $name: fails naming $wanted"
  else
    fail "version mutant $name: wanted $wanted named: $out"
  fi
}
version_mutant "server.ts at 0.1.0" mcp/src/server.ts "version: '1.0.0' }" "version: '0.1.0' }" "mcp/src/server.ts McpServer version is '0.1.0', not '1.0.0'"
version_mutant "one contract file at 0.1.0" contract/strip.json '"version": "1.0.0"' '"version": "0.1.0"' "contract/strip.json info.version is '0.1.0', not '1.0.0'"
version_mutant "module.xml at 1.0.1" module.xml "<Version>1.0.0</Version>" "<Version>1.0.1</Version>" "module.xml Version is '1.0.1', not '1.0.0'"
version_mutant "a lock's packages entry at 0.1.0" web/package-lock.json '"version": "1.0.0",
      "license"' '"version": "0.1.0",
      "license"' "web/package-lock.json packages[\"\"].version is '0.1.0', not '1.0.0'"

[ "$fails" -eq 0 ]
